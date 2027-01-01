-- =====================================================================
-- YALLA EAT - FULL CLEAN REBUILD (PRODUCTION)
-- =====================================================================
-- WARNING: This script deletes ALL public data and ALL auth users except
-- the platform admin (dev@anahamza.com). It then rebuilds the complete
-- database from zero: schema.sql + upgrade_v2 .. upgrade_v14 + categories.
-- Result: clean production database, no demo restaurants/meals/orders,
-- Ramadan mode OFF until the admin enables it from the admin panel.
--
-- Run once in Supabase Dashboard -> SQL Editor on project (yallaeat).
-- =====================================================================

-- 1. Drop all public tables (cascade)
drop table if exists public.order_delivery_otps cascade;
drop table if exists public.order_cancellations cascade;
drop table if exists public.wallet_transactions cascade;
drop table if exists public.wallet_topup_requests cascade;
drop table if exists public.favorites cascade;
drop table if exists public.referrals cascade;
drop table if exists public.reports cascade;
drop table if exists public.notifications cascade;
drop table if exists public.reviews cascade;
drop table if exists public.driver_locations cascade;
drop table if exists public.order_items cascade;
drop table if exists public.orders cascade;
drop table if exists public.meals cascade;
drop table if exists public.meal_categories cascade;
drop table if exists public.restaurants cascade;
drop table if exists public.platform_settings cascade;
drop table if exists public.profiles cascade;

-- 2. Drop all functions in public schema (cascade)
do $$
declare r record;
begin
  for r in
    select p.oid::regprocedure as sig
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
  loop
    execute 'drop function if exists ' || r.sig || ' cascade';
  end loop;
end $$;

-- 3. Drop enums (cascade removes dependent policies)
drop type if exists public.order_status cascade;
drop type if exists public.user_role cascade;

-- 4. Remove all auth users except the platform admin
delete from auth.users where lower(coalesce(email, '')) <> 'dev@anahamza.com';

-- =====================================================================
-- 5. BASE SCHEMA
-- =====================================================================

-- =====================================================================
-- FILE: supabase/schema.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Supabase Database Schema (v2)
-- Platform: Food Delivery for Large Restaurants (Customer, Driver, Restaurant)
-- Currency: MAD (د.م) | Default City: Casablanca (33.5731, -7.5898)
-- Features: Multi-image meals, multi-dialect search keywords, verified reviews,
--           saved user location, live driver tracking, shared delivery confirmation.
--           (No coupons system in v2.)
-- =====================================================================

create extension if not exists "pgcrypto";

do $$ begin
  create type public.user_role as enum ('customer', 'driver', 'restaurant');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.order_status as enum (
    'pending',
    'confirmed',
    'preparing',
    'ready_for_pickup',
    'assigned',
    'on_the_way',
    'arrived',
    'delivered',
    'cancelled'
  );
exception when duplicate_object then null; end $$;

-- Profiles (linked 1:1 to auth.users)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  phone text not null default '',
  email text,
  role public.user_role not null default 'customer',
  avatar_url text,
  is_driver_online boolean not null default false,
  default_address text,
  default_lat double precision,
  default_lng double precision,
  rating_avg numeric(3,2) not null default 0.00,
  rating_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Restaurants
create table if not exists public.restaurants (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  description text not null default '',
  phone text not null default '',
  address text not null default 'الدار البيضاء',
  latitude double precision not null default 33.5731,
  longitude double precision not null default -7.5898,
  image_url text,
  cover_url text,
  search_keywords text[] not null default '{}',
  is_open boolean not null default true,
  delivery_fee numeric(10,2) not null default 15.00,
  avg_prep_minutes integer not null default 25,
  rating_avg numeric(3,2) not null default 0.00,
  rating_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_restaurants_owner_id on public.restaurants(owner_id);
create index if not exists idx_restaurants_is_open on public.restaurants(is_open);
create index if not exists idx_restaurants_search_keywords on public.restaurants using gin (search_keywords);

-- Meal Categories
create table if not exists public.meal_categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  icon_name text not null default 'restaurant',
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

-- Meals (multi-image gallery + multi-dialect keywords)
create table if not exists public.meals (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  category_id uuid references public.meal_categories(id) on delete set null,
  name text not null,
  description text not null default '',
  price numeric(10,2) not null check (price >= 0),
  discount_percent integer not null default 0 check (discount_percent between 0 and 90),
  image_url text,
  image_urls text[] not null default '{}',
  search_keywords text[] not null default '{}',
  prep_minutes integer not null default 20,
  is_available boolean not null default true,
  is_featured boolean not null default false,
  rating_avg numeric(3,2) not null default 0.00,
  rating_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_meals_restaurant_id on public.meals(restaurant_id);
create index if not exists idx_meals_category_id on public.meals(category_id);
create index if not exists idx_meals_available on public.meals(is_available) where is_available = true;
create index if not exists idx_meals_search_keywords on public.meals using gin (search_keywords);

-- Orders (Cash On Delivery only)
create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text not null unique default ('YE-' || lpad(floor(random() * 900000 + 100000)::text, 6, '0')),
  customer_id uuid not null references public.profiles(id) on delete restrict,
  restaurant_id uuid not null references public.restaurants(id) on delete restrict,
  driver_id uuid references public.profiles(id) on delete set null,
  status public.order_status not null default 'pending',
  delivery_address text not null,
  delivery_lat double precision not null default 33.5731,
  delivery_lng double precision not null default -7.5898,
  customer_phone text not null default '',
  notes text not null default '',
  subtotal numeric(10,2) not null check (subtotal >= 0),
  delivery_fee numeric(10,2) not null default 15.00 check (delivery_fee >= 0),
  discount_amount numeric(10,2) not null default 0 check (discount_amount >= 0),
  total numeric(10,2) not null check (total >= 0),
  payment_method text not null default 'cash_on_delivery' check (payment_method = 'cash_on_delivery'),
  confirmed_by_role public.user_role,
  confirmed_at timestamptz,
  customer_rated boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_orders_customer_id on public.orders(customer_id);
create index if not exists idx_orders_restaurant_id on public.orders(restaurant_id);
create index if not exists idx_orders_driver_id on public.orders(driver_id);
create index if not exists idx_orders_status on public.orders(status);
create index if not exists idx_orders_created_at on public.orders(created_at desc);

-- Order Items
create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  meal_id uuid references public.meals(id) on delete set null,
  meal_name text not null,
  unit_price numeric(10,2) not null check (unit_price >= 0),
  quantity integer not null check (quantity > 0),
  line_total numeric(10,2) not null check (line_total >= 0)
);

create index if not exists idx_order_items_order_id on public.order_items(order_id);

-- Live Driver Locations
create table if not exists public.driver_locations (
  driver_id uuid primary key references public.profiles(id) on delete cascade,
  order_id uuid references public.orders(id) on delete set null,
  latitude double precision not null,
  longitude double precision not null,
  heading double precision not null default 0,
  updated_at timestamptz not null default now()
);

create index if not exists idx_driver_locations_order_id on public.driver_locations(order_id);

-- Verified Reviews (Anti-fake: strictly tied to delivered orders, unique per order+target)
create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  reviewer_id uuid not null references public.profiles(id) on delete cascade,
  target_type text not null check (target_type in ('restaurant', 'meal', 'driver')),
  target_id uuid not null,
  rating integer not null check (rating between 1 and 5),
  comment text not null default '',
  is_verified boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists idx_reviews_target on public.reviews(target_type, target_id);
create index if not exists idx_reviews_reviewer on public.reviews(reviewer_id);
create unique index if not exists idx_reviews_unique_order_target
  on public.reviews (reviewer_id, order_id, target_type, target_id);

-- Notifications
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  body text not null,
  order_id uuid references public.orders(id) on delete cascade,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_notifications_user_id on public.notifications(user_id, created_at desc);

-- User Reports (report anything in the app directly to developer)
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid references public.profiles(id) on delete set null,
  reporter_role text not null default 'customer',
  category text not null,
  subject text not null default '',
  description text not null,
  contact_phone text not null default '',
  app_version text not null default '2.1.0',
  status text not null default 'open' check (status in ('open', 'in_review', 'resolved', 'closed')),
  created_at timestamptz not null default now()
);

create index if not exists idx_reports_created_at on public.reports(created_at desc);
create index if not exists idx_reports_reporter_id on public.reports(reporter_id);

-- Triggers
create or replace function public.handle_updated_at()
returns trigger
language plpgsql
security invoker
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at before update on public.profiles
  for each row execute function public.handle_updated_at();

drop trigger if exists trg_restaurants_updated_at on public.restaurants;
create trigger trg_restaurants_updated_at before update on public.restaurants
  for each row execute function public.handle_updated_at();

drop trigger if exists trg_meals_updated_at on public.meals;
create trigger trg_meals_updated_at before update on public.meals
  for each row execute function public.handle_updated_at();

drop trigger if exists trg_orders_updated_at on public.orders;
create trigger trg_orders_updated_at before update on public.orders
  for each row execute function public.handle_updated_at();

-- Order notification trigger
create or replace function public.notify_order_event()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_owner_id uuid;
  v_title text;
  v_body text;
begin
  select owner_id into v_owner_id from public.restaurants where id = new.restaurant_id;

  if tg_op = 'INSERT' then
    if v_owner_id is not null then
      insert into public.notifications (user_id, title, body, order_id)
      values (v_owner_id, 'طلب جديد ' || new.order_number, 'تم استلام طلب جديد بقيمة ' || new.total || ' د.م', new.id);
    end if;
    insert into public.notifications (user_id, title, body, order_id)
    values (new.customer_id, 'تم إرسال طلبك ' || new.order_number, 'طلبك الآن بانتظار تأكيد المطعم', new.id);
    return new;
  end if;

  if old.status is distinct from new.status then
    case new.status
      when 'confirmed' then
        v_title := 'تم قبول الطلب ' || new.order_number;
        v_body := 'بدأ المطعم بمراجعة طلبك وتجهيزه.';
      when 'preparing' then
        v_title := 'جاري تحضير الطلب ' || new.order_number;
        v_body := 'يتم الآن تحضير وجباتك الطازجة.';
      when 'ready_for_pickup' then
        v_title := 'الطلب جاهز للاستلام ' || new.order_number;
        v_body := 'الطلب جاهز وبانتظار أحد عمال التوصيل.';
      when 'assigned' then
        v_title := 'تم تعيين عامل توصيل ' || new.order_number;
        v_body := 'قبل أحد عمال التوصيل طلبك وهو في طريقه إلى المطعم.';
      when 'on_the_way' then
        v_title := 'الطلب في الطريق إليك ' || new.order_number;
        v_body := 'يمكنك الآن تتبع السائق مباشرة على الخريطة.';
      when 'arrived' then
        v_title := 'وصل عامل التوصيل ' || new.order_number;
        v_body := 'الطلب أمام عنوانك. يرجى تأكيد الاستلام.';
      when 'delivered' then
        v_title := 'تم تسليم الطلب ' || new.order_number;
        v_body := case
          when new.confirmed_by_role = 'customer' then 'تم تأكيد الاستلام من طرف الزبون. بالصحة والعافية!'
          when new.confirmed_by_role = 'driver' then 'تم تأكيد التسليم من طرف عامل التوصيل.'
          else 'اكتمل تسليم الطلب بنجاح.'
        end;
      when 'cancelled' then
        v_title := 'تم إلغاء الطلب ' || new.order_number;
        v_body := 'تم إلغاء هذا الطلب.';
      else
        v_title := null;
    end case;

    if v_title is not null then
      insert into public.notifications (user_id, title, body, order_id)
      values (new.customer_id, v_title, v_body, new.id);

      if v_owner_id is not null and new.status in ('assigned', 'on_the_way', 'delivered', 'cancelled') then
        insert into public.notifications (user_id, title, body, order_id)
        values (v_owner_id, v_title, v_body, new.id);
      end if;

      if new.driver_id is not null and new.status in ('delivered', 'cancelled') then
        insert into public.notifications (user_id, title, body, order_id)
        values (new.driver_id, v_title, v_body, new.id);
      end if;
    end if;
  end if;

  return new;
end;
$$;

revoke execute on function public.notify_order_event() from public;

drop trigger if exists trg_orders_notify on public.orders;
create trigger trg_orders_notify
  after insert or update on public.orders
  for each row execute function public.notify_order_event();

-- Rating recalculation trigger
create or replace function public.update_target_rating()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_avg numeric(3,2);
  v_cnt integer;
begin
  select coalesce(round(avg(rating)::numeric, 2), 0.00), count(*)
  into v_avg, v_cnt
  from public.reviews
  where target_type = new.target_type and target_id = new.target_id;

  if new.target_type = 'restaurant' then
    update public.restaurants set rating_avg = v_avg, rating_count = v_cnt where id = new.target_id;
  elsif new.target_type = 'meal' then
    update public.meals set rating_avg = v_avg, rating_count = v_cnt where id = new.target_id;
  elsif new.target_type = 'driver' then
    update public.profiles set rating_avg = v_avg, rating_count = v_cnt where id = new.target_id;
  end if;

  return new;
end;
$$;

revoke execute on function public.update_target_rating() from public;

drop trigger if exists trg_reviews_rating on public.reviews;
create trigger trg_reviews_rating
  after insert on public.reviews
  for each row execute function public.update_target_rating();

-- Grants
grant usage on schema public to anon, authenticated;
grant select on public.restaurants, public.meal_categories, public.meals, public.reviews to anon, authenticated;
grant select, insert, update on public.profiles to authenticated;
grant insert, update, delete on public.restaurants, public.meals to authenticated;
grant select, insert, update on public.orders, public.order_items to authenticated;
grant select, insert, update, delete on public.driver_locations to authenticated;
grant insert on public.reviews to authenticated;
grant select, update on public.notifications to authenticated;

-- RLS
alter table public.profiles enable row level security;
alter table public.restaurants enable row level security;
alter table public.meal_categories enable row level security;
alter table public.meals enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.driver_locations enable row level security;
alter table public.reviews enable row level security;
alter table public.notifications enable row level security;

-- Profiles
drop policy if exists "profiles_select_authenticated" on public.profiles;
create policy "profiles_select_authenticated" on public.profiles
  for select to authenticated using (true);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own" on public.profiles
  for insert to authenticated with check ((select auth.uid()) = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- Restaurants
drop policy if exists "restaurants_select_public" on public.restaurants;
create policy "restaurants_select_public" on public.restaurants
  for select to anon, authenticated using (true);

drop policy if exists "restaurants_insert_owner" on public.restaurants;
create policy "restaurants_insert_owner" on public.restaurants
  for insert to authenticated with check ((select auth.uid()) = owner_id);

drop policy if exists "restaurants_update_owner" on public.restaurants;
create policy "restaurants_update_owner" on public.restaurants
  for update to authenticated using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);

drop policy if exists "restaurants_delete_owner" on public.restaurants;
create policy "restaurants_delete_owner" on public.restaurants
  for delete to authenticated using ((select auth.uid()) = owner_id);

-- Categories
drop policy if exists "categories_select_public" on public.meal_categories;
create policy "categories_select_public" on public.meal_categories
  for select to anon, authenticated using (true);

-- Meals
drop policy if exists "meals_select_public" on public.meals;
create policy "meals_select_public" on public.meals
  for select to anon, authenticated using (true);

drop policy if exists "meals_insert_owner" on public.meals;
create policy "meals_insert_owner" on public.meals
  for insert to authenticated
  with check (exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner_id = (select auth.uid())));

drop policy if exists "meals_update_owner" on public.meals;
create policy "meals_update_owner" on public.meals
  for update to authenticated
  using (exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner_id = (select auth.uid())))
  with check (exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner_id = (select auth.uid())));

drop policy if exists "meals_delete_owner" on public.meals;
create policy "meals_delete_owner" on public.meals
  for delete to authenticated
  using (exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner_id = (select auth.uid())));

-- Orders
drop policy if exists "orders_select_participant_or_available" on public.orders;
create policy "orders_select_participant_or_available" on public.orders
  for select to authenticated
  using (
    customer_id = (select auth.uid())
    or driver_id = (select auth.uid())
    or exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner_id = (select auth.uid()))
    or (driver_id is null and status in ('pending', 'confirmed', 'preparing', 'ready_for_pickup'))
  );

drop policy if exists "orders_insert_customer" on public.orders;
create policy "orders_insert_customer" on public.orders
  for insert to authenticated with check (customer_id = (select auth.uid()));

drop policy if exists "orders_update_participants" on public.orders;
create policy "orders_update_participants" on public.orders
  for update to authenticated
  using (
    customer_id = (select auth.uid())
    or driver_id = (select auth.uid())
    or (driver_id is null and status in ('ready_for_pickup', 'preparing', 'confirmed'))
    or exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner_id = (select auth.uid()))
  )
  with check (
    customer_id = (select auth.uid())
    or driver_id = (select auth.uid())
    or exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner_id = (select auth.uid()))
  );

-- Order items
drop policy if exists "order_items_select_visible_order" on public.order_items;
create policy "order_items_select_visible_order" on public.order_items
  for select to authenticated
  using (
    exists (
      select 1 from public.orders o
      where o.id = order_id
        and (
          o.customer_id = (select auth.uid())
          or o.driver_id = (select auth.uid())
          or (o.driver_id is null and o.status in ('pending', 'confirmed', 'preparing', 'ready_for_pickup'))
          or exists (select 1 from public.restaurants r where r.id = o.restaurant_id and r.owner_id = (select auth.uid()))
        )
    )
  );

drop policy if exists "order_items_insert_customer" on public.order_items;
create policy "order_items_insert_customer" on public.order_items
  for insert to authenticated
  with check (exists (select 1 from public.orders o where o.id = order_id and o.customer_id = (select auth.uid())));

-- Driver locations
drop policy if exists "driver_locations_select_authenticated" on public.driver_locations;
create policy "driver_locations_select_authenticated" on public.driver_locations
  for select to authenticated
  using (
    driver_id = (select auth.uid())
    or exists (
      select 1 from public.orders o
      where o.driver_id = driver_locations.driver_id
        and (
          o.customer_id = (select auth.uid())
          or exists (select 1 from public.restaurants r where r.id = o.restaurant_id and r.owner_id = (select auth.uid()))
        )
    )
  );

