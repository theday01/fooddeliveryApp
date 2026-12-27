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
