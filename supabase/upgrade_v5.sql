-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v5)
-- Run this in Supabase SQL Editor on project (yallaeat).
-- Changes:
--   1. Customer Favorites table (stores & meals) synced per account
--   2. Restaurant Wallet Balance (wallet_balance) + Platform Settings
--      (commission %, min active balance = 30 MAD, min top-up = 100 MAD,
--       Moroccan bank transfer info)
--   3. Manual Moroccan Bank Transfer Top-Up Requests + Audit Ledger
--   4. Automatic commission deduction when orders become 'delivered'
--   5. Block new orders server-side when restaurant wallet_balance <= 30 MAD
--      (restaurants can STILL add/edit meals even when balance <= 30 MAD)
--   6. Protect wallet_balance from direct client edits
--   7. Storage bucket 'topup-receipts' for transfer receipt images
-- =====================================================================

-- 1. Platform Settings (single-row config; edit your real RIB / WhatsApp / % here)
create table if not exists public.platform_settings (
  id integer primary key default 1 check (id = 1),
  commission_percent numeric(5,2) not null default 5.00 check (commission_percent between 0 and 50),
  min_active_balance numeric(10,2) not null default 30.00 check (min_active_balance >= 0),
  min_topup_amount numeric(10,2) not null default 100.00 check (min_topup_amount > 0),
  bank_account_holder text not null default 'MONSIEUR HAMZA SAADI',
  bank_name text not null default 'CIH Bank',
  bank_account_number text not null default '3684002211024200',
  bank_rib text not null default '230 374 3684002211024200 25',
  bank_iban text not null default 'MA64 2303 7436 8400 2211 0242 0025',
  bank_swift text not null default 'CIHMMAMC',
  support_whatsapp text not null default '+212623422858',
  updated_at timestamptz not null default now()
);

insert into public.platform_settings (id)
values (1)
on conflict (id) do nothing;

grant select on public.platform_settings to anon, authenticated;
alter table public.platform_settings enable row level security;

drop policy if exists "platform_settings_read_all" on public.platform_settings;
create policy "platform_settings_read_all" on public.platform_settings
  for select to anon, authenticated
  using (true);

-- 2. Add wallet_balance to restaurants
alter table public.restaurants
  add column if not exists wallet_balance numeric(10,2) not null default 0.00;

do $$ begin
  alter table public.restaurants
    add constraint restaurants_wallet_balance_non_negative check (wallet_balance >= 0);
exception when duplicate_object then null; end $$;

-- IMPORTANT:
-- By default, existing restaurants start with wallet_balance = 0.00 MAD,
-- so they will be paused from receiving orders until topped up above 30.00 MAD.
-- If you want to grant existing restaurants a starting balance, run manually:
-- update public.restaurants set wallet_balance = 100.00 where wallet_balance = 0.00;

-- Protect wallet_balance from direct client modification by authenticated users.
-- SECURITY DEFINER functions (approve_topup_request, deduct_order_commission) run
-- as the function owner (not 'authenticated'), so they can still update it.
create or replace function public.protect_restaurant_wallet_balance()
returns trigger
language plpgsql
as $$
begin
  if current_user = 'authenticated'
     and new.wallet_balance is distinct from old.wallet_balance then
    new.wallet_balance := old.wallet_balance;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protect_restaurant_wallet_balance on public.restaurants;
create trigger trg_protect_restaurant_wallet_balance
  before update on public.restaurants
  for each row execute function public.protect_restaurant_wallet_balance();

-- 3. Customer Favorites table (both restaurants & meals)
create table if not exists public.favorites (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  target_type text not null check (target_type in ('restaurant', 'meal')),
  target_id uuid not null,
  created_at timestamptz not null default now(),
  unique (user_id, target_type, target_id)
);

create index if not exists idx_favorites_user_type
  on public.favorites(user_id, target_type, created_at desc);

grant select, insert, delete on public.favorites to authenticated;
alter table public.favorites enable row level security;

drop policy if exists "favorites_select_own" on public.favorites;
create policy "favorites_select_own" on public.favorites
  for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists "favorites_insert_own" on public.favorites;
create policy "favorites_insert_own" on public.favorites
  for insert to authenticated
  with check (user_id = (select auth.uid()));

drop policy if exists "favorites_delete_own" on public.favorites;
create policy "favorites_delete_own" on public.favorites
  for delete to authenticated
  using (user_id = (select auth.uid()));

-- 4. Wallet Top-Up Requests (Manual Moroccan Bank Transfer)
create table if not exists public.wallet_topup_requests (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  requested_by uuid not null references public.profiles(id) on delete cascade,
  bank_name text not null,
  amount numeric(10,2) not null check (amount >= 100.00),
  transfer_reference text not null default '',
  receipt_url text,
  notes text not null default '',
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  admin_note text not null default '',
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists idx_topup_requests_restaurant
  on public.wallet_topup_requests(restaurant_id, created_at desc);
create index if not exists idx_topup_requests_status
  on public.wallet_topup_requests(status, created_at desc);

grant select, insert on public.wallet_topup_requests to authenticated;
alter table public.wallet_topup_requests enable row level security;

drop policy if exists "topup_requests_select_owner" on public.wallet_topup_requests;
create policy "topup_requests_select_owner" on public.wallet_topup_requests
  for select to authenticated
  using (
    exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
  );

drop policy if exists "topup_requests_insert_owner" on public.wallet_topup_requests;
create policy "topup_requests_insert_owner" on public.wallet_topup_requests
  for insert to authenticated
  with check (
    requested_by = (select auth.uid())
    and status = 'pending'
    and amount >= 100.00
    and exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
  );

-- 5. Wallet Transactions Ledger (read-only for restaurant owners)
create table if not exists public.wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  order_id uuid references public.orders(id) on delete set null,
  topup_request_id uuid references public.wallet_topup_requests(id) on delete set null,
  type text not null check (type in ('topup', 'commission', 'adjustment')),
  amount numeric(10,2) not null,
  balance_after numeric(10,2) not null,
  description text not null default '',
  created_at timestamptz not null default now()
);

