-- Keep tenant asset uploads available during draft setup, but bind every
-- client operation to an active membership and a non-suspended workspace.
-- Public read URLs remain public by design because the bucket is public.

drop policy if exists "Tenant members read assets" on storage.objects;
create policy "Tenant members read assets"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'tenant-assets' and (
      exists (
        select 1
        from public.tenant_memberships tm
        join public.tenants t on t.id = tm.tenant_id
        where tm.tenant_id = (storage.foldername(name))[1]
          and tm.user_id = (select auth.uid())
          and tm.status = 'active'
          and t.status not in ('suspended', 'archived')
      )
      or exists (
        select 1 from public.platform_admins pa
        where pa.user_id = (select auth.uid())
      )
    )
  );

drop policy if exists "Tenant members upload assets" on storage.objects;
create policy "Tenant members upload assets"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'tenant-assets' and (
      exists (
        select 1
        from public.tenant_memberships tm
        join public.tenants t on t.id = tm.tenant_id
        where tm.tenant_id = (storage.foldername(name))[1]
          and tm.user_id = (select auth.uid())
          and tm.status = 'active'
          and t.status not in ('suspended', 'archived')
      )
      or exists (
        select 1 from public.platform_admins pa
        where pa.user_id = (select auth.uid())
      )
    )
  );

drop policy if exists "Tenant members update assets" on storage.objects;
create policy "Tenant members update assets"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'tenant-assets' and (
      exists (
        select 1
        from public.tenant_memberships tm
        join public.tenants t on t.id = tm.tenant_id
        where tm.tenant_id = (storage.foldername(name))[1]
          and tm.user_id = (select auth.uid())
          and tm.status = 'active'
          and t.status not in ('suspended', 'archived')
      )
      or exists (
        select 1 from public.platform_admins pa
        where pa.user_id = (select auth.uid())
      )
    )
  )
  with check (
    bucket_id = 'tenant-assets' and (
      exists (
        select 1
        from public.tenant_memberships tm
        join public.tenants t on t.id = tm.tenant_id
        where tm.tenant_id = (storage.foldername(name))[1]
          and tm.user_id = (select auth.uid())
          and tm.status = 'active'
          and t.status not in ('suspended', 'archived')
      )
      or exists (
        select 1 from public.platform_admins pa
        where pa.user_id = (select auth.uid())
      )
    )
  );

drop policy if exists "Tenant members delete assets" on storage.objects;
create policy "Tenant members delete assets"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'tenant-assets' and (
      exists (
        select 1
        from public.tenant_memberships tm
        join public.tenants t on t.id = tm.tenant_id
        where tm.tenant_id = (storage.foldername(name))[1]
          and tm.user_id = (select auth.uid())
          and tm.status = 'active'
          and t.status not in ('suspended', 'archived')
      )
      or exists (
        select 1 from public.platform_admins pa
        where pa.user_id = (select auth.uid())
      )
    )
  );
