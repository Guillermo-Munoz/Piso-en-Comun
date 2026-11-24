-- Profiles: signup trigger, privileges and row level security.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(13);

-- Two accounts, created like a signup would.
insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-4000-a000-000000000001', 'paula@test.local', '{"display_name": "  Paula  "}'),
  ('00000000-0000-4000-a000-000000000002', 'ana@test.local', '{}');

select has_table('public', 'profiles', 'profiles table exists');
select is(
  (select relrowsecurity from pg_class where oid = 'public.profiles'::regclass),
  true,
  'RLS is enabled on profiles'
);
select is(
  (select display_name from public.profiles where id = '00000000-0000-4000-a000-000000000001'),
  'Paula',
  'signup creates the profile with the trimmed display name'
);
select is(
  (select display_name from public.profiles where id = '00000000-0000-4000-a000-000000000002'),
  'ana',
  'without a display name, the profile uses the part of the email before @'
);

-- Act as Paula through the Data API roles.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000001", "role": "authenticated"}';

select is(
  (select count(*)::int from public.profiles),
  1,
  'a user only sees their own profile'
);
select is(
  (select display_name from public.profiles),
  'Paula',
  'the visible profile is the user''s own'
);

update public.profiles set display_name = 'Hacked'
  where id = '00000000-0000-4000-a000-000000000002';
update public.profiles set display_name = 'Paula G.'
  where id = '00000000-0000-4000-a000-000000000001';

select throws_ok(
  $$update public.profiles set display_name = '   '
    where id = '00000000-0000-4000-a000-000000000001'$$,
  '23514',
  null,
  'a blank display name is rejected'
);
select throws_ok(
  $$update public.profiles set created_at = now()
    where id = '00000000-0000-4000-a000-000000000001'$$,
  '42501',
  null,
  'users cannot change columns other than display_name'
);
select throws_ok(
  $$insert into public.profiles (id, display_name)
    values ('00000000-0000-4000-a000-000000000003', 'Ghost')$$,
  '42501',
  null,
  'users cannot insert profiles directly'
);
select throws_ok(
  $$delete from public.profiles$$,
  '42501',
  null,
  'users cannot delete profiles'
);

set local role anon;
select throws_ok(
  $$select * from public.profiles$$,
  '42501',
  null,
  'anonymous requests cannot read profiles'
);

-- Back to the owner role to check the results of Paula's updates.
reset role;
set local role postgres;

select is(
  (select display_name from public.profiles where id = '00000000-0000-4000-a000-000000000002'),
  'ana',
  'updating another user''s profile changes nothing'
);
select is(
  (select display_name from public.profiles where id = '00000000-0000-4000-a000-000000000001'),
  'Paula G.',
  'users can rename themselves'
);

select * from finish();
rollback;
