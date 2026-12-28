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
