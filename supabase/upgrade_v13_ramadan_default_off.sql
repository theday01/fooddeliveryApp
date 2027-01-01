-- =====================================================================
-- YALLA EAT - Database Upgrade Migration (v13)
-- Ramadan mode is OFF by default. It appears to customers and partners
-- only after the platform admin turns it ON from the admin panel.
-- =====================================================================

-- 1. New rows / new installs: Ramadan mode is disabled by default.
alter table public.platform_settings
  alter column ramadan_mode_enabled set default false;

-- 2. Existing row: turn it off so it stays hidden until the admin enables it.
update public.platform_settings
set ramadan_mode_enabled = false
where ramadan_mode_enabled is true;
