-- =====================================================================
-- YALLA EAT - Supabase Database Schema (v2)
-- Platform: Food Delivery for Large Restaurants (Customer, Driver, Restaurant)
-- Currency: MAD (د.م) | Default City: Casablanca (33.5731, -7.5898)
-- Features: Multi-image meals, multi-dialect search keywords, verified reviews,
--           saved user location, live driver tracking, shared delivery confirmation.
--           (No coupons system in v2.)
-- =====================================================================

create extension if not exists "pgcrypto";

do $$ begin
  create type public.user_role as enum ('customer', 'driver', 'restaurant');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.order_status as enum (
    'pending',
    'confirmed',
    'preparing',
    'ready_for_pickup',
    'assigned',
    'on_the_way',
    'arrived',
    'delivered',
    'cancelled'
  );
exception when duplicate_object then null; end $$;

-- Profiles (linked 1:1 to auth.users)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  phone text not null default '',
  email text,
  role public.user_role not null default 'customer',
  avatar_url text,
  is_driver_online boolean not null default false,
  default_address text,
  default_lat double precision,
  default_lng double precision,
  rating_avg numeric(3,2) not null default 0.00,
  rating_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Restaurants
create table if not exists public.restaurants (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  description text not null default '',
  phone text not null default '',
  address text not null default 'الدار البيضاء',
  latitude double precision not null default 33.5731,
  longitude double precision not null default -7.5898,
  image_url text,
  cover_url text,
  search_keywords text[] not null default '{}',
  is_open boolean not null default true,
  delivery_fee numeric(10,2) not null default 15.00,
  avg_prep_minutes integer not null default 25,
  rating_avg numeric(3,2) not null default 0.00,
  rating_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_restaurants_owner_id on public.restaurants(owner_id);
create index if not exists idx_restaurants_is_open on public.restaurants(is_open);
create index if not exists idx_restaurants_search_keywords on public.restaurants using gin (search_keywords);

-- Meal Categories
create table if not exists public.meal_categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  icon_name text not null default 'restaurant',
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

-- Meals (multi-image gallery + multi-dialect keywords)
create table if not exists public.meals (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  category_id uuid references public.meal_categories(id) on delete set null,
  name text not null,
  description text not null default '',
  price numeric(10,2) not null check (price >= 0),
  discount_percent integer not null default 0 check (discount_percent between 0 and 90),
  image_url text,
  image_urls text[] not null default '{}',
  search_keywords text[] not null default '{}',
  prep_minutes integer not null default 20,
  is_available boolean not null default true,
  is_featured boolean not null default false,
  rating_avg numeric(3,2) not null default 0.00,
  rating_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_meals_restaurant_id on public.meals(restaurant_id);
create index if not exists idx_meals_category_id on public.meals(category_id);
create index if not exists idx_meals_available on public.meals(is_available) where is_available = true;
create index if not exists idx_meals_search_keywords on public.meals using gin (search_keywords);

-- Orders (Cash On Delivery only)
create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text not null unique default ('YE-' || lpad(floor(random() * 900000 + 100000)::text, 6, '0')),
  customer_id uuid not null references public.profiles(id) on delete restrict,
  restaurant_id uuid not null references public.restaurants(id) on delete restrict,
  driver_id uuid references public.profiles(id) on delete set null,
  status public.order_status not null default 'pending',
  delivery_address text not null,
  delivery_lat double precision not null default 33.5731,
  delivery_lng double precision not null default -7.5898,
  customer_phone text not null default '',
  notes text not null default '',
  subtotal numeric(10,2) not null check (subtotal >= 0),
  delivery_fee numeric(10,2) not null default 15.00 check (delivery_fee >= 0),
  discount_amount numeric(10,2) not null default 0 check (discount_amount >= 0),
  total numeric(10,2) not null check (total >= 0),
  payment_method text not null default 'cash_on_delivery' check (payment_method = 'cash_on_delivery'),
  confirmed_by_role public.user_role,
  confirmed_at timestamptz,
  customer_rated boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_orders_customer_id on public.orders(customer_id);
create index if not exists idx_orders_restaurant_id on public.orders(restaurant_id);
create index if not exists idx_orders_driver_id on public.orders(driver_id);
create index if not exists idx_orders_status on public.orders(status);
create index if not exists idx_orders_created_at on public.orders(created_at desc);

-- Order Items
create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  meal_id uuid references public.meals(id) on delete set null,
  meal_name text not null,
  unit_price numeric(10,2) not null check (unit_price >= 0),
  quantity integer not null check (quantity > 0),
  line_total numeric(10,2) not null check (line_total >= 0)
);

create index if not exists idx_order_items_order_id on public.order_items(order_id);

-- Live Driver Locations
create table if not exists public.driver_locations (
  driver_id uuid primary key references public.profiles(id) on delete cascade,
  order_id uuid references public.orders(id) on delete set null,
  latitude double precision not null,
  longitude double precision not null,
  heading double precision not null default 0,
  updated_at timestamptz not null default now()
);

create index if not exists idx_driver_locations_order_id on public.driver_locations(order_id);

-- Verified Reviews (Anti-fake: strictly tied to delivered orders, unique per order+target)
create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  reviewer_id uuid not null references public.profiles(id) on delete cascade,
  target_type text not null check (target_type in ('restaurant', 'meal', 'driver')),
  target_id uuid not null,
  rating integer not null check (rating between 1 and 5),
  comment text not null default '',
  is_verified boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists idx_reviews_target on public.reviews(target_type, target_id);
create index if not exists idx_reviews_reviewer on public.reviews(reviewer_id);
create unique index if not exists idx_reviews_unique_order_target
  on public.reviews (reviewer_id, order_id, target_type, target_id);

-- Notifications
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  body text not null,
  order_id uuid references public.orders(id) on delete cascade,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_notifications_user_id on public.notifications(user_id, created_at desc);

-- User Reports (report anything in the app directly to developer)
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

-- Triggers
create or replace function public.handle_updated_at()
returns trigger
language plpgsql
security invoker
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at before update on public.profiles
  for each row execute function public.handle_updated_at();

drop trigger if exists trg_restaurants_updated_at on public.restaurants;
create trigger trg_restaurants_updated_at before update on public.restaurants
  for each row execute function public.handle_updated_at();

drop trigger if exists trg_meals_updated_at on public.meals;
create trigger trg_meals_updated_at before update on public.meals
  for each row execute function public.handle_updated_at();

drop trigger if exists trg_orders_updated_at on public.orders;
create trigger trg_orders_updated_at before update on public.orders
  for each row execute function public.handle_updated_at();

-- Order notification trigger
create or replace function public.notify_order_event()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_owner_id uuid;
  v_title text;
  v_body text;
begin
  select owner_id into v_owner_id from public.restaurants where id = new.restaurant_id;

  if tg_op = 'INSERT' then
    if v_owner_id is not null then
      insert into public.notifications (user_id, title, body, order_id)
      values (v_owner_id, 'طلب جديد ' || new.order_number, 'تم استلام طلب جديد بقيمة ' || new.total || ' د.م', new.id);
    end if;
    insert into public.notifications (user_id, title, body, order_id)
    values (new.customer_id, 'تم إرسال طلبك ' || new.order_number, 'طلبك الآن بانتظار تأكيد المطعم', new.id);
    return new;
  end if;

  if old.status is distinct from new.status then
    case new.status
      when 'confirmed' then
        v_title := 'تم قبول الطلب ' || new.order_number;
        v_body := 'بدأ المطعم بمراجعة طلبك وتجهيزه.';
      when 'preparing' then
        v_title := 'جاري تحضير الطلب ' || new.order_number;
        v_body := 'يتم الآن تحضير وجباتك الطازجة.';
      when 'ready_for_pickup' then
        v_title := 'الطلب جاهز للاستلام ' || new.order_number;
        v_body := 'الطلب جاهز وبانتظار أحد عمال التوصيل.';
      when 'assigned' then
        v_title := 'تم تعيين عامل توصيل ' || new.order_number;
        v_body := 'قبل أحد عمال التوصيل طلبك وهو في طريقه إلى المطعم.';
      when 'on_the_way' then
        v_title := 'الطلب في الطريق إليك ' || new.order_number;
        v_body := 'يمكنك الآن تتبع السائق مباشرة على الخريطة.';
      when 'arrived' then
        v_title := 'وصل عامل التوصيل ' || new.order_number;
        v_body := 'الطلب أمام عنوانك. يرجى تأكيد الاستلام.';
      when 'delivered' then
        v_title := 'تم تسليم الطلب ' || new.order_number;
        v_body := case
          when new.confirmed_by_role = 'customer' then 'تم تأكيد الاستلام من طرف الزبون. بالصحة والعافية!'
          when new.confirmed_by_role = 'driver' then 'تم تأكيد التسليم من طرف عامل التوصيل.'
          else 'اكتمل تسليم الطلب بنجاح.'
        end;
      when 'cancelled' then
        v_title := 'تم إلغاء الطلب ' || new.order_number;
        v_body := 'تم إلغاء هذا الطلب.';
      else
        v_title := null;
    end case;

    if v_title is not null then
      insert into public.notifications (user_id, title, body, order_id)
      values (new.customer_id, v_title, v_body, new.id);

      if v_owner_id is not null and new.status in ('assigned', 'on_the_way', 'delivered', 'cancelled') then
        insert into public.notifications (user_id, title, body, order_id)
        values (v_owner_id, v_title, v_body, new.id);
      end if;

      if new.driver_id is not null and new.status in ('delivered', 'cancelled') then
        insert into public.notifications (user_id, title, body, order_id)
        values (new.driver_id, v_title, v_body, new.id);
      end if;
    end if;
  end if;

  return new;
end;
$$;

revoke execute on function public.notify_order_event() from public;

drop trigger if exists trg_orders_notify on public.orders;
create trigger trg_orders_notify
  after insert or update on public.orders
  for each row execute function public.notify_order_event();

-- Rating recalculation trigger
create or replace function public.update_target_rating()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_avg numeric(3,2);
  v_cnt integer;
begin
  select coalesce(round(avg(rating)::numeric, 2), 0.00), count(*)
  into v_avg, v_cnt
  from public.reviews
  where target_type = new.target_type and target_id = new.target_id;

  if new.target_type = 'restaurant' then
    update public.restaurants set rating_avg = v_avg, rating_count = v_cnt where id = new.target_id;
  elsif new.target_type = 'meal' then
    update public.meals set rating_avg = v_avg, rating_count = v_cnt where id = new.target_id;
  elsif new.target_type = 'driver' then
    update public.profiles set rating_avg = v_avg, rating_count = v_cnt where id = new.target_id;
  end if;

  return new;
end;
$$;

revoke execute on function public.update_target_rating() from public;

drop trigger if exists trg_reviews_rating on public.reviews;
create trigger trg_reviews_rating
  after insert on public.reviews
  for each row execute function public.update_target_rating();

-- Grants
grant usage on schema public to anon, authenticated;
grant select on public.restaurants, public.meal_categories, public.meals, public.reviews to anon, authenticated;
grant select, insert, update on public.profiles to authenticated;
grant insert, update, delete on public.restaurants, public.meals to authenticated;
grant select, insert, update on public.orders, public.order_items to authenticated;
grant select, insert, update, delete on public.driver_locations to authenticated;
grant insert on public.reviews to authenticated;
grant select, update on public.notifications to authenticated;

-- RLS
alter table public.profiles enable row level security;
alter table public.restaurants enable row level security;
alter table public.meal_categories enable row level security;
alter table public.meals enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.driver_locations enable row level security;
alter table public.reviews enable row level security;
alter table public.notifications enable row level security;

-- Profiles
drop policy if exists "profiles_select_authenticated" on public.profiles;
create policy "profiles_select_authenticated" on public.profiles
  for select to authenticated using (true);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own" on public.profiles
  for insert to authenticated with check ((select auth.uid()) = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- Restaurants
drop policy if exists "restaurants_select_public" on public.restaurants;
create policy "restaurants_select_public" on public.restaurants
  for select to anon, authenticated using (true);

drop policy if exists "restaurants_insert_owner" on public.restaurants;
create policy "restaurants_insert_owner" on public.restaurants
  for insert to authenticated with check ((select auth.uid()) = owner_id);

drop policy if exists "restaurants_update_owner" on public.restaurants;
create policy "restaurants_update_owner" on public.restaurants
  for update to authenticated using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);

drop policy if exists "restaurants_delete_owner" on public.restaurants;
create policy "restaurants_delete_owner" on public.restaurants
  for delete to authenticated using ((select auth.uid()) = owner_id);

-- Categories
drop policy if exists "categories_select_public" on public.meal_categories;
create policy "categories_select_public" on public.meal_categories
  for select to anon, authenticated using (true);

-- Meals
drop policy if exists "meals_select_public" on public.meals;
create policy "meals_select_public" on public.meals
  for select to anon, authenticated using (true);

drop policy if exists "meals_insert_owner" on public.meals;
create policy "meals_insert_owner" on public.meals
  for insert to authenticated
  with check (exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner_id = (select auth.uid())));

