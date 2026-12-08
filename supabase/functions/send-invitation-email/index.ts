// Emails an invitation code to the invited address through Resend.
//
// The code is only known to the app right after create_invitation (the
// database keeps its SHA-256), so the app sends it here. The function only
// sends when the caller owns the invitation's flat, the invitation is still
// open and the code hashes to its token_hash, and only to the stored email:
// it cannot be used to mail arbitrary text or addresses. Each invitation is
// emailed at most once and each account has a daily limit
// (claim_invitation_email), so repeated calls cannot spend the Resend quota.
//
// Request:  POST { "invitation_id": uuid, "code": string } with the user JWT.
// Responses: 200 { sent: true } · 400 invalid_request · 401 unauthorized ·
// 403 not_flat_owner · 404 invitation_not_found · 409 invitation_not_open ·
// 409 already_sent · 422 code_mismatch · 429 daily_limit · 502 email_failed ·
// 503 email_not_configured.
import { admin, corsHeaders, json, userFrom } from '../_shared/clients.ts';
import { buildEmail, formatCode, hashCode } from '../_shared/invitation_email.ts';

const DEFAULT_FROM = 'Piso en Común <invitaciones@mudev.es>';
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

interface InvitationRow {
  flat_id: string;
  email: string;
  role: string;
  token_hash: string;
  expires_at: string;
  used_at: string | null;
  revoked_at: string | null;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (req.method !== 'POST') return json({ error: 'method_not_allowed' }, 405);

  const user = await userFrom(req);
  if (!user) return json({ error: 'unauthorized' }, 401);

  let invitationId: unknown;
  let code: unknown;
  try {
    ({ invitation_id: invitationId, code } = await req.json());
  } catch {
    return json({ error: 'invalid_request' }, 400);
  }
  if (typeof invitationId !== 'string' || !UUID.test(invitationId) || typeof code !== 'string') {
    return json({ error: 'invalid_request' }, 400);
  }

  try {
    const { data: invitation, error } = await admin
      .from('flat_invitations')
      .select('flat_id, email, role, token_hash, expires_at, used_at, revoked_at')
      .eq('id', invitationId)
      .maybeSingle<InvitationRow>();
    if (error) throw error;
    if (!invitation) return json({ error: 'invitation_not_found' }, 404);

    const { data: membership, error: memberError } = await admin
      .from('flat_members')
      .select('role')
      .eq('flat_id', invitation.flat_id)
      .eq('user_id', user.id)
      .maybeSingle();
    if (memberError) throw memberError;
    if (membership?.role !== 'owner') return json({ error: 'not_flat_owner' }, 403);

    const open = invitation.used_at === null && invitation.revoked_at === null &&
      new Date(invitation.expires_at).getTime() > Date.now();
    if (!open) return json({ error: 'invitation_not_open' }, 409);

    if ((await hashCode(code)) !== invitation.token_hash) {
      return json({ error: 'code_mismatch' }, 422);
    }

    // Read at request time: the function boots and answers without it.
    const apiKey = Deno.env.get('RESEND_API_KEY');
    if (!apiKey) return json({ error: 'email_not_configured' }, 503);

    const [{ data: flat, error: flatError }, { data: profile, error: profileError }] =
      await Promise.all([
        admin.from('flats').select('title').eq('id', invitation.flat_id).single(),
        admin.from('profiles').select('display_name').eq('id', user.id).maybeSingle(),
      ]);
    if (flatError) throw flatError;
    if (profileError) throw profileError;

    const email = buildEmail({
      from: Deno.env.get('INVITE_EMAIL_FROM') || DEFAULT_FROM,
      to: invitation.email,
      flatTitle: flat.title,
      inviterName: profile?.display_name ?? 'El propietario del piso',
      role: invitation.role,
      code: formatCode(code),
    });

    const { data: claim, error: claimError } = await admin.rpc('claim_invitation_email', {
      p_invitation_id: invitationId,
      p_user_id: user.id,
    });
    if (claimError) throw claimError;
    if (claim === 'already_sent') return json({ error: 'already_sent' }, 409);
    if (claim === 'daily_limit') return json({ error: 'daily_limit' }, 429);

    let sent = false;
    try {
      const response = await fetch('https://api.resend.com/emails', {
        method: 'POST',
        headers: { Authorization: `Bearer ${apiKey}`, 'Content-Type': 'application/json' },
        body: JSON.stringify(email),
      });
      // Status only: the body may echo request details, never log the key.
      if (!response.ok) console.error('resend_failed', response.status);
      sent = response.ok;
    } finally {
      // Nothing was sent: give the claim back so the owner can retry.
      if (!sent) await admin.rpc('release_invitation_email', { p_invitation_id: invitationId });
    }
    if (!sent) return json({ error: 'email_failed' }, 502);
    return json({ sent: true });
  } catch (error) {
    const e = error as { code?: string };
    console.error('send_invitation_email_failed', e?.code ?? 'unknown');
    return json({ error: 'email_failed' }, 502);
  }
});
