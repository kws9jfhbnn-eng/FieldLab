alter table public.customers
add column if not exists visits_count integer not null default 0;

alter table public.customers
add column if not exists last_visit_at timestamptz;

alter table public.customers
add column if not exists updated_at timestamptz default now();

alter table public.customers
alter column id type uuid using id::uuid;

alter table public.customers
add constraint customers_id_key unique (id);

alter table public.customers
enable row level security;

drop policy if exists "Customers can insert their own profile" on public.customers;
create policy "Customers can insert their own profile"
on public.customers
for insert
to authenticated
with check (auth.uid() = id);

drop policy if exists "Customers can update their own profile" on public.customers;
create policy "Customers can update their own profile"
on public.customers
for update
to authenticated
using (auth.uid() = id)
with check (auth.uid() = id);

drop policy if exists "Customers can view their own profile" on public.customers;
create policy "Customers can view their own profile"
on public.customers
for select
to authenticated
using (auth.uid() = id);

create or replace function public.create_customer_from_auth()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.customers (
    id,
    full_name,
    email,
    phone,
    company,
    visits_count,
    last_visit_at
  )
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', ''),
    new.email,
    nullif(new.raw_user_meta_data->>'phone', ''),
    nullif(new.raw_user_meta_data->>'company', ''),
    0,
    null
  )
  on conflict (id) do update
  set
    full_name = excluded.full_name,
    email = excluded.email,
    phone = coalesce(excluded.phone, public.customers.phone),
    company = coalesce(excluded.company, public.customers.company),
    updated_at = now();

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;

create trigger on_auth_user_created
after insert on auth.users
for each row
execute procedure public.create_customer_from_auth();
