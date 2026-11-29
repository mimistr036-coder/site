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
