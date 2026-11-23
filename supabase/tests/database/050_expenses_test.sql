-- Expenses: atomic save with splits, server-side invariants, permissions and
-- the reference balance of the brief.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(22);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000101', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000102', 'ana@test.local', '{"display_name": "Ana"}', now()),
  ('00000000-0000-4000-a000-000000000103', 'marcos@test.local', '{"display_name": "Marcos"}', now()),
  ('00000000-0000-4000-a000-000000000104', 'lucia@test.local', '{"display_name": "Lucía"}', now());

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000101", "role": "authenticated"}';
select public.create_flat(
  '00000000-0000-4000-b000-000000000101', 'Piso', 'Calle Mayor 1', '2026-09-01', '2027-06-30');

reset role;
set local role postgres;
insert into public.flat_members (flat_id, user_id, role) values
  ('00000000-0000-4000-b000-000000000101', '00000000-0000-4000-a000-000000000102', 'editor'),
  ('00000000-0000-4000-b000-000000000101', '00000000-0000-4000-a000-000000000103', 'reader');

-- Ids used below.
select set_config('t.flat', '00000000-0000-4000-b000-000000000101', true);
select set_config('t.paula', '00000000-0000-4000-a000-000000000101', true);
select set_config('t.ana', '00000000-0000-4000-a000-000000000102', true);
select set_config('t.marcos', '00000000-0000-4000-a000-000000000103', true);
select set_config('t.lucia', '00000000-0000-4000-a000-000000000104', true);

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000101", "role": "authenticated"}';

-- Acceptance: 10,00 € between three is stored as 3,34 / 3,33 / 3,33.
select lives_ok(
  $$select public.save_expense(
    '00000000-0000-4000-d000-000000000101', current_setting('t.flat')::uuid, 'Pan', 1000,
    '2026-10-01', 'groceries', current_setting('t.paula')::uuid, 'equal',
    jsonb_build_array(
      jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 334),
      jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 333),
      jsonb_build_object('user_id', current_setting('t.marcos'), 'amount_cents', 333)))$$,
  'an expense is saved with its split'
);
select results_eq(
  $$select user_id, amount_cents from public.expense_splits
    where expense_id = '00000000-0000-4000-d000-000000000101' order by position$$,
  $$values (current_setting('t.ana')::uuid, 334),
           (current_setting('t.paula')::uuid, 333),
           (current_setting('t.marcos')::uuid, 333)$$,
  '10,00 € is stored as 3,34 / 3,33 / 3,33 in selection order'
);

-- Acceptance: 20,00 € with a 19,99 € split is rejected without leftovers.
select throws_ok(
  $$select public.save_expense(
    '00000000-0000-4000-d000-000000000102', current_setting('t.flat')::uuid, 'Luz', 2000,
    '2026-10-01', 'bills', current_setting('t.paula')::uuid, 'custom',
    jsonb_build_array(
      jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 1000),
      jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 999)))$$,
  'P0001', 'split_sum_mismatch',
  'a split that does not add up to the total is rejected'
);
select is(
  (select count(*)::int from public.expenses where id = '00000000-0000-4000-d000-000000000102'),
  0,
  'the rejected expense leaves no record'
);
select is(
  (select count(*)::int from public.expense_splits where expense_id = '00000000-0000-4000-d000-000000000102'),
  0,
  'the rejected expense leaves no split'
);

select throws_ok(
  $$select public.save_expense(
    '00000000-0000-4000-d000-000000000103', current_setting('t.flat')::uuid, 'X', 100,
    '2026-10-01', 'other', current_setting('t.paula')::uuid, 'custom',
    jsonb_build_array(jsonb_build_object('user_id', current_setting('t.lucia'), 'amount_cents', 100)))$$,
  'P0001', 'participant_not_member',
  'participants must belong to the flat'
);
select throws_ok(
  $$select public.save_expense(
    '00000000-0000-4000-d000-000000000103', current_setting('t.flat')::uuid, 'X', 100,
    '2026-10-01', 'other', current_setting('t.lucia')::uuid, 'custom',
    jsonb_build_array(jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 100)))$$,
  'P0001', 'payer_not_member',
  'the payer must belong to the flat'
);
select throws_ok(
  $$select public.save_expense(
    '00000000-0000-4000-d000-000000000103', current_setting('t.flat')::uuid, 'X', 100,
    '2026-10-01', 'other', current_setting('t.paula')::uuid, 'custom',
    jsonb_build_array(
      jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 50),
      jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 50)))$$,
  'P0001', 'split_duplicate',
  'nobody appears twice in a split'
);
select throws_ok(
  $$select public.save_expense(
    '00000000-0000-4000-d000-000000000103', current_setting('t.flat')::uuid, 'X', 0,
    '2026-10-01', 'other', current_setting('t.paula')::uuid, 'custom', '[]'::jsonb)$$,
  '22023', 'invalid_amount',
  'the amount must be positive'
);
select throws_ok(
  $$insert into public.expenses (id, flat_id, created_by, paid_by, title, amount_cents, date, category, split_mode)
    values ('00000000-0000-4000-d000-000000000104', current_setting('t.flat')::uuid,
            current_setting('t.paula')::uuid, current_setting('t.paula')::uuid,
            'Directo', 100, '2026-10-01', 'other', 'custom')$$,
  '42501', null,
  'expenses cannot be written directly, only through save_expense'
);

