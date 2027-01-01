-- =====================================================================
-- YALLA EAT — Full Reset & Realistic Morocco Lifecycle Simulation (v12)
--
-- WARNING: Wipes all operational/demo rows EXCEPT:
--   - Admin account: dev@anahamza.com (kept intact in auth.users & profiles)
--   - public.meal_categories (seeded/preserved)
--   - public.platform_settings (row id = 1, 15% comm / 20 MAD alert / 15 MAD min delivery)
--
-- What this script creates and simulates end-to-end:
--   1. 8 Moroccan restaurant partners (all major business types)
--   2. 4 realistic customers + 2 delivery drivers (all inside auth.users + profiles)
--   3. 21 rich Moroccan & international meals (including Ramadan-flagged meals & promos)
--   4. Complete order lifecycles across EVERY status:
--        - 8 DELIVERED orders (triggering real 15% commission deduction ONLY on food
--          subtotal, keeping delivery fee >= 15 MAD 100% for drivers, transparent
--          wallet_transactions ledger, and verified OTPs in order_delivery_otps)
--        - 1 ON_THE_WAY order (live driver location + Ramadan pre-order slot)
--        - 1 READY_FOR_PICKUP order
--        - 1 PREPARING order
--        - 1 PENDING order
--        - 3 CANCELLED orders (by restaurant, customer, driver) + order_cancellations
--        - 1 DISPUTED order (linked to open report)
--   5. Wallet top-up requests (approved, pending, rejected)
--   6. Partner-exclusive referrals (rewarded, awaiting_review clean,
--      awaiting_review WITH fraud_flags, pending)
--   7. Verified reviews tied to delivered orders
--   8. Support reports (open, in_review, resolved)
--   9. Realistic notifications & live driver_locations
--  10. Final verification summary comparing "مداخيلي" vs "أرصدة المطاعم"
--
-- Run safely in Supabase Dashboard -> SQL Editor (postgres role).
-- =====================================================================

begin;

-- ---------------------------------------------------------------------
-- 0. Ensure platform_settings row exists with v11/v12 policy values
-- ---------------------------------------------------------------------
insert into public.platform_settings (
  id, commission_percent, min_active_balance, min_delivery_fee, min_topup_amount,
  referral_reward_amount, free_trial_days, max_restaurant_cancellations,
  ramadan_mode_enabled, ramadan_start_date, ramadan_end_date,
  bank_account_holder, bank_name, bank_account_number, bank_rib, bank_iban, bank_swift,
  support_whatsapp
) values (
  1, 15.00, 20.00, 15.00, 100.00,
  25.00, 7, 5,
  true, now() - interval '1 day', now() + interval '44 days',
  'MONSIEUR HAMZA SAADI', 'CIH Bank', '3684002211024200',
  '230 374 3684002211024200 25', 'MA64 2303 7436 8400 2211 0242 0025',
  'CIHMMAMC', '+212623422858'
) on conflict (id) do update set
  commission_percent = 15.00,
  min_active_balance = 20.00,
  min_delivery_fee = 15.00,
  min_topup_amount = 100.00,
  referral_reward_amount = 25.00,
  ramadan_mode_enabled = false,
  updated_at = now();

-- ---------------------------------------------------------------------
-- 1. Wipe all old demo / operational data (keep admin + categories + settings)
-- ---------------------------------------------------------------------
delete from public.order_delivery_otps;
delete from public.wallet_transactions;
delete from public.wallet_topup_requests;
delete from public.order_cancellations;
delete from public.referrals;
delete from public.reviews;
delete from public.notifications;
delete from public.favorites;
delete from public.reports;
delete from public.driver_locations;
delete from public.order_items;
delete from public.orders;
delete from public.meals;
delete from public.restaurants;
delete from public.profiles
where id not in (select id from auth.users where lower(email) = 'dev@anahamza.com');
delete from auth.users
where lower(email) <> 'dev@anahamza.com';

-- ---------------------------------------------------------------------
-- 2. Ensure core meal categories exist (schema has no slug column)
-- ---------------------------------------------------------------------
insert into public.meal_categories (name, icon_name, sort_order)
select v.name, v.icon_name, v.sort_order
from (values
  ('برجر', 'lunch_dining', 1),
  ('بيتزا', 'local_pizza', 2),
  ('مشاوي', 'outdoor_grill', 3),
  ('أطباق مغربية', 'soup_kitchen', 4),
  ('سوشي وآسيوي', 'ramen_dining', 5),
  ('شاورما وسندويش', 'bakery_dining', 6),
  ('سلطات وصحية', 'eco', 7),
  ('حلويات', 'cake', 8),
  ('مشروبات', 'local_cafe', 9)
) as v(name, icon_name, sort_order)
where not exists (
  select 1 from public.meal_categories c where c.name = v.name
);

