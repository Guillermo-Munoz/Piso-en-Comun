-- Admin dashboard: statistics for the overview, richer user and flat lists,
-- and an audit log of every moderation action. Everything stays behind
-- private.require_admin (see 20261210100000_app_admin.sql).

create table private.admin_audit (
  id bigint generated always as identity primary key,
  actor_id uuid references auth.users (id) on delete set null,
  action text not null
    constraint admin_audit_action check (action in
      ('block_user', 'unblock_user', 'archive_flat', 'reopen_flat', 'delete_flat')),
  target_id uuid not null,
  -- Kept as text: a deleted flat or user no longer has a name to join.
  target_label text not null,
  created_at timestamptz not null default clock_timestamp()
);

alter table private.admin_audit enable row level security;
revoke all on private.admin_audit from public, anon, authenticated;

create function private.log_admin_action(
  p_action text,
  p_target_id uuid,
  p_target_label text
)
returns void
language sql security definer set search_path = ''
as $$
  insert into private.admin_audit (actor_id, action, target_id, target_label)
  values ((select auth.uid()), p_action, p_target_id, coalesce(p_target_label, '—'));
$$;

revoke all on function private.log_admin_action(text, uuid, text) from public, anon, authenticated;

-- Same rules as before, now logged.
create or replace function public.admin_set_user_blocked(p_user_id uuid, p_blocked boolean)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_name text;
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
  where p.id = p_user_id and p.deleted_at is null
  returning p.display_name into v_name;
  if not found then
    raise exception 'user_not_found';
  end if;

  -- Auth cannot load a user banned until 'infinity'; a far date works.
  update auth.users u
  set banned_until = case when p_blocked then now() + interval '100 years' end
  where u.id = p_user_id;

  perform private.log_admin_action(
    case when p_blocked then 'block_user' else 'unblock_user' end, p_user_id, v_name);
end;
$$;

create or replace function public.admin_set_flat_archived(p_flat_id uuid, p_archived boolean)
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
  perform private.log_admin_action(
    case when p_archived then 'archive_flat' else 'reopen_flat' end, v_flat.id, v_flat.title);
  return v_flat;
end;
$$;

create or replace function public.admin_delete_flat(p_flat_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_title text;
begin
  perform private.require_admin();
  select f.title into v_title from public.flats f where f.id = p_flat_id;
  if v_title is null then
    raise exception 'flat_not_found';
  end if;
  -- Expense splits reference the members, so the expenses go first.
  delete from public.expenses e where e.flat_id = p_flat_id;
  delete from public.flats f where f.id = p_flat_id;
  perform private.log_admin_action('delete_flat', p_flat_id, v_title);
end;
$$;

-- Figures for the overview. Months run from eleven months ago to this one.
create function public.admin_stats()
returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  v_this_month date := date_trunc('month', current_date)::date;
begin
  perform private.require_admin();
  return jsonb_build_object(
    'users_total', (select count(*) from public.profiles p where p.deleted_at is null),
    'users_new_30d', (select count(*) from auth.users u
      where u.created_at >= now() - interval '30 days'),
    'users_new_prev_30d', (select count(*) from auth.users u
      where u.created_at >= now() - interval '60 days'
        and u.created_at < now() - interval '30 days'),
    'users_blocked', (select count(*) from public.profiles p
      where p.deleted_at is null and p.blocked_at is not null),
    'flats_total', (select count(*) from public.flats),
    'flats_active', (select count(*) from public.flats f
      where f.archived_at is null and f.start_date <= current_date),
    'flats_upcoming', (select count(*) from public.flats f
      where f.archived_at is null and f.start_date > current_date),
    'flats_archived', (select count(*) from public.flats f where f.archived_at is not null),
    'issues_open', (select count(*) from public.flat_issues i where i.status = 'pending'),
    'expenses_total', (select count(*) from public.expenses),
    'expenses_month_cents', (select coalesce(sum(e.amount_cents), 0) from public.expenses e
      where e.date >= v_this_month),
    'expenses_prev_month_cents', (select coalesce(sum(e.amount_cents), 0) from public.expenses e
      where e.date >= (v_this_month - interval '1 month')::date and e.date < v_this_month),
    'signups_by_month', (
      select jsonb_agg(jsonb_build_object('month', m.month, 'count', coalesce(s.n, 0))
        order by m.month)
      from (select (v_this_month - make_interval(months => k))::date as month
            from generate_series(0, 11) k) m
      left join (select date_trunc('month', u.created_at)::date as month, count(*) as n
                 from auth.users u group by 1) s on s.month = m.month),
    'expenses_by_month', (
      select jsonb_agg(jsonb_build_object('month', m.month, 'cents', coalesce(s.cents, 0))
        order by m.month)
      from (select (v_this_month - make_interval(months => k))::date as month
            from generate_series(0, 11) k) m
      left join (select date_trunc('month', e.date)::date as month, sum(e.amount_cents) as cents
                 from public.expenses e group by 1) s on s.month = m.month)
  );
end;
$$;

-- The lists gain columns, so their return types change.
drop function public.admin_users();
create function public.admin_users()
returns table (
  id uuid,
  display_name text,
  email text,
  created_at timestamptz,
  last_sign_in_at timestamptz,
  blocked_at timestamptz,
  is_admin boolean,
  flat_count integer
)
language plpgsql stable security definer set search_path = ''
as $$
begin
  perform private.require_admin();
  return query
  select p.id, p.display_name, u.email::text, u.created_at, u.last_sign_in_at, p.blocked_at,
    exists (select 1 from private.app_admins a where a.user_id = p.id),
    (select count(*)::int from public.flat_members m where m.user_id = p.id)
  from public.profiles p
  join auth.users u on u.id = p.id
  where p.deleted_at is null
  order by u.created_at desc;
end;
$$;

drop function public.admin_flats();
create function public.admin_flats()
returns table (
  id uuid,
  title text,
  owner_name text,
  member_count integer,
  expense_count integer,
  expense_cents bigint,
  start_date date,
  end_date date,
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
    (select count(*)::int from public.expenses e where e.flat_id = f.id),
    (select coalesce(sum(e.amount_cents), 0)::bigint from public.expenses e where e.flat_id = f.id),
    f.start_date, f.end_date, f.archived_at, f.created_at
  from public.flats f
  order by f.created_at desc;
end;
$$;

-- Moderation history, newest first.
create function public.admin_audit_log(p_limit integer default 100)
returns table (
  created_at timestamptz,
  actor_name text,
  action text,
  target_label text
)
language plpgsql stable security definer set search_path = ''
as $$
begin
  perform private.require_admin();
  return query
  select a.created_at, p.display_name, a.action, a.target_label
  from private.admin_audit a
  left join public.profiles p on p.id = a.actor_id
  order by a.id desc
  limit least(greatest(p_limit, 1), 500);
end;
$$;

revoke all on function
  public.admin_stats(),
  public.admin_users(),
  public.admin_flats(),
  public.admin_audit_log(integer)
  from public, anon;
grant execute on function
  public.admin_stats(),
  public.admin_users(),
  public.admin_flats(),
  public.admin_audit_log(integer)
  to authenticated;
