// Receives Stripe's subscription and invoice events: keeps
// public.subscriptions up to date (its only writer besides the checkout's
// repair) and stores each invoice in public.invoices, emailing it once paid. Deployed with verify_jwt off: Stripe sends no Supabase JWT, so
// the Stripe signature is what authenticates the request.
import Stripe from 'npm:stripe@17.7.0';
import { stripe } from '../_shared/clients.ts';
import { syncInvoice } from '../_shared/invoice_sync.ts';
import { syncSubscription } from '../_shared/subscription_sync.ts';

const cryptoProvider = Stripe.createSubtleCryptoProvider();
const SUBSCRIPTION_EVENTS = new Set([
  'customer.subscription.created',
  'customer.subscription.updated',
  'customer.subscription.deleted',
  'customer.subscription.trial_will_end',
  'customer.subscription.paused',
  'customer.subscription.resumed',
]);
const INVOICE_EVENTS = new Set([
  'invoice.finalized',
  'invoice.paid',
  'invoice.payment_succeeded',
  'invoice.voided',
  'invoice.marked_uncollectible',
]);

/**
 * The subscription an event is about, or null when the event is not one we
 * act on. A finished Checkout also counts, so the subscription is stored
 * even if the endpoint does not listen to the customer.subscription events.
 */
function subscriptionIdOf(event: Stripe.Event): string | null {
  if (SUBSCRIPTION_EVENTS.has(event.type)) {
    return (event.data.object as Stripe.Subscription).id;
  }
  if (event.type === 'checkout.session.completed') {
    const session = event.data.object as Stripe.Checkout.Session;
    if (session.mode !== 'subscription' || !session.subscription) return null;
    return typeof session.subscription === 'string'
      ? session.subscription
      : session.subscription.id;
  }
  return null;
}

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

  if (INVOICE_EVENTS.has(event.type)) {
    try {
      const outcome = await syncInvoice((event.data.object as Stripe.Invoice).id!);
      console.log('stripe-webhook', event.type, outcome);
      return new Response(outcome, { status: 200 });
    } catch (error) {
      console.error('stripe-webhook failed', event.type, error);
      return new Response('error', { status: 500 });
    }
  }

  const subscriptionId = subscriptionIdOf(event);
  if (!subscriptionId) {
    console.log('stripe-webhook', event.type, 'ignored');
    return new Response('ignored', { status: 200 });
  }

  try {
    const outcome = await syncSubscription(subscriptionId);
    console.log('stripe-webhook', event.type, outcome);
    return new Response(outcome, { status: 200 });
  } catch (error) {
    // A 500 makes Stripe retry the event later.
    console.error('stripe-webhook failed', event.type, error);
    return new Response('error', { status: 500 });
  }
});