drop policy if exists "meals_update_owner" on public.meals;
create policy "meals_update_owner" on public.meals
  for update to authenticated
  using (exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner_id = (select auth.uid())))
  with check (exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner_id = (select auth.uid())));

drop policy if exists "meals_delete_owner" on public.meals;
create policy "meals_delete_owner" on public.meals
  for delete to authenticated
  using (exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner_id = (select auth.uid())));

-- Orders
drop policy if exists "orders_select_participant_or_available" on public.orders;
create policy "orders_select_participant_or_available" on public.orders
  for select to authenticated
  using (
    customer_id = (select auth.uid())
    or driver_id = (select auth.uid())
    or exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner_id = (select auth.uid()))
    or (driver_id is null and status in ('pending', 'confirmed', 'preparing', 'ready_for_pickup'))
  );

drop policy if exists "orders_insert_customer" on public.orders;
create policy "orders_insert_customer" on public.orders
  for insert to authenticated with check (customer_id = (select auth.uid()));

drop policy if exists "orders_update_participants" on public.orders;
create policy "orders_update_participants" on public.orders
  for update to authenticated
  using (
    customer_id = (select auth.uid())
    or driver_id = (select auth.uid())
    or (driver_id is null and status in ('ready_for_pickup', 'preparing', 'confirmed'))
    or exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner_id = (select auth.uid()))
  )
  with check (
    customer_id = (select auth.uid())
    or driver_id = (select auth.uid())
    or exists (select 1 from public.restaurants r where r.id = restaurant_id and r.owner_id = (select auth.uid()))
  );

