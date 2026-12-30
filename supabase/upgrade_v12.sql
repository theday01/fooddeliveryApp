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
