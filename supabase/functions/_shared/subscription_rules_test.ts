// deno test supabase/functions/_shared/subscription_rules_test.ts
import { assertEquals } from 'jsr:@std/assert@1';
import {
  checkoutDecision,
  hasAccess,
  rowFromStripe,
  shouldStore,
  type StoredSubscription,
  type StripeSubscriptionLike,
} from './subscription_rules.ts';

const now = new Date('2026-12-01T12:00:00Z');
const stored = (over: Partial<StoredSubscription> = {}): StoredSubscription => ({
  stripe_customer_id: 'cus_1',
  stripe_subscription_id: 'sub_1',
  status: 'active',
  current_period_end: '2026-12-20T00:00:00Z',
  ...over,
});
const stripeSub = (over: Partial<StripeSubscriptionLike> = {}): StripeSubscriptionLike => ({
  id: 'sub_1',
  status: 'trialing',
  customer: 'cus_1',
  trial_end: 1_798_761_600,
  metadata: { user_id: 'user-1' },
  current_period_end: 1_798_761_600,
  ...over,
});

Deno.test('a new customer gets the 30-day trial, anyone with a past subscription does not', () => {
  assertEquals(checkoutDecision([]), { allowed: true, trialDays: 30 });
  assertEquals(checkoutDecision(['canceled']), { allowed: true, trialDays: undefined });
  assertEquals(checkoutDecision(['incomplete_expired']), { allowed: true, trialDays: undefined });
});

Deno.test('a live or unpaid subscription blocks a second checkout', () => {
  for (const status of ['trialing', 'active', 'past_due', 'unpaid', 'incomplete', 'paused']) {
    assertEquals(checkoutDecision(['canceled', status]).allowed, false, status);
  }
});

Deno.test('access needs a trial or paid status and a period not yet ended', () => {
  assertEquals(hasAccess(null, now), false);
  assertEquals(hasAccess(stored({ status: 'trialing' }), now), true);
  assertEquals(hasAccess(stored({ status: 'active' }), now), true);
  assertEquals(hasAccess(stored({ status: 'past_due' }), now), false);
  assertEquals(hasAccess(stored({ status: 'canceled' }), now), false);
  assertEquals(hasAccess(stored({ current_period_end: '2026-11-30T00:00:00Z' }), now), false);
  // Without a known end date the extras stay closed.
  assertEquals(hasAccess(stored({ current_period_end: null }), now), false);
});

Deno.test('the stored row comes from the subscription and its user', () => {
  const row = rowFromStripe(stripeSub({ customer: { id: 'cus_9' } }));
  assertEquals(row?.user_id, 'user-1');
  assertEquals(row?.stripe_customer_id, 'cus_9');
  assertEquals(row?.status, 'trialing');
  assertEquals(row?.current_period_end, new Date(1_798_761_600 * 1000).toISOString());
});

Deno.test('newer API versions: the period end is read from the first item', () => {
  const row = rowFromStripe(stripeSub({
    current_period_end: undefined,
    items: { data: [{ current_period_end: 1_800_000_000 }] },
  }));
  assertEquals(row?.current_period_end, new Date(1_800_000_000 * 1000).toISOString());
});

Deno.test('a subscription without a user is ignored', () => {
  assertEquals(rowFromStripe(stripeSub({ metadata: {} })), null);
});

Deno.test('a late event about an old subscription cannot close a newer one', () => {
  const current = stored({ stripe_subscription_id: 'sub_new', status: 'active' });
  assertEquals(shouldStore(current, stripeSub({ id: 'sub_old', status: 'canceled' }), now), false);
  assertEquals(shouldStore(current, stripeSub({ id: 'sub_new', status: 'canceled' }), now), true);
  assertEquals(shouldStore(null, stripeSub(), now), true);
  assertEquals(
    shouldStore(stored({ status: 'canceled' }), stripeSub({ id: 'sub_2', status: 'canceled' }), now),
    true,
  );
});
