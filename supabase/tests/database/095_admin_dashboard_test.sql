-- Admin dashboard: statistics, richer user and flat lists and the audit log
-- of admin actions. Only the app admin may read any of it.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(13);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000951', 'admin@test.local', '{"display_name": "Admin"}', now()),
  ('00000000-0000-4000-a000-000000000952', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000953', 'ana@test.local', '{"display_name": "Ana"}', now());
insert into private.app_admins (user_id) values ('00000000-0000-4000-a000-000000000951');

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000952", "role": "authenticated"}';
select public.create_flat('00000000-0000-4000-b000-000000000951', 'Piso de Paula', 'Calle 1',
  current_date - 30, current_date + 300);
select public.save_expense(
  '00000000-0000-4000-d000-000000000951', '00000000-0000-4000-b000-000000000951', 'Pan', 1250,
  current_date, 'groceries', '00000000-0000-4000-a000-000000000952', 'equal',
  jsonb_build_array(jsonb_build_object('user_id', '00000000-0000-4000-a000-000000000952', 'amount_cents', 1250)));

-- Paula, an ordinary user.
select throws_ok($$select public.admin_stats()$$, '42501', 'not_app_admin',
  'an ordinary user cannot read the statistics');
select throws_ok($$select * from public.admin_audit_log()$$, '42501', 'not_app_admin',
  'an ordinary user cannot read the audit log');
select throws_ok($$select * from private.admin_audit$$, '42501', null,
  'nobody reads the audit table directly');

reset role;
set local role anon;
select throws_ok($$select public.admin_stats()$$, '42501', null,
  'a visitor without a session cannot read the statistics');

-- The admin.
reset role;
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000951", "role": "authenticated"}';
select is(jsonb_array_length(public.admin_stats() -> 'signups_by_month'), 12,
  'signups come for the last twelve months');
select is(jsonb_array_length(public.admin_stats() -> 'expenses_by_month'), 12,
  'expenses come for the last twelve months');
select ok((public.admin_stats() ->> 'users_new_30d')::int >= 3,
  'the new users of the last 30 days are counted');
select ok((public.admin_stats() ->> 'expenses_month_cents')::int >= 1250,
  'this month''s expenses are added up');
select ok((public.admin_stats() ->> 'flats_active')::int >= 1,
  'a flat in its period counts as active');

select results_eq(
  $$select member_count, expense_count, expense_cents
    from public.admin_flats() where id = '00000000-0000-4000-b000-000000000951'$$,
  $$values (1, 1, 1250::bigint)$$,
  'the flat list carries its expenses');
select ok(
  exists (select 1 from public.admin_users()
          where id = '00000000-0000-4000-a000-000000000953' and last_sign_in_at is null),
  'the user list carries the last sign-in');

select public.admin_set_user_blocked('00000000-0000-4000-a000-000000000953', true);
select public.admin_set_flat_archived('00000000-0000-4000-b000-000000000951', true);
select results_eq(
  $$select action, target_label, actor_name from public.admin_audit_log() limit 2$$,
  $$values ('archive_flat'::text, 'Piso de Paula'::text, 'Admin'::text),
           ('block_user'::text, 'Ana'::text, 'Admin'::text)$$,
  'every moderation action is logged, newest first');

select public.admin_delete_flat('00000000-0000-4000-b000-000000000951');
select is((select action from public.admin_audit_log() limit 1), 'delete_flat',
  'deleting a flat is logged too');

select * from finish();
rollback;