-- Order items
drop policy if exists "order_items_select_visible_order" on public.order_items;
create policy "order_items_select_visible_order" on public.order_items
  for select to authenticated
  using (
    exists (
      select 1 from public.orders o
      where o.id = order_id
        and (
          o.customer_id = (select auth.uid())
          or o.driver_id = (select auth.uid())
          or (o.driver_id is null and o.status in ('pending', 'confirmed', 'preparing', 'ready_for_pickup'))
          or exists (select 1 from public.restaurants r where r.id = o.restaurant_id and r.owner_id = (select auth.uid()))
        )
    )
  );

drop policy if exists "order_items_insert_customer" on public.order_items;
create policy "order_items_insert_customer" on public.order_items
  for insert to authenticated
  with check (exists (select 1 from public.orders o where o.id = order_id and o.customer_id = (select auth.uid())));

-- Driver locations
drop policy if exists "driver_locations_select_authenticated" on public.driver_locations;
create policy "driver_locations_select_authenticated" on public.driver_locations
  for select to authenticated
  using (
    driver_id = (select auth.uid())
    or exists (
      select 1 from public.orders o
      where o.driver_id = driver_locations.driver_id
        and (
          o.customer_id = (select auth.uid())
          or exists (select 1 from public.restaurants r where r.id = o.restaurant_id and r.owner_id = (select auth.uid()))
        )
    )
  );

