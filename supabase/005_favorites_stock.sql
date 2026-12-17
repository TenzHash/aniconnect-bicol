-- AniConnect Bicol - migration 005: favorites, supplier summary, stock alerts
-- Run after 004_push.sql.

-- ---------- Favorite suppliers ----------
create table favorites (
  buyer_id uuid not null references profiles(id) on delete cascade,
  producer_id uuid not null references profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (buyer_id, producer_id)
);
alter table favorites enable row level security;
create policy fav_read on favorites for select to authenticated using (buyer_id = auth.uid());
create policy fav_insert on favorites for insert to authenticated with check (buyer_id = auth.uid());
create policy fav_delete on favorites for delete to authenticated using (buyer_id = auth.uid());

-- ---------- Public supplier summary (orders are private, so this is a definer function) ----------
create or replace function supplier_summary(pid uuid)
returns table (completed_orders bigint, review_count bigint, avg_rating numeric, active_listings bigint)
language sql stable security definer set search_path = public as $$
  select
    (select count(*) from orders where producer_id = pid and status = 'completed'),
    (select count(*) from reviews where producer_id = pid),
    (select avg(rating) from reviews where producer_id = pid),
    (select count(*) from listings where producer_id = pid and status = 'active' and quantity > 0);
$$;
grant execute on function supplier_summary(uuid) to authenticated;

-- ---------- Low-stock / sold-out alerts for producers ----------
create or replace function notify_low_stock() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'active' and new.quantity < old.quantity then
    if new.quantity = 0 then
      insert into notifications (user_id, title, message)
      values (new.producer_id, 'Sold out', new.product_name || ' is now sold out.');
    elsif new.quantity <= new.min_order * 2 and old.quantity > new.min_order * 2 then
      insert into notifications (user_id, title, message)
      values (new.producer_id, 'Low stock',
              new.product_name || ' is running low (' || new.quantity || ' ' || new.unit || ' left).');
    end if;
  end if;
  return new;
end $$;
create trigger listings_low_stock after update of quantity on listings
for each row execute function notify_low_stock();

-- ---------- Tell buyers when a favorite supplier posts a new listing ----------
create or replace function notify_favorite_listing() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'active' and new.quantity > 0 then
    insert into notifications (user_id, title, message)
    select f.buyer_id, 'New from a favorite supplier', new.product_name || ' is now available.'
    from favorites f where f.producer_id = new.producer_id;
  end if;
  return new;
end $$;
create trigger listings_notify_favorites after insert on listings
for each row execute function notify_favorite_listing();
