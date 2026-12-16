-- AniConnect Bicol - Supabase schema (MVP)
-- Run in the Supabase SQL editor. Never ship the service-role key in the app.

create extension if not exists "pgcrypto";

-- ---------- Reference tables ----------
create table municipalities (
  id serial primary key,
  name text not null,
  province text not null default 'Albay'
);

create table categories (
  id serial primary key,
  name text not null unique
);

insert into categories (name) values
  ('Vegetables'), ('Fruits'), ('Rice and grains'), ('Seafood'),
  ('Livestock'), ('Other agricultural products');

insert into municipalities (name, province) values
  ('Legazpi City','Albay'), ('Daraga','Albay'), ('Guinobatan','Albay'),
  ('Ligao City','Albay'), ('Camalig','Albay'), ('Tabaco City','Albay'),
  ('Polangui','Albay'), ('Oas','Albay'), ('Libon','Albay'),
  ('Sorsogon City','Sorsogon'), ('Naga City','Camarines Sur'),
  ('Iriga City','Camarines Sur'), ('Masbate City','Masbate'),
  ('Virac','Catanduanes'), ('Daet','Camarines Norte');

-- ---------- Profiles ----------
create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  phone text,
  role text not null default 'buyer'
    check (role in ('buyer','farmer','fisherman','cooperative','admin')),
  business_name text,
  municipality_id int references municipalities(id),
  verified boolean not null default false,
  created_at timestamptz not null default now()
);

create or replace function is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'admin');
$$;

create or replace function is_producer() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles
                 where id = auth.uid() and role in ('farmer','fisherman','cooperative'));
$$;

-- Create profile on sign-up. Self-registration as admin is never allowed.
create or replace function handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare r text := coalesce(new.raw_user_meta_data->>'role', 'buyer');
begin
  if r not in ('buyer','farmer','fisherman','cooperative') then r := 'buyer'; end if;
  insert into profiles (id, full_name, phone, role, business_name, municipality_id)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', 'New user'),
    new.raw_user_meta_data->>'phone',
    r,
    new.raw_user_meta_data->>'business_name',
    nullif(new.raw_user_meta_data->>'municipality_id','')::int
  );
  return new;
end $$;

create trigger on_auth_user_created
after insert on auth.users for each row execute function handle_new_user();

-- Users may not change their own role or verified flag.
create or replace function protect_profile_fields() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then
    new.role := old.role;
    new.verified := old.verified;
  end if;
  return new;
end $$;

create trigger profiles_protect before update on profiles
for each row execute function protect_profile_fields();

-- ---------- Listings ----------
create table listings (
  id uuid primary key default gen_random_uuid(),
  producer_id uuid not null references profiles(id) on delete cascade,
  category_id int not null references categories(id),
  product_name text not null,
  description text,
  image_url text,
  quantity numeric not null check (quantity >= 0),   -- inventory never negative
  unit text not null default 'kg',
  price numeric not null check (price >= 0),
  min_order numeric not null default 1 check (min_order > 0),
  harvest_date date,
  municipality_id int not null references municipalities(id),
  pickup_point text,                                  -- public pickup point, NOT a home address
  fulfillment text not null default 'both' check (fulfillment in ('pickup','delivery','both')),
  status text not null default 'active' check (status in ('active','hidden','removed')),
  created_at timestamptz not null default now()
);
create index listings_search on listings (status, category_id, municipality_id);

alter table listings enable row level security;
create policy listings_read on listings for select to authenticated
  using (status = 'active' or producer_id = auth.uid() or is_admin());
create policy listings_insert on listings for insert to authenticated
  with check (producer_id = auth.uid() and is_producer());
create policy listings_update on listings for update to authenticated
  using (producer_id = auth.uid() or is_admin());
create policy listings_delete on listings for delete to authenticated
  using (producer_id = auth.uid() or is_admin());

alter table profiles enable row level security;
create policy profiles_read on profiles for select to authenticated using (true);
create policy profiles_update_own on profiles for update to authenticated
  using (id = auth.uid() or is_admin());

alter table municipalities enable row level security;
alter table categories enable row level security;
create policy muni_read on municipalities for select to authenticated using (true);
create policy cat_read on categories for select to authenticated using (true);

