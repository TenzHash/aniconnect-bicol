-- AniConnect Bicol - migration 003: order chat, reviews, reports
-- Run after schema.sql and 002_map_and_prices.sql.

create or replace function is_order_party(oid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from orders
                 where id = oid and (buyer_id = auth.uid() or producer_id = auth.uid()));
$$;

-- ---------- Messages (one conversation per order) ----------
create table messages (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references orders(id) on delete cascade,
  sender_id uuid not null references profiles(id) on delete cascade,
  body text not null check (length(trim(body)) > 0 and length(body) <= 1000),
  created_at timestamptz not null default now()
);
create index messages_order on messages (order_id, created_at);

alter table messages enable row level security;
create policy messages_read on messages for select to authenticated
  using (is_order_party(order_id) or is_admin());
create policy messages_insert on messages for insert to authenticated
  with check (sender_id = auth.uid() and is_order_party(order_id));

create or replace function notify_new_message() returns trigger
language plpgsql security definer set search_path = public as $$
declare o orders%rowtype;
begin
  select * into o from orders where id = new.order_id;
  insert into notifications (user_id, title, message, order_id)
  values (case when new.sender_id = o.buyer_id then o.producer_id else o.buyer_id end,
          'New message', left(new.body, 120), new.order_id);
  return new;
end $$;
create trigger messages_notify after insert on messages
for each row execute function notify_new_message();

-- Live updates in the chat screen
alter publication supabase_realtime add table messages;

-- ---------- Reviews (buyer reviews producer after a completed order) ----------
create table reviews (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references orders(id) on delete cascade,
  reviewer_id uuid not null references profiles(id) on delete cascade,
  producer_id uuid not null references profiles(id) on delete cascade,
  rating int not null check (rating between 1 and 5),
  comment text check (comment is null or length(comment) <= 500),
  created_at timestamptz not null default now()
);

alter table reviews enable row level security;
create policy reviews_read on reviews for select to authenticated using (true);
create policy reviews_insert on reviews for insert to authenticated
  with check (
    reviewer_id = auth.uid()
    and exists (select 1 from orders o
                where o.id = order_id and o.buyer_id = auth.uid()
                  and o.producer_id = reviews.producer_id and o.status = 'completed')
  );

-- ---------- Reports (accounts or listings) ----------
create table reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references profiles(id) on delete cascade,
  reported_user_id uuid references profiles(id) on delete cascade,
  listing_id uuid references listings(id) on delete cascade,
  reason text not null check (length(trim(reason)) > 0 and length(reason) <= 500),
  status text not null default 'open' check (status in ('open','resolved','dismissed')),
  created_at timestamptz not null default now(),
  check (reported_user_id is not null or listing_id is not null)
);
alter table reports enable row level security;
create policy reports_insert on reports for insert to authenticated
  with check (reporter_id = auth.uid());
create policy reports_read on reports for select to authenticated
  using (reporter_id = auth.uid() or is_admin());
create policy reports_admin_update on reports for update to authenticated
  using (is_admin());
