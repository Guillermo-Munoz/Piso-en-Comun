-- Smoke test: proves pgTAP runs against the local stack.
-- Real permission and integrity tests arrive with each phase's migrations.
begin;
-- On hosted projects the CLI connects as `cli_login_postgres`, which has no
-- USAGE on the `extensions` schema where pgTAP lives. Act as `postgres` for
-- this transaction only; the rollback undoes everything.
set local role postgres;
set local search_path = public, extensions;
create extension if not exists pgtap with schema extensions;
select plan(2);

select has_schema('public', 'public schema exists');
select has_extension('pgcrypto', 'pgcrypto is available for invitation token hashing');

select * from finish();
rollback;
