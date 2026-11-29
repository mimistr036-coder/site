-- Dead Message — schema for Supabase/Postgres
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null unique check (username = lower(username) and username ~ '^[a-z0-9_]{3,24}$'),
  display_name text not null default 'Новый пользователь' check (char_length(display_name) between 1 and 48),
  about text not null default '',
  avatar_color text not null default '#8075ff',
  created_at timestamptz not null default now()
);

create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  title text,
  is_group boolean not null default false,
  dm_key text unique,
  created_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((is_group and dm_key is null) or (not is_group))
);

create table if not exists public.conversation_members (
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('member','owner')),
  joined_at timestamptz not null default now(),
  last_read_at timestamptz not null default now(),
  primary key (conversation_id, user_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 4000),
  reply_to uuid references public.messages(id) on delete set null,
  created_at timestamptz not null default now(),
  edited_at timestamptz,
  deleted_at timestamptz
);
create index if not exists messages_conversation_created_idx on public.messages(conversation_id, created_at desc);
create index if not exists members_user_idx on public.conversation_members(user_id, conversation_id);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$
declare
  candidate text;
begin
  candidate := lower(coalesce(new.raw_user_meta_data->>'username', split_part(new.email, '@', 1), 'ghost'));
  candidate := regexp_replace(candidate, '[^a-z0-9_]', '_', 'g');
  candidate := left(candidate, 24);
  if length(candidate) < 3 then candidate := 'ghost_' || left(new.id::text, 6); end if;
  if exists(select 1 from public.profiles where username = candidate) then
    candidate := left(candidate, 16) || '_' || left(new.id::text, 7);
  end if;
  insert into public.profiles(id, username, display_name, avatar_color)
  values(new.id, candidate,
    left(coalesce(nullif(new.raw_user_meta_data->>'display_name',''), candidate), 48),
    coalesce(new.raw_user_meta_data->>'avatar_color', '#8075ff'))
  on conflict (id) do nothing;
  return new;
end;
$$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.is_conversation_member(p_conversation uuid)
returns boolean language sql stable security definer set search_path = public
as $$ select exists(select 1 from public.conversation_members where conversation_id = p_conversation and user_id = auth.uid()); $$;

create or replace function public.open_dm(p_target uuid)
returns uuid language plpgsql security definer set search_path = public
as $$
declare me uuid := auth.uid(); key text; cid uuid;
begin
  if me is null then raise exception 'Требуется авторизация'; end if;
  if p_target is null or p_target = me then raise exception 'Нельзя открыть диалог с собой'; end if;
  if not exists(select 1 from public.profiles where id = p_target) then raise exception 'Пользователь не найден'; end if;
  key := least(me::text, p_target::text) || ':' || greatest(me::text, p_target::text);
  insert into public.conversations(is_group, dm_key, created_by) values(false, key, me)
  on conflict (dm_key) do nothing;
  select id into cid from public.conversations where dm_key = key;
  insert into public.conversation_members(conversation_id,user_id,role) values(cid,me,'owner'),(cid,p_target,'member') on conflict do nothing;
  return cid;
end;
$$;

create or replace function public.create_group(p_title text, p_members uuid[])
returns uuid language plpgsql security definer set search_path = public
as $$
declare me uuid := auth.uid(); cid uuid; member uuid;
begin
  if me is null then raise exception 'Требуется авторизация'; end if;
  if char_length(trim(coalesce(p_title,''))) not between 1 and 48 then raise exception 'Название: от 1 до 48 символов'; end if;
  insert into public.conversations(title,is_group,created_by) values(trim(p_title),true,me) returning id into cid;
  insert into public.conversation_members(conversation_id,user_id,role) values(cid,me,'owner');
  foreach member in array coalesce(p_members, array[]::uuid[]) loop
    if exists(select 1 from public.profiles where id=member) and member <> me then
      insert into public.conversation_members(conversation_id,user_id,role) values(cid,member,'member') on conflict do nothing;
    end if;
  end loop;
  return cid;
end;
$$;

create or replace function public.search_people(p_query text)
returns table(id uuid, username text, display_name text, about text, avatar_color text)
language sql stable security definer set search_path = public
as $$
  select p.id,p.username,p.display_name,p.about,p.avatar_color
  from public.profiles p
  where auth.uid() is not null and p.id <> auth.uid()
    and (p.username ilike '%' || left(trim(coalesce(p_query,'')),40) || '%'
      or p.display_name ilike '%' || left(trim(coalesce(p_query,'')),40) || '%')
  order by p.username limit 20;
$$;

create or replace function public.touch_conversation()
returns trigger language plpgsql set search_path = public
as $$ begin update public.conversations set updated_at = new.created_at where id = new.conversation_id; return new; end; $$;
drop trigger if exists on_message_created on public.messages;
create trigger on_message_created after insert on public.messages for each row execute procedure public.touch_conversation();

alter table public.profiles enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;

drop policy if exists profiles_read_signed_in on public.profiles;
create policy profiles_read_signed_in on public.profiles for select to authenticated using (true);
drop policy if exists profiles_update_self on public.profiles;
create policy profiles_update_self on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists conversations_read_members on public.conversations;
create policy conversations_read_members on public.conversations for select to authenticated using (public.is_conversation_member(id));
drop policy if exists conversations_create_self on public.conversations;
create policy conversations_create_self on public.conversations for insert to authenticated with check (created_by = auth.uid());

drop policy if exists members_read_conversation on public.conversation_members;
create policy members_read_conversation on public.conversation_members for select to authenticated using (user_id = auth.uid() or public.is_conversation_member(conversation_id));
drop policy if exists members_update_self on public.conversation_members;
create policy members_update_self on public.conversation_members for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists messages_read_members on public.messages;
create policy messages_read_members on public.messages for select to authenticated using (public.is_conversation_member(conversation_id));
drop policy if exists messages_send_as_self on public.messages;
create policy messages_send_as_self on public.messages for insert to authenticated with check (sender_id = auth.uid() and public.is_conversation_member(conversation_id));
drop policy if exists messages_edit_own on public.messages;
create policy messages_edit_own on public.messages for update to authenticated using (sender_id = auth.uid() and public.is_conversation_member(conversation_id)) with check (sender_id = auth.uid() and public.is_conversation_member(conversation_id));
drop policy if exists messages_delete_own on public.messages;
create policy messages_delete_own on public.messages for delete to authenticated using (sender_id = auth.uid() and public.is_conversation_member(conversation_id));

