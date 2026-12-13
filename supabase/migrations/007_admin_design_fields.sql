-- Supporting fields for the web admin report drawer and an admin-only email lookup.
begin;
alter table public.room_reports
  add column category text not null default 'General',
  add column resolution_note text;

-- Existing report guard prevents users from editing any field but description.
-- Also prevent users from creating a report with an admin resolution note.
create function app_private.guard_report_resolution() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is not null and not public.is_admin() and new.resolution_note is not null then
    raise exception 'Only admins may write resolution notes' using errcode = '42501';
  end if;
  return new;
end;
$$;
create trigger guard_report_resolution before insert or update on public.room_reports
for each row execute function app_private.guard_report_resolution();

-- Keep authentication emails out of the broadly readable profiles table.
create function public.admin_profile_emails() returns table(id uuid, email text)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.is_admin() then
    raise exception 'Admin access only' using errcode = '42501';
  end if;
  return query select u.id, u.email::text from auth.users u;
end;
$$;
revoke all on function public.admin_profile_emails() from public, anon;
grant execute on function public.admin_profile_emails() to authenticated;
commit;
