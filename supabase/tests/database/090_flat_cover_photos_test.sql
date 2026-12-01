-- Flat cover photos: private bucket readable by members, uploads and changes
-- by the owner of an active flat only, through set_flat_cover.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(24);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000901', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000902', 'ana@test.local', '{"display_name": "Ana"}', now()),
  ('00000000-0000-4000-a000-000000000903', 'marcos@test.local', '{"display_name": "Marcos"}', now()),
  ('00000000-0000-4000-a000-000000000904', 'lucia@test.local', '{"display_name": "Lucía"}', now());

-- Paula owns both flats.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000901", "role": "authenticated"}';
select public.create_flat(
  '00000000-0000-4000-b000-000000000901', 'Piso', 'Calle Mayor 1', '2026-09-01', '2027-06-30');
select public.create_flat(
  '00000000-0000-4000-b000-000000000902', 'Otro piso', 'Calle Mayor 2', '2026-09-01', '2027-06-30');

reset role;
set local role postgres;
insert into public.flat_members (flat_id, user_id, role) values
  ('00000000-0000-4000-b000-000000000901', '00000000-0000-4000-a000-000000000902', 'editor'),
  ('00000000-0000-4000-b000-000000000901', '00000000-0000-4000-a000-000000000903', 'reader');
-- A file in the flat's folder that Ana put there some other way.
insert into storage.objects (bucket_id, name, owner_id, metadata) values (
  'flat-covers',
  '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000999',
  '00000000-0000-4000-a000-000000000902',
  '{"mimetype": "image/jpeg", "size": 2048}'
);

select is(
  (select public from storage.buckets where id = 'flat-covers'),
  false,
  'the covers bucket is private'
);
select results_eq(
  $$select file_size_limit, allowed_mime_types from storage.buckets where id = 'flat-covers'$$,
  $$values (5242880::bigint, array['image/jpeg', 'image/png', 'image/webp'])$$,
  'Storage limits covers to 5 MB of JPEG, PNG or WebP'
);
select throws_ok(
  $$update public.flats set cover_path = 'not-a-path'
    where id = '00000000-0000-4000-b000-000000000901'$$,
  '23514', null,
  'a cover path outside the flat''s folder is rejected by the table'
);

-- Paula uploads two covers for the flat and one for the other flat.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000901", "role": "authenticated"}';
select lives_ok(
  $$insert into storage.objects (bucket_id, name, owner_id, metadata) values
    ('flat-covers', '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000901',
     '00000000-0000-4000-a000-000000000901', '{"mimetype": "image/jpeg", "size": 2048}'),
    ('flat-covers', '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000902',
     '00000000-0000-4000-a000-000000000901', '{"mimetype": "image/jpeg", "size": 2048}'),
    ('flat-covers', '00000000-0000-4000-b000-000000000902/00000000-0000-4000-d000-000000000903',
     '00000000-0000-4000-a000-000000000901', '{"mimetype": "image/jpeg", "size": 2048}')$$,
  'the owner uploads cover photos'
);

-- Editors and readers neither upload nor set the cover.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000902", "role": "authenticated"}';
select throws_ok(
  $$insert into storage.objects (bucket_id, name, owner_id, metadata) values (
    'flat-covers', '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000904',
    '00000000-0000-4000-a000-000000000902', '{"mimetype": "image/jpeg", "size": 2048}')$$,
  '42501', null,
  'an editor cannot upload a cover'
);
select throws_ok(
  $$select public.set_flat_cover('00000000-0000-4000-b000-000000000901',
    '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000901')$$,
  '42501', 'not_flat_owner',
  'an editor cannot set the cover'
);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000903", "role": "authenticated"}';
select throws_ok(
  $$select public.set_flat_cover('00000000-0000-4000-b000-000000000901',
    '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000901')$$,
  '42501', 'not_flat_owner',
  'a reader cannot set the cover'
);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000904", "role": "authenticated"}';
select throws_ok(
  $$select public.set_flat_cover('00000000-0000-4000-b000-000000000901', null)$$,
  '42501', 'not_flat_owner',
  'an outsider cannot remove the cover'
);

