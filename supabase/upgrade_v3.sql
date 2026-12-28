-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v3)
-- Run this in Supabase SQL Editor on existing project (yallaeat).
-- Changes:
--   1. Fix fake default ratings (0.00 when no real reviews exist)
--   2. Recalculate real ratings strictly from public.reviews
--   3. Add public.reports table for user bug/issue/anything reports
-- =====================================================================

-- 1. Remove fake default ratings on restaurants, meals, profiles
alter table public.restaurants alter column rating_avg set default 0.00;
alter table public.meals       alter column rating_avg set default 0.00;
alter table public.profiles    alter column rating_avg set default 0.00;

-- 2. Fix rating trigger to return 0.00 when no reviews exist
create or replace function public.update_target_rating()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_target_type text;
  v_target_id uuid;
  v_avg numeric(3,2);
  v_cnt integer;
begin
  v_target_type := coalesce(new.target_type, old.target_type);
  v_target_id   := coalesce(new.target_id, old.target_id);

  select coalesce(round(avg(rating)::numeric, 2), 0.00), count(*)
  into v_avg, v_cnt
  from public.reviews
  where target_type = v_target_type and target_id = v_target_id;

  if v_target_type = 'restaurant' then
    update public.restaurants set rating_avg = v_avg, rating_count = v_cnt where id = v_target_id;
  elsif v_target_type = 'meal' then
    update public.meals set rating_avg = v_avg, rating_count = v_cnt where id = v_target_id;
  elsif v_target_type = 'driver' then
    update public.profiles set rating_avg = v_avg, rating_count = v_cnt where id = v_target_id;
  end if;

  return coalesce(new, old);
end;
$$;

revoke execute on function public.update_target_rating() from public;

drop trigger if exists trg_reviews_rating on public.reviews;
create trigger trg_reviews_rating
  after insert or update or delete on public.reviews
  for each row execute function public.update_target_rating();

-- 3. Recalculate ALL existing ratings strictly from verified rows in public.reviews
update public.restaurants r
set
  rating_avg = coalesce((
    select round(avg(rv.rating)::numeric, 2)
    from public.reviews rv
    where rv.target_type = 'restaurant' and rv.target_id = r.id
  ), 0.00),
  rating_count = (
    select count(*)
    from public.reviews rv
    where rv.target_type = 'restaurant' and rv.target_id = r.id
  );

update public.meals m
set
  rating_avg = coalesce((
    select round(avg(rv.rating)::numeric, 2)
    from public.reviews rv
    where rv.target_type = 'meal' and rv.target_id = m.id
  ), 0.00),
  rating_count = (
    select count(*)
    from public.reviews rv
    where rv.target_type = 'meal' and rv.target_id = m.id
  );

update public.profiles p
set
  rating_avg = coalesce((
    select round(avg(rv.rating)::numeric, 2)
    from public.reviews rv
    where rv.target_type = 'driver' and rv.target_id = p.id
  ), 0.00),
  rating_count = (
    select count(*)
    from public.reviews rv
    where rv.target_type = 'driver' and rv.target_id = p.id
  );

-- 4. User Reports table (report ANY issue in the app to the developer)
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid references public.profiles(id) on delete set null,
  reporter_role text not null default 'customer',
  category text not null,
  subject text not null default '',
  description text not null,
  contact_phone text not null default '',
  app_version text not null default '2.1.0',
  status text not null default 'open' check (status in ('open', 'in_review', 'resolved', 'closed')),
  created_at timestamptz not null default now()
);

create index if not exists idx_reports_created_at on public.reports(created_at desc);
create index if not exists idx_reports_reporter_id on public.reports(reporter_id);

grant insert, select on public.reports to authenticated;
alter table public.reports enable row level security;

drop policy if exists "reports_insert_own" on public.reports;
create policy "reports_insert_own" on public.reports
  for insert to authenticated
  with check (reporter_id is null or reporter_id = (select auth.uid()));

drop policy if exists "reports_select_own" on public.reports;
create policy "reports_select_own" on public.reports
  for select to authenticated
  using (reporter_id = (select auth.uid()));
