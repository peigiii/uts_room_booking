create or replace function app_private.guard_report() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is not null and not public.is_admin() then
    if tg_op = 'INSERT' then
      if new.user_id is distinct from auth.uid() or new.status <> 'open' then
        raise exception 'Users may insert only their own open reports' using errcode = '42501';
      end if;
      new.created_at := now();
    elsif old.status <> 'open'
      or (to_jsonb(new) - 'description' - 'image_path') is distinct from
         (to_jsonb(old) - 'description' - 'image_path')
      or (new.image_path is distinct from old.image_path and
          (old.image_path is not null and old.image_path <> '' or
           new.image_path is null or new.image_path = '' or
           new.status <> 'open')) then
      raise exception 'Users may edit only the description and set an open report image once' using errcode = '42501';
    end if;
  end if;

  if new.image_path is not null and new.image_path <> '' and
      (split_part(new.image_path, '/', 1) <> new.user_id::text
       or split_part(new.image_path, '/', 2) <> new.id::text
       or new.image_path !~ '^[^/]+/[^/]+/[^/]+$') then
    raise exception 'Report image path must be <user_id>/<report_id>/<filename>';
  end if;
  return new;
end;
$$;
