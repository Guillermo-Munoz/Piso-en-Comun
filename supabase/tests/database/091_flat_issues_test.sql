-- Breakdowns: private photo bucket, Storage policies by flat membership,
-- writes only through the functions, status changes, delete rights and
-- what account deletion does to them.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(35);

-- Paula owns the flat; Ana and Pedro are editors, Marcos a reader and Lucía
-- an outsider.
insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000911', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000912', 'ana@test.local', '{"display_name": "Ana"}', now()),
  ('00000000-0000-4000-a000-000000000913', 'marcos@test.local', '{"display_name": "Marcos"}', now()),
  ('00000000-0000-4000-a000-000000000914', 'lucia@test.local', '{"display_name": "Lucía"}', now()),
  ('00000000-0000-4000-a000-000000000915', 'pedro@test.local', '{"display_name": "Pedro"}', now());

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000911", "role": "authenticated"}';
select public.create_flat(
  '00000000-0000-4000-b000-000000000911', 'Piso', 'Calle Mayor 1', '2026-09-01', '2027-06-30');

reset role;
set local role postgres;
insert into public.flat_members (flat_id, user_id, role) values
  ('00000000-0000-4000-b000-000000000911', '00000000-0000-4000-a000-000000000912', 'editor'),
  ('00000000-0000-4000-b000-000000000911', '00000000-0000-4000-a000-000000000913', 'reader'),
  ('00000000-0000-4000-b000-000000000911', '00000000-0000-4000-a000-000000000915', 'editor');

select is(
  (select public from storage.buckets where id = 'flat-issue-photos'),
  false,
  'the breakdown photos bucket is private'
);
select results_eq(
  $$select file_size_limit, allowed_mime_types from storage.buckets where id = 'flat-issue-photos'$$,
  $$values (5242880::bigint, array['image/jpeg', 'image/png', 'image/webp'])$$,
  'Storage limits breakdown photos to 5 MB of JPEG, PNG or WebP'
);

-- Ana (editor) reports.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000912", "role": "authenticated"}';
select throws_ok(
  $$insert into public.flat_issues (id, flat_id, created_by, title) values (
    '00000000-0000-4000-e000-000000000999', '00000000-0000-4000-b000-000000000911',
    '00000000-0000-4000-a000-000000000912', 'Directo')$$,
  '42501', null,
  'members cannot write breakdowns directly, only through the functions'
);
select results_eq(
  $$select title, description, photo_path, status from public.report_issue(
    '00000000-0000-4000-e000-000000000901', '00000000-0000-4000-b000-000000000911',
    '  Grifo roto  ', '', false)$$,
  $$values ('Grifo roto'::text, null::text, null::text, 'pending'::text)$$,
  'an editor reports a breakdown without a photo'
);
select throws_ok(
  $$select public.report_issue(
    '00000000-0000-4000-e000-000000000902', '00000000-0000-4000-b000-000000000911',
    'Persiana rota', null, true)$$,
  'P0001', 'issue_photo_not_found',
  'a breakdown cannot point to a photo that is not in Storage'
);
-- What Storage writes on upload.
select lives_ok(
  $$insert into storage.objects (bucket_id, name, owner_id, metadata) values (
    'flat-issue-photos', '00000000-0000-4000-b000-000000000911/00000000-0000-4000-e000-000000000902',
    '00000000-0000-4000-a000-000000000912', '{"mimetype": "image/jpeg", "size": 2048}')$$,
  'an editor uploads a breakdown photo'
);
select is(
  (select photo_path from public.report_issue(
    '00000000-0000-4000-e000-000000000902', '00000000-0000-4000-b000-000000000911',
    'Persiana rota', 'No baja del todo', true)),
  '00000000-0000-4000-b000-000000000911/00000000-0000-4000-e000-000000000902',
  'an editor reports a breakdown with its photo'
);
select lives_ok(
  $$select public.report_issue(
    '00000000-0000-4000-e000-000000000902', '00000000-0000-4000-b000-000000000911',
    'Persiana rota', 'No baja del todo', true)$$,
  'repeating the report succeeds'
);
select is(
  (select count(*)::int from public.flat_issues),
  2,
  'repeating the report does not duplicate the breakdown'
);
-- Ana uploads a photo at the path of Pedro's next breakdown.
insert into storage.objects (bucket_id, name, owner_id, metadata) values (
  'flat-issue-photos', '00000000-0000-4000-b000-000000000911/00000000-0000-4000-e000-000000000903',
  '00000000-0000-4000-a000-000000000912', '{"mimetype": "image/jpeg", "size": 2048}');

