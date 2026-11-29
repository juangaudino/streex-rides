-- Minimal disposable schema for testing the operational-table access migration.
-- The historical app migrations are not replayed here; this fixture isolates
-- the access-boundary migration from unrelated legacy migration drift.

create role anon;
create role authenticated;
create role service_role;

create schema auth;
create schema storage;

create function auth.uid()
returns uuid
language sql
stable
as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid;
$$;

create function storage.foldername(name text)
returns text[]
language sql
immutable
as $$
  with path as (
    select string_to_array(trim(both '/' from name), '/') as segments
  )
  select segments[1:greatest(array_length(segments, 1) - 1, 0)]
  from path;
$$;

create table public.tenants (
  id text primary key,
  status text not null check (status in ('draft', 'active', 'suspended', 'archived'))
);

create table public.tenant_memberships (
  tenant_id text not null references public.tenants(id),
  user_id uuid not null,
  status text not null check (status in ('invited', 'active', 'suspended')),
  primary key (tenant_id, user_id)
);

create table public.platform_admins (user_id uuid primary key);
create table storage.objects (bucket_id text not null, name text not null, primary key (bucket_id, name));
alter table storage.objects enable row level security;

insert into public.tenants (id, status) values
  ('active-tenant', 'active'),
  ('draft-tenant', 'draft'),
  ('suspended-tenant', 'suspended'),
  ('archived-tenant', 'archived');

insert into public.tenant_memberships (tenant_id, user_id, status) values
  ('active-tenant', '00000000-0000-0000-0000-000000000001', 'active'),
  ('draft-tenant', '00000000-0000-0000-0000-000000000001', 'active'),
  ('suspended-tenant', '00000000-0000-0000-0000-000000000001', 'active'),
  ('archived-tenant', '00000000-0000-0000-0000-000000000001', 'active'),
  ('active-tenant', '00000000-0000-0000-0000-000000000002', 'invited'),
  ('active-tenant', '00000000-0000-0000-0000-000000000003', 'suspended');

insert into public.platform_admins (user_id)
values ('00000000-0000-0000-0000-000000000004');

insert into storage.objects (bucket_id, name) values
  ('tenant-assets', 'active-tenant/gallery/existing.webp'),
  ('tenant-assets', 'suspended-tenant/gallery/existing.webp'),
  ('tenant-assets', 'archived-tenant/gallery/existing.webp');

create table public.bookings (id uuid primary key, tenant_id uuid);
create table public.reviews (id uuid primary key, tenant_id uuid);
create table public.app_settings (id uuid primary key, tenant_id uuid);
create table public.tenant_availability (id uuid primary key, tenant_id uuid);
create table public.blocked_slots (id uuid primary key, tenant_id uuid);

alter table public.bookings enable row level security;
alter table public.reviews enable row level security;
alter table public.app_settings enable row level security;
alter table public.tenant_availability enable row level security;
alter table public.blocked_slots enable row level security;

grant usage on schema public to anon, authenticated, service_role;
grant usage on schema auth, storage to authenticated;
grant execute on function auth.uid() to authenticated;
grant execute on function storage.foldername(text) to authenticated;
grant select on public.tenants, public.tenant_memberships, public.platform_admins to authenticated;
grant select, insert, update, delete on storage.objects to authenticated;

grant select, insert, update, delete on all tables in schema public
to anon, authenticated;

create policy "Anyone can submit a booking"
  on public.bookings for insert to anon, authenticated with check (true);
create policy "Members can manage tenant bookings"
  on public.bookings for all to authenticated using (true) with check (true);

create policy "Anyone can submit a review"
  on public.reviews for insert to anon, authenticated with check (true);
create policy "Anyone can view approved reviews"
  on public.reviews for select to anon, authenticated using (true);
create policy "Members can manage tenant reviews"
  on public.reviews for all to authenticated using (true) with check (true);

create policy "Anyone can read app settings"
  on public.app_settings for select to anon, authenticated using (true);
create policy "Members can manage tenant settings"
  on public.app_settings for all to authenticated using (true) with check (true);

create policy "Members can manage tenant availability"
  on public.tenant_availability for all to authenticated using (true) with check (true);
create policy "Members can manage tenant blocks"
  on public.blocked_slots for all to authenticated using (true) with check (true);

create policy "Service role can manage bookings"
  on public.bookings for all to service_role using (true) with check (true);
create policy "Service role can manage reviews"
  on public.reviews for all to service_role using (true) with check (true);
create policy "Service role can manage app settings"
  on public.app_settings for all to service_role using (true) with check (true);
create policy "Service role can manage tenant availability"
  on public.tenant_availability for all to service_role using (true) with check (true);
create policy "Service role can manage blocked slots"
  on public.blocked_slots for all to service_role using (true) with check (true);
