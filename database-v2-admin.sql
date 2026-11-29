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
