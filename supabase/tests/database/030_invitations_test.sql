-- Invitations: creation, acceptance rules, idempotency, revocation, expiry,
-- archived flats and role changes.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(27);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-0000000000c1', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-0000000000c2', 'ana@test.local', '{"display_name": "Ana"}', now()),
  ('00000000-0000-4000-a000-0000000000c3', 'marcos@test.local', '{"display_name": "Marcos"}', now()),
  ('00000000-0000-4000-a000-0000000000c4', 'lucia@test.local', '{"display_name": "Lucía"}', now());

-- Paula creates the flat and invites Ana as editor.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000c1", "email": "paula@test.local", "role": "authenticated"}';
select public.create_flat(
  '00000000-0000-4000-b000-0000000000c1', 'Piso', 'Calle Mayor 1', '2026-09-01', '2027-06-30');

select isnt(
  (select set_config('test.ana_code', code, true)
   from public.create_invitation('00000000-0000-4000-b000-0000000000c1', '  Ana@Test.local ', 'editor')),
  null,
  'the owner creates an invitation and receives its code'
);
select throws_ok(
  $$select * from public.create_invitation('00000000-0000-4000-b000-0000000000c1', 'x@test.local', 'owner')$$,
  '22023', 'invalid_role',
  'invitations can only grant editor or reader'
);
select is(
  (select count(*)::int from public.flat_invitations),
  1,
  'the owner sees the flat invitations'
);

reset role;
set local role postgres;
select is(
  (select email from public.flat_invitations where flat_id = '00000000-0000-4000-b000-0000000000c1'),
  'ana@test.local',
  'the invited email is stored normalized'
);
select isnt(
  (select token_hash from public.flat_invitations where flat_id = '00000000-0000-4000-b000-0000000000c1'),
  current_setting('test.ana_code'),
  'only a hash of the code is stored'
);

-- Acceptance criterion: Marcos uses the code issued for Ana's email.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000c3", "email": "marcos@test.local", "role": "authenticated"}';
select throws_ok(
  $$select * from public.accept_invitation(current_setting('test.ana_code'))$$,
  'P0001', 'invitation_wrong_account',
  'another account cannot use the invitation'
);
select throws_ok(
  $$select * from public.accept_invitation('ZZZZZ-ZZZZZ')$$,
  'P0001', 'invitation_not_found',
  'an unknown code is rejected'
);
select throws_ok(
  $$select * from public.create_invitation('00000000-0000-4000-b000-0000000000c1', 'x@test.local', 'reader')$$,
  '42501', 'not_flat_owner',
  'a non-member cannot invite'
);

reset role;
set local role postgres;
select is(
  (select used_at from public.flat_invitations where email = 'ana@test.local'),
  null,
  'the rejected attempt leaves the invitation available for Ana'
);

-- Acceptance criterion: Ana accepts (twice, as from two devices).
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000c2", "email": "ana@test.local", "role": "authenticated"}';
select results_eq(
  $$select role::text, already_member from public.accept_invitation(current_setting('test.ana_code'))$$,
  $$values ('editor', false)$$,
  'Ana joins as editor'
);
select results_eq(
  $$select role::text, already_member from public.accept_invitation(current_setting('test.ana_code'))$$,
  $$values ('editor', true)$$,
  'repeating the request returns the existing membership'
);
select results_eq(
  $$select already_member from public.accept_invitation(lower(replace(current_setting('test.ana_code'), '-', ' ')))$$,
  $$values (true)$$,
  'codes are accepted in lower case and with any separator'
);
select is(
  (select count(*)::int from public.flat_members where user_id = '00000000-0000-4000-a000-0000000000c2'),
  1,
  'Ana is a member exactly once'
);
select is((select count(*)::int from public.flat_invitations), 0, 'an editor does not see invitations');
select throws_ok(
  $$select * from public.create_invitation('00000000-0000-4000-b000-0000000000c1', 'x@test.local', 'reader')$$,
  '42501', 'not_flat_owner',
  'an editor cannot invite'
);

