-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v10 - PRO, Referrals & Ramadan)
-- Changes:
--   1. Ramadan Mode settings (enabled, start/end dates) & pre-order slots
--   2. Referral system ("دعوة صديق") rewarding 25 MAD ONLY after the
--      invited store completes its FIRST delivered order (NOT signup/download)
--   3. Referral code auto-generation on public.profiles
--   4. Admin read policies for referrals
-- =====================================================================

-- 1. Extend platform_settings for Ramadan Mode & Referral Reward
alter table public.platform_settings
  add column if not exists ramadan_mode_enabled boolean not null default true;
alter table public.platform_settings
  add column if not exists ramadan_start_date timestamptz default now();
alter table public.platform_settings
  add column if not exists ramadan_end_date timestamptz default (now() + interval '45 days');
alter table public.platform_settings
  add column if not exists referral_reward_amount numeric(10,2) not null default 25.00 check (referral_reward_amount >= 0);

-- 2. Extend profiles with unique referral_code and earned referral_credit
alter table public.profiles
  add column if not exists referral_code text unique;
alter table public.profiles
  add column if not exists referral_credit numeric(10,2) not null default 0.00;

update public.profiles
set referral_code = 'YE-' || upper(substr(replace(id::text, '-', ''), 1, 6))
where referral_code is null or trim(referral_code) = '';

create or replace function public.ensure_profile_referral_code()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.referral_code is null or trim(new.referral_code) = '' then
    new.referral_code := 'YE-' || upper(substr(replace(new.id::text, '-', ''), 1, 6));
  end if;
  return new;
end;
$$;

drop trigger if exists trg_profiles_referral_code on public.profiles;
create trigger trg_profiles_referral_code
  before insert on public.profiles
  for each row execute function public.ensure_profile_referral_code();

-- 3. Extend restaurants with referral metadata
alter table public.restaurants
  add column if not exists referred_by_code text;
alter table public.restaurants
  add column if not exists referred_by_user_id uuid references public.profiles(id) on delete set null;
alter table public.restaurants
  add column if not exists referral_reward_paid boolean not null default false;

-- 4. Extend orders with Ramadan pre-order info
alter table public.orders
  add column if not exists is_ramadan_preorder boolean not null default false;
alter table public.orders
  add column if not exists preorder_slot text not null default '';

