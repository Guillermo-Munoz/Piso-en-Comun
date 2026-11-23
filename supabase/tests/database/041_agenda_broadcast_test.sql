-- Agenda Realtime: only members may listen to a flat's private channel, and
-- every change (deletions included) is broadcast.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(8);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-0000000000f1', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-0000000000f2', 'lucia@test.local', '{"display_name": "Lucía"}', now());

select ok(
  exists (select 1 from pg_trigger where tgname = 'activities_broadcast' and not tgisinternal),
  'activity changes are broadcast by a trigger'
);
select ok(
  exists (select 1 from pg_policies
          where schemaname = 'realtime' and tablename = 'messages'
            and policyname = 'agenda_members_listen'),
  'realtime.messages has the agenda listening policy'
);

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000f1", "role": "authenticated"}';
select public.create_flat(
  '00000000-0000-4000-b000-0000000000f1', 'Piso', 'Calle Mayor 1', '2026-09-01', '2027-06-30');

select ok(
  private.can_listen_to_topic('flat:00000000-0000-4000-b000-0000000000f1:agenda'),
  'a member may listen to the flat agenda channel'
);
select ok(
  not private.can_listen_to_topic('flat:00000000-0000-4000-b000-0000000000f1:expenses'),
  'other topics of the flat are not covered by this policy'
);
select ok(
  not private.can_listen_to_topic('flat:not-a-uuid:agenda'),
  'malformed topics are rejected'
);

select lives_ok(
  $$insert into public.activities (id, flat_id, title, date, start_time, category)
    values ('00000000-0000-4000-c000-0000000000f1', '00000000-0000-4000-b000-0000000000f1',
            'Reunión', '2026-10-05', '20:00', 'meeting')$$,
  'creating an activity broadcasts it without errors'
);
select lives_ok(
  $$delete from public.activities where id = '00000000-0000-4000-c000-0000000000f1'$$,
  'deleting an activity broadcasts it without errors'
);

set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000f2", "role": "authenticated"}';
select ok(
  not private.can_listen_to_topic('flat:00000000-0000-4000-b000-0000000000f1:agenda'),
  'an outsider may not listen to the flat agenda channel'
);

select * from finish();
rollback;
