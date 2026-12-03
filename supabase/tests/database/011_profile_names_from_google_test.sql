-- Profiles of accounts created with Google: the signup trigger takes the
-- name Google sends instead of the part of the email before the @.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(4);

insert into auth.users (id, email, raw_user_meta_data) values
  -- Google sends full_name and name.
  ('00000000-0000-4000-b000-000000000001', 'guillermo.munoz@gmail.test',
   '{"full_name": " Guillermo Muñoz ", "name": "Guillermo Muñoz"}'),
  -- Only name.
  ('00000000-0000-4000-b000-000000000002', 'ana.g@gmail.test',
   '{"name": "Ana García"}'),
  -- The name typed in the app's signup form wins.
  ('00000000-0000-4000-b000-000000000003', 'paula.g@gmail.test',
   '{"display_name": "Paula", "full_name": "Paula Gómez Ruiz"}'),
  -- A name longer than the profile allows is cut to 50 characters.
  ('00000000-0000-4000-b000-000000000004', 'long@gmail.test',
   jsonb_build_object('full_name', repeat('x', 60)));

select is(
  (select display_name from public.profiles where id = '00000000-0000-4000-b000-000000000001'),
  'Guillermo Muñoz',
  'a Google account gets its trimmed full name'
);
select is(
  (select display_name from public.profiles where id = '00000000-0000-4000-b000-000000000002'),
  'Ana García',
  'without full_name, the profile uses Google''s name'
);
select is(
  (select display_name from public.profiles where id = '00000000-0000-4000-b000-000000000003'),
  'Paula',
  'the display name sent by the app still comes first'
);
select is(
  (select length(display_name) from public.profiles where id = '00000000-0000-4000-b000-000000000004'),
  50,
  'a long Google name is cut to the profile limit'
);

select * from finish();
rollback;
