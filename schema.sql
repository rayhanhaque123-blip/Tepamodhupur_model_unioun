-- ইউনিয়ন সেবা - টেপামধুপুর Supabase schema (প্রাথমিক production scaffold)
-- Supabase SQL Editor-এ একবার চালান। Auth user তৈরি করে public.users-এ role ও ward সেট করুন।
create extension if not exists pgcrypto;

create table if not exists public.wards (
  id int primary key check (id between 1 and 9),
  name text not null,
  voter_count int default 0
);
insert into public.wards(id,name,voter_count) values
(1,'ওয়ার্ড ১',2450),(2,'ওয়ার্ড ২',2310),(3,'ওয়ার্ড ৩',2580),
(4,'ওয়ার্ড ৪',2200),(5,'ওয়ার্ড ৫',2400),(6,'ওয়ার্ড ৬',2350),
(7,'ওয়ার্ড ৭',2100),(8,'ওয়ার্ড ৮',2450),(9,'ওয়ার্ড ৯',2300)
on conflict(id) do nothing;

create table if not exists public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  role text not null check(role in ('admin','chairman','member','resident')),
  ward_id int references public.wards(id),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  check ((role='member' and ward_id is not null) or role<>'member')
);
create table if not exists public.applications (
  id uuid primary key default gen_random_uuid(),
  tracking_id text unique not null,
  applicant_name text not null,
  mobile text not null,
  ward_id int not null references public.wards(id),
  certificate_type text not null,
  purpose text,
  status text not null default 'জমা হয়েছে',
  applicant_user uuid references auth.users(id),
  created_at timestamptz not null default now()
);
create table if not exists public.complaints (
  id uuid primary key default gen_random_uuid(),
  tracking_id text unique not null,
  applicant_name text not null,
  mobile text not null,
  ward_id int not null references public.wards(id),
  category text not null,
  details text not null,
  location_text text,
  photo_path text,
  status text not null default 'গৃহীত',
  applicant_user uuid references auth.users(id),
  created_at timestamptz not null default now()
);
create table if not exists public.notices (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  ward_id int references public.wards(id),
  published boolean not null default true,
  created_at timestamptz not null default now()
);
create table if not exists public.members (
  id uuid primary key default gen_random_uuid(),
  ward_id int references public.wards(id),
  name text not null,
  phone text,
  title text not null default 'ওয়ার্ড সদস্য',
  photo_url text,
  active boolean not null default true
);
create table if not exists public.voters (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  ward_id int not null references public.wards(id),
  serial text not null,
  center text not null,
  gender text not null,
  created_at timestamptz not null default now()
);
create table if not exists public.app_settings (
  key text primary key,
  value jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
create table if not exists public.market_prices (
  id uuid primary key default gen_random_uuid(),
  product text not null,
  price numeric not null,
  previous_price numeric,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id)
);
create table if not exists public.projects (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  ward_id int not null references public.wards(id),
  budget numeric,
  progress int not null default 0 check(progress between 0 and 100),
  status text,
  start_date date,
  end_date date,
  photo_url text,
  updated_at timestamptz not null default now()
);
create table if not exists public.votes (
  id uuid primary key default gen_random_uuid(),
  option_key text not null,
  ward_id int references public.wards(id),
  voter_hash text not null,
  created_at timestamptz not null default now(),
  unique(voter_hash)
);
create table if not exists public.jobs (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  source_url text,
  published boolean not null default true,
  created_at timestamptz not null default now()
);
create table if not exists public.health_info (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  phone text,
  updated_at timestamptz not null default now()
);

create or replace function public.current_role()
returns text language sql stable security definer set search_path=public
as $$ select role from public.users where id=auth.uid() and active=true limit 1 $$;
create or replace function public.current_ward()
returns int language sql stable security definer set search_path=public
as $$ select ward_id from public.users where id=auth.uid() and active=true limit 1 $$;
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path=public
as $$ select coalesce(public.current_role() in ('admin','chairman'),false) $$;

alter table public.users enable row level security;
alter table public.wards enable row level security;
alter table public.applications enable row level security;
alter table public.complaints enable row level security;
alter table public.notices enable row level security;
alter table public.members enable row level security;
alter table public.voters enable row level security;
alter table public.app_settings enable row level security;
alter table public.market_prices enable row level security;
alter table public.projects enable row level security;
alter table public.votes enable row level security;
alter table public.jobs enable row level security;
alter table public.health_info enable row level security;

-- Public read-only information
create policy "public wards read" on public.wards for select using(true);
create policy "public published notices" on public.notices for select using(published and (ward_id is null or ward_id=public.current_ward() or public.is_admin()));
create policy "public active members" on public.members for select using(active);
create policy "public voter search" on public.voters for select using(true);
create policy "public market read" on public.market_prices for select using(true);
create policy "public projects read" on public.projects for select using(true);
create policy "public jobs read" on public.jobs for select using(published);
create policy "public health read" on public.health_info for select using(true);
create policy "public settings read" on public.app_settings for select using(true);

-- User records: each user can read self; admins can read/manage all.
create policy "users self or admin read" on public.users for select using(id=auth.uid() or public.is_admin());
create policy "admins manage users" on public.users for all using(public.is_admin()) with check(public.is_admin());

-- Residents can submit, member sees own ward only, admins see all.
create policy "applications submit" on public.applications for insert with check(applicant_user=auth.uid() or auth.uid() is not null);
create policy "applications self ward admin read" on public.applications for select using(public.is_admin() or ward_id=public.current_ward() or applicant_user=auth.uid());
create policy "applications member admin update" on public.applications for update using(public.is_admin() or ward_id=public.current_ward()) with check(public.is_admin() or ward_id=public.current_ward());

create policy "complaints submit" on public.complaints for insert with check(auth.uid() is not null);
create policy "complaints own ward admin read" on public.complaints for select using(public.is_admin() or ward_id=public.current_ward() or applicant_user=auth.uid());
create policy "complaints member admin update" on public.complaints for update using(public.is_admin() or ward_id=public.current_ward()) with check(public.is_admin() or ward_id=public.current_ward());

create policy "voter admin insert" on public.voters for insert with check(public.is_admin());
create policy "voter admin update" on public.voters for update using(public.is_admin()) with check(public.is_admin());
create policy "voter admin delete" on public.voters for delete using(public.is_admin());
create policy "admin manage notices" on public.notices for all using(public.is_admin()) with check(public.is_admin());
create policy "admin manage members" on public.members for all using(public.is_admin()) with check(public.is_admin());
create policy "admin manage settings" on public.app_settings for all using(public.is_admin()) with check(public.is_admin());
create policy "admin manage prices" on public.market_prices for all using(public.is_admin()) with check(public.is_admin());
create policy "admin manage projects" on public.projects for all using(public.is_admin()) with check(public.is_admin());
create policy "vote submit" on public.votes for insert with check(auth.uid() is not null);
create policy "vote results read" on public.votes for select using(true);
create policy "admin manage jobs" on public.jobs for all using(public.is_admin()) with check(public.is_admin());
create policy "admin manage health" on public.health_info for all using(public.is_admin()) with check(public.is_admin());

-- NOTE: anonymous voter lookup and public vote-result policy need a privacy/threat review
-- before deployment. Never put service_role key in browser code.
