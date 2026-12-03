// Opens Stripe Checkout for the premium subscription: 30 days free for a
// new customer, then 1 € per month (STRIPE_PRICE_ID). The price and the
// trial are decided here, never by the app.
import {
  corsHeaders,
  json,
  returnUrl,
  stripe,
  stripeFailure,
  userFrom,
} from '../_shared/clients.ts';
import { checkoutDecision } from '../_shared/subscription_rules.ts';
import { syncSubscription } from '../_shared/subscription_sync.ts';

const FINISHED = new Set(['canceled', 'incomplete_expired']);

/**
 * One Stripe customer per user, found by the user id kept in its metadata.
 * Looking it up in Stripe instead of in public.subscriptions means a second
 * Checkout opened before the webhook arrives still finds the first one.
 */
async function customerFor(userId: string, email: string | undefined) {
  const found = await stripe.customers.search({
    query: `metadata['user_id']:'${userId}'`,
    limit: 1,
  });
  if (found.data.length > 0) return found.data[0];
  return await stripe.customers.create({ email, metadata: { user_id: userId } });
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (req.method !== 'POST') return json({ error: 'method_not_allowed' }, 405);

  const user = await userFrom(req);
  if (!user) return json({ error: 'unauthorized' }, 401);

  try {
    const customer = await customerFor(user.id, user.email);
    const subscriptions = await stripe.subscriptions.list({
      customer: customer.id,
      status: 'all',
      limit: 100,
    });
    const decision = checkoutDecision(subscriptions.data.map((s) => s.status));
    if (!decision.allowed) {
      // The user already has a live subscription in Stripe. If the webhook
      // missed it, store it now, so tapping the button again repairs the
      // app's state instead of only refusing a second subscription.
      const live = subscriptions.data.find((s) => !FINISHED.has(s.status));
      if (live) {
        try {
          console.log('checkout repair', await syncSubscription(live.id));
        } catch (error) {
          console.error('checkout repair failed', error);
        }
      }
      return json({ error: 'already_subscribed' }, 409);
    }

    const session = await stripe.checkout.sessions.create({
      mode: 'subscription',
      customer: customer.id,
      line_items: [{ price: Deno.env.get('STRIPE_PRICE_ID'), quantity: 1 }],
      client_reference_id: user.id,
      subscription_data: {
        metadata: { user_id: user.id },
        ...(decision.trialDays ? { trial_period_days: decision.trialDays } : {}),
      },
      success_url: returnUrl('success'),
      cancel_url: returnUrl('cancel'),
    });
    return json({ url: session.url });
  } catch (error) {
    return stripeFailure(error, 'checkout_failed');
  }
});
