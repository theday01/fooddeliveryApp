-- =====================================================================
-- YALLA EAT — Update Verified Real Photos for All 8 Restaurants & 21 Meals
-- Safe, idempotent UPDATE script (does not wipe any orders/data).
-- Every image URL was visually verified (halal, accurate dish match, HTTP 200).
-- =====================================================================

begin;

-- 1. All 8 Moroccan restaurants (image_url + cover_url)
update public.restaurants set
  image_url = 'https://images.unsplash.com/photo-1541518763669-27fef04b14ea?auto=format&fit=crop&w=800&q=80',
  cover_url = 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1200&q=80'
where id = '44444444-4444-4444-8444-444444444401'; -- مطعم دار الضيافة

update public.restaurants set
  image_url = 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=800&q=80',
  cover_url = 'https://images.unsplash.com/photo-1550547660-d9450f859349?auto=format&fit=crop&w=1200&q=80'
where id = '44444444-4444-4444-8444-444444444402'; -- سناك برجر المعاريف

update public.restaurants set
  image_url = 'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?auto=format&fit=crop&w=800&q=80',
  cover_url = 'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=1200&q=80'
where id = '44444444-4444-4444-8444-444444444403'; -- بيتزيريا نابولي كازا

update public.restaurants set
  image_url = 'https://images.unsplash.com/photo-1705359573325-f2006d5e459f?auto=format&fit=crop&w=800&q=80',
  cover_url = 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=1200&q=80'
where id = '44444444-4444-4444-8444-444444444404'; -- مشاوي أطلس الفحم

update public.restaurants set
  image_url = 'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?auto=format&fit=crop&w=800&q=80',
  cover_url = 'https://images.unsplash.com/photo-1553621042-f6e147245754?auto=format&fit=crop&w=1200&q=80'
where id = '44444444-4444-4444-8444-444444444405'; -- سوشي مارينا طنجة

update public.restaurants set
  image_url = 'https://images.unsplash.com/photo-1598110750624-207050c4f28c?auto=format&fit=crop&w=800&q=80',
  cover_url = 'https://images.unsplash.com/photo-1509440159596-0249088772ff?auto=format&fit=crop&w=1200&q=80'
where id = '44444444-4444-4444-8444-444444444406'; -- مخبزة وحلويات الفردوس

update public.restaurants set
  image_url = 'https://images.unsplash.com/photo-1630175860333-5131bda75071?auto=format&fit=crop&w=800&q=80',
  cover_url = 'https://images.unsplash.com/photo-1636832966195-fd08d6822b68?auto=format&fit=crop&w=1200&q=80'
where id = '44444444-4444-4444-8444-444444444407'; -- ريستورون لؤلؤة البحر

update public.restaurants set
  image_url = 'https://images.unsplash.com/photo-1603569283847-aa295f0d016a?auto=format&fit=crop&w=800&q=80',
  cover_url = 'https://images.unsplash.com/photo-1554118811-1e0d58224f24?auto=format&fit=crop&w=1200&q=80'
where id = '44444444-4444-4444-8444-444444444408'; -- مقهى وعصائر الأندلس

-- 2. All 21 meals (image_url + multi-photo image_urls gallery)
update public.meals set
  image_url = 'https://images.unsplash.com/photo-1541518763669-27fef04b14ea?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1541518763669-27fef04b14ea?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555501';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1749993086443-93a5a88eb4c2?auto=format&fit=crop&w=800&q=80',
  image_urls = array['https://images.unsplash.com/photo-1749993086443-93a5a88eb4c2?auto=format&fit=crop&w=800&q=80']
where id = '55555555-5555-4555-8555-555555555502';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1608039783021-6116a558f0c5?auto=format&fit=crop&w=800&q=80',
  image_urls = array['https://images.unsplash.com/photo-1608039783021-6116a558f0c5?auto=format&fit=crop&w=800&q=80']
where id = '55555555-5555-4555-8555-555555555503';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1633677658580-2535af0cfb00?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555504';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1550547660-d9450f859349?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555505';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1565299585323-38d6b0865b47?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1565299585323-38d6b0865b47?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1599974579688-8dbdd335c77f?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555506';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1528736235302-52922df5c122?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1528736235302-52922df5c122?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555507';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555508';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1773620496832-9b62e8912452?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1773620496832-9b62e8912452?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555509';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555510';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1705359573325-f2006d5e459f?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555511';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1700680057041-e2c682a6e614?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1700680057041-e2c682a6e614?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1705359573325-f2006d5e459f?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555512';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1553621042-f6e147245754?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1553621042-f6e147245754?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555513';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1579584425555-c3ce17fd4351?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1579584425555-c3ce17fd4351?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555514';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1598110750624-207050c4f28c?auto=format&fit=crop&w=800&q=80',
  image_urls = array['https://images.unsplash.com/photo-1598110750624-207050c4f28c?auto=format&fit=crop&w=800&q=80']
where id = '55555555-5555-4555-8555-555555555515';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1608039783021-6116a558f0c5?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1608039783021-6116a558f0c5?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1598110750624-207050c4f28c?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555516';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1633677658580-2535af0cfb00?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1633677658580-2535af0cfb00?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1598110750624-207050c4f28c?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555517';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1630175860333-5131bda75071?auto=format&fit=crop&w=800&q=80',
  image_urls = array['https://images.unsplash.com/photo-1630175860333-5131bda75071?auto=format&fit=crop&w=800&q=80']
where id = '55555555-5555-4555-8555-555555555518';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1636832966195-fd08d6822b68?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1636832966195-fd08d6822b68?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555519';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1557753478-d111aef068be?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1557753478-d111aef068be?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1759006249055-8c4030a2d56a?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555520';

update public.meals set
  image_url = 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?auto=format&fit=crop&w=800&q=80',
  image_urls = array[
    'https://images.unsplash.com/photo-1600271886742-f049cd451bba?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1603803721487-97009eb7f8db?auto=format&fit=crop&w=800&q=80'
  ]
where id = '55555555-5555-4555-8555-555555555521';

commit;