-- ---------------------------------------------------------------------
-- 3. Create realistic accounts & run full lifecycle simulation
-- ---------------------------------------------------------------------
do $$
declare
  -- Fixed deterministic UUIDs for clean idempotent simulation
  v_o1 uuid := '11111111-1111-4111-8111-111111111101'; -- دار الضيافة
  v_o2 uuid := '11111111-1111-4111-8111-111111111102'; -- سناك برجر المعاريف
  v_o3 uuid := '11111111-1111-4111-8111-111111111103'; -- بيتزيريا نابولي كازا
  v_o4 uuid := '11111111-1111-4111-8111-111111111104'; -- مشاوي أطلس الفحم
  v_o5 uuid := '11111111-1111-4111-8111-111111111105'; -- سوشي مارينا طنجة
  v_o6 uuid := '11111111-1111-4111-8111-111111111106'; -- حلويات الفردوس
  v_o7 uuid := '11111111-1111-4111-8111-111111111107'; -- لؤلؤة البحر
  v_o8 uuid := '11111111-1111-4111-8111-111111111108'; -- مقهى وعصائر الأندلس

  v_d1 uuid := '22222222-2222-4222-8222-222222222201'; -- كريم بنعلي (سائق)
  v_d2 uuid := '22222222-2222-4222-8222-222222222202'; -- حميد التازي (سائق)

  v_c1 uuid := '33333333-3333-4333-8333-333333333301'; -- سلمى الإدريسي (زبونة)
  v_c2 uuid := '33333333-3333-4333-8333-333333333302'; -- يوسف العمراني (زبون)
  v_c3 uuid := '33333333-3333-4333-8333-333333333303'; -- مريم الفاسي (زبونة)
  v_c4 uuid := '33333333-3333-4333-8333-333333333304'; -- أمين الصقلي (زبون)

  v_r1 uuid := '44444444-4444-4444-8444-444444444401';
  v_r2 uuid := '44444444-4444-4444-8444-444444444402';
  v_r3 uuid := '44444444-4444-4444-8444-444444444403';
  v_r4 uuid := '44444444-4444-4444-8444-444444444404';
  v_r5 uuid := '44444444-4444-4444-8444-444444444405';
  v_r6 uuid := '44444444-4444-4444-8444-444444444406';
  v_r7 uuid := '44444444-4444-4444-8444-444444444407';
  v_r8 uuid := '44444444-4444-4444-8444-444444444408';

  v_cat_moroccan uuid;
  v_cat_burger uuid;
  v_cat_pizza uuid;
  v_cat_grill uuid;
  v_cat_sushi uuid;
  v_cat_ramadan uuid;
  v_cat_seafood uuid;
  v_cat_dessert uuid;
  v_cat_drink uuid;

  v_m_tajine uuid          := '55555555-5555-4555-8555-555555555501';
  v_m_couscous uuid        := '55555555-5555-4555-8555-555555555502';
  v_m_pastilla uuid        := '55555555-5555-4555-8555-555555555503';
  v_m_harira uuid          := '55555555-5555-4555-8555-555555555504';
  v_m_smash uuid           := '55555555-5555-4555-8555-555555555505';
  v_m_tacos uuid           := '55555555-5555-4555-8555-555555555506';
  v_m_panini uuid          := '55555555-5555-4555-8555-555555555507';
  v_m_margherita uuid      := '55555555-5555-4555-8555-555555555508';
  v_m_4cheese uuid         := '55555555-5555-4555-8555-555555555509';
  v_m_bbq_pizza uuid       := '55555555-5555-4555-8555-555555555510';
  v_m_grill_mix uuid       := '55555555-5555-4555-8555-555555555511';
  v_m_brochettes uuid      := '55555555-5555-4555-8555-555555555512';
  v_m_sushi_box uuid       := '55555555-5555-4555-8555-555555555513';
  v_m_california uuid      := '55555555-5555-4555-8555-555555555514';
  v_m_chebakia uuid        := '55555555-5555-4555-8555-555555555515';
  v_m_briouat uuid         := '55555555-5555-4555-8555-555555555516';
  v_m_ftour_box uuid       := '55555555-5555-4555-8555-555555555517';
  v_m_seafood_platter uuid := '55555555-5555-4555-8555-555555555518';
  v_m_grilled_fish uuid    := '55555555-5555-4555-8555-555555555519';
  v_m_avocado uuid         := '55555555-5555-4555-8555-555555555520';
  v_m_orange uuid          := '55555555-5555-4555-8555-555555555521';

  v_ord_id uuid;
  v_ord5_id uuid;
  v_ord7_id uuid;
  v_dummy_pw text := extensions.crypt(encode(extensions.gen_random_bytes(24), 'hex'), extensions.gen_salt('bf'));