-- ---------- Orders ----------
-- MVP: one listing per order request (order_items table can come later).
create table orders (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references listings(id),
  buyer_id uuid not null references profiles(id),
  producer_id uuid not null references profiles(id),
  quantity numeric not null check (quantity > 0),
  unit_price numeric not null,                       -- price locked at request time
  total_amount numeric generated always as (quantity * unit_price) stored,
  status text not null default 'requested'
    check (status in ('requested','accepted','ready','completed','rejected','cancelled')),
  note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index orders_buyer on orders (buyer_id, created_at desc);
create index orders_producer on orders (producer_id, created_at desc);

alter table orders enable row level security;
create policy orders_read on orders for select to authenticated
  using (buyer_id = auth.uid() or producer_id = auth.uid() or is_admin());
create policy orders_insert on orders for insert to authenticated
  with check (buyer_id = auth.uid());
create policy orders_update on orders for update to authenticated
  using (buyer_id = auth.uid() or producer_id = auth.uid());

create or replace function orders_before_insert() returns trigger
language plpgsql security definer set search_path = public as $$
declare l listings%rowtype;
begin
  select * into l from listings where id = new.listing_id;
  if not found or l.status <> 'active' then raise exception 'Listing is not available'; end if;
  if l.producer_id = auth.uid() then raise exception 'You cannot order your own listing'; end if;
  if new.quantity < l.min_order then raise exception 'Minimum order is % %', l.min_order, l.unit; end if;
  if new.quantity > l.quantity then raise exception 'Only % % available', l.quantity, l.unit; end if;
  new.producer_id := l.producer_id;
  new.unit_price := l.price;
  new.status := 'requested';
  return new;
end $$;
create trigger orders_bi before insert on orders
for each row execute function orders_before_insert();

-- Enforces allowed status transitions per role and adjusts inventory.
create or replace function orders_before_update() returns trigger
language plpgsql security definer set search_path = public as $$
declare is_buyer boolean := (auth.uid() = old.buyer_id);
        is_prod  boolean := (auth.uid() = old.producer_id);
begin
  if new.quantity <> old.quantity or new.unit_price <> old.unit_price
     or new.listing_id <> old.listing_id or new.buyer_id <> old.buyer_id
     or new.producer_id <> old.producer_id then
    raise exception 'Order details cannot be changed';
  end if;

  if new.status <> old.status then
    if not (
      (old.status = 'requested' and new.status = 'accepted'  and is_prod) or
      (old.status = 'requested' and new.status = 'rejected'  and is_prod) or
      (old.status = 'requested' and new.status = 'cancelled' and is_buyer) or
      (old.status = 'accepted'  and new.status = 'ready'     and is_prod) or
      (old.status in ('accepted','ready') and new.status = 'cancelled' and (is_buyer or is_prod)) or
      (old.status = 'ready'     and new.status = 'completed' and is_buyer)
    ) then
      raise exception 'Invalid status change % -> %', old.status, new.status;
    end if;

    -- Reserve stock on acceptance (check constraint blocks negatives)
    if new.status = 'accepted' then
      update listings set quantity = quantity - old.quantity where id = old.listing_id;
    end if;
    -- Release stock if an accepted order is cancelled
    if new.status = 'cancelled' and old.status in ('accepted','ready') then
      update listings set quantity = quantity + old.quantity where id = old.listing_id;
    end if;
  end if;
  new.updated_at := now();
  return new;
end $$;
create trigger orders_bu before update on orders
for each row execute function orders_before_update();

-- ---------- Notifications ----------
create table notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  title text not null,
  message text not null,
  order_id uuid references orders(id) on delete cascade,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);
alter table notifications enable row level security;
create policy notif_read on notifications for select to authenticated using (user_id = auth.uid());
create policy notif_update on notifications for update to authenticated using (user_id = auth.uid());

create or replace function notify_order_change() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    insert into notifications (user_id, title, message, order_id)
    values (new.producer_id, 'New purchase request', 'A buyer requested ' || new.quantity || ' of your product.', new.id);
  elsif new.status <> old.status then
    if new.status in ('accepted','ready','rejected') then
      insert into notifications (user_id, title, message, order_id)
      values (new.buyer_id, 'Order ' || new.status, 'Your order request is now ' || new.status || '.', new.id);
    elsif new.status = 'completed' then
      insert into notifications (user_id, title, message, order_id)
      values (new.producer_id, 'Order completed', 'The buyer confirmed receipt.', new.id);
    elsif new.status = 'cancelled' then
      insert into notifications (user_id, title, message, order_id)
      values (case when auth.uid() = new.buyer_id then new.producer_id else new.buyer_id end,
              'Order cancelled', 'An order was cancelled.', new.id);
    end if;
  end if;
  return new;
end $$;
create trigger orders_notify_ins after insert on orders for each row execute function notify_order_change();
create trigger orders_notify_upd after update on orders for each row execute function notify_order_change();

-- ---------- Storage (product images) ----------
insert into storage.buckets (id, name, public) values ('listing-images','listing-images', true)
on conflict do nothing;
create policy listing_images_read on storage.objects for select using (bucket_id = 'listing-images');
create policy listing_images_upload on storage.objects for insert to authenticated
  with check (bucket_id = 'listing-images' and (storage.foldername(name))[1] = auth.uid()::text);

-- To make an admin: update profiles set role='admin' where id = '<user uuid>';  (run as DB owner)