drop policy if exists "driver_locations_upsert_own" on public.driver_locations;
create policy "driver_locations_upsert_own" on public.driver_locations
  for all to authenticated using (driver_id = (select auth.uid())) with check (driver_id = (select auth.uid()));

-- Verified Reviews (Anti-fake)
drop policy if exists "reviews_select_public" on public.reviews;
create policy "reviews_select_public" on public.reviews
  for select to anon, authenticated using (true);

drop policy if exists "reviews_insert_verified_order" on public.reviews;
create policy "reviews_insert_verified_order" on public.reviews
  for insert to authenticated
  with check (
    reviewer_id = (select auth.uid())
    and exists (
      select 1 from public.orders o
      where o.id = order_id
        and o.customer_id = (select auth.uid())
        and o.status = 'delivered'
        and (
          (target_type = 'restaurant' and o.restaurant_id = target_id)
          or (target_type = 'driver' and o.driver_id = target_id)
          or (
            target_type = 'meal'
            and exists (
              select 1 from public.order_items oi
              where oi.order_id = o.id and oi.meal_id = target_id
            )
          )
        )
    )
  );

-- Notifications
drop policy if exists "notifications_select_own" on public.notifications;
create policy "notifications_select_own" on public.notifications
  for select to authenticated using (user_id = (select auth.uid()));

drop policy if exists "notifications_update_own" on public.notifications;
create policy "notifications_update_own" on public.notifications
  for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- Storage Bucket
insert into storage.buckets (id, name, public)
values ('meal-images', 'meal-images', true)
on conflict (id) do nothing;

drop policy if exists "meal_images_public_read" on storage.objects;
create policy "meal_images_public_read" on storage.objects
  for select to anon, authenticated using (bucket_id = 'meal-images');

drop policy if exists "meal_images_auth_insert" on storage.objects;
create policy "meal_images_auth_insert" on storage.objects
  for insert to authenticated with check (bucket_id = 'meal-images');

drop policy if exists "meal_images_auth_update" on storage.objects;
create policy "meal_images_auth_update" on storage.objects
  for update to authenticated using (bucket_id = 'meal-images' and owner = (select auth.uid())) with check (bucket_id = 'meal-images' and owner = (select auth.uid()));

-- Realtime
do $$ begin alter publication supabase_realtime add table public.orders; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.meals; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.driver_locations; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.notifications; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.restaurants; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.reviews; exception when duplicate_object then null; end $$;


-- =====================================================================
-- FILE: supabase/upgrade_v2.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v2)
-- Run this in Supabase SQL Editor on existing projects (yallaeat).
-- Changes:
--   1. Multi-image support for meals (image_urls text[])
--   2. Multi-language / dialect search keywords on meals & restaurants
--   3. Default saved user location on profiles (default_address, default_lat, default_lng)
--   4. Verified anti-fake reviews (only delivered orders, unique per order+target)
--   5. Remove coupons feature
-- =====================================================================

-- 1. Profile default location (set on first signup or skipped -> Casablanca fallback)
alter table public.profiles
  add column if not exists default_address text,
  add column if not exists default_lat double precision,
  add column if not exists default_lng double precision;

-- 2. Restaurant search keywords
alter table public.restaurants
  add column if not exists search_keywords text[] not null default '{}';

-- 3. Meal multiple images & multi-dialect search keywords
alter table public.meals
  add column if not exists image_urls text[] not null default '{}',
  add column if not exists search_keywords text[] not null default '{}';

-- Backfill image_urls from existing single image_url
update public.meals
set image_urls = array[image_url]
where (image_urls is null or array_length(image_urls, 1) is null)
  and image_url is not null
  and btrim(image_url) <> '';

-- GIN indexes for fast keyword/array search
create index if not exists idx_meals_search_keywords on public.meals using gin (search_keywords);
create index if not exists idx_restaurants_search_keywords on public.restaurants using gin (search_keywords);

-- 4. Anti-fake Verified Reviews system
alter table public.reviews
  add column if not exists is_verified boolean not null default true;

-- Prevent duplicate review by same user for same order + target
create unique index if not exists idx_reviews_unique_order_target
  on public.reviews (reviewer_id, order_id, target_type, target_id)
  where order_id is not null;

-- Drop old permissive review insert policy and replace with strict verified-order check
drop policy if exists "reviews_insert_own" on public.reviews;
drop policy if exists "reviews_insert_verified_order" on public.reviews;
create policy "reviews_insert_verified_order" on public.reviews
  for insert to authenticated
  with check (
    reviewer_id = (select auth.uid())
    and order_id is not null
    and exists (
      select 1 from public.orders o
      where o.id = order_id
        and o.customer_id = (select auth.uid())
        and o.status = 'delivered'
        and (
          (target_type = 'restaurant' and o.restaurant_id = target_id)
          or (target_type = 'driver' and o.driver_id = target_id)
          or (
            target_type = 'meal'
            and exists (
              select 1 from public.order_items oi
              where oi.order_id = o.id and oi.meal_id = target_id
            )
          )
        )
    )
  );

-- 5. Remove coupons feature
alter table public.orders drop column if exists coupon_code;
drop table if exists public.coupons cascade;


-- =====================================================================
-- FILE: supabase/upgrade_v3.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v3)
-- Run this in Supabase SQL Editor on existing project (yallaeat).
-- Changes:
--   1. Fix fake default ratings (0.00 when no real reviews exist)
--   2. Recalculate real ratings strictly from public.reviews
--   3. Add public.reports table for user bug/issue/anything reports
-- =====================================================================

-- 1. Remove fake default ratings on restaurants, meals, profiles
alter table public.restaurants alter column rating_avg set default 0.00;
alter table public.meals       alter column rating_avg set default 0.00;
alter table public.profiles    alter column rating_avg set default 0.00;

-- 2. Fix rating trigger to return 0.00 when no reviews exist
create or replace function public.update_target_rating()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_target_type text;
  v_target_id uuid;
  v_avg numeric(3,2);
  v_cnt integer;
begin
  v_target_type := coalesce(new.target_type, old.target_type);
  v_target_id   := coalesce(new.target_id, old.target_id);

  select coalesce(round(avg(rating)::numeric, 2), 0.00), count(*)
  into v_avg, v_cnt
  from public.reviews
  where target_type = v_target_type and target_id = v_target_id;

  if v_target_type = 'restaurant' then
    update public.restaurants set rating_avg = v_avg, rating_count = v_cnt where id = v_target_id;
  elsif v_target_type = 'meal' then
    update public.meals set rating_avg = v_avg, rating_count = v_cnt where id = v_target_id;
  elsif v_target_type = 'driver' then
    update public.profiles set rating_avg = v_avg, rating_count = v_cnt where id = v_target_id;
  end if;

  return coalesce(new, old);
end;
$$;

revoke execute on function public.update_target_rating() from public;

drop trigger if exists trg_reviews_rating on public.reviews;
create trigger trg_reviews_rating
  after insert or update or delete on public.reviews
  for each row execute function public.update_target_rating();

-- 3. Recalculate ALL existing ratings strictly from verified rows in public.reviews
update public.restaurants r
set
  rating_avg = coalesce((
    select round(avg(rv.rating)::numeric, 2)
    from public.reviews rv
    where rv.target_type = 'restaurant' and rv.target_id = r.id
  ), 0.00),
  rating_count = (
    select count(*)
    from public.reviews rv
    where rv.target_type = 'restaurant' and rv.target_id = r.id
  );

update public.meals m
set
  rating_avg = coalesce((
    select round(avg(rv.rating)::numeric, 2)
    from public.reviews rv
    where rv.target_type = 'meal' and rv.target_id = m.id
  ), 0.00),
  rating_count = (
    select count(*)
    from public.reviews rv
    where rv.target_type = 'meal' and rv.target_id = m.id
  );

update public.profiles p
set
  rating_avg = coalesce((
    select round(avg(rv.rating)::numeric, 2)
    from public.reviews rv
    where rv.target_type = 'driver' and rv.target_id = p.id
  ), 0.00),
  rating_count = (
    select count(*)
    from public.reviews rv
    where rv.target_type = 'driver' and rv.target_id = p.id
  );

-- 4. User Reports table (report ANY issue in the app to the developer)
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid references public.profiles(id) on delete set null,
  reporter_role text not null default 'customer',
  category text not null,
  subject text not null default '',
  description text not null,
  contact_phone text not null default '',
  app_version text not null default '2.1.0',
  status text not null default 'open' check (status in ('open', 'in_review', 'resolved', 'closed')),
  created_at timestamptz not null default now()
);

create index if not exists idx_reports_created_at on public.reports(created_at desc);
create index if not exists idx_reports_reporter_id on public.reports(reporter_id);

grant insert, select on public.reports to authenticated;
alter table public.reports enable row level security;

drop policy if exists "reports_insert_own" on public.reports;
create policy "reports_insert_own" on public.reports
  for insert to authenticated
  with check (reporter_id is null or reporter_id = (select auth.uid()));

drop policy if exists "reports_select_own" on public.reports;
create policy "reports_select_own" on public.reports
  for select to authenticated
  using (reporter_id = (select auth.uid()));


-- =====================================================================
-- FILE: supabase/upgrade_v4.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v4)
-- Run this in Supabase SQL Editor on project (yallaeat).
-- Changes:
--   1. Allow drivers (or users switched to driver role) to see unassigned
--      active orders (pending, confirmed, preparing, ready_for_pickup)
--      so driver feeds work reliably in real time.
--   2. Allow drivers to see corresponding order_items for those orders.
--   3. Keep driver claims atomic (driver_id is null) & same-city filtering
--      enforced in app using accurate GPS Haversine radius.
--   4. Add driver location helper columns on profiles (default_lat/lng already exist).
-- =====================================================================

-- 1. Update orders SELECT policy so unassigned active orders are visible to drivers
drop policy if exists "orders_select_participant_or_available" on public.orders;
create policy "orders_select_participant_or_available" on public.orders
  for select to authenticated
  using (
    customer_id = (select auth.uid())
    or driver_id = (select auth.uid())
    or exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
    or (
      driver_id is null
      and status in ('pending', 'confirmed', 'preparing', 'ready_for_pickup')
    )
  );

-- 2. Update orders UPDATE policy so drivers can claim unassigned ready/preparing orders
drop policy if exists "orders_update_participants" on public.orders;
create policy "orders_update_participants" on public.orders
  for update to authenticated
  using (
    customer_id = (select auth.uid())
    or driver_id = (select auth.uid())
    or (
      driver_id is null
      and status in ('ready_for_pickup', 'preparing', 'confirmed')
    )
    or exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
  )
  with check (
    customer_id = (select auth.uid())
    or driver_id = (select auth.uid())
    or exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
  );

-- 3. Update order_items SELECT policy to match unassigned active orders visibility
drop policy if exists "order_items_select_visible_order" on public.order_items;
create policy "order_items_select_visible_order" on public.order_items
  for select to authenticated
  using (
    exists (
      select 1 from public.orders o
      where o.id = order_id
        and (
          o.customer_id = (select auth.uid())
          or o.driver_id = (select auth.uid())
          or (
            o.driver_id is null
            and o.status in ('pending', 'confirmed', 'preparing', 'ready_for_pickup')
          )
          or exists (
            select 1 from public.restaurants r
            where r.id = o.restaurant_id and r.owner_id = (select auth.uid())
          )
        )
    )
  );

-- 4. Ensure restaurants table is readable by drivers for pickup details & radius check
grant select on public.restaurants to anon, authenticated;


-- =====================================================================
-- FILE: supabase/upgrade_v5.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v5)
-- Run this in Supabase SQL Editor on project (yallaeat).
-- Changes:
--   1. Customer Favorites table (stores & meals) synced per account
--   2. Restaurant Wallet Balance (wallet_balance) + Platform Settings
--      (commission %, min active balance = 30 MAD, min top-up = 100 MAD,
--       Moroccan bank transfer info)
--   3. Manual Moroccan Bank Transfer Top-Up Requests + Audit Ledger
--   4. Automatic commission deduction when orders become 'delivered'
--   5. Block new orders server-side when restaurant wallet_balance <= 30 MAD
--      (restaurants can STILL add/edit meals even when balance <= 30 MAD)
--   6. Protect wallet_balance from direct client edits
--   7. Storage bucket 'topup-receipts' for transfer receipt images
-- =====================================================================

-- 1. Platform Settings (single-row config; edit your real RIB / WhatsApp / % here)
create table if not exists public.platform_settings (
  id integer primary key default 1 check (id = 1),
  commission_percent numeric(5,2) not null default 5.00 check (commission_percent between 0 and 50),
  min_active_balance numeric(10,2) not null default 30.00 check (min_active_balance >= 0),
  min_topup_amount numeric(10,2) not null default 100.00 check (min_topup_amount > 0),
  bank_account_holder text not null default 'MONSIEUR HAMZA SAADI',
  bank_name text not null default 'CIH Bank',
  bank_account_number text not null default '3684002211024200',
  bank_rib text not null default '230 374 3684002211024200 25',
  bank_iban text not null default 'MA64 2303 7436 8400 2211 0242 0025',
  bank_swift text not null default 'CIHMMAMC',
  support_whatsapp text not null default '+212623422858',
  updated_at timestamptz not null default now()
);

insert into public.platform_settings (id)
values (1)
on conflict (id) do nothing;

grant select on public.platform_settings to anon, authenticated;
alter table public.platform_settings enable row level security;

drop policy if exists "platform_settings_read_all" on public.platform_settings;
create policy "platform_settings_read_all" on public.platform_settings
  for select to anon, authenticated
  using (true);

-- 2. Add wallet_balance to restaurants
alter table public.restaurants
  add column if not exists wallet_balance numeric(10,2) not null default 0.00;

do $$ begin
  alter table public.restaurants
    add constraint restaurants_wallet_balance_non_negative check (wallet_balance >= 0);
exception when duplicate_object then null; end $$;

-- IMPORTANT:
-- By default, existing restaurants start with wallet_balance = 0.00 MAD,
-- so they will be paused from receiving orders until topped up above 30.00 MAD.
-- If you want to grant existing restaurants a starting balance, run manually:
-- update public.restaurants set wallet_balance = 100.00 where wallet_balance = 0.00;

-- Protect wallet_balance from direct client modification by authenticated users.
-- SECURITY DEFINER functions (approve_topup_request, deduct_order_commission) run
-- as the function owner (not 'authenticated'), so they can still update it.
create or replace function public.protect_restaurant_wallet_balance()
returns trigger
language plpgsql
as $$
begin
  if current_user = 'authenticated'
     and new.wallet_balance is distinct from old.wallet_balance then
    new.wallet_balance := old.wallet_balance;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protect_restaurant_wallet_balance on public.restaurants;
create trigger trg_protect_restaurant_wallet_balance
  before update on public.restaurants
  for each row execute function public.protect_restaurant_wallet_balance();

-- 3. Customer Favorites table (both restaurants & meals)
create table if not exists public.favorites (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  target_type text not null check (target_type in ('restaurant', 'meal')),
  target_id uuid not null,
  created_at timestamptz not null default now(),
  unique (user_id, target_type, target_id)
);

create index if not exists idx_favorites_user_type
  on public.favorites(user_id, target_type, created_at desc);

grant select, insert, delete on public.favorites to authenticated;
alter table public.favorites enable row level security;

drop policy if exists "favorites_select_own" on public.favorites;
create policy "favorites_select_own" on public.favorites
  for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists "favorites_insert_own" on public.favorites;
create policy "favorites_insert_own" on public.favorites
  for insert to authenticated
  with check (user_id = (select auth.uid()));

drop policy if exists "favorites_delete_own" on public.favorites;
create policy "favorites_delete_own" on public.favorites
  for delete to authenticated
  using (user_id = (select auth.uid()));

-- 4. Wallet Top-Up Requests (Manual Moroccan Bank Transfer)
create table if not exists public.wallet_topup_requests (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  requested_by uuid not null references public.profiles(id) on delete cascade,
  bank_name text not null,
  amount numeric(10,2) not null check (amount >= 100.00),
  transfer_reference text not null default '',
  receipt_url text,
  notes text not null default '',
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  admin_note text not null default '',
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists idx_topup_requests_restaurant
  on public.wallet_topup_requests(restaurant_id, created_at desc);
create index if not exists idx_topup_requests_status
  on public.wallet_topup_requests(status, created_at desc);

grant select, insert on public.wallet_topup_requests to authenticated;
alter table public.wallet_topup_requests enable row level security;

drop policy if exists "topup_requests_select_owner" on public.wallet_topup_requests;
create policy "topup_requests_select_owner" on public.wallet_topup_requests
  for select to authenticated
  using (
    exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
  );

drop policy if exists "topup_requests_insert_owner" on public.wallet_topup_requests;
create policy "topup_requests_insert_owner" on public.wallet_topup_requests
  for insert to authenticated
  with check (
    requested_by = (select auth.uid())
    and status = 'pending'
    and amount >= 100.00
    and exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
  );

-- 5. Wallet Transactions Ledger (read-only for restaurant owners)
create table if not exists public.wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  order_id uuid references public.orders(id) on delete set null,
  topup_request_id uuid references public.wallet_topup_requests(id) on delete set null,
  type text not null check (type in ('topup', 'commission', 'adjustment')),
  amount numeric(10,2) not null,
  balance_after numeric(10,2) not null,
  description text not null default '',
  created_at timestamptz not null default now()
);

create index if not exists idx_wallet_transactions_restaurant
  on public.wallet_transactions(restaurant_id, created_at desc);

create unique index if not exists idx_wallet_tx_unique_order_commission
  on public.wallet_transactions(order_id, type)
  where order_id is not null and type = 'commission';

grant select on public.wallet_transactions to authenticated;
alter table public.wallet_transactions enable row level security;

drop policy if exists "wallet_transactions_select_owner" on public.wallet_transactions;
create policy "wallet_transactions_select_owner" on public.wallet_transactions
  for select to authenticated
  using (
    exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
  );

-- 6. Admin helper RPCs (run from Supabase SQL Editor or service_role)
-- Usage:
--   select public.approve_topup_request('<REQUEST_UUID>');
--   select public.reject_topup_request('<REQUEST_UUID>', 'الوصل غير واضح');
create or replace function public.approve_topup_request(p_request_id uuid)
returns numeric
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.wallet_topup_requests%rowtype;
  v_owner_id uuid;
  v_new_balance numeric(10,2);
