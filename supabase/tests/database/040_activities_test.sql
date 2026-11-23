-- Agenda: author based permissions, period and time rules, archived flats,
-- flat date changes and the Realtime publication.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(22);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-0000000000e1', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-0000000000e2', 'ana@test.local', '{"display_name": "Ana"}', now()),
  ('00000000-0000-4000-a000-0000000000e3', 'marcos@test.local', '{"display_name": "Marcos"}', now()),
  ('00000000-0000-4000-a000-0000000000e4', 'lucia@test.local', '{"display_name": "Lucía"}', now());

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000e1", "role": "authenticated"}';
select public.create_flat(
  '00000000-0000-4000-b000-0000000000e1', 'Piso', 'Calle Mayor 1', '2026-09-01', '2027-06-30');

reset role;
set local role postgres;
insert into public.flat_members (flat_id, user_id, role) values
  ('00000000-0000-4000-b000-0000000000e1', '00000000-0000-4000-a000-0000000000e2', 'editor'),
  ('00000000-0000-4000-b000-0000000000e1', '00000000-0000-4000-a000-0000000000e3', 'reader');

select ok(
  not exists (select 1 from pg_publication_tables
              where pubname = 'supabase_realtime' and tablename = 'activities'),
  'activities use private Broadcast, not Postgres Changes'
);

-- Paula (owner) adds a cleaning shift.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000e1", "role": "authenticated"}';
select lives_ok(
  $$insert into public.activities (id, flat_id, title, date, start_time, category)
    values ('00000000-0000-4000-c000-0000000000e1', '00000000-0000-4000-b000-0000000000e1',
            'Limpieza cocina', '2026-10-05', '10:00', 'cleaning')$$,
  'the owner creates an activity'
);

-- Acceptance: "Ana, como editora, añade la visita del fontanero".
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000e2", "role": "authenticated"}';
select lives_ok(
  $$insert into public.activities (id, flat_id, title, date, start_time, end_time, category, area, notes)
    values ('00000000-0000-4000-c000-0000000000e2', '00000000-0000-4000-b000-0000000000e1',
            'Visita del fontanero', '2026-10-06', '17:00', '18:00', 'technician', 'Baño',
            'Dejar libre el acceso al contador')$$,
  'an editor creates an activity'
);
select is(
  (select created_by from public.activities where id = '00000000-0000-4000-c000-0000000000e2'),
  '00000000-0000-4000-a000-0000000000e2'::uuid,
  'the author is recorded'
);

-- Acceptance: "Ana, como autora de la visita, cambia su hora".
with changed as (
  update public.activities set start_time = '18:00', end_time = '19:00'
  where id = '00000000-0000-4000-c000-0000000000e2' returning 1
)
select is((select count(*)::int from changed), 1, 'the author changes the time of her activity');
with changed as (
  update public.activities set title = 'Cambiado por Ana'
  where id = '00000000-0000-4000-c000-0000000000e1' returning 1
)
select is((select count(*)::int from changed), 0, 'an editor cannot edit someone else''s activity');
with removed as (
  delete from public.activities where id = '00000000-0000-4000-c000-0000000000e1' returning 1
)
select is((select count(*)::int from removed), 0, 'an editor cannot delete someone else''s activity');

select throws_ok(
  $$insert into public.activities (flat_id, title, date, start_time, category)
    values ('00000000-0000-4000-b000-0000000000e1', 'Fuera', '2027-07-01', '10:00', 'meeting')$$,
  'P0001', 'activity_outside_period',
  'an activity outside the flat period is rejected'
);
select throws_ok(
  $$insert into public.activities (flat_id, title, date, start_time, end_time, category)
    values ('00000000-0000-4000-b000-0000000000e1', 'Al revés', '2026-10-07', '12:00', '11:00', 'meeting')$$,
  '23514', null,
  'the end time must be after the start time'
);
select throws_ok(
  $$insert into public.activities (flat_id, created_by, title, date, start_time, category)
    values ('00000000-0000-4000-b000-0000000000e1', '00000000-0000-4000-a000-0000000000e1',
            'Suplantando', '2026-10-07', '12:00', 'meeting')$$,
  '42501', null,
  'nobody can create an activity in someone else''s name'
);

-- Acceptance: "Marcos, como lector, intenta actualizar una actividad
-- directamente contra Supabase".
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000e3", "role": "authenticated"}';
select is((select count(*)::int from public.activities), 2, 'a reader sees the agenda');
with changed as (
  update public.activities set start_time = '08:00'
  where id = '00000000-0000-4000-c000-0000000000e2' returning 1
)
select is((select count(*)::int from changed), 0, 'a reader''s direct update is rejected');
select throws_ok(
  $$insert into public.activities (flat_id, title, date, start_time, category)
    values ('00000000-0000-4000-b000-0000000000e1', 'Del lector', '2026-10-07', '12:00', 'meeting')$$,
  '42501', null,
  'a reader cannot create activities'
);

set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000e4", "role": "authenticated"}';
select is((select count(*)::int from public.activities), 0, 'an outsider sees no activities');

reset role;
set local role postgres;
select is(
  (select start_time from public.activities where id = '00000000-0000-4000-c000-0000000000e2'),
  '18:00'::time,
  'the activity keeps its data after the reader''s attempt'
);

-- The owner edits any activity, and the flat dates protect the agenda.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000e1", "role": "authenticated"}';
with changed as (
  update public.activities set notes = 'Avisar al portero'
  where id = '00000000-0000-4000-c000-0000000000e2' returning 1
)
select is((select count(*)::int from changed), 1, 'the owner edits any activity');
select throws_ok(
  $$update public.flats set end_date = '2026-10-05'
    where id = '00000000-0000-4000-b000-0000000000e1'$$,
  'P0001', 'flat_dates_exclude_activities',
  'flat dates that leave activities outside are rejected'
);
with changed as (
  update public.flats set end_date = '2026-10-06'
  where id = '00000000-0000-4000-b000-0000000000e1' returning 1
)
select is((select count(*)::int from changed), 1, 'flat dates that keep every activity inside are accepted');

-- Acceptance: "Paula archiva el piso mientras Ana tiene abierto un
-- formulario de actividad".
select public.set_flat_archived('00000000-0000-4000-b000-0000000000e1', true);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000e2", "role": "authenticated"}';
select throws_ok(
  $$insert into public.activities (flat_id, title, date, start_time, category)
    values ('00000000-0000-4000-b000-0000000000e1', 'Compra', '2026-10-06', '12:00', 'shopping')$$,
  'P0001', 'flat_archived',
  'saving an activity in an archived flat explains why it failed'
);
with changed as (
  update public.activities set title = 'Tras archivar'
  where id = '00000000-0000-4000-c000-0000000000e2' returning 1
)
select is((select count(*)::int from changed), 0, 'an archived flat''s activities cannot change');
select is((select count(*)::int from public.activities), 2, 'the agenda stays intact and readable');

-- Ana deletes her own activity once the flat is active again.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000e1", "role": "authenticated"}';
select public.set_flat_archived('00000000-0000-4000-b000-0000000000e1', false);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000e2", "role": "authenticated"}';
with removed as (
  delete from public.activities where id = '00000000-0000-4000-c000-0000000000e2' returning 1
)
select is((select count(*)::int from removed), 1, 'an editor deletes her own activity');

select * from finish();
rollback;
