-- App administrator: sees every user and flat, blocks and unblocks users,
-- archives, reopens and deletes flats. Nobody else may, and the role is only
-- granted from SQL.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(26);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000941', 'admin@test.local', '{"display_name": "Admin"}', now()),
  ('00000000-0000-4000-a000-000000000942', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000943', 'ana@test.local', '{"display_name": "Ana"}', now()),
  ('00000000-0000-4000-a000-000000000944', 'admin2@test.local', '{"display_name": "Admin 2"}', now());

insert into private.app_admins (user_id) values
  ('00000000-0000-4000-a000-000000000941'),
  ('00000000-0000-4000-a000-000000000944');

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000942", "role": "authenticated"}';
select public.create_flat('00000000-0000-4000-b000-000000000941', 'Piso de Paula', 'Calle 1', '2026-09-01', '2027-06-30');
reset role;
set local role postgres;
insert into public.flat_members (flat_id, user_id, role) values
  ('00000000-0000-4000-b000-000000000941', '00000000-0000-4000-a000-000000000943', 'editor');

-- Paula, an ordinary user.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000942", "role": "authenticated"}';
select is(public.is_app_admin(), false, 'an ordinary user is not an admin');
select throws_ok($$select * from public.admin_overview()$$, '42501', 'not_app_admin',
  'an ordinary user cannot see the overview');
select throws_ok($$select * from public.admin_users()$$, '42501', 'not_app_admin',
  'an ordinary user cannot list users');
select throws_ok($$select * from public.admin_flats()$$, '42501', 'not_app_admin',
  'an ordinary user cannot list flats');
select throws_ok(
  $$select public.admin_set_user_blocked('00000000-0000-4000-a000-000000000943', true)$$,
  '42501', 'not_app_admin', 'an ordinary user cannot block anyone');
select throws_ok(
  $$select public.admin_set_flat_archived('00000000-0000-4000-b000-000000000941', true)$$,
  '42501', 'not_app_admin', 'an ordinary user cannot archive through the admin function');
select throws_ok(
  $$select public.admin_delete_flat('00000000-0000-4000-b000-000000000941')$$,
  '42501', 'not_app_admin', 'an ordinary user cannot delete a flat');
select throws_ok($$select * from private.app_admins$$, '42501', null,
  'nobody can read the admin list from the app');
select throws_ok($$insert into private.app_admins (user_id) values ('00000000-0000-4000-a000-000000000942')$$,
  '42501', null, 'nobody can make themselves admin from the app');
select throws_ok($$update public.profiles set blocked_at = null where id = '00000000-0000-4000-a000-000000000942'$$,
  '42501', null, 'a user cannot change their own blocked flag');

-- Without a session.
reset role;
set local role anon;
select throws_ok($$select * from public.admin_overview()$$, '42501', null,
  'a visitor without a session cannot call the admin functions');

-- The admin.
reset role;
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000941", "role": "authenticated"}';
select is(public.is_app_admin(), true, 'the admin is an admin');
select ok((select users >= 4 and flats >= 1 from public.admin_overview()),
  'the overview counts every user and flat');
select results_eq(
  $$select display_name, email, flat_count, blocked_at is null, is_admin
    from public.admin_users() where id = '00000000-0000-4000-a000-000000000943'$$,
  $$values ('Ana'::text, 'ana@test.local'::text, 1, true, false)$$,
  'the admin sees every user with their email and flat count');
select results_eq(
  $$select title, owner_name, member_count, archived_at is null
    from public.admin_flats() where id = '00000000-0000-4000-b000-000000000941'$$,
  $$values ('Piso de Paula'::text, 'Paula'::text, 2, true)$$,
  'the admin sees every flat with its owner and members');

select throws_ok(
  $$select public.admin_set_user_blocked('00000000-0000-4000-a000-000000000941', true)$$,
  'P0001', 'cannot_block_self', 'the admin cannot block themselves');
select throws_ok(
  $$select public.admin_set_user_blocked('00000000-0000-4000-a000-000000000944', true)$$,
  'P0001', 'cannot_block_admin', 'the admin cannot block another admin');

select lives_ok(
  $$select public.admin_set_user_blocked('00000000-0000-4000-a000-000000000943', true)$$,
  'the admin blocks Ana');
reset role;
set local role postgres;
select ok(
  (select banned_until > now() + interval '50 years' and banned_until < 'infinity'
    from auth.users where id = '00000000-0000-4000-a000-000000000943'),
  'a blocked user cannot sign in again');

-- Ana's token from before the block no longer opens her flat.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000943", "role": "authenticated"}';
select is((select count(*)::int from public.flats where id = '00000000-0000-4000-b000-000000000941'), 0,
  'a blocked user loses access to their flats at once');

reset role;
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000941", "role": "authenticated"}';
select lives_ok(
  $$select public.admin_set_user_blocked('00000000-0000-4000-a000-000000000943', false)$$,
  'the admin unblocks Ana');
reset role;
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000943", "role": "authenticated"}';
select is((select count(*)::int from public.flats where id = '00000000-0000-4000-b000-000000000941'), 1,
  'an unblocked user sees their flats again');

-- Flats.
reset role;
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000941", "role": "authenticated"}';
select isnt((select archived_at from public.admin_set_flat_archived('00000000-0000-4000-b000-000000000941', true)), null,
  'the admin archives any flat');
select is((select archived_at from public.admin_set_flat_archived('00000000-0000-4000-b000-000000000941', false)), null,
  'the admin reopens it');

reset role;
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000942", "role": "authenticated"}';
select public.save_expense(
  '00000000-0000-4000-d000-000000000941', '00000000-0000-4000-b000-000000000941', 'Pan', 1000,
  '2026-10-01', 'groceries', '00000000-0000-4000-a000-000000000942', 'equal',
  jsonb_build_array(
    jsonb_build_object('user_id', '00000000-0000-4000-a000-000000000942', 'amount_cents', 500),
    jsonb_build_object('user_id', '00000000-0000-4000-a000-000000000943', 'amount_cents', 500)));

reset role;
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000941", "role": "authenticated"}';
select public.admin_set_flat_archived('00000000-0000-4000-b000-000000000941', true);
select lives_ok($$select public.admin_delete_flat('00000000-0000-4000-b000-000000000941')$$,
  'the admin deletes an archived flat that has expenses');
reset role;
set local role postgres;
select is((select count(*)::int from public.flats where id = '00000000-0000-4000-b000-000000000941'), 0,
  'the deleted flat is gone with everything in it');

select * from finish();
rollback;