begin
  select * into v_req
  from public.wallet_topup_requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'طلب التعبئة غير موجود';
  end if;

  if v_req.status <> 'pending' then
    raise exception 'تمت معالجة هذا الطلب مسبقاً';
  end if;

  update public.restaurants
  set wallet_balance = wallet_balance + v_req.amount
  where id = v_req.restaurant_id
  returning owner_id, wallet_balance into v_owner_id, v_new_balance;

  update public.wallet_topup_requests
  set status = 'approved',
      reviewed_at = now()
  where id = p_request_id;

  insert into public.wallet_transactions (
    restaurant_id, topup_request_id, type, amount, balance_after, description
  ) values (
    v_req.restaurant_id,
    v_req.id,
    'topup',
    v_req.amount,
    v_new_balance,
    'تعبئة رصيد عبر ' || v_req.bank_name
  );

  insert into public.notifications (user_id, title, body)
  values (
    v_owner_id,
    'تم قبول طلب تعبئة الرصيد',
    'تمت إضافة ' || v_req.amount || ' د.م إلى رصيد متجرك. رصيدك الحالي: ' || v_new_balance || ' د.م.'
  );

  return v_new_balance;
end;
$$;

revoke execute on function public.approve_topup_request(uuid) from public, anon, authenticated;

create or replace function public.reject_topup_request(
  p_request_id uuid,
  p_admin_note text default 'تعذر التحقق من التحويل البنكي'
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.wallet_topup_requests%rowtype;
  v_owner_id uuid;
begin
  select * into v_req
  from public.wallet_topup_requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'طلب التعبئة غير موجود';
  end if;

  if v_req.status <> 'pending' then
    raise exception 'تمت معالجة هذا الطلب مسبقاً';
  end if;

  select owner_id into v_owner_id
  from public.restaurants
  where id = v_req.restaurant_id;

  update public.wallet_topup_requests
  set status = 'rejected',
      admin_note = coalesce(p_admin_note, ''),
      reviewed_at = now()
  where id = p_request_id;

  insert into public.notifications (user_id, title, body)
  values (
    v_owner_id,
    'تم رفض طلب تعبئة الرصيد',
    'لم يُعتمد طلب التعبئة بمبلغ ' || v_req.amount || ' د.م. السبب: ' || coalesce(nullif(p_admin_note, ''), 'يرجى التواصل مع الدعم')
  );
end;
$$;

revoke execute on function public.reject_topup_request(uuid, text) from public, anon, authenticated;

-- 7. Automatic commission deduction when an order is marked 'delivered'
create or replace function public.deduct_order_commission()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rate numeric(5,2);
  v_min_balance numeric(10,2);
  v_base numeric(10,2);
  v_commission numeric(10,2);
  v_new_balance numeric(10,2);
  v_owner_id uuid;
begin
  if new.status = 'delivered' and (old.status is distinct from 'delivered') then
    if exists (
      select 1 from public.wallet_transactions
      where order_id = new.id and type = 'commission'
    ) then
      return new;
    end if;

    select coalesce(commission_percent, 5.00), coalesce(min_active_balance, 30.00)
    into v_rate, v_min_balance
    from public.platform_settings
    where id = 1;

    v_rate := coalesce(v_rate, 5.00);
    v_min_balance := coalesce(v_min_balance, 30.00);
    v_base := greatest(0, coalesce(new.subtotal, 0) - coalesce(new.discount_amount, 0));
    v_commission := round((v_base * v_rate / 100.0)::numeric, 2);

    if v_commission > 0 then
      update public.restaurants
      set wallet_balance = greatest(0, wallet_balance - v_commission)
      where id = new.restaurant_id
      returning owner_id, wallet_balance into v_owner_id, v_new_balance;

      if v_owner_id is not null then
        insert into public.wallet_transactions (
          restaurant_id, order_id, type, amount, balance_after, description
        ) values (
          new.restaurant_id,
          new.id,
          'commission',
          -v_commission,
          v_new_balance,
          'عمولة الطلب ' || new.order_number || ' (' || v_rate || '%)'
        )
        on conflict do nothing;

        if v_new_balance <= v_min_balance then
          insert into public.notifications (user_id, title, body, order_id)
          values (
            v_owner_id,
            'تنبيه: يجب تعبئة رصيد متجرك',
            'وصل رصيد متجرك إلى ' || v_new_balance || ' د.م (الحد الأدنى ' || v_min_balance || ' د.م). تم إيقاف استقبال الطلبات الجديدة مؤقتاً حتى تعبئة الرصيد (100 د.م على الأقل).',
            new.id
          );
        end if;
      end if;
    end if;
  end if;

  return new;
end;
$$;

revoke execute on function public.deduct_order_commission() from public, anon, authenticated;

drop trigger if exists trg_orders_deduct_commission on public.orders;
create trigger trg_orders_deduct_commission
  after update of status on public.orders
  for each row execute function public.deduct_order_commission();

-- 8. Block new orders server-side when restaurant is closed OR balance <= min_active_balance (30 MAD)
drop policy if exists "orders_insert_customer" on public.orders;
create policy "orders_insert_customer" on public.orders
  for insert to authenticated
  with check (
    customer_id = (select auth.uid())
    and exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id
        and r.is_open = true
        and r.wallet_balance > coalesce(
          (select ps.min_active_balance from public.platform_settings ps where ps.id = 1),
          30.00
        )
    )
  );

-- 9. Storage bucket for bank transfer receipts
insert into storage.buckets (id, name, public)
values ('topup-receipts', 'topup-receipts', true)
on conflict (id) do nothing;

drop policy if exists "topup_receipts_public_read" on storage.objects;
create policy "topup_receipts_public_read" on storage.objects
  for select to anon, authenticated
  using (bucket_id = 'topup-receipts');

drop policy if exists "topup_receipts_auth_insert" on storage.objects;
create policy "topup_receipts_auth_insert" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'topup-receipts');

-- 10. Realtime publications
do $$ begin alter publication supabase_realtime add table public.favorites; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.wallet_topup_requests; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.wallet_transactions; exception when duplicate_object then null; end $$;


-- =====================================================================
-- FILE: supabase/upgrade_v6_admin.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v6 - Admin Web Dashboard)
-- Run this in Supabase SQL Editor AFTER upgrade_v5.sql.
-- Changes:
--   1. Adds real CIH Bank details (Account #, RIB, IBAN, SWIFT),
--      WhatsApp (+212623422858), and lowest commission rate (5.00%).
--   2. Strict server-side admin check helper: public.is_platform_admin()
--      allowing ONLY authenticated email 'dev@anahamza.com'.
--   3. RLS policies granting the admin read/update access to top-up
--      requests, wallet transactions, restaurants, and platform settings.
--   4. Authenticated admin RPCs:
--        - public.admin_approve_topup_request(p_request_id uuid)
--        - public.admin_reject_topup_request(p_request_id uuid, p_admin_note text)
--        - public.admin_adjust_restaurant_balance(p_restaurant_id uuid, p_delta numeric, p_reason text)
--      (Each RPC strictly verifies public.is_platform_admin() server-side!)
-- =====================================================================

-- 1. Extend platform_settings columns if migrating from v5
alter table public.platform_settings
  add column if not exists bank_account_number text not null default '3684002211024200';
alter table public.platform_settings
  add column if not exists bank_iban text not null default 'MA64 2303 7436 8400 2211 0242 0025';
alter table public.platform_settings
  add column if not exists bank_swift text not null default 'CIHMMAMC';

-- Apply real CIH Bank details, 5% commission (lowest in Morocco), and WhatsApp
insert into public.platform_settings (
  id,
  commission_percent,
  min_active_balance,
  min_topup_amount,
  bank_account_holder,
  bank_name,
  bank_account_number,
  bank_rib,
  bank_iban,
  bank_swift,
  support_whatsapp
) values (
  1,
  5.00,
  30.00,
  100.00,
  'MONSIEUR HAMZA SAADI',
  'CIH Bank',
  '3684002211024200',
  '230 374 3684002211024200 25',
  'MA64 2303 7436 8400 2211 0242 0025',
  'CIHMMAMC',
  '+212623422858'
)
on conflict (id) do update set
  commission_percent  = excluded.commission_percent,
  min_active_balance  = excluded.min_active_balance,
  min_topup_amount    = excluded.min_topup_amount,
  bank_account_holder = excluded.bank_account_holder,
  bank_name           = excluded.bank_name,
  bank_account_number = excluded.bank_account_number,
  bank_rib            = excluded.bank_rib,
  bank_iban           = excluded.bank_iban,
  bank_swift          = excluded.bank_swift,
  support_whatsapp    = excluded.support_whatsapp,
  updated_at          = now();

-- 2. Strict Admin Verification Function
-- IMPORTANT: In Supabase Dashboard -> Authentication -> Users, create the user
--            with email 'dev@anahamza.com' and your chosen password (and confirm email).
create or replace function public.is_platform_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select lower(coalesce(auth.jwt() ->> 'email', '')) = 'dev@anahamza.com';
$$;

grant execute on function public.is_platform_admin() to authenticated;

-- 3. Admin RLS Policies
grant update on public.platform_settings to authenticated;

drop policy if exists "platform_settings_admin_update" on public.platform_settings;
create policy "platform_settings_admin_update" on public.platform_settings
  for update to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists "topup_requests_select_owner_or_admin" on public.wallet_topup_requests;
drop policy if exists "topup_requests_select_owner" on public.wallet_topup_requests;
create policy "topup_requests_select_owner_or_admin" on public.wallet_topup_requests
  for select to authenticated
  using (
    public.is_platform_admin()
    or exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
  );

drop policy if exists "wallet_transactions_select_owner_or_admin" on public.wallet_transactions;
drop policy if exists "wallet_transactions_select_owner" on public.wallet_transactions;
create policy "wallet_transactions_select_owner_or_admin" on public.wallet_transactions
  for select to authenticated
  using (
    public.is_platform_admin()
    or exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
  );

-- 4. Secure Admin RPCs (enforced server-side by public.is_platform_admin())
create or replace function public.admin_approve_topup_request(p_request_id uuid)
returns numeric
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_platform_admin() then
    raise exception 'غير مصرح لك بتنفيذ هذا الإجراء';
  end if;
  return public.approve_topup_request(p_request_id);
end;
$$;

revoke execute on function public.admin_approve_topup_request(uuid) from public, anon;
grant execute on function public.admin_approve_topup_request(uuid) to authenticated;

create or replace function public.admin_reject_topup_request(
  p_request_id uuid,
  p_admin_note text default 'تعذر التحقق من التحويل البنكي'
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_platform_admin() then
    raise exception 'غير مصرح لك بتنفيذ هذا الإجراء';
  end if;
  perform public.reject_topup_request(p_request_id, p_admin_note);
end;
$$;

revoke execute on function public.admin_reject_topup_request(uuid, text) from public, anon;
grant execute on function public.admin_reject_topup_request(uuid, text) to authenticated;

create or replace function public.admin_adjust_restaurant_balance(
  p_restaurant_id uuid,
  p_delta numeric,
  p_reason text default 'تعديل رصيد من طرف الإدارة'
)
returns numeric
language plpgsql
security definer
set search_path = public
as $$
declare
  v_owner_id uuid;
  v_new_balance numeric(10,2);
  v_clean_reason text;
begin
  if not public.is_platform_admin() then
    raise exception 'غير مصرح لك بتنفيذ هذا الإجراء';
  end if;

  if p_delta is null or p_delta = 0 then
    raise exception 'يرجى إدخال مبلغ صحيح غير صفري';
  end if;

  v_clean_reason := coalesce(nullif(trim(p_reason), ''), 'تعديل رصيد من طرف الإدارة');

  update public.restaurants
  set wallet_balance = greatest(0, wallet_balance + p_delta)
  where id = p_restaurant_id
  returning owner_id, wallet_balance into v_owner_id, v_new_balance;

  if not found then
    raise exception 'المطعم غير موجود';
  end if;

  insert into public.wallet_transactions (
    restaurant_id, type, amount, balance_after, description
  ) values (
    p_restaurant_id,
    'adjustment',
    round(p_delta::numeric, 2),
    v_new_balance,
    v_clean_reason
  );

  insert into public.notifications (user_id, title, body)
  values (
    v_owner_id,
    'تحديث رصيد متجرك',
    case
      when p_delta > 0 then 'تمت إضافة ' || round(p_delta::numeric, 2) || ' د.م إلى رصيد متجرك (' || v_clean_reason || '). رصيدك الحالي: ' || v_new_balance || ' د.م.'
      else 'تم خصم ' || round(abs(p_delta)::numeric, 2) || ' د.م من رصيد متجرك (' || v_clean_reason || '). رصيدك الحالي: ' || v_new_balance || ' د.م.'
    end
  );

  return v_new_balance;
end;
$$;

revoke execute on function public.admin_adjust_restaurant_balance(uuid, numeric, text) from public, anon;
grant execute on function public.admin_adjust_restaurant_balance(uuid, numeric, text) to authenticated;

-- 5. Update commission trigger fallback message to 5%
create or replace function public.deduct_order_commission()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rate numeric(5,2);
  v_min_balance numeric(10,2);
  v_base numeric(10,2);
  v_commission numeric(10,2);
  v_new_balance numeric(10,2);
  v_owner_id uuid;
begin
  if new.status = 'delivered' and (old.status is distinct from 'delivered') then
    if exists (
      select 1 from public.wallet_transactions
      where order_id = new.id and type = 'commission'
    ) then
      return new;
    end if;

    select coalesce(commission_percent, 5.00), coalesce(min_active_balance, 30.00)
    into v_rate, v_min_balance
    from public.platform_settings
    where id = 1;

    v_rate := coalesce(v_rate, 5.00);
    v_min_balance := coalesce(v_min_balance, 30.00);
    v_base := greatest(0, coalesce(new.subtotal, 0) - coalesce(new.discount_amount, 0));
    v_commission := round((v_base * v_rate / 100.0)::numeric, 2);

    if v_commission > 0 then
      update public.restaurants
      set wallet_balance = greatest(0, wallet_balance - v_commission)
      where id = new.restaurant_id
      returning owner_id, wallet_balance into v_owner_id, v_new_balance;

      if v_owner_id is not null then
        insert into public.wallet_transactions (
          restaurant_id, order_id, type, amount, balance_after, description
        ) values (
          new.restaurant_id,
          new.id,
          'commission',
          -v_commission,
          v_new_balance,
          'عمولة الطلب ' || new.order_number || ' (' || v_rate || '%)'
        )
        on conflict do nothing;

        if v_new_balance <= v_min_balance then
          insert into public.notifications (user_id, title, body, order_id)
          values (
            v_owner_id,
            'تنبيه: يجب تعبئة رصيد متجرك',
            'وصل رصيد متجرك إلى ' || v_new_balance || ' د.م (الحد الأدنى ' || v_min_balance || ' د.م). تم إيقاف استقبال الطلبات الجديدة مؤقتاً حتى تعبئة الرصيد (100 د.م على الأقل).',
            new.id
          );
        end if;
      end if;
    end if;
  end if;

  return new;
end;
$$;

revoke execute on function public.deduct_order_commission() from public, anon, authenticated;


-- =====================================================================
-- FILE: supabase/upgrade_v7.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v7)
-- Changes:
--   1. 7-day free trial for restaurants (trial_ends_at)
--   2. Restaurant cancellation limit (max 5 -> auto-ban) + unban RPC
--   3. Dual delivery confirmation (Customer + Driver BOTH must confirm
--      before status becomes 'delivered' and 5% commission is deducted)
--   4. Cancellation reason tracking (orders columns + order_cancellations)
--   5. Admin RLS policies for viewing cancellations & managing reports
-- =====================================================================

-- 1. Extend platform_settings
alter table public.platform_settings
  add column if not exists free_trial_days integer not null default 7 check (free_trial_days >= 0);
alter table public.platform_settings
  add column if not exists max_restaurant_cancellations integer not null default 5 check (max_restaurant_cancellations >= 1);

-- 2. Extend restaurants (7-day trial + cancellation counter + auto-ban)
alter table public.restaurants
  add column if not exists trial_ends_at timestamptz not null default (now() + interval '7 days');
alter table public.restaurants
  add column if not exists cancel_count integer not null default 0 check (cancel_count >= 0);
alter table public.restaurants
  add column if not exists is_banned boolean not null default false;
alter table public.restaurants
  add column if not exists ban_reason text not null default '';
alter table public.restaurants
  add column if not exists banned_at timestamptz;

-- Ensure existing restaurants without an active future trial get 7 days from migration if desired
update public.restaurants
set trial_ends_at = created_at + interval '7 days'
where trial_ends_at is null;

-- Protect sensitive restaurant columns from direct client tampering
create or replace function public.protect_restaurant_wallet_balance()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if current_user = 'authenticated' and not public.is_platform_admin() then
    new.wallet_balance := old.wallet_balance;
    new.trial_ends_at  := old.trial_ends_at;
    new.cancel_count   := old.cancel_count;
    new.is_banned      := old.is_banned;
    new.ban_reason     := old.ban_reason;
    new.banned_at      := old.banned_at;
  end if;
  return new;
end;
$$;

-- 3. Extend orders (dual confirmation + cancellation reason)
alter table public.orders
  add column if not exists customer_confirmed_delivery boolean not null default false;
alter table public.orders
  add column if not exists driver_confirmed_delivery boolean not null default false;
alter table public.orders
  add column if not exists customer_confirmed_at timestamptz;
alter table public.orders
  add column if not exists driver_confirmed_at timestamptz;
alter table public.orders
  add column if not exists cancelled_by_role text;
alter table public.orders
  add column if not exists cancelled_by_id uuid references public.profiles(id) on delete set null;
alter table public.orders
  add column if not exists cancellation_reason text not null default '';
alter table public.orders
  add column if not exists cancelled_at timestamptz;

-- 4. Order Cancellations Audit Table
create table if not exists public.order_cancellations (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  order_number text not null default '',
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  cancelled_by_id uuid references public.profiles(id) on delete set null,
  cancelled_by_role text not null check (cancelled_by_role in ('customer', 'driver', 'restaurant', 'admin')),
  reason text not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_order_cancellations_created_at
  on public.order_cancellations(created_at desc);
create index if not exists idx_order_cancellations_restaurant_id
  on public.order_cancellations(restaurant_id, created_at desc);

grant select on public.order_cancellations to authenticated;
alter table public.order_cancellations enable row level security;

drop policy if exists "order_cancellations_select_admin_or_party" on public.order_cancellations;
create policy "order_cancellations_select_admin_or_party" on public.order_cancellations
  for select to authenticated
  using (
    public.is_platform_admin()
    or cancelled_by_id = (select auth.uid())
    or exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
    or exists (
      select 1 from public.orders o
      where o.id = order_id
        and (o.customer_id = (select auth.uid()) or o.driver_id = (select auth.uid()))
    )
  );

-- 5. Update orders_insert_customer RLS policy (open + NOT banned + (in 7-day trial OR balance > 30 MAD))
drop policy if exists "orders_insert_customer" on public.orders;
create policy "orders_insert_customer" on public.orders
  for insert to authenticated
  with check (
    customer_id = (select auth.uid())
    and exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id
        and r.is_open = true
        and r.is_banned = false
        and (
          r.trial_ends_at > now()
          or r.wallet_balance > coalesce(
            (select ps.min_active_balance from public.platform_settings ps where ps.id = 1),
            30.00
          )
        )
    )
  );

-- 6. Dual Delivery Confirmation RPC (Customer + Driver BOTH must confirm)
create or replace function public.confirm_order_delivery(
  p_order_id uuid,
  p_role text
)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_order public.orders%rowtype;
  v_uid uuid := auth.uid();
  v_cust_conf boolean;
  v_drv_conf boolean;
begin
  if v_uid is null then
    raise exception 'يرجى تسجيل الدخول أولاً';
  end if;

  select * into v_order
  from public.orders
  where id = p_order_id
  for update;

  if not found then
    raise exception 'الطلب غير موجود';
  end if;

  if v_order.status = 'cancelled' then
    raise exception 'هذا الطلب ملغى ولا يمكن تأكيد تسليمه';
  end if;

  if v_order.status = 'delivered' then
    return v_order;
  end if;

  if p_role = 'customer' then
    if v_order.customer_id <> v_uid then
      raise exception 'غير مصرح لك بتأكيد استلام هذا الطلب';
    end if;
    update public.orders
    set customer_confirmed_delivery = true,
        customer_confirmed_at = coalesce(customer_confirmed_at, now())
    where id = p_order_id
    returning * into v_order;
  elsif p_role = 'driver' then
    if v_order.driver_id is distinct from v_uid then
      raise exception 'غير مصرح لك بتأكيد تسليم هذا الطلب';
    end if;
    update public.orders
    set driver_confirmed_delivery = true,
        driver_confirmed_at = coalesce(driver_confirmed_at, now())
    where id = p_order_id
    returning * into v_order;
  else
    raise exception 'دور غير صالح لتأكيد التسليم';
  end if;

  v_cust_conf := coalesce(v_order.customer_confirmed_delivery, false);
  v_drv_conf  := coalesce(v_order.driver_confirmed_delivery, false);

  -- Only finalize delivery & deduct commission when BOTH sides confirm!
  if v_cust_conf and v_drv_conf then
    update public.orders
    set status = 'delivered',
        confirmed_by_role = p_role::public.user_role,
        confirmed_at = now()
    where id = p_order_id
    returning * into v_order;

    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.customer_id,
      'اكتمل تسليم الطلب ' || v_order.order_number,
      'تم تأكيد التسليم من الطرفين (الزبون وعامل التوصيل). بالصحة والعافية!',
      v_order.id
    );

    if v_order.driver_id is not null then
      insert into public.notifications (user_id, title, body, order_id)
      values (
        v_order.driver_id,
        'اكتمل تسليم الطلب ' || v_order.order_number,
        'تم تأكيد التسليم من الطرفين بنجاح. أحسنت!',
        v_order.id
      );
    end if;
  elsif v_cust_conf and not v_drv_conf and v_order.driver_id is not null then
    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.driver_id,
      'أكد الزبون استلام الطلب ' || v_order.order_number,
      'يرجى الضغط على "تم التسليم" لإغلاق الطلب نهائياً.',
      v_order.id
    );
  elsif v_drv_conf and not v_cust_conf then
    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.customer_id,
      'أكد عامل التوصيل تسليم الطلب ' || v_order.order_number,
      'يرجى تأكيد استلامك للطلبية لإغلاق الطلب نهائياً.',
      v_order.id
    );
  end if;

  return v_order;
