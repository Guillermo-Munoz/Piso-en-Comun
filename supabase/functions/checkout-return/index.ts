// Page Stripe sends the user back to after Checkout or the portal. The app
// re-reads the subscription when it comes back to the foreground, so this
// only tells the user to return. Supabase serves function responses on its
// default domain as plain text, hence no HTML.
const messages: Record<string, string> = {
  success: 'Suscripción iniciada. Ya puedes volver a Piso en Común.',
  cancel: 'No se ha hecho ningún cargo. Puedes volver a Piso en Común.',
  portal: 'Cambios guardados. Ya puedes volver a Piso en Común.',
};

Deno.serve((req) => {
  const result = new URL(req.url).searchParams.get('result') ?? '';
  return new Response(messages[result] ?? 'Puedes volver a Piso en Común.', {
    headers: { 'Content-Type': 'text/plain; charset=utf-8' },
  });
});
