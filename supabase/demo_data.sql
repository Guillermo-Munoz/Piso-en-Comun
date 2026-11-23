-- Demo data for Piso en Común.
--
-- Paste into the Supabase dashboard SQL editor (it runs as an admin, no keys
-- needed) or run `npx supabase db query --remote --file supabase/demo_data.sql`.
-- Safe to run again: everything that already exists is skipped.
--
-- Accounts (password for all: PisoDemo-2026):
--   paula.demo@example.com   owner of "Piso Lavapiés (demo)"
--   ana.demo@example.com     editor there, owner of "Verano en Cádiz (Ana)"
--   marcos.demo@example.com  reader there
--   lucia.demo@example.com   no flat: shows that outsiders see nothing
--
-- The flat of the live demo (90 € bill, 24 € purchase) is created during the
-- demo, so this data does not change its balance. Documents are uploaded in
-- the demo: a file cannot be created from SQL.

do $$
declare
  v_accounts constant text[][] := array[
    ['paula.demo@example.com',  'Paula'],
    ['ana.demo@example.com',    'Ana'],
    ['marcos.demo@example.com', 'Marcos'],
    ['lucia.demo@example.com',  'Lucía']
  ];
  v_email text;
  v_name text;
  v_id uuid;
  v_paula uuid;
  v_ana uuid;
  v_marcos uuid;
  v_shared constant uuid := 'a0000000-0000-4000-8000-000000000001';
  v_private constant uuid := 'a0000000-0000-4000-8000-000000000002';
  v_start date := date_trunc('month', current_date)::date;
  v_end date := (date_trunc('month', current_date) + interval '1 year' - interval '1 day')::date;
  -- Next Monday, so the agenda shows upcoming activities.
  v_monday date := current_date + (8 - extract(isodow from current_date)::int);
begin
  -- Accounts, confirmed, with an email identity so password sign-in works.
  -- The profiles trigger creates each profile from display_name.
  for i in 1 .. array_length(v_accounts, 1) loop
    v_email := v_accounts[i][1];
    v_name := v_accounts[i][2];
    if not exists (select 1 from auth.users u where u.email = v_email) then
      v_id := gen_random_uuid();
      insert into auth.users (
        instance_id, id, aud, role, email, encrypted_password,
        email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
        created_at, updated_at,
        confirmation_token, recovery_token, email_change_token_new, email_change
      ) values (
        '00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated',
        v_email, extensions.crypt('PisoDemo-2026', extensions.gen_salt('bf')),
        now(), '{"provider": "email", "providers": ["email"]}',
        jsonb_build_object('display_name', v_name),
        now(), now(),
        '', '', '', ''
      );
      insert into auth.identities (
        provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at
      ) values (
        v_id::text, v_id,
        jsonb_build_object('sub', v_id::text, 'email', v_email, 'email_verified', true),
        'email', now(), now(), now()
      );
      raise notice 'Created %', v_email;
    end if;
  end loop;

  select id into v_paula from auth.users where email = 'paula.demo@example.com';
  select id into v_ana from auth.users where email = 'ana.demo@example.com';
  select id into v_marcos from auth.users where email = 'marcos.demo@example.com';

  -- Shared flat: Paula owner, Ana editor, Marcos reader.
  insert into public.flats (id, title, address, start_date, end_date, description, created_by)
  values (
    v_shared, 'Piso Lavapiés (demo)', 'Calle de Ejemplo 1, 3.º B, Madrid',
    v_start, v_end, 'Datos de demostración para Piso en Común.', v_paula
  )
  on conflict (id) do nothing;
  insert into public.flat_members (flat_id, user_id, role) values
    (v_shared, v_paula, 'owner'),
    (v_shared, v_ana, 'editor'),
    (v_shared, v_marcos, 'reader')
  on conflict (flat_id, user_id) do nothing;

  -- Private flat: Ana alone, as owner.
  insert into public.flats (id, title, address, start_date, end_date, created_by)
  values (
    v_private, 'Verano en Cádiz (Ana)', 'Avenida de Ejemplo 7, Cádiz',
    make_date(extract(year from current_date)::int + 1, 7, 1),
    make_date(extract(year from current_date)::int + 1, 8, 31),
    v_ana
  )
  on conflict (id) do nothing;
  insert into public.flat_members (flat_id, user_id, role)
  values (v_private, v_ana, 'owner')
  on conflict (flat_id, user_id) do nothing;

  -- Agenda of the shared flat.
  insert into public.activities
    (id, flat_id, created_by, title, date, start_time, end_time, category, area, notes)
  values
    ('b0000000-0000-4000-8000-000000000001', v_shared, v_paula, 'Turno de limpieza: cocina',
     v_monday, '10:00', '11:00', 'cleaning', 'Cocina', null),
    ('b0000000-0000-4000-8000-000000000002', v_shared, v_ana, 'Compra semanal',
     v_monday + 2, '19:00', null, 'shopping', null, 'Lista en la nevera'),
    ('b0000000-0000-4000-8000-000000000003', v_shared, v_paula, 'Reunión de piso',
     v_monday + 4, '21:00', '22:00', 'meeting', 'Salón', null)
  on conflict (id) do nothing;

  -- Expenses of the shared flat. Ana registers one that Marcos (a reader)
  -- paid: who registers and who pays can differ, and readers can pay.
  if not exists (select 1 from public.expenses where id = 'c0000000-0000-4000-8000-000000000001') then
    insert into public.expenses
      (id, flat_id, created_by, paid_by, title, amount_cents, date, category, split_mode)
    values
      ('c0000000-0000-4000-8000-000000000001', v_shared, v_ana, v_marcos, 'Internet',
       4500, v_start, 'bills', 'equal');
    insert into public.expense_splits (expense_id, flat_id, user_id, amount_cents, position) values
      ('c0000000-0000-4000-8000-000000000001', v_shared, v_paula, 1500, 0),
      ('c0000000-0000-4000-8000-000000000001', v_shared, v_ana, 1500, 1),
      ('c0000000-0000-4000-8000-000000000001', v_shared, v_marcos, 1500, 2);
  end if;
  if not exists (select 1 from public.expenses where id = 'c0000000-0000-4000-8000-000000000002') then
    insert into public.expenses
      (id, flat_id, created_by, paid_by, title, amount_cents, date, category, split_mode)
    values
      ('c0000000-0000-4000-8000-000000000002', v_shared, v_ana, v_ana, 'Productos de limpieza',
       1260, v_start + 3, 'cleaning_supplies', 'custom');
    insert into public.expense_splits (expense_id, flat_id, user_id, amount_cents, position) values
      ('c0000000-0000-4000-8000-000000000002', v_shared, v_paula, 630, 0),
      ('c0000000-0000-4000-8000-000000000002', v_shared, v_ana, 630, 1);
  end if;

  raise notice 'Demo data ready.';
end;
$$;