end;
$$;

revoke execute on function public.confirm_order_delivery(uuid, text) from public, anon;
grant execute on function public.confirm_order_delivery(uuid, text) to authenticated;

-- 7. Cancel Order with Reason RPC (tracks restaurant 5-cancel limit & auto-ban)
create or replace function public.cancel_order_with_reason(
  p_order_id uuid,
  p_role text,
  p_reason text
)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_order public.orders%rowtype;
  v_uid uuid := auth.uid();
  v_clean_reason text := trim(coalesce(p_reason, ''));
  v_owner_id uuid;
  v_max_cancels integer := 5;
  v_cancel_count integer := 0;
begin
  if v_uid is null then
    raise exception 'يرجى تسجيل الدخول أولاً';
  end if;

  if v_clean_reason = '' then
    raise exception 'يرجى تحديد سبب الإلغاء';
  end if;

  select * into v_order
  from public.orders
  where id = p_order_id
  for update;

  if not found then
    raise exception 'الطلب غير موجود';
  end if;

  if v_order.status in ('delivered', 'cancelled') then
    raise exception 'لا يمكن إلغاء طلب مكتمل أو ملغى مسبقاً';
  end if;

  select owner_id into v_owner_id
  from public.restaurants
  where id = v_order.restaurant_id;

  if p_role = 'restaurant' then
    if v_owner_id is distinct from v_uid then
      raise exception 'غير مصرح لك بإلغاء هذا الطلب';
    end if;
  elsif p_role = 'customer' then
    if v_order.customer_id <> v_uid then
      raise exception 'غير مصرح لك بإلغاء هذا الطلب';
    end if;
  elsif p_role = 'driver' then
    if v_order.driver_id is distinct from v_uid then
      raise exception 'غير مصرح لك بإلغاء هذا الطلب';
    end if;
  else
    raise exception 'دور غير صالح للإلغاء';
  end if;

  update public.orders
  set status = 'cancelled',
      cancelled_by_role = p_role,
      cancelled_by_id = v_uid,
      cancellation_reason = v_clean_reason,
      cancelled_at = now()
  where id = p_order_id
  returning * into v_order;

  insert into public.order_cancellations (
    order_id, order_number, restaurant_id, cancelled_by_id, cancelled_by_role, reason
  ) values (
    v_order.id, v_order.order_number, v_order.restaurant_id, v_uid, p_role, v_clean_reason
  );

  -- Enforce restaurant cancellation limit (max 5 -> automatic ban)
  if p_role = 'restaurant' then
    select coalesce(max_restaurant_cancellations, 5)
    into v_max_cancels
    from public.platform_settings
    where id = 1;
    v_max_cancels := coalesce(v_max_cancels, 5);

    update public.restaurants
    set cancel_count = cancel_count + 1
    where id = v_order.restaurant_id
    returning cancel_count into v_cancel_count;

    if v_cancel_count >= v_max_cancels then
      update public.restaurants
      set is_banned = true,
          is_open = false,
          banned_at = now(),
          ban_reason = 'تم حظر الحساب تلقائياً لتجاوز الحد الأقصى لإلغاء الطلبات (' || v_max_cancels || ' طلبات).'
      where id = v_order.restaurant_id;

      if v_owner_id is not null then
        insert into public.notifications (user_id, title, body, order_id)
        values (
          v_owner_id,
          'تم حظر حساب متجرك',
          'تم حظر حساب متجرك تلقائياً بعد إلغاء ' || v_cancel_count || ' طلبات. يرجى التواصل مع الدعم عبر واتساب (+212623422858) لمراجعة الحساب.',
          v_order.id
        );
      end if;
    elsif v_owner_id is not null then
      insert into public.notifications (user_id, title, body, order_id)
      values (
        v_owner_id,
        'تحذير بشأن إلغاء الطلبات (' || v_cancel_count || '/' || v_max_cancels || ')',
        'لقد ألغيت ' || v_cancel_count || ' من أصل ' || v_max_cancels || ' طلبات مسموح بها. عند بلوغ ' || v_max_cancels || ' إلغاءات سيتم حظر حساب متجرك تلقائياً.',
        v_order.id
      );
    end if;

    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.customer_id,
      'تم إلغاء الطلب ' || v_order.order_number,
      'ألغى المطعم طلبك. السبب: ' || v_clean_reason,
      v_order.id
    );
  elsif p_role = 'customer' and v_owner_id is not null then
    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_owner_id,
      'ألغى الزبون الطلب ' || v_order.order_number,
      'السبب: ' || v_clean_reason,
      v_order.id
    );
  elsif p_role = 'driver' then
    if v_owner_id is not null then
      insert into public.notifications (user_id, title, body, order_id)
      values (
        v_owner_id,
        'ألغى السائق الطلب ' || v_order.order_number,
        'السبب: ' || v_clean_reason,
        v_order.id
      );
    end if;
    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.customer_id,
      'إلغاء التوصيل للطلب ' || v_order.order_number,
      'ألغى عامل التوصيل الطلب. السبب: ' || v_clean_reason,
      v_order.id
    );
  end if;

  return v_order;
end;
$$;

revoke execute on function public.cancel_order_with_reason(uuid, text, text) from public, anon;
grant execute on function public.cancel_order_with_reason(uuid, text, text) to authenticated;

-- 8. Admin RPC to Ban / Unban a restaurant (and optionally reset cancel_count)
create or replace function public.admin_set_restaurant_ban(
  p_restaurant_id uuid,
  p_banned boolean,
  p_reason text default '',
  p_reset_cancels boolean default false
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_owner_id uuid;
begin
  if not public.is_platform_admin() then
    raise exception 'غير مصرح لك بتنفيذ هذا الإجراء';
  end if;

  update public.restaurants
  set is_banned    = p_banned,
      is_open      = case when p_banned then false else is_open end,
      ban_reason   = case when p_banned then coalesce(nullif(trim(p_reason), ''), 'محظور من طرف الإدارة') else '' end,
      banned_at    = case when p_banned then now() else null end,
      cancel_count = case when p_reset_cancels then 0 else cancel_count end
  where id = p_restaurant_id
  returning owner_id into v_owner_id;

  if v_owner_id is not null then
    insert into public.notifications (user_id, title, body)
    values (
      v_owner_id,
      case when p_banned then 'تم حظر حساب متجرك' else 'تم فك الحظر عن متجرك' end,
      case
        when p_banned then 'تم حظر حساب متجرك. السبب: ' || coalesce(nullif(trim(p_reason), ''), 'مخالفة شروط الاستخدام')
        else 'تم رفع الحظر عن متجرك. يمكنك الآن العودة للعمل واستقبال الطلبات.'
      end
    );
  end if;
end;
$$;

revoke execute on function public.admin_set_restaurant_ban(uuid, boolean, text, boolean) from public, anon;
grant execute on function public.admin_set_restaurant_ban(uuid, boolean, text, boolean) to authenticated;

-- 9. Admin RLS access to reports and orders
grant update on public.reports to authenticated;

drop policy if exists "reports_select_own_or_admin" on public.reports;
drop policy if exists "reports_select_own" on public.reports;
create policy "reports_select_own_or_admin" on public.reports
  for select to authenticated
  using (public.is_platform_admin() or reporter_id = (select auth.uid()));

drop policy if exists "reports_admin_update" on public.reports;
create policy "reports_admin_update" on public.reports
  for update to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists "orders_select_participant_or_available" on public.orders;
create policy "orders_select_participant_or_available" on public.orders
  for select to authenticated
  using (
    public.is_platform_admin()
    or customer_id = (select auth.uid())
    or driver_id = (select auth.uid())
    or exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
    or (
      driver_id is null
      and status in ('pending', 'confirmed', 'preparing', 'ready_for_pickup')
    )
  );

-- Realtime for cancellations
do $$ begin alter publication supabase_realtime add table public.order_cancellations; exception when duplicate_object then null; end $$;


-- =====================================================================
-- FILE: supabase/upgrade_v8.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v8)
-- Changes:
--   1. Add business_type column to public.restaurants (restaurant, snack,
--      cafe, bakery, pizzeria, grill, tacos, sushi, seafood, etc.)
--   2. Atomic claim_order_as_driver RPC with row-level lock (FOR UPDATE)
--      so once ONE driver claims an order, NO other driver can see, claim,
--      or interact with it.
--   3. Strict RLS on public.orders ensuring only the assigned driver
--      (plus customer, restaurant owner, and admin) can view/update it.
--   4. Ensure profiles update works reliably for saving user address.
-- =====================================================================

-- 1. Business type on restaurants
alter table public.restaurants
  add column if not exists business_type text not null default 'مطعم (Restaurant)';

-- 2. Atomic driver order claim RPC (prevents race conditions between drivers)
create or replace function public.claim_order_as_driver(p_order_id uuid)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders%rowtype;
  v_next_status public.order_status;
  v_owner_id uuid;
  v_driver_name text;
begin
  if v_uid is null then
    raise exception 'يرجى تسجيل الدخول أولاً';
  end if;

  -- Lock the order row so two drivers cannot claim it simultaneously
  select * into v_order
  from public.orders
  where id = p_order_id
  for update;

  if not found then
    raise exception 'الطلب غير موجود';
  end if;

  if v_order.driver_id is not null then
    raise exception 'تم قبول هذا الطلب من طرف عامل توصيل آخر بالفعل.';
  end if;

  if v_order.status = 'pending' then
    raise exception 'يرجى انتظار موافقة المطعم على الطلب قبل قبوله.';
  end if;

  if v_order.status in ('cancelled', 'delivered') then
    raise exception 'هذا الطلب مكتمل أو ملغى ولا يمكن قبوله.';
  end if;

  v_next_status := case
    when v_order.status = 'ready_for_pickup' then 'on_the_way'::public.order_status
    else 'assigned'::public.order_status
  end;

  update public.orders
  set driver_id = v_uid,
      status = v_next_status
  where id = p_order_id
    and driver_id is null
  returning * into v_order;

  select full_name into v_driver_name from public.profiles where id = v_uid;
  select owner_id into v_owner_id from public.restaurants where id = v_order.restaurant_id;

  insert into public.notifications (user_id, title, body, order_id)
  values (
    v_order.customer_id,
    'تم تعيين عامل توصيل للطلب ' || v_order.order_number,
    'المندوب ' || coalesce(nullif(v_driver_name, ''), 'عامل التوصيل') || ' استلم طلبك وهو يتعامل معه الآن.',
    v_order.id
  );

  if v_owner_id is not null then
    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_owner_id,
      'تم قبول التوصيل للطلب ' || v_order.order_number,
      'المندوب ' || coalesce(nullif(v_driver_name, ''), 'عامل التوصيل') || ' في طريقه لاستلام الطلب.',
      v_order.id
    );
  end if;

  return v_order;
end;
$$;

revoke execute on function public.claim_order_as_driver(uuid) from public, anon;
grant execute on function public.claim_order_as_driver(uuid) to authenticated;

-- 3. Strict RLS policies on orders (exclusivity for assigned driver)
drop policy if exists "orders_select_participant_or_available" on public.orders;
create policy "orders_select_participant_or_available" on public.orders
  for select to authenticated
  using (
    public.is_platform_admin()
    or customer_id = (select auth.uid())
    or driver_id = (select auth.uid())
    or exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
    or (
      driver_id is null
      and status in ('pending', 'confirmed', 'preparing', 'ready_for_pickup')
    )
  );

drop policy if exists "orders_update_participants" on public.orders;
create policy "orders_update_participants" on public.orders
  for update to authenticated
  using (
    public.is_platform_admin()
    or customer_id = (select auth.uid())
    or driver_id = (select auth.uid())
    or exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
  )
  with check (
    public.is_platform_admin()
    or customer_id = (select auth.uid())
    or driver_id = (select auth.uid())
    or exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
  );

-- 4. Ensure authenticated users can always update their own profile address
grant select, update on public.profiles to authenticated;
drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));


-- =====================================================================
-- FILE: supabase/upgrade_v9_security.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v9 - Security & Delivery OTP)
-- Changes:
--   1. Delivery OTP (4 digits) + 24h auto-confirm timeout + customer dispute
--      (fixes the commission loophole when customers forget to tap Confirm)
--   2. Column-level REVOKE UPDATE on sensitive restaurant columns
--      (wallet_balance, trial_ends_at, cancel_count, is_banned, ban_reason, banned_at)
--      in addition to the BEFORE UPDATE trigger
--   3. BEFORE INSERT trigger on public.orders blocking orders for closed,
--      banned, or expired/low-balance stores at the database layer
--   4. Rolling 30-day cancellation window for restaurants (instead of lifetime)
-- =====================================================================

-- 1. Delivery OTP, auto-confirmation & dispute columns on orders
alter table public.orders
  add column if not exists delivery_otp text not null default lpad(floor(random() * 9000 + 1000)::text, 4, '0');
alter table public.orders
  add column if not exists driver_marked_delivered_at timestamptz;
alter table public.orders
  add column if not exists auto_confirm_at timestamptz;
alter table public.orders
  add column if not exists is_disputed boolean not null default false;
alter table public.orders
  add column if not exists dispute_reason text not null default '';
alter table public.orders
  add column if not exists disputed_at timestamptz;

-- 2. Column-level protection on public.restaurants (defense in depth alongside trigger)
revoke update on public.restaurants from anon, authenticated;
grant update (
  name,
  description,
  phone,
  address,
  latitude,
  longitude,
  image_url,
  cover_url,
  search_keywords,
  is_open,
  delivery_fee,
  avg_prep_minutes,
  business_type,
  updated_at
) on public.restaurants to authenticated;

-- 3. Strengthen BEFORE INSERT trigger on public.orders to guarantee unavailable stores
--    cannot receive orders regardless of client UI or API path.
create or replace function public.enforce_restaurant_available_on_order()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rest public.restaurants%rowtype;
  v_min_balance numeric(10,2) := 30.00;
