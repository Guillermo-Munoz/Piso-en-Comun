// deno test supabase/functions/_shared/invoice_rules_test.ts
import { assertEquals, assertStringIncludes } from 'jsr:@std/assert@1';
import {
  buildInvoiceEmail,
  canReceiveMail,
  formatAmount,
  invoiceRowFromStripe,
  shouldEmail,
  type StripeInvoiceLike,
  userIdOfInvoice,
} from './invoice_rules.ts';

const invoice = (over: Partial<StripeInvoiceLike> = {}): StripeInvoiceLike => ({
  id: 'in_1',
  number: 'PEC-0001',
  status: 'paid',
  currency: 'eur',
  total: 100,
  amount_paid: 100,
  created: 1_796_083_200, // 2026-12-01T00:00:00Z
  period_start: 1_796_083_200,
  period_end: 1_798_761_600,
  invoice_pdf: 'https://pay.stripe.com/invoice/1/pdf',
  hosted_invoice_url: 'https://invoice.stripe.com/i/1',
  customer: 'cus_1',
  customer_email: 'paula@test.local',
  subscription_details: { metadata: { user_id: 'user-1' } },
  ...over,
});

Deno.test('a finalized invoice becomes a row with its number, amounts and links', () => {
  assertEquals(invoiceRowFromStripe(invoice(), 'user-1'), {
    id: 'in_1',
    user_id: 'user-1',
    number: 'PEC-0001',
    status: 'paid',
    currency: 'eur',
    total_cents: 100,
    amount_paid_cents: 100,
    issued_at: '2026-12-01T00:00:00.000Z',
    period_start: '2026-12-01T00:00:00.000Z',
    period_end: '2027-01-01T00:00:00.000Z',
    pdf_url: 'https://pay.stripe.com/invoice/1/pdf',
    hosted_url: 'https://invoice.stripe.com/i/1',
  });
});

Deno.test('a draft has no number yet and is not stored', () => {
  assertEquals(invoiceRowFromStripe(invoice({ status: 'draft', number: null }), 'user-1'), null);
});

Deno.test('the user comes from the subscription metadata, else from the stored customer', () => {
  assertEquals(userIdOfInvoice(invoice(), null), 'user-1');
  assertEquals(userIdOfInvoice(invoice({ subscription_details: null }), 'user-2'), 'user-2');
  assertEquals(userIdOfInvoice(invoice({ subscription_details: null }), null), null);
});

Deno.test('only a paid invoice with something charged and not yet emailed is emailed', () => {
  assertEquals(shouldEmail({ status: 'paid', total_cents: 100, emailed_at: null }), true);
  assertEquals(shouldEmail({ status: 'paid', total_cents: 100, emailed_at: '2026-12-01' }), false);
  assertEquals(shouldEmail({ status: 'open', total_cents: 100, emailed_at: null }), false);
  // The free trial invoice is 0 €: nothing to send.
  assertEquals(shouldEmail({ status: 'paid', total_cents: 0, emailed_at: null }), false);
});

Deno.test('amounts read the Spanish way', () => {
  assertEquals(formatAmount(100, 'eur'), '1,00\u00a0€');
  assertEquals(formatAmount(123456, 'eur'), '1234,56\u00a0€');
});

Deno.test('the email names the invoice, the amount and both links, escaped', () => {
  const email = buildInvoiceEmail({
    from: 'Piso en Común <facturas@example.com>',
    to: 'paula@test.local',
    name: 'Paula <b>',
    number: 'PEC-0001',
    totalCents: 100,
    currency: 'eur',
    issuedAt: '2026-12-01T00:00:00.000Z',
    pdfUrl: 'https://pay.stripe.com/invoice/1/pdf',
    hostedUrl: 'https://invoice.stripe.com/i/1',
  });
  assertEquals(email.to, ['paula@test.local']);
  assertEquals(email.subject, 'Tu factura PEC-0001 de Piso en Común');
  assertStringIncludes(email.text, '1,00\u00a0€');
  assertStringIncludes(email.text, 'https://pay.stripe.com/invoice/1/pdf');
  assertStringIncludes(email.html, 'Paula &lt;b&gt;');
  assertStringIncludes(email.html, 'href="https://invoice.stripe.com/i/1"');
  assertStringIncludes(email.text, '01/12/2026');
});

Deno.test('reserved demo domains never receive mail, real ones do', () => {
  assertEquals(canReceiveMail('paula.demo@example.com'), false);
  assertEquals(canReceiveMail('x@sub.example.org'), false);
  assertEquals(canReceiveMail('x@pruebas.test'), false);
  assertEquals(canReceiveMail('x@nada.invalid'), false);
  assertEquals(canReceiveMail('programador.cadiz@gmail.com'), true);
  assertEquals(canReceiveMail('alguien@examples.com'), true);
});
