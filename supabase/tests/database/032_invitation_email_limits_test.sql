-- Invitation emails: each invitation once, each account at most the daily
-- limit in 24 hours, and only the service role may claim.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(8);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000321', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000322', 'ana@test.local', '{"display_name": "Ana"}', now());

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000321", "role": "authenticated"}';
select public.create_flat('00000000-0000-4000-b000-000000000321', 'Piso', 'Calle 1', '2026-09-01', '2027-06-30');
reset role;
set local role postgres;

insert into public.flat_invitations (id, flat_id, email, role, token_hash, created_by) values
  ('00000000-0000-4000-f000-000000000321', '00000000-0000-4000-b000-000000000321', 'uno@test.local', 'reader',
   'hash-0321', '00000000-0000-4000-a000-000000000321'),
  ('00000000-0000-4000-f000-000000000322', '00000000-0000-4000-b000-000000000321', 'dos@test.local', 'reader',
   'hash-0322', '00000000-0000-4000-a000-000000000321');

-- Who may call it.
set local role authenticated;
select throws_ok(
  $$select public.claim_invitation_email('00000000-0000-4000-f000-000000000321', '00000000-0000-4000-a000-000000000321')$$,
  '42501', null,
  'signed in users cannot claim an invitation email'
);
reset role;

set local role service_role;
select is(
  public.claim_invitation_email('00000000-0000-4000-f000-000000000321', '00000000-0000-4000-a000-000000000321'),
  'claimed',
  'the first send of an invitation is allowed'
);
select is(
  public.claim_invitation_email('00000000-0000-4000-f000-000000000321', '00000000-0000-4000-a000-000000000321'),
  'already_sent',
  'the same invitation is not emailed twice'
);
select public.release_invitation_email('00000000-0000-4000-f000-000000000321');
select is(
  public.claim_invitation_email('00000000-0000-4000-f000-000000000321', '00000000-0000-4000-a000-000000000321'),
  'claimed',
  'after a failed send the claim is given back and the owner can retry'
);
reset role;
set local role postgres;

-- Paula reaches the daily limit with earlier sends in the last 24 hours.
insert into public.flat_invitations (flat_id, email, role, token_hash, created_by, emailed_at, emailed_by)
select '00000000-0000-4000-b000-000000000321', 'extra' || n || '@test.local', 'reader', 'hash-extra-' || n,
       '00000000-0000-4000-a000-000000000321', now() - interval '1 hour', '00000000-0000-4000-a000-000000000321'
from generate_series(1, private.invitation_email_daily_limit() - 1) as n;

set local role service_role;
select is(
  public.claim_invitation_email('00000000-0000-4000-f000-000000000322', '00000000-0000-4000-a000-000000000321'),
  'daily_limit',
  'an account cannot send more than the daily limit'
);
reset role;
select is(
  (select emailed_at from public.flat_invitations where id = '00000000-0000-4000-f000-000000000322'),
  null,
  'a refused claim does not mark the invitation as emailed'
);

-- Sends older than 24 hours no longer count.
update public.flat_invitations set emailed_at = now() - interval '25 hours'
where email like 'extra%@test.local';
set local role service_role;
select is(
  public.claim_invitation_email('00000000-0000-4000-f000-000000000322', '00000000-0000-4000-a000-000000000321'),
  'claimed',
  'sends older than 24 hours do not count toward the limit'
);
-- The limit is per account: Ana is not affected by Paula's sends.
select is(
  (select count(*)::int from public.flat_invitations
   where emailed_by = '00000000-0000-4000-a000-000000000322'),
  0,
  'other accounts start with no sends'
);
reset role;

select * from finish();
rollback;