begin
  select * into v_rest from public.restaurants where id = new.restaurant_id;
  if not found then
    raise exception 'عذراً، هذا المتجر غير متاح حالياً، من فضلك جرّب مطعماً آخر.';
  end if;

  if not v_rest.is_open then
    raise exception 'عذراً، هذا المطعم مغلق حالياً ولا يستقبل الطلبات.';
  end if;

  select coalesce(min_active_balance, 30.00) into v_min_balance
  from public.platform_settings where id = 1;
  v_min_balance := coalesce(v_min_balance, 30.00);

  if v_rest.is_banned or (
    coalesce(v_rest.trial_ends_at, now() - interval '1 day') <= now()
    and v_rest.wallet_balance <= v_min_balance
  ) then
    raise exception 'عذراً، هذا المتجر غير متاح حالياً، من فضلك جرّب مطعماً آخر.';
  end if;

  if new.delivery_otp is null or trim(new.delivery_otp) = '' then
    new.delivery_otp := lpad(floor(random() * 9000 + 1000)::text, 4, '0');
  end if;

  return new;
end;
$$;

revoke execute on function public.enforce_restaurant_available_on_order() from public, anon, authenticated;

drop trigger if exists trg_orders_enforce_store_available on public.orders;
create trigger trg_orders_enforce_store_available
  before insert on public.orders
  for each row execute function public.enforce_restaurant_available_on_order();

-- 4. Delivery OTP verification RPC (instant completion + commission deduction)
create or replace function public.verify_delivery_otp(
  p_order_id uuid,
  p_otp text
)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders%rowtype;
begin
  if v_uid is null then
    raise exception 'يرجى تسجيل الدخول أولاً';
  end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'الطلب غير موجود';
  end if;

  if v_order.driver_id is distinct from v_uid then
    raise exception 'غير مصرح لك بتأكيد تسليم هذا الطلب';
  end if;

  if v_order.status in ('cancelled', 'delivered') then
    return v_order;
  end if;

  if trim(coalesce(p_otp, '')) <> trim(coalesce(v_order.delivery_otp, '')) then
    raise exception 'رمز التسليم (OTP) غير صحيح. اطلب الرمز المكون من 4 أرقام من الزبون.';
  end if;

  update public.orders
  set customer_confirmed_delivery = true,
      driver_confirmed_delivery = true,
      customer_confirmed_at = coalesce(customer_confirmed_at, now()),
      driver_confirmed_at = coalesce(driver_confirmed_at, now()),
      driver_marked_delivered_at = coalesce(driver_marked_delivered_at, now()),
      auto_confirm_at = null,
      is_disputed = false,
      status = 'delivered',
      confirmed_by_role = 'driver'::public.user_role,
      confirmed_at = now()
  where id = p_order_id
  returning * into v_order;

  insert into public.notifications (user_id, title, body, order_id)
  values (
    v_order.customer_id,
    'تم تسليم الطلب ' || v_order.order_number,
    'تم التحقق من رمز التسليم (OTP) وإغلاق الطلب بنجاح. بالصحة والعافية!',
    v_order.id
  );

  return v_order;
end;
$$;

revoke execute on function public.verify_delivery_otp(uuid, text) from public, anon;
grant execute on function public.verify_delivery_otp(uuid, text) to authenticated;

-- 5. Update confirm_order_delivery so driver confirmation without OTP starts 24h auto-confirm timer
create or replace function public.confirm_order_delivery(
  p_order_id uuid,
  p_role text
)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_order public.orders%rowtype;
  v_uid uuid := auth.uid();
  v_cust_conf boolean;
  v_drv_conf boolean;
begin
  if v_uid is null then
    raise exception 'يرجى تسجيل الدخول أولاً';
  end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'الطلب غير موجود';
  end if;

  if v_order.status = 'cancelled' then
    raise exception 'هذا الطلب ملغى ولا يمكن تأكيد تسليمه';
  end if;

  if v_order.status = 'delivered' then
    return v_order;
  end if;

  if p_role = 'customer' then
    if v_order.customer_id <> v_uid then
      raise exception 'غير مصرح لك بتأكيد استلام هذا الطلب';
    end if;
    update public.orders
    set customer_confirmed_delivery = true,
        customer_confirmed_at = coalesce(customer_confirmed_at, now()),
        is_disputed = false,
        auto_confirm_at = null
    where id = p_order_id
    returning * into v_order;
  elsif p_role = 'driver' then
    if v_order.driver_id is distinct from v_uid then
      raise exception 'غير مصرح لك بتأكيد تسليم هذا الطلب';
    end if;
    update public.orders
    set driver_confirmed_delivery = true,
        driver_confirmed_at = coalesce(driver_confirmed_at, now()),
        driver_marked_delivered_at = coalesce(driver_marked_delivered_at, now()),
        auto_confirm_at = case
          when customer_confirmed_delivery then null
          else coalesce(auto_confirm_at, now() + interval '24 hours')
        end
    where id = p_order_id
    returning * into v_order;
  else
    raise exception 'دور غير صالح لتأكيد التسليم';
  end if;

  v_cust_conf := coalesce(v_order.customer_confirmed_delivery, false);
  v_drv_conf  := coalesce(v_order.driver_confirmed_delivery, false);

  if v_cust_conf and v_drv_conf then
    update public.orders
    set status = 'delivered',
        auto_confirm_at = null,
        confirmed_by_role = p_role::public.user_role,
        confirmed_at = now()
    where id = p_order_id
    returning * into v_order;

    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.customer_id,
      'اكتمل تسليم الطلب ' || v_order.order_number,
      'تم تأكيد التسليم من الطرفين بنجاح. بالصحة والعافية!',
      v_order.id
    );
  elsif v_drv_conf and not v_cust_conf then
    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.customer_id,
      'أكد السائق تسليم الطلب ' || v_order.order_number,
      'إذا لم تستلم طلبك يمكنك الاعتراض خلال 24 ساعة، وإلا سيُؤكد التسليم تلقائياً.',
      v_order.id
    );
  elsif v_cust_conf and not v_drv_conf and v_order.driver_id is not null then
    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.driver_id,
      'أكد الزبون استلام الطلب ' || v_order.order_number,
      'يرجى تأكيد التسليم لإغلاق الطلب نهائياً.',
      v_order.id
    );
  end if;

  return v_order;
end;
$$;

revoke execute on function public.confirm_order_delivery(uuid, text) from public, anon;
grant execute on function public.confirm_order_delivery(uuid, text) to authenticated;

-- 6. Customer dispute RPC (pauses 24h auto-confirm)
create or replace function public.dispute_order_delivery(
  p_order_id uuid,
  p_reason text
)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders%rowtype;
  v_clean text := trim(coalesce(p_reason, ''));
begin
  if v_uid is null then
    raise exception 'يرجى تسجيل الدخول أولاً';
  end if;
  if v_clean = '' then
    raise exception 'يرجى كتابة سبب الاعتراض';
  end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'الطلب غير موجود';
  end if;
  if v_order.customer_id <> v_uid then
    raise exception 'غير مصرح لك بالاعتراض على هذا الطلب';
  end if;
  if v_order.status in ('delivered', 'cancelled') then
    raise exception 'لا يمكن الاعتراض على طلب مكتمل أو ملغى';
  end if;

  update public.orders
  set is_disputed = true,
      dispute_reason = v_clean,
      disputed_at = now(),
      auto_confirm_at = null
  where id = p_order_id
  returning * into v_order;

  insert into public.reports (
    reporter_id, reporter_role, category, subject, description
  ) values (
    v_uid,
    'customer',
    'نزاع تسليم',
    'اعتراض على تسليم الطلب ' || v_order.order_number,
    v_clean
  );

  return v_order;
end;
$$;

revoke execute on function public.dispute_order_delivery(uuid, text) from public, anon;
grant execute on function public.dispute_order_delivery(uuid, text) to authenticated;

-- 7. Auto-confirm expired deliveries (run via cron/admin when 24h elapses without dispute)
create or replace function public.auto_confirm_expired_deliveries()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_count integer := 0;
begin
  with updated as (
    update public.orders
    set status = 'delivered',
        customer_confirmed_delivery = true,
        confirmed_by_role = 'driver'::public.user_role,
        confirmed_at = now(),
        auto_confirm_at = null
    where driver_confirmed_delivery = true
      and is_disputed = false
      and status not in ('delivered', 'cancelled')
      and auto_confirm_at is not null
      and auto_confirm_at <= now()
    returning id
  )
  select count(*) into v_count from updated;

  return v_count;
end;
$$;

revoke execute on function public.auto_confirm_expired_deliveries() from public, anon, authenticated;

-- 8. Rolling 30-day restaurant cancellation limit (replaces lifetime counter)
create or replace function public.cancel_order_with_reason(
  p_order_id uuid,
  p_role text,
  p_reason text
)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_order public.orders%rowtype;
  v_uid uuid := auth.uid();
  v_clean_reason text := trim(coalesce(p_reason, ''));
  v_owner_id uuid;
  v_max_cancels integer := 5;
  v_cancel_count_30d integer := 0;
begin
  if v_uid is null then
    raise exception 'يرجى تسجيل الدخول أولاً';
  end if;
  if v_clean_reason = '' then
    raise exception 'يرجى تحديد سبب الإلغاء';
  end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'الطلب غير موجود';
  end if;
  if v_order.status in ('delivered', 'cancelled') then
    raise exception 'لا يمكن إلغاء طلب مكتمل أو ملغى مسبقاً';
  end if;

  select owner_id into v_owner_id from public.restaurants where id = v_order.restaurant_id;

  if p_role = 'restaurant' then
    if v_owner_id is distinct from v_uid then
      raise exception 'غير مصرح لك بإلغاء هذا الطلب';
    end if;
  elsif p_role = 'customer' then
    if v_order.customer_id <> v_uid then
      raise exception 'غير مصرح لك بإلغاء هذا الطلب';
    end if;
  elsif p_role = 'driver' then
    if v_order.driver_id is distinct from v_uid then
      raise exception 'غير مصرح لك بإلغاء هذا الطلب';
    end if;
  else
    raise exception 'دور غير صالح للإلغاء';
  end if;

  update public.orders
  set status = 'cancelled',
      cancelled_by_role = p_role,
      cancelled_by_id = v_uid,
      cancellation_reason = v_clean_reason,
      cancelled_at = now(),
      auto_confirm_at = null
  where id = p_order_id
  returning * into v_order;

  insert into public.order_cancellations (
    order_id, order_number, restaurant_id, cancelled_by_id, cancelled_by_role, reason
  ) values (
    v_order.id, v_order.order_number, v_order.restaurant_id, v_uid, p_role, v_clean_reason
  );

  if p_role = 'restaurant' then
    select coalesce(max_restaurant_cancellations, 5) into v_max_cancels
    from public.platform_settings where id = 1;
    v_max_cancels := coalesce(v_max_cancels, 5);

    -- Count ONLY cancellations within the rolling last 30 days
    select count(*) into v_cancel_count_30d
    from public.order_cancellations
    where restaurant_id = v_order.restaurant_id
      and cancelled_by_role = 'restaurant'
      and created_at >= now() - interval '30 days';

    update public.restaurants
    set cancel_count = v_cancel_count_30d
    where id = v_order.restaurant_id;

    if v_cancel_count_30d >= v_max_cancels then
      update public.restaurants
      set is_banned = true,
          is_open = false,
          banned_at = now(),
          ban_reason = 'تم حظر الحساب تلقائياً لتجاوز حد الإلغاءات خلال آخر 30 يوماً (' || v_max_cancels || ' طلبات).'
      where id = v_order.restaurant_id;

      if v_owner_id is not null then
        insert into public.notifications (user_id, title, body, order_id)
        values (
          v_owner_id,
          'تم حظر حساب متجرك',
          'تم حظر حساب متجرك لتجاوز ' || v_cancel_count_30d || ' إلغاءات خلال آخر 30 يوماً. يرجى التواصل مع الدعم (+212623422858).',
          v_order.id
        );
      end if;
    elsif v_owner_id is not null then
      insert into public.notifications (user_id, title, body, order_id)
      values (
        v_owner_id,
        'تحذير إلغاءات آخر 30 يوماً (' || v_cancel_count_30d || '/' || v_max_cancels || ')',
        'بلغت إلغاءاتك ' || v_cancel_count_30d || ' من أصل ' || v_max_cancels || ' مسموح بها خلال 30 يوماً.',
        v_order.id
      );
    end if;

    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.customer_id,
      'تم إلغاء الطلب ' || v_order.order_number,
      'ألغى المطعم طلبك. السبب: ' || v_clean_reason,
      v_order.id
    );
  elsif p_role = 'customer' and v_owner_id is not null then
    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_owner_id,
      'ألغى الزبون الطلب ' || v_order.order_number,
      'السبب: ' || v_clean_reason,
      v_order.id
    );
  elsif p_role = 'driver' then
    if v_owner_id is not null then
      insert into public.notifications (user_id, title, body, order_id)
      values (
        v_owner_id,
        'ألغى السائق الطلب ' || v_order.order_number,
        'السبب: ' || v_clean_reason,
        v_order.id
      );
    end if;
    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.customer_id,
      'إلغاء التوصيل للطلب ' || v_order.order_number,
      'ألغى عامل التوصيل الطلب. السبب: ' || v_clean_reason,
      v_order.id
    );
  end if;

  return v_order;
end;
$$;

revoke execute on function public.cancel_order_with_reason(uuid, text, text) from public, anon;
grant execute on function public.cancel_order_with_reason(uuid, text, text) to authenticated;


-- =====================================================================
-- FILE: supabase/upgrade_v10_pro_ramadan.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v10 - PRO, Referrals & Ramadan)
-- Changes:
--   1. Ramadan Mode settings (enabled, start/end dates) & pre-order slots
--   2. Referral system ("دعوة صديق") rewarding 25 MAD ONLY after the
--      invited store completes its FIRST delivered order (NOT signup/download)
--   3. Referral code auto-generation on public.profiles
--   4. Admin read policies for referrals
-- =====================================================================

-- 1. Extend platform_settings for Ramadan Mode & Referral Reward
alter table public.platform_settings
  add column if not exists ramadan_mode_enabled boolean not null default true;
alter table public.platform_settings
  add column if not exists ramadan_start_date timestamptz default now();
alter table public.platform_settings
  add column if not exists ramadan_end_date timestamptz default (now() + interval '45 days');
alter table public.platform_settings
  add column if not exists referral_reward_amount numeric(10,2) not null default 25.00 check (referral_reward_amount >= 0);

-- 2. Extend profiles with unique referral_code and earned referral_credit
alter table public.profiles
  add column if not exists referral_code text unique;
alter table public.profiles
  add column if not exists referral_credit numeric(10,2) not null default 0.00;

update public.profiles
set referral_code = 'YE-' || upper(substr(replace(id::text, '-', ''), 1, 6))
where referral_code is null or trim(referral_code) = '';

create or replace function public.ensure_profile_referral_code()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.referral_code is null or trim(new.referral_code) = '' then
    new.referral_code := 'YE-' || upper(substr(replace(new.id::text, '-', ''), 1, 6));
  end if;
  return new;
end;
$$;

drop trigger if exists trg_profiles_referral_code on public.profiles;
create trigger trg_profiles_referral_code
  before insert on public.profiles
  for each row execute function public.ensure_profile_referral_code();

-- 3. Extend restaurants with referral metadata
alter table public.restaurants
  add column if not exists referred_by_code text;
alter table public.restaurants
  add column if not exists referred_by_user_id uuid references public.profiles(id) on delete set null;
alter table public.restaurants
  add column if not exists referral_reward_paid boolean not null default false;

-- 4. Extend orders with Ramadan pre-order info
alter table public.orders
  add column if not exists is_ramadan_preorder boolean not null default false;
alter table public.orders
  add column if not exists preorder_slot text not null default '';

