-- =====================================================================
-- YALLA EAT - Seed Categories (v2 - no coupons)
-- =====================================================================

insert into public.meal_categories (name, icon_name, sort_order) values
  ('برجر', 'lunch_dining', 1),
  ('بيتزا', 'local_pizza', 2),
  ('مشاوي', 'outdoor_grill', 3),
  ('أطباق مغربية', 'soup_kitchen', 4),
  ('سوشي وآسيوي', 'ramen_dining', 5),
  ('شاورما وسندويش', 'bakery_dining', 6),
  ('سلطات وصحية', 'eco', 7),
  ('حلويات', 'cake', 8),
  ('مشروبات', 'local_cafe', 9)
on conflict (name) do nothing;
