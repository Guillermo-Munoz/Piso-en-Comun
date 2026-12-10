// Creates real Stripe TEST-mode invoices for the demo: each listed account
// gets a Premium subscription charged at once (1 €) to Stripe's test card,
// so Stripe issues a paid invoice and the stripe-webhook stores it.
//
// Usage (PowerShell), with the test secret key of the professor's Stripe:
//   $env:STRIPE_SECRET_KEY = "sk_test_..."
//   node scripts/seed/demo-invoices.mjs            # creates them
//   node scripts/seed/demo-invoices.mjs --dry-run  # only lists the plan
//   node scripts/seed/demo-invoices.mjs --end-trials
//     # also ends a running free trial now, so Stripe charges the 1 € and
//     # issues a paid invoice for that account too
// Optional: $env:STRIPE_PRICE_ID = "price_..." (else the only active 1 €
// monthly EUR price is used). Live keys are refused.
import { readFileSync } from 'node:fs';

const ACCOUNTS = [
  'paula.demo@example.com',
  'companero1@example.com',
  'companero2@example.com',
  'companero3@example.com',
  'companero4@example.com',
];
const PASSWORD = 'Piso2026';
const LIVE_STATUSES = new Set(['trialing', 'active', 'past_due', 'unpaid', 'incomplete', 'paused']);

const dryRun = process.argv.includes('--dry-run');
const endTrials = process.argv.includes('--end-trials');
const env = JSON.parse(readFileSync(new URL('../../env/profesor.json', import.meta.url)));

async function userIdOf(email) {
  const response = await fetch(`${env.SUPABASE_URL}/auth/v1/token?grant_type=password`, {
    method: 'POST',
    headers: { apikey: env.SUPABASE_PUBLISHABLE_KEY, 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password: PASSWORD }),
  });
  const body = await response.json();
  if (!response.ok) throw new Error(`${email}: cannot sign in (${body.error_code ?? response.status})`);
  return body.user.id;
}

const key = process.env.STRIPE_SECRET_KEY ?? '';
async function stripe(method, path, params) {
  const response = await fetch(`https://api.stripe.com/v1/${path}`, {
    method,
    headers: {
      Authorization: `Bearer ${key}`,
      'Content-Type': 'application/x-www-form-urlencoded',
    },
    body: params ? new URLSearchParams(params) : undefined,
  });
  const body = await response.json();
  if (!response.ok) throw new Error(`Stripe ${path}: ${body.error?.message ?? response.status}`);
  return body;
}

async function priceId() {
  if (process.env.STRIPE_PRICE_ID) return process.env.STRIPE_PRICE_ID;
  const { data } = await stripe('GET', 'prices?active=true&type=recurring&limit=100');
  const euro = data.filter((p) => p.currency === 'eur' && p.unit_amount === 100);
  if (euro.length !== 1) {
    throw new Error(`Set STRIPE_PRICE_ID: found ${euro.length} active 1 € monthly prices.`);
  }
  return euro[0].id;
}

async function customerFor(userId, email) {
  const query = encodeURIComponent(`metadata['user_id']:'${userId}'`);
  const { data } = await stripe('GET', `customers/search?query=${query}`);
  if (data[0]) return data[0].id;
  const created = await stripe('POST', 'customers', { email, 'metadata[user_id]': userId });
  return created.id;
}

const users = [];
for (const email of ACCOUNTS) users.push({ email, id: await userIdOf(email) });

if (dryRun) {
  for (const u of users) console.log(`would charge 1 € (test card) to ${u.email} (${u.id})`);
  process.exit(0);
}
if (!/^(sk|rk)_test_/.test(key)) {
  console.error('STRIPE_SECRET_KEY must be a TEST key (sk_test_...). Nothing was done.');
  process.exit(1);
}

const price = await priceId();
for (const { email, id } of users) {
  const customer = await customerFor(id, email);
  const { data: subs } = await stripe('GET', `subscriptions?customer=${customer}&status=all&limit=100`);
  const trialing = subs.find((s) => s.status === 'trialing');
  if (trialing && endTrials) {
    const ended = await stripe('POST', `subscriptions/${trialing.id}`, { trial_end: 'now' });
    console.log(`${email}: trial ended, subscription ${ended.id} ${ended.status}`);
    continue;
  }
  if (subs.some((s) => LIVE_STATUSES.has(s.status))) {
    console.log(`${email}: already subscribed, skipped`);
    continue;
  }
  const card = await stripe('POST', 'payment_methods/pm_card_visa/attach', { customer });
  const subscription = await stripe('POST', 'subscriptions', {
    customer,
    'items[0][price]': price,
    'metadata[user_id]': id,
    default_payment_method: card.id,
    payment_behavior: 'error_if_incomplete',
  });
  console.log(`${email}: subscription ${subscription.id} ${subscription.status}`);
}
console.log('Done. The stripe-webhook stores each invoice within a few seconds.');
