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
