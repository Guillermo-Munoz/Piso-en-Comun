// Pure rules shared by the subscription Edge Functions, kept apart from
// Stripe and Supabase so they can be tested on their own.

/** Days of free trial before the first 1 € charge. */
export const TRIAL_DAYS = 30;

/** Statuses that unlock the extras, as in public.my_subscription(). */
const ACCESS_STATUSES = new Set(['trialing', 'active']);

/** A row of public.subscriptions, as the functions read it. */
export interface StoredSubscription {
  stripe_customer_id: string;
  stripe_subscription_id: string | null;
  status: string;
  current_period_end: string | null;
}

/** The parts of a Stripe subscription the webhook stores. */
export interface StripeSubscriptionLike {
  id: string;
  status: string;
  customer: string | { id: string };
  trial_end: number | null;
  metadata: Record<string, string>;
  // Older API versions carry the period on the subscription, newer ones on
  // each item.
  current_period_end?: number | null;
  items?: { data: Array<{ current_period_end?: number | null }> };
}

/**
 * Same rule as public.my_subscription(): status and date must both allow
 * it. Without a known end date the extras stay closed.
 */
export function hasAccess(row: StoredSubscription | null, now: Date): boolean {
  if (!row || !ACCESS_STATUSES.has(row.status)) return false;
  return row.current_period_end !== null && new Date(row.current_period_end) > now;
}

/** Statuses after which a subscription can no longer charge the user. */
const FINISHED_STATUSES = new Set(['canceled', 'incomplete_expired']);

/**
 * Whether a customer may open a new Checkout, given the statuses of all the
 * subscriptions Stripe has for them. A subscription that is live or waiting
 * for a payment blocks a second one, so nobody is charged twice. The trial
 * is offered once: only to a customer who never had a subscription.
 */
export function checkoutDecision(statuses: string[]): {
  allowed: boolean;
  trialDays: number | undefined;
} {
  const allowed = statuses.every((status) => FINISHED_STATUSES.has(status));
  return { allowed, trialDays: statuses.length === 0 ? TRIAL_DAYS : undefined };
}

const toIso = (seconds: number | null | undefined) =>
  seconds == null ? null : new Date(seconds * 1000).toISOString();

/** The row to store for a Stripe subscription, or null if it has no user. */
export function rowFromStripe(sub: StripeSubscriptionLike) {
  const userId = sub.metadata?.user_id;
  if (!userId) return null;
  return {
    user_id: userId,
    stripe_customer_id: typeof sub.customer === 'string' ? sub.customer : sub.customer.id,
    stripe_subscription_id: sub.id,
    status: sub.status,
    trial_end: toIso(sub.trial_end),
    current_period_end: toIso(
      sub.current_period_end ?? sub.items?.data?.[0]?.current_period_end ?? null,
    ),
    updated_at: new Date().toISOString(),
  };
}

/**
 * An event about an old subscription must not overwrite a newer one that
 * still grants access (for example the late cancellation of a subscription
 * the user already replaced).
 */
export function shouldStore(
  existing: StoredSubscription | null,
  incoming: StripeSubscriptionLike,
  now: Date,
): boolean {
  if (!existing || existing.stripe_subscription_id === incoming.id) return true;
  if (ACCESS_STATUSES.has(incoming.status)) return true;
  return !hasAccess(existing, now);
}