grant usage on schema public to authenticated;
grant select, update on public.profiles to authenticated;
grant select, insert on public.conversations to authenticated;
grant select, update on public.conversation_members to authenticated;
grant select, insert, update, delete on public.messages to authenticated;
grant execute on function public.open_dm(uuid) to authenticated;
grant execute on function public.create_group(text,uuid[]) to authenticated;
grant execute on function public.search_people(text) to authenticated;

-- Realtime messages (safe to run repeatedly)
do $$ begin
  alter publication supabase_realtime add table public.messages;
exception when duplicate_object then null;
when undefined_object then null;
end $$;
-- Dead Message v1.1: groups, reactions, pinned messages, search and private attachments
alter table public.messages add column if not exists attachment_path text;
alter table public.messages add column if not exists attachment_name text;
alter table public.messages add column if not exists attachment_type text;
alter table public.messages add column if not exists attachment_size bigint;

create table if not exists public.message_reactions (
  message_id uuid not null references public.messages(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  emoji text not null check (emoji in ('👍','❤️','😂','😮','😢','🔥','🎉','👎')),
  created_at timestamptz not null default now(),
  primary key(message_id,user_id,emoji)
);
create index if not exists message_reactions_message_idx on public.message_reactions(message_id);
alter table public.message_reactions enable row level security;
drop policy if exists reactions_read_members on public.message_reactions;
create policy reactions_read_members on public.message_reactions for select to authenticated using (exists(select 1 from public.messages m where m.id=message_id and public.is_conversation_member(m.conversation_id)));
drop policy if exists reactions_add_self on public.message_reactions;
create policy reactions_add_self on public.message_reactions for insert to authenticated with check (user_id=auth.uid() and exists(select 1 from public.messages m where m.id=message_id and public.is_conversation_member(m.conversation_id)));
drop policy if exists reactions_delete_self on public.message_reactions;
create policy reactions_delete_self on public.message_reactions for delete to authenticated using (user_id=auth.uid());
grant select,insert,delete on public.message_reactions to authenticated;

create table if not exists public.pinned_messages (
  conversation_id uuid primary key references public.conversations(id) on delete cascade,
  message_id uuid not null references public.messages(id) on delete cascade,
  pinned_by uuid not null references auth.users(id) on delete cascade,
  pinned_at timestamptz not null default now()
);
alter table public.pinned_messages enable row level security;
drop policy if exists pins_read_members on public.pinned_messages;
create policy pins_read_members on public.pinned_messages for select to authenticated using(public.is_conversation_member(conversation_id));
drop policy if exists pins_write_members on public.pinned_messages;
create policy pins_write_members on public.pinned_messages for all to authenticated using(public.is_conversation_member(conversation_id)) with check(public.is_conversation_member(conversation_id) and pinned_by=auth.uid());
grant select,insert,update,delete on public.pinned_messages to authenticated;

create or replace function public.toggle_pin(p_conversation uuid,p_message uuid)
returns boolean language plpgsql security definer set search_path=public
as $$
begin
  if auth.uid() is null or not public.is_conversation_member(p_conversation) then raise exception 'Нет доступа к этому чату'; end if;
  if not exists(select 1 from public.messages where id=p_message and conversation_id=p_conversation) then raise exception 'Сообщение не найдено'; end if;
  delete from public.pinned_messages where conversation_id=p_conversation and message_id=p_message;
  if found then return false; end if;
  insert into public.pinned_messages(conversation_id,message_id,pinned_by) values(p_conversation,p_message,auth.uid())
  on conflict(conversation_id) do update set message_id=excluded.message_id,pinned_by=excluded.pinned_by,pinned_at=now();
  return true;
end;
$$;
grant execute on function public.toggle_pin(uuid,uuid) to authenticated;

create or replace function public.search_messages(p_query text)
returns table(message_id uuid,conversation_id uuid,conversation_title text,sender_id uuid,sender_name text,body text,created_at timestamptz)
language sql stable security definer set search_path=public
as $$
  select m.id,m.conversation_id,coalesce(c.title,p2.display_name),m.sender_id,coalesce(p.display_name,p.username),m.body,m.created_at
  from public.messages m
  join public.conversations c on c.id=m.conversation_id
  left join public.profiles p on p.id=m.sender_id
  left join public.profiles p2 on p2.id=c.created_by
  where auth.uid() is not null and public.is_conversation_member(m.conversation_id)
    and m.deleted_at is null and coalesce(p_query,'')<>'' and m.body ilike '%'||left(trim(p_query),100)||'%'
  order by m.created_at desc limit 50;
$$;
grant execute on function public.search_messages(text) to authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('dead-message-files','dead-message-files',false,10485760,array['image/jpeg','image/png','image/gif','image/webp','application/pdf','text/plain','audio/webm','audio/ogg','audio/mpeg','audio/mp4','video/mp4'])
on conflict(id) do update set public=false,file_size_limit=10485760,allowed_mime_types=excluded.allowed_mime_types;
drop policy if exists dead_files_select_members on storage.objects;
create policy dead_files_select_members on storage.objects for select to authenticated using(bucket_id='dead-message-files' and public.is_conversation_member((storage.foldername(name))[1]::uuid));
drop policy if exists dead_files_insert_members on storage.objects;
create policy dead_files_insert_members on storage.objects for insert to authenticated with check(bucket_id='dead-message-files' and (storage.foldername(name))[2]=auth.uid()::text and public.is_conversation_member((storage.foldername(name))[1]::uuid));
drop policy if exists dead_files_delete_self on storage.objects;
create policy dead_files_delete_self on storage.objects for delete to authenticated using(bucket_id='dead-message-files' and (storage.foldername(name))[2]=auth.uid()::text and public.is_conversation_member((storage.foldername(name))[1]::uuid));
-- Realtime notifications for message reactions, pins and read receipts.
do $$ begin
  alter publication supabase_realtime add table public.message_reactions;
exception when duplicate_object then null; when undefined_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.pinned_messages;
exception when duplicate_object then null; when undefined_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.conversation_members;
exception when duplicate_object then null; when undefined_object then null; end $$;
-- Dead Message v2: secure site administration
alter table public.profiles add column if not exists role text not null default 'user';
alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles add constraint profiles_role_check check(role in ('user','admin'));

create or replace function public.is_site_admin()
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin'); $$;
revoke all on function public.is_site_admin() from public;
grant execute on function public.is_site_admin() to authenticated;

create or replace function public.protect_profile_role()
returns trigger language plpgsql set search_path=public
as $$
begin
  if old.role is distinct from new.role
     and current_user not in ('postgres','supabase_admin','service_role')
     and not public.is_site_admin() then
    raise exception 'Only site administrators can change account roles';
  end if;
  return new;
end;
$$;
drop trigger if exists protect_profile_role_trigger on public.profiles;
create trigger protect_profile_role_trigger before update of role on public.profiles
for each row execute procedure public.protect_profile_role();

create table if not exists public.site_settings (
  setting_key text primary key,
  setting_value jsonb not null default '{}'::jsonb,
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);
create table if not exists public.admin_audit_log (
  id bigint generated always as identity primary key,
  actor_id uuid references auth.users(id) on delete set null,
  action text not null,
  target_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists admin_audit_created_idx on public.admin_audit_log(created_at desc);
alter table public.site_settings enable row level security;
alter table public.admin_audit_log enable row level security;
drop policy if exists audit_read_admins on public.admin_audit_log;
create policy audit_read_admins on public.admin_audit_log for select to authenticated using(public.is_site_admin());
grant select on public.admin_audit_log to authenticated;
insert into public.site_settings(setting_key,setting_value) values('announcement',jsonb_build_object('enabled',false,'text','')) on conflict(setting_key) do nothing;

create or replace function public.get_public_site_notice()
returns jsonb language sql stable security definer set search_path=public
as $$ select coalesce((select setting_value from public.site_settings where setting_key='announcement'),jsonb_build_object('enabled',false,'text','')); $$;
revoke all on function public.get_public_site_notice() from public;
grant execute on function public.get_public_site_notice() to anon,authenticated;

create or replace function public.admin_stats()
returns jsonb language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  return jsonb_build_object(
    'users',(select count(*) from public.profiles),
    'admins',(select count(*) from public.profiles where role='admin'),
    'new_users_today',(select count(*) from public.profiles where created_at>=date_trunc('day',now())),
    'chats',(select count(*) from public.conversations),
    'groups',(select count(*) from public.conversations where is_group),
    'messages',(select count(*) from public.messages where deleted_at is null),
    'messages_today',(select count(*) from public.messages where created_at>=date_trunc('day',now()) and deleted_at is null),
    'attachments',(select count(*) from public.messages where attachment_path is not null)
  );
end;
$$;

create or replace function public.admin_search_users(p_query text default '')
returns table(user_id uuid,username text,display_name text,email text,role text,created_at timestamptz,last_sign_in_at timestamptz,banned_until timestamptz)
language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  return query select p.id,p.username,p.display_name,u.email::text,p.role,p.created_at,u.last_sign_in_at,u.banned_until
  from public.profiles p join auth.users u on u.id=p.id
  where coalesce(p_query,'')='' or p.username ilike '%'||left(trim(p_query),80)||'%' or p.display_name ilike '%'||left(trim(p_query),80)||'%' or u.email ilike '%'||left(trim(p_query),80)||'%'
  order by p.created_at desc limit 250;
end;
$$;

create or replace function public.admin_set_user_role(p_user uuid,p_role text)
returns void language plpgsql security definer set search_path=public
as $$
declare admin_count integer;
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  if p_role not in ('user','admin') then raise exception 'Недопустимая роль'; end if;
  if not exists(select 1 from public.profiles where id=p_user) then raise exception 'Пользователь не найден'; end if;
  if p_user=auth.uid() and p_role<>'admin' then
    select count(*) into admin_count from public.profiles where role='admin';
    if admin_count<=1 then raise exception 'Нельзя снять роль у последнего администратора'; end if;
  end if;
  update public.profiles set role=p_role where id=p_user;
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),'user_role_changed',p_user::text,jsonb_build_object('role',p_role));
end;
$$;

