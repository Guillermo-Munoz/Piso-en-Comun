// Receives Stripe's subscription events and keeps public.subscriptions up
// to date. It is the only writer of that table. Deployed with
// --no-verify-jwt: Stripe sends no Supabase JWT, so the Stripe signature is
// what authenticates the request.
import Stripe from 'npm:stripe@17.7.0';
import { admin, storedSubscription, stripe } from '../_shared/clients.ts';
import { rowFromStripe, shouldStore } from '../_shared/subscription_rules.ts';

const cryptoProvider = Stripe.createSubtleCryptoProvider();
const HANDLED = new Set([
  'customer.subscription.created',
  'customer.subscription.updated',
  'customer.subscription.deleted',
  'customer.subscription.trial_will_end',
  'customer.subscription.paused',
  'customer.subscription.resumed',
]);
// Postgres error raised when the user_id no longer exists in auth.users.
const FOREIGN_KEY_VIOLATION = '23503';
const ENDED = new Set(['canceled', 'incomplete_expired']);

Deno.serve(async (req) => {
  const signature = req.headers.get('stripe-signature');
  if (!signature) return new Response('missing signature', { status: 400 });

  let event: Stripe.Event;
  try {
    event = await stripe.webhooks.constructEventAsync(
      await req.text(),
      signature,
      Deno.env.get('STRIPE_WEBHOOK_SECRET') ?? '',
      undefined,
      cryptoProvider,
    );
  } catch (error) {
    console.error('invalid Stripe signature', error);
    return new Response('invalid signature', { status: 400 });
  }

  if (!HANDLED.has(event.type)) return new Response('ignored', { status: 200 });

  try {
    // Events can arrive late or out of order: read the subscription's
    // current state from Stripe instead of trusting the event payload.
    const fromEvent = event.data.object as Stripe.Subscription;
    const current = await stripe.subscriptions.retrieve(fromEvent.id);
    const row = rowFromStripe(current as never);
    if (!row) {
      console.warn('subscription without user_id metadata', current.id);
      return new Response('no user', { status: 200 });
    }

    const existing = await storedSubscription(row.user_id);
    if (!shouldStore(existing, current as never, new Date())) {
      return new Response('stale', { status: 200 });
    }

    const { error } = await admin.from('subscriptions').upsert(row, { onConflict: 'user_id' });
    if (error?.code === FOREIGN_KEY_VIOLATION) {
      // The account was deleted: stop billing it instead of retrying forever.
      if (!ENDED.has(current.status)) await stripe.subscriptions.cancel(current.id);
      return new Response('user deleted', { status: 200 });
    }
    if (error) throw error;
    return new Response('ok', { status: 200 });
  } catch (error) {
    // A 500 makes Stripe retry the event later.
    console.error('stripe-webhook failed', event.type, error);
    return new Response('error', { status: 500 });
  }
});