drop policy if exists "driver_locations_upsert_own" on public.driver_locations;
create policy "driver_locations_upsert_own" on public.driver_locations
  for all to authenticated using (driver_id = (select auth.uid())) with check (driver_id = (select auth.uid()));

-- Verified Reviews (Anti-fake)
drop policy if exists "reviews_select_public" on public.reviews;
create policy "reviews_select_public" on public.reviews
  for select to anon, authenticated using (true);

drop policy if exists "reviews_insert_verified_order" on public.reviews;
create policy "reviews_insert_verified_order" on public.reviews
  for insert to authenticated
  with check (
    reviewer_id = (select auth.uid())
    and exists (
      select 1 from public.orders o
      where o.id = order_id
        and o.customer_id = (select auth.uid())
        and o.status = 'delivered'
        and (
          (target_type = 'restaurant' and o.restaurant_id = target_id)
          or (target_type = 'driver' and o.driver_id = target_id)
          or (
            target_type = 'meal'
            and exists (
              select 1 from public.order_items oi
              where oi.order_id = o.id and oi.meal_id = target_id
            )
          )
        )
    )
  );

-- Notifications
drop policy if exists "notifications_select_own" on public.notifications;
create policy "notifications_select_own" on public.notifications
  for select to authenticated using (user_id = (select auth.uid()));

drop policy if exists "notifications_update_own" on public.notifications;
create policy "notifications_update_own" on public.notifications
  for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- Storage Bucket
insert into storage.buckets (id, name, public)
values ('meal-images', 'meal-images', true)
on conflict (id) do nothing;

drop policy if exists "meal_images_public_read" on storage.objects;
create policy "meal_images_public_read" on storage.objects
  for select to anon, authenticated using (bucket_id = 'meal-images');

drop policy if exists "meal_images_auth_insert" on storage.objects;
create policy "meal_images_auth_insert" on storage.objects
  for insert to authenticated with check (bucket_id = 'meal-images');

drop policy if exists "meal_images_auth_update" on storage.objects;
create policy "meal_images_auth_update" on storage.objects
  for update to authenticated using (bucket_id = 'meal-images' and owner = (select auth.uid())) with check (bucket_id = 'meal-images' and owner = (select auth.uid()));

-- Realtime
do $$ begin alter publication supabase_realtime add table public.orders; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.meals; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.driver_locations; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.notifications; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.restaurants; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.reviews; exception when duplicate_object then null; end $$;
