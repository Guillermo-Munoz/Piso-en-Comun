-- Premium subscriptions (Stripe, test mode): a 30-day trial, then 1 €/month,
-- unlocking only the extras. The base features of the brief never depend on
-- this table.
--
-- Rows are written only by the stripe-webhook Edge Function, which uses the
-- service role. Users can read their own row and nothing else, so nobody can
-- unlock the extras by writing to the table.
--
-- Account deletion: delete_my_account is not changed. Deleting the auth user
-- cascades to this row; the webhook then cancels any live Stripe
-- subscription whose user no longer exists.
--
-- Idempotent DDL without drop statements: a failed push on the hosted
-- project is not rolled back, and it can be re-applied as is.

create table if not exists public.subscriptions (
  user_id uuid primary key references auth.users (id) on delete cascade,
  stripe_customer_id text not null unique,
  stripe_subscription_id text unique,
  -- Stripe's subscription statuses, stored as Stripe sends them.
  status text not null
    constraint subscriptions_status check (status in (
      'trialing', 'active', 'past_due', 'canceled', 'unpaid',
      'incomplete', 'incomplete_expired', 'paused'
    )),
  trial_end timestamptz,
  -- End of the trial or of the period already paid.
  current_period_end timestamptz,
  updated_at timestamptz not null default now()
);

revoke all on public.subscriptions from anon, authenticated;
grant select on public.subscriptions to authenticated;
alter table public.subscriptions enable row level security;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'subscriptions'
      and policyname = 'subscriptions_select_own'
  ) then
    create policy subscriptions_select_own on public.subscriptions
      for select to authenticated
      using (user_id = (select auth.uid()));
  end if;
end
$$;

-- The only rule that unlocks the extras: a trial or a paid subscription
-- whose period has not ended. Checking the date as well means a missed
-- webhook can never keep the extras open; without a known end date the
-- extras stay closed. No row means the user never subscribed, so the app
-- offers the trial.
create or replace function public.my_subscription()
returns table (
  has_access boolean,
  status text,
  trial_end timestamptz,
  current_period_end timestamptz
)
language sql stable security definer set search_path = ''
as $$
  select
    s.status in ('trialing', 'active')
      and coalesce(s.current_period_end > now(), false),
    s.status,
    s.trial_end,
    s.current_period_end
  from public.subscriptions s
  where s.user_id = (select auth.uid())
$$;

revoke execute on function public.my_subscription() from public, anon;
grant execute on function public.my_subscription() to authenticated;
