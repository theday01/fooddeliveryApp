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
