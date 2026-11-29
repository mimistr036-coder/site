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
