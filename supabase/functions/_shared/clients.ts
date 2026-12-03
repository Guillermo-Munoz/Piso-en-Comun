// Stripe and Supabase clients plus small HTTP helpers for the Edge
// Functions. Secrets come only from Supabase secrets, never from the app.
import Stripe from 'npm:stripe@17.7.0';
import { createClient, type User } from 'npm:@supabase/supabase-js@2';
import type { StoredSubscription } from './subscription_rules.ts';

// The SDK refuses an empty key at construction, which would crash every
// function importing this module (the invitation email included) while the
// Stripe secret is not set. A placeholder lets them boot; Stripe calls then
// fail with an authentication error and are reported as such.
export const stripe = new Stripe(Deno.env.get('STRIPE_SECRET_KEY') || 'sk_not_configured', {
  httpClient: Stripe.createFetchHttpClient(),
});

/** Service-role client: bypasses RLS, so it stays inside these functions. */
export const admin = createClient(
  Deno.env.get('SUPABASE_URL') ?? '',
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
  { auth: { persistSession: false } },
);

export const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

export const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });

/**
 * A failed Stripe call, reported with Stripe's error type and code only:
 * enough to diagnose it, never the message or the key.
 */
export function stripeFailure(error: unknown, label: string) {
  const e = error as { type?: string; code?: string };
  console.error(label, error);
  return json({ error: label, stripe: { type: e?.type ?? null, code: e?.code ?? null } }, 502);
}

/** The signed-in user behind the request's JWT, or null. */
export async function userFrom(req: Request): Promise<User | null> {
  const token = req.headers.get('Authorization')?.replace(/^Bearer\s+/i, '');
  if (!token) return null;
  const { data, error } = await admin.auth.getUser(token);
  return error ? null : data.user;
}

export async function storedSubscription(userId: string): Promise<StoredSubscription | null> {
  const { data, error } = await admin
    .from('subscriptions')
    .select('stripe_customer_id, stripe_subscription_id, status, current_period_end')
    .eq('user_id', userId)
    .maybeSingle();
  if (error) throw error;
  return data;
}

/** Where Stripe sends the user back: a plain page telling them to return. */
export const returnUrl = (result: 'success' | 'cancel' | 'portal') =>
  `${Deno.env.get('SUPABASE_URL')}/functions/v1/checkout-return?result=${result}`;
