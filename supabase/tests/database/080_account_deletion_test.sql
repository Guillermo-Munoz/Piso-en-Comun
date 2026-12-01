-- Account deletion: the auth user goes, the profile is anonymized, flats with
-- no other active member are deleted, shared flats keep their history and get
-- a new owner.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(22);

-- Paula deletes her account. Ana and Marcos stay. Lucía already deleted hers.
insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000801', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000802', 'ana@test.local', '{"display_name": "Ana"}', now()),
  ('00000000-0000-4000-a000-000000000803', 'marcos@test.local', '{"display_name": "Marcos"}', now()),
  ('00000000-0000-4000-a000-000000000804', 'lucia@test.local', '{"display_name": "Lucía"}', now());

-- Paula owns S (alone), X (shared) and Y (only a deleted account besides her).
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000801", "role": "authenticated"}';
select public.create_flat('00000000-0000-4000-b000-000000000801', 'Solo', 'Calle 1', '2026-09-01', '2027-06-30');
select public.create_flat('00000000-0000-4000-b000-000000000802', 'Compartido', 'Calle 2', '2026-09-01', '2027-06-30');
select public.create_flat('00000000-0000-4000-b000-000000000803', 'Fantasma', 'Calle 3', '2026-09-01', '2027-06-30');
-- Ana owns Z, where Paula is an editor.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000802", "role": "authenticated"}';
select public.create_flat('00000000-0000-4000-b000-000000000804', 'De Ana', 'Calle 4', '2026-09-01', '2027-06-30');

reset role;
set local role postgres;
-- In X Marcos joined before Ana, but an editor inherits before a reader.
insert into public.flat_members (flat_id, user_id, role, joined_at) values
  ('00000000-0000-4000-b000-000000000802', '00000000-0000-4000-a000-000000000803', 'reader', now() - interval '2 days'),
  ('00000000-0000-4000-b000-000000000802', '00000000-0000-4000-a000-000000000802', 'editor', now() - interval '1 day'),
  ('00000000-0000-4000-b000-000000000803', '00000000-0000-4000-a000-000000000804', 'editor', now()),
  ('00000000-0000-4000-b000-000000000804', '00000000-0000-4000-a000-000000000801', 'editor', now());
update public.profiles set display_name = 'Cuenta eliminada', deleted_at = now()
where id = '00000000-0000-4000-a000-000000000804';

-- Content created by Paula in S and X.
insert into public.activities (flat_id, created_by, title, date, start_time, category) values
  ('00000000-0000-4000-b000-000000000801', '00000000-0000-4000-a000-000000000801', 'Limpieza', '2026-10-01', '10:00', 'cleaning'),
  ('00000000-0000-4000-b000-000000000802', '00000000-0000-4000-a000-000000000801', 'Compra', '2026-10-01', '11:00', 'shopping');
insert into public.expenses (id, flat_id, created_by, paid_by, title, amount_cents, date, category, split_mode) values
  ('00000000-0000-4000-c000-000000000801', '00000000-0000-4000-b000-000000000801',
   '00000000-0000-4000-a000-000000000801', '00000000-0000-4000-a000-000000000801', 'Luz', 1000, '2026-10-01', 'bills', 'equal'),
  ('00000000-0000-4000-c000-000000000802', '00000000-0000-4000-b000-000000000802',
   '00000000-0000-4000-a000-000000000801', '00000000-0000-4000-a000-000000000801', 'Agua', 3000, '2026-10-01', 'bills', 'equal');
insert into public.expense_splits (expense_id, flat_id, user_id, amount_cents, position) values
  ('00000000-0000-4000-c000-000000000801', '00000000-0000-4000-b000-000000000801', '00000000-0000-4000-a000-000000000801', 1000, 0),
  ('00000000-0000-4000-c000-000000000802', '00000000-0000-4000-b000-000000000802', '00000000-0000-4000-a000-000000000801', 1000, 0),
  ('00000000-0000-4000-c000-000000000802', '00000000-0000-4000-b000-000000000802', '00000000-0000-4000-a000-000000000802', 1000, 1),
  ('00000000-0000-4000-c000-000000000802', '00000000-0000-4000-b000-000000000802', '00000000-0000-4000-a000-000000000803', 1000, 2);
