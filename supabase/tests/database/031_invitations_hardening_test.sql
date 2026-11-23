-- Invitation hardening: confirmed email required, unbiased codes, and
-- replacement of an open invitation for the same email.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(5);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-0000000000d1', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-0000000000d2', 'ana@test.local', '{"display_name": "Ana"}', null);

-- 300 codes: every one matches the format and uses only the alphabet.
select is(
  (select count(*)::int
   from (select private.new_invitation_code() as code from generate_series(1, 300)) c
   where code ~ '^[ABCDEFGHJKMNPQRSTUVWXYZ2-9]{5}-[ABCDEFGHJKMNPQRSTUVWXYZ2-9]{5}$'),
  300,
  'codes are 10 symbols from the unambiguous alphabet'
);
select is(
  (select count(distinct private.new_invitation_code())::int from generate_series(1, 300)),
  300,
  'codes do not repeat'
);

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000d1", "email": "paula@test.local", "role": "authenticated"}';
select public.create_flat(
  '00000000-0000-4000-b000-0000000000d1', 'Piso', 'Calle Mayor 1', '2026-09-01', '2027-06-30');
select set_config('test.code', code, true)
  from public.create_invitation('00000000-0000-4000-b000-0000000000d1', 'ana@test.local', 'editor');
select set_config('test.code', code, true)
  from public.create_invitation('00000000-0000-4000-b000-0000000000d1', 'ana@test.local', 'editor');
select is(
  (select count(*)::int from public.flat_invitations
   where email = 'ana@test.local' and used_at is null and revoked_at is null),
  1,
  'inviting the same email twice leaves a single open invitation'
);

-- Ana's account exists, but her email is not confirmed: the JWT claim alone
-- is not enough to accept.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000d2", "email": "ana@test.local", "role": "authenticated"}';
select throws_ok(
  $$select * from public.accept_invitation(current_setting('test.code'))$$,
  'P0001', 'email_not_confirmed',
  'an unconfirmed email cannot accept an invitation'
);

reset role;
set local role postgres;
update auth.users set email_confirmed_at = now()
  where id = '00000000-0000-4000-a000-0000000000d2';
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000d2", "email": "ana@test.local", "role": "authenticated"}';
select results_eq(
  $$select role::text, already_member from public.accept_invitation(current_setting('test.code'))$$,
  $$values ('editor', false)$$,
  'once confirmed, the same account accepts the invitation'
);

select * from finish();
rollback;
