-- AniConnect Bicol - migration 002: supplier map + price monitor
-- Run after schema.sql.

-- Approximate municipality centre points for map markers (adjust if you need more precision).
alter table municipalities add column if not exists lat numeric;
alter table municipalities add column if not exists lng numeric;

update municipalities m set lat = v.lat, lng = v.lng
from (values
  ('Legazpi City', 13.1391, 123.7438), ('Daraga', 13.1573, 123.7060),
  ('Guinobatan', 13.1923, 123.6089),   ('Ligao City', 13.2386, 123.5361),
  ('Camalig', 13.1844, 123.6465),      ('Tabaco City', 13.3592, 123.7317),
  ('Polangui', 13.2933, 123.4894),     ('Oas', 13.2561, 123.4967),
  ('Libon', 13.3053, 123.4408),        ('Sorsogon City', 12.9742, 124.0054),
  ('Naga City', 13.6218, 123.1948),    ('Iriga City', 13.4222, 123.4117),
  ('Masbate City', 12.3667, 123.6167), ('Virac', 13.5833, 124.2333),
  ('Daet', 14.1122, 122.9553)
) as v(name, lat, lng)
where m.name = v.name;

-- Supply per municipality (platform-reported listings only, not official production data).
create or replace function municipality_supply()
returns table (id int, name text, province text, lat numeric, lng numeric,
               listing_count bigint, producer_count bigint)
language sql stable security definer set search_path = public as $$
  select m.id, m.name, m.province, m.lat, m.lng,
         count(l.id) filter (where l.status = 'active' and l.quantity > 0),
         count(distinct l.producer_id) filter (where l.status = 'active' and l.quantity > 0)
  from municipalities m
  left join listings l on l.municipality_id = m.id
  group by m.id
  order by m.name;
$$;
grant execute on function municipality_supply() to authenticated;

-- Official / enumerator reference prices. Only admins write; everyone signed in can read.
create table if not exists price_records (
  id uuid primary key default gen_random_uuid(),
  commodity text not null,
  unit text not null default 'kg',
  municipality_id int references municipalities(id),
  price numeric not null check (price >= 0),
  source text not null,                       -- e.g. 'DA Bicol price monitoring'
  recorded_at date not null default current_date,
  created_by uuid references profiles(id)
);
create index if not exists price_records_lookup on price_records (commodity, recorded_at desc);

alter table price_records enable row level security;
create policy price_read on price_records for select to authenticated using (true);
create policy price_admin_write on price_records for all to authenticated
  using (is_admin()) with check (is_admin());

-- Example (run as DB owner, with a real figure from your source):
-- insert into price_records (commodity, unit, municipality_id, price, source, recorded_at)
-- values ('Tomato', 'kg', (select id from municipalities where name='Legazpi City'),
--         <price>, '<source name>', '<yyyy-mm-dd>');
