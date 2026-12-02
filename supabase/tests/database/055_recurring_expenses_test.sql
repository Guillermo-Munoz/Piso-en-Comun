-- Recurring expenses: owner-only templates, idempotent monthly generation,
-- month adjustments that leave the template alone, and all-or-nothing
-- requests.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(36);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000501', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000502', 'ana@test.local', '{"display_name": "Ana"}', now()),
  ('00000000-0000-4000-a000-000000000503', 'marcos@test.local', '{"display_name": "Marcos"}', now()),
  ('00000000-0000-4000-a000-000000000504', 'lucia@test.local', '{"display_name": "Lucía"}', now());

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000501", "role": "authenticated"}';
select public.create_flat(
  '00000000-0000-4000-b000-000000000501', 'Piso', 'Calle Mayor 1', '2026-09-01', '2027-06-30');

reset role;
set local role postgres;
insert into public.flat_members (flat_id, user_id, role) values
  ('00000000-0000-4000-b000-000000000501', '00000000-0000-4000-a000-000000000502', 'editor'),
  ('00000000-0000-4000-b000-000000000501', '00000000-0000-4000-a000-000000000503', 'reader');

-- Ids used below.
select set_config('t.flat', '00000000-0000-4000-b000-000000000501', true);
select set_config('t.paula', '00000000-0000-4000-a000-000000000501', true);
select set_config('t.ana', '00000000-0000-4000-a000-000000000502', true);
select set_config('t.marcos', '00000000-0000-4000-a000-000000000503', true);
select set_config('t.lucia', '00000000-0000-4000-a000-000000000504', true);
-- Templates: rent (equal) and internet (custom).
select set_config('t.rent', '00000000-0000-4000-c000-000000000501', true);
select set_config('t.internet', '00000000-0000-4000-c000-000000000502', true);

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000501", "role": "authenticated"}';

-- ---------------------------------------------------------------------------
-- Templates (S1).
-- ---------------------------------------------------------------------------
select lives_ok(
  $$select public.save_expense_template(
    current_setting('t.rent')::uuid, current_setting('t.flat')::uuid, 'Alquiler', 9000,
    'bills', current_setting('t.paula')::uuid, 'equal', 5::smallint,
    jsonb_build_array(
      jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 3000),
      jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3000),
      jsonb_build_object('user_id', current_setting('t.marcos'), 'amount_cents', 3000)))$$,
  'the owner saves an equal template'
);
select results_eq(
  $$select user_id, amount_cents from public.expense_template_splits
    where template_id = current_setting('t.rent')::uuid order by position$$,
  $$values (current_setting('t.paula')::uuid, 3000),
           (current_setting('t.ana')::uuid, 3000),
           (current_setting('t.marcos')::uuid, 3000)$$,
  'the template keeps its shares in selection order'
);
select lives_ok(
  $$select public.save_expense_template(
    current_setting('t.internet')::uuid, current_setting('t.flat')::uuid, 'Internet', 4000,
    'bills', current_setting('t.ana')::uuid, 'custom', 10::smallint,
    jsonb_build_array(
      jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 1000),
      jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3000)))$$,
  'the owner saves a custom template'
);
select lives_ok(
  $$select public.save_expense_template(
    current_setting('t.internet')::uuid, current_setting('t.flat')::uuid, 'Internet', 4000,
    'bills', current_setting('t.ana')::uuid, 'custom', 10::smallint,
    jsonb_build_array(
      jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 1000),
      jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3000)))$$,
  'saving the same template again succeeds'
);
select is(
  (select count(*)::int from public.expense_template_splits
   where template_id = current_setting('t.internet')::uuid),
  2,
  'the repeated save keeps a single set of shares'
);
select throws_ok(
  $$select public.save_expense_template(
    '00000000-0000-4000-c000-000000000503', current_setting('t.flat')::uuid, 'Agua', 3000,
    'bills', current_setting('t.paula')::uuid, 'equal', 29::smallint,
    jsonb_build_array(jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 3000)))$$,
  '22023', 'invalid_day_of_month',
  'the day of the month is between 1 and 28'
);
select throws_ok(
  $$select public.save_expense_template(
    '00000000-0000-4000-c000-000000000503', current_setting('t.flat')::uuid, 'Agua', 3000,
    'bills', current_setting('t.paula')::uuid, 'custom', 1::smallint,
    jsonb_build_array(
      jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 1000),
      jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 1999)))$$,
  'P0001', 'split_sum_mismatch',
  'template shares add up to the amount'
);
select throws_ok(
  $$select public.save_expense_template(
    '00000000-0000-4000-c000-000000000503', current_setting('t.flat')::uuid, 'Agua', 3000,
    'bills', current_setting('t.paula')::uuid, 'custom', 1::smallint,
    jsonb_build_array(jsonb_build_object('user_id', current_setting('t.lucia'), 'amount_cents', 3000)))$$,
  'P0001', 'participant_not_member',
  'template participants belong to the flat'
);
select throws_ok(
  $$insert into public.expense_templates
      (id, flat_id, created_by, paid_by, title, amount_cents, category, split_mode, day_of_month)
    values ('00000000-0000-4000-c000-000000000504', current_setting('t.flat')::uuid,
            current_setting('t.paula')::uuid, current_setting('t.paula')::uuid,
            'Directo', 100, 'other', 'custom', 1)$$,
  '42501', null,
  'templates cannot be written directly, only through save_expense_template'
);

