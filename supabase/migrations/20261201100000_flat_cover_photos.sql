-- Flat cover photos: one photo per flat, stored in a private Storage bucket
-- that only the flat's members can read. Only the owner of an active flat
-- sets or removes it, through public.set_flat_cover, which refuses a path
-- whose file is not already in the bucket.
-- Idempotent DDL: a failed push on the hosted project is not rolled back.

-- Private bucket; the phone scales photos down to a few hundred KB, so 5 MB
-- only stops files that did not go through the app.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'flat-covers', 'flat-covers', false, 5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update set
  public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- The file lives at <flat_id>/<uuid>. Not in the column-level update grant
-- of flats: it changes only through set_flat_cover.
alter table public.flats
  add column if not exists cover_path text;

comment on column public.flats.cover_path is
  'Name of the cover photo in the flat-covers bucket. Set through public.set_flat_cover.';

-- private.document_flat_id parses any "<uuid>/<uuid>" name; null otherwise.
alter table public.flats
  drop constraint if exists flats_cover_path_matches;
alter table public.flats
  add constraint flats_cover_path_matches
  check (cover_path is null or coalesce(private.document_flat_id(cover_path) = id, false));

-- ---------------------------------------------------------------------------
-- Storage policies. Object names are exactly "<flat_id>/<uuid>".
-- ---------------------------------------------------------------------------

-- Every member sees the cover, even when they know nothing but its path.
drop policy if exists flat_covers_read on storage.objects;
create policy flat_covers_read on storage.objects
  for select to authenticated
  using (
    bucket_id = 'flat-covers'
    and coalesce(private.is_flat_member(private.document_flat_id(name)), false)
  );

-- Only the owner uploads, while the flat is active. No updates: a new cover
-- is a new file.
drop policy if exists flat_covers_upload on storage.objects;
create policy flat_covers_upload on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'flat-covers'
    and coalesce(
      private.is_flat_owner(private.document_flat_id(name))
        and private.is_flat_active(private.document_flat_id(name)),
      false
    )
  );

-- The owner removes old covers, also in an archived flat, so the app can
-- empty a flat's folder before the account that owns it is deleted.
drop policy if exists flat_covers_delete on storage.objects;
create policy flat_covers_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'flat-covers'
    and coalesce(private.is_flat_owner(private.document_flat_id(name)), false)
  );

-- ---------------------------------------------------------------------------
-- Functions
-- ---------------------------------------------------------------------------

-- Sets (p_path) or removes (null) the cover of an active flat. A new path
-- must name a file the caller already uploaded to this flat's folder.
-- Returns the previous path, which the app then removes from Storage; null
-- when there was none or it did not change.
create or replace function public.set_flat_cover(p_flat_id uuid, p_path text)
returns text
language plpgsql security definer set search_path = ''
as $$
declare
  v_previous text;
begin
  if not private.is_flat_owner(p_flat_id) then
    raise exception 'not_flat_owner' using errcode = '42501';
  end if;
  if not private.is_flat_active(p_flat_id) then
    raise exception 'flat_archived' using errcode = 'P0001';
  end if;
  if p_path is not null and (
    private.document_flat_id(p_path) is distinct from p_flat_id
    or not exists (
      select 1 from storage.objects o
      where o.bucket_id = 'flat-covers'
        and o.name = p_path
        and o.owner_id = auth.uid()::text
    )
  ) then
    raise exception 'cover_not_found' using errcode = 'P0001';
  end if;

  select f.cover_path into v_previous
  from public.flats f
  where f.id = p_flat_id
  for update;

  update public.flats f
  set cover_path = p_path
  where f.id = p_flat_id;

  return case when v_previous is distinct from p_path then v_previous end;
end;
$$;

revoke all on function public.set_flat_cover(uuid, text) from public, anon;
grant execute on function public.set_flat_cover(uuid, text) to authenticated;
