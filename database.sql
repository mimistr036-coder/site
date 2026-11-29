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