-- The owner can only point the cover at a file of hers in this flat's folder.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000901", "role": "authenticated"}';
select throws_ok(
  $$select public.set_flat_cover('00000000-0000-4000-b000-000000000901',
    '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000998')$$,
  'P0001', 'cover_not_found',
  'a cover whose file is not in Storage is refused'
);
select throws_ok(
  $$select public.set_flat_cover('00000000-0000-4000-b000-000000000901',
    '00000000-0000-4000-b000-000000000902/00000000-0000-4000-d000-000000000903')$$,
  'P0001', 'cover_not_found',
  'the file of another flat is refused'
);
select throws_ok(
  $$select public.set_flat_cover('00000000-0000-4000-b000-000000000901',
    '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000999')$$,
  'P0001', 'cover_not_found',
  'a file the owner did not upload is refused'
);

select is(
  public.set_flat_cover('00000000-0000-4000-b000-000000000901',
    '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000901'),
  null,
  'the first cover has no previous file'
);
select is(
  public.set_flat_cover('00000000-0000-4000-b000-000000000901',
    '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000902'),
  '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000901',
  'changing the cover returns the previous file so the app removes it'
);
select is(
  public.set_flat_cover('00000000-0000-4000-b000-000000000901',
    '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000902'),
  null,
  'setting the same cover again returns no file to remove'
);
select throws_ok(
  $$update public.flats set cover_path = null
    where id = '00000000-0000-4000-b000-000000000901'$$,
  '42501', null,
  'the owner cannot change the cover column directly'
);

-- Every member sees the cover; an outsider does not, even knowing the path.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000903", "role": "authenticated"}';
select is(
  (select cover_path from public.flats where id = '00000000-0000-4000-b000-000000000901'),
  '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000902',
  'a reader sees the cover path of the flat'
);
select is(
  (select count(*)::int from storage.objects where bucket_id = 'flat-covers'
     and name = '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000902'),
  1,
  'a reader can open the cover'
);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000904", "role": "authenticated"}';
select is(
  (select count(*)::int from storage.objects where bucket_id = 'flat-covers'
     and name = '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000902'),
  0,
  'an outsider cannot open the cover even knowing its path'
);

-- Removing the cover returns its file.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000901", "role": "authenticated"}';
select is(
  public.set_flat_cover('00000000-0000-4000-b000-000000000901', null),
  '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000902',
  'removing the cover returns its file'
);
select is(
  (select cover_path from public.flats where id = '00000000-0000-4000-b000-000000000901'),
  null,
  'the flat has no cover after removing it'
);

-- Storage blocks direct deletes unless this is set; the Storage API sets it
-- before deleting, so with it the RLS delete policies are what decide.
set local storage.allow_delete_query = 'true';
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000902", "role": "authenticated"}';
with removed as (
  delete from storage.objects
  where bucket_id = 'flat-covers'
    and name = '00000000-0000-4000-b000-000000000901/00000000-0000-4000-d000-000000000901'
  returning 1
)
select is((select count(*)::int from removed), 0, 'an editor cannot delete a cover file');

-- An archived flat keeps its cover as it is.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000901", "role": "authenticated"}';
select public.set_flat_archived('00000000-0000-4000-b000-000000000902', true);
select throws_ok(
  $$select public.set_flat_cover('00000000-0000-4000-b000-000000000902',
    '00000000-0000-4000-b000-000000000902/00000000-0000-4000-d000-000000000903')$$,
  'P0001', 'flat_archived',
  'the cover of an archived flat cannot change'
);
select throws_ok(
  $$insert into storage.objects (bucket_id, name, owner_id, metadata) values (
    'flat-covers', '00000000-0000-4000-b000-000000000902/00000000-0000-4000-d000-000000000905',
    '00000000-0000-4000-a000-000000000901', '{"mimetype": "image/jpeg", "size": 2048}')$$,
  '42501', null,
  'an archived flat accepts no cover uploads'
);
with removed as (
  delete from storage.objects
  where bucket_id = 'flat-covers'
    and name = '00000000-0000-4000-b000-000000000902/00000000-0000-4000-d000-000000000903'
  returning 1
)
select is((select count(*)::int from removed), 1,
  'the owner can still empty the folder of an archived flat');

select * from finish();
rollback;