-- Retrying the same request does not duplicate anything.
select lives_ok(
  $$select public.save_expense(
    '00000000-0000-4000-d000-000000000101', current_setting('t.flat')::uuid, 'Pan', 1000,
    '2026-10-01', 'groceries', current_setting('t.paula')::uuid, 'equal',
    jsonb_build_array(
      jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 334),
      jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 333),
      jsonb_build_object('user_id', current_setting('t.marcos'), 'amount_cents', 333)))$$,
  'retrying the same expense succeeds'
);
select is(
  (select count(*)::int from public.expense_splits where expense_id = '00000000-0000-4000-d000-000000000101'),
  3,
  'the retry keeps a single set of splits'
);

-- Editor and reader rules.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000102", "role": "authenticated"}';
select throws_ok(
  $$select public.save_expense(
    '00000000-0000-4000-d000-000000000101', current_setting('t.flat')::uuid, 'Pan cambiado', 1000,
    '2026-10-01', 'groceries', current_setting('t.paula')::uuid, 'custom',
    jsonb_build_array(jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 1000)))$$,
  '42501', 'not_expense_author',
  'an editor cannot edit someone else''s expense'
);
select throws_ok(
  $$select public.delete_expense('00000000-0000-4000-d000-000000000101')$$,
  '42501', 'not_expense_author',
  'an editor cannot delete someone else''s expense'
);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000103", "role": "authenticated"}';
select throws_ok(
  $$select public.save_expense(
    '00000000-0000-4000-d000-000000000105', current_setting('t.flat')::uuid, 'Del lector', 100,
    '2026-10-01', 'other', current_setting('t.marcos')::uuid, 'custom',
    jsonb_build_array(jsonb_build_object('user_id', current_setting('t.marcos'), 'amount_cents', 100)))$$,
  '42501', 'not_allowed',
  'a reader cannot create expenses'
);
select is((select count(*)::int from public.expenses), 1, 'a reader sees the expenses');
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000104", "role": "authenticated"}';
select is((select count(*)::int from public.expenses), 0, 'an outsider sees no expenses');

-- Acceptance: the 90 € bill (three) and the 24 € purchase (Paula and Ana).
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000101", "role": "authenticated"}';
select public.delete_expense('00000000-0000-4000-d000-000000000101');
select public.save_expense(
  '00000000-0000-4000-d000-000000000106', current_setting('t.flat')::uuid, 'Factura', 9000,
  '2026-10-02', 'bills', current_setting('t.paula')::uuid, 'equal',
  jsonb_build_array(
    jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 3000),
    jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3000),
    jsonb_build_object('user_id', current_setting('t.marcos'), 'amount_cents', 3000)));
select public.save_expense(
  '00000000-0000-4000-d000-000000000107', current_setting('t.flat')::uuid, 'Compra', 2400,
  '2026-10-03', 'groceries', current_setting('t.paula')::uuid, 'equal',
  jsonb_build_array(
    jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 1200),
    jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 1200)));

select is(
  (select sum(amount_cents)::int from public.expenses where flat_id = current_setting('t.flat')::uuid),
  11400,
  'the total spent is 114,00 €'
);
select results_eq(
  $$select m.user_id,
           coalesce((select sum(e.amount_cents) from public.expenses e
                     where e.flat_id = m.flat_id and e.paid_by = m.user_id), 0)::int
         - coalesce((select sum(s.amount_cents) from public.expense_splits s
                     where s.flat_id = m.flat_id and s.user_id = m.user_id), 0)::int
    from public.flat_members m
    where m.flat_id = current_setting('t.flat')::uuid
    order by m.joined_at, m.user_id$$,
  $$values (current_setting('t.paula')::uuid, 7200),
           (current_setting('t.ana')::uuid, -4200),
           (current_setting('t.marcos')::uuid, -3000)$$,
  'balances are +72,00 €, -42,00 € and -30,00 €'
);

select public.set_flat_archived(current_setting('t.flat')::uuid, true);
select throws_ok(
  $$select public.delete_expense('00000000-0000-4000-d000-000000000107')$$,
  'P0001', 'flat_archived',
  'an archived flat keeps its expenses'
);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000102", "role": "authenticated"}';
select is(
  (select count(*)::int from public.expenses),
  2,
  'members still read the receipts of an archived flat'
);

-- The safety net at commit catches splits that drift from the total.
reset role;
set local role postgres;
update public.expense_splits set amount_cents = amount_cents + 1
  where expense_id = '00000000-0000-4000-d000-000000000107'
    and user_id = current_setting('t.ana')::uuid;
select throws_ok(
  $$set constraints all immediate$$,
  'P0001', 'split_sum_mismatch',
  'the deferred check rejects splits that no longer add up'
);

select * from finish();
rollback;
