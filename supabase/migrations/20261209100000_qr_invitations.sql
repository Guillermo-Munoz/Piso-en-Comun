-- QR invitations: shown on the owner's phone and scanned in person, so they
-- are not bound to an email. To make up for that they are single use and
-- last one minute, and a new QR revokes the flat's previous open one. Email
-- invitations keep their email binding and seven days.

alter table public.flat_invitations alter column email drop not null;

comment on column public.flat_invitations.email is
  'Invited email, or null for a QR invitation that any confirmed account can use.';

create function public.create_qr_invitation(
  p_flat_id uuid,
  p_role public.flat_role
)
returns table (invitation_id uuid, code text, expires_at timestamptz)
language plpgsql security definer set search_path = ''
as $$
#variable_conflict use_column
declare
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

  -- One live QR per flat: concurrent requests take turns, and each new QR
  -- revokes the one before it.
  perform pg_advisory_xact_lock(hashtextextended(p_flat_id::text || ':qr', 0));

  update public.flat_invitations i
  set revoked_at = now()
  where i.flat_id = p_flat_id and i.email is null
    and i.used_at is null and i.revoked_at is null;

  v_code := private.new_invitation_code();
  insert into public.flat_invitations (flat_id, email, role, token_hash, created_by, expires_at)
  values (p_flat_id, null, p_role, private.hash_invitation_code(v_code), auth.uid(),
          now() + interval '1 minute')
  returning * into v_invitation;

  return query select v_invitation.id, v_code, v_invitation.expires_at;
end;
$$;

revoke all on function public.create_qr_invitation(uuid, public.flat_role) from public, anon;
grant execute on function public.create_qr_invitation(uuid, public.flat_role) to authenticated;

-- Same as before, except that a QR invitation (null email) skips the email
-- check. The account must still have a confirmed email.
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
  if v_invitation.email is not null and v_invitation.email <> v_email then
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
