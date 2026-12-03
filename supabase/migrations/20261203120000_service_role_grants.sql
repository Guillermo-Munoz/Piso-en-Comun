-- Privileges for the Edge Functions, which use the service role. Projects
-- created after Supabase stopped granting table access to service_role by
-- default start with none, so each function's needs are granted here
-- explicitly and nothing more.
--
-- send-invitation-email reads the invitation, the caller's membership, the
-- flat title and the caller's display name.
grant select on public.flat_invitations, public.flat_members, public.flats, public.profiles
  to service_role;

-- stripe-webhook is the only writer of subscriptions; the other Stripe
-- functions read the caller's row.
grant select, insert, update on public.subscriptions to service_role;