create or replace function public.admin_set_user_ban(p_user uuid,p_banned boolean)
returns void language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  if p_user=auth.uid() then raise exception 'Нельзя заблокировать свой аккаунт'; end if;
  if exists(select 1 from public.profiles where id=p_user and role='admin') then raise exception 'Сначала сними роль администратора'; end if;
  update auth.users set banned_until=case when p_banned then now()+interval '100 years' else null end where id=p_user;
  if not found then raise exception 'Пользователь не найден'; end if;
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),case when p_banned then 'user_banned' else 'user_unbanned' end,p_user::text,'{}'::jsonb);
end;
$$;

create or replace function public.admin_delete_user(p_user uuid)
returns void language plpgsql security definer set search_path=public
as $$
declare admin_count integer;
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  if p_user=auth.uid() then raise exception 'Нельзя удалить свой аккаунт из панели'; end if;
  if exists(select 1 from public.profiles where id=p_user and role='admin') then raise exception 'Сначала сними роль администратора'; end if;
  if not exists(select 1 from auth.users where id=p_user) then raise exception 'Пользователь не найден'; end if;
  delete from storage.objects o where o.bucket_id='dead-message-files'
    and ((storage.foldername(o.name))[2]=p_user::text or (storage.foldername(o.name))[1] in (select c.id::text from public.conversations c where c.created_by=p_user));
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),'user_deleted',p_user::text,'{}'::jsonb);
  delete from auth.users where id=p_user;
end;
$$;

create or replace function public.admin_list_messages(p_query text default '')
returns table(message_id uuid,conversation_id uuid,conversation_title text,sender_username text,sender_name text,body text,attachment_name text,created_at timestamptz,deleted_at timestamptz)
language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  return query select m.id,m.conversation_id,coalesce(c.title,case when c.is_group then 'Группа' else 'Личный диалог' end),p.username,p.display_name,m.body,m.attachment_name,m.created_at,m.deleted_at
    from public.messages m join public.conversations c on c.id=m.conversation_id left join public.profiles p on p.id=m.sender_id
    where coalesce(p_query,'')='' or m.body ilike '%'||left(trim(p_query),100)||'%' or p.username ilike '%'||left(trim(p_query),80)||'%' or p.display_name ilike '%'||left(trim(p_query),80)||'%'
    order by m.created_at desc limit 150;
