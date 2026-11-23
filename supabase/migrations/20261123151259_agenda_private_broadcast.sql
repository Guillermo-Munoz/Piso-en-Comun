-- Realtime for the agenda moves from Postgres Changes to Broadcast with
-- authorization. Postgres Changes sends DELETE events without RLS and cannot
-- filter them, so members missed deletions and every subscriber saw the ids
-- deleted in other flats. Now each change is broadcast to a private channel
-- per flat, `flat:<flat_id>:agenda`, and an RLS policy on realtime.messages
-- lets only members of that flat listen.
-- Idempotent DDL: a failed push on the hosted project is not rolled back.

do $$
begin
  if exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'activities'
  ) then
    alter publication supabase_realtime drop table public.activities;
  end if;
end;
$$;

alter table public.activities replica identity default;

-- The flat a private agenda topic belongs to, or null for any other topic.
create or replace function private.agenda_topic_flat_id(p_topic text)
returns uuid
language sql immutable set search_path = ''
as $$
  select case
    when p_topic ~ '^flat:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}:agenda$'
    then split_part(p_topic, ':', 2)::uuid
  end
$$;

-- Whether the signed in user may listen to a private Realtime topic.
create or replace function private.can_listen_to_topic(p_topic text)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce(private.is_flat_member(private.agenda_topic_flat_id(p_topic)), false)
$$;

revoke all on function
  private.agenda_topic_flat_id(text), private.can_listen_to_topic(text)
  from public;
grant execute on function
  private.agenda_topic_flat_id(text), private.can_listen_to_topic(text)
  to authenticated;

drop policy if exists agenda_members_listen on realtime.messages;
create policy agenda_members_listen on realtime.messages
  for select to authenticated
  using (private.can_listen_to_topic((select realtime.topic())));

-- Every insert, update and delete is announced on the flat's channel.
create or replace function private.broadcast_activity_change()
returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  v_flat_id uuid := case when tg_op = 'DELETE' then old.flat_id else new.flat_id end;
begin
  perform realtime.broadcast_changes(
    'flat:' || v_flat_id::text || ':agenda',
    tg_op,
    tg_op,
    tg_table_name,
    tg_table_schema,
    new,
    old
  );
  return null;
end;
$$;

revoke all on function private.broadcast_activity_change() from public;

drop trigger if exists activities_broadcast on public.activities;
create trigger activities_broadcast
  after insert or update or delete on public.activities
  for each row execute function private.broadcast_activity_change();