insert into storage.objects (bucket_id, name, owner_id, metadata) values (
  'flat-documents',
  '00000000-0000-4000-b000-000000000802/00000000-0000-4000-e000-000000000802',
  '00000000-0000-4000-a000-000000000801',
  '{"mimetype": "application/pdf", "size": 52000}'
);
insert into public.flat_documents (id, flat_id, created_by, title, storage_path, mime_type, size_bytes) values
  ('00000000-0000-4000-e000-000000000801', '00000000-0000-4000-b000-000000000801', '00000000-0000-4000-a000-000000000801',
   'Contrato', '00000000-0000-4000-b000-000000000801/00000000-0000-4000-e000-000000000801', 'application/pdf', 52000),
  ('00000000-0000-4000-e000-000000000802', '00000000-0000-4000-b000-000000000802', '00000000-0000-4000-a000-000000000801',
   'Contrato', '00000000-0000-4000-b000-000000000802/00000000-0000-4000-e000-000000000802', 'application/pdf', 52000);
-- One pending invitation by Paula in X, and the one Ana used.
insert into public.flat_invitations (id, flat_id, email, role, token_hash, created_by, used_at, used_by) values
  ('00000000-0000-4000-f000-000000000801', '00000000-0000-4000-b000-000000000802', 'nuevo@test.local', 'reader',
   'hash-pending-0801', '00000000-0000-4000-a000-000000000801', null, null),
  ('00000000-0000-4000-f000-000000000802', '00000000-0000-4000-b000-000000000802', 'ana@test.local', 'editor',
   'hash-used-0802', '00000000-0000-4000-a000-000000000801', now(), '00000000-0000-4000-a000-000000000802');

-- Files in archived flats: S has no other active member, Z does (Ana).
update public.flats set archived_at = now()
where id in ('00000000-0000-4000-b000-000000000801', '00000000-0000-4000-b000-000000000804');
insert into storage.objects (bucket_id, name, owner_id, metadata) values
  ('flat-documents', '00000000-0000-4000-b000-000000000801/00000000-0000-4000-e000-000000000801',
   '00000000-0000-4000-a000-000000000801', '{"mimetype": "application/pdf", "size": 52000}'),
  ('flat-documents', '00000000-0000-4000-b000-000000000804/00000000-0000-4000-e000-000000000804',
   '00000000-0000-4000-a000-000000000801', '{"mimetype": "application/pdf", "size": 52000}');

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000801", "role": "authenticated"}';
-- Storage blocks direct deletes unless this is set; the Storage API sets it
-- before deleting, so with it the RLS delete policies are what decide.
set local storage.allow_delete_query = 'true';
with removed as (
  delete from storage.objects
  where bucket_id = 'flat-documents'
    and name = '00000000-0000-4000-b000-000000000801/00000000-0000-4000-e000-000000000801'
  returning 1
)
select is((select count(*)::int from removed), 1,
  'a member alone in an archived flat can empty its folder before deleting the account');
with removed as (
  delete from storage.objects
  where bucket_id = 'flat-documents'
    and name = '00000000-0000-4000-b000-000000000804/00000000-0000-4000-e000-000000000804'
  returning 1
)
select is((select count(*)::int from removed), 0,
  'files of an archived flat with other active members stay read-only');
reset role;
set local role postgres;

-- Who may call it.
set local role anon;
select throws_ok(
  $$select public.delete_my_account()$$,
  '42501', null,
  'anon cannot call delete_my_account'
);
reset role;
set local role authenticated;
set local request.jwt.claims = '{"role": "authenticated"}';
select throws_ok(
  $$select public.delete_my_account()$$,
  '42501', 'not_authenticated',
  'a request without a user cannot delete an account'
);

-- Paula deletes her account.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000801", "role": "authenticated"}';
select results_eq(
  $$select * from public.account_deletion_solo_flats()$$,
  $$values ('00000000-0000-4000-b000-000000000801'::uuid), ('00000000-0000-4000-b000-000000000803'::uuid)$$,
  'solo flats are the ones with no other active member, deleted accounts excluded'
);
select lives_ok(
  $$select public.delete_my_account()$$,
  'a member can delete her own account'
);

