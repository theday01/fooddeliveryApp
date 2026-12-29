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
