-- Hardening for flat covers and breakdowns: grants, path checks, outsiders,
-- input limits and account deletion with photos (from the independent review).
begin;
set local role postgres;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;
select plan(31);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000a01', 'o@test.local', '{"display_name": "Owner"}', now()),
  ('00000000-0000-4000-a000-000000000a02', 'e@test.local', '{"display_name": "Editor"}', now()),
  ('00000000-0000-4000-a000-000000000a03', 'r@test.local', '{"display_name": "Reader"}', now()),
  ('00000000-0000-4000-a000-000000000a04', 'x@test.local', '{"display_name": "Outsider"}', now());

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000a01", "role": "authenticated"}';
select public.create_flat('00000000-0000-4000-b000-000000000a01', 'Piso', 'C/ 1', '2026-09-01', '2027-06-30');
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000a04", "role": "authenticated"}';
select public.create_flat('00000000-0000-4000-b000-000000000a02', 'Ajeno', 'C/ 2', '2026-09-01', '2027-06-30');
reset role;
set local role postgres;
insert into public.flat_members (flat_id, user_id, role) values
  ('00000000-0000-4000-b000-000000000a01', '00000000-0000-4000-a000-000000000a02', 'editor'),
  ('00000000-0000-4000-b000-000000000a01', '00000000-0000-4000-a000-000000000a03', 'reader');

-- Grants
select ok(not has_function_privilege('anon', 'public.set_flat_cover(uuid,text)', 'execute'), 'anon cannot run set_flat_cover');
select ok(not has_function_privilege('anon', 'public.report_issue(uuid,uuid,text,text,boolean)', 'execute'), 'anon cannot run report_issue');
select ok(not has_function_privilege('anon', 'public.set_issue_status(uuid,boolean)', 'execute'), 'anon cannot run set_issue_status');
select ok(not has_function_privilege('anon', 'public.delete_issue(uuid)', 'execute'), 'anon cannot run delete_issue');
select ok(not has_table_privilege('anon', 'public.flat_issues', 'select'), 'anon cannot read flat_issues');
select ok(not has_table_privilege('authenticated', 'public.flat_issues', 'insert,update,delete'), 'authenticated cannot write flat_issues');
select ok(not has_column_privilege('authenticated', 'public.flats', 'cover_path', 'update'), 'cover_path not updatable directly');
select is((select count(*)::int from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.proname in ('set_flat_cover','report_issue','set_issue_status','delete_issue')
             and p.prosecdef and p.proconfig @> array['search_path=""']), 4,
  'the four new RPCs are SECURITY DEFINER with search_path empty');

-- Cover uploads by role
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000a03", "role": "authenticated"}';
select throws_ok($$insert into storage.objects (bucket_id, name, owner_id) values
  ('flat-covers', '00000000-0000-4000-b000-000000000a01/00000000-0000-4000-d000-000000000a01', '00000000-0000-4000-a000-000000000a03')$$,
  '42501', null, 'a reader cannot upload a cover');
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000a04", "role": "authenticated"}';
select throws_ok($$insert into storage.objects (bucket_id, name, owner_id) values
  ('flat-covers', '00000000-0000-4000-b000-000000000a01/00000000-0000-4000-d000-000000000a02', '00000000-0000-4000-a000-000000000a04')$$,
  '42501', null, 'the owner of another flat cannot upload into this flat');
select throws_ok($$insert into storage.objects (bucket_id, name, owner_id) values
  ('flat-issue-photos', '00000000-0000-4000-b000-000000000a01/00000000-0000-4000-d000-000000000a02', '00000000-0000-4000-a000-000000000a04')$$,
  '42501', null, 'an outsider cannot upload a breakdown photo');

set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000a01", "role": "authenticated"}';
select throws_ok($$insert into storage.objects (bucket_id, name, owner_id) values
  ('flat-covers', '00000000-0000-4000-b000-000000000a01/cover.jpg', '00000000-0000-4000-a000-000000000a01')$$,
  '42501', null, 'a cover name that is not <flat>/<uuid> is refused');
select throws_ok($$insert into storage.objects (bucket_id, name, owner_id) values
  ('flat-covers', '00000000-0000-4000-b000-000000000a01/00000000-0000-4000-d000-000000000a01/x', '00000000-0000-4000-a000-000000000a01')$$,
  '42501', null, 'a nested cover name is refused');
-- The owner uploads a document with a uuid name and tries to use it as cover.
select lives_ok($$insert into storage.objects (bucket_id, name, owner_id) values
  ('flat-documents', '00000000-0000-4000-b000-000000000a01/00000000-0000-4000-d000-000000000a09', '00000000-0000-4000-a000-000000000a01'),
  ('flat-covers', '00000000-0000-4000-b000-000000000a01/00000000-0000-4000-d000-000000000a01', '00000000-0000-4000-a000-000000000a01')$$,
  'owner uploads a document and a cover');