-- Editors and readers read templates but cannot write them.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000502", "role": "authenticated"}';
select throws_ok(
  $$select public.save_expense_template(
    '00000000-0000-4000-c000-000000000505', current_setting('t.flat')::uuid, 'Del editor', 3000,
    'bills', current_setting('t.ana')::uuid, 'custom', 1::smallint,
    jsonb_build_array(jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3000)))$$,
  '42501', 'not_flat_owner',
  'an editor cannot save templates'
);
select throws_ok(
  $$select public.delete_expense_template(current_setting('t.rent')::uuid)$$,
  '42501', 'not_flat_owner',
  'an editor cannot delete templates'
);
select throws_ok(
  $$select * from public.generate_month_expenses(
    current_setting('t.flat')::uuid, '2026-12-01',
    jsonb_build_array(jsonb_build_object(
      'template_id', current_setting('t.rent'),
      'expense_id', '00000000-0000-4000-d000-000000000509',
      'amount_cents', 9000,
      'splits', jsonb_build_array(
        jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 3000),
        jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3000),
        jsonb_build_object('user_id', current_setting('t.marcos'), 'amount_cents', 3000)))))$$,
  '42501', 'not_flat_owner',
  'an editor cannot generate the month'
);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000503", "role": "authenticated"}';
select throws_ok(
  $$select public.save_expense_template(
    '00000000-0000-4000-c000-000000000506', current_setting('t.flat')::uuid, 'Del lector', 3000,
    'bills', current_setting('t.marcos')::uuid, 'custom', 1::smallint,
    jsonb_build_array(jsonb_build_object('user_id', current_setting('t.marcos'), 'amount_cents', 3000)))$$,
  '42501', 'not_flat_owner',
  'a reader cannot save templates'
);
select is((select count(*)::int from public.expense_templates), 2, 'a reader sees the templates');
select is((select count(*)::int from public.expense_template_splits), 5, 'a reader sees the template shares');
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000504", "role": "authenticated"}';
select is((select count(*)::int from public.expense_templates), 0, 'an outsider sees no templates');

-- ---------------------------------------------------------------------------
-- Generation (S3-S5).
-- ---------------------------------------------------------------------------
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000501", "role": "authenticated"}';