-- 5. Referrals audit table
create table if not exists public.referrals (
  id uuid primary key default gen_random_uuid(),
  referrer_id uuid not null references public.profiles(id) on delete cascade,
  referred_restaurant_id uuid not null unique references public.restaurants(id) on delete cascade,
  referral_code text not null,
  status text not null default 'pending' check (status in ('pending', 'rewarded')),
  reward_amount numeric(10,2) not null default 25.00,
  first_order_id uuid references public.orders(id) on delete set null,
  rewarded_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists idx_referrals_referrer on public.referrals(referrer_id, created_at desc);

grant select on public.referrals to authenticated;
alter table public.referrals enable row level security;

drop policy if exists "referrals_select_own_or_admin" on public.referrals;
create policy "referrals_select_own_or_admin" on public.referrals
  for select to authenticated
  using (
    public.is_platform_admin()
    or referrer_id = (select auth.uid())
  );

-- 6. Link a restaurant to its referrer code securely (called on restaurant signup)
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
  v_rest public.restaurants%rowtype;
  v_reward numeric(10,2) := 25.00;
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

  select id into v_referrer_id from public.profiles where upper(referral_code) = v_clean_code;
  if v_referrer_id is null or v_referrer_id = v_uid then
    return false;
  end if;

  select coalesce(referral_reward_amount, 25.00) into v_reward
  from public.platform_settings where id = 1;
  v_reward := coalesce(v_reward, 25.00);

  update public.restaurants
  set referred_by_code = v_clean_code,
      referred_by_user_id = v_referrer_id
  where id = p_restaurant_id;

  insert into public.referrals (
    referrer_id, referred_restaurant_id, referral_code, status, reward_amount
  ) values (
    v_referrer_id, p_restaurant_id, v_clean_code, 'pending', v_reward
  ) on conflict (referred_restaurant_id) do nothing;

  insert into public.notifications (user_id, title, body)
  values (
    v_referrer_id,
    'تم تسجيل متجر جديد عبر رمز دعوتك!',
    'سجّل المتجر "' || v_rest.name || '" باستخدام رمزك. ستحصل على مكافأة ' || v_reward || ' د.م فور إنجازه وتسليمه أول مبيعة بنجاح.'
  );

  return true;
end;
$$;

revoke execute on function public.register_restaurant_referral(uuid, text) from public, anon;
grant execute on function public.register_restaurant_referral(uuid, text) to authenticated;

-- 7. Trigger: Grant referral reward STRICTLY after the referred restaurant completes its FIRST delivered order
create or replace function public.process_referral_on_first_sale()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rest public.restaurants%rowtype;
  v_reward numeric(10,2) := 25.00;
  v_ref_rest_id uuid;
  v_new_balance numeric(10,2);
begin
  if new.status = 'delivered' and (old.status is distinct from 'delivered') then
    select * into v_rest from public.restaurants where id = new.restaurant_id for update;
    if found and v_rest.referred_by_user_id is not null and v_rest.referral_reward_paid = false then
      select coalesce(referral_reward_amount, 25.00) into v_reward
      from public.platform_settings where id = 1;
      v_reward := coalesce(v_reward, 25.00);

      update public.restaurants
      set referral_reward_paid = true
      where id = v_rest.id;

      update public.referrals
      set status = 'rewarded',
          first_order_id = new.id,
          reward_amount = v_reward,
          rewarded_at = now()
      where referred_restaurant_id = v_rest.id;

      -- Credit referrer's profile referral_credit
      update public.profiles
      set referral_credit = referral_credit + v_reward
      where id = v_rest.referred_by_user_id;

      -- Also credit referrer's restaurant wallet if they own a restaurant
      select id into v_ref_rest_id
      from public.restaurants
      where owner_id = v_rest.referred_by_user_id
      limit 1;

      if v_ref_rest_id is not null then
        update public.restaurants
        set wallet_balance = wallet_balance + v_reward
        where id = v_ref_rest_id
        returning wallet_balance into v_new_balance;

        insert into public.wallet_transactions (
          restaurant_id, order_id, type, amount, balance_after, description
        ) values (
          v_ref_rest_id,
          new.id,
          'adjustment',
          v_reward,
          v_new_balance,
          'مكافأة دعوة متجر: ' || v_rest.name || ' (أول مبيعة مكتملة)'
        );
      end if;

      insert into public.notifications (user_id, title, body, order_id)
      values (
        v_rest.referred_by_user_id,
        'مبروك! ربحت مكافأة دعوة صديق (' || v_reward || ' د.م)',
        'أنجز المتجر "' || v_rest.name || '" أول مبيعة مُسلَّمة بنجاح، وتمت إضافة ' || v_reward || ' د.م إلى رصيدك.',
        new.id
      );
    end if;
  end if;

  return new;
end;
$$;

revoke execute on function public.process_referral_on_first_sale() from public, anon, authenticated;

drop trigger if exists trg_orders_referral_first_sale on public.orders;
create trigger trg_orders_referral_first_sale
  after update of status on public.orders
  for each row execute function public.process_referral_on_first_sale();

-- Protect referral columns on restaurants from client update (column privilege already revoked in v9)
-- Protect referral_credit on profiles from client direct edit
create or replace function public.protect_profile_referral_credit()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if current_user = 'authenticated' and not public.is_platform_admin() then
    new.referral_credit := old.referral_credit;
    new.referral_code   := old.referral_code;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protect_profile_referral_credit on public.profiles;
create trigger trg_protect_profile_referral_credit
  before update on public.profiles
  for each row execute function public.protect_profile_referral_credit();

do $$ begin alter publication supabase_realtime add table public.referrals; exception when duplicate_object then null; end $$;
