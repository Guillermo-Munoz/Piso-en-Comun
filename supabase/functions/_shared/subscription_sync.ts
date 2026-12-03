// Stores a Stripe subscription in public.subscriptions. Shared by the
// webhook and by the checkout (which repairs a subscription the webhook
// missed), so both apply exactly the same rules.
import { admin, storedSubscription, stripe } from './clients.ts';
import { rowFromStripe, shouldStore } from './subscription_rules.ts';

// Postgres error raised when the user_id no longer exists in auth.users.
const FOREIGN_KEY_VIOLATION = '23503';
const ENDED = new Set(['canceled', 'incomplete_expired']);

export type SyncOutcome = 'ok' | 'no user' | 'stale' | 'user deleted';

/**
 * Reads the subscription's current state from Stripe (events can arrive
 * late or out of order) and stores it. Throws on unexpected errors, so the
 * webhook answers 500 and Stripe retries.
 */
export async function syncSubscription(subscriptionId: string): Promise<SyncOutcome> {
  const current = await stripe.subscriptions.retrieve(subscriptionId);
  const row = rowFromStripe(current as never);
  if (!row) {
    console.warn('subscription without user_id metadata', current.id);
    return 'no user';
  }

  const existing = await storedSubscription(row.user_id);
  if (!shouldStore(existing, current as never, new Date())) return 'stale';

  const { error } = await admin.from('subscriptions').upsert(row, { onConflict: 'user_id' });
  if (error?.code === FOREIGN_KEY_VIOLATION) {
    // The account was deleted: stop billing it instead of retrying forever.
    if (!ENDED.has(current.status)) await stripe.subscriptions.cancel(current.id);
    return 'user deleted';
  }
  if (error) throw error;
  return 'ok';
}
