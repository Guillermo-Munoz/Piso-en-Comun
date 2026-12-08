-- A deleted account loses its access at once: an access token issued before
-- delete_my_account cannot read the flats it kept as reader, rename its
-- anonymized profile, listen to the agenda or create flats.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(10);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000811', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000812', 'ana@test.local', '{"display_name": "Ana"}', now());

-- Paula owns F, Ana is an editor there.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000811", "role": "authenticated"}';
select public.create_flat('00000000-0000-4000-b000-000000000811', 'Compartido', 'Calle 1', '2026-09-01', '2027-06-30');
reset role;
set local role postgres;
insert into public.flat_members (flat_id, user_id, role) values
  ('00000000-0000-4000-b000-000000000811', '00000000-0000-4000-a000-000000000812', 'editor');

-- Paula deletes her account; she stays in F as reader.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000811", "role": "authenticated"}';
select public.delete_my_account();

-- Ana adds an activity after the deletion.
reset role;
set local role postgres;
insert into public.activities (flat_id, created_by, title, date, start_time, category) values
  ('00000000-0000-4000-b000-000000000811', '00000000-0000-4000-a000-000000000812', 'Después', '2026-10-01', '10:00', 'cleaning');

-- Paula's leftover token: same claims as before the deletion.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000811", "role": "authenticated"}';
with renamed as (
  update public.profiles set display_name = 'Paula otra vez'
  where id = '00000000-0000-4000-a000-000000000811'
  returning 1
)
select is((select count(*)::int from renamed), 0,
  'a deleted account cannot rename its anonymized profile');
select is(
  (select count(*)::int from public.activities where flat_id = '00000000-0000-4000-b000-000000000811'),
  0,
  'a deleted account cannot read the flat it stayed in as reader'
);
select is(
  (select count(*)::int from public.flats where id = '00000000-0000-4000-b000-000000000811'),
  0,
  'a deleted account no longer sees the flat'
);
select is(
  (select count(*)::int from public.profiles where id = '00000000-0000-4000-a000-000000000812'),
  0,
  'a deleted account no longer sees its former flatmates'
);
select ok(
  not private.can_listen_to_topic('flat:00000000-0000-4000-b000-000000000811:agenda'),
  'a deleted account cannot listen to the flat agenda'
);
select throws_ok(
  $$select public.create_flat('00000000-0000-4000-b000-000000000812', 'Fantasma', 'Calle 2', '2026-09-01', '2027-06-30')$$,
  '42501', 'account_deleted',
  'a deleted account cannot create flats'
);

-- Ana, still active, keeps everything.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000812", "role": "authenticated"}';
select is(
  (select display_name from public.profiles where id = '00000000-0000-4000-a000-000000000811'),
  'Cuenta eliminada',
  'flatmates still see Cuenta eliminada'
);
select is(
  (select count(*)::int from public.activities where flat_id = '00000000-0000-4000-b000-000000000811'),
  1,
  'an active member still reads the flat'
);
with renamed as (
  update public.profiles set display_name = 'Ana B'
  where id = '00000000-0000-4000-a000-000000000812'
  returning 1
)
select is((select count(*)::int from renamed), 1,
  'an active account can still rename itself');
select lives_ok(
  $$select public.create_flat('00000000-0000-4000-b000-000000000813', 'De Ana', 'Calle 3', '2026-09-01', '2027-06-30')$$,
  'an active account can still create flats'
);

select * from finish();
rollback;