end;
$$;

create or replace function public.admin_delete_message(p_message uuid)
returns void language plpgsql security definer set search_path=public
as $$
declare fpath text;
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  select attachment_path into fpath from public.messages where id=p_message;
  if not found then raise exception 'Сообщение не найдено'; end if;
  if fpath is not null then delete from storage.objects where bucket_id='dead-message-files' and name=fpath; end if;
  update public.messages set body='Сообщение удалено модератором',deleted_at=now(),attachment_path=null,attachment_name=null,attachment_type=null,attachment_size=null where id=p_message;
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),'message_removed',p_message::text,'{}'::jsonb);
end;
$$;

create or replace function public.admin_list_conversations(p_query text default '')
returns table(conversation_id uuid,title text,is_group boolean,created_by uuid,created_at timestamptz,updated_at timestamptz,members_count bigint,messages_count bigint)
language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  return query select c.id,coalesce(c.title,case when c.is_group then 'Группа' else 'Личный диалог' end),c.is_group,c.created_by,c.created_at,c.updated_at,
    (select count(*) from public.conversation_members cm where cm.conversation_id=c.id),
    (select count(*) from public.messages m where m.conversation_id=c.id)
  from public.conversations c where coalesce(p_query,'')='' or c.title ilike '%'||left(trim(p_query),80)||'%'
  order by c.updated_at desc limit 150;
end;
$$;

create or replace function public.admin_delete_conversation(p_conversation uuid)
returns void language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  if not exists(select 1 from public.conversations where id=p_conversation) then raise exception 'Чат не найден'; end if;
  delete from storage.objects where bucket_id='dead-message-files' and (storage.foldername(name))[1]=p_conversation::text;
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),'conversation_deleted',p_conversation::text,'{}'::jsonb);
  delete from public.conversations where id=p_conversation;
end;
$$;

create or replace function public.admin_update_announcement(p_text text,p_enabled boolean)
returns void language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  if char_length(coalesce(p_text,''))>500 then raise exception 'Объявление ограничено 500 символами'; end if;
  insert into public.site_settings(setting_key,setting_value,updated_by,updated_at)
  values('announcement',jsonb_build_object('enabled',p_enabled,'text',trim(coalesce(p_text,''))),auth.uid(),now())
  on conflict(setting_key) do update set setting_value=excluded.setting_value,updated_by=excluded.updated_by,updated_at=now();
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),'announcement_updated','announcement',jsonb_build_object('enabled',p_enabled));
end;
$$;

create or replace function public.admin_recent_actions()
returns table(id bigint,actor_name text,action text,target_id text,details jsonb,created_at timestamptz)
language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  return query select a.id,coalesce(p.display_name,p.username,'Администратор'),a.action,a.target_id,a.details,a.created_at
  from public.admin_audit_log a left join public.profiles p on p.id=a.actor_id order by a.created_at desc limit 30;
end;
$$;

revoke all on function public.admin_stats() from public;
revoke all on function public.admin_search_users(text) from public;
revoke all on function public.admin_set_user_role(uuid,text) from public;
revoke all on function public.admin_set_user_ban(uuid,boolean) from public;
revoke all on function public.admin_delete_user(uuid) from public;
revoke all on function public.admin_list_messages(text) from public;
revoke all on function public.admin_delete_message(uuid) from public;
revoke all on function public.admin_list_conversations(text) from public;
revoke all on function public.admin_delete_conversation(uuid) from public;
revoke all on function public.admin_update_announcement(text,boolean) from public;
revoke all on function public.admin_recent_actions() from public;
grant execute on function public.admin_stats() to authenticated;
grant execute on function public.admin_search_users(text) to authenticated;
grant execute on function public.admin_set_user_role(uuid,text) to authenticated;
grant execute on function public.admin_set_user_ban(uuid,boolean) to authenticated;
grant execute on function public.admin_delete_user(uuid) to authenticated;
grant execute on function public.admin_list_messages(text) to authenticated;
grant execute on function public.admin_delete_message(uuid) to authenticated;
grant execute on function public.admin_list_conversations(text) to authenticated;
grant execute on function public.admin_delete_conversation(uuid) to authenticated;
grant execute on function public.admin_update_announcement(text,boolean) to authenticated;
grant execute on function public.admin_recent_actions() to authenticated;
-- Dead Message v2: secure site administration
alter table public.profiles add column if not exists role text not null default 'user';
alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles add constraint profiles_role_check check(role in ('user','admin'));

create or replace function public.is_site_admin()
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin'); $$;
revoke all on function public.is_site_admin() from public;
grant execute on function public.is_site_admin() to authenticated;

create or replace function public.protect_profile_role()
returns trigger language plpgsql set search_path=public
as $$
begin
  if old.role is distinct from new.role
     and current_user not in ('postgres','supabase_admin','service_role')
     and not public.is_site_admin() then
    raise exception 'Only site administrators can change account roles';
  end if;
  return new;
end;
$$;
drop trigger if exists protect_profile_role_trigger on public.profiles;
create trigger protect_profile_role_trigger before update of role on public.profiles
for each row execute procedure public.protect_profile_role();

