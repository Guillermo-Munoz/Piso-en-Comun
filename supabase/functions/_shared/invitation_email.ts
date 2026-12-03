// Pure helpers for the invitation email: code hashing that matches the
// database, and the message itself. No I/O, so they can be tested alone.

/**
 * Same as `private.normalize_invitation_code`:
 * `upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g'))`.
 * Non-ASCII characters are dropped before upper-casing, as in SQL.
 */
export function normalizeCode(code: string | null | undefined): string {
  return (code ?? '').replace(/[^A-Za-z0-9]/g, '').toUpperCase();
}

/**
 * Same as `private.hash_invitation_code`: SHA-256 of the normalized code,
 * as lowercase hex (`encode(digest(..., 'sha256'), 'hex')`).
 */
export async function hashCode(code: string | null | undefined): Promise<string> {
  const bytes = new TextEncoder().encode(normalizeCode(code));
  const digest = await crypto.subtle.digest('SHA-256', bytes);
  return Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, '0')).join('');
}

/**
 * The code as the database creates it (`XXXXX-XXXXX`), rebuilt from the
 * normalized form so the email never carries caller-chosen text around it.
 */
export function formatCode(code: string): string {
  const normalized = normalizeCode(code);
  return normalized.length === 10 ? `${normalized.slice(0, 5)}-${normalized.slice(5)}` : normalized;
}

/** Spanish label of an invited role. */
export function roleLabel(role: string): string {
  switch (role) {
    case 'editor':
      return 'editor';
    case 'reader':
      return 'lector';
    default:
      return role;
  }
}

export function escapeHtml(value: string): string {
  return value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

export interface InvitationEmailInput {
  from: string;
  to: string;
  flatTitle: string;
  inviterName: string;
  role: string;
  code: string;
}

/** Body for Resend's `POST /emails`. */
export interface InvitationEmail {
  from: string;
  to: string[];
  subject: string;
  html: string;
  text: string;
}

export const INVITATION_SUBJECT = 'Te han invitado a un piso en Piso en Común';
const HOW_TO_USE =
  'Abre Piso en Común, inicia sesión con este correo y entra en "Unirse con un código".';

export function buildEmail(input: InvitationEmailInput): InvitationEmail {
  const role = roleLabel(input.role);
  const intro =
    `${input.inviterName} te ha invitado al piso «${input.flatTitle}» como ${role}.`;
  const text = [
    intro,
    '',
    'Tu código de invitación:',
    '',
    `    ${input.code}`,
    '',
    'Válido durante 7 días.',
    '',
    HOW_TO_USE,
  ].join('\n');

  const flat = escapeHtml(input.flatTitle);
  const inviter = escapeHtml(input.inviterName);
  const code = escapeHtml(input.code);
  const html = `<!DOCTYPE html>
<html lang="es">
<body style="font-family: Arial, sans-serif; color: #1f2933; line-height: 1.5;">
  <p><strong>${inviter}</strong> te ha invitado al piso <strong>«${flat}»</strong> como ${escapeHtml(role)}.</p>
  <p>Tu código de invitación:</p>
  <p style="font-size: 32px; font-weight: bold; letter-spacing: 4px; font-family: monospace;">${code}</p>
  <p>Válido durante 7 días.</p>
  <p>${escapeHtml(HOW_TO_USE)}</p>
</body>
</html>`;

  return { from: input.from, to: [input.to], subject: INVITATION_SUBJECT, html, text };
}
