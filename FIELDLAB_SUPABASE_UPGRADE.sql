-- =====================================================
-- FIELDLAB CUSTOMER SYSTEM UPGRADE
-- =====================================================

alter table public.customers
add column if not exists auth_user_id uuid unique;

alter table public.customers
add column if not exists visit_count integer not null default 0;

alter table public.customers
add column if not exists last_visit_at timestamptz;

-- -----------------------------------------------------
-- إنشاء عميل تلقائياً عند إنشاء حساب جديد
-- -----------------------------------------------------

create or replace function public.handle_new_fieldlab_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.customers (
    auth_user_id,
    full_name,
    email,
    phone,
    company,
    visit_count,
    created_at
  )
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    new.email,
    nullif(new.raw_user_meta_data ->> 'phone', ''),
    nullif(new.raw_user_meta_data ->> 'company', ''),
    0,
    now()
  )
  on conflict (auth_user_id)
  do update set
    full_name = excluded.full_name,
    email = excluded.email,
    phone = excluded.phone,
    company = excluded.company;

  return new;
end;
$$;

drop trigger if exists on_fieldlab_user_created on auth.users;

create trigger on_fieldlab_user_created
after insert on auth.users
for each row
execute procedure public.handle_new_fieldlab_user();

-- -----------------------------------------------------
-- زيادة عدد الزيارات للعميل المسجل
-- -----------------------------------------------------

create or replace function public.increment_my_fieldlab_visit()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.customers
  set
    visit_count = coalesce(visit_count, 0) + 1,
    last_visit_at = now()
  where auth_user_id = auth.uid();
end;
$$;

grant execute on function public.increment_my_fieldlab_visit() to anon;
grant execute on function public.increment_my_fieldlab_visit() to authenticated;