create table if not exists public.site_settings (
  setting_key text primary key,
  setting_value jsonb not null default '{}'::jsonb,
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);
create table if not exists public.admin_audit_log (
  id bigint generated always as identity primary key,
  actor_id uuid references auth.users(id) on delete set null,
  action text not null,
  target_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists admin_audit_created_idx on public.admin_audit_log(created_at desc);
alter table public.site_settings enable row level security;
alter table public.admin_audit_log enable row level security;
drop policy if exists audit_read_admins on public.admin_audit_log;
create policy audit_read_admins on public.admin_audit_log for select to authenticated using(public.is_site_admin());
grant select on public.admin_audit_log to authenticated;
insert into public.site_settings(setting_key,setting_value) values('announcement',jsonb_build_object('enabled',false,'text','')) on conflict(setting_key) do nothing;

create or replace function public.get_public_site_notice()
returns jsonb language sql stable security definer set search_path=public
as $$ select coalesce((select setting_value from public.site_settings where setting_key='announcement'),jsonb_build_object('enabled',false,'text','')); $$;
revoke all on function public.get_public_site_notice() from public;
grant execute on function public.get_public_site_notice() to anon,authenticated;

create or replace function public.admin_stats()
returns jsonb language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  return jsonb_build_object(
    'users',(select count(*) from public.profiles),
    'admins',(select count(*) from public.profiles where role='admin'),
    'new_users_today',(select count(*) from public.profiles where created_at>=date_trunc('day',now())),
    'chats',(select count(*) from public.conversations),
    'groups',(select count(*) from public.conversations where is_group),
    'messages',(select count(*) from public.messages where deleted_at is null),
    'messages_today',(select count(*) from public.messages where created_at>=date_trunc('day',now()) and deleted_at is null),
    'attachments',(select count(*) from public.messages where attachment_path is not null)
  );
end;
$$;

create or replace function public.admin_search_users(p_query text default '')
returns table(user_id uuid,username text,display_name text,email text,role text,created_at timestamptz,last_sign_in_at timestamptz,banned_until timestamptz)
language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  return query select p.id,p.username,p.display_name,u.email::text,p.role,p.created_at,u.last_sign_in_at,u.banned_until
  from public.profiles p join auth.users u on u.id=p.id
  where coalesce(p_query,'')='' or p.username ilike '%'||left(trim(p_query),80)||'%' or p.display_name ilike '%'||left(trim(p_query),80)||'%' or u.email ilike '%'||left(trim(p_query),80)||'%'
  order by p.created_at desc limit 250;
end;
$$;

create or replace function public.admin_set_user_role(p_user uuid,p_role text)
returns void language plpgsql security definer set search_path=public
as $$
declare admin_count integer;
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  if p_role not in ('user','admin') then raise exception 'Недопустимая роль'; end if;
  if not exists(select 1 from public.profiles where id=p_user) then raise exception 'Пользователь не найден'; end if;
  if p_user=auth.uid() and p_role<>'admin' then
    select count(*) into admin_count from public.profiles where role='admin';
    if admin_count<=1 then raise exception 'Нельзя снять роль у последнего администратора'; end if;
  end if;
  update public.profiles set role=p_role where id=p_user;
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),'user_role_changed',p_user::text,jsonb_build_object('role',p_role));
end;
$$;

create or replace function public.admin_set_user_ban(p_user uuid,p_banned boolean)
returns void language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  if p_user=auth.uid() then raise exception 'Нельзя заблокировать свой аккаунт'; end if;
  if exists(select 1 from public.profiles where id=p_user and role='admin') then raise exception 'Сначала сними роль администратора'; end if;
  update auth.users set banned_until=case when p_banned then now()+interval '100 years' else null end where id=p_user;
  if not found then raise exception 'Пользователь не найден'; end if;
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),case when p_banned then 'user_banned' else 'user_unbanned' end,p_user::text,'{}'::jsonb);
end;
$$;

create or replace function public.admin_delete_user(p_user uuid)
returns void language plpgsql security definer set search_path=public
as $$
declare admin_count integer;
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  if p_user=auth.uid() then raise exception 'Нельзя удалить свой аккаунт из панели'; end if;
  if exists(select 1 from public.profiles where id=p_user and role='admin') then raise exception 'Сначала сними роль администратора'; end if;
  if not exists(select 1 from auth.users where id=p_user) then raise exception 'Пользователь не найден'; end if;
  delete from storage.objects o where o.bucket_id='dead-message-files'
    and ((storage.foldername(o.name))[2]=p_user::text or (storage.foldername(o.name))[1] in (select c.id::text from public.conversations c where c.created_by=p_user));
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),'user_deleted',p_user::text,'{}'::jsonb);
  delete from auth.users where id=p_user;
end;
$$;

create or replace function public.admin_list_messages(p_query text default '')
returns table(message_id uuid,conversation_id uuid,conversation_title text,sender_username text,sender_name text,body text,attachment_name text,created_at timestamptz,deleted_at timestamptz)
language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  return query select m.id,m.conversation_id,coalesce(c.title,case when c.is_group then 'Группа' else 'Личный диалог' end),p.username,p.display_name,m.body,m.attachment_name,m.created_at,m.deleted_at
    from public.messages m join public.conversations c on c.id=m.conversation_id left join public.profiles p on p.id=m.sender_id
    where coalesce(p_query,'')='' or m.body ilike '%'||left(trim(p_query),100)||'%' or p.username ilike '%'||left(trim(p_query),80)||'%' or p.display_name ilike '%'||left(trim(p_query),80)||'%'
    order by m.created_at desc limit 150;
end;
$$;

create or replace function public.admin_delete_message(p_message uuid)
returns void language plpgsql security definer set search_path=public
as $$
declare fpath text;
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  select attachment_path into fpath from public.messages where id=p_message;
  if not found then raise exception 'Сообщение не найдено'; end if;
  if fpath is not null then delete from storage.objects where bucket_id='dead-message-files' and name=fpath; end if;
  update public.messages set body='Сообщение удалено модератором',deleted_at=now(),attachment_path=null,attachment_name=null,attachment_type=null,attachment_size=null where id=p_message;
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),'message_removed',p_message::text,'{}'::jsonb);
end;
$$;

create or replace function public.admin_list_conversations(p_query text default '')
returns table(conversation_id uuid,title text,is_group boolean,created_by uuid,created_at timestamptz,updated_at timestamptz,members_count bigint,messages_count bigint)
language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  return query select c.id,coalesce(c.title,case when c.is_group then 'Группа' else 'Личный диалог' end),c.is_group,c.created_by,c.created_at,c.updated_at,
    (select count(*) from public.conversation_members cm where cm.conversation_id=c.id),
    (select count(*) from public.messages m where m.conversation_id=c.id)
  from public.conversations c where coalesce(p_query,'')='' or c.title ilike '%'||left(trim(p_query),80)||'%'
  order by c.updated_at desc limit 150;
end;
$$;

create or replace function public.admin_delete_conversation(p_conversation uuid)
returns void language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  if not exists(select 1 from public.conversations where id=p_conversation) then raise exception 'Чат не найден'; end if;
  delete from storage.objects where bucket_id='dead-message-files' and (storage.foldername(name))[1]=p_conversation::text;
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),'conversation_deleted',p_conversation::text,'{}'::jsonb);
  delete from public.conversations where id=p_conversation;
end;
$$;

