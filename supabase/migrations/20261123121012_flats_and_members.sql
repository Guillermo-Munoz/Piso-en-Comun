-- Flats (periods of shared living), their members and the permission
-- helpers every later policy reuses.

create type public.flat_role as enum ('owner', 'editor', 'reader');

create table public.flats (
  id uuid primary key default gen_random_uuid(),
  title text not null
    constraint flats_title_length check (char_length(btrim(title)) between 1 and 80),
  address text not null
    constraint flats_address_length check (char_length(btrim(address)) between 1 and 160),
  start_date date not null,
  end_date date not null,
  description text
    constraint flats_description_length
    check (description is null or char_length(description) <= 500),
  archived_at timestamptz,
  created_by uuid not null references public.profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint flats_dates_order check (end_date >= start_date)
);

comment on table public.flats is
  'A flat or period of shared living. Created through public.create_flat.';

create trigger flats_touch_updated_at
  before update on public.flats
  for each row execute function private.touch_updated_at();

create table public.flat_members (
  flat_id uuid not null references public.flats (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  role public.flat_role not null,
  joined_at timestamptz not null default now(),
  -- An account appears at most once per flat.
  primary key (flat_id, user_id)
);

-- Exactly one owner per flat: the creator.
create unique index flat_members_one_owner
  on public.flat_members (flat_id) where role = 'owner';
create index flat_members_user_id_idx on public.flat_members (user_id);

-- ---------------------------------------------------------------------------
-- Permission helpers. Policies and functions all call these, so each rule
-- lives in one place. SECURITY DEFINER lets them read flat_members without
-- triggering flat_members' own policies (which would recurse forever).
-- They live in `private`, which the Data API does not expose.
-- ---------------------------------------------------------------------------
grant usage on schema private to authenticated;

create function private.flat_role(p_flat_id uuid)
returns public.flat_role
language sql stable security definer set search_path = ''
as $$
  select m.role from public.flat_members m
  where m.flat_id = p_flat_id and m.user_id = (select auth.uid())
$$;

create function private.is_flat_member(p_flat_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$ select private.flat_role(p_flat_id) is not null $$;

create function private.is_flat_owner(p_flat_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$ select coalesce(private.flat_role(p_flat_id) = 'owner', false) $$;

create function private.is_flat_active(p_flat_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$ select exists (select 1 from public.flats f where f.id = p_flat_id and f.archived_at is null) $$;

-- Owners and editors may create content while the flat is not archived.
create function private.can_write_flat(p_flat_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce(private.flat_role(p_flat_id) in ('owner', 'editor'), false)
     and private.is_flat_active(p_flat_id)
$$;

create function private.shares_flat_with(p_user_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1
    from public.flat_members mine
    join public.flat_members theirs on theirs.flat_id = mine.flat_id
    where mine.user_id = (select auth.uid()) and theirs.user_id = p_user_id
  )
$$;

revoke all on function
  private.flat_role(uuid), private.is_flat_member(uuid), private.is_flat_owner(uuid),
  private.is_flat_active(uuid), private.can_write_flat(uuid), private.shares_flat_with(uuid)
  from public;
grant execute on function
  private.flat_role(uuid), private.is_flat_member(uuid), private.is_flat_owner(uuid),
  private.is_flat_active(uuid), private.can_write_flat(uuid), private.shares_flat_with(uuid)
  to authenticated;

-- ---------------------------------------------------------------------------
-- Privileges and row level security
-- ---------------------------------------------------------------------------
revoke all on public.flats, public.flat_members from anon, authenticated;
grant select on public.flats, public.flat_members to authenticated;
-- General data only: archived_at changes through set_flat_archived, and
-- rows are created through create_flat (flat and owner together).
grant update (title, address, start_date, end_date, description)
  on public.flats to authenticated;

alter table public.flats enable row level security;
alter table public.flat_members enable row level security;

create policy flats_select_member on public.flats
  for select to authenticated
  using (private.is_flat_member(id));

create policy flats_update_owner_active on public.flats
  for update to authenticated
  using (private.is_flat_owner(id) and archived_at is null)
  with check (private.is_flat_owner(id) and archived_at is null);

create policy flat_members_select_member on public.flat_members
  for select to authenticated
  using (private.is_flat_member(flat_id));

-- Flatmates can see each other's display name.
drop policy profiles_select_own on public.profiles;
create policy profiles_select_self_or_flatmate on public.profiles
  for select to authenticated
  using (id = (select auth.uid()) or private.shares_flat_with(id));

-- ---------------------------------------------------------------------------
-- Operations that touch several rows atomically
-- ---------------------------------------------------------------------------

-- Creates a flat and makes the caller its owner in one transaction.
-- The client generates p_id, so a retried request (double tap, network
-- retry) returns the flat it already created instead of a duplicate.
create function public.create_flat(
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

-- Archives or reactivates a flat. Only its owner may do it.
create function public.set_flat_archived(p_flat_id uuid, p_archived boolean)
returns public.flats
language plpgsql security definer set search_path = ''
as $$
declare
  v_flat public.flats;
begin
  if not private.is_flat_owner(p_flat_id) then
    raise exception 'not_flat_owner' using errcode = '42501';
  end if;

  update public.flats f
  set archived_at = case when p_archived then coalesce(f.archived_at, now()) end
  where f.id = p_flat_id
  returning * into v_flat;
  return v_flat;
end;
$$;

revoke all on function
  public.create_flat(uuid, text, text, date, date, text),
  public.set_flat_archived(uuid, boolean)
  from public, anon;
grant execute on function
  public.create_flat(uuid, text, text, date, date, text),
  public.set_flat_archived(uuid, boolean)
  to authenticated;
