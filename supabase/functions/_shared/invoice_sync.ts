// Stores a Stripe invoice in public.invoices and emails it once it is paid.
// Called by the stripe-webhook for every invoice event; reading the invoice
// back from Stripe makes late or repeated events harmless.
import { admin, stripe } from './clients.ts';
import {
  buildInvoiceEmail,
  canReceiveMail,
  invoiceRowFromStripe,
  shouldEmail,
  type StripeInvoiceLike,
  userIdOfInvoice,
} from './invoice_rules.ts';

// Postgres error raised when the user_id has no profile.
const FOREIGN_KEY_VIOLATION = '23503';
const DEFAULT_FROM = 'Piso en Común <facturas@mudev.es>';

export type InvoiceOutcome =
  | 'no user'
  | 'draft'
  | 'stored'
  | 'emailed'
  | 'email not configured'
  | 'no mailbox';

async function userOfCustomer(customer: StripeInvoiceLike['customer']): Promise<string | null> {
  const id = typeof customer === 'string' ? customer : customer?.id;
  if (!id) return null;
  const { data, error } = await admin
    .from('subscriptions')
    .select('user_id')
    .eq('stripe_customer_id', id)
    .maybeSingle();
  if (error) throw error;
  return data?.user_id ?? null;
}

/**
 * Throws on unexpected errors (including a failed email), so the webhook
 * answers 500 and Stripe retries; the stored copy is never duplicated.
 */
export async function syncInvoice(invoiceId: string): Promise<InvoiceOutcome> {
  const invoice = (await stripe.invoices.retrieve(invoiceId)) as unknown as StripeInvoiceLike;
  const userId = userIdOfInvoice(
    invoice,
    invoice.subscription_details?.metadata?.user_id ? null : await userOfCustomer(invoice.customer),
  );
  if (!userId) {
    console.warn('invoice without user', invoice.id);
    return 'no user';
  }

  const row = invoiceRowFromStripe(invoice, userId);
  if (!row) return 'draft';

  const { error } = await admin.from('invoices').upsert(row, { onConflict: 'id' });
  if (error?.code === FOREIGN_KEY_VIOLATION) return 'no user';
  if (error) throw error;

  if (!shouldEmail({ ...row, emailed_at: null })) return 'stored';
  // Demo accounts use reserved domains: keep the invoice, send nothing.
  if (invoice.customer_email && !canReceiveMail(invoice.customer_email)) return 'no mailbox';
  const apiKey = Deno.env.get('RESEND_API_KEY');
  if (!apiKey) return 'email not configured';

  // Claim the email: only one event wins, so the invoice is sent once.
  const { data: claimed, error: claimError } = await admin
    .from('invoices')
    .update({ emailed_at: new Date().toISOString() })
    .eq('id', row.id)
    .is('emailed_at', null)
    .select('id');
  if (claimError) throw claimError;
  if (!claimed?.length) return 'stored';

  let sent = false;
  try {
    const [{ data: profile }, to] = await Promise.all([
      admin.from('profiles').select('display_name').eq('id', userId).maybeSingle(),
      invoice.customer_email
        ? Promise.resolve(invoice.customer_email)
        : admin.auth.admin.getUserById(userId).then((r) => r.data.user?.email ?? null),
    ]);
    if (!to) return 'no user';
    if (!canReceiveMail(to)) return 'no mailbox';

    const email = buildInvoiceEmail({
      from: Deno.env.get('INVOICE_EMAIL_FROM') || DEFAULT_FROM,
      to,
      name: profile?.display_name ?? 'cliente',
      number: row.number,
      totalCents: row.total_cents,
      currency: row.currency,
      issuedAt: row.issued_at,
      pdfUrl: row.pdf_url,
      hostedUrl: row.hosted_url,
    });
    const response = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
        // A retry after a timeout must not send the same invoice twice.
        'Idempotency-Key': `invoice-${row.id}`,
      },
      body: JSON.stringify(email),
    });
    // Status only: the body may echo request details, never log the key.
    if (!response.ok) console.error('invoice_email_failed', response.status);
    sent = response.ok;
  } finally {
    // Not sent: give the claim back so Stripe's retry sends it.
    if (!sent) {
      const { error: releaseError } = await admin
        .from('invoices')
        .update({ emailed_at: null })
        .eq('id', row.id);
      if (releaseError) console.error('invoice_email_release_failed', releaseError.code);
    }
  }
  if (!sent) throw new Error('invoice_email_failed');
  return 'emailed';
}