create or replace function public.admin_update_announcement(p_text text,p_enabled boolean)
returns void language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  if char_length(coalesce(p_text,''))>500 then raise exception 'Объявление ограничено 500 символами'; end if;
  insert into public.site_settings(setting_key,setting_value,updated_by,updated_at)
  values('announcement',jsonb_build_object('enabled',p_enabled,'text',trim(coalesce(p_text,''))),auth.uid(),now())
  on conflict(setting_key) do update set setting_value=excluded.setting_value,updated_by=excluded.updated_by,updated_at=now();
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),'announcement_updated','announcement',jsonb_build_object('enabled',p_enabled));
end;
$$;

create or replace function public.admin_recent_actions()
returns table(id bigint,actor_name text,action text,target_id text,details jsonb,created_at timestamptz)
language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  return query select a.id,coalesce(p.display_name,p.username,'Администратор'),a.action,a.target_id,a.details,a.created_at
  from public.admin_audit_log a left join public.profiles p on p.id=a.actor_id order by a.created_at desc limit 30;
end;
$$;

revoke all on function public.admin_stats() from public;
revoke all on function public.admin_search_users(text) from public;
revoke all on function public.admin_set_user_role(uuid,text) from public;
revoke all on function public.admin_set_user_ban(uuid,boolean) from public;
revoke all on function public.admin_delete_user(uuid) from public;
revoke all on function public.admin_list_messages(text) from public;
revoke all on function public.admin_delete_message(uuid) from public;
revoke all on function public.admin_list_conversations(text) from public;
revoke all on function public.admin_delete_conversation(uuid) from public;
revoke all on function public.admin_update_announcement(text,boolean) from public;
revoke all on function public.admin_recent_actions() from public;
grant execute on function public.admin_stats() to authenticated;
grant execute on function public.admin_search_users(text) to authenticated;
grant execute on function public.admin_set_user_role(uuid,text) to authenticated;
grant execute on function public.admin_set_user_ban(uuid,boolean) to authenticated;
grant execute on function public.admin_delete_user(uuid) to authenticated;
grant execute on function public.admin_list_messages(text) to authenticated;
grant execute on function public.admin_delete_message(uuid) to authenticated;
grant execute on function public.admin_list_conversations(text) to authenticated;
grant execute on function public.admin_delete_conversation(uuid) to authenticated;
grant execute on function public.admin_update_announcement(text,boolean) to authenticated;
grant execute on function public.admin_recent_actions() to authenticated;
-- Public registration controls from the admin panel.
insert into public.site_settings(setting_key,setting_value)
values('registration',jsonb_build_object('enabled',true))
on conflict(setting_key) do nothing;

create or replace function public.get_public_site_notice()
returns jsonb language sql stable security definer set search_path=public
as $$
select jsonb_build_object(
  'enabled',coalesce((select (setting_value->>'enabled')::boolean from public.site_settings where setting_key='announcement'),false),
  'text',coalesce((select setting_value->>'text' from public.site_settings where setting_key='announcement'),''),
  'registration_enabled',coalesce((select (setting_value->>'enabled')::boolean from public.site_settings where setting_key='registration'),true)
);
$$;

create or replace function public.admin_update_registration(p_enabled boolean)
returns void language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  insert into public.site_settings(setting_key,setting_value,updated_by,updated_at)
  values('registration',jsonb_build_object('enabled',p_enabled),auth.uid(),now())
  on conflict(setting_key) do update set setting_value=excluded.setting_value,updated_by=excluded.updated_by,updated_at=now();
  insert into public.admin_audit_log(actor_id,action,target_id,details)
  values(auth.uid(),'registration_updated','registration',jsonb_build_object('enabled',p_enabled));
end;
$$;
revoke all on function public.admin_update_registration(boolean) from public;
grant execute on function public.admin_update_registration(boolean) to authenticated;
-- Public registration controls from the admin panel.
insert into public.site_settings(setting_key,setting_value)
values('registration',jsonb_build_object('enabled',true))
on conflict(setting_key) do nothing;

create or replace function public.get_public_site_notice()
returns jsonb language sql stable security definer set search_path=public
as $$
select jsonb_build_object(
  'enabled',coalesce((select (setting_value->>'enabled')::boolean from public.site_settings where setting_key='announcement'),false),
  'text',coalesce((select setting_value->>'text' from public.site_settings where setting_key='announcement'),''),
  'registration_enabled',coalesce((select (setting_value->>'enabled')::boolean from public.site_settings where setting_key='registration'),true)
);
$$;

create or replace function public.admin_update_registration(p_enabled boolean)
returns void language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  insert into public.site_settings(setting_key,setting_value,updated_by,updated_at)
  values('registration',jsonb_build_object('enabled',p_enabled),auth.uid(),now())
  on conflict(setting_key) do update set setting_value=excluded.setting_value,updated_by=excluded.updated_by,updated_at=now();
  insert into public.admin_audit_log(actor_id,action,target_id,details)
  values(auth.uid(),'registration_updated','registration',jsonb_build_object('enabled',p_enabled));
end;
$$;
revoke all on function public.admin_update_registration(boolean) from public;
grant execute on function public.admin_update_registration(boolean) to authenticated;
-- Let authenticated admins manage private bucket files through Supabase Storage APIs.
drop policy if exists dead_files_select_admin on storage.objects;
create policy dead_files_select_admin on storage.objects for select to authenticated using(bucket_id='dead-message-files' and public.is_site_admin());
drop policy if exists dead_files_delete_admin on storage.objects;
create policy dead_files_delete_admin on storage.objects for delete to authenticated using(bucket_id='dead-message-files' and public.is_site_admin());

create or replace function public.admin_user_attachment_paths(p_user uuid)
returns text[] language plpgsql security definer set search_path=public
as $$
declare result text[];
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  select coalesce(array_agg(distinct m.attachment_path),array[]::text[]) into result
  from public.messages m left join public.conversations c on c.id=m.conversation_id
  where m.attachment_path is not null and (m.sender_id=p_user or c.created_by=p_user);
  return result;
end;
$$;

create or replace function public.admin_conversation_attachment_paths(p_conversation uuid)
returns text[] language plpgsql security definer set search_path=public
as $$
declare result text[];
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  select coalesce(array_agg(attachment_path),array[]::text[]) into result from public.messages where conversation_id=p_conversation and attachment_path is not null;
  return result;
end;
$$;