-- 5. Referrals audit table
create table if not exists public.referrals (
  id uuid primary key default gen_random_uuid(),
  referrer_id uuid not null references public.profiles(id) on delete cascade,
  referred_restaurant_id uuid not null unique references public.restaurants(id) on delete cascade,
  referral_code text not null,
  status text not null default 'pending' check (status in ('pending', 'rewarded')),
  reward_amount numeric(10,2) not null default 25.00,
  first_order_id uuid references public.orders(id) on delete set null,
  rewarded_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists idx_referrals_referrer on public.referrals(referrer_id, created_at desc);

grant select on public.referrals to authenticated;
alter table public.referrals enable row level security;

drop policy if exists "referrals_select_own_or_admin" on public.referrals;
create policy "referrals_select_own_or_admin" on public.referrals
  for select to authenticated
  using (
    public.is_platform_admin()
    or referrer_id = (select auth.uid())
  );

-- 6. Link a restaurant to its referrer code securely (called on restaurant signup)
create or replace function public.register_restaurant_referral(
  p_restaurant_id uuid,
  p_referral_code text
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_clean_code text := upper(trim(coalesce(p_referral_code, '')));
  v_referrer_id uuid;
  v_rest public.restaurants%rowtype;
  v_reward numeric(10,2) := 25.00;
begin
  if v_uid is null or v_clean_code = '' then
    return false;
  end if;

  select * into v_rest from public.restaurants where id = p_restaurant_id for update;
  if not found or v_rest.owner_id <> v_uid then
    return false;
  end if;
  if v_rest.referred_by_user_id is not null then
    return false;
  end if;

  select id into v_referrer_id from public.profiles where upper(referral_code) = v_clean_code;
  if v_referrer_id is null or v_referrer_id = v_uid then
    return false;
  end if;

  select coalesce(referral_reward_amount, 25.00) into v_reward
  from public.platform_settings where id = 1;
  v_reward := coalesce(v_reward, 25.00);

  update public.restaurants
  set referred_by_code = v_clean_code,
      referred_by_user_id = v_referrer_id
  where id = p_restaurant_id;

  insert into public.referrals (
    referrer_id, referred_restaurant_id, referral_code, status, reward_amount
  ) values (
    v_referrer_id, p_restaurant_id, v_clean_code, 'pending', v_reward
  ) on conflict (referred_restaurant_id) do nothing;

  insert into public.notifications (user_id, title, body)
  values (
    v_referrer_id,
    'تم تسجيل متجر جديد عبر رمز دعوتك!',
    'سجّل المتجر "' || v_rest.name || '" باستخدام رمزك. ستحصل على مكافأة ' || v_reward || ' د.م فور إنجازه وتسليمه أول مبيعة بنجاح.'
  );

  return true;
end;
$$;

revoke execute on function public.register_restaurant_referral(uuid, text) from public, anon;
grant execute on function public.register_restaurant_referral(uuid, text) to authenticated;

-- 7. Trigger: Grant referral reward STRICTLY after the referred restaurant completes its FIRST delivered order
create or replace function public.process_referral_on_first_sale()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rest public.restaurants%rowtype;
  v_reward numeric(10,2) := 25.00;
  v_ref_rest_id uuid;
  v_new_balance numeric(10,2);
begin
  if new.status = 'delivered' and (old.status is distinct from 'delivered') then
    select * into v_rest from public.restaurants where id = new.restaurant_id for update;
    if found and v_rest.referred_by_user_id is not null and v_rest.referral_reward_paid = false then
      select coalesce(referral_reward_amount, 25.00) into v_reward
      from public.platform_settings where id = 1;
      v_reward := coalesce(v_reward, 25.00);

      update public.restaurants
      set referral_reward_paid = true
      where id = v_rest.id;

      update public.referrals
      set status = 'rewarded',
          first_order_id = new.id,
          reward_amount = v_reward,
          rewarded_at = now()
      where referred_restaurant_id = v_rest.id;

      -- Credit referrer's profile referral_credit
      update public.profiles
      set referral_credit = referral_credit + v_reward
      where id = v_rest.referred_by_user_id;

      -- Also credit referrer's restaurant wallet if they own a restaurant
      select id into v_ref_rest_id
      from public.restaurants
      where owner_id = v_rest.referred_by_user_id
      limit 1;

      if v_ref_rest_id is not null then
        update public.restaurants
        set wallet_balance = wallet_balance + v_reward
        where id = v_ref_rest_id
        returning wallet_balance into v_new_balance;

        insert into public.wallet_transactions (
          restaurant_id, order_id, type, amount, balance_after, description
        ) values (
          v_ref_rest_id,
          new.id,
          'adjustment',
          v_reward,
          v_new_balance,
          'مكافأة دعوة متجر: ' || v_rest.name || ' (أول مبيعة مكتملة)'
        );
      end if;

      insert into public.notifications (user_id, title, body, order_id)
      values (
        v_rest.referred_by_user_id,
        'مبروك! ربحت مكافأة دعوة صديق (' || v_reward || ' د.م)',
        'أنجز المتجر "' || v_rest.name || '" أول مبيعة مُسلَّمة بنجاح، وتمت إضافة ' || v_reward || ' د.م إلى رصيدك.',
        new.id
      );
    end if;
  end if;

  return new;
end;
$$;

revoke execute on function public.process_referral_on_first_sale() from public, anon, authenticated;

drop trigger if exists trg_orders_referral_first_sale on public.orders;
create trigger trg_orders_referral_first_sale
  after update of status on public.orders
  for each row execute function public.process_referral_on_first_sale();

-- Protect referral columns on restaurants from client update (column privilege already revoked in v9)
-- Protect referral_credit on profiles from client direct edit
create or replace function public.protect_profile_referral_credit()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if current_user = 'authenticated' and not public.is_platform_admin() then
    new.referral_credit := old.referral_credit;
    new.referral_code   := old.referral_code;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protect_profile_referral_credit on public.profiles;
create trigger trg_protect_profile_referral_credit
  before update on public.profiles
  for each row execute function public.protect_profile_referral_credit();

do $$ begin alter publication supabase_realtime add table public.referrals; exception when duplicate_object then null; end $$;


-- =====================================================================
-- FILE: supabase/upgrade_v11.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v11)
-- Changes:
--   1. Commission changed to 15.00% everywhere (delivery fee NEVER taxed)
--   2. Minimum delivery fee enforced at 15.00 MAD (100% goes to driver)
--   3. Low-balance warning threshold updated to 20.00 MAD
--   4. Strict order balance check: after 7-day free trial, a restaurant
--      cannot receive/accept an order if wallet_balance < order commission
--   5. Transparent commission ledger columns (order_number, order_subtotal,
--      commission_rate) in public.wallet_transactions
--   6. Anti-fraud Referral Verification: status 'pending' -> 'awaiting_review'
--      (requires admin review & approval via RPC before payout!)
--      Blocks self-referral, same phone, and customer==referrer/owner abuse
--   7. Ramadan meal flag (meals.is_ramadan_meal) + 1-night-before activation
--   8. Ensure restaurant settings UPDATE works smoothly without 42501 error
-- =====================================================================

-- 1. Update platform_settings defaults & live row to 15% commission, 20 MAD alert, 15 MAD min delivery fee
alter table public.platform_settings
  add column if not exists min_delivery_fee numeric(10,2) not null default 15.00 check (min_delivery_fee >= 0);

alter table public.platform_settings alter column commission_percent set default 15.00;
alter table public.platform_settings alter column min_active_balance set default 20.00;

update public.platform_settings
set commission_percent = 15.00,
    min_active_balance = 20.00,
    min_delivery_fee   = 15.00,
    updated_at         = now()
where id = 1;

-- 2. Add is_ramadan_meal flag on public.meals
alter table public.meals
  add column if not exists is_ramadan_meal boolean not null default false;

create index if not exists idx_meals_is_ramadan_meal
  on public.meals(is_ramadan_meal) where is_ramadan_meal = true;

-- 3. Add transparent deduction columns to public.wallet_transactions
alter table public.wallet_transactions
  add column if not exists order_number text not null default '';
alter table public.wallet_transactions
  add column if not exists order_subtotal numeric(10,2);
alter table public.wallet_transactions
  add column if not exists commission_rate numeric(5,2);

-- 4. Ensure minimum delivery fee >= 15 MAD on restaurants (normalize any old values)
update public.restaurants set delivery_fee = 15.00 where delivery_fee < 15.00;

create or replace function public.enforce_min_delivery_fee()
returns trigger
language plpgsql
set search_path = public
as $$
declare
  v_min_fee numeric(10,2) := 15.00;
begin
  select coalesce(min_delivery_fee, 15.00) into v_min_fee
  from public.platform_settings where id = 1;
  v_min_fee := coalesce(v_min_fee, 15.00);

  if new.delivery_fee is null or new.delivery_fee < v_min_fee then
    raise exception 'أقل ثمن للتوصيل هو % د.م (يذهب بالكامل لعامل التوصيل).', v_min_fee;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_restaurants_min_delivery_fee on public.restaurants;
create trigger trg_restaurants_min_delivery_fee
  before insert or update of delivery_fee on public.restaurants
  for each row execute function public.enforce_min_delivery_fee();

-- 5. Fix restaurant UPDATE grants & RLS policy (keeps sensitive columns strictly blocked)
revoke update on public.restaurants from anon, authenticated;
grant update (
  name, description, phone, address, latitude, longitude,
  image_url, cover_url, search_keywords, is_open,
  delivery_fee, avg_prep_minutes, business_type, updated_at
) on public.restaurants to authenticated;

drop policy if exists "restaurants_update_owner" on public.restaurants;
create policy "restaurants_update_owner" on public.restaurants
  for update to authenticated
  using (owner_id = (select auth.uid()) or public.is_platform_admin())
  with check (owner_id = (select auth.uid()) or public.is_platform_admin());

-- 6. Order creation trigger: reject order if closed, banned, OR (past trial AND balance < order's 15% commission)
create or replace function public.enforce_restaurant_available_on_order()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rest public.restaurants%rowtype;
  v_rate numeric(5,2) := 15.00;
  v_min_fee numeric(10,2) := 15.00;
  v_base numeric(10,2);
  v_required_comm numeric(10,2);
begin
  select * into v_rest from public.restaurants where id = new.restaurant_id;
  if not found then
    raise exception 'عذراً، هذا المتجر غير متاح حالياً، من فضلك جرّب مطعماً آخر.';
  end if;

  if not v_rest.is_open then
    raise exception 'عذراً، هذا المطعم مغلق حالياً ولا يستقبل الطلبات.';
  end if;

  if v_rest.is_banned then
    raise exception 'عذراً، هذا المتجر غير متاح حالياً، من فضلك جرّب مطعماً آخر.';
  end if;

  select coalesce(commission_percent, 15.00), coalesce(min_delivery_fee, 15.00)
  into v_rate, v_min_fee
  from public.platform_settings where id = 1;
  v_rate := coalesce(v_rate, 15.00);
  v_min_fee := coalesce(v_min_fee, 15.00);

  -- Enforce minimum 15 MAD delivery fee (100% goes to driver)
  if coalesce(new.delivery_fee, 0) < v_min_fee then
    new.delivery_fee := v_min_fee;
    new.total := greatest(0, coalesce(new.subtotal, 0) - coalesce(new.discount_amount, 0)) + v_min_fee;
  end if;

  -- Check balance against THIS order's exact 15% commission (strictly on food subtotal, NOT delivery fee)
  v_base := greatest(0, coalesce(new.subtotal, 0) - coalesce(new.discount_amount, 0));
  v_required_comm := round((v_base * v_rate / 100.0)::numeric, 2);

  if coalesce(v_rest.trial_ends_at, now() - interval '1 day') <= now()
     and v_rest.wallet_balance < v_required_comm then
    raise exception 'عذراً، هذا المتجر غير متاح حالياً، من فضلك جرّب مطعماً آخر.';
  end if;

  if new.delivery_otp is null or trim(new.delivery_otp) = '' then
    new.delivery_otp := lpad(floor(random() * 9000 + 1000)::text, 4, '0');
  end if;

  return new;
end;
$$;

revoke execute on function public.enforce_restaurant_available_on_order() from public, anon, authenticated;

-- Also update orders_insert_customer RLS policy to match
drop policy if exists "orders_insert_customer" on public.orders;
create policy "orders_insert_customer" on public.orders
  for insert to authenticated
  with check (
    customer_id = (select auth.uid())
    and exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id
        and r.is_open = true
        and r.is_banned = false
    )
  );

-- 7. Updated 15% commission deduction trigger with transparent ledger & 20 MAD alert
create or replace function public.deduct_order_commission()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rate numeric(5,2);
  v_alert_balance numeric(10,2);
  v_base numeric(10,2);
  v_commission numeric(10,2);
  v_new_balance numeric(10,2);
  v_owner_id uuid;
  v_in_trial boolean := false;
begin
  if new.status = 'delivered' and (old.status is distinct from 'delivered') then
    if exists (
      select 1 from public.wallet_transactions
      where order_id = new.id and type = 'commission'
    ) then
      return new;
    end if;

    select coalesce(commission_percent, 15.00), coalesce(min_active_balance, 20.00)
    into v_rate, v_alert_balance
    from public.platform_settings where id = 1;

    v_rate := coalesce(v_rate, 15.00);
    v_alert_balance := coalesce(v_alert_balance, 20.00);

    -- Commission is strictly on meal subtotal minus discount (delivery fee is 100% for the driver!)
    v_base := greatest(0, coalesce(new.subtotal, 0) - coalesce(new.discount_amount, 0));
    v_commission := round((v_base * v_rate / 100.0)::numeric, 2);

    select (coalesce(trial_ends_at, now() - interval '1 day') > now())
    into v_in_trial
    from public.restaurants where id = new.restaurant_id;

    if v_commission > 0 and not coalesce(v_in_trial, false) then
      update public.restaurants
      set wallet_balance = greatest(0, wallet_balance - v_commission)
      where id = new.restaurant_id
      returning owner_id, wallet_balance into v_owner_id, v_new_balance;

      if v_owner_id is not null then
        insert into public.wallet_transactions (
          restaurant_id, order_id, order_number, order_subtotal, commission_rate,
          type, amount, balance_after, description
        ) values (
          new.restaurant_id,
          new.id,
          coalesce(new.order_number, ''),
          v_base,
          v_rate,
          'commission',
          -v_commission,
          v_new_balance,
          'عمولة الطلب ' || new.order_number || ' — ثمن الوجبات: ' || v_base || ' د.م × ' || v_rate || '% = ' || v_commission || ' د.م'
        )
        on conflict do nothing;

        if v_new_balance <= v_alert_balance then
          insert into public.notifications (user_id, title, body, order_id)
          values (
            v_owner_id,
            'تنبيه: رصيد متجرك منخفض (' || v_new_balance || ' د.م)',
            'وصل رصيد متجرك إلى ' || v_new_balance || ' د.م (أقل من أو يساوي ' || v_alert_balance || ' د.م). يرجى تعبئة الرصيد (100 د.م على الأقل) حتى لا تتوقف الطلبات الجديدة عندما لا يكفي الرصيد للعمولة (15%).',
            new.id
          );
        end if;
      end if;
    end if;
  end if;

  return new;
end;
$$;

revoke execute on function public.deduct_order_commission() from public, anon, authenticated;

-- 8. Anti-fraud Referral Verification (Admin Approval Required!)
alter table public.referrals drop constraint if exists referrals_status_check;
alter table public.referrals
  add constraint referrals_status_check
  check (status in ('pending', 'awaiting_review', 'rewarded', 'rejected'));

alter table public.referrals
  add column if not exists admin_note text not null default '';
alter table public.referrals
  add column if not exists fraud_flags text not null default '';

create or replace function public.register_restaurant_referral(
  p_restaurant_id uuid,
  p_referral_code text
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_clean_code text := upper(trim(coalesce(p_referral_code, '')));
  v_referrer_id uuid;
  v_referrer_phone text;
  v_owner_phone text;
  v_rest public.restaurants%rowtype;
  v_reward numeric(10,2) := 25.00;
  v_flags text := '';
begin
  if v_uid is null or v_clean_code = '' then
    return false;
  end if;

  select * into v_rest from public.restaurants where id = p_restaurant_id for update;
  if not found or v_rest.owner_id <> v_uid then
    return false;
  end if;
  if v_rest.referred_by_user_id is not null then
    return false;
  end if;

  select id, phone into v_referrer_id, v_referrer_phone
  from public.profiles where upper(referral_code) = v_clean_code;

  -- Block unknown or self-referral
  if v_referrer_id is null or v_referrer_id = v_uid then
    return false;
  end if;

  select phone into v_owner_phone from public.profiles where id = v_uid;

  -- Flag suspicious duplicate phone numbers for admin review
  if coalesce(nullif(trim(v_referrer_phone), ''), 'x') = coalesce(nullif(trim(v_owner_phone), ''), 'y')
     or coalesce(nullif(trim(v_referrer_phone), ''), 'x') = coalesce(nullif(trim(v_rest.phone), ''), 'z') then
    v_flags := 'تشابه رقم الهاتف بين الداعي وصاحب المتجر';
  end if;

  select coalesce(referral_reward_amount, 25.00) into v_reward
  from public.platform_settings where id = 1;
  v_reward := coalesce(v_reward, 25.00);

  update public.restaurants
  set referred_by_code = v_clean_code,
      referred_by_user_id = v_referrer_id
  where id = p_restaurant_id;

  insert into public.referrals (
    referrer_id, referred_restaurant_id, referral_code, status, reward_amount, fraud_flags
  ) values (
    v_referrer_id, p_restaurant_id, v_clean_code, 'pending', v_reward, v_flags
  ) on conflict (referred_restaurant_id) do nothing;

  insert into public.notifications (user_id, title, body)
  values (
    v_referrer_id,
    'تم تسجيل متجر جديد عبر رمز دعوتك',
    'سجّل المتجر "' || v_rest.name || '" باستخدام رمزك. بعد إنجاز أول طلبية مُسلَّمة بنجاح، ستتم مراجعة الدعوة من طرف الإدارة وصرف المكافأة (' || v_reward || ' د.م).'
  );

  return true;
end;
$$;

revoke execute on function public.register_restaurant_referral(uuid, text) from public, anon;
grant execute on function public.register_restaurant_referral(uuid, text) to authenticated;

-- Never auto-pay! Move referral to 'awaiting_review' for admin verification (anti-fraud)
create or replace function public.process_referral_on_first_sale()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rest public.restaurants%rowtype;
  v_flags text := '';
begin
  if new.status = 'delivered' and (old.status is distinct from 'delivered') then
    select * into v_rest from public.restaurants where id = new.restaurant_id for update;
    if found and v_rest.referred_by_user_id is not null and v_rest.referral_reward_paid = false then
      if new.customer_id = v_rest.referred_by_user_id then
        v_flags := 'تحذير: الداعي هو نفس الزبون الذي قام بأول طلب!';
      elsif new.customer_id = v_rest.owner_id then
        v_flags := 'تحذير: صاحب المتجر هو نفس الزبون الذي قام بأول طلب!';
      end if;

      update public.referrals
      set status = case when status = 'pending' then 'awaiting_review' else status end,
          first_order_id = coalesce(first_order_id, new.id),
          fraud_flags = case
            when v_flags = '' then fraud_flags
            when fraud_flags = '' then v_flags
            else fraud_flags || ' • ' || v_flags
          end
      where referred_restaurant_id = v_rest.id
        and status = 'pending';

      insert into public.notifications (user_id, title, body, order_id)
      values (
        v_rest.referred_by_user_id,
        'دعوتك قيد التحقق والمراجعة',
        'أنجز المتجر "' || v_rest.name || '" أول مبيعة مُسلَّمة. تتم الآن مراجعة الدعوة للتحقق من صحتها وصرف المكافأة.',
        new.id
      );
    end if;
  end if;
  return new;
end;
$$;

revoke execute on function public.process_referral_on_first_sale() from public, anon, authenticated;

-- Admin RPCs to approve or reject verified referrals
create or replace function public.admin_approve_referral(p_referral_id uuid)
returns numeric
language plpgsql
security definer
set search_path = public
as $$
declare
  v_ref public.referrals%rowtype;
  v_rest_name text;
  v_ref_rest_id uuid;
  v_new_balance numeric(10,2);
begin
  if not public.is_platform_admin() then
    raise exception 'غير مصرح لك بتنفيذ هذا الإجراء';
  end if;

  select * into v_ref from public.referrals where id = p_referral_id for update;
  if not found then
    raise exception 'سجل الدعوة غير موجود';
  end if;
  if v_ref.status <> 'awaiting_review' then
    raise exception 'يمكن اعتماد الدعوة فقط بعد إنجاز أول مبيعة وقبل صرفها مسبقاً';
  end if;

  select name into v_rest_name from public.restaurants where id = v_ref.referred_restaurant_id;

  update public.referrals
  set status = 'rewarded',
      rewarded_at = now(),
      admin_note = 'تم التحقق والموافقة من طرف الإدارة'
  where id = p_referral_id;

  update public.restaurants
  set referral_reward_paid = true
  where id = v_ref.referred_restaurant_id;

  update public.profiles
  set referral_credit = referral_credit + v_ref.reward_amount
  where id = v_ref.referrer_id;

  select id into v_ref_rest_id from public.restaurants
  where owner_id = v_ref.referrer_id limit 1;

  if v_ref_rest_id is not null then
    update public.restaurants
    set wallet_balance = wallet_balance + v_ref.reward_amount
    where id = v_ref_rest_id
    returning wallet_balance into v_new_balance;

    insert into public.wallet_transactions (
      restaurant_id, order_id, type, amount, balance_after, description
    ) values (
      v_ref_rest_id, v_ref.first_order_id, 'adjustment', v_ref.reward_amount, v_new_balance,
      'مكافأة دعوة متجر معتمدة: ' || coalesce(v_rest_name, '')
    );
  end if;

  insert into public.notifications (user_id, title, body, order_id)
  values (
    v_ref.referrer_id,
    'مبروك! تم اعتماد مكافأة الدعوة (' || v_ref.reward_amount || ' د.م)',
    'تم التحقق من دعوة المتجر "' || coalesce(v_rest_name, '') || '" وإضافة ' || v_ref.reward_amount || ' د.م إلى رصيدك.',
    v_ref.first_order_id
  );

  return v_ref.reward_amount;
end;
$$;

revoke execute on function public.admin_approve_referral(uuid) from public, anon;
grant execute on function public.admin_approve_referral(uuid) to authenticated;

create or replace function public.admin_reject_referral(
  p_referral_id uuid,
  p_admin_note text default 'لم تستوفِ الدعوة شروط التحقق'
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_ref public.referrals%rowtype;
begin
  if not public.is_platform_admin() then
    raise exception 'غير مصرح لك بتنفيذ هذا الإجراء';
  end if;

  select * into v_ref from public.referrals where id = p_referral_id for update;
  if not found then
    raise exception 'سجل الدعوة غير موجود';
  end if;

  update public.referrals
  set status = 'rejected',
      admin_note = coalesce(nullif(trim(p_admin_note), ''), 'تم الرفض بعد المراجعة الأمنية')
  where id = p_referral_id;

  insert into public.notifications (user_id, title, body)
  values (
    v_ref.referrer_id,
    'تم رفض مكافأة الدعوة',
    'السبب: ' || coalesce(nullif(trim(p_admin_note), ''), 'لم تستوفِ الدعوة شروط التحقق')
  );
end;
$$;

revoke execute on function public.admin_reject_referral(uuid, text) from public, anon;
grant execute on function public.admin_reject_referral(uuid, text) to authenticated;

-- 9. Security & RLS hardening (from Supabase Advisors)
alter function public.handle_updated_at() set search_path = public;
revoke execute on function public.notify_order_event() from public, anon, authenticated;
revoke execute on function public.update_target_rating() from public, anon, authenticated;

drop policy if exists "driver_locations_upsert_own" on public.driver_locations;
create policy "driver_locations_insert_own" on public.driver_locations
  for insert to authenticated
  with check (driver_id = (select auth.uid()));
create policy "driver_locations_update_own" on public.driver_locations
  for update to authenticated
  using (driver_id = (select auth.uid()))
  with check (driver_id = (select auth.uid()));
create policy "driver_locations_delete_own" on public.driver_locations
  for delete to authenticated
  using (driver_id = (select auth.uid()));


-- =====================================================================
-- FILE: supabase/upgrade_v12.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v12)
-- Security & Feature Updates:
--   1. Secret OTP Vault table (public.order_delivery_otps):
--      - Drivers & restaurants can NEVER read delivery OTP via API/REST/GraphQL
--      - Only the customer who owns the order (or platform admin) can SELECT
--      - Scrubs public.orders.delivery_otp to '' so orders queries never leak OTP
--   2. Brute-force OTP protection: max 5 wrong attempts -> 15 min lockout
--      + security alert notification to customer + report to admin
--   3. Direct UPDATE tampering guard trigger (trg_guard_order_tampering):
--      - Blocks direct client API patches to status='delivered', confirmation
--        flags, delivery_otp, auto_confirm_at, or is_disputed outside trusted RPCs
--   4. Partner-exclusive referrals: referrer MUST own a restaurant!
-- =====================================================================

-- 1. Create protected OTP vault table
create table if not exists public.order_delivery_otps (
  order_id uuid primary key references public.orders(id) on delete cascade,
  otp_code text not null,
  attempts integer not null default 0,
  locked_until timestamp with time zone,
  verified_at timestamp with time zone,
  created_at timestamp with time zone not null default now()
);

alter table public.order_delivery_otps enable row level security;

revoke all on public.order_delivery_otps from anon, authenticated;
grant select on public.order_delivery_otps to authenticated;

drop policy if exists "order_otps_select_customer_or_admin" on public.order_delivery_otps;
create policy "order_otps_select_customer_or_admin" on public.order_delivery_otps
  for select to authenticated
  using (
    public.is_platform_admin()
    or exists (
      select 1 from public.orders o
      where o.id = order_delivery_otps.order_id
        and o.customer_id = (select auth.uid())
    )
  );

-- Migrate any existing OTPs into the vault & scrub public.orders.delivery_otp
insert into public.order_delivery_otps (order_id, otp_code)
select id, trim(delivery_otp)
from public.orders
where delivery_otp is not null and trim(delivery_otp) <> ''
on conflict (order_id) do nothing;

update public.orders set delivery_otp = '' where coalesce(delivery_otp, '') <> '';

-- 2. Generate secret OTP into order_delivery_otps AFTER order insert
create or replace function public.create_order_secret_otp()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_code text := lpad(floor(random() * 9000 + 1000)::text, 4, '0');
begin
  insert into public.order_delivery_otps (order_id, otp_code)
  values (new.id, v_code)
  on conflict (order_id) do nothing;
  return new;
end;
$$;

revoke execute on function public.create_order_secret_otp() from public, anon, authenticated;

drop trigger if exists trg_orders_create_secret_otp on public.orders;
create trigger trg_orders_create_secret_otp
  after insert on public.orders
  for each row execute function public.create_order_secret_otp();

-- Keep orders.delivery_otp blank on insert (never expose OTP on public.orders)
create or replace function public.enforce_restaurant_available_on_order()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rest public.restaurants%rowtype;
  v_rate numeric(5,2) := 15.00;
  v_min_fee numeric(10,2) := 15.00;
  v_base numeric(10,2);
  v_required_comm numeric(10,2);
begin
  select * into v_rest from public.restaurants where id = new.restaurant_id;
  if not found then
    raise exception 'عذراً، هذا المتجر غير متاح حالياً، من فضلك جرّب مطعماً آخر.';
  end if;

  if not v_rest.is_open then
    raise exception 'عذراً، هذا المطعم مغلق حالياً ولا يستقبل الطلبات.';
  end if;

  if v_rest.is_banned then
    raise exception 'عذراً، هذا المتجر غير متاح حالياً، من فضلك جرّب مطعماً آخر.';
  end if;

  select coalesce(commission_percent, 15.00), coalesce(min_delivery_fee, 15.00)
  into v_rate, v_min_fee
  from public.platform_settings where id = 1;
  v_rate := coalesce(v_rate, 15.00);
  v_min_fee := coalesce(v_min_fee, 15.00);

  if coalesce(new.delivery_fee, 0) < v_min_fee then
    new.delivery_fee := v_min_fee;
    new.total := greatest(0, coalesce(new.subtotal, 0) - coalesce(new.discount_amount, 0)) + v_min_fee;
  end if;

  v_base := greatest(0, coalesce(new.subtotal, 0) - coalesce(new.discount_amount, 0));
  v_required_comm := round((v_base * v_rate / 100.0)::numeric, 2);

  if coalesce(v_rest.trial_ends_at, now() - interval '1 day') <= now()
     and v_rest.wallet_balance < v_required_comm then
    raise exception 'عذراً، هذا المتجر غير متاح حالياً، من فضلك جرّب مطعماً آخر.';
  end if;

  -- Never store plaintext OTP in public.orders (stored in order_delivery_otps vault)
  new.delivery_otp := '';

  return new;
end;
$$;

revoke execute on function public.enforce_restaurant_available_on_order() from public, anon, authenticated;

-- 3. Guard trigger preventing direct REST API tampering on protected order fields
create or replace function public.guard_order_tampering()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_trusted text := coalesce(current_setting('yallaeat.trusted_rpc', true), '');
begin
  if v_trusted = '1' or public.is_platform_admin() then
    return new;
  end if;

  if new.delivery_otp is distinct from old.delivery_otp then
    raise exception 'لا يمكن تعديل رمز التسليم يدوياً.';
  end if;

  if (new.status = 'delivered' and old.status is distinct from 'delivered')
     or (new.status = 'cancelled' and old.status is distinct from 'cancelled')
     or new.customer_confirmed_delivery is distinct from old.customer_confirmed_delivery
     or new.driver_confirmed_delivery is distinct from old.driver_confirmed_delivery
     or new.confirmed_at is distinct from old.confirmed_at
     or new.confirmed_by_role is distinct from old.confirmed_by_role
     or new.auto_confirm_at is distinct from old.auto_confirm_at
     or new.is_disputed is distinct from old.is_disputed then
    raise exception 'يرجى استخدام الإجراء الموثّق داخل التطبيق لتأكيد التسليم أو الإلغاء.';
  end if;

  return new;
end;
$$;

revoke execute on function public.guard_order_tampering() from public, anon, authenticated;

drop trigger if exists trg_guard_order_tampering on public.orders;
create trigger trg_guard_order_tampering
  before update on public.orders
  for each row execute function public.guard_order_tampering();

-- 4. Hardened verify_delivery_otp with vault check + 5-attempt brute-force lockout
create or replace function public.verify_delivery_otp(p_order_id uuid, p_otp text)
returns orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders%rowtype;
  v_vault public.order_delivery_otps%rowtype;
  v_clean text := trim(coalesce(p_otp, ''));
  v_next_attempts integer;
begin
  if v_uid is null then
    raise exception 'يرجى تسجيل الدخول أولاً';
  end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'الطلب غير موجود';
  end if;

  if v_order.driver_id is distinct from v_uid then
    raise exception 'غير مصرح لك بتأكيد تسليم هذا الطلب';
  end if;

  if v_order.status in ('cancelled', 'delivered') then
    return v_order;
  end if;

  if v_order.status not in ('assigned', 'on_the_way', 'arrived') then
    raise exception 'لا يمكن تأكيد تسليم الطلب في حالته الحالية.';
  end if;

  select * into v_vault
  from public.order_delivery_otps
  where order_id = p_order_id
  for update;

  if not found then
    raise exception 'تعذر العثور على رمز الأمان لهذا الطلب. يرجى التواصل مع الدعم.';
  end if;

  if v_vault.locked_until is not null and v_vault.locked_until > now() then
    raise exception 'تم قفل التحقق من رمز OTP مؤقتاً لمدة 15 دقيقة بسبب تكرار المحاولات الخاطئة.';
  end if;

  if v_clean = '' or v_clean <> trim(v_vault.otp_code) then
    v_next_attempts := v_vault.attempts + 1;
    if v_next_attempts >= 5 then
      update public.order_delivery_otps
      set attempts = v_next_attempts,
          locked_until = now() + interval '15 minutes'
      where order_id = p_order_id;

      insert into public.notifications (user_id, title, body, order_id)
      values (
        v_order.customer_id,
        'تنبيه أمني: محاولات خاطئة لإدخال رمز OTP',
        'حاول عامل التوصيل إدخال رمز التسليم للطلب ' || v_order.order_number || ' بشكل خاطئ 5 مرات. تم قفل التحقق مؤقتاً 15 دقيقة لحماية طلبك.',
        v_order.id
      );

      insert into public.reports (reporter_id, reporter_role, category, subject, description)
      values (
        v_uid, 'driver', 'أمن OTP',
        'قفل OTP للطلب ' || v_order.order_number,
        'تم تسجيل 5 محاولات خاطئة متتالية لإدخال رمز OTP من طرف السائق.'
      );

      raise exception 'تم إدخال رمز خاطئ 5 مرات. تم قفل التحقق 15 دقيقة وإبلاغ الزبون والإدارة.';
    end if;

    update public.order_delivery_otps
    set attempts = v_next_attempts
    where order_id = p_order_id;

    raise exception 'رمز التسليم (OTP) غير صحيح. المحاولات المتبقية: %', (5 - v_next_attempts);
  end if;

  update public.order_delivery_otps
  set verified_at = now(),
      locked_until = null
  where order_id = p_order_id;

  perform set_config('yallaeat.trusted_rpc', '1', true);

  update public.orders
  set customer_confirmed_delivery = true,
      driver_confirmed_delivery = true,
      customer_confirmed_at = coalesce(customer_confirmed_at, now()),
      driver_confirmed_at = coalesce(driver_confirmed_at, now()),
      driver_marked_delivered_at = coalesce(driver_marked_delivered_at, now()),
      auto_confirm_at = null,
      is_disputed = false,
      status = 'delivered',
      confirmed_by_role = 'driver'::public.user_role,
      confirmed_at = now()
  where id = p_order_id
  returning * into v_order;

  insert into public.notifications (user_id, title, body, order_id)
  values (
    v_order.customer_id,
    'تم تسليم الطلب ' || v_order.order_number,
    'تم التحقق من رمز التسليم (OTP) وإغلاق الطلب بنجاح. بالصحة والعافية!',
    v_order.id
  );

  return v_order;
end;
$$;

revoke execute on function public.verify_delivery_otp(uuid, text) from public, anon;
grant execute on function public.verify_delivery_otp(uuid, text) to authenticated;

-- 5. Mark trusted RPCs so guard_order_tampering allows their legitimate updates
create or replace function public.confirm_order_delivery(p_order_id uuid, p_role text)
returns orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_order public.orders%rowtype;
  v_uid uuid := auth.uid();
  v_cust_conf boolean;
  v_drv_conf boolean;
begin
  if v_uid is null then
    raise exception 'يرجى تسجيل الدخول أولاً';
  end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'الطلب غير موجود';
  end if;
  if v_order.status = 'cancelled' then
    raise exception 'هذا الطلب ملغى ولا يمكن تأكيد تسليمه';
  end if;
  if v_order.status = 'delivered' then
    return v_order;
  end if;

  perform set_config('yallaeat.trusted_rpc', '1', true);

  if p_role = 'customer' then
    if v_order.customer_id <> v_uid then
      raise exception 'غير مصرح لك بتأكيد استلام هذا الطلب';
    end if;
    update public.orders
    set customer_confirmed_delivery = true,
        customer_confirmed_at = coalesce(customer_confirmed_at, now()),
        is_disputed = false,
        auto_confirm_at = null
    where id = p_order_id
    returning * into v_order;
  elsif p_role = 'driver' then
    if v_order.driver_id is distinct from v_uid then
      raise exception 'غير مصرح لك بتأكيد تسليم هذا الطلب';
    end if;
    update public.orders
    set driver_confirmed_delivery = true,
        driver_confirmed_at = coalesce(driver_confirmed_at, now()),
        driver_marked_delivered_at = coalesce(driver_marked_delivered_at, now()),
        auto_confirm_at = case
          when customer_confirmed_delivery then null
          else coalesce(auto_confirm_at, now() + interval '24 hours')
        end
    where id = p_order_id
    returning * into v_order;
  else
    raise exception 'دور غير صالح لتأكيد التسليم';
  end if;

  v_cust_conf := coalesce(v_order.customer_confirmed_delivery, false);
  v_drv_conf  := coalesce(v_order.driver_confirmed_delivery, false);

  if v_cust_conf and v_drv_conf then
    update public.orders
    set status = 'delivered',
        auto_confirm_at = null,
        confirmed_by_role = p_role::public.user_role,
        confirmed_at = now()
    where id = p_order_id
    returning * into v_order;

    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.customer_id,
      'اكتمل تسليم الطلب ' || v_order.order_number,
      'تم تأكيد التسليم بنجاح. بالصحة والعافية!',
      v_order.id
    );
  elsif v_drv_conf and not v_cust_conf then
    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.customer_id,
      'أكد السائق تسليم الطلب ' || v_order.order_number,
      'إذا لم تستلم طلبك يمكنك الاعتراض خلال 24 ساعة، وإلا سيُؤكد التسليم تلقائياً.',
      v_order.id
    );
  elsif v_cust_conf and not v_drv_conf and v_order.driver_id is not null then
    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.driver_id,
      'أكد الزبون استلام الطلب ' || v_order.order_number,
      'يرجى تأكيد التسليم لإغلاق الطلب نهائياً.',
      v_order.id
    );
  end if;

  return v_order;
