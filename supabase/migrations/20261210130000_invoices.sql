-- Invoices of the Premium subscription. Stripe issues them (sequential
-- numbers, PDF); the stripe-webhook Edge Function keeps a copy here so users
-- can list and download theirs and the admin can see all of them.
--
-- Spanish invoicing rules: an issued invoice is never deleted and its number,
-- holder, date and amounts never change. Triggers enforce it for every role,
-- the service role and the database owner included. Only the payment state,
-- the document links and the email mark may change.
--
-- The holder is a profile, not an auth user: deleting an account keeps its
-- profile (renamed 'Cuenta eliminada'), so the invoices outlive the account.

create table public.invoices (
  id text primary key,                     -- Stripe invoice id (in_...)
  user_id uuid not null references public.profiles (id),
  number text not null,
  status text not null
    constraint invoices_status check (status in ('open', 'paid', 'void', 'uncollectible')),
  currency text not null,
  total_cents bigint not null,
  amount_paid_cents bigint not null default 0,
  issued_at timestamptz not null,
  period_start timestamptz,
  period_end timestamptz,
  pdf_url text,
  hosted_url text,
  emailed_at timestamptz,
  created_at timestamptz not null default now()
);

create index invoices_user_issued on public.invoices (user_id, issued_at desc);

alter table public.invoices enable row level security;
revoke all on public.invoices from public, anon, authenticated;
grant select on public.invoices to authenticated;
grant select, insert, update on public.invoices to service_role;

create policy invoices_select_own on public.invoices
  for select to authenticated
  using (user_id = (select auth.uid()));

create function private.forbid_invoice_delete()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  raise exception 'invoice_cannot_be_deleted';
end;
$$;

create function private.keep_invoice_immutable()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.id is distinct from old.id
     or new.user_id is distinct from old.user_id
     or new.number is distinct from old.number
     or new.currency is distinct from old.currency
     or new.total_cents is distinct from old.total_cents
     or new.issued_at is distinct from old.issued_at
     or new.period_start is distinct from old.period_start
     or new.period_end is distinct from old.period_end
     or new.created_at is distinct from old.created_at then
    raise exception 'invoice_is_immutable';
  end if;
  return new;
end;
$$;

revoke all on function private.forbid_invoice_delete() from public, anon, authenticated;
revoke all on function private.keep_invoice_immutable() from public, anon, authenticated;

create trigger invoices_no_delete
  before delete on public.invoices
  for each row execute function private.forbid_invoice_delete();
create trigger invoices_no_truncate
  before truncate on public.invoices
  for each statement execute function private.forbid_invoice_delete();
create trigger invoices_immutable
  before update on public.invoices
  for each row execute function private.keep_invoice_immutable();

-- Every invoice, newest first, with who it was issued to.
create function public.admin_invoices()
returns table (
  id text,
  number text,
  user_name text,
  user_email text,
  status text,
  currency text,
  total_cents bigint,
  amount_paid_cents bigint,
  issued_at timestamptz,
  pdf_url text,
  hosted_url text,
  emailed_at timestamptz
)
language plpgsql stable security definer set search_path = ''
as $$
begin
  perform private.require_admin();
  return query
  select i.id, i.number, p.display_name, u.email::text, i.status, i.currency,
         i.total_cents, i.amount_paid_cents, i.issued_at, i.pdf_url, i.hosted_url,
         i.emailed_at
  from public.invoices i
  join public.profiles p on p.id = i.user_id
  left join auth.users u on u.id = i.user_id
  order by i.issued_at desc, i.id desc;
end;
$$;

revoke execute on function public.admin_invoices() from public, anon;
grant execute on function public.admin_invoices() to authenticated;
