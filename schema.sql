create table if not exists public.union_app_data (
 id text primary key,
 data jsonb not null default '{}'::jsonb,
 updated_at timestamptz not null default now()
);
alter table public.union_app_data enable row level security;
-- Demo scaffold: restrict access before production. Prefer authenticated admin/member policies.
create policy "authenticated read" on public.union_app_data for select to authenticated using (true);
create policy "authenticated write" on public.union_app_data for insert to authenticated with check (true);
create policy "authenticated update" on public.union_app_data for update to authenticated using (true) with check (true);