end;
$$;

create or replace function public.dispute_order_delivery(p_order_id uuid, p_reason text)
returns orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders%rowtype;
  v_clean text := trim(coalesce(p_reason, ''));
begin
  if v_uid is null then
    raise exception 'يرجى تسجيل الدخول أولاً';
  end if;
  if v_clean = '' then
    raise exception 'يرجى كتابة سبب الاعتراض';
  end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'الطلب غير موجود';
  end if;
  if v_order.customer_id <> v_uid then
    raise exception 'غير مصرح لك بالاعتراض على هذا الطلب';
  end if;
  if v_order.status in ('delivered', 'cancelled') then
    raise exception 'لا يمكن الاعتراض على طلب مكتمل أو ملغى';
  end if;

  perform set_config('yallaeat.trusted_rpc', '1', true);

  update public.orders
  set is_disputed = true,
      dispute_reason = v_clean,
      disputed_at = now(),
      auto_confirm_at = null
  where id = p_order_id
  returning * into v_order;

  insert into public.reports (reporter_id, reporter_role, category, subject, description)
  values (
    v_uid, 'customer', 'نزاع تسليم',
    'اعتراض على تسليم الطلب ' || v_order.order_number,
    v_clean
  );

  return v_order;
end;
$$;

create or replace function public.auto_confirm_expired_deliveries()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_count integer := 0;
begin
  perform set_config('yallaeat.trusted_rpc', '1', true);

  with updated as (
    update public.orders
    set status = 'delivered',
        customer_confirmed_delivery = true,
        confirmed_by_role = 'driver'::public.user_role,
        confirmed_at = now(),
        auto_confirm_at = null
    where driver_confirmed_delivery = true
      and is_disputed = false
      and status not in ('delivered', 'cancelled')
      and auto_confirm_at is not null
      and auto_confirm_at <= now()
    returning id
  )
  select count(*) into v_count from updated;
  return v_count;
