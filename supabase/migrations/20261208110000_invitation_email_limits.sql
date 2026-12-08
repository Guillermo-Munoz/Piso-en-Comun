-- Limits on invitation emails.
--
-- send-invitation-email used to send on every call that passed its checks,
-- so one account could repeat it, or create flats and invitations, and spend
-- the project's Resend quota on addresses it picks. Each invitation is now
-- emailed at most once, and each account at most
-- private.invitation_email_daily_limit() times in 24 hours.

alter table public.flat_invitations
  add column emailed_at timestamptz,
  add column emailed_by uuid references public.profiles (id) on delete set null;

create index flat_invitations_emailed_by_idx
  on public.flat_invitations (emailed_by, emailed_at)
  where emailed_at is not null;

create function private.invitation_email_daily_limit()
returns integer
language sql immutable set search_path = ''
as $$ select 20 $$;

-- Called by send-invitation-email, after its own checks and right before it
-- sends. Returns 'claimed', 'already_sent' or 'daily_limit'. The advisory lock
-- serializes one account's claims, so concurrent calls cannot pass the limit.
create function public.claim_invitation_email(p_invitation_id uuid, p_user_id uuid)
returns text
language plpgsql security definer set search_path = ''
as $$
declare
  v_sent_today integer;
begin
  perform pg_advisory_xact_lock(hashtextextended('invitation_email:' || p_user_id::text, 0));

  if exists (
    select 1 from public.flat_invitations i
    where i.id = p_invitation_id and i.emailed_at is not null
  ) then
    return 'already_sent';
  end if;

  select count(*) into v_sent_today
  from public.flat_invitations i
  where i.emailed_by = p_user_id
    and i.emailed_at > now() - interval '24 hours';
  if v_sent_today >= private.invitation_email_daily_limit() then
    return 'daily_limit';
  end if;

  update public.flat_invitations
  set emailed_at = now(), emailed_by = p_user_id
  where id = p_invitation_id and emailed_at is null;
  return 'claimed';
end;
$$;

-- Gives the claim back when Resend did not send, so the owner can retry.
create function public.release_invitation_email(p_invitation_id uuid)
returns void
language sql security definer set search_path = ''
as $$
  update public.flat_invitations
  set emailed_at = null, emailed_by = null
  where id = p_invitation_id
$$;

revoke all on function
  private.invitation_email_daily_limit(),
  public.claim_invitation_email(uuid, uuid),
  public.release_invitation_email(uuid)
  from public, anon, authenticated;
grant execute on function
  public.claim_invitation_email(uuid, uuid),
  public.release_invitation_email(uuid)
  to service_role;
