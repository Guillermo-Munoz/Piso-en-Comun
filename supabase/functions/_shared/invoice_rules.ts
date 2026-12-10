// Pure rules for subscription invoices: which Stripe invoices are stored,
// who they belong to, when they are emailed and what the email says. Kept
// free of I/O so they are tested without Stripe or Supabase.
import { escapeHtml } from './invitation_email.ts';

/** The fields of a Stripe invoice these rules read. */
export interface StripeInvoiceLike {
  id: string;
  number: string | null;
  status: string | null;
  currency: string;
  total: number;
  amount_paid: number;
  created: number;
  period_start: number | null;
  period_end: number | null;
  invoice_pdf: string | null;
  hosted_invoice_url: string | null;
  customer: string | { id: string } | null;
  customer_email: string | null;
  subscription_details: { metadata: Record<string, string> | null } | null;
}

export interface InvoiceRow {
  id: string;
  user_id: string;
  number: string;
  status: string;
  currency: string;
  total_cents: number;
  amount_paid_cents: number;
  issued_at: string;
  period_start: string | null;
  period_end: string | null;
  pdf_url: string | null;
  hosted_url: string | null;
}

const STORED = new Set(['open', 'paid', 'void', 'uncollectible']);
const iso = (seconds: number | null) =>
  seconds == null ? null : new Date(seconds * 1000).toISOString();

/** The row to store, or null for a draft (no number yet). */
export function invoiceRowFromStripe(
  invoice: StripeInvoiceLike,
  userId: string,
): InvoiceRow | null {
  if (!invoice.number || !invoice.status || !STORED.has(invoice.status)) return null;
  return {
    id: invoice.id,
    user_id: userId,
    number: invoice.number,
    status: invoice.status,
    currency: invoice.currency,
    total_cents: invoice.total,
    amount_paid_cents: invoice.amount_paid,
    issued_at: iso(invoice.created)!,
    period_start: iso(invoice.period_start),
    period_end: iso(invoice.period_end),
    pdf_url: invoice.invoice_pdf,
    hosted_url: invoice.hosted_invoice_url,
  };
}

/**
 * The checkout puts the user's id in the subscription metadata; an invoice
 * without it falls back to the user stored for its Stripe customer.
 */
export function userIdOfInvoice(
  invoice: StripeInvoiceLike,
  userOfCustomer: string | null,
): string | null {
  return invoice.subscription_details?.metadata?.user_id || userOfCustomer;
}

/** Paid, something was charged (not the free trial), and not sent before. */
export function shouldEmail(row: {
  status: string;
  total_cents: number;
  emailed_at: string | null;
}): boolean {
  return row.status === 'paid' && row.total_cents > 0 && row.emailed_at == null;
}

export function formatAmount(cents: number, currency: string): string {
  return new Intl.NumberFormat('es-ES', {
    style: 'currency',
    currency: currency.toUpperCase(),
  }).format(cents / 100);
}

const formatDate = (isoDate: string) =>
  new Intl.DateTimeFormat('es-ES', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    timeZone: 'Europe/Madrid',
  }).format(new Date(isoDate));

export interface InvoiceEmailInput {
  from: string;
  to: string;
  name: string;
  number: string;
  totalCents: number;
  currency: string;
  issuedAt: string;
  pdfUrl: string | null;
  hostedUrl: string | null;
}

/** Body for Resend's `POST /emails`. */
export function buildInvoiceEmail(input: InvoiceEmailInput) {
  const amount = formatAmount(input.totalCents, input.currency);
  const date = formatDate(input.issuedAt);
  const subject = `Tu factura ${input.number} de Piso en Común`;
  const text = [
    `Hola, ${input.name}:`,
    '',
    `Gracias por tu suscripción Premium. Te enviamos la factura ${input.number} del ${date}, por ${amount}.`,
    '',
    ...(input.pdfUrl ? [`Descargar la factura (PDF): ${input.pdfUrl}`] : []),
    ...(input.hostedUrl ? [`Ver la factura: ${input.hostedUrl}`] : []),
    '',
    'También la tienes en la app, en Perfil → Mis facturas.',
  ].join('\n');

  const link = (url: string, label: string) =>
    `<p><a href="${escapeHtml(url)}">${escapeHtml(label)}</a></p>`;
  const html = `<!DOCTYPE html>
<html lang="es">
<body style="font-family: Arial, sans-serif; color: #1f2933; line-height: 1.5;">
  <p>Hola, ${escapeHtml(input.name)}:</p>
  <p>Gracias por tu suscripción Premium. Te enviamos la factura <strong>${escapeHtml(input.number)}</strong> del ${escapeHtml(date)}, por <strong>${escapeHtml(amount)}</strong>.</p>
  ${input.pdfUrl ? link(input.pdfUrl, 'Descargar la factura (PDF)') : ''}
  ${input.hostedUrl ? link(input.hostedUrl, 'Ver la factura') : ''}
  <p>También la tienes en la app, en Perfil → Mis facturas.</p>
</body>
</html>`;

  return { from: input.from, to: [input.to], subject, html, text };
}

// RFC 2606 / RFC 6761 names: no mailbox exists there, so sending only
// bounces and hurts the sender's reputation. The demo accounts use them.
const RESERVED = /(^|\.)(example\.(com|org|net)|test|invalid|localhost)$/i;

export function canReceiveMail(address: string): boolean {
  const domain = address.split('@').pop() ?? '';
  return !RESERVED.test(domain);
}
