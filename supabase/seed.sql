-- =====================================================================
-- YALLA EAT - Seed Categories & Platform Coupons
-- Note: Safe to run right after schema.sql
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

insert into public.coupons (restaurant_id, code, discount_percent, min_order_amount, is_active, expires_at) values
  (null, 'YALLA10', 10, 50.00, true, now() + interval '1 year'),
  (null, 'WELCOME20', 20, 100.00, true, now() + interval '1 year'),
  (null, 'CASA15', 15, 75.00, true, now() + interval '1 year')
on conflict (code) do nothing;