create index if not exists idx_wallet_transactions_restaurant
  on public.wallet_transactions(restaurant_id, created_at desc);

create unique index if not exists idx_wallet_tx_unique_order_commission
  on public.wallet_transactions(order_id, type)
  where order_id is not null and type = 'commission';

grant select on public.wallet_transactions to authenticated;
alter table public.wallet_transactions enable row level security;

drop policy if exists "wallet_transactions_select_owner" on public.wallet_transactions;
create policy "wallet_transactions_select_owner" on public.wallet_transactions
  for select to authenticated
  using (
    exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.owner_id = (select auth.uid())
    )
  );

-- 6. Admin helper RPCs (run from Supabase SQL Editor or service_role)
-- Usage:
--   select public.approve_topup_request('<REQUEST_UUID>');
--   select public.reject_topup_request('<REQUEST_UUID>', 'الوصل غير واضح');
create or replace function public.approve_topup_request(p_request_id uuid)
returns numeric
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.wallet_topup_requests%rowtype;
  v_owner_id uuid;
  v_new_balance numeric(10,2);
begin
  select * into v_req
  from public.wallet_topup_requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'طلب التعبئة غير موجود';
  end if;

  if v_req.status <> 'pending' then
    raise exception 'تمت معالجة هذا الطلب مسبقاً';
  end if;

  update public.restaurants
  set wallet_balance = wallet_balance + v_req.amount
  where id = v_req.restaurant_id
  returning owner_id, wallet_balance into v_owner_id, v_new_balance;

  update public.wallet_topup_requests
  set status = 'approved',
      reviewed_at = now()
  where id = p_request_id;

  insert into public.wallet_transactions (
    restaurant_id, topup_request_id, type, amount, balance_after, description
  ) values (
    v_req.restaurant_id,
    v_req.id,
    'topup',
    v_req.amount,
    v_new_balance,
    'تعبئة رصيد عبر ' || v_req.bank_name
  );

  insert into public.notifications (user_id, title, body)
  values (
    v_owner_id,
    'تم قبول طلب تعبئة الرصيد',
    'تمت إضافة ' || v_req.amount || ' د.م إلى رصيد متجرك. رصيدك الحالي: ' || v_new_balance || ' د.م.'
  );

  return v_new_balance;
end;
$$;

revoke execute on function public.approve_topup_request(uuid) from public, anon, authenticated;

create or replace function public.reject_topup_request(
  p_request_id uuid,
  p_admin_note text default 'تعذر التحقق من التحويل البنكي'
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.wallet_topup_requests%rowtype;
  v_owner_id uuid;
begin
  select * into v_req
  from public.wallet_topup_requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'طلب التعبئة غير موجود';
  end if;

  if v_req.status <> 'pending' then
    raise exception 'تمت معالجة هذا الطلب مسبقاً';
  end if;

  select owner_id into v_owner_id
  from public.restaurants
  where id = v_req.restaurant_id;

  update public.wallet_topup_requests
  set status = 'rejected',
      admin_note = coalesce(p_admin_note, ''),
      reviewed_at = now()
  where id = p_request_id;

  insert into public.notifications (user_id, title, body)
  values (
    v_owner_id,
    'تم رفض طلب تعبئة الرصيد',
    'لم يُعتمد طلب التعبئة بمبلغ ' || v_req.amount || ' د.م. السبب: ' || coalesce(nullif(p_admin_note, ''), 'يرجى التواصل مع الدعم')
  );
end;
$$;

revoke execute on function public.reject_topup_request(uuid, text) from public, anon, authenticated;

-- 7. Automatic commission deduction when an order is marked 'delivered'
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

drop trigger if exists trg_orders_deduct_commission on public.orders;
create trigger trg_orders_deduct_commission
  after update of status on public.orders
  for each row execute function public.deduct_order_commission();

-- 8. Block new orders server-side when restaurant is closed OR balance <= min_active_balance (30 MAD)
drop policy if exists "orders_insert_customer" on public.orders;
create policy "orders_insert_customer" on public.orders
  for insert to authenticated
  with check (
    customer_id = (select auth.uid())
    and exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id
        and r.is_open = true
        and r.wallet_balance > coalesce(
          (select ps.min_active_balance from public.platform_settings ps where ps.id = 1),
          30.00
        )
    )
  );

-- 9. Storage bucket for bank transfer receipts
insert into storage.buckets (id, name, public)
values ('topup-receipts', 'topup-receipts', true)
on conflict (id) do nothing;

drop policy if exists "topup_receipts_public_read" on storage.objects;
create policy "topup_receipts_public_read" on storage.objects
  for select to anon, authenticated
  using (bucket_id = 'topup-receipts');

drop policy if exists "topup_receipts_auth_insert" on storage.objects;
create policy "topup_receipts_auth_insert" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'topup-receipts');

-- 10. Realtime publications
do $$ begin alter publication supabase_realtime add table public.favorites; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.wallet_topup_requests; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.wallet_transactions; exception when duplicate_object then null; end $$;
