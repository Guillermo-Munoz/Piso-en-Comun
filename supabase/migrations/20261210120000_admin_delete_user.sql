-- The app administrator may delete a user account. It does exactly what the
-- user deleting their own account does (20261201090000_account_deletion.sql):
-- shared flats keep their data and pass to another member, flats with no other
-- active member are deleted, the profile stays renamed 'Cuenta eliminada' and
-- the auth user goes. That body now lives in private.delete_account so both
-- paths share it. Files of deleted solo flats stay in storage, as with
-- admin_delete_flat: SQL cannot remove stored blobs on a hosted project.

alter table private.admin_audit drop constraint admin_audit_action;
alter table private.admin_audit add constraint admin_audit_action check (action in
  ('block_user', 'unblock_user', 'delete_user', 'archive_flat', 'reopen_flat', 'delete_flat'));

create or replace function private.delete_account(v_uid uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_flat record;
  v_heir uuid;
begin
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

revoke all on function private.delete_account(uuid) from public, anon, authenticated;

create or replace function public.delete_my_account()
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  perform private.delete_account(v_uid);
end;
$$;

revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

create or replace function public.admin_delete_user(p_user_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_name text;
begin
  perform private.require_admin();
  if p_user_id = (select auth.uid()) then
    raise exception 'cannot_delete_self';
  end if;
  if exists (select 1 from private.app_admins a where a.user_id = p_user_id) then
    raise exception 'cannot_delete_admin';
  end if;

  select p.display_name into v_name
  from public.profiles p
  where p.id = p_user_id and p.deleted_at is null
  for update;
  if not found then
    raise exception 'user_not_found';
  end if;

  -- Logged first, while the profile still has its name.
  perform private.log_admin_action('delete_user', p_user_id, v_name);
  perform private.delete_account(p_user_id);
end;
$$;

revoke execute on function public.admin_delete_user(uuid) from public, anon;
grant execute on function public.admin_delete_user(uuid) to authenticated;
