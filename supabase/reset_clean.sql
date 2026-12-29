-- =====================================================================
-- YALLA EAT - COMPLETE DATABASE RESET & CLEAN REBUILD
-- =====================================================================
-- WARNING: This script permanently deletes ALL public tables & data,
-- then rebuilds the clean v1-v8 schema with ZERO demo/seed restaurants,
-- meals, orders, reviews, favorites, reports, or cancellations.
-- Preserves:
--   - platform_settings (real CIH Bank details, 5% commission, WhatsApp)
--   - meal_categories (standard food category list)
--   - admin auth account (dev@anahamza.com)
--
-- Run in Supabase Dashboard -> SQL Editor on project (yallaeat).
-- =====================================================================

-- 1. Drop all public tables & enums
drop table if exists public.order_cancellations cascade;
drop table if exists public.wallet_transactions cascade;
drop table if exists public.wallet_topup_requests cascade;
drop table if exists public.favorites cascade;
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

drop type if exists public.order_status cascade;
drop type if exists public.user_role cascade;

-- 2. Remove all non-admin auth users (keeps dev@anahamza.com intact)
delete from auth.users where lower(email) <> 'dev@anahamza.com';

-- 3. Next, run these files IN ORDER in Supabase SQL Editor:
--      1. supabase/schema.sql
--      2. supabase/upgrade_v3.sql
--      3. supabase/upgrade_v4.sql
--      4. supabase/upgrade_v5.sql
--      5. supabase/upgrade_v6_admin.sql
--      6. supabase/upgrade_v7.sql
--      7. supabase/upgrade_v8.sql
--
--    And run this to re-create the admin profile row after schema.sql:
--      insert into public.profiles (id, full_name, phone, email, role)
--      select id, 'مدير المنصة', '+212623422858', 'dev@anahamza.com', 'customer'
--      from auth.users where lower(email) = 'dev@anahamza.com'
--      on conflict (id) do update set email = 'dev@anahamza.com';
