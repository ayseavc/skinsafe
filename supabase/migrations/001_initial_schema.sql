-- SkinSafe İlk Veritabanı Şeması ve Row Level Security (RLS) Politikaları

create extension if not exists pgcrypto;

-- 1. Kullanıcı cilt profilleri
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default 'SkinSafe Kullanıcısı',
  skin_type text not null default 'normal'
    check (skin_type in ('oily', 'dry', 'combination', 'sensitive', 'acneProne', 'normal')),
  sensitivity_level text not null default 'medium'
    check (sensitivity_level in ('low', 'medium', 'high')),
  allergens text[] not null default '{}',
  onboarding_completed boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row
  execute function public.set_updated_at();

-- 2. INCI içerik sözlüğü
create table if not exists public.ingredients (
  id text primary key,
  inci_name text not null unique,
  turkish_name text not null,
  aliases text[] not null default '{}',
  function_tr text not null,
  base_safety text not null
    check (base_safety in ('safe', 'caution', 'risky')),
  description_tr text not null,
  beneficial_for text[] not null default '{}',
  avoid_for text[] not null default '{}',
  allergen_groups text[] not null default '{}',
  comedogenic_rating smallint not null default 0
    check (comedogenic_rating between 0 and 5)
);

-- 3. Ürün kataloğu
create table if not exists public.products (
  barcode text primary key,
  name text not null,
  brand text not null,
  category text not null,
  raw_ingredients_text text not null,
  image_url text,
  source text not null default 'supabase'
    check (source in ('localSeed', 'supabase', 'openBeautyFacts', 'manual')),
  created_at timestamptz not null default now()
);

create index if not exists idx_products_category on public.products (category);
create index if not exists idx_products_brand on public.products (brand);

-- 4. Kullanıcı tarama geçmişi
create table if not exists public.scan_history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  barcode text not null,
  product_name text not null,
  compatibility_score integer not null check (compatibility_score between 0 and 100),
  verdict text not null check (verdict in ('uygun', 'dikkatliKullan', 'uygunDegil')),
  scanned_at timestamptz not null default now()
);

create index if not exists idx_scan_history_user_time
  on public.scan_history (user_id, scanned_at desc);

-- 5. Takip edilen ürünler (SKT / PAO)
create table if not exists public.tracked_products (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  barcode text not null default '',
  product_name text not null,
  brand text not null default '',
  category text not null default '',
  opened_at date not null,
  pao_months integer check (pao_months is null or pao_months > 0),
  expiry_date date not null,
  notes text,
  created_at timestamptz not null default now()
);

create index if not exists idx_tracked_products_user_expiry
  on public.tracked_products (user_id, expiry_date asc);

-- ==========================================================
-- Row Level Security (RLS)
-- ==========================================================

alter table public.profiles enable row level security;
alter table public.ingredients enable row level security;
alter table public.products enable row level security;
alter table public.scan_history enable row level security;
alter table public.tracked_products enable row level security;

-- profiles: kullanıcı yalnızca kendi profilini okuyabilir/yazabilir
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own"
  on public.profiles for select
  using (auth.uid() = id);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own"
  on public.profiles for insert
  with check (auth.uid() = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
  on public.profiles for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

drop policy if exists "profiles_delete_own" on public.profiles;
create policy "profiles_delete_own"
  on public.profiles for delete
  using (auth.uid() = id);

-- ingredients: okuma herkese açık, yazma yalnızca service_role
drop policy if exists "ingredients_select_public" on public.ingredients;
create policy "ingredients_select_public"
  on public.ingredients for select
  using (true);

drop policy if exists "ingredients_write_service_role" on public.ingredients;
create policy "ingredients_write_service_role"
  on public.ingredients for all
  using (auth.role() = 'service_role')
  with check (auth.role() = 'service_role');

-- products: okuma herkese açık, yeni ürün ekleme authenticated/service_role kontrollü
drop policy if exists "products_select_public" on public.products;
create policy "products_select_public"
  on public.products for select
  using (true);

drop policy if exists "products_insert_authenticated" on public.products;
create policy "products_insert_authenticated"
  on public.products for insert
  with check (auth.role() in ('authenticated', 'service_role'));

drop policy if exists "products_update_service_role" on public.products;
create policy "products_update_service_role"
  on public.products for update
  using (auth.role() = 'service_role')
  with check (auth.role() = 'service_role');

drop policy if exists "products_delete_service_role" on public.products;
create policy "products_delete_service_role"
  on public.products for delete
  using (auth.role() = 'service_role');

-- scan_history: kullanıcı yalnızca kendi kayıtlarına erişebilir
drop policy if exists "scan_history_select_own" on public.scan_history;
create policy "scan_history_select_own"
  on public.scan_history for select
  using (auth.uid() = user_id);

drop policy if exists "scan_history_insert_own" on public.scan_history;
create policy "scan_history_insert_own"
  on public.scan_history for insert
  with check (auth.uid() = user_id);

drop policy if exists "scan_history_delete_own" on public.scan_history;
create policy "scan_history_delete_own"
  on public.scan_history for delete
  using (auth.uid() = user_id);

-- tracked_products: kullanıcı yalnızca kendi ürünlerini yönetebilir
drop policy if exists "tracked_products_select_own" on public.tracked_products;
create policy "tracked_products_select_own"
  on public.tracked_products for select
  using (auth.uid() = user_id);

drop policy if exists "tracked_products_insert_own" on public.tracked_products;
create policy "tracked_products_insert_own"
  on public.tracked_products for insert
  with check (auth.uid() = user_id);

drop policy if exists "tracked_products_update_own" on public.tracked_products;
create policy "tracked_products_update_own"
  on public.tracked_products for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "tracked_products_delete_own" on public.tracked_products;
create policy "tracked_products_delete_own"
  on public.tracked_products for delete
  using (auth.uid() = user_id);
