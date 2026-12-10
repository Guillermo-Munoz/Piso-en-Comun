-- App administrator: whoever runs the app sees every user and flat, blocks
-- and unblocks users, and archives, reopens or deletes flats.
--
-- The role lives in private.app_admins, which the API cannot reach: it is
-- granted only from the SQL Editor. Every admin action is a security definer
-- function that first checks the caller is an admin, so no table policy is
-- widened.
--
-- Grant the role (SQL Editor):
--   insert into private.app_admins (user_id)
--   select id from auth.users where email = '<admin email>';

create table private.app_admins (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table private.app_admins enable row level security;
revoke all on private.app_admins from public, anon, authenticated;

-- A blocked user keeps their profile and history but loses access.
alter table public.profiles add column blocked_at timestamptz;

-- Every membership check goes through caller_is_active (see
-- 20261208100000_deleted_account_access.sql), so a token issued before the
-- block stops opening flats at once. banned_until stops new sign-ins and
-- token refreshes.
create or replace function private.caller_is_active()
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid())
      and p.deleted_at is null
      and p.blocked_at is null
  )
$$;

create function private.caller_is_admin()
returns boolean
language sql stable security definer set search_path = ''
as $$
  select private.caller_is_active() and exists (
    select 1 from private.app_admins a where a.user_id = (select auth.uid())
  )
$$;

revoke all on function private.caller_is_admin() from public;
grant execute on function private.caller_is_admin() to authenticated;

create function private.require_admin()
returns void
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not private.caller_is_admin() then
    raise exception 'not_app_admin' using errcode = '42501';
  end if;
end;
$$;

revoke all on function private.require_admin() from public;
grant execute on function private.require_admin() to authenticated;

-- Whether the signed-in user is the admin; the app shows its section then.
create function public.is_app_admin()
returns boolean
language sql stable security definer set search_path = ''
as $$
  select private.caller_is_admin()
$$;

create function public.admin_overview()
returns table (
  users integer,
  blocked_users integer,
  flats integer,
  archived_flats integer,
  expenses integer
)
language plpgsql stable security definer set search_path = ''
as $$
begin
  perform private.require_admin();
  return query select
    (select count(*)::int from public.profiles p where p.deleted_at is null),
    (select count(*)::int from public.profiles p
      where p.deleted_at is null and p.blocked_at is not null),
    (select count(*)::int from public.flats),
    (select count(*)::int from public.flats f where f.archived_at is not null),
    (select count(*)::int from public.expenses);
end;
$$;

-- Every account that was not deleted, newest first.
create function public.admin_users()
returns table (
  id uuid,
  display_name text,
  email text,
  created_at timestamptz,
  blocked_at timestamptz,
  is_admin boolean,
  flat_count integer
)
language plpgsql stable security definer set search_path = ''
as $$
begin
  perform private.require_admin();
  return query
  select p.id, p.display_name, u.email::text, u.created_at, p.blocked_at,
    exists (select 1 from private.app_admins a where a.user_id = p.id),
    (select count(*)::int from public.flat_members m where m.user_id = p.id)
  from public.profiles p
  join auth.users u on u.id = p.id
  where p.deleted_at is null
  order by u.created_at desc;
end;
$$;

-- Every flat, newest first.
create function public.admin_flats()
returns table (
  id uuid,
  title text,
  owner_name text,
  member_count integer,
  archived_at timestamptz,
  created_at timestamptz
)
language plpgsql stable security definer set search_path = ''
as $$
begin
  perform private.require_admin();
  return query
  select f.id, f.title,
    (select p.display_name from public.flat_members m
      join public.profiles p on p.id = m.user_id
      where m.flat_id = f.id and m.role = 'owner' limit 1),
    (select count(*)::int from public.flat_members m where m.flat_id = f.id),
    f.archived_at, f.created_at
  from public.flats f
  order by f.created_at desc;
end;
$$;

create function public.admin_set_user_blocked(p_user_id uuid, p_blocked boolean)
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.require_admin();
  if p_user_id = (select auth.uid()) then
    raise exception 'cannot_block_self';
  end if;
  if exists (select 1 from private.app_admins a where a.user_id = p_user_id) then
    raise exception 'cannot_block_admin';
  end if;

  update public.profiles p
  set blocked_at = case when p_blocked then coalesce(p.blocked_at, now()) end
  where p.id = p_user_id and p.deleted_at is null;
  if not found then
    raise exception 'user_not_found';
  end if;

  -- Auth cannot load a user banned until 'infinity'; a far date works.
  update auth.users u
  set banned_until = case when p_blocked then now() + interval '100 years' end
  where u.id = p_user_id;
end;
$$;

create function public.admin_set_flat_archived(p_flat_id uuid, p_archived boolean)
returns public.flats
language plpgsql security definer set search_path = ''
as $$
declare
  v_flat public.flats;
begin
  perform private.require_admin();
  update public.flats f
  set archived_at = case when p_archived then coalesce(f.archived_at, now()) end
  where f.id = p_flat_id
  returning * into v_flat;
  if v_flat.id is null then
    raise exception 'flat_not_found';
  end if;
  return v_flat;
end;
$$;

-- Removes the flat and everything in it. Expense splits reference the
-- members, so the expenses go first. Files in storage are left behind.
create function public.admin_delete_flat(p_flat_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.require_admin();
  delete from public.expenses e where e.flat_id = p_flat_id;
  delete from public.flats f where f.id = p_flat_id;
  if not found then
    raise exception 'flat_not_found';
  end if;
end;
$$;

revoke all on function
  public.is_app_admin(),
  public.admin_overview(),
  public.admin_users(),
  public.admin_flats(),
  public.admin_set_user_blocked(uuid, boolean),
  public.admin_set_flat_archived(uuid, boolean),
  public.admin_delete_flat(uuid)
  from public, anon;
grant execute on function
  public.is_app_admin(),
  public.admin_overview(),
  public.admin_users(),
  public.admin_flats(),
  public.admin_set_user_blocked(uuid, boolean),
  public.admin_set_flat_archived(uuid, boolean),
  public.admin_delete_flat(uuid)
  to authenticated;
