-- Run in Supabase SQL Editor as project owner. Transaction fails closed.
begin;
create table if not exists public.ek_cloud_backups (
 id uuid primary key references auth.users(id) on delete cascade,
 progress jsonb not null check (jsonb_typeof(progress) = 'object' and octet_length(progress::text) <= 65536),
 updated_at timestamptz not null default now()
);
alter table public.ek_cloud_backups enable row level security;
alter table public.ek_cloud_backups force row level security;
revoke all on public.ek_cloud_backups from public, anon, authenticated;
grant select, insert, update on public.ek_cloud_backups to authenticated;
-- Remove any previous policies on this dedicated backup table.
do $$ declare p record; begin
 for p in select policyname from pg_policies where schemaname='public' and tablename='ek_cloud_backups' loop
 execute format('drop policy %I on public.ek_cloud_backups',p.policyname);
 end loop;
end $$;
create policy own_read on public.ek_cloud_backups for select to authenticated using ((select auth.uid()) = id);
create policy own_insert on public.ek_cloud_backups for insert to authenticated with check ((select auth.uid()) = id);
create policy own_update on public.ek_cloud_backups for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
commit;
