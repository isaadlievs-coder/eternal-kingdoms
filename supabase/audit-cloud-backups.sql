-- Read-only deployment audit. Run after cloud-backups.sql in Supabase SQL Editor.
-- Every row should report true. This is not a substitute for two-account API tests.
begin read only;
select 'table exists' as test, to_regclass('public.ek_cloud_backups') is not null as passed
union all
select 'RLS enabled and forced', coalesce((select relrowsecurity and relforcerowsecurity from pg_class where oid=to_regclass('public.ek_cloud_backups')),false)
union all
select 'exactly three expected policies', count(*)=3 and count(*) filter (where policyname in ('own_read','own_insert','own_update') and roles=array['authenticated']::name[])=3
from pg_policies where schemaname='public' and tablename='ek_cloud_backups'
union all
select 'anonymous has no table privileges', coalesce(not (
 has_table_privilege('anon',to_regclass('public.ek_cloud_backups'),'SELECT,INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER')
),false)
union all
select 'authenticated has required privileges', coalesce(
 has_table_privilege('authenticated',to_regclass('public.ek_cloud_backups'),'SELECT') and
 has_table_privilege('authenticated',to_regclass('public.ek_cloud_backups'),'INSERT') and
 has_table_privilege('authenticated',to_regclass('public.ek_cloud_backups'),'UPDATE') and
 not has_table_privilege('authenticated',to_regclass('public.ek_cloud_backups'),'DELETE,TRUNCATE,REFERENCES,TRIGGER'),false);
-- Inspect actual expressions; policy names alone do not prove isolation.
select policyname, permissive, roles, cmd, qual, with_check
from pg_policies where schemaname='public' and tablename='ek_cloud_backups' order by policyname;
rollback;