select throws_ok($$select public.set_flat_cover('00000000-0000-4000-b000-000000000a01',
  '00000000-0000-4000-b000-000000000a01/00000000-0000-4000-d000-000000000a09')$$,
  'P0001', 'cover_not_found', 'a file of another bucket cannot become the cover');
select is(public.set_flat_cover('00000000-0000-4000-b000-000000000a01',
  '00000000-0000-4000-b000-000000000a01/00000000-0000-4000-d000-000000000a01'), null, 'owner sets the cover');

-- Breakdown title validation through the function
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000a02", "role": "authenticated"}';
select throws_ok($$select public.report_issue('00000000-0000-4000-e000-000000000a01',
  '00000000-0000-4000-b000-000000000a01', '   ', null, false)$$, '23514', null, 'a blank title is refused');
select throws_ok($$select public.report_issue('00000000-0000-4000-e000-000000000a01',
  '00000000-0000-4000-b000-000000000a01', repeat('x', 101), null, false)$$, '23514', null, 'a 101-char title is refused');
select throws_ok($$select public.report_issue('00000000-0000-4000-e000-000000000a01',
  '00000000-0000-4000-b000-000000000a01', 'Grifo', repeat('x', 1001), false)$$, '23514', null, 'a 1001-char description is refused');
-- Editor's photo, then the editor's breakdown with it
insert into storage.objects (bucket_id, name, owner_id) values
  ('flat-issue-photos', '00000000-0000-4000-b000-000000000a01/00000000-0000-4000-e000-000000000a01', '00000000-0000-4000-a000-000000000a02');
select is((select photo_path from public.report_issue('00000000-0000-4000-e000-000000000a01',
  '00000000-0000-4000-b000-000000000a01', 'Grifo', null, true)),
  '00000000-0000-4000-b000-000000000a01/00000000-0000-4000-e000-000000000a01', 'editor reports with photo');
-- fixed twice keeps the first fixer
select is((select fixed_by from public.set_issue_status('00000000-0000-4000-e000-000000000a01', true)),
  '00000000-0000-4000-a000-000000000a02'::uuid, 'editor fixes');
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000a01", "role": "authenticated"}';
select is((select fixed_by from public.set_issue_status('00000000-0000-4000-e000-000000000a01', true)),
  '00000000-0000-4000-a000-000000000a02'::uuid, 'fixing again keeps who fixed it first');

-- Reader and outsider cannot delete breakdowns or photos
set local storage.allow_delete_query = 'true';
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000a03", "role": "authenticated"}';
select throws_ok($$select public.delete_issue('00000000-0000-4000-e000-000000000a01')$$, '42501', 'not_issue_author', 'a reader cannot delete a breakdown');
with removed as (delete from storage.objects where bucket_id in ('flat-issue-photos', 'flat-covers') returning 1)
select is((select count(*)::int from removed), 0, 'a reader deletes no photos or covers');
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000a04", "role": "authenticated"}';
select is((select count(*)::int from storage.objects where bucket_id in ('flat-covers', 'flat-issue-photos')
  and name like '00000000-0000-4000-b000-000000000a01/%'), 0, 'an outsider sees no object of the flat');
with removed as (delete from storage.objects where bucket_id in ('flat-issue-photos', 'flat-covers')
  and name like '00000000-0000-4000-b000-000000000a01/%' returning 1)
select is((select count(*)::int from removed), 0, 'an outsider deletes nothing in the flat');

-- The owner deletes their account in a shared flat with a cover and issues.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000a01", "role": "authenticated"}';
select lives_ok($$select public.delete_my_account()$$, 'owner with cover and breakdowns deletes their account');
-- The heir (editor) is now owner: removes the old cover and deletes its file.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000a02", "role": "authenticated"}';
select is(public.set_flat_cover('00000000-0000-4000-b000-000000000a01', null),
  '00000000-0000-4000-b000-000000000a01/00000000-0000-4000-d000-000000000a01', 'heir removes the previous owner''s cover');
with removed as (delete from storage.objects where bucket_id = 'flat-covers'
  and name = '00000000-0000-4000-b000-000000000a01/00000000-0000-4000-d000-000000000a01' returning 1)
select is((select count(*)::int from removed), 1, 'heir deletes the previous owner''s cover file');

-- Solo-member account deletion: archived solo flat with photo; folder emptied, then deleted.
select public.set_flat_archived('00000000-0000-4000-b000-000000000a01', true);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000a03", "role": "authenticated"}';
with removed as (delete from storage.objects where bucket_id = 'flat-issue-photos' returning 1)
select is((select count(*)::int from removed), 0, 'a reader with another active member cannot use the solo policy');
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000a02", "role": "authenticated"}';
select lives_ok($$select public.delete_my_account()$$, 'heir deletes account too (reader still active)');

select * from finish();
rollback;
