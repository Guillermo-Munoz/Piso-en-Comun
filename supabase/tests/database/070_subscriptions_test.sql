-- Premium subscriptions: only the Stripe webhook (service role) writes them,
-- each user reads only their own, and my_subscription() is the single rule
-- that unlocks the extras.
begin;
-- See 000_setup_test.sql: hosted projects need the postgres role for pgTAP.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;

select plan(16);

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('00000000-0000-4000-a000-000000000301', 'paula@test.local', '{"display_name": "Paula"}', now()),
  ('00000000-0000-4000-a000-000000000302', 'ana@test.local', '{"display_name": "Ana"}', now()),
  ('00000000-0000-4000-a000-000000000303', 'marcos@test.local', '{"display_name": "Marcos"}', now()),
  ('00000000-0000-4000-a000-000000000304', 'lucia@test.local', '{"display_name": "Lucía"}', now());

-- What the webhook writes: Paula in her trial, Ana paying, Marcos canceled,
-- Lucía never subscribed.
insert into public.subscriptions
  (user_id, stripe_customer_id, stripe_subscription_id, status, trial_end, current_period_end)
values
  ('00000000-0000-4000-a000-000000000301', 'cus_paula', 'sub_paula', 'trialing',
   now() + interval '20 days', now() + interval '20 days'),
  ('00000000-0000-4000-a000-000000000302', 'cus_ana', 'sub_ana', 'active',
   null, now() + interval '10 days'),
  ('00000000-0000-4000-a000-000000000303', 'cus_marcos', 'sub_marcos', 'canceled',
   now() - interval '40 days', now() - interval '10 days');

select is(
  (select relrowsecurity from pg_class where oid = 'public.subscriptions'::regclass),
  true,
  'subscriptions has row level security'
);

-- Paula.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000301", "role": "authenticated"}';

select results_eq(
  $$select user_id::text from public.subscriptions$$,
  $$values ('00000000-0000-4000-a000-000000000301')$$,
  'a user reads only their own subscription'
);
select results_eq(
  $$select has_access, status from public.my_subscription()$$,
  $$values (true, 'trialing')$$,
  'a user in the trial has access to the extras'
);
select throws_ok(
  $$insert into public.subscriptions (user_id, stripe_customer_id, status)
    values ('00000000-0000-4000-a000-000000000301', 'cus_fake', 'active')$$,
  '42501',
  null,
  'a user cannot write a subscription'
);
select throws_ok(
  $$update public.subscriptions set current_period_end = now() + interval '10 years'$$,
  '42501',
  null,
  'a user cannot extend their own subscription'
);
select throws_ok(
  $$delete from public.subscriptions$$,
  '42501',
  null,
  'a user cannot delete a subscription'
);

-- Ana pays.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000302", "role": "authenticated"}';
select results_eq(
  $$select has_access, status from public.my_subscription()$$,
  $$values (true, 'active')$$,
  'a paying user has access to the extras'
);

-- Marcos canceled.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000303", "role": "authenticated"}';
select results_eq(
  $$select has_access, status from public.my_subscription()$$,
  $$values (false, 'canceled')$$,
  'a canceled subscription gives no access'
);

-- Lucía never subscribed.
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000304", "role": "authenticated"}';
select is_empty(
  $$select * from public.my_subscription()$$,
  'a user who never subscribed has no subscription'
);
select is_empty(
  $$select * from public.subscriptions$$,
  'a user without a subscription sees no other user''s'
);

-- A missed webhook must not keep the extras open: an active status whose
-- period already ended gives no access.
reset role;
set local role postgres;
update public.subscriptions set current_period_end = now() - interval '1 day'
where user_id = '00000000-0000-4000-a000-000000000302';
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-4000-a000-000000000302", "role": "authenticated"}';
select results_eq(
  $$select has_access from public.my_subscription()$$,
  $$values (false)$$,
  'an active status past its period end gives no access'
);

-- A payment problem closes the extras until Stripe reports the payment.
reset role;
set local role postgres;
update public.subscriptions set status = 'past_due', current_period_end = now() + interval '5 days'
where user_id = '00000000-0000-4000-a000-000000000302';
set local role authenticated;
select results_eq(
  $$select has_access from public.my_subscription()$$,
  $$values (false)$$,
  'a past_due subscription gives no access'
);

-- Without a known end date the extras stay closed.
reset role;
set local role postgres;
update public.subscriptions set status = 'active', current_period_end = null
where user_id = '00000000-0000-4000-a000-000000000302';
set local role authenticated;
select results_eq(
  $$select has_access from public.my_subscription()$$,
  $$values (false)$$,
  'a subscription without an end date gives no access'
);

-- Unknown statuses are rejected, so a typo cannot open the extras.
reset role;
set local role postgres;
select throws_ok(
  $$update public.subscriptions set status = 'free_forever'
    where user_id = '00000000-0000-4000-a000-000000000302'$$,
  '23514',
  null,
  'an unknown status is rejected'
);

-- Anonymous visitors cannot ask.
set local role anon;
select throws_ok(
  $$select * from public.my_subscription()$$,
  '42501',
  null,
  'an anonymous visitor cannot read subscription state'
);

-- Deleting the account (delete_my_account removes the auth user) removes
-- its subscription row with it.
reset role;
set local role postgres;
delete from auth.users where id = '00000000-0000-4000-a000-000000000303';
select is_empty(
  $$select 1 from public.subscriptions
    where user_id = '00000000-0000-4000-a000-000000000303'$$,
  'deleting the account removes its subscription'
);

select * from finish();
rollback;