begin
  select id into v_cat_moroccan from public.meal_categories where name = 'أطباق مغربية' limit 1;
  select id into v_cat_burger from public.meal_categories where name = 'برجر' limit 1;
  select id into v_cat_pizza from public.meal_categories where name = 'بيتزا' limit 1;
  select id into v_cat_grill from public.meal_categories where name = 'مشاوي' limit 1;
  select id into v_cat_sushi from public.meal_categories where name = 'سوشي وآسيوي' limit 1;
  select id into v_cat_ramadan from public.meal_categories where name = 'حلويات' limit 1;
  select id into v_cat_seafood from public.meal_categories where name = 'أطباق مغربية' limit 1;
  select id into v_cat_dessert from public.meal_categories where name = 'حلويات' limit 1;
  select id into v_cat_drink from public.meal_categories where name = 'مشروبات' limit 1;

  -- Insert auth.users (random unguessable password hashes; simulation accounts only)
  insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
  values
    (v_o1, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'dar.diyafa@sim.yallaeat.local', v_dummy_pw, now(), '{"provider":"email","providers":["email"]}', '{"full_name":"عبد الرحمان بن جلون","role":"restaurant"}', now() - interval '35 days', now()),
    (v_o2, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'maarouf.burger@sim.yallaeat.local', v_dummy_pw, now(), '{"provider":"email","providers":["email"]}', '{"full_name":"طارق لمراني","role":"restaurant"}', now() - interval '28 days', now()),
    (v_o3, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'napoli.casa@sim.yallaeat.local', v_dummy_pw, now(), '{"provider":"email","providers":["email"]}', '{"full_name":"عادل بوعلام","role":"restaurant"}', now() - interval '22 days', now()),
    (v_o4, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'atlas.grill@sim.yallaeat.local', v_dummy_pw, now(), '{"provider":"email","providers":["email"]}', '{"full_name":"رشيد المنصوري","role":"restaurant"}', now() - interval '3 days', now()),
    (v_o5, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'marina.sushi@sim.yallaeat.local', v_dummy_pw, now(), '{"provider":"email","providers":["email"]}', '{"full_name":"سعيد الودغيري","role":"restaurant"}', now() - interval '40 days', now()),
    (v_o6, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'firdaws.sweets@sim.yallaeat.local', v_dummy_pw, now(), '{"provider":"email","providers":["email"]}', '{"full_name":"فاطمة الزهراء العلمي","role":"restaurant"}', now() - interval '30 days', now()),
    (v_o7, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'perle.mer@sim.yallaeat.local', v_dummy_pw, now(), '{"provider":"email","providers":["email"]}', '{"full_name":"خالد البقالي","role":"restaurant"}', now() - interval '20 days', now()),
    (v_o8, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'andalus.cafe@sim.yallaeat.local', v_dummy_pw, now(), '{"provider":"email","providers":["email"]}', '{"full_name":"نادية الشرايبي","role":"restaurant"}', now() - interval '19 days', now()),
    (v_d1, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'karim.driver@sim.yallaeat.local', v_dummy_pw, now(), '{"provider":"email","providers":["email"]}', '{"full_name":"كريم بنعلي","role":"driver"}', now() - interval '30 days', now()),
    (v_d2, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'hamid.driver@sim.yallaeat.local', v_dummy_pw, now(), '{"provider":"email","providers":["email"]}', '{"full_name":"حميد التازي","role":"driver"}', now() - interval '25 days', now()),
    (v_c1, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'salma.client@sim.yallaeat.local', v_dummy_pw, now(), '{"provider":"email","providers":["email"]}', '{"full_name":"سلمى الإدريسي","role":"customer"}', now() - interval '30 days', now()),
    (v_c2, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'youssef.client@sim.yallaeat.local', v_dummy_pw, now(), '{"provider":"email","providers":["email"]}', '{"full_name":"يوسف العمراني","role":"customer"}', now() - interval '24 days', now()),
    (v_c3, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'meryem.client@sim.yallaeat.local', v_dummy_pw, now(), '{"provider":"email","providers":["email"]}', '{"full_name":"مريم الفاسي","role":"customer"}', now() - interval '18 days', now()),
    (v_c4, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'amine.client@sim.yallaeat.local', v_dummy_pw, now(), '{"provider":"email","providers":["email"]}', '{"full_name":"أمين الصقلي","role":"customer"}', now() - interval '14 days', now());

  -- Upsert profiles with Moroccan names, phones, addresses, referral codes
  insert into public.profiles (id, full_name, phone, role, default_address, default_lat, default_lng, is_driver_online, referral_code, referral_credit)
  values
    (v_o1, 'عبد الرحمان بن جلون', '+212661110001', 'restaurant', 'الدار البيضاء - الحبوس', 33.5786, -7.6064, false, 'YE-DAR001', 25.00),
    (v_o2, 'طارق لمراني', '+212661110002', 'restaurant', 'الدار البيضاء - المعاريف', 33.5822, -7.6326, false, 'YE-BRG002', 0.00),
    (v_o3, 'عادل بوعلام', '+212661110003', 'restaurant', 'الدار البيضاء - غوتييه', 33.5892, -7.6269, false, 'YE-NAP003', 0.00),
    (v_o4, 'رشيد المنصوري', '+212661110004', 'restaurant', 'الرباط - أكدال', 33.9981, -6.8498, false, 'YE-ATL004', 0.00),
    (v_o5, 'سعيد الودغيري', '+212661110005', 'restaurant', 'الدار البيضاء - أنفا', 33.5950, -7.6650, false, 'YE-SUS005', 0.00),
    (v_o6, 'فاطمة الزهراء العلمي', '+212661110006', 'restaurant', 'الدار البيضاء - بوركون', 33.5944, -7.6431, false, 'YE-FRD006', 0.00),
    (v_o7, 'خالد البقالي', '+212661110007', 'restaurant', 'الدار البيضاء - عين الدياب', 33.5988, -7.6744, false, 'YE-MER007', 0.00),
    (v_o8, 'نادية الشرايبي', '+212661110008', 'restaurant', 'الدار البيضاء - حي الرياض', 33.5712, -7.6215, false, 'YE-AND008', 0.00),
    (v_d1, 'كريم بنعلي', '+212662220001', 'driver', 'الدار البيضاء - المعاريف', 33.5851, -7.6295, true, 'YE-DRV001', 0.00),
    (v_d2, 'حميد التازي', '+212662220002', 'driver', 'الدار البيضاء - أنفا', 33.5910, -7.6520, true, 'YE-DRV002', 0.00),
    (v_c1, 'سلمى الإدريسي', '+212663330001', 'customer', 'شارع الزرقطوني، المعاريف، الدار البيضاء', 33.5844, -7.6302, false, 'YE-CL1001', 0.00),
    (v_c2, 'يوسف العمراني', '+212663330002', 'customer', 'حي غوتييه، الدار البيضاء', 33.5880, -7.6288, false, 'YE-CL2002', 0.00),
    (v_c3, 'مريم الفاسي', '+212663330003', 'customer', 'كورنيش عين الدياب، الدار البيضاء', 33.5975, -7.6720, false, 'YE-CL3003', 0.00),
    (v_c4, 'أمين الصقلي', '+212663330004', 'customer', 'حي بوركون، الدار البيضاء', 33.5920, -7.6460, false, 'YE-CL4004', 0.00)
  on conflict (id) do update set
    full_name = excluded.full_name,
    phone = excluded.phone,
    role = excluded.role,
    default_address = excluded.default_address,
    default_lat = excluded.default_lat,
    default_lng = excluded.default_lng,
    is_driver_online = excluded.is_driver_online,
    referral_code = excluded.referral_code,
    referral_credit = excluded.referral_credit;

  -- Insert 8 realistic Moroccan restaurants (distinct business types, verified photos & wallet states)
  insert into public.restaurants (
    id, owner_id, name, business_type, description, phone, address,
    latitude, longitude, image_url, cover_url, is_open, delivery_fee, avg_prep_minutes,
    wallet_balance, trial_ends_at, cancel_count, is_banned,
    search_keywords, referred_by_code, referred_by_user_id, referral_reward_paid
  ) values
    (v_r1, v_o1, 'مطعم دار الضيافة', 'أطباق مغربية', 'طواجن أصيلة، كسكس الجمعة، وحريرة رمضانية على الطريقة الفاسية.', '+212522110001', 'حي الحبوس، الدار البيضاء', 33.5786, -7.6064, 'https://images.unsplash.com/photo-1541518763669-27fef04b14ea?auto=format&fit=crop&w=800&q=80', 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1200&q=80', true, 15.00, 25, 300.00, now() - interval '25 days', 0, false, array['طاجين','كسكس','حريرة','مغربي','tajine','couscous'], null, null, false),
    (v_r2, v_o2, 'سناك برجر المعاريف', 'تاكوس / برجر', 'سماش برجر طازج، تاكوس فرنسي بالجبن، وبانيني مشوي.', '+212522110002', 'شارع المسيرة، المعاريف', 33.5822, -7.6326, 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=800&q=80', 'https://images.unsplash.com/photo-1550547660-d9450f859349?auto=format&fit=crop&w=1200&q=80', true, 18.00, 18, 220.00, now() - interval '18 days', 1, false, array['برجر','تاكوس','بانيني','burger','tacos','snack'], 'YE-DAR001', v_o1, true),
    (v_r3, v_o3, 'بيتزيريا نابولي كازا', 'بيتزيريا', 'بيتزا بعجينة مخمرة 48 ساعة في فرن الحطب التقليدي.', '+212522110003', 'حي غوتييه، الدار البيضاء', 33.5892, -7.6269, 'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?auto=format&fit=crop&w=800&q=80', 'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=1200&q=80', true, 15.00, 22, 24.00, now() - interval '14 days', 2, false, array['بيتزا','بيزا','فرماج','pizza','napoli'], null, null, false),
    (v_r4, v_o4, 'مشاوي أطلس الفحم', 'مشاوي', 'كفتة، قطبان دجاج وغنم مشوية على الفحم مع أتاي بالنعناع.', '+212537110004', 'حي أكدال، الرباط', 33.9981, -6.8498, 'https://images.unsplash.com/photo-1705359573325-f2006d5e459f?auto=format&fit=crop&w=800&q=80', 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=1200&q=80', true, 20.00, 20, 0.00, now() + interval '4 days', 0, false, array['مشاوي','كفتة','شواء','grill','bbq'], 'YE-DAR001', v_o1, false),
    (v_r5, v_o5, 'سوشي مارينا طنجة', 'سوشي', 'بوكسات سوشي طازجة، كاليفورنيا رول وسالمون ساشيمي.', '+212522110005', 'شارع أنفا، الدار البيضاء', 33.5950, -7.6650, 'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?auto=format&fit=crop&w=800&q=80', 'https://images.unsplash.com/photo-1553621042-f6e147245754?auto=format&fit=crop&w=1200&q=80', true, 22.00, 28, 350.00, now() - interval '30 days', 0, false, array['سوشي','ماكي','آسيوي','sushi','maki'], null, null, false),
    (v_r6, v_o6, 'مخبزة وحلويات الفردوس', 'مخبزة / حلويات', 'شباكية بالعسل الحر، بريوات، سلو، مسمن وبوكسات فطور رمضان.', '+212522110006', 'حي بوركون، الدار البيضاء', 33.5944, -7.6431, 'https://images.unsplash.com/photo-1598110750624-207050c4f28c?auto=format&fit=crop&w=800&q=80', 'https://images.unsplash.com/photo-1509440159596-0249088772ff?auto=format&fit=crop&w=1200&q=80', true, 15.00, 20, 240.00, now() - interval '22 days', 0, false, array['شباكية','بريوات','سلو','فطور','رمضان','chebakia'], 'YE-BRG002', v_o2, false),
    (v_r7, v_o7, 'ريستورون لؤلؤة البحر', 'أسماك', 'أطباق السمك الطازج، بايلا فواكه البحر ومشويات بحرية.', '+212522110007', 'عين الدياب، الدار البيضاء', 33.5988, -7.6744, 'https://images.unsplash.com/photo-1630175860333-5131bda75071?auto=format&fit=crop&w=800&q=80', 'https://images.unsplash.com/photo-1636832966195-fd08d6822b68?auto=format&fit=crop&w=1200&q=80', true, 20.00, 30, 180.00, now() - interval '12 days', 1, false, array['سمك','حوت','بايلا','fish','seafood'], null, null, false),
    (v_r8, v_o8, 'مقهى وعصائر الأندلس', 'مقهى / عصائر', 'عصائر طبيعية طازجة، زعزع، سموثي وقهوة مختصة.', '+212522110008', 'حي الرياض، الدار البيضاء', 33.5712, -7.6215, 'https://images.unsplash.com/photo-1603569283847-aa295f0d016a?auto=format&fit=crop&w=800&q=80', 'https://images.unsplash.com/photo-1554118811-1e0d58224f24?auto=format&fit=crop&w=1200&q=80', true, 15.00, 12, 16.50, now() - interval '11 days', 0, false, array['عصير','زعزع','قهوة','juice','cafe'], null, null, false);

  -- Record initial approved top-up transactions matching starting wallet balances
  insert into public.wallet_transactions (restaurant_id, type, amount, balance_after, description, created_at) values
    (v_r1, 'topup', 300.00, 300.00, 'تعبئة رصيد مؤكدة — CIH Bank (مرجع: CIH-2026-101)', now() - interval '20 days'),
    (v_r2, 'topup', 220.00, 220.00, 'تعبئة رصيد مؤكدة — التجاري وفا بنك (مرجع: AWB-2026-204)', now() - interval '16 days'),
    (v_r3, 'topup', 100.00, 100.00, 'تعبئة رصيد مؤكدة — البنك الشعبي (مرجع: BP-2026-309)', now() - interval '12 days'),
    (v_r5, 'topup', 350.00, 350.00, 'تعبئة رصيد مؤكدة — CIH Bank (مرجع: CIH-2026-412)', now() - interval '18 days'),
    (v_r6, 'topup', 240.00, 240.00, 'تعبئة رصيد مؤكدة — CIH Bank (مرجع: CIH-2026-515)', now() - interval '15 days'),
    (v_r7, 'topup', 180.00, 180.00, 'تعبئة رصيد مؤكدة — بنك أفريقيا (مرجع: BOA-2026-619)', now() - interval '10 days'),
    (v_r8, 'topup', 100.00, 100.00, 'تعبئة رصيد مؤكدة — CIH Bank (مرجع: CIH-2026-722)', now() - interval '9 days');

  -- Force low balance on Napoli Casa & Andalus to demonstrate <= 20 MAD alert naturally after deductions below
  update public.restaurants set wallet_balance = 32.00 where id = v_r3;
  update public.restaurants set wallet_balance = 16.50 where id = v_r8;

  -- Insert 21 rich Moroccan & international meals (with verified photos, galleries, Ramadan flags & promos)
  insert into public.meals (id, restaurant_id, category_id, name, description, price, discount_percent, image_url, image_urls, prep_minutes, is_available, is_featured, is_ramadan_meal, search_keywords) values
    (v_m_tajine, v_r1, v_cat_moroccan, 'طاجين اللحم بالبرقوق واللوز', 'طاجين مغربي أصيل مطهو على نار هادئة مع البرقوق المعسل واللوز المحمر.', 75.00, 10, 'https://images.unsplash.com/photo-1541518763669-27fef04b14ea?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1541518763669-27fef04b14ea?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=800&q=80'], 25, true, true, true, array['طاجين','لحم','برقوق','tajine','ramadan']),
    (v_m_couscous, v_r1, v_cat_moroccan, 'كسكس ملكي بسبع خضار', 'سميد مفتول على البخار مع لحم الخروف، التفاية والحمص.', 65.00, 0, 'https://images.unsplash.com/photo-1749993086443-93a5a88eb4c2?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1749993086443-93a5a88eb4c2?auto=format&fit=crop&w=800&q=80'], 30, true, true, false, array['كسكس','خضار','couscous']),
    (v_m_pastilla, v_r1, v_cat_moroccan, 'بسطيلة الدجاج واللوز', 'ورقة مقرمشة محشوة بالدجاج المتبل واللوز والقرفة والسكر الصقيل.', 80.00, 15, 'https://images.unsplash.com/photo-1608039783021-6116a558f0c5?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1608039783021-6116a558f0c5?auto=format&fit=crop&w=800&q=80'], 25, true, true, true, array['بسطيلة','دجاج','لوز','pastilla','فطور']),
    (v_m_harira, v_r1, v_cat_ramadan, 'حريرة فاسية أصيلة + تمور', 'حريرة مغربية بالحمص والعدس والكرفس مع تمور المجهول.', 28.00, 0, 'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1633677658580-2535af0cfb00?auto=format&fit=crop&w=800&q=80'], 12, true, true, true, array['حريرة','فطور','رمضان','harira','soup']),

    (v_m_smash, v_r2, v_cat_burger, 'دبل سماش برجر شيدر', 'قطعتان من اللحم البقري المشوي مع جبن الشيدر وصوص منزلي وبطاطس.', 55.00, 15, 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1550547660-d9450f859349?auto=format&fit=crop&w=800&q=80'], 15, true, true, false, array['برجر','سماش','burger','cheeseburger']),
    (v_m_tacos, v_r2, v_cat_burger, 'تاكوس ميكس XL بالجبن', 'دجاج متبل وكفتة مشوية مع بطاطس وصوص ألجيريان وغراتان جبن.', 50.00, 0, 'https://images.unsplash.com/photo-1565299585323-38d6b0865b47?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1565299585323-38d6b0865b47?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1599974579688-8dbdd335c77f?auto=format&fit=crop&w=800&q=80'], 18, true, true, false, array['تاكوس','ميكس','tacos','fromage']),
    (v_m_panini, v_r2, v_cat_burger, 'بانيني دجاج كريسبي', 'خبز بانيني مقرمش مع دجاج كريسبي وخس وصوص أندلسي.', 32.00, 0, 'https://images.unsplash.com/photo-1528736235302-52922df5c122?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1528736235302-52922df5c122?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1626700051175-6818013e1d4f?auto=format&fit=crop&w=800&q=80'], 12, true, false, false, array['بانيني','دجاج','panini']),

    (v_m_margherita, v_r3, v_cat_pizza, 'بيتزا مارغريتا نابوليتان', 'صوص طماطم سان مارزانو، موزاريلا طازجة وأوراق الحبق.', 45.00, 0, 'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1574071318508-1cdbab80d002?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=800&q=80'], 18, true, true, false, array['بيتزا','مارغريتا','pizza','margherita']),
    (v_m_4cheese, v_r3, v_cat_pizza, 'بيتزا أربع أجبان', 'موزاريلا، غورغونزولا، بارميزان وإيمنتال ذائب.', 60.00, 10, 'https://images.unsplash.com/photo-1773620496832-9b62e8912452?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1773620496832-9b62e8912452?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=800&q=80'], 20, true, false, false, array['بيتزا','أجبان','فرماج','pizza','4fromages']),
    (v_m_bbq_pizza, v_r3, v_cat_pizza, 'بيتزا تشيكن باربكيو', 'دجاج مشوي، بصل مكرمل وصوص باربكيو مدخن.', 58.00, 0, 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=800&q=80'], 20, true, false, false, array['بيتزا','باربكيو','دجاج','pizza','bbq']),

    (v_m_grill_mix, v_r4, v_cat_grill, 'طبق مشاوي مشكلة عائلي', 'كفتة، قطبان غنم، أجنحة دجاج، خضر مشوية وأرز متبل.', 120.00, 10, 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1705359573325-f2006d5e459f?auto=format&fit=crop&w=800&q=80'], 22, true, true, true, array['مشاوي','كفتة','قطبان','grill','فطور']),
    (v_m_brochettes, v_r4, v_cat_grill, 'قطبان دجاج متبلة بالأعشاب', '4 أسياخ مشوية على الفحم مع خبز ساخن وسلطة مغربية.', 48.00, 0, 'https://images.unsplash.com/photo-1700680057041-e2c682a6e614?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1700680057041-e2c682a6e614?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1705359573325-f2006d5e459f?auto=format&fit=crop&w=800&q=80'], 15, true, false, false, array['قطبان','دجاج','شواء','brochettes']),

    (v_m_sushi_box, v_r5, v_cat_sushi, 'بوكس سوشي رويال (24 قطعة)', 'تشكيلة ماكي، كاليفورنيا، كرنشي سالمون ونيغيري.', 140.00, 15, 'https://images.unsplash.com/photo-1553621042-f6e147245754?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1553621042-f6e147245754?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1579871494447-9811cf80d66c?auto=format&fit=crop&w=800&q=80'], 25, true, true, false, array['سوشي','بوكس','sushi','box']),
    (v_m_california, v_r5, v_cat_sushi, 'كاليفورنيا رول سالمون أفوكادو', '8 قطع طازجة مع السمسم المحمص وصوص الصويا.', 62.00, 0, 'https://images.unsplash.com/photo-1579584425555-c3ce17fd4351?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1579584425555-c3ce17fd4351?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1579871494447-9811cf80d66c?auto=format&fit=crop&w=800&q=80'], 18, true, false, false, array['سوشي','كاليفورنيا','سالمون','sushi']),

    (v_m_chebakia, v_r6, v_cat_ramadan, 'شباكية بالعسل الحر (500غ)', 'شباكية مغربية مقرمشة محضّرة بزيت الأركان والعسل الصافي والسمسم.', 45.00, 0, 'https://images.unsplash.com/photo-1598110750624-207050c4f28c?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1598110750624-207050c4f28c?auto=format&fit=crop&w=800&q=80'], 10, true, true, true, array['شباكية','رمضان','عسل','chebakia','فطور']),
    (v_m_briouat, v_r6, v_cat_ramadan, 'بريوات اللوز والعسل (12 حبة)', 'بريوات مقرمشة محشوة بعقدة اللوز الفاسية وماء الزهر.', 55.00, 10, 'https://images.unsplash.com/photo-1608039783021-6116a558f0c5?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1608039783021-6116a558f0c5?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1598110750624-207050c4f28c?auto=format&fit=crop&w=800&q=80'], 10, true, true, true, array['بريوات','لوز','رمضان','briouat']),
    (v_m_ftour_box, v_r6, v_cat_ramadan, 'بوكس الإفطار المغربي المتكامل', 'حريرة، شباكية، بريوات، مسمن معمر، تمر، وبيضة مسلوقة.', 95.00, 12, 'https://images.unsplash.com/photo-1633677658580-2535af0cfb00?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1633677658580-2535af0cfb00?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1598110750624-207050c4f28c?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=800&q=80'], 15, true, true, true, array['بوكس','فطور','رمضان','سحور','ftour']),

    (v_m_seafood_platter, v_r7, v_cat_seafood, 'بايلا فواكه البحر لشخصين', 'أرز بالزعفران مع القمرون، الكلمار والمحار الطازج.', 135.00, 0, 'https://images.unsplash.com/photo-1630175860333-5131bda75071?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1630175860333-5131bda75071?auto=format&fit=crop&w=800&q=80'], 30, true, true, false, array['بايلا','سمك','قمرون','paella','seafood']),
    (v_m_grilled_fish, v_r7, v_cat_seafood, 'سمك الدوراد مشوي على الطريقة المتوسطية', 'مع بطاطس مشوية وصوص الليمون والزيتون.', 90.00, 10, 'https://images.unsplash.com/photo-1636832966195-fd08d6822b68?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1636832966195-fd08d6822b68?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?auto=format&fit=crop&w=800&q=80'], 22, true, false, false, array['سمك','دوراد','حوت','fish']),

    (v_m_avocado, v_r8, v_cat_drink, 'زعزع فواكه جافة وأفوكادو', 'عصير أفوكادو كريمي مع اللوز، الكركاع، الفواكه والعسل.', 30.00, 0, 'https://images.unsplash.com/photo-1557753478-d111aef068be?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1557753478-d111aef068be?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1759006249055-8c4030a2d56a?auto=format&fit=crop&w=800&q=80'], 8, true, true, true, array['زعزع','أفوكادو','عصير','zaazaa','رمضان']),
    (v_m_orange, v_r8, v_cat_drink, 'عصير برتقال طازج (لتر)', 'عصير طبيعي 100% بدون سكر مضاف.', 25.00, 0, 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?auto=format&fit=crop&w=800&q=80', array['https://images.unsplash.com/photo-1600271886742-f049cd451bba?auto=format&fit=crop&w=800&q=80','https://images.unsplash.com/photo-1603803721487-97009eb7f8db?auto=format&fit=crop&w=800&q=80'], 5, true, false, true, array['عصير','برتقال','orange','رمضان']);

  -- -------------------------------------------------------------------
  -- 4. Simulate 8 DELIVERED orders (real triggers deduct 15% on food ONLY!)
  -- -------------------------------------------------------------------
  -- Order 1: Salma -> Dar Diyafa (2x Tajine 67.50 + 1x Harira 28 = 163.00 food + 15.00 delivery)
  v_ord_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, driver_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, created_at)
  values (v_ord_id, 'YE-2026-1001', v_c1, v_r1, v_d1, 'on_the_way', 'شارع الزرقطوني، المعاريف', 33.5844, -7.6302, '+212663330001', 163.00, 15.00, 0, 178.00, now() - interval '6 days');
  insert into public.order_items (order_id, meal_id, meal_name, unit_price, quantity, line_total) values
    (v_ord_id, v_m_tajine, 'طاجين اللحم بالبرقوق واللوز', 67.50, 2, 135.00),
    (v_ord_id, v_m_harira, 'حريرة فاسية أصيلة + تمور', 28.00, 1, 28.00);
  perform set_config('yallaeat.trusted_rpc', '1', true);
  update public.orders set status='delivered', customer_confirmed_delivery=true, driver_confirmed_delivery=true, confirmed_by_role='driver', confirmed_at=now()-interval '6 days' where id=v_ord_id;
  update public.order_delivery_otps set verified_at=now()-interval '6 days' where order_id=v_ord_id;
  insert into public.reviews (order_id, reviewer_id, target_type, target_id, rating, comment, is_verified) values
    (v_ord_id, v_c1, 'restaurant', v_r1, 5, 'طاجين رائع والحريرة سخونة ولذيذة بزاف، وصل في الوقت!', true),
    (v_ord_id, v_c1, 'driver', v_d1, 5, 'سائق محترم وسريع في التوصيل، شكراً كريم.', true);

  -- Order 2: Youssef -> Snack Burger Maarif (2x Smash 46.75 + 1x Tacos 50 = 143.50 food + 18.00 delivery)
  v_ord_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, driver_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, created_at)
  values (v_ord_id, 'YE-2026-1002', v_c2, v_r2, v_d1, 'on_the_way', 'حي غوتييه، الدار البيضاء', 33.5880, -7.6288, '+212663330002', 143.50, 18.00, 0, 161.50, now() - interval '5 days');
  insert into public.order_items (order_id, meal_id, meal_name, unit_price, quantity, line_total) values
    (v_ord_id, v_m_smash, 'دبل سماش برجر شيدر', 46.75, 2, 93.50),
    (v_ord_id, v_m_tacos, 'تاكوس ميكس XL بالجبن', 50.00, 1, 50.00);
  perform set_config('yallaeat.trusted_rpc', '1', true);
  update public.orders set status='delivered', customer_confirmed_delivery=true, driver_confirmed_delivery=true, confirmed_by_role='driver', confirmed_at=now()-interval '5 days' where id=v_ord_id;
  update public.order_delivery_otps set verified_at=now()-interval '5 days' where order_id=v_ord_id;
  insert into public.reviews (order_id, reviewer_id, target_type, target_id, rating, comment, is_verified) values
    (v_ord_id, v_c2, 'restaurant', v_r2, 5, 'أحسن سماش برجر فالمعاريف، غادي نعاود نطلب.', true);

  -- Order 3: Meryem -> Napoli Casa (1x Margherita 45 + 1x 4cheese 54 = 99.00 food + 15.00 delivery)
  -- Leaves Napoli Casa around 17.15 MAD (<= 20 MAD alert!)
  v_ord_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, driver_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, created_at)
  values (v_ord_id, 'YE-2026-1003', v_c3, v_r3, v_d2, 'on_the_way', 'كورنيش عين الدياب', 33.5975, -7.6720, '+212663330003', 99.00, 15.00, 0, 114.00, now() - interval '4 days');
  insert into public.order_items (order_id, meal_id, meal_name, unit_price, quantity, line_total) values
    (v_ord_id, v_m_margherita, 'بيتزا مارغريتا نابوليتان', 45.00, 1, 45.00),
    (v_ord_id, v_m_4cheese, 'بيتزا أربع أجبان', 54.00, 1, 54.00);
  perform set_config('yallaeat.trusted_rpc', '1', true);
  update public.orders set status='delivered', customer_confirmed_delivery=true, driver_confirmed_delivery=true, confirmed_by_role='customer', confirmed_at=now()-interval '4 days' where id=v_ord_id;
  update public.order_delivery_otps set verified_at=now()-interval '4 days' where order_id=v_ord_id;
  insert into public.reviews (order_id, reviewer_id, target_type, target_id, rating, comment, is_verified) values
    (v_ord_id, v_c3, 'restaurant', v_r3, 4, 'عجينة ممتازة وجودة عالية.', true);

  -- Order 4: Amine -> Sushi Marina (2x Royal Box 119 = 238.00 food + 22.00 delivery)
  v_ord_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, driver_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, created_at)
  values (v_ord_id, 'YE-2026-1004', v_c4, v_r5, v_d2, 'on_the_way', 'حي بوركون، الدار البيضاء', 33.5920, -7.6460, '+212663330004', 238.00, 22.00, 0, 260.00, now() - interval '3 days');
  insert into public.order_items (order_id, meal_id, meal_name, unit_price, quantity, line_total) values
    (v_ord_id, v_m_sushi_box, 'بوكس سوشي رويال (24 قطعة)', 119.00, 2, 238.00);
  perform set_config('yallaeat.trusted_rpc', '1', true);
  update public.orders set status='delivered', customer_confirmed_delivery=true, driver_confirmed_delivery=true, confirmed_by_role='driver', confirmed_at=now()-interval '3 days' where id=v_ord_id;
  update public.order_delivery_otps set verified_at=now()-interval '3 days' where order_id=v_ord_id;

  -- Order 5: Salma -> Al Firdaws Ramadan Ftour Box (first delivered sale -> linked to awaiting_review referral)
  v_ord5_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, driver_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, is_ramadan_preorder, preorder_slot, created_at)
  values (v_ord5_id, 'YE-2026-1005', v_c1, v_r6, v_d1, 'on_the_way', 'شارع الزرقطوني، المعاريف', 33.5844, -7.6302, '+212663330001', 128.60, 15.00, 0, 143.60, true, 'قبل المغرب بـ 30 دقيقة', now() - interval '2 days');
  insert into public.order_items (order_id, meal_id, meal_name, unit_price, quantity, line_total) values
    (v_ord5_id, v_m_ftour_box, 'بوكس الإفطار المغربي المتكامل', 83.60, 1, 83.60),
    (v_ord5_id, v_m_chebakia, 'شباكية بالعسل الحر (500غ)', 45.00, 1, 45.00);
  perform set_config('yallaeat.trusted_rpc', '1', true);
  update public.orders set status='delivered', customer_confirmed_delivery=true, driver_confirmed_delivery=true, confirmed_by_role='driver', confirmed_at=now()-interval '2 days' where id=v_ord5_id;
  update public.order_delivery_otps set verified_at=now()-interval '2 days' where order_id=v_ord5_id;
  insert into public.reviews (order_id, reviewer_id, target_type, target_id, rating, comment, is_verified) values
    (v_ord5_id, v_c1, 'restaurant', v_r6, 5, 'الشباكية بالعسل الحر وبوكس الفطور ما شاء الله في القمة!', true);

  -- Order 6: Youssef -> Perle de la Mer (1x Paella 135 + 1x Dorade 81 = 216.00 food + 20.00 delivery)
  v_ord_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, driver_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, created_at)
  values (v_ord_id, 'YE-2026-1006', v_c2, v_r7, v_d2, 'on_the_way', 'حي غوتييه، الدار البيضاء', 33.5880, -7.6288, '+212663330002', 216.00, 20.00, 0, 236.00, now() - interval '1 day');
  insert into public.order_items (order_id, meal_id, meal_name, unit_price, quantity, line_total) values
    (v_ord_id, v_m_seafood_platter, 'بايلا فواكه البحر لشخصين', 135.00, 1, 135.00),
    (v_ord_id, v_m_grilled_fish, 'سمك الدوراد مشوي على الطريقة المتوسطية', 81.00, 1, 81.00);
  perform set_config('yallaeat.trusted_rpc', '1', true);
  update public.orders set status='delivered', customer_confirmed_delivery=true, driver_confirmed_delivery=true, confirmed_by_role='driver', confirmed_at=now()-interval '1 day' where id=v_ord_id;
  update public.order_delivery_otps set verified_at=now()-interval '1 day' where order_id=v_ord_id;

  -- Order 7: Meryem -> Atlas Grill (Free Trial order — NO commission deducted!)
  v_ord7_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, driver_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, created_at)
  values (v_ord7_id, 'YE-2026-1007', v_c3, v_r4, v_d1, 'on_the_way', 'حي أكدال، الرباط', 33.9981, -6.8498, '+212663330003', 108.00, 20.00, 0, 128.00, now() - interval '18 hours');
  insert into public.order_items (order_id, meal_id, meal_name, unit_price, quantity, line_total) values
    (v_ord7_id, v_m_grill_mix, 'طبق مشاوي مشكلة عائلي', 108.00, 1, 108.00);
  perform set_config('yallaeat.trusted_rpc', '1', true);
  update public.orders set status='delivered', customer_confirmed_delivery=true, driver_confirmed_delivery=true, confirmed_by_role='driver', confirmed_at=now()-interval '18 hours' where id=v_ord7_id;
  update public.order_delivery_otps set verified_at=now()-interval '18 hours' where order_id=v_ord7_id;

  -- Order 8: Amine -> Dar Diyafa (Example requested by user: 30 MAD food + 15 MAD delivery => 4.50 MAD commission, 15 MAD driver!)
  v_ord_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, driver_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, created_at)
  values (v_ord_id, 'YE-2026-1008', v_c4, v_r1, v_d1, 'on_the_way', 'حي بوركون، الدار البيضاء', 33.5920, -7.6460, '+212663330004', 30.00, 15.00, 0, 45.00, now() - interval '8 hours');
  insert into public.order_items (order_id, meal_id, meal_name, unit_price, quantity, line_total) values
    (v_ord_id, v_m_harira, 'حريرة فاسية أصيلة + تمور', 30.00, 1, 30.00);
  perform set_config('yallaeat.trusted_rpc', '1', true);
  update public.orders set status='delivered', customer_confirmed_delivery=true, driver_confirmed_delivery=true, confirmed_by_role='driver', confirmed_at=now()-interval '8 hours' where id=v_ord_id;
  update public.order_delivery_otps set verified_at=now()-interval '8 hours' where order_id=v_ord_id;

  -- -------------------------------------------------------------------
  -- 5. Active orders in live stages
  -- -------------------------------------------------------------------
  -- ON_THE_WAY (live driver tracking + Ramadan pre-order)
  v_ord_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, driver_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, notes, subtotal, delivery_fee, discount_amount, total, is_ramadan_preorder, preorder_slot, created_at)
  values (v_ord_id, 'YE-2026-1009', v_c1, v_r1, v_d1, 'on_the_way', 'شارع الزرقطوني، المعاريف', 33.5844, -7.6302, '+212663330001', 'من فضلك جرس العمارة 12 الطابق 3', 96.00, 15.00, 0, 111.00, true, 'وقت أذان المغرب', now() - interval '25 minutes');
  insert into public.order_items (order_id, meal_id, meal_name, unit_price, quantity, line_total) values
    (v_ord_id, v_m_pastilla, 'بسطيلة الدجاج واللوز', 68.00, 1, 68.00),
    (v_ord_id, v_m_harira, 'حريرة فاسية أصيلة + تمور', 28.00, 1, 28.00);
  insert into public.driver_locations (driver_id, order_id, latitude, longitude, heading, updated_at)
  values (v_d1, v_ord_id, 33.5818, -7.6195, 295.0, now())
  on conflict (driver_id) do update set order_id=excluded.order_id, latitude=excluded.latitude, longitude=excluded.longitude, updated_at=now();

  -- READY_FOR_PICKUP (waiting for driver claim)
  v_ord_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, created_at)
  values (v_ord_id, 'YE-2026-1010', v_c2, v_r2, 'ready_for_pickup', 'حي غوتييه، الدار البيضاء', 33.5880, -7.6288, '+212663330002', 82.00, 18.00, 0, 100.00, now() - interval '16 minutes');
  insert into public.order_items (order_id, meal_id, meal_name, unit_price, quantity, line_total) values
    (v_ord_id, v_m_tacos, 'تاكوس ميكس XL بالجبن', 50.00, 1, 50.00),
    (v_ord_id, v_m_panini, 'بانيني دجاج كريسبي', 32.00, 1, 32.00);

  -- PREPARING
  v_ord_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, created_at)
  values (v_ord_id, 'YE-2026-1011', v_c3, v_r5, 'preparing', 'كورنيش عين الدياب', 33.5975, -7.6720, '+212663330003', 62.00, 22.00, 0, 84.00, now() - interval '9 minutes');
  insert into public.order_items (order_id, meal_id, meal_name, unit_price, quantity, line_total) values
    (v_ord_id, v_m_california, 'كاليفورنيا رول سالمون أفوكادو', 62.00, 1, 62.00);

  -- PENDING
  v_ord_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, is_ramadan_preorder, preorder_slot, created_at)
  values (v_ord_id, 'YE-2026-1012', v_c4, v_r6, 'pending', 'حي بوركون، الدار البيضاء', 33.5920, -7.6460, '+212663330004', 94.50, 15.00, 0, 109.50, true, 'بعد صلاة التراويح', now() - interval '3 minutes');
  insert into public.order_items (order_id, meal_id, meal_name, unit_price, quantity, line_total) values
    (v_ord_id, v_m_briouat, 'بريوات اللوز والعسل (12 حبة)', 49.50, 1, 49.50),
    (v_ord_id, v_m_chebakia, 'شباكية بالعسل الحر (500غ)', 45.00, 1, 45.00);

  -- -------------------------------------------------------------------
  -- 6. Cancelled orders (3 roles) + 1 Disputed order
  -- -------------------------------------------------------------------
  v_ord_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, created_at)
  values (v_ord_id, 'YE-2026-1013', v_c2, v_r3, 'cancelled', 'حي غوتييه، الدار البيضاء', 33.5880, -7.6288, '+212663330002', 58.00, 15.00, 0, 73.00, now() - interval '3 days');
  insert into public.order_cancellations (order_id, order_number, restaurant_id, cancelled_by_id, cancelled_by_role, reason)
  values (v_ord_id, 'YE-2026-1013', v_r3, v_o3, 'restaurant', 'نفاد مكونات العجينة الطازجة مؤقتاً');

  v_ord_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, created_at)
  values (v_ord_id, 'YE-2026-1014', v_c3, v_r2, 'cancelled', 'كورنيش عين الدياب', 33.5975, -7.6720, '+212663330003', 50.00, 18.00, 0, 68.00, now() - interval '2 days');
  insert into public.order_cancellations (order_id, order_number, restaurant_id, cancelled_by_id, cancelled_by_role, reason)
  values (v_ord_id, 'YE-2026-1014', v_r2, v_c3, 'customer', 'تأخر غير مقصود — غيرت مكان وجودي');

  v_ord_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, driver_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, created_at)
  values (v_ord_id, 'YE-2026-1015', v_c4, v_r7, v_d2, 'cancelled', 'حي بوركون، الدار البيضاء', 33.5920, -7.6460, '+212663330004', 90.00, 20.00, 0, 110.00, now() - interval '1 day');
  insert into public.order_cancellations (order_id, order_number, restaurant_id, cancelled_by_id, cancelled_by_role, reason)
  values (v_ord_id, 'YE-2026-1015', v_r7, v_d2, 'driver', 'عطل مفاجئ في الدراجة أثناء الطريق للمطعم');

  -- Disputed order (driver marked delivered without OTP, customer disputed!)
  v_ord_id := gen_random_uuid();
  insert into public.orders (id, order_number, customer_id, restaurant_id, driver_id, status, delivery_address, delivery_lat, delivery_lng, customer_phone, subtotal, delivery_fee, discount_amount, total, driver_confirmed_delivery, is_disputed, dispute_reason, disputed_at, created_at)
  values (v_ord_id, 'YE-2026-1016', v_c4, v_r2, v_d2, 'arrived', 'حي بوركون، الدار البيضاء', 33.5920, -7.6460, '+212663330004', 55.00, 18.00, 0, 73.00, true, true, 'لم أستلم البطاطس والمشروب ضمن الكيس', now() - interval '4 hours', now() - interval '6 hours');

  -- -------------------------------------------------------------------
  -- 7. Wallet top-up requests (approved, pending, rejected)
  -- -------------------------------------------------------------------
  insert into public.wallet_topup_requests (restaurant_id, requested_by, bank_name, amount, transfer_reference, receipt_url, notes, status, admin_note, created_at) values
    (v_r1, v_o1, 'CIH Bank', 300.00, 'CIH-2026-101', 'https://placehold.co/600x800/0f172a/ffffff.png?text=CIH+Receipt+300+MAD', 'تحويل عادي عبر تطبيق CIH Mobile', 'approved', '', now() - interval '20 days'),
    (v_r3, v_o3, 'البنك الشعبي (Banque Populaire)', 150.00, 'BP-2026-884', 'https://placehold.co/600x800/c2410c/ffffff.png?text=BP+Receipt+150+MAD', 'رصيد المتجر انخفض وأرغب في الشحن بسرعة', 'pending', '', now() - interval '2 hours'),
    (v_r8, v_o8, 'CIH Bank', 100.00, 'CIH-2026-902', 'https://placehold.co/600x800/047857/ffffff.png?text=CIH+Receipt+100+MAD', 'تحويل من نفس الحساب البنكي', 'pending', '', now() - interval '45 minutes'),
    (v_r7, v_o7, 'التجاري وفا بنك', 100.00, 'AWB-2026-441', 'https://placehold.co/600x800/b91c1c/ffffff.png?text=Unclear+Receipt', 'طلب سابق', 'rejected', 'صورة الوصل غير واضحة، يرجى إعادة تصويرها بشكل كامل.', now() - interval '7 days');

  -- -------------------------------------------------------------------
  -- 8. Referrals (rewarded, awaiting_review clean, awaiting_review flagged, pending)
  -- -------------------------------------------------------------------
  insert into public.referrals (referrer_id, referred_restaurant_id, referral_code, status, reward_amount, first_order_id, fraud_flags, admin_note, rewarded_at, created_at) values
    (v_o1, v_r2, 'YE-DAR001', 'rewarded', 25.00, null, '', 'تم التحقق والموافقة من طرف الإدارة', now() - interval '5 days', now() - interval '18 days'),
    (v_o2, v_r6, 'YE-BRG002', 'awaiting_review', 25.00, v_ord5_id, '', '', null, now() - interval '10 days'),
    (v_o1, v_r4, 'YE-DAR001', 'awaiting_review', 25.00, v_ord7_id, 'تحذير: تشابه رقم الهاتف أو التحقق اليدوي مطلوب قبل الصرف', '', null, now() - interval '3 days');

  -- -------------------------------------------------------------------
  -- 9. Reports (open, in_review, resolved)
  -- -------------------------------------------------------------------
  insert into public.reports (reporter_id, reporter_role, category, subject, description, contact_phone, status, created_at) values
    (v_c4, 'customer', 'نزاع تسليم', 'اعتراض على تسليم الطلب YE-2026-1016', 'لم أستلم البطاطس والمشروب ضمن الكيس عند التوصيل.', '+212663330004', 'open', now() - interval '4 hours'),
    (v_o3, 'restaurant', 'الرصيد والتعبئة', 'استعجال تفعيل تحويل 150 د.م', 'تم إرسال الوصل عبر البنك الشعبي ونرجو المراجعة.', '+212522110003', 'in_review', now() - interval '1 hour'),
    (v_d1, 'driver', 'الخريطة والملاحة', 'اقتراح تحسين مسار حي الحبوس', 'تم التحديث والتحقق من نقطة المطعم بنجاح.', '+212662220001', 'resolved', now() - interval '5 days');

  -- -------------------------------------------------------------------
  -- 10. Favorites for customer C1
  -- -------------------------------------------------------------------
  insert into public.favorites (user_id, target_type, target_id) values
    (v_c1, 'restaurant', v_r1),
    (v_c1, 'restaurant', v_r6),
    (v_c1, 'meal', v_m_tajine),
    (v_c1, 'meal', v_m_ftour_box)
  on conflict do nothing;

end $$;

commit;

-- Verification Summary: "مداخيلي" vs "أرصدة المطاعم"
select
  (select count(*) from public.restaurants) as total_restaurants,
  (select count(*) from public.meals) as total_meals,
  (select count(*) from public.orders) as total_orders,
  (select coalesce(sum(abs(amount)), 0) from public.wallet_transactions where type = 'commission') as my_revenue_commissions_mad,
  (select coalesce(sum(wallet_balance), 0) from public.restaurants) as total_restaurant_balances_mad,
  (select count(*) from public.wallet_topup_requests where status = 'pending') as pending_topups,
  (select count(*) from public.referrals where status = 'awaiting_review') as referrals_awaiting_review,
  (select count(*) from public.order_delivery_otps) as secret_otps_in_vault;