create or replace function public.admin_message_attachment_path(p_message uuid)
returns text language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  return (select attachment_path from public.messages where id=p_message);
end;
$$;

create or replace function public.admin_delete_user(p_user uuid)
returns void language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  if p_user=auth.uid() then raise exception 'Нельзя удалить свой аккаунт из панели'; end if;
  if exists(select 1 from public.profiles where id=p_user and role='admin') then raise exception 'Сначала сними роль администратора'; end if;
  if not exists(select 1 from auth.users where id=p_user) then raise exception 'Пользователь не найден'; end if;
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),'user_deleted',p_user::text,'{}');
  delete from auth.users where id=p_user;
end;
$$;

create or replace function public.admin_delete_conversation(p_conversation uuid)
returns void language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  if not exists(select 1 from public.conversations where id=p_conversation) then raise exception 'Чат не найден'; end if;
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),'conversation_deleted',p_conversation::text,'{}');
  delete from public.conversations where id=p_conversation;
end;
$$;

create or replace function public.admin_delete_message(p_message uuid)
returns void language plpgsql security definer set search_path=public
as $$
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  if not exists(select 1 from public.messages where id=p_message) then raise exception 'Сообщение не найдено'; end if;
  update public.messages set body='Сообщение удалено модератором',deleted_at=now(),attachment_path=null,attachment_name=null,attachment_type=null,attachment_size=null where id=p_message;
  insert into public.admin_audit_log(actor_id,action,target_id,details) values(auth.uid(),'message_removed',p_message::text,'{}');
end;
$$;

revoke all on function public.admin_user_attachment_paths(uuid) from public;
revoke all on function public.admin_conversation_attachment_paths(uuid) from public;
revoke all on function public.admin_message_attachment_path(uuid) from public;
grant execute on function public.admin_user_attachment_paths(uuid) to authenticated;
grant execute on function public.admin_conversation_attachment_paths(uuid) to authenticated;
grant execute on function public.admin_message_attachment_path(uuid) to authenticated;
-- Enforce disabled signups at the database trigger, not just in browser UI.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path=public
as $$
declare candidate text;
begin
  if coalesce((select (setting_value->>'enabled')::boolean from public.site_settings where setting_key='registration'),true)=false then
    raise exception 'Регистрация временно закрыта администратором';
  end if;
  candidate:=lower(coalesce(new.raw_user_meta_data->>'username',split_part(new.email,'@',1),'ghost'));
  candidate:=regexp_replace(candidate,'[^a-z0-9_]','_','g');
  candidate:=left(candidate,24);
  if length(candidate)<3 then candidate:='ghost_'||left(new.id::text,6); end if;
  if exists(select 1 from public.profiles where username=candidate) then candidate:=left(candidate,16)||'_'||left(new.id::text,7); end if;
  insert into public.profiles(id,username,display_name,avatar_color)
  values(new.id,candidate,left(coalesce(nullif(new.raw_user_meta_data->>'display_name',''),candidate),48),coalesce(new.raw_user_meta_data->>'avatar_color','#8075ff'))
  on conflict(id) do nothing;
  return new;
end;
$$;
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
-- Dead Message v4: public profile/group avatars with owner-only uploads.
alter table public.profiles add column if not exists avatar_path text;
alter table public.conversations add column if not exists avatar_path text;

