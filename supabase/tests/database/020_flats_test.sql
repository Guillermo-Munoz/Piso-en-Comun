-- Flats and members: atomic creation, roles, archiving and RLS.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(24);

insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-4000-a000-0000000000a1', 'paula@test.local', '{"display_name": "Paula"}'),
  ('00000000-0000-4000-a000-0000000000a2', 'ana@test.local', '{"display_name": "Ana"}'),
  ('00000000-0000-4000-a000-0000000000a3', 'marcos@test.local', '{"display_name": "Marcos"}'),
  ('00000000-0000-4000-a000-0000000000a4', 'lucia@test.local', '{"display_name": "Lucía"}');

-- Acceptance: "Paula crea el periodo de convivencia de su piso".
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000a1", "role": "authenticated"}';

select is(
  (select title from public.create_flat(
    '00000000-0000-4000-b000-000000000001', '  Piso Lavapiés  ', 'Calle Mayor 1, Madrid',
    '2026-09-01', '2027-06-30', 'Curso 2026-2027')),
  'Piso Lavapiés',
  'create_flat returns the new flat with a trimmed title'
);
select is(
  (select role::text from public.flat_members
   where flat_id = '00000000-0000-4000-b000-000000000001'
     and user_id = '00000000-0000-4000-a000-0000000000a1'),
  'owner',
  'the creator is registered as owner'
);
select is(
  (select count(*)::int from public.flats),
  1,
  'the new flat appears in the creator''s list'
);

select lives_ok(
  $$select public.create_flat(
    '00000000-0000-4000-b000-000000000001', 'Piso Lavapiés', 'Calle Mayor 1, Madrid',
    '2026-09-01', '2027-06-30')$$,
  'retrying create_flat with the same id succeeds'
);
select is(
  (select count(*)::int from public.flat_members
   where flat_id = '00000000-0000-4000-b000-000000000001'),
  1,
  'the retry does not duplicate the flat or the owner'
);
select throws_ok(
  $$select public.create_flat(
    '00000000-0000-4000-b000-000000000002', 'Mal', 'Calle', '2027-01-01', '2026-01-01')$$,
  '22023',
  'invalid_dates',
  'an end date before the start date is rejected'
);
select throws_ok(
  $$insert into public.flat_members (flat_id, user_id, role)
    values ('00000000-0000-4000-b000-000000000001', '00000000-0000-4000-a000-0000000000a4', 'editor')$$,
  '42501',
  null,
  'members cannot be added directly, even by the owner'
);

set local role anon;
select throws_ok(
  $$select public.create_flat(
    '00000000-0000-4000-b000-000000000003', 'X', 'Y', '2026-01-01', '2026-02-01')$$,
  '42501',
  null,
  'anonymous requests cannot create flats'
);

-- Ana joins as editor and Marcos as reader (invitations arrive in phase 4).
reset role;
set local role postgres;
insert into public.flat_members (flat_id, user_id, role) values
  ('00000000-0000-4000-b000-000000000001', '00000000-0000-4000-a000-0000000000a2', 'editor'),
  ('00000000-0000-4000-b000-000000000001', '00000000-0000-4000-a000-0000000000a3', 'reader');

select throws_ok(
  $$update public.flat_members set role = 'owner'
    where user_id = '00000000-0000-4000-a000-0000000000a2'$$,
  '23505',
  null,
  'a flat cannot have two owners'
);

-- Ana (editor)
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000a2", "role": "authenticated"}';

select is((select count(*)::int from public.flats), 1, 'a member sees the flat');
select is((select count(*)::int from public.flat_members), 3, 'a member sees every member');
select is(
  (select count(*)::int from public.profiles),
  3,
  'a member sees the profiles of their flatmates'
);
with changed as (
  update public.flats set title = 'Editado por Ana'
  where id = '00000000-0000-4000-b000-000000000001' returning 1
)
select is((select count(*)::int from changed), 0, 'an editor cannot edit the flat data');
select throws_ok(
  $$select public.set_flat_archived('00000000-0000-4000-b000-000000000001', true)$$,
  '42501',
  'not_flat_owner',
  'an editor cannot archive the flat'
);

-- Marcos (reader)
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000a3", "role": "authenticated"}';
with changed as (
  update public.flats set title = 'Editado por Marcos'
  where id = '00000000-0000-4000-b000-000000000001' returning 1
)
select is((select count(*)::int from changed), 0, 'a reader cannot edit the flat data');

-- Lucía (outsider)
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000a4", "role": "authenticated"}';
select is((select count(*)::int from public.flats), 0, 'an outsider does not see the flat');
select is((select count(*)::int from public.flat_members), 0, 'an outsider does not see its members');
select is((select count(*)::int from public.profiles), 1, 'an outsider only sees their own profile');

-- Paula (owner)
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000a1", "role": "authenticated"}';
with changed as (
  update public.flats set title = 'Piso Lavapiés 2026'
  where id = '00000000-0000-4000-b000-000000000001' returning 1
)
select is((select count(*)::int from changed), 1, 'the owner edits the flat data');
select throws_ok(
  $$update public.flats set archived_at = now()
    where id = '00000000-0000-4000-b000-000000000001'$$,
  '42501',
  null,
  'archived_at can only change through set_flat_archived'
);
select isnt(
  (select archived_at from public.set_flat_archived('00000000-0000-4000-b000-000000000001', true)),
  null,
  'the owner archives the flat'
);
with changed as (
  update public.flats set title = 'Cambio en archivado'
  where id = '00000000-0000-4000-b000-000000000001' returning 1
)
select is((select count(*)::int from changed), 0, 'an archived flat cannot be edited');

-- Ana still reads the archived flat.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000a2", "role": "authenticated"}';
select is((select count(*)::int from public.flats), 1, 'members keep read access to an archived flat');

set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000a1", "role": "authenticated"}';
select is(
  (select archived_at from public.set_flat_archived('00000000-0000-4000-b000-000000000001', false)),
  null,
  'the owner reactivates the flat'
);

select * from finish();
rollback;
