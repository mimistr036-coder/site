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