-- December's rent is adjusted to 95,00 €: 31,67 / 31,67 / 31,66.
select results_eq(
  $$select * from public.generate_month_expenses(
    current_setting('t.flat')::uuid, '2026-12-01',
    jsonb_build_array(jsonb_build_object(
      'template_id', current_setting('t.rent'),
      'expense_id', '00000000-0000-4000-d000-000000000501',
      'amount_cents', 9500,
      'splits', jsonb_build_array(
        jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 3167),
        jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3167),
        jsonb_build_object('user_id', current_setting('t.marcos'), 'amount_cents', 3166)))))$$,
  $$values (current_setting('t.rent')::uuid, '00000000-0000-4000-d000-000000000501'::uuid, true)$$,
  'generating December creates the rent expense'
);
select results_eq(
  $$select amount_cents, date, title, paid_by, category::text, split_mode::text, created_by
    from public.expenses where id = '00000000-0000-4000-d000-000000000501'$$,
  $$values (9500, '2026-12-05'::date, 'Alquiler', current_setting('t.paula')::uuid, 'bills', 'equal',
            current_setting('t.paula')::uuid)$$,
  'the generated expense has the adjusted amount, the template day and the template data'
);
select results_eq(
  $$select user_id, amount_cents from public.expense_splits
    where expense_id = '00000000-0000-4000-d000-000000000501' order by position$$,
  $$values (current_setting('t.paula')::uuid, 3167),
           (current_setting('t.ana')::uuid, 3167),
           (current_setting('t.marcos')::uuid, 3166)$$,
  'the generated expense has the adjusted shares'
);
select is(
  (select amount_cents from public.expense_templates where id = current_setting('t.rent')::uuid),
  9000,
  'adjusting December keeps the configured template amount'
);

-- Acceptance: a second request for the same month does not duplicate.
select results_eq(
  $$select * from public.generate_month_expenses(
    current_setting('t.flat')::uuid, '2026-12-01',
    jsonb_build_array(jsonb_build_object(
      'template_id', current_setting('t.rent'),
      'expense_id', '00000000-0000-4000-d000-000000000502',
      'amount_cents', 9000,
      'splits', jsonb_build_array(
        jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 3000),
        jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3000),
        jsonb_build_object('user_id', current_setting('t.marcos'), 'amount_cents', 3000)))))$$,
  $$values (current_setting('t.rent')::uuid, '00000000-0000-4000-d000-000000000501'::uuid, false)$$,
  'repeating December returns the existing expense without creating one'
);
select is(
  (select count(*)::int from public.expenses
   where flat_id = current_setting('t.flat')::uuid and date between '2026-12-01' and '2026-12-31'),
  1,
  'December still has a single rent expense'
);

-- Acceptance: January starts again from the configured amount.
select results_eq(
  $$select * from public.generate_month_expenses(
    current_setting('t.flat')::uuid, '2027-01-01',
    jsonb_build_array(jsonb_build_object(
      'template_id', current_setting('t.rent'),
      'expense_id', '00000000-0000-4000-d000-000000000503',
      'amount_cents', 9000,
      'splits', jsonb_build_array(
        jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 3000),
        jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3000),
        jsonb_build_object('user_id', current_setting('t.marcos'), 'amount_cents', 3000)))))$$,
  $$values (current_setting('t.rent')::uuid, '00000000-0000-4000-d000-000000000503'::uuid, true)$$,
  'generating January creates its rent expense'
);
select results_eq(
  $$select amount_cents, date from public.expenses where id = '00000000-0000-4000-d000-000000000503'$$,
  $$values (9000, '2027-01-05'::date)$$,
  'January uses the configured 90,00 €'
);

-- S6: one invalid item rolls back the whole request.
select throws_ok(
  $$select * from public.generate_month_expenses(
    current_setting('t.flat')::uuid, '2027-02-01',
    jsonb_build_array(
      jsonb_build_object(
        'template_id', current_setting('t.rent'),
        'expense_id', '00000000-0000-4000-d000-000000000504',
        'amount_cents', 9000,
        'splits', jsonb_build_array(
          jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 3000),
          jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3000),
          jsonb_build_object('user_id', current_setting('t.marcos'), 'amount_cents', 3000))),
      jsonb_build_object(
        'template_id', current_setting('t.internet'),
        'expense_id', '00000000-0000-4000-d000-000000000505',
        'amount_cents', 4500,
        'splits', jsonb_build_array(
          jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 1000),
          jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3000)))))$$,
  'P0001', 'split_sum_mismatch',
  'an item whose shares do not add up rejects the request'
);
select is(
  (select count(*)::int from public.expenses
   where id in ('00000000-0000-4000-d000-000000000504', '00000000-0000-4000-d000-000000000505')),
  0,
  'the rejected request saves no expense, not even the valid item'
);
select is(
  (select count(*)::int from public.expense_template_runs where month = '2027-02-01'),
  0,
  'the rejected request marks no template as generated'
);

