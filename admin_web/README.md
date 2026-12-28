# لوحة إدارة الأرصدة والتحويلات — YALLA EAT Admin Web

صفحة ويب خاصة لإدارة طلبات تعبئة رصيد المطاعم، عرض صور الوصولات، قبول/رفض التحويلات، تعديل الأرصدة يدوياً، وتعديل العمولة وبيانات البنك مباشرة.

## خطوات التشغيل السريعة (3 دقائق)

1. **تشغيل ملفات قاعدة البيانات في Supabase SQL Editor:**
   - شغّل `supabase/upgrade_v5.sql`
   - ثم شغّل `supabase/upgrade_v6_admin.sql`

2. **إنشاء حساب المدير في Supabase Auth:**
   - ادخل إلى **Authentication → Users → Add user**.
   - البريد الإلكتروني: `dev@anahamza.com`
   - اختر كلمة المرور الخاصة بك وفعّل **Auto Confirm User**.
   - *لأسباب أمنية، لا يتم وضع كلمة المرور داخل ملفات الموقع أبداً؛ الحماية مفعّلة بالكامل من طرف قاعدة البيانات عبر `public.is_platform_admin()`.*

3. **إعداد الاتصال بـ Supabase:**
   - افتح `admin_web/config.js` وضع قيم `SUPABASE_URL` و `SUPABASE_ANON_KEY` (أو أدخلهما مباشرة من زر **إعدادات الاتصال** أسفل نموذج الدخول).

4. **التشغيل أو النشر:**
   - محلياً: افتح `admin_web/index.html` مباشرة في المتصفح.
   - أونلاين: ارفع مجلد `admin_web` على **Netlify / Vercel / Cloudflare Pages / GitHub Pages** للوصول إليه من هاتفك في أي مكان.
