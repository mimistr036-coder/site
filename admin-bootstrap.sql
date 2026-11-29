-- First administrator setup
-- 1. Register your own account in Dead Message.
-- 2. Replace dead_username below with that account's exact username.
-- 3. Run this once in Supabase Dashboard → SQL Editor as the project owner.
-- 4. Sign out and back in, then open admin.html.
-- Do not run this through the website/API; this is a privileged owner-only bootstrap.
update public.profiles
set role = 'admin'
where username = 'dead_username';

-- Verify: should return exactly your account and role=admin.
select username, display_name, role
from public.profiles
where username = 'dead_username';