select throws_ok(
  $$select * from public.generate_month_expenses(
    current_setting('t.flat')::uuid, '2026-12-15',
    jsonb_build_array(jsonb_build_object(
      'template_id', current_setting('t.internet'),
      'expense_id', '00000000-0000-4000-d000-000000000506',
      'amount_cents', 4000,
      'splits', jsonb_build_array(
        jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 1000),
        jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3000)))))$$,
  '22023', 'invalid_month',
  'the month is given by its first day'
);
select throws_ok(
  $$select * from public.generate_month_expenses(
    current_setting('t.flat')::uuid, '2027-03-01',
    jsonb_build_array(jsonb_build_object(
      'template_id', current_setting('t.internet'),
      'expense_id', '00000000-0000-4000-d000-000000000501',
      'amount_cents', 4000,
      'splits', jsonb_build_array(
        jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 1000),
        jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3000)))))$$,
  '23505', 'expense_id_taken',
  'an expense id already in use is rejected'
);

-- Deleting the generated expense frees the month.
select lives_ok(
  $$select public.delete_expense('00000000-0000-4000-d000-000000000501')$$,
  'the owner deletes the generated December expense'
);
select is(
  (select count(*)::int from public.expense_template_runs
   where template_id = current_setting('t.rent')::uuid and month = '2026-12-01'),
  0,
  'deleting the generated expense frees December'
);

-- Deleting a template keeps the expenses it generated.
select lives_ok(
  $$select public.delete_expense_template(current_setting('t.rent')::uuid)$$,
  'the owner deletes a template'
);
select is(
  (select count(*)::int from public.expenses where id = '00000000-0000-4000-d000-000000000503'),
  1,
  'the expenses generated by a deleted template stay'
);

-- Archived flats are read-only.
reset role;
set local role postgres;
update public.flats set archived_at = now() where id = current_setting('t.flat')::uuid;
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000501", "role": "authenticated"}';
select throws_ok(
  $$select * from public.generate_month_expenses(
    current_setting('t.flat')::uuid, '2027-03-01',
    jsonb_build_array(jsonb_build_object(
      'template_id', current_setting('t.internet'),
      'expense_id', '00000000-0000-4000-d000-000000000507',
      'amount_cents', 4000,
      'splits', jsonb_build_array(
        jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 1000),
        jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3000)))))$$,
  'P0001', 'flat_archived',
  'an archived flat generates nothing'
);
select throws_ok(
  $$select public.save_expense_template(
    current_setting('t.internet')::uuid, current_setting('t.flat')::uuid, 'Internet', 5000,
    'bills', current_setting('t.ana')::uuid, 'custom', 10::smallint,
    jsonb_build_array(
      jsonb_build_object('user_id', current_setting('t.paula'), 'amount_cents', 2000),
      jsonb_build_object('user_id', current_setting('t.ana'), 'amount_cents', 3000)))$$,
  'P0001', 'flat_archived',
  'an archived flat keeps its templates unchanged'
);

-- The safety net at commit catches template shares that drift from the total.
reset role;
set local role postgres;
update public.expense_template_splits set amount_cents = amount_cents + 1
  where template_id = current_setting('t.internet')::uuid
    and user_id = current_setting('t.ana')::uuid;
select throws_ok(
  $$set constraints all immediate$$,
  'P0001', 'split_sum_mismatch',
  'the deferred check rejects template shares that no longer add up'
);

select * from finish();
rollback;
