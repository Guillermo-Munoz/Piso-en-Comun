-- Account deletion (required by Google Play for apps with sign-up).
--
-- The auth user (email, password, sessions) is deleted. The profile row stays,
-- renamed to 'Cuenta eliminada', because expenses, splits, activities,
-- documents and invitations of shared flats reference it: keeping it keeps the
-- other members' balances unchanged. Flats with no other active member are
-- deleted with everything in them; their files are removed by the app through
-- the Storage API first (see account_deletion_solo_flats), because deleting
-- storage.objects rows from SQL leaves the stored blobs behind.
--
-- The DDL is idempotent: a failed push on the hosted project can be re-applied.

alter table public.profiles
  add column if not exists deleted_at timestamptz;

comment on column public.profiles.deleted_at is
  'Set when the user deleted their account. The row only keeps shared history.';

-- The profile must survive the deletion of its auth user.
alter table public.profiles
  drop constraint if exists profiles_id_fkey;

-- True when the flat has a member other than p_user_id whose account was not
-- deleted.
create or replace function private.has_other_active_member(p_flat_id uuid, p_user_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1
    from public.flat_members m
    join public.profiles p on p.id = m.user_id
    where m.flat_id = p_flat_id
      and m.user_id <> p_user_id
      and p.deleted_at is null
  );
$$;

revoke all on function private.has_other_active_member(uuid, uuid) from public;
grant execute on function private.has_other_active_member(uuid, uuid) to authenticated;

-- A member with no other active member in the flat may empty its folder even
-- when the flat is archived (flat_documents_delete requires an active flat):
-- the app does it right before delete_my_account deletes that flat.
drop policy if exists flat_documents_delete_solo_member on storage.objects;
create policy flat_documents_delete_solo_member on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'flat-documents'
    and coalesce(private.is_flat_member(private.document_flat_id(name)), false)
    and not private.has_other_active_member(private.document_flat_id(name), (select auth.uid()))
  );

-- Flats that delete_my_account will delete entirely. The app empties their
-- folder in the flat-documents bucket before calling delete_my_account.
create or replace function public.account_deletion_solo_flats()
returns setof uuid
language plpgsql stable security definer set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  return query
    select m.flat_id
    from public.flat_members m
    where m.user_id = v_uid
      and not private.has_other_active_member(m.flat_id, v_uid)
    order by m.flat_id;
end;
$$;

revoke execute on function public.account_deletion_solo_flats() from public, anon;
grant execute on function public.account_deletion_solo_flats() to authenticated;

create or replace function public.delete_my_account()
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_flat record;
  v_heir uuid;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  -- accept_invitation locks the invitation and then the flat: take the same
  -- order so a concurrent acceptance waits instead of deadlocking.
  perform 1
  from public.flat_invitations i
  where i.flat_id in (select m.flat_id from public.flat_members m where m.user_id = v_uid)
  order by i.id
  for update;

  -- Lock the caller's flats in a fixed order. Adding a member takes a key
  -- share lock on the flat, so nobody joins a flat while it is being deleted.
  perform 1
  from public.flats f
  where f.id in (select m.flat_id from public.flat_members m where m.user_id = v_uid)
  order by f.id
  for update;

  for v_flat in
    select m.flat_id, m.role
    from public.flat_members m
    where m.user_id = v_uid
    order by m.flat_id
  loop
    if not private.has_other_active_member(v_flat.flat_id, v_uid) then
      -- Expenses first: in a single cascade from flats, the check of
      -- expense_splits_participant_member runs before the splits are
      -- removed and fails.
      delete from public.expenses where flat_id = v_flat.flat_id;
      -- Cascades to members, invitations, activities and document rows.
      delete from public.flats where id = v_flat.flat_id;
      continue;
    end if;

    update public.flat_invitations
    set revoked_at = now()
    where flat_id = v_flat.flat_id
      and created_by = v_uid
      and used_at is null
      and revoked_at is null;

    if v_flat.role = 'owner' then
      select m.user_id into v_heir
      from public.flat_members m
      join public.profiles p on p.id = m.user_id
      where m.flat_id = v_flat.flat_id
        and m.user_id <> v_uid
        and p.deleted_at is null
      order by (m.role = 'editor') desc, m.joined_at, m.user_id
      limit 1;

      -- At most one owner per flat: demote before promoting.
      update public.flat_members
      set role = 'reader'
      where flat_id = v_flat.flat_id and user_id = v_uid;

      update public.flat_members
      set role = 'owner'
      where flat_id = v_flat.flat_id and user_id = v_heir;
    elsif v_flat.role = 'editor' then
      update public.flat_members
      set role = 'reader'
      where flat_id = v_flat.flat_id and user_id = v_uid;
    end if;
  end loop;

  update public.profiles
  set display_name = 'Cuenta eliminada',
      deleted_at = now()
  where id = v_uid;

  -- Removes identities, sessions and refresh tokens with it.
  delete from auth.users where id = v_uid;
end;
$$;

revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
