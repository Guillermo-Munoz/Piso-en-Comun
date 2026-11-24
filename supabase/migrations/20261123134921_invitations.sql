-- Invitations: single-use codes, valid for seven days, bound to the invited
-- email. Plus role changes by the owner.

-- IF NOT EXISTS / OR REPLACE: a first push of this migration failed halfway
-- on the hosted project, so it must also apply over that partial state.
create table if not exists public.flat_invitations (
  id uuid primary key default gen_random_uuid(),
  flat_id uuid not null references public.flats (id) on delete cascade,
  email text not null
    constraint flat_invitations_email_normalized
    check (email = lower(btrim(email)) and email like '%_@_%'),
  role public.flat_role not null
    constraint flat_invitations_role_not_owner check (role <> 'owner'),
  -- Only the SHA-256 of the code is stored: a database leak does not leak
  -- usable codes.
  token_hash text not null unique,
  created_by uuid not null references public.profiles (id),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '7 days',
  used_at timestamptz,
  used_by uuid references public.profiles (id),
  revoked_at timestamptz,
  constraint flat_invitations_used_consistent
    check ((used_at is null) = (used_by is null)),
  constraint flat_invitations_used_or_revoked
    check (used_at is null or revoked_at is null)
);

comment on table public.flat_invitations is
  'Invitations to join a flat. Created, accepted and revoked through functions.';

-- At most one open (unused, unrevoked) invitation per email and flat: a new
-- invitation replaces the previous one.
create unique index if not exists flat_invitations_one_open
  on public.flat_invitations (flat_id, email)
  where used_at is null and revoked_at is null;

revoke all on public.flat_invitations from anon, authenticated;
grant select on public.flat_invitations to authenticated;
alter table public.flat_invitations enable row level security;

-- Only the owner sees the invitations of a flat (and their status).
drop policy if exists flat_invitations_select_owner on public.flat_invitations;
create policy flat_invitations_select_owner on public.flat_invitations
  for select to authenticated
  using (private.is_flat_owner(flat_id));

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

-- Codes are typed by people: upper case, no separators, and an alphabet
-- without look-alike characters (0/O, 1/I/L).
create or replace function private.normalize_invitation_code(p_code text)
returns text
language sql immutable set search_path = ''
as $$ select upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g')) $$;

create or replace function private.hash_invitation_code(p_code text)
returns text
language sql immutable set search_path = ''
as $$
  select encode(
    extensions.digest(private.normalize_invitation_code(p_code), 'sha256'),
    'hex'
  )
$$;

create or replace function private.new_invitation_code()
returns text
language plpgsql volatile set search_path = ''
as $$
declare
  v_alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  v_bytes bytea := extensions.gen_random_bytes(10);
  v_code text := '';
begin
  -- 10 characters from 31 symbols: about 49 bits, enough for a code that
  -- also needs the invited account and expires in a week.
  for i in 0..9 loop
    v_code := v_code || substr(v_alphabet, (get_byte(v_bytes, i) % 31) + 1, 1);
  end loop;
  return substr(v_code, 1, 5) || '-' || substr(v_code, 6, 5);
end;
$$;

revoke all on function
  private.normalize_invitation_code(text),
  private.hash_invitation_code(text),
  private.new_invitation_code()
  from public;

-- ---------------------------------------------------------------------------
-- Functions
-- ---------------------------------------------------------------------------

-- Creates an invitation and returns its code once; only the hash is kept.
-- An open invitation for the same email is revoked and replaced.
create function public.create_invitation(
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

-- Accepts an invitation for the signed in account. Membership and the use
-- of the invitation are written in the same transaction. The row lock makes
-- two simultaneous requests from the same account run one after the other:
-- the second finds the invitation already used by that account and returns
-- the existing membership instead of failing or duplicating it.
create function public.accept_invitation(p_code text)
returns table (flat_id uuid, role public.flat_role, already_member boolean)
language plpgsql security definer set search_path = ''
as $$
#variable_conflict use_column
declare
  v_uid uuid := auth.uid();
  v_email text := lower(auth.jwt() ->> 'email');
  v_invitation public.flat_invitations;
  v_role public.flat_role;
  v_inserted int;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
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

create function public.revoke_invitation(p_invitation_id uuid)
returns public.flat_invitations
language plpgsql security definer set search_path = ''
as $$
declare
  v_invitation public.flat_invitations;
begin
  select * into v_invitation from public.flat_invitations i
  where i.id = p_invitation_id for update;

  if v_invitation.id is null or not private.is_flat_owner(v_invitation.flat_id) then
    raise exception 'not_flat_owner' using errcode = '42501';
  end if;
  if not private.is_flat_active(v_invitation.flat_id) then
    raise exception 'flat_archived' using errcode = 'P0001';
  end if;
  if v_invitation.used_at is not null then
    raise exception 'invitation_used' using errcode = 'P0001';
  end if;

  update public.flat_invitations i
  set revoked_at = coalesce(i.revoked_at, now())
  where i.id = p_invitation_id
  returning * into v_invitation;
  return v_invitation;
end;
$$;

-- Changes another member's role between editor and reader. RLS reads the
-- role on every request, so the change applies to the member's next write
-- even if their screen still shows the old permissions.
create function public.change_member_role(
  p_flat_id uuid,
  p_user_id uuid,
  p_role public.flat_role
)
returns public.flat_members
language plpgsql security definer set search_path = ''
as $$
declare
  v_member public.flat_members;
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

  update public.flat_members m
  set role = p_role
  where m.flat_id = p_flat_id and m.user_id = p_user_id and m.role <> 'owner'
  returning * into v_member;

  if v_member.user_id is null then
    raise exception 'member_not_found' using errcode = 'P0001';
  end if;
  return v_member;
end;
$$;

revoke all on function
  public.create_invitation(uuid, text, public.flat_role),
  public.accept_invitation(text),
  public.revoke_invitation(uuid),
  public.change_member_role(uuid, uuid, public.flat_role)
  from public, anon;
grant execute on function
  public.create_invitation(uuid, text, public.flat_role),
  public.accept_invitation(text),
  public.revoke_invitation(uuid),
  public.change_member_role(uuid, uuid, public.flat_role)
  to authenticated;
