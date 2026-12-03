-- Profile photos: one optional photo per account, shown inside the member's
-- coloured disc. Stored in a private Storage bucket that only the account and
-- the people who share a flat with it can read. The photo changes only
-- through public.set_profile_photo, which refuses a path whose file is not
-- already in the caller's folder.
--
-- Account deletion: delete_my_account is not changed. The app clears the
-- photo (set_profile_photo(null) and removes the file) right before calling
-- it; if that fails, the trigger below still clears avatar_path when the
-- profile is marked deleted, so flatmates stop seeing the photo.
--
-- Idempotent DDL without drop statements: a failed push on the hosted
-- project is not rolled back, and it can be re-applied as is.

-- Private bucket; the phone scales avatars down to 512 px, so 5 MB only
-- stops files that did not go through the app.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'profile-photos', 'profile-photos', false, 5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update set
  public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- Null shows the initial. Not in the column-level update grant of profiles
-- (only display_name is): it changes only through set_profile_photo.
alter table public.profiles
  add column if not exists avatar_path text;

comment on column public.profiles.avatar_path is
  'Name of the profile photo in the profile-photos bucket (<user_id>/<uuid>). Set through public.set_profile_photo.';

-- ---------------------------------------------------------------------------
-- Storage policies. Object names are exactly "<user_id>/<uuid>";
-- private.document_flat_id parses any "<uuid>/<uuid>" name into its first
-- uuid (null otherwise), here the owner's id.
-- ---------------------------------------------------------------------------

do $$
begin
  -- The owner and anyone who shares a flat with them see the photo. Never
  -- anon: the policy is for authenticated only.
  if not exists (
    select 1 from pg_policies
    where schemaname = 'storage' and tablename = 'objects'
      and policyname = 'profile_photos_read'
  ) then
    create policy profile_photos_read on storage.objects
      for select to authenticated
      using (
        bucket_id = 'profile-photos'
        and (
          coalesce(private.document_flat_id(name) = (select auth.uid()), false)
          or coalesce(private.shares_flat_with(private.document_flat_id(name)), false)
        )
      );
  end if;

  -- Only into one's own folder. No updates: a new photo is a new file.
  if not exists (
    select 1 from pg_policies
    where schemaname = 'storage' and tablename = 'objects'
      and policyname = 'profile_photos_upload'
  ) then
    create policy profile_photos_upload on storage.objects
      for insert to authenticated
      with check (
        bucket_id = 'profile-photos'
        and coalesce(private.document_flat_id(name) = (select auth.uid()), false)
      );
  end if;

  -- Only one's own files: the previous photo after a change, or the photo
  -- before the account is deleted.
  if not exists (
    select 1 from pg_policies
    where schemaname = 'storage' and tablename = 'objects'
      and policyname = 'profile_photos_delete'
  ) then
    create policy profile_photos_delete on storage.objects
      for delete to authenticated
      using (
        bucket_id = 'profile-photos'
        and coalesce(private.document_flat_id(name) = (select auth.uid()), false)
      );
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Functions
-- ---------------------------------------------------------------------------

-- Sets (p_path) or removes (null) the caller's profile photo. A new path must
-- name a file the caller already uploaded to their own folder. Returns the
-- previous path, which the app then removes from Storage; null when there was
-- none or it did not change.
create or replace function public.set_profile_photo(p_path text)
returns text
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_previous text;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if p_path is not null and (
    private.document_flat_id(p_path) is distinct from v_uid
    or not exists (
      select 1 from storage.objects o
      where o.bucket_id = 'profile-photos'
        and o.name = p_path
        and o.owner_id = v_uid::text
    )
  ) then
    raise exception 'invalid_photo_path' using errcode = '22023';
  end if;

  select p.avatar_path into v_previous
  from public.profiles p
  where p.id = v_uid
  for update;

  update public.profiles p
  set avatar_path = p_path
  where p.id = v_uid;

  return case when v_previous is distinct from p_path then v_previous end;
end;
$$;

revoke all on function public.set_profile_photo(text) from public, anon;
grant execute on function public.set_profile_photo(text) to authenticated;

-- A deleted account shows no photo, even if the app could not clear it
-- before calling delete_my_account.
create or replace function private.clear_avatar_of_deleted_profile()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.deleted_at is not null then
    new.avatar_path := null;
  end if;
  return new;
end;
$$;

revoke all on function private.clear_avatar_of_deleted_profile() from public;

do $$
begin
  if not exists (
    select 1 from pg_trigger
    where tgname = 'profiles_clear_avatar_of_deleted'
      and tgrelid = 'public.profiles'::regclass
  ) then
    create trigger profiles_clear_avatar_of_deleted
      before update on public.profiles
      for each row execute function private.clear_avatar_of_deleted_profile();
  end if;
end;
$$;