-- Public reads are necessary for avatars shown in people search and chats;
-- writes remain scoped to the authenticated user's own storage folder.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('dm-avatars','dm-avatars',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict(id) do update set public=true,file_size_limit=5242880,allowed_mime_types=excluded.allowed_mime_types;
drop policy if exists dm_avatars_insert_self on storage.objects;
create policy dm_avatars_insert_self on storage.objects for insert to authenticated
with check(bucket_id='dm-avatars' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists dm_avatars_update_self on storage.objects;
create policy dm_avatars_update_self on storage.objects for update to authenticated
using(bucket_id='dm-avatars' and (storage.foldername(name))[1]=auth.uid()::text)
with check(bucket_id='dm-avatars' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists dm_avatars_delete_self on storage.objects;
create policy dm_avatars_delete_self on storage.objects for delete to authenticated
using(bucket_id='dm-avatars' and (storage.foldername(name))[1]=auth.uid()::text);

-- Keep social sign-ups' provider name rather than falling back to an email slug.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path=public
as $$
declare candidate text; friendly_name text;
begin
  if coalesce((select (setting_value->>'enabled')::boolean from public.site_settings where setting_key='registration'),true)=false then
    raise exception 'Регистрация временно закрыта администратором';
  end if;
  candidate:=lower(coalesce(new.raw_user_meta_data->>'username',split_part(new.email,'@',1),'ghost'));
  candidate:=regexp_replace(candidate,'[^a-z0-9_]','_','g');
  candidate:=left(candidate,24);
  if length(candidate)<3 then candidate:='ghost_'||left(new.id::text,6); end if;
  if exists(select 1 from public.profiles where username=candidate) then candidate:=left(candidate,16)||'_'||left(new.id::text,7); end if;
  friendly_name:=left(coalesce(nullif(new.raw_user_meta_data->>'display_name',''),nullif(new.raw_user_meta_data->>'full_name',''),nullif(new.raw_user_meta_data->>'name',''),candidate),48);
  insert into public.profiles(id,username,display_name,avatar_color,avatar_path)
  values(new.id,candidate,friendly_name,coalesce(new.raw_user_meta_data->>'avatar_color','#3390ec'),null)
  on conflict(id) do nothing;
  return new;
end;
$$;

-- Search results must include the public avatar path.
drop function if exists public.search_people(text);
create function public.search_people(p_query text)
returns table(id uuid, username text, display_name text, about text, avatar_color text, avatar_path text)
language sql stable security definer set search_path=public
as $$
  select p.id,p.username,p.display_name,p.about,p.avatar_color,p.avatar_path
  from public.profiles p
  where auth.uid() is not null and p.id <> auth.uid()
    and (p.username ilike '%' || left(trim(coalesce(p_query,'')),40) || '%'
      or p.display_name ilike '%' || left(trim(coalesce(p_query,'')),40) || '%')
  order by p.username limit 20;
$$;
grant execute on function public.search_people(text) to authenticated;

-- Group photos are changed only by the group creator. The path must be in their own folder.
create or replace function public.set_group_avatar(p_conversation uuid,p_avatar_path text)
returns void language plpgsql security definer set search_path=public
as $$
begin
  if auth.uid() is null then raise exception 'Требуется авторизация'; end if;
  if not exists(select 1 from public.conversations c where c.id=p_conversation and c.is_group and c.created_by=auth.uid()) then
    raise exception 'Только создатель группы может изменить аватар';
  end if;
  if p_avatar_path is not null and p_avatar_path !~ ('^'||auth.uid()::text||'/groups/'||p_conversation::text||'/[A-Za-z0-9._-]+$') then
    raise exception 'Некорректный путь аватара';
  end if;
  update public.conversations set avatar_path=p_avatar_path where id=p_conversation;
end;
$$;
revoke all on function public.set_group_avatar(uuid,text) from public;
grant execute on function public.set_group_avatar(uuid,text) to authenticated;
-- Dead Message v5: public site configuration managed by protected admin RPC.
-- Apply in Supabase Dashboard → SQL Editor after the existing database setup.

insert into public.site_settings(setting_key,setting_value)
values('site_config',jsonb_build_object(
  'site_name','Dead Message',
  'site_description','Личное место для своих',
  'google_login_enabled',false
))
on conflict(setting_key) do nothing;

create or replace function public.get_public_site_notice()
returns jsonb language sql stable security definer set search_path=public
as $$
select jsonb_build_object(
  'enabled',coalesce((select (setting_value->>'enabled')::boolean from public.site_settings where setting_key='announcement'),false),
  'text',coalesce((select setting_value->>'text' from public.site_settings where setting_key='announcement'),''),
  'registration_enabled',coalesce((select (setting_value->>'enabled')::boolean from public.site_settings where setting_key='registration'),true),
  'site_name',coalesce((select setting_value->>'site_name' from public.site_settings where setting_key='site_config'),'Dead Message'),
  'site_description',coalesce((select setting_value->>'site_description' from public.site_settings where setting_key='site_config'),'Личное место для своих'),
  'google_login_enabled',coalesce((select (setting_value->>'google_login_enabled')::boolean from public.site_settings where setting_key='site_config'),false)
);
$$;
revoke all on function public.get_public_site_notice() from public;
grant execute on function public.get_public_site_notice() to anon,authenticated;

create or replace function public.admin_update_site_settings(p_settings jsonb)
returns void language plpgsql security definer set search_path=public
as $$
declare
  v_name text := trim(coalesce(p_settings->>'site_name',''));
  v_description text := trim(coalesce(p_settings->>'site_description',''));
  v_announcement text := trim(coalesce(p_settings->>'announcement_text',''));
  v_announcement_enabled boolean := coalesce((p_settings->>'announcement_enabled')::boolean,false);
  v_registration_enabled boolean := coalesce((p_settings->>'registration_enabled')::boolean,true);
  v_google_enabled boolean := coalesce((p_settings->>'google_login_enabled')::boolean,false);
begin
  if not public.is_site_admin() then raise exception 'Доступ только для администратора'; end if;
  if jsonb_typeof(p_settings)<>'object' then raise exception 'Некорректные настройки'; end if;
  if char_length(v_name)<2 or char_length(v_name)>40 then raise exception 'Название сайта: от 2 до 40 символов'; end if;
  if char_length(v_description)>120 then raise exception 'Описание ограничено 120 символами'; end if;
  if char_length(v_announcement)>500 then raise exception 'Объявление ограничено 500 символами'; end if;

  insert into public.site_settings(setting_key,setting_value,updated_by,updated_at)
  values('site_config',jsonb_build_object('site_name',v_name,'site_description',v_description,'google_login_enabled',v_google_enabled),auth.uid(),now())
  on conflict(setting_key) do update set setting_value=excluded.setting_value,updated_by=excluded.updated_by,updated_at=now();
  insert into public.site_settings(setting_key,setting_value,updated_by,updated_at)
  values('announcement',jsonb_build_object('enabled',v_announcement_enabled,'text',v_announcement),auth.uid(),now())
  on conflict(setting_key) do update set setting_value=excluded.setting_value,updated_by=excluded.updated_by,updated_at=now();
  insert into public.site_settings(setting_key,setting_value,updated_by,updated_at)
  values('registration',jsonb_build_object('enabled',v_registration_enabled),auth.uid(),now())
  on conflict(setting_key) do update set setting_value=excluded.setting_value,updated_by=excluded.updated_by,updated_at=now();
  insert into public.admin_audit_log(actor_id,action,target_id,details)
  values(auth.uid(),'site_settings_updated','site',jsonb_build_object(
    'announcement_enabled',v_announcement_enabled,
    'registration_enabled',v_registration_enabled,
    'google_login_enabled',v_google_enabled
  ));
end;
$$;
revoke all on function public.admin_update_site_settings(jsonb) from public;
grant execute on function public.admin_update_site_settings(jsonb) to authenticated;
-- Dead Message v6: cloud drafts, saved messages, arbitrary Unicode reactions.

alter table public.user_settings
  add column if not exists drafts jsonb not null default '{}'::jsonb;

create table if not exists public.saved_messages (
  user_id uuid not null references auth.users(id) on delete cascade,
  message_id uuid not null references public.messages(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(user_id,message_id)
);
create index if not exists saved_messages_user_created_idx on public.saved_messages(user_id,created_at desc);
alter table public.saved_messages enable row level security;
drop policy if exists saved_messages_read_self on public.saved_messages;
create policy saved_messages_read_self on public.saved_messages
  for select to authenticated using(user_id=auth.uid());
drop policy if exists saved_messages_add_self on public.saved_messages;
create policy saved_messages_add_self on public.saved_messages
  for insert to authenticated with check(
    user_id=auth.uid() and exists(
      select 1 from public.messages m
      where m.id=message_id and public.is_conversation_member(m.conversation_id)
    )
  );
drop policy if exists saved_messages_delete_self on public.saved_messages;
create policy saved_messages_delete_self on public.saved_messages
  for delete to authenticated using(user_id=auth.uid());
revoke all on public.saved_messages from public,anon,authenticated;
grant select,insert,delete on public.saved_messages to authenticated;

alter table public.message_reactions drop constraint if exists message_reactions_emoji_check;
alter table public.message_reactions add constraint message_reactions_emoji_check
  check(char_length(emoji) between 1 and 32);
