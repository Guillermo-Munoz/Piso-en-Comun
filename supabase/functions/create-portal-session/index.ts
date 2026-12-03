// Opens Stripe's customer portal, where the user cancels the subscription
// or changes the card.
import {
  corsHeaders,
  json,
  returnUrl,
  storedSubscription,
  stripe,
  stripeFailure,
  userFrom,
} from '../_shared/clients.ts';

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (req.method !== 'POST') return json({ error: 'method_not_allowed' }, 405);

  const user = await userFrom(req);
  if (!user) return json({ error: 'unauthorized' }, 401);

  try {
    const existing = await storedSubscription(user.id);
    if (!existing) return json({ error: 'no_subscription' }, 404);
    const session = await stripe.billingPortal.sessions.create({
      customer: existing.stripe_customer_id,
      return_url: returnUrl('portal'),
    });
    return json({ url: session.url });
  } catch (error) {
    return stripeFailure(error, 'portal_failed');
  }
});
