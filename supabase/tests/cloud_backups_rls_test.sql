-- Local/test database only; apply supabase/cloud-backups.sql first.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(13);
insert into auth.users (id,email) values
('11111111-1111-4111-8111-111111111111','ek-rls-a@example.invalid'),
('22222222-2222-4222-8222-222222222222','ek-rls-b@example.invalid');
set local role authenticated;
set local request.jwt.claim.sub = '11111111-1111-4111-8111-111111111111';
select results_eq($$insert into public.ek_cloud_backups(id,progress) values ('11111111-1111-4111-8111-111111111111','{"level":1}') returning id$$, array['11111111-1111-4111-8111-111111111111'::uuid], 'A creates own backup');
select results_eq($$update public.ek_cloud_backups set progress='{"level":2}' where id='11111111-1111-4111-8111-111111111111' returning progress$$, array['{"level":2}'::jsonb], 'A updates own backup');
select throws_ok($$insert into public.ek_cloud_backups(id,progress) values ('22222222-2222-4222-8222-222222222222','{}')$$,'42501',null,'A cannot create B backup');
select throws_ok($$update public.ek_cloud_backups set id='22222222-2222-4222-8222-222222222222' where id='11111111-1111-4111-8111-111111111111'$$,'42501',null,'A cannot transfer ownership');
set local request.jwt.claim.sub = '22222222-2222-4222-8222-222222222222';
select is_empty($$select id from public.ek_cloud_backups where id='11111111-1111-4111-8111-111111111111'$$,'B cannot read A');
select is_empty($$update public.ek_cloud_backups set progress='{}' where id='11111111-1111-4111-8111-111111111111' returning id$$,'B cannot update A');
select throws_ok($$delete from public.ek_cloud_backups where id='11111111-1111-4111-8111-111111111111'$$,'42501',null,'B cannot delete A');
set local request.jwt.claim.sub = '11111111-1111-4111-8111-111111111111';
select results_eq($$select progress from public.ek_cloud_backups where id='11111111-1111-4111-8111-111111111111'$$,array['{"level":2}'::jsonb],'A backup remains intact');
set local role anon;
set local request.jwt.claim.sub = '';
select throws_ok($$select id from public.ek_cloud_backups$$,'42501',null,'Anonymous cannot read backups');
select throws_ok($$insert into public.ek_cloud_backups(id,progress) values ('22222222-2222-4222-8222-222222222222','{}')$$,'42501',null,'Anonymous cannot create backups');
select throws_ok($$update public.ek_cloud_backups set progress='{}'$$,'42501',null,'Anonymous cannot update backups');
select throws_ok($$delete from public.ek_cloud_backups$$,'42501',null,'Anonymous cannot delete backups');
set local role authenticated;
set local request.jwt.claim.sub = '11111111-1111-4111-8111-111111111111';
select throws_ok($$delete from public.ek_cloud_backups where id='11111111-1111-4111-8111-111111111111'$$,'42501',null,'Owner cannot delete backup directly');
reset role;
select * from finish();
rollback;
