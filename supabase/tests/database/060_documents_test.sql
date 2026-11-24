-- Documents: private bucket, Storage policies by flat membership, entries
-- that only exist for files that exist, and delete rights.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(18);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000201', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000202', 'ana@test.local', '{"display_name": "Ana"}', now()),
  ('00000000-0000-4000-a000-000000000203', 'marcos@test.local', '{"display_name": "Marcos"}', now()),
  ('00000000-0000-4000-a000-000000000204', 'lucia@test.local', '{"display_name": "Lucía"}', now());

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000201", "role": "authenticated"}';
select public.create_flat(
  '00000000-0000-4000-b000-000000000201', 'Piso', 'Calle Mayor 1', '2026-09-01', '2027-06-30');

reset role;
set local role postgres;
insert into public.flat_members (flat_id, user_id, role) values
  ('00000000-0000-4000-b000-000000000201', '00000000-0000-4000-a000-000000000202', 'editor'),
  ('00000000-0000-4000-b000-000000000201', '00000000-0000-4000-a000-000000000203', 'reader');

select is(
  (select public from storage.buckets where id = 'flat-documents'),
  false,
  'the documents bucket is private'
);
select results_eq(
  $$select file_size_limit, allowed_mime_types from storage.buckets where id = 'flat-documents'$$,
  $$values (10485760::bigint, array['application/pdf', 'image/jpeg', 'image/png'])$$,
  'Storage limits files to 10 MB of PDF, JPEG or PNG'
);

-- Paula uploads the contract (what Storage writes on upload).
insert into storage.objects (bucket_id, name, owner_id, metadata) values (
  'flat-documents',
  '00000000-0000-4000-b000-000000000201/00000000-0000-4000-e000-000000000201',
  '00000000-0000-4000-a000-000000000201',
  '{"mimetype": "application/pdf", "size": 52000}'
);

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000201", "role": "authenticated"}';
select throws_ok(
  $$select public.register_document(
    '00000000-0000-4000-e000-000000000299', '00000000-0000-4000-b000-000000000201', 'Sin archivo')$$,
  'P0001', 'document_file_missing',
  'no entry is created for a file that is not in Storage'
);
select results_eq(
  $$select mime_type, size_bytes from public.register_document(
    '00000000-0000-4000-e000-000000000201', '00000000-0000-4000-b000-000000000201', 'Contrato')$$,
  $$values ('application/pdf', 52000::bigint)$$,
  'the entry takes type and size from Storage once the file exists'
);
select lives_ok(
  $$select public.register_document(
    '00000000-0000-4000-e000-000000000201', '00000000-0000-4000-b000-000000000201', 'Contrato')$$,
  'repeating the registration succeeds'
);
select is(
  (select count(*)::int from public.flat_documents),
  1,
  'repeating the registration does not duplicate the entry'
);

-- Members read; acceptance criterion 10: an outsider cannot, even with the path.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000203", "role": "authenticated"}';
select is(
  (select count(*)::int from storage.objects where bucket_id = 'flat-documents'
     and name = '00000000-0000-4000-b000-000000000201/00000000-0000-4000-e000-000000000201'),
  1,
  'a reader can open the file'
);
select throws_ok(
  $$insert into storage.objects (bucket_id, name, owner_id, metadata) values (
    'flat-documents', '00000000-0000-4000-b000-000000000201/00000000-0000-4000-e000-000000000203',
    '00000000-0000-4000-a000-000000000203', '{"mimetype": "image/png", "size": 10}')$$,
  '42501', null,
  'a reader cannot upload files'
);

set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000204", "role": "authenticated"}';
select is(
  (select count(*)::int from storage.objects where bucket_id = 'flat-documents'
     and name = '00000000-0000-4000-b000-000000000201/00000000-0000-4000-e000-000000000201'),
  0,
  'an outsider cannot open the file even knowing its path'
);
select is((select count(*)::int from public.flat_documents), 0, 'an outsider sees no documents');
select throws_ok(
  $$insert into storage.objects (bucket_id, name, owner_id, metadata) values (
    'flat-documents', '00000000-0000-4000-b000-000000000201/00000000-0000-4000-e000-000000000204',
    '00000000-0000-4000-a000-000000000204', '{"mimetype": "image/png", "size": 10}')$$,
  '42501', null,
  'an outsider cannot upload files to the flat'
);

-- Ana (editor) uploads her own photo and registers it.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000202", "role": "authenticated"}';
select lives_ok(
  $$insert into storage.objects (bucket_id, name, owner_id, metadata) values (
    'flat-documents', '00000000-0000-4000-b000-000000000201/00000000-0000-4000-e000-000000000202',
    '00000000-0000-4000-a000-000000000202', '{"mimetype": "image/jpeg", "size": 2048}')$$,
  'an editor uploads a file'
);
select public.register_document(
  '00000000-0000-4000-e000-000000000202', '00000000-0000-4000-b000-000000000201', 'Foto de la gotera');
select throws_ok(
  $$select public.delete_document('00000000-0000-4000-e000-000000000201')$$,
  '42501', 'not_document_author',
  'an editor cannot delete someone else''s document'
);
-- Storage blocks direct deletes unless this is set; the Storage API sets it
-- before deleting, so with it the RLS delete policy is what decides.
set local storage.allow_delete_query = 'true';
with removed as (
  delete from storage.objects
  where bucket_id = 'flat-documents'
    and name = '00000000-0000-4000-b000-000000000201/00000000-0000-4000-e000-000000000201'
  returning 1
)
select is((select count(*)::int from removed), 0, 'an editor cannot delete someone else''s file');

set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000203", "role": "authenticated"}';
select throws_ok(
  $$select public.register_document(
    '00000000-0000-4000-e000-000000000202', '00000000-0000-4000-b000-000000000201', 'X')$$,
  '42501', 'not_allowed',
  'a reader cannot register documents'
);

-- The owner deletes any document; an archived flat accepts no uploads.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000201", "role": "authenticated"}';
select lives_ok(
  $$select public.delete_document('00000000-0000-4000-e000-000000000202')$$,
  'the owner deletes any document'
);
select public.set_flat_archived('00000000-0000-4000-b000-000000000201', true);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000202", "role": "authenticated"}';
select throws_ok(
  $$insert into storage.objects (bucket_id, name, owner_id, metadata) values (
    'flat-documents', '00000000-0000-4000-b000-000000000201/00000000-0000-4000-e000-000000000205',
    '00000000-0000-4000-a000-000000000202', '{"mimetype": "image/png", "size": 10}')$$,
  '42501', null,
  'an archived flat accepts no uploads'
);
select is(
  (select count(*)::int from public.flat_documents),
  1,
  'members keep reading the documents of an archived flat'
);

select * from finish();
rollback;
