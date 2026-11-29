-- User theme/emoji preferences and admin-uploaded custom emoji pack
create table if not exists public.user_settings (
  user_id uuid primary key references auth.users(id) on delete cascade,
  theme text not null default 'light' check(theme in ('light','dark')),
  emoji_recents text[] not null default '{}',
  updated_at timestamptz not null default now()
);
alter table public.user_settings enable row level security;
drop policy if exists settings_read_self on public.user_settings;
create policy settings_read_self on public.user_settings for select to authenticated using(user_id=auth.uid());
drop policy if exists settings_insert_self on public.user_settings;
create policy settings_insert_self on public.user_settings for insert to authenticated with check(user_id=auth.uid());
drop policy if exists settings_update_self on public.user_settings;
create policy settings_update_self on public.user_settings for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
grant select,insert,update on public.user_settings to authenticated;

create table if not exists public.custom_emoji (
  id uuid primary key default gen_random_uuid(),
  shortcode text not null unique check(shortcode ~ '^[a-z0-9_]{2,30}$'),
  label text not null check(char_length(label) between 1 and 60),
  storage_path text not null unique,
  uploaded_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);
alter table public.custom_emoji enable row level security;
drop policy if exists custom_emoji_read_auth on public.custom_emoji;
create policy custom_emoji_read_auth on public.custom_emoji for select to authenticated using(true);
drop policy if exists custom_emoji_admin_insert on public.custom_emoji;
create policy custom_emoji_admin_insert on public.custom_emoji for insert to authenticated with check(public.is_site_admin() and uploaded_by=auth.uid());
drop policy if exists custom_emoji_admin_delete on public.custom_emoji;
create policy custom_emoji_admin_delete on public.custom_emoji for delete to authenticated using(public.is_site_admin());
grant select,insert,delete on public.custom_emoji to authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('dead-message-emoji','dead-message-emoji',false,524288,array['image/png','image/webp','image/gif'])
on conflict(id) do update set public=false,file_size_limit=524288,allowed_mime_types=excluded.allowed_mime_types;
drop policy if exists emoji_pack_read_auth on storage.objects;
create policy emoji_pack_read_auth on storage.objects for select to authenticated using(bucket_id='dead-message-emoji');
drop policy if exists emoji_pack_admin_insert on storage.objects;
create policy emoji_pack_admin_insert on storage.objects for insert to authenticated with check(bucket_id='dead-message-emoji' and public.is_site_admin());
drop policy if exists emoji_pack_admin_delete on storage.objects;
create policy emoji_pack_admin_delete on storage.objects for delete to authenticated using(bucket_id='dead-message-emoji' and public.is_site_admin());
