do $$
declare
  client_grant_count bigint;
  client_policy_count bigint;
  service_policy_count bigint;
  service_grant_count bigint;
  rls_table_count bigint;
begin
  with protected_tables(table_name) as (
    values
      ('bookings'),
      ('reviews'),
      ('app_settings'),
      ('tenant_availability'),
      ('blocked_slots')
  ),
  client_roles(role_name) as (
    values ('anon'), ('authenticated')
  ),
  client_privileges(privilege_name) as (
    values ('SELECT'), ('INSERT'), ('UPDATE'), ('DELETE')
  )
  select count(*)::bigint
  into client_grant_count
  from protected_tables
  cross join client_roles
  cross join client_privileges
  where has_table_privilege(
    client_roles.role_name,
    format('public.%I', protected_tables.table_name),
    client_privileges.privilege_name
  );

  if client_grant_count <> 0 then
    raise exception 'Expected zero client table grants, found %', client_grant_count;
  end if;

  select count(*)::bigint
  into client_policy_count
  from pg_policies
  where schemaname = 'public'
    and tablename in (
      'bookings',
      'reviews',
      'app_settings',
      'tenant_availability',
      'blocked_slots'
    )
    and exists (
      select 1
      from unnest(roles) as policy_roles(role_name)
      where role_name::text in ('anon', 'authenticated', 'public')
    );

  if client_policy_count <> 0 then
    raise exception 'Expected zero client policies on operational tables, found %', client_policy_count;
  end if;

  select count(*)::bigint
  into service_policy_count
  from pg_policies
  where schemaname = 'public'
    and tablename in (
      'bookings',
      'reviews',
      'app_settings',
      'tenant_availability',
      'blocked_slots'
    )
    and roles @> ARRAY['service_role']::name[];

  if service_policy_count <> 5 then
    raise exception 'Expected five retained service-role policies, found %', service_policy_count;
  end if;

  select count(*)::bigint
  into rls_table_count
  from pg_class c
  join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public'
    and c.relname in (
      'bookings',
      'reviews',
      'app_settings',
      'tenant_availability',
      'blocked_slots'
    )
    and c.relrowsecurity;

  if rls_table_count <> 5 then
    raise exception 'Expected RLS enabled on five operational tables, found %', rls_table_count;
  end if;

  with protected_tables(table_name) as (
    values
      ('bookings'),
      ('reviews'),
      ('app_settings'),
      ('tenant_availability'),
      ('blocked_slots')
  ),
  server_privileges(privilege_name) as (
    values ('SELECT'), ('INSERT'), ('UPDATE'), ('DELETE')
  )
  select count(*)::bigint
  into service_grant_count
  from protected_tables
  cross join server_privileges
  where has_table_privilege(
    'service_role',
    format('public.%I', protected_tables.table_name),
    server_privileges.privilege_name
  );

  if service_grant_count <> 20 then
    raise exception 'Expected 20 service-role table grants, found %', service_grant_count;
  end if;

  raise notice 'PASS: client grants and policies removed; RLS and service-role access retained';
end;
$$;

begin;

set local role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000001', true);

do $$
declare
  visible_objects bigint;
  affected_rows bigint;
begin
  insert into storage.objects (bucket_id, name)
  values ('tenant-assets', 'active-tenant/gallery/new.webp');

  insert into storage.objects (bucket_id, name)
  values ('tenant-assets', 'draft-tenant/gallery/setup.webp');

  select count(*) into visible_objects
  from storage.objects
  where bucket_id = 'tenant-assets';
  if visible_objects <> 3 then
    raise exception 'Expected membership to list only its active and draft workspace objects, found %', visible_objects;
  end if;

  update storage.objects
  set name = 'active-tenant/gallery/updated.webp'
  where bucket_id = 'tenant-assets'
    and name = 'active-tenant/gallery/existing.webp';
  get diagnostics affected_rows = row_count;
  if affected_rows <> 1 then
    raise exception 'Expected active membership to update its existing object';
  end if;

  delete from storage.objects
  where bucket_id = 'tenant-assets'
    and name = 'active-tenant/gallery/updated.webp';
  get diagnostics affected_rows = row_count;
  if affected_rows <> 1 then
    raise exception 'Expected active membership to delete its own object';
  end if;

  begin
    insert into storage.objects (bucket_id, name)
    values ('tenant-assets', 'suspended-tenant/gallery/blocked.webp');
    raise exception 'Suspended workspace upload unexpectedly succeeded';
  exception when insufficient_privilege then
    null;
  end;

  begin
    insert into storage.objects (bucket_id, name)
    values ('tenant-assets', 'archived-tenant/gallery/blocked.webp');
    raise exception 'Archived workspace upload unexpectedly succeeded';
  exception when insufficient_privilege then
    null;
  end;

end;
$$;

select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000002', true);
do $$
begin
  begin
    insert into storage.objects (bucket_id, name)
    values ('tenant-assets', 'active-tenant/gallery/blocked-invited.webp');
    raise exception 'Invited membership upload unexpectedly succeeded';
  exception when insufficient_privilege then
    null;
  end;
end;
$$;

select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000003', true);
do $$
begin
  begin
    insert into storage.objects (bucket_id, name)
    values ('tenant-assets', 'active-tenant/gallery/blocked-suspended-member.webp');
    raise exception 'Suspended membership upload unexpectedly succeeded';
  exception when insufficient_privilege then
    null;
  end;
end;
$$;

select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000004', true);
insert into storage.objects (bucket_id, name)
values ('tenant-assets', 'archived-tenant/gallery/superadmin.webp');

rollback;

select 'PASS: tenant assets preserve active/draft operations and deny invited, suspended, archived access';
