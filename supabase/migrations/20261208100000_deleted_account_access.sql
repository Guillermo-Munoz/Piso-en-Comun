-- A deleted account loses its access at once.
--
-- delete_my_account removes the auth user and its sessions, but an access
-- token issued before the call stays valid until it expires (up to
-- jwt_expiry). The profile and the reader memberships of a deleted account
-- are kept on purpose, for shared history, so every check keyed only on
-- auth.uid() still let that token read its flats, rename the anonymized
-- profile and create new flats. Each of those checks now also requires the
-- caller's profile to be active.

-- True when the caller has a profile that is not deleted.
create function private.caller_is_active()
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.deleted_at is null
  )
$$;

revoke all on function private.caller_is_active() from public;
grant execute on function private.caller_is_active() to authenticated;

-- Membership checks (is_flat_member, is_flat_owner, can_write_flat, every
-- policy built on them and the Realtime listen check) go through flat_role.
create or replace function private.flat_role(p_flat_id uuid)
returns public.flat_role
language sql stable security definer set search_path = ''
as $$
  select m.role from public.flat_members m
  where m.flat_id = p_flat_id
    and m.user_id = (select auth.uid())
    and private.caller_is_active()
$$;

-- Reading flatmates' profiles and profile photos.
create or replace function private.shares_flat_with(p_user_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select private.caller_is_active() and exists (
    select 1
    from public.flat_members mine
    join public.flat_members theirs on theirs.flat_id = mine.flat_id
    where mine.user_id = (select auth.uid()) and theirs.user_id = p_user_id
  )
$$;

-- The anonymized profile can no longer be renamed with a leftover token.
-- delete_my_account runs as the table owner, so RLS does not affect it.
drop policy profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = (select auth.uid()) and deleted_at is null)
  with check (id = (select auth.uid()) and deleted_at is null);

-- Same body as before, plus the active-account check.
create or replace function public.create_flat(
  p_id uuid,
  p_title text,
  p_address text,
  p_start_date date,
  p_end_date date,
  p_description text default null
)
returns public.flats
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_flat public.flats;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if not private.caller_is_active() then
    raise exception 'account_deleted' using errcode = '42501';
  end if;
  if p_end_date < p_start_date then
    raise exception 'invalid_dates' using errcode = '22023';
  end if;

  insert into public.flats (id, title, address, start_date, end_date, description, created_by)
  values (
    p_id, btrim(p_title), btrim(p_address), p_start_date, p_end_date,
    nullif(btrim(p_description), ''), v_uid
  )
  on conflict (id) do nothing
  returning * into v_flat;

  if v_flat.id is null then
    select * into v_flat from public.flats f where f.id = p_id and f.created_by = v_uid;
    if v_flat.id is null then
      raise exception 'flat_id_taken' using errcode = '23505';
    end if;
    return v_flat;
  end if;

  insert into public.flat_members (flat_id, user_id, role)
  values (v_flat.id, v_uid, 'owner');
  return v_flat;
end;
$$;