-- Ana, a flatmate, now sees the anonymized name.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000802", "role": "authenticated"}';
select is(
  (select display_name from public.profiles where id = '00000000-0000-4000-a000-000000000801'),
  'Cuenta eliminada',
  'flatmates see the deleted account as Cuenta eliminada'
);

reset role;
set local role postgres;

-- The account itself.
select is(
  (select count(*)::int from auth.users where id = '00000000-0000-4000-a000-000000000801'),
  0,
  'the auth user is deleted'
);
select ok(
  (select deleted_at is not null and display_name = 'Cuenta eliminada'
   from public.profiles where id = '00000000-0000-4000-a000-000000000801'),
  'the profile stays, anonymized and marked as deleted'
);

-- Flats with no other active member.
select is(
  (select count(*)::int from public.flats
   where id in ('00000000-0000-4000-b000-000000000801', '00000000-0000-4000-b000-000000000803')),
  0,
  'flats with no other active member are deleted'
);
select is(
  (select count(*)::int from public.activities where flat_id = '00000000-0000-4000-b000-000000000801')
  + (select count(*)::int from public.expenses where flat_id = '00000000-0000-4000-b000-000000000801')
  + (select count(*)::int from public.flat_documents where flat_id = '00000000-0000-4000-b000-000000000801'),
  0,
  'their activities, expenses and documents go with them'
);

-- Shared flat X keeps its history.
select is(
  (select sum(amount_cents)::int from public.expense_splits where expense_id = '00000000-0000-4000-c000-000000000802'),
  3000,
  'shared expenses keep all their splits, so balances do not change'
);
select is(
  (select paid_by from public.expenses where id = '00000000-0000-4000-c000-000000000802'),
  '00000000-0000-4000-a000-000000000801'::uuid,
  'shared expenses stay attributed to the deleted account'
);
select is(
  (select count(*)::int from public.activities
   where flat_id = '00000000-0000-4000-b000-000000000802' and created_by = '00000000-0000-4000-a000-000000000801'),
  1,
  'shared activities stay'
);
select is(
  (select count(*)::int from public.flat_documents where id = '00000000-0000-4000-e000-000000000802')
  + (select count(*)::int from storage.objects
     where bucket_id = 'flat-documents'
       and name = '00000000-0000-4000-b000-000000000802/00000000-0000-4000-e000-000000000802'),
  2,
  'shared documents and their files stay'
);
select results_eq(
  $$select user_id, role::text from public.flat_members
    where flat_id = '00000000-0000-4000-b000-000000000802' order by user_id$$,
  $$values ('00000000-0000-4000-a000-000000000801'::uuid, 'reader'),
           ('00000000-0000-4000-a000-000000000802'::uuid, 'owner'),
           ('00000000-0000-4000-a000-000000000803'::uuid, 'reader')$$,
  'ownership passes to the editor before an earlier reader; the deleted account becomes reader'
);
select is(
  (select count(*)::int from public.flat_members
   where flat_id = '00000000-0000-4000-b000-000000000802' and role = 'owner'),
  1,
  'the shared flat keeps exactly one owner'
);
select isnt(
  (select revoked_at from public.flat_invitations where id = '00000000-0000-4000-f000-000000000801'),
  null,
  'pending invitations created by the deleted account are revoked'
);
select is(
  (select revoked_at from public.flat_invitations where id = '00000000-0000-4000-f000-000000000802'),
  null,
  'used invitations are left as they were'
);

-- Flat Z, where Paula was an editor.
select results_eq(
  $$select user_id, role::text from public.flat_members
    where flat_id = '00000000-0000-4000-b000-000000000804' order by user_id$$,
  $$values ('00000000-0000-4000-a000-000000000801'::uuid, 'reader'),
           ('00000000-0000-4000-a000-000000000802'::uuid, 'owner')$$,
  'in a flat she did not own, the deleted account becomes reader and the owner stays'
);

-- Other accounts are untouched.
select is(
  (select count(*)::int from auth.users
   where id in ('00000000-0000-4000-a000-000000000802', '00000000-0000-4000-a000-000000000803')),
  2,
  'other accounts are not deleted'
);
select is(
  (select display_name from public.profiles where id = '00000000-0000-4000-a000-000000000802'),
  'Ana',
  'other profiles are not renamed'
);

select * from finish();
rollback;
