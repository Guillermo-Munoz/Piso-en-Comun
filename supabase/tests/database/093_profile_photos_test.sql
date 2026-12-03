-- Profile photos: private bucket readable by the account and its flatmates,
-- uploads into one's own folder only, set through set_profile_photo.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(20);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000931', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000932', 'ana@test.local', '{"display_name": "Ana"}', now()),
  ('00000000-0000-4000-a000-000000000933', 'lucia@test.local', '{"display_name": "Lucía"}', now());

-- Paula and Ana share a flat; Lucía shares nothing with them.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000931", "role": "authenticated"}';
select public.create_flat(
  '00000000-0000-4000-b000-000000000931', 'Piso', 'Calle Mayor 1', '2026-09-01', '2027-06-30');
reset role;
set local role postgres;
insert into public.flat_members (flat_id, user_id, role) values
  ('00000000-0000-4000-b000-000000000931', '00000000-0000-4000-a000-000000000932', 'editor');
-- A file in Paula's folder that Ana put there some other way.
insert into storage.objects (bucket_id, name, owner_id, metadata) values (
  'profile-photos',
  '00000000-0000-4000-a000-000000000931/00000000-0000-4000-d000-000000000939',
  '00000000-0000-4000-a000-000000000932',
  '{"mimetype": "image/jpeg", "size": 2048}'
);

select is(
  (select public from storage.buckets where id = 'profile-photos'),
  false,
  'the profile photos bucket is private'
);
select results_eq(
  $$select file_size_limit, allowed_mime_types from storage.buckets where id = 'profile-photos'$$,
  $$values (5242880::bigint, array['image/jpeg', 'image/png', 'image/webp'])$$,
  'Storage limits profile photos to 5 MB of JPEG, PNG or WebP'
);
select ok(
  not has_function_privilege('anon', 'public.set_profile_photo(text)', 'execute'),
  'anon cannot run set_profile_photo'
);

-- Paula uploads two photos into her folder; Ana uploads one into hers.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000931", "role": "authenticated"}';
select lives_ok(
  $$insert into storage.objects (bucket_id, name, owner_id, metadata) values
    ('profile-photos', '00000000-0000-4000-a000-000000000931/00000000-0000-4000-d000-000000000931',
     '00000000-0000-4000-a000-000000000931', '{"mimetype": "image/jpeg", "size": 2048}'),
    ('profile-photos', '00000000-0000-4000-a000-000000000931/00000000-0000-4000-d000-000000000932',
     '00000000-0000-4000-a000-000000000931', '{"mimetype": "image/jpeg", "size": 2048}')$$,
  'the owner uploads photos into her own folder'
);
select throws_ok(
  $$insert into storage.objects (bucket_id, name, owner_id, metadata) values (
    'profile-photos', '00000000-0000-4000-a000-000000000932/00000000-0000-4000-d000-000000000933',
    '00000000-0000-4000-a000-000000000931', '{"mimetype": "image/jpeg", "size": 2048}')$$,
  '42501', null,
  'nobody uploads into another user''s folder'
);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000932", "role": "authenticated"}';
select lives_ok(
  $$insert into storage.objects (bucket_id, name, owner_id, metadata) values (
    'profile-photos', '00000000-0000-4000-a000-000000000932/00000000-0000-4000-d000-000000000934',
    '00000000-0000-4000-a000-000000000932', '{"mimetype": "image/jpeg", "size": 2048}')$$,
  'Ana uploads a photo into her own folder'
);

-- Only a file of one's own, already in one's own folder, becomes the photo.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000931", "role": "authenticated"}';
select throws_ok(
  $$select public.set_profile_photo(
    '00000000-0000-4000-a000-000000000932/00000000-0000-4000-d000-000000000934')$$,
  '22023', 'invalid_photo_path',
  'a path in another user''s folder is refused'
);
select throws_ok(
  $$select public.set_profile_photo(
    '00000000-0000-4000-a000-000000000931/00000000-0000-4000-d000-000000000938')$$,
  '22023', 'invalid_photo_path',
  'a path whose file is not in Storage is refused'
);
select throws_ok(
  $$select public.set_profile_photo(
    '00000000-0000-4000-a000-000000000931/00000000-0000-4000-d000-000000000939')$$,
  '22023', 'invalid_photo_path',
  'a file in her folder that she did not upload is refused'
);

select is(
  public.set_profile_photo(
    '00000000-0000-4000-a000-000000000931/00000000-0000-4000-d000-000000000931'),
  null,
  'the first photo has no previous file'
);
select is(
  public.set_profile_photo(
    '00000000-0000-4000-a000-000000000931/00000000-0000-4000-d000-000000000932'),
  '00000000-0000-4000-a000-000000000931/00000000-0000-4000-d000-000000000931',
  'changing the photo returns the previous file so the app removes it'
);
select throws_ok(
  $$update public.profiles set avatar_path = null
    where id = '00000000-0000-4000-a000-000000000931'$$,
  '42501', null,
  'the owner cannot change the photo column directly'
);

-- A flatmate sees the path and the file; an outsider sees neither.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000932", "role": "authenticated"}';
select is(
  (select avatar_path from public.profiles where id = '00000000-0000-4000-a000-000000000931'),
  '00000000-0000-4000-a000-000000000931/00000000-0000-4000-d000-000000000932',
  'a flatmate sees the photo path'
);
select is(
  (select count(*)::int from storage.objects where bucket_id = 'profile-photos'
     and name = '00000000-0000-4000-a000-000000000931/00000000-0000-4000-d000-000000000932'),
  1,
  'a flatmate can open the photo'
);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000933", "role": "authenticated"}';
select is(
  (select count(*)::int from storage.objects where bucket_id = 'profile-photos'
     and name = '00000000-0000-4000-a000-000000000931/00000000-0000-4000-d000-000000000932'),
  0,
  'an outsider cannot open the photo even knowing its path'
);
reset role;
set local role anon;
select is(
  (select count(*)::int from storage.objects where bucket_id = 'profile-photos'),
  0,
  'anon sees no profile photo'
);

-- Storage blocks direct deletes unless this is set; the Storage API sets it
-- before deleting, so with it the RLS delete policies are what decide.
reset role;
set local role authenticated;
set local storage.allow_delete_query = 'true';
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000932", "role": "authenticated"}';
with removed as (
  delete from storage.objects
  where bucket_id = 'profile-photos'
    and name = '00000000-0000-4000-a000-000000000931/00000000-0000-4000-d000-000000000931'
  returning 1
)
select is((select count(*)::int from removed), 0, 'a flatmate cannot delete someone''s photo');

-- Clearing returns the file, and the profile shows the initial again.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000931", "role": "authenticated"}';
select is(
  public.set_profile_photo(null),
  '00000000-0000-4000-a000-000000000931/00000000-0000-4000-d000-000000000932',
  'removing the photo returns its file'
);
select is(
  (select avatar_path from public.profiles where id = '00000000-0000-4000-a000-000000000931'),
  null,
  'the profile has no photo after removing it'
);

-- A deleted account never keeps a photo, even if the app did not clear it.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000932", "role": "authenticated"}';
select public.set_profile_photo(
  '00000000-0000-4000-a000-000000000932/00000000-0000-4000-d000-000000000934');
reset role;
set local role postgres;
update public.profiles set deleted_at = now()
where id = '00000000-0000-4000-a000-000000000932';
select is(
  (select avatar_path from public.profiles where id = '00000000-0000-4000-a000-000000000932'),
  null,
  'marking a profile deleted clears its photo'
);

select * from finish();
rollback;
