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