-- Paula: duplicates, replacement and revocation.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000c1", "email": "paula@test.local", "role": "authenticated"}';
select throws_ok(
  $$select * from public.create_invitation('00000000-0000-4000-b000-0000000000c1', 'ana@test.local', 'reader')$$,
  'P0001', 'already_member',
  'members cannot be invited again'
);
select set_config('test.marcos_code_1', code, true)
  from public.create_invitation('00000000-0000-4000-b000-0000000000c1', 'marcos@test.local', 'reader');
select set_config('test.marcos_code_2', code, true)
  from public.create_invitation('00000000-0000-4000-b000-0000000000c1', 'marcos@test.local', 'reader');
select is(
  (select count(*)::int from public.flat_invitations
   where email = 'marcos@test.local' and revoked_at is not null),
  1,
  'a new invitation for the same email revokes the previous one'
);
select isnt(
  (select revoked_at from public.revoke_invitation(
    (select id from public.flat_invitations where email = 'marcos@test.local' and revoked_at is null))),
  null,
  'the owner revokes a pending invitation'
);

set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000c3", "email": "marcos@test.local", "role": "authenticated"}';
select throws_ok(
  $$select * from public.accept_invitation(current_setting('test.marcos_code_2'))$$,
  'P0001', 'invitation_revoked',
  'a revoked invitation is rejected'
);

-- Expired and archived.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000c1", "email": "paula@test.local", "role": "authenticated"}';
select set_config('test.lucia_code', code, true)
  from public.create_invitation('00000000-0000-4000-b000-0000000000c1', 'lucia@test.local', 'reader');
reset role;
set local role postgres;
update public.flat_invitations set expires_at = now() - interval '1 minute'
  where email = 'lucia@test.local';

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000c4", "email": "lucia@test.local", "role": "authenticated"}';
select throws_ok(
  $$select * from public.accept_invitation(current_setting('test.lucia_code'))$$,
  'P0001', 'invitation_expired',
  'an expired invitation is rejected'
);

set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000c1", "email": "paula@test.local", "role": "authenticated"}';
select set_config('test.lucia_code', code, true)
  from public.create_invitation('00000000-0000-4000-b000-0000000000c1', 'lucia@test.local', 'reader');
select public.set_flat_archived('00000000-0000-4000-b000-0000000000c1', true);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000c4", "email": "lucia@test.local", "role": "authenticated"}';
select throws_ok(
  $$select * from public.accept_invitation(current_setting('test.lucia_code'))$$,
  'P0001', 'flat_archived',
  'invitations cannot be accepted while the flat is archived'
);
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000c1", "email": "paula@test.local", "role": "authenticated"}';
select public.set_flat_archived('00000000-0000-4000-b000-0000000000c1', false);

-- Role changes.
select is(
  (select role::text from public.change_member_role(
    '00000000-0000-4000-b000-0000000000c1', '00000000-0000-4000-a000-0000000000c2', 'reader')),
  'reader',
  'the owner changes Ana from editor to reader'
);
select throws_ok(
  $$select public.change_member_role(
    '00000000-0000-4000-b000-0000000000c1', '00000000-0000-4000-a000-0000000000c1', 'reader')$$,
  'P0001', 'member_not_found',
  'the owner role cannot be changed'
);
select throws_ok(
  $$select public.change_member_role(
    '00000000-0000-4000-b000-0000000000c1', '00000000-0000-4000-a000-0000000000c2', 'owner')$$,
  '22023', 'invalid_role',
  'nobody can be made owner'
);

set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-0000000000c2", "email": "ana@test.local", "role": "authenticated"}';
select throws_ok(
  $$select public.change_member_role(
    '00000000-0000-4000-b000-0000000000c1', '00000000-0000-4000-a000-0000000000c2', 'editor')$$,
  '42501', 'not_flat_owner',
  'members cannot change roles'
);
-- Policies read the role on every request, so Ana's next write already sees
-- the new role whatever her screen shows.
select is(
  (select private.can_write_flat('00000000-0000-4000-b000-0000000000c1')),
  false,
  'after the change, Ana''s next request is checked as a reader'
);

set local role anon;
select throws_ok(
  $$select * from public.accept_invitation(current_setting('test.ana_code'))$$,
  '42501', null,
  'anonymous requests cannot accept invitations'
);

select * from finish();
rollback;
