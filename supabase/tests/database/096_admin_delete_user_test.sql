-- App administrator deletes a user account, with the same effects as the user
-- deleting it themselves: shared flats keep their data, solo flats go away.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(14);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000961', 'admin@test.local', '{"display_name": "Admin"}', now()),
  ('00000000-0000-4000-a000-000000000962', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000963', 'ana@test.local', '{"display_name": "Ana"}', now()),
  ('00000000-0000-4000-a000-000000000964', 'admin2@test.local', '{"display_name": "Admin 2"}', now()),
  ('00000000-0000-4000-a000-000000000965', 'solo@test.local', '{"display_name": "Solo"}', now());

insert into private.app_admins (user_id) values
  ('00000000-0000-4000-a000-000000000961'),
  ('00000000-0000-4000-a000-000000000964');

-- Paula owns a flat shared with Ana; Solo owns a flat alone.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000962", "role": "authenticated"}';
select public.create_flat('00000000-0000-4000-b000-000000000961', 'Piso compartido', 'Calle 1', '2026-09-01', '2027-06-30');
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000965", "role": "authenticated"}';
select public.create_flat('00000000-0000-4000-b000-000000000962', 'Piso de Solo', 'Calle 2', '2026-09-01', '2027-06-30');
reset role;
set local role postgres;
insert into public.flat_members (flat_id, user_id, role) values
  ('00000000-0000-4000-b000-000000000961', '00000000-0000-4000-a000-000000000963', 'editor');

-- An ordinary user.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000963", "role": "authenticated"}';
select throws_ok(
  $$select public.admin_delete_user('00000000-0000-4000-a000-000000000962')$$,
  '42501', 'not_app_admin', 'an ordinary user cannot delete anyone');

-- Without a session.
reset role;
set local role anon;
select throws_ok(
  $$select public.admin_delete_user('00000000-0000-4000-a000-000000000962')$$,
  '42501', null, 'a visitor without a session cannot delete anyone');

-- The admin.
reset role;
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000961", "role": "authenticated"}';
select throws_ok(
  $$select public.admin_delete_user('00000000-0000-4000-a000-000000000961')$$,
  'P0001', 'cannot_delete_self', 'the admin cannot delete their own account here');
select throws_ok(
  $$select public.admin_delete_user('00000000-0000-4000-a000-000000000964')$$,
  'P0001', 'cannot_delete_admin', 'the admin cannot delete another admin');
select throws_ok(
  $$select public.admin_delete_user('00000000-0000-4000-a000-0000000009ff')$$,
  'P0001', 'user_not_found', 'deleting an unknown user fails clearly');

select lives_ok(
  $$select public.admin_delete_user('00000000-0000-4000-a000-000000000962')$$,
  'the admin deletes Paula');
select lives_ok(
  $$select public.admin_delete_user('00000000-0000-4000-a000-000000000965')$$,
  'the admin deletes Solo');
select throws_ok(
  $$select public.admin_delete_user('00000000-0000-4000-a000-000000000962')$$,
  'P0001', 'user_not_found', 'a deleted user cannot be deleted twice');

reset role;
set local role postgres;
select is((select count(*)::int from auth.users where id = '00000000-0000-4000-a000-000000000962'), 0,
  'Paula can no longer sign in');
select is((select display_name from public.profiles where id = '00000000-0000-4000-a000-000000000962'),
  'Cuenta eliminada', 'her profile stays, renamed, so shared balances do not change');
select is((select role from public.flat_members
           where flat_id = '00000000-0000-4000-b000-000000000961'
             and user_id = '00000000-0000-4000-a000-000000000963'), 'owner',
  'the shared flat passes to the remaining member');
select is((select count(*)::int from public.flats where id = '00000000-0000-4000-b000-000000000962'), 0,
  'a flat with no other member goes with the account');
select is((select count(*)::int from private.admin_audit
           where action = 'delete_user' and target_label = 'Paula'
             and actor_id = '00000000-0000-4000-a000-000000000961'), 1,
  'the deletion is in the activity log with the name it had');
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000961", "role": "authenticated"}';
select ok((select count(*) = 0 from public.admin_users() u
           where u.id = '00000000-0000-4000-a000-000000000962'), 'deleted users leave the user list');

select * from finish();
rollback;
