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
