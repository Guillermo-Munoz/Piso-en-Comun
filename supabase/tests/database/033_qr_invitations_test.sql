-- QR invitations: not bound to an email, single use, valid one minute, only
-- the owner creates them and a new one replaces the previous one.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(13);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000331', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000332', 'lucia@test.local', '{"display_name": "Lucía"}', now()),
  ('00000000-0000-4000-a000-000000000333', 'marcos@test.local', '{"display_name": "Marcos"}', now()),
  ('00000000-0000-4000-a000-000000000334', 'nuevo@test.local', '{"display_name": "Nuevo"}', null);

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000331", "role": "authenticated"}';
select public.create_flat('00000000-0000-4000-b000-000000000331', 'Piso', 'Calle 1', '2026-09-01', '2027-06-30');

select is(
  (select expires_at from public.create_qr_invitation('00000000-0000-4000-b000-000000000331', 'reader')
   where set_config('test.first_qr', code, true) is not null),
  now() + interval '1 minute',
  'a QR invitation is valid for one minute'
);
select throws_ok(
  $$select * from public.create_qr_invitation('00000000-0000-4000-b000-000000000331', 'owner')$$,
  '22023', 'invalid_role',
  'a QR invitation can only grant editor or reader'
);
select isnt(
  (select set_config('test.qr', code, true)
   from public.create_qr_invitation('00000000-0000-4000-b000-000000000331', 'reader')),
  null,
  'the owner can generate another QR'
);

reset role;
set local role postgres;
select is(
  (select count(*)::int from public.flat_invitations
   where flat_id = '00000000-0000-4000-b000-000000000331' and email is null),
  2,
  'QR invitations are stored without an email'
);
select is(
  (select count(*)::int from public.flat_invitations
   where flat_id = '00000000-0000-4000-b000-000000000331' and email is null
     and used_at is null and revoked_at is null),
  1,
  'a new QR revokes the previous open one'
);

-- Only the owner creates them.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000333", "role": "authenticated"}';
select throws_ok(
  $$select * from public.create_qr_invitation('00000000-0000-4000-b000-000000000331', 'editor')$$,
  '42501', 'not_flat_owner',
  'only the owner creates QR invitations'
);

-- An account without a confirmed email cannot use one.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000334", "role": "authenticated"}';
select throws_ok(
  $$select * from public.accept_invitation(current_setting('test.qr'))$$,
  'P0001', 'email_not_confirmed',
  'a QR invitation still needs a confirmed account'
);

-- Any confirmed account joins with the role the owner chose.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000332", "role": "authenticated"}';
select results_eq(
  $$select role::text, already_member from public.accept_invitation(current_setting('test.qr'))$$,
  $$values ('reader', false)$$,
  'any confirmed account joins with a QR invitation'
);

-- Single use.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000333", "role": "authenticated"}';
select throws_ok(
  $$select * from public.accept_invitation(current_setting('test.qr'))$$,
  'P0001', 'invitation_used',
  'a QR invitation works only once'
);
select throws_ok(
  $$select * from public.accept_invitation(current_setting('test.first_qr'))$$,
  'P0001', 'invitation_revoked',
  'a replaced QR no longer works'
);

-- Expired after its minute.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000331", "role": "authenticated"}';
select set_config('test.late_qr', code, true)
from public.create_qr_invitation('00000000-0000-4000-b000-000000000331', 'editor');
reset role;
set local role postgres;
update public.flat_invitations set expires_at = now() - interval '1 second'
where flat_id = '00000000-0000-4000-b000-000000000331' and email is null
  and used_at is null and revoked_at is null;
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000333", "role": "authenticated"}';
select throws_ok(
  $$select * from public.accept_invitation(current_setting('test.late_qr'))$$,
  'P0001', 'invitation_expired',
  'a QR invitation expires after its minute'
);

-- Email invitations keep their email binding.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000331", "role": "authenticated"}';
select set_config('test.email_code', code, true)
from public.create_invitation('00000000-0000-4000-b000-000000000331', 'otra@test.local', 'editor');
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000333", "role": "authenticated"}';
select throws_ok(
  $$select * from public.accept_invitation(current_setting('test.email_code'))$$,
  'P0001', 'invitation_wrong_account',
  'an email invitation still works only for its email'
);
reset role;
set local role postgres;
select is(
  (select expires_at from public.flat_invitations where email = 'otra@test.local'),
  now() + interval '7 days',
  'an email invitation is still valid for seven days'
);

select * from finish();
rollback;