set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000915", "role": "authenticated"}';
select throws_ok(
  $$select public.report_issue(
    '00000000-0000-4000-e000-000000000903', '00000000-0000-4000-b000-000000000911',
    'Enchufe', null, true)$$,
  'P0001', 'issue_photo_not_found',
  'a breakdown only takes a photo its reporter uploaded'
);
select throws_ok(
  $$select public.report_issue(
    '00000000-0000-4000-e000-000000000901', '00000000-0000-4000-b000-000000000911',
    'Otro', null, false)$$,
  '42501', 'not_allowed',
  'an id already used by another member cannot be reported again'
);

-- Marcos (reader) only looks.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000913", "role": "authenticated"}';
select throws_ok(
  $$select public.report_issue(
    '00000000-0000-4000-e000-000000000904', '00000000-0000-4000-b000-000000000911',
    'Lector', null, false)$$,
  '42501', 'not_allowed',
  'a reader cannot report breakdowns'
);
select throws_ok(
  $$insert into storage.objects (bucket_id, name, owner_id, metadata) values (
    'flat-issue-photos', '00000000-0000-4000-b000-000000000911/00000000-0000-4000-e000-000000000904',
    '00000000-0000-4000-a000-000000000913', '{"mimetype": "image/jpeg", "size": 10}')$$,
  '42501', null,
  'a reader cannot upload breakdown photos'
);
select is(
  (select count(*)::int from public.flat_issues),
  2,
  'a reader sees the flat''s breakdowns'
);
select is(
  (select count(*)::int from storage.objects where bucket_id = 'flat-issue-photos'
     and name = '00000000-0000-4000-b000-000000000911/00000000-0000-4000-e000-000000000902'),
  1,
  'a reader can open a breakdown photo'
);
select throws_ok(
  $$select public.set_issue_status('00000000-0000-4000-e000-000000000901', true)$$,
  '42501', 'not_allowed',
  'a reader cannot mark a breakdown as fixed'
);

-- Lucía is not a member.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000914", "role": "authenticated"}';
select is((select count(*)::int from public.flat_issues), 0, 'an outsider sees no breakdowns');
select is(
  (select count(*)::int from storage.objects where bucket_id = 'flat-issue-photos'
     and name = '00000000-0000-4000-b000-000000000911/00000000-0000-4000-e000-000000000902'),
  0,
  'an outsider cannot open a breakdown photo even knowing its path'
);
select throws_ok(
  $$select public.set_issue_status('00000000-0000-4000-e000-000000000901', true)$$,
  'P0001', 'issue_not_found',
  'an outsider cannot change a breakdown'
);

-- Pedro (another editor) fixes Ana's breakdown but cannot delete it.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000915", "role": "authenticated"}';
select results_eq(
  $$select status, fixed_by from public.set_issue_status('00000000-0000-4000-e000-000000000901', true)$$,
  $$values ('fixed'::text, '00000000-0000-4000-a000-000000000915'::uuid)$$,
  'an editor marks a breakdown as fixed'
);
select results_eq(
  $$select status, fixed_at, fixed_by from public.set_issue_status('00000000-0000-4000-e000-000000000901', false)$$,
  $$values ('pending'::text, null::timestamptz, null::uuid)$$,
  'an editor puts a breakdown back to pending'
);
select throws_ok(
  $$select public.delete_issue('00000000-0000-4000-e000-000000000902')$$,
  '42501', 'not_issue_author',
  'an editor cannot delete someone else''s breakdown'
);
-- Storage blocks direct deletes unless this is set; the Storage API sets it
-- before deleting, so with it the RLS delete policy is what decides.
set local storage.allow_delete_query = 'true';
with removed as (
  delete from storage.objects
  where bucket_id = 'flat-issue-photos'
    and name = '00000000-0000-4000-b000-000000000911/00000000-0000-4000-e000-000000000902'
  returning 1
)
select is((select count(*)::int from removed), 0, 'an editor cannot delete someone else''s breakdown photo');
insert into storage.objects (bucket_id, name, owner_id, metadata) values (
  'flat-issue-photos', '00000000-0000-4000-b000-000000000911/00000000-0000-4000-e000-000000000905',
  '00000000-0000-4000-a000-000000000915', '{"mimetype": "image/jpeg", "size": 2048}');
