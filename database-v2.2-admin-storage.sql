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
