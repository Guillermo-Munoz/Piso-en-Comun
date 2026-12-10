-- Subscription invoices: each user reads only their own, nobody writes them
-- from the app, and an issued invoice can never be deleted or have its
-- amounts changed (Spanish invoicing rules). The admin lists all of them.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(17);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000971', 'admin@test.local', '{"display_name": "Admin"}', now()),
  ('00000000-0000-4000-a000-000000000972', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000973', 'ana@test.local', '{"display_name": "Ana"}', now());
insert into private.app_admins (user_id) values ('00000000-0000-4000-a000-000000000971');

-- Only the webhook (service role) stores invoices.
set local role service_role;
insert into public.invoices
  (id, user_id, number, status, currency, total_cents, amount_paid_cents, issued_at, pdf_url, hosted_url)
values
  ('in_paula_1', '00000000-0000-4000-a000-000000000972', 'PEC-0001', 'paid', 'eur', 100, 100,
   '2026-11-01', 'https://pay.stripe.com/invoice/1/pdf', 'https://invoice.stripe.com/i/1'),
  ('in_ana_1', '00000000-0000-4000-a000-000000000973', 'PEC-0002', 'open', 'eur', 100, 0,
   '2026-11-02', null, null);
select is((select count(*)::int from public.invoices), 2, 'the webhook stores invoices');
select ok(not has_table_privilege('service_role', 'public.invoices', 'DELETE'),
  'the webhook has no delete grant at all');
select lives_ok($$update public.invoices set emailed_at = now() where id = 'in_paula_1'$$,
  'the webhook marks an invoice as emailed');
select lives_ok($$update public.invoices set status = 'paid', amount_paid_cents = 100 where id = 'in_ana_1'$$,
  'the webhook records the payment of an open invoice');
select throws_ok($$update public.invoices set total_cents = 1 where id = 'in_paula_1'$$,
  'P0001', 'invoice_is_immutable', 'nobody changes the amount of an issued invoice');
select throws_ok($$update public.invoices set number = 'X' where id = 'in_paula_1'$$,
  'P0001', 'invoice_is_immutable', 'nobody renumbers an issued invoice');
select throws_ok($$delete from public.invoices where id = 'in_paula_1'$$,
  '42501', null, 'not even the webhook deletes an invoice');

reset role;
set local role postgres;
select throws_ok($$delete from public.invoices$$,
  'P0001', 'invoice_cannot_be_deleted', 'not even the database owner deletes an invoice');
select throws_ok($$truncate public.invoices$$,
  'P0001', 'invoice_cannot_be_deleted', 'nor empties the table');

-- Paula.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000972", "role": "authenticated"}';
select results_eq($$select id from public.invoices$$, $$values ('in_paula_1'::text)$$,
  'a user sees only their own invoices');
select throws_ok($$insert into public.invoices (id, user_id, number, status, currency, total_cents, issued_at)
  values ('in_fake', '00000000-0000-4000-a000-000000000972', 'F', 'paid', 'eur', 0, now())$$,
  '42501', null, 'a user cannot create invoices');
select throws_ok($$update public.invoices set status = 'void' where id = 'in_paula_1'$$,
  '42501', null, 'a user cannot change an invoice');
select throws_ok($$select * from public.admin_invoices()$$, '42501', 'not_app_admin',
  'a user cannot list everyone''s invoices');

-- The admin.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000971", "role": "authenticated"}';
select is((select count(*)::int from public.admin_invoices()), 2, 'the admin lists every invoice');
select is((select user_email from public.admin_invoices() where id = 'in_paula_1'), 'paula@test.local',
  'with whom it was issued to');

-- The invoice outlives the account.
select lives_ok($$select public.admin_delete_user('00000000-0000-4000-a000-000000000972')$$,
  'the admin deletes Paula');
reset role;
set local role postgres;
select is((select count(*)::int from public.invoices where id = 'in_paula_1'), 1,
  'her invoices are kept after her account is deleted');

select * from finish();
rollback;