with removed as (
  delete from storage.objects
  where bucket_id = 'flat-issue-photos'
    and name = '00000000-0000-4000-b000-000000000911/00000000-0000-4000-e000-000000000905'
  returning 1
)
select is((select count(*)::int from removed), 1, 'an editor deletes a photo they uploaded');

-- The author and the owner delete.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000912", "role": "authenticated"}';
select is(
  public.delete_issue('00000000-0000-4000-e000-000000000901'),
  null::text,
  'the author deletes their breakdown; without a photo there is no file to remove'
);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000911", "role": "authenticated"}';
select is(
  public.delete_issue('00000000-0000-4000-e000-000000000902'),
  '00000000-0000-4000-b000-000000000911/00000000-0000-4000-e000-000000000902',
  'the owner deletes any breakdown and gets its photo path back'
);
with removed as (
  delete from storage.objects
  where bucket_id = 'flat-issue-photos'
    and name = '00000000-0000-4000-b000-000000000911/00000000-0000-4000-e000-000000000902'
  returning 1
)
select is((select count(*)::int from removed), 1, 'the owner deletes any breakdown photo');
select throws_ok(
  $$select public.delete_issue('00000000-0000-4000-e000-000000000902')$$,
  'P0001', 'issue_not_found',
  'a deleted breakdown no longer exists'
);

-- Account deletion: Pedro leaves a shared flat, Lucía deletes her solo flat.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000915", "role": "authenticated"}';
select public.report_issue(
  '00000000-0000-4000-e000-000000000906', '00000000-0000-4000-b000-000000000911',
  'Caldera', null, false);
select public.delete_my_account();
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000914", "role": "authenticated"}';
select public.create_flat(
  '00000000-0000-4000-b000-000000000912', 'Solo', 'Calle 2', '2026-09-01', '2027-06-30');
select public.report_issue(
  '00000000-0000-4000-e000-000000000907', '00000000-0000-4000-b000-000000000912',
  'Ducha', null, false);
select public.delete_my_account();

reset role;
set local role postgres;
select is(
  (select count(*)::int from public.flat_issues
     where flat_id = '00000000-0000-4000-b000-000000000912'),
  0,
  'deleting the account of a flat''s only member removes its breakdowns'
);
select is(
  (select count(*)::int from public.flat_issues
     where created_by = '00000000-0000-4000-a000-000000000915'),
  1,
  'a shared flat keeps the breakdowns of a deleted account'
);

-- An archived flat is read-only.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000911", "role": "authenticated"}';
select public.set_flat_archived('00000000-0000-4000-b000-000000000911', true);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000912", "role": "authenticated"}';
select throws_ok(
  $$select public.report_issue(
    '00000000-0000-4000-e000-000000000908', '00000000-0000-4000-b000-000000000911',
    'Tarde', null, false)$$,
  'P0001', 'flat_archived',
  'an archived flat accepts no new breakdowns'
);
select throws_ok(
  $$select public.set_issue_status('00000000-0000-4000-e000-000000000906', true)$$,
  'P0001', 'flat_archived',
  'the status of a breakdown in an archived flat cannot change'
);
select throws_ok(
  $$insert into storage.objects (bucket_id, name, owner_id, metadata) values (
    'flat-issue-photos', '00000000-0000-4000-b000-000000000911/00000000-0000-4000-e000-000000000908',
    '00000000-0000-4000-a000-000000000912', '{"mimetype": "image/jpeg", "size": 10}')$$,
  '42501', null,
  'an archived flat accepts no breakdown photos'
);
select is(
  (select count(*)::int from public.flat_issues),
  1,
  'members keep reading the breakdowns of an archived flat'
);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000911", "role": "authenticated"}';
select throws_ok(
  $$select public.delete_issue('00000000-0000-4000-e000-000000000906')$$,
  'P0001', 'flat_archived',
  'breakdowns of an archived flat cannot be deleted'
);

select * from finish();
rollback;
