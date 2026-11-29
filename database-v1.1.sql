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
