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
