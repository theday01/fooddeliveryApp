-- =====================================================================
-- YALLA EAT - Sample Restaurants & Meals for Testing
-- Run this in Supabase SQL Editor AFTER schema.sql and seed.sql
-- (Requires at least 1 registered user in public.profiles)
-- =====================================================================

do $$
declare
  v_owner_id uuid;
  v_rest_1 uuid;
  v_rest_2 uuid;
  v_rest_3 uuid;
  v_cat_burger uuid;
  v_cat_pizza uuid;
  v_cat_grill uuid;
  v_cat_moroccan uuid;
  v_cat_sushi uuid;
  v_cat_shawarma uuid;
  v_cat_dessert uuid;
  v_cat_drinks uuid;
begin
  -- Pick the first registered user as owner of the sample restaurants
  select id into v_owner_id from public.profiles order by created_at asc limit 1;

  if v_owner_id is null then
    raise exception 'لا يوجد أي مستخدم مسجل بعد. أنشئ حساباً في التطبيق أولاً ثم أعد تشغيل هذا الملف.';
  end if;

  -- Resolve category IDs
  select id into v_cat_burger   from public.meal_categories where name = 'برجر' limit 1;
  select id into v_cat_pizza    from public.meal_categories where name = 'بيتزا' limit 1;
  select id into v_cat_grill    from public.meal_categories where name = 'مشاوي' limit 1;
  select id into v_cat_moroccan from public.meal_categories where name = 'أطباق مغربية' limit 1;
  select id into v_cat_sushi    from public.meal_categories where name = 'سوشي وآسيوي' limit 1;
  select id into v_cat_shawarma from public.meal_categories where name = 'شاورما وسندويش' limit 1;
  select id into v_cat_dessert  from public.meal_categories where name = 'حلويات' limit 1;
  select id into v_cat_drinks   from public.meal_categories where name = 'مشروبات' limit 1;

  -- 1. Sample Restaurant: دار الضيافة
  insert into public.restaurants (owner_id, name, description, phone, address, latitude, longitude, image_url, cover_url, is_open, delivery_fee, avg_prep_minutes, rating_avg, rating_count)
  values (
    v_owner_id,
    'مطعم دار الضيافة',
    'أشهى الأطباق المغربية التقليدية والمشاوي الفاخرة المحضرة يومياً على الفحم.',
    '0661123456',
    'شارع أنفا، المعاريف، الدار البيضاء',
    33.5883, -7.6320,
    'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=800&q=80',
    'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=1200&q=80',
    true, 15.00, 25, 4.90, 142
  )
  returning id into v_rest_1;

  -- 2. Sample Restaurant: بيتزا نابولي رويال
  insert into public.restaurants (owner_id, name, description, phone, address, latitude, longitude, image_url, cover_url, is_open, delivery_fee, avg_prep_minutes, rating_avg, rating_count)
  values (
    v_owner_id,
    'بيتزا نابولي رويال',
    'بيتزا إيطالية أصلية بعجينة مخمرة 48 ساعة ومكونات طازجة من الفرن الحجري.',
    '0662234567',
    'شارع المسيرة الخضراء، الدار البيضاء',
    33.5805, -7.6200,
    'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?w=800&q=80',
    'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=1200&q=80',
    true, 12.00, 20, 4.80, 98
  )
  returning id into v_rest_2;

  -- 3. Sample Restaurant: سماش برجر هاوس
  insert into public.restaurants (owner_id, name, description, phone, address, latitude, longitude, image_url, cover_url, is_open, delivery_fee, avg_prep_minutes, rating_avg, rating_count)
  values (
    v_owner_id,
    'سماش برجر هاوس',
    'برجر لحم أنجوس طازج مع صلصات خاصة وبطاطس مقرمشة.',
    '0663345678',
    'حي غوتييه، الدار البيضاء',
    33.5841, -7.6295,
    'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=800&q=80',
    'https://images.unsplash.com/photo-1550547660-d9450f859349?w=1200&q=80',
    true, 15.00, 18, 4.70, 215
  )
  returning id into v_rest_3;

  -- Insert Sample Meals (12 meals across all categories)
  insert into public.meals (restaurant_id, category_id, name, description, price, discount_percent, image_url, prep_minutes, is_available, is_featured, rating_avg, rating_count) values
    (v_rest_1, v_cat_moroccan, 'طاجين اللحم بالبرقوق واللوز', 'لحم عجل طري مطهو على نار هادئة مع البرقوق المعسل واللوز المحمص والسمسم.', 95.00, 15, 'https://images.unsplash.com/photo-1541518763669-27fef04b14ea?w=800&q=80', 25, true, true, 4.90, 64),
    (v_rest_1, v_cat_grill,    'طبق مشاوي ملكي مشكل', 'تشكيلة فاخرة من الكفتة، الشقف، ريش الغنم والدجاج المتبل مع الخضار المشوية.', 130.00, 0, 'https://images.unsplash.com/photo-1544025162-d76694265947?w=800&q=80', 22, true, true, 4.80, 41),
    (v_rest_1, v_cat_moroccan, 'كسكس ملكي بسبع خضار', 'كسكس تقليدي مع سبع خضار موسمية وتفاية البصل والزبيب المعسل.', 85.00, 0, 'https://images.unsplash.com/photo-1585937421612-70a008356fbe?w=800&q=80', 20, true, false, 4.90, 38),
    (v_rest_1, v_cat_dessert,  'بسطيلة بالحليب واللوز', 'رقائق مقرمشة محشوة باللوز المحمص وكريمة ماء الزهر.', 42.00, 10, 'https://images.unsplash.com/photo-1551024601-bec78aea704b?w=800&q=80', 10, true, false, 4.80, 25),

    (v_rest_2, v_cat_pizza,    'بيتزا مارغريتا بوفالا', 'صلصة طماطم سان مارزانو، موزاريلا بوفالا طازجة، ريحان وزيت زيتون بكر.', 75.00, 20, 'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?w=800&q=80', 15, true, true, 4.80, 53),
    (v_rest_2, v_cat_pizza,    'بيتزا بيبروني سوبريم', 'شرائح بيبروني فاخرة، جبنة موزاريلا مضاعفة وفلفل حلو مشوي.', 92.00, 0, 'https://images.unsplash.com/photo-1628840042765-356cda07504e?w=800&q=80', 18, true, false, 4.70, 31),
    (v_rest_2, v_cat_pizza,    'بيتزا أربعة أجبان', 'مزيج غني من الموزاريلا، البارميزان، الغورغونزولا والشيدر.', 88.00, 10, 'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=800&q=80', 16, true, false, 4.80, 29),
    (v_rest_2, v_cat_drinks,   'موهيتو ليمون ونعناع طازج', 'مشروب منعش بالليمون الحامض وأوراق النعناع الطازجة.', 25.00, 0, 'https://images.unsplash.com/photo-1513558161293-cdaf765ed2fd?w=800&q=80', 5, true, false, 4.70, 19),

    (v_rest_3, v_cat_burger,   'دبل سماش برجر بالجبن', 'شريحتا لحم أنجوس مشوية، جبنة شيدر مذابة، مخلل وصوص YALLA الخاص.', 68.00, 10, 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=800&q=80', 14, true, true, 4.90, 89),
    (v_rest_3, v_cat_burger,   'تشيز برجر كرسبي دجاج', 'صدر دجاج مقرمش متبل مع جبنة شيدر وخس وصلصة هاني ماسترد.', 58.00, 0, 'https://images.unsplash.com/photo-1550547660-d9450f859349?w=800&q=80', 12, true, false, 4.70, 46),
    (v_rest_3, v_cat_shawarma, 'راب شاورما دجاج مقرمش', 'دجاج متبل على الطريقة الشامية مع ثومية، مخلل وبطاطس داخل خبز صاج محمص.', 48.00, 0, 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=800&q=80', 12, true, false, 4.60, 44),
    (v_rest_3, v_cat_sushi,    'بوكس سوشي بريميوم (24 قطعة)', 'تشكيلة سلمون، تونة، كرانشي رول وأفوكادو مع صويا وواسابي وزنجبيل.', 165.00, 15, 'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?w=800&q=80', 25, true, true, 4.90, 61);

end $$;
