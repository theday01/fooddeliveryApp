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