end;
$$;

create or replace function public.cancel_order_with_reason(p_order_id uuid, p_role text, p_reason text)
returns orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_order public.orders%rowtype;
  v_uid uuid := auth.uid();
  v_clean_reason text := trim(coalesce(p_reason, ''));
  v_owner_id uuid;
  v_max_cancels integer := 5;
  v_cancel_count_30d integer := 0;
begin
  if v_uid is null then
    raise exception 'يرجى تسجيل الدخول أولاً';
  end if;
  if v_clean_reason = '' then
    raise exception 'يرجى تحديد سبب الإلغاء';
  end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'الطلب غير موجود';
  end if;
  if v_order.status in ('delivered', 'cancelled') then
    raise exception 'لا يمكن إلغاء طلب مكتمل أو ملغى مسبقاً';
  end if;

  select owner_id into v_owner_id from public.restaurants where id = v_order.restaurant_id;

  if p_role = 'restaurant' then
    if v_owner_id is distinct from v_uid then
      raise exception 'غير مصرح لك بإلغاء هذا الطلب';
    end if;
  elsif p_role = 'customer' then
    if v_order.customer_id <> v_uid then
      raise exception 'غير مصرح لك بإلغاء هذا الطلب';
    end if;
  elsif p_role = 'driver' then
    if v_order.driver_id is distinct from v_uid then
      raise exception 'غير مصرح لك بإلغاء هذا الطلب';
    end if;
  else
    raise exception 'دور غير صالح للإلغاء';
  end if;

  perform set_config('yallaeat.trusted_rpc', '1', true);

  update public.orders
  set status = 'cancelled',
      cancelled_by_role = p_role,
      cancelled_by_id = v_uid,
      cancellation_reason = v_clean_reason,
      cancelled_at = now(),
      auto_confirm_at = null
  where id = p_order_id
  returning * into v_order;

  insert into public.order_cancellations (
    order_id, order_number, restaurant_id, cancelled_by_id, cancelled_by_role, reason
  ) values (
    v_order.id, v_order.order_number, v_order.restaurant_id, v_uid, p_role, v_clean_reason
  );

  if p_role = 'restaurant' then
    select coalesce(max_restaurant_cancellations, 5) into v_max_cancels
    from public.platform_settings where id = 1;
    v_max_cancels := coalesce(v_max_cancels, 5);

    select count(*) into v_cancel_count_30d
    from public.order_cancellations
    where restaurant_id = v_order.restaurant_id
      and cancelled_by_role = 'restaurant'
      and created_at >= now() - interval '30 days';

    update public.restaurants
    set cancel_count = v_cancel_count_30d
    where id = v_order.restaurant_id;

    if v_cancel_count_30d >= v_max_cancels then
      update public.restaurants
      set is_banned = true,
          is_open = false,
          banned_at = now(),
          ban_reason = 'تم حظر الحساب تلقائياً لتجاوز حد الإلغاءات خلال آخر 30 يوماً (' || v_max_cancels || ' طلبات).'
      where id = v_order.restaurant_id;
    end if;

    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.customer_id,
      'تم إلغاء الطلب ' || v_order.order_number,
      'ألغى المطعم طلبك. السبب: ' || v_clean_reason,
      v_order.id
    );
  elsif p_role = 'customer' and v_owner_id is not null then
    insert into public.notifications (user_id, title, body, order_id)
    values (v_owner_id, 'ألغى الزبون الطلب ' || v_order.order_number, 'السبب: ' || v_clean_reason, v_order.id);
  elsif p_role = 'driver' then
    if v_owner_id is not null then
      insert into public.notifications (user_id, title, body, order_id)
      values (v_owner_id, 'ألغى السائق الطلب ' || v_order.order_number, 'السبب: ' || v_clean_reason, v_order.id);
    end if;
    insert into public.notifications (user_id, title, body, order_id)
    values (v_order.customer_id, 'إلغاء التوصيل للطلب ' || v_order.order_number, 'ألغى عامل التوصيل الطلب. السبب: ' || v_clean_reason, v_order.id);
  end if;

  return v_order;
end;
$$;

-- 6. Partner-exclusive referrals: referrer MUST own a restaurant!
create or replace function public.register_restaurant_referral(
  p_restaurant_id uuid,
  p_referral_code text
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_clean_code text := upper(trim(coalesce(p_referral_code, '')));
  v_referrer_id uuid;
  v_referrer_phone text;
  v_owner_phone text;
  v_rest public.restaurants%rowtype;
  v_reward numeric(10,2) := 25.00;
  v_flags text := '';
begin
  if v_uid is null or v_clean_code = '' then
    return false;
  end if;

  select * into v_rest from public.restaurants where id = p_restaurant_id for update;
  if not found or v_rest.owner_id <> v_uid then
    return false;
  end if;
  if v_rest.referred_by_user_id is not null then
    return false;
  end if;

  select id, phone into v_referrer_id, v_referrer_phone
  from public.profiles where upper(referral_code) = v_clean_code;

  if v_referrer_id is null or v_referrer_id = v_uid then
    return false;
  end if;

  -- Referrals are strictly exclusive to Restaurant Partners!
  if not exists (select 1 from public.restaurants where owner_id = v_referrer_id) then
    return false;
  end if;

  select phone into v_owner_phone from public.profiles where id = v_uid;

  if coalesce(nullif(trim(v_referrer_phone), ''), 'x') = coalesce(nullif(trim(v_owner_phone), ''), 'y')
     or coalesce(nullif(trim(v_referrer_phone), ''), 'x') = coalesce(nullif(trim(v_rest.phone), ''), 'z') then
    v_flags := 'تشابه رقم الهاتف بين الداعي وصاحب المتجر';
  end if;

  select coalesce(referral_reward_amount, 25.00) into v_reward
  from public.platform_settings where id = 1;
  v_reward := coalesce(v_reward, 25.00);

  update public.restaurants
  set referred_by_code = v_clean_code,
      referred_by_user_id = v_referrer_id
  where id = p_restaurant_id;

  insert into public.referrals (
    referrer_id, referred_restaurant_id, referral_code, status, reward_amount, fraud_flags
  ) values (
    v_referrer_id, p_restaurant_id, v_clean_code, 'pending', v_reward, v_flags
  ) on conflict (referred_restaurant_id) do nothing;

  insert into public.notifications (user_id, title, body)
  values (
    v_referrer_id,
    'تم تسجيل متجر جديد عبر رمز دعوتك',
    'سجّل المتجر "' || v_rest.name || '" باستخدام رمزك. بعد إنجاز أول طلبية مُسلَّمة بنجاح، ستتم مراجعة الدعوة من طرف الإدارة وصرف المكافأة (' || v_reward || ' د.م).'
  );

  return true;
end;
$$;

revoke execute on function public.register_restaurant_referral(uuid, text) from public, anon;
grant execute on function public.register_restaurant_referral(uuid, text) to authenticated;


-- =====================================================================
-- FILE: supabase/upgrade_v13_ramadan_default_off.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v13)
-- Ramadan mode is OFF by default. It appears to customers and partners
-- only after the platform admin turns it ON from the admin panel.
-- =====================================================================

-- 1. New rows / new installs: Ramadan mode is disabled by default.
alter table public.platform_settings
  alter column ramadan_mode_enabled set default false;

-- 2. Existing row: turn it off so it stays hidden until the admin enables it.
update public.platform_settings
set ramadan_mode_enabled = false
where ramadan_mode_enabled is true;


-- =====================================================================
-- FILE: supabase/upgrade_v14_driver_finance_otp.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v14)
-- Features:
--   1. Driver payouts (min 200 MAD): table, RLS, driver request RPC,
--      admin payout processing RPC (paid / rejected + driver notification).
--   2. Driver finance summary RPC (earnings, payouts, rating, deliveries).
--   3. Customer can regenerate delivery OTP if lost / phone off.
-- =====================================================================

-- 1. Driver payout requests table
create table if not exists public.driver_payouts (
  id uuid primary key default gen_random_uuid(),
  driver_id uuid not null references public.profiles(id) on delete cascade,
  amount numeric(10,2) not null check (amount > 0),
  status text not null default 'pending' check (status in ('pending', 'paid', 'rejected')),
  note text not null default '',
  admin_note text not null default '',
  requested_at timestamptz not null default now(),
  processed_at timestamptz,
  processed_by uuid references public.profiles(id) on delete set null
);

create index if not exists idx_driver_payouts_driver
  on public.driver_payouts(driver_id, requested_at desc);
create index if not exists idx_driver_payouts_status
  on public.driver_payouts(status, requested_at desc);

alter table public.driver_payouts enable row level security;
revoke all on public.driver_payouts from anon, authenticated;
grant select on public.driver_payouts to authenticated;

drop policy if exists "driver_payouts_select_own_or_admin" on public.driver_payouts;
create policy "driver_payouts_select_own_or_admin" on public.driver_payouts
  for select to authenticated
  using (driver_id = (select auth.uid()) or public.is_platform_admin());

-- 2. Driver finance summary (earnings = 100% of delivery fees of delivered orders)
create or replace function public.get_my_driver_finance()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_earned numeric(12,2) := 0;
  v_paid numeric(12,2) := 0;
  v_pending numeric(12,2) := 0;
  v_completed integer := 0;
  v_rating numeric(3,2) := 0;
  v_rating_count integer := 0;
  v_min numeric(10,2) := 200.00;
  v_available numeric(12,2) := 0;
begin
  if v_uid is null then
    raise exception 'يرجى تسجيل الدخول أولاً';
  end if;

  select coalesce(sum(delivery_fee), 0), count(*)
    into v_earned, v_completed
  from public.orders
  where driver_id = v_uid and status = 'delivered';

  select coalesce(sum(amount), 0)
    into v_paid
  from public.driver_payouts
  where driver_id = v_uid and status = 'paid';

  select coalesce(sum(amount), 0)
    into v_pending
  from public.driver_payouts
  where driver_id = v_uid and status = 'pending';

  select coalesce(rating_avg, 0), coalesce(rating_count, 0)
    into v_rating, v_rating_count
  from public.profiles
  where id = v_uid;

  v_available := greatest(v_earned - v_paid - v_pending, 0);

  return jsonb_build_object(
    'total_earned', v_earned,
    'paid_out', v_paid,
    'pending_payout', v_pending,
    'available', v_available,
    'completed_deliveries', v_completed,
    'rating_avg', v_rating,
    'rating_count', v_rating_count,
    'min_payout', v_min,
    'eligible', (v_available >= v_min)
  );
end;
$$;

revoke execute on function public.get_my_driver_finance() from public, anon;
grant execute on function public.get_my_driver_finance() to authenticated;

-- 3. Driver requests payout of all available earnings (min 200 MAD)
create or replace function public.request_driver_payout()
returns public.driver_payouts
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_earned numeric(12,2) := 0;
  v_paid numeric(12,2) := 0;
  v_pending numeric(12,2) := 0;
  v_available numeric(12,2) := 0;
  v_min numeric(10,2) := 200.00;
  v_row public.driver_payouts%rowtype;
begin
  if v_uid is null then
    raise exception 'يرجى تسجيل الدخول أولاً';
  end if;

  if exists (
    select 1 from public.driver_payouts
    where driver_id = v_uid and status = 'pending'
  ) then
    raise exception 'لديك طلب تسليم أرباح قيد المراجعة بالفعل.';
  end if;

  select coalesce(sum(delivery_fee), 0)
    into v_earned
  from public.orders
  where driver_id = v_uid and status = 'delivered';

  select coalesce(sum(amount), 0)
    into v_paid
  from public.driver_payouts
  where driver_id = v_uid and status = 'paid';

  select coalesce(sum(amount), 0)
    into v_pending
  from public.driver_payouts
  where driver_id = v_uid and status = 'pending';

  v_available := greatest(v_earned - v_paid - v_pending, 0);

  if v_available < v_min then
    raise exception 'لا يمكن طلب تسليم الأرباح قبل بلوغ % د.م. رصيدك المتاح الآن % د.م.',
      v_min, round(v_available, 2);
  end if;

  insert into public.driver_payouts (driver_id, amount)
  values (v_uid, round(v_available, 2))
  returning * into v_row;

  return v_row;
end;
$$;

revoke execute on function public.request_driver_payout() from public, anon;
grant execute on function public.request_driver_payout() to authenticated;

-- 4. Admin processes a driver payout request (paid / rejected)
create or replace function public.admin_process_driver_payout(
  p_payout_id uuid,
  p_status text,
  p_admin_note text default ''
)
returns public.driver_payouts
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_row public.driver_payouts%rowtype;
  v_note text := trim(coalesce(p_admin_note, ''));
  v_status text := lower(trim(coalesce(p_status, '')));
begin
  if not public.is_platform_admin() then
    raise exception 'غير مصرح لك بإدارة طلبات تسليم الأرباح';
  end if;
  if v_status not in ('paid', 'rejected') then
    raise exception 'حالة غير صالحة';
  end if;

  select * into v_row from public.driver_payouts where id = p_payout_id for update;
  if not found then
    raise exception 'طلب تسليم الأرباح غير موجود';
  end if;
  if v_row.status <> 'pending' then
    raise exception 'تم معالجة هذا الطلب مسبقاً';
  end if;

  update public.driver_payouts
  set status = v_status,
      admin_note = v_note,
      processed_at = now(),
      processed_by = v_uid
  where id = p_payout_id
  returning * into v_row;

  insert into public.notifications (user_id, title, body)
  values (
    v_row.driver_id,
    case when v_status = 'paid' then 'تم تسليم أرباحك' else 'تم رفض طلب تسليم الأرباح' end,
    case
      when v_status = 'paid' then
        'تم تأكيد تسليم أرباحك بمبلغ ' || v_row.amount || ' د.م. شكراً لالتزامك!'
      else
        'تم رفض طلب تسليم الأرباح بمبلغ ' || v_row.amount || ' د.م.' ||
        case when v_note <> '' then ' السبب: ' || v_note else '' end
    end
  );

  return v_row;
end;
$$;

revoke execute on function public.admin_process_driver_payout(uuid, text, text) from public, anon;
grant execute on function public.admin_process_driver_payout(uuid, text, text) to authenticated;

-- 5. Customer can regenerate the delivery OTP (lost code / phone off)
create or replace function public.regenerate_delivery_otp(p_order_id uuid)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders%rowtype;
  v_code text;
begin
  if v_uid is null then
    raise exception 'يرجى تسجيل الدخول أولاً';
  end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'الطلب غير موجود';
  end if;
  if v_order.customer_id <> v_uid then
    raise exception 'غير مصرح لك بتجديد رمز هذا الطلب';
  end if;
  if v_order.status not in ('assigned', 'on_the_way', 'arrived') then
    raise exception 'لا يمكن تجديد رمز التسليم في حالة الطلب الحالية.';
  end if;

  v_code := lpad(floor(random() * 9000 + 1000)::text, 4, '0');

  insert into public.order_delivery_otps (order_id, otp_code, attempts, locked_until, verified_at)
  values (p_order_id, v_code, 0, null, null)
  on conflict (order_id) do update
    set otp_code = excluded.otp_code,
        attempts = 0,
        locked_until = null,
        verified_at = null;

  if v_order.driver_id is not null then
    insert into public.notifications (user_id, title, body, order_id)
    values (
      v_order.driver_id,
      'تم تجديد رمز التسليم للطلب ' || v_order.order_number,
      'طلب الزبون رمز تسليم جديداً. اطلب الرمز الجديد من الزبون عند التسليم.',
      v_order.id
    );
  end if;

  return v_code;
end;
$$;

revoke execute on function public.regenerate_delivery_otp(uuid) from public, anon;
grant execute on function public.regenerate_delivery_otp(uuid) to authenticated;


-- =====================================================================
-- FILE: supabase/seed.sql
-- =====================================================================
-- =====================================================================
-- YALLA EAT - Seed Categories (v2 - no coupons)
-- =====================================================================

insert into public.meal_categories (name, icon_name, sort_order) values
  ('برجر', 'lunch_dining', 1),
  ('بيتزا', 'local_pizza', 2),
  ('مشاوي', 'outdoor_grill', 3),
  ('أطباق مغربية', 'soup_kitchen', 4),
  ('سوشي وآسيوي', 'ramen_dining', 5),
  ('شاورما وسندويش', 'bakery_dining', 6),
  ('سلطات وصحية', 'eco', 7),
  ('حلويات', 'cake', 8),
  ('مشروبات', 'local_cafe', 9)
on conflict (name) do nothing;

-- =====================================================================
-- 6. ADMIN PROFILE (only if the admin auth account exists)
-- =====================================================================
insert into public.profiles (id, full_name, phone, email, role)
select id, 'مدير المنصة', '+212623422858', 'dev@anahamza.com', 'customer'
from auth.users
where lower(email) = 'dev@anahamza.com'
on conflict (id) do update
set email = 'dev@anahamza.com',
    full_name = coalesce(nullif(public.profiles.full_name, ''), 'مدير المنصة');

-- If no admin auth account exists yet, create it in
-- Supabase Dashboard -> Authentication -> Users -> Add user:
--   email: dev@anahamza.com  (mark email as confirmed)
-- then run the insert above again.

-- =====================================================================
-- 7. FINAL VERIFICATION
-- =====================================================================
select 'tables' as item, count(*)::text as value
from information_schema.tables where table_schema = 'public'
union all
select 'categories', count(*)::text from public.meal_categories
union all
select 'commission_percent', commission_percent::text from public.platform_settings where id = 1
union all
select 'ramadan_mode_enabled', ramadan_mode_enabled::text from public.platform_settings where id = 1
union all
select 'restaurants', count(*)::text from public.restaurants
union all
select 'orders', count(*)::text from public.orders;
