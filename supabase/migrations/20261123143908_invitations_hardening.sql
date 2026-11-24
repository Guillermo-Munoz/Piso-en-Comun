-- Hardening after review of the invitations migration:
--  * accept_invitation requires a confirmed email, read from auth.users
--    instead of trusting the JWT claim alone;
--  * invitation codes use rejection sampling, so every symbol is equally
--    likely;
--  * create_invitation serializes concurrent invitations for the same email,
--    so a double submit cannot hit the one-open-invitation index.
-- CREATE OR REPLACE keeps the existing grants.

create or replace function private.new_invitation_code()
returns text
language plpgsql volatile set search_path = ''
as $$
declare
  v_alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  v_code text := '';
  v_bytes bytea;
  v_byte int;
begin
  -- 248 is the largest multiple of 31 below 256: bytes from 248 to 255
  -- would favour the first symbols, so they are discarded.
  while length(v_code) < 10 loop
    v_bytes := extensions.gen_random_bytes(16);
    for i in 0..15 loop
      v_byte := get_byte(v_bytes, i);
      if v_byte < 248 and length(v_code) < 10 then
        v_code := v_code || substr(v_alphabet, (v_byte % 31) + 1, 1);
      end if;
    end loop;
  end loop;
  return substr(v_code, 1, 5) || '-' || substr(v_code, 6, 5);
end;
$$;

create or replace function public.create_invitation(
  p_flat_id uuid,
  p_email text,
  p_role public.flat_role
)
returns table (invitation_id uuid, code text, expires_at timestamptz)
language plpgsql security definer set search_path = ''
as $$
#variable_conflict use_column
declare
  v_email text := lower(btrim(p_email));
  v_code text;
  v_invitation public.flat_invitations;
begin
  if not private.is_flat_owner(p_flat_id) then
    raise exception 'not_flat_owner' using errcode = '42501';
  end if;
  if not private.is_flat_active(p_flat_id) then
    raise exception 'flat_archived' using errcode = 'P0001';
  end if;
  if p_role not in ('editor', 'reader') then
    raise exception 'invalid_role' using errcode = '22023';
  end if;
  if v_email is null or v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'invalid_email' using errcode = '22023';
  end if;

  -- One invitation at a time per flat and email: a concurrent request waits
  -- here and then replaces the invitation the first one created.
  perform pg_advisory_xact_lock(hashtextextended(p_flat_id::text || ':' || v_email, 0));

  if exists (
    select 1
    from public.flat_members m
    join auth.users u on u.id = m.user_id
    where m.flat_id = p_flat_id and lower(u.email) = v_email
  ) then
    raise exception 'already_member' using errcode = 'P0001';
  end if;

  update public.flat_invitations i
  set revoked_at = now()
  where i.flat_id = p_flat_id and i.email = v_email
    and i.used_at is null and i.revoked_at is null;

  v_code := private.new_invitation_code();
  insert into public.flat_invitations (flat_id, email, role, token_hash, created_by)
  values (p_flat_id, v_email, p_role, private.hash_invitation_code(v_code), auth.uid())
  returning * into v_invitation;

  return query select v_invitation.id, v_code, v_invitation.expires_at;
end;
$$;

create or replace function public.accept_invitation(p_code text)
returns table (flat_id uuid, role public.flat_role, already_member boolean)
language plpgsql security definer set search_path = ''
as $$
#variable_conflict use_column
declare
  v_uid uuid := auth.uid();
  v_email text;
  v_invitation public.flat_invitations;
  v_role public.flat_role;
  v_inserted int;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  -- The invitation is bound to an email the account has proven it owns.
  select lower(u.email) into v_email
  from auth.users u
  where u.id = v_uid and u.email_confirmed_at is not null;
  if v_email is null then
    raise exception 'email_not_confirmed' using errcode = 'P0001';
  end if;

  select * into v_invitation
  from public.flat_invitations i
  where i.token_hash = private.hash_invitation_code(p_code)
  for update;

  if v_invitation.id is null then
    raise exception 'invitation_not_found' using errcode = 'P0001';
  end if;

  -- Repeating an accepted invitation returns the existing membership.
  if v_invitation.used_by = v_uid then
    select m.role into v_role from public.flat_members m
    where m.flat_id = v_invitation.flat_id and m.user_id = v_uid;
    return query select v_invitation.flat_id, v_role, true;
    return;
  end if;

  -- Checked before the invitation state so another account learns nothing
  -- about it, and the invitation stays available for its owner.
  if v_invitation.email is distinct from v_email then
    raise exception 'invitation_wrong_account' using errcode = 'P0001';
  end if;
  if v_invitation.used_at is not null then
    raise exception 'invitation_used' using errcode = 'P0001';
  end if;
  if v_invitation.revoked_at is not null then
    raise exception 'invitation_revoked' using errcode = 'P0001';
  end if;
  if v_invitation.expires_at <= now() then
    raise exception 'invitation_expired' using errcode = 'P0001';
  end if;
  if not private.is_flat_active(v_invitation.flat_id) then
    raise exception 'flat_archived' using errcode = 'P0001';
  end if;

  insert into public.flat_members (flat_id, user_id, role)
  values (v_invitation.flat_id, v_uid, v_invitation.role)
  on conflict on constraint flat_members_pkey do nothing;
  get diagnostics v_inserted = row_count;

  update public.flat_invitations i
  set used_at = now(), used_by = v_uid
  where i.id = v_invitation.id;

  select m.role into v_role from public.flat_members m
  where m.flat_id = v_invitation.flat_id and m.user_id = v_uid;
  return query select v_invitation.flat_id, v_role, v_inserted = 0;
end;
$$;
