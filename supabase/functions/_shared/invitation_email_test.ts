// deno test supabase/functions/_shared/invitation_email_test.ts
import { assertEquals, assertStringIncludes } from 'jsr:@std/assert@1';
import {
  buildEmail,
  escapeHtml,
  formatCode,
  hashCode,
  INVITATION_SUBJECT,
  normalizeCode,
  roleLabel,
} from './invitation_email.ts';

// printf 'ABCDE23456' | sha256sum
const HASH_ABCDE23456 = '82a15347a056ccbf451fbd1c865eed21ec190069eedd32b0c9dc6452887811cc';

Deno.test('codes are normalized like the database: separators dropped, upper case', () => {
  assertEquals(normalizeCode('abcde-23456'), 'ABCDE23456');
  assertEquals(normalizeCode(' ABCDE 23456 '), 'ABCDE23456');
  assertEquals(normalizeCode(null), '');
  // SQL strips [^A-Za-z0-9] before upper(), so non-ASCII letters vanish.
  assertEquals(normalizeCode('ıabc'), 'ABC');
});

Deno.test('the hash is the SHA-256 hex of the normalized code', async () => {
  assertEquals(await hashCode('ABCDE-23456'), HASH_ABCDE23456);
  assertEquals(await hashCode('abcde 23456'), HASH_ABCDE23456);
  assertEquals(
    await hashCode(''),
    'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
  );
});

Deno.test('the emailed code is rebuilt from its normalized form', () => {
  assertEquals(formatCode('abcde23456'), 'ABCDE-23456');
  assertEquals(formatCode(' abcde_23456!<>'), 'ABCDE-23456');
});

Deno.test('roles are shown in Spanish', () => {
  assertEquals(roleLabel('editor'), 'editor');
  assertEquals(roleLabel('reader'), 'lector');
});

Deno.test('user text is escaped for HTML', () => {
  assertEquals(escapeHtml(`<b>"Tom" & 'Jerry'</b>`), '&lt;b&gt;&quot;Tom&quot; &amp; &#39;Jerry&#39;&lt;/b&gt;');
});

Deno.test('the email carries the flat, inviter, role, code, validity and how to use it', () => {
  const email = buildEmail({
    from: 'Piso en Común <invitaciones@mudev.es>',
    to: 'ana@test.local',
    flatTitle: 'Piso <Lavapiés>',
    inviterName: 'Paula & Co',
    role: 'reader',
    code: 'ABCDE-23456',
  });

  assertEquals(email.to, ['ana@test.local']);
  assertEquals(email.from, 'Piso en Común <invitaciones@mudev.es>');
  assertEquals(email.subject, INVITATION_SUBJECT);
  for (const body of [email.html, email.text]) {
    assertStringIncludes(body, 'ABCDE-23456');
    assertStringIncludes(body, 'lector');
    assertStringIncludes(body, 'Válido durante 7 días');
    assertStringIncludes(body, 'Unirse con un código');
  }
  assertStringIncludes(email.text, 'Piso <Lavapiés>');
  assertStringIncludes(email.text, 'Paula & Co');
  assertStringIncludes(email.html, 'Piso &lt;Lavapiés&gt;');
  assertStringIncludes(email.html, 'Paula &amp; Co');
  assertEquals(email.html.includes('<Lavapiés>'), false);
});
