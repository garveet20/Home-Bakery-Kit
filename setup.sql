-- =====================================================================
-- Home bakery: Supabase setup
-- Run this once in Supabase → SQL Editor → New query → paste → Run.
-- BEFORE running: change the email on the line marked  <<< HER EMAIL
-- =====================================================================

-- 1. Who is allowed to edit the menu --------------------------------
create table if not exists public.admins (
  email text primary key
);

insert into public.admins (email)
values ('owner@example.com')     -- <<< CHANGE THIS: the owner's login. The app adds @example.com, so she logs in as just "owner"
on conflict do nothing;

alter table public.admins enable row level security;
-- No policies on admins: nobody can read or change it from the website.

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.admins
    where lower(email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );
$$;

-- 2. The menu -----------------------------------------------------------
create table if not exists public.cakes (
  id            uuid primary key default gen_random_uuid(),
  name          text not null check (char_length(name) between 1 and 80),
  category      text not null default 'Classic',
  description   text not null default '',
  price_half    integer check (price_half  >= 0),   -- ½ kg, null = not offered
  price_1kg     integer check (price_1kg   >= 0),   -- 1 kg
  price_2kg     integer check (price_2kg   >= 0),   -- 2 kg
  eggless_extra integer check (eggless_extra >= 0), -- extra per kg; null = no eggless option
  tag           text not null default '',
  available     boolean not null default true,
  image_url     text,
  image_path    text,                               -- file name in storage, used when replacing a photo
  color         text,                               -- sponge colour for the drawn cake (when no photo)
  top_color     text,
  sort_order    integer not null default 0,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end; $$;

drop trigger if exists cakes_touch on public.cakes;
create trigger cakes_touch before update on public.cakes
for each row execute function public.touch_updated_at();

alter table public.cakes enable row level security;

drop policy if exists "Anyone can see the menu" on public.cakes;
create policy "Anyone can see the menu" on public.cakes
  for select using (true);

drop policy if exists "Only the owner can add cakes" on public.cakes;
create policy "Only the owner can add cakes" on public.cakes
  for insert to authenticated with check (public.is_admin());

drop policy if exists "Only the owner can edit cakes" on public.cakes;
create policy "Only the owner can edit cakes" on public.cakes
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Only the owner can delete cakes" on public.cakes;
create policy "Only the owner can delete cakes" on public.cakes
  for delete to authenticated using (public.is_admin());

-- 3. Cake photos ----------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('cake-photos', 'cake-photos', true, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

drop policy if exists "Owner uploads cake photos" on storage.objects;
create policy "Owner uploads cake photos" on storage.objects
  for insert to authenticated with check (bucket_id = 'cake-photos' and public.is_admin());

drop policy if exists "Owner replaces cake photos" on storage.objects;
create policy "Owner replaces cake photos" on storage.objects
  for update to authenticated using (bucket_id = 'cake-photos' and public.is_admin());

drop policy if exists "Owner deletes cake photos" on storage.objects;
create policy "Owner deletes cake photos" on storage.objects
  for delete to authenticated using (bucket_id = 'cake-photos' and public.is_admin());
-- Reading photos needs no policy: the bucket is public.

-- 4. Starting menu (sample prices; she can change everything later) ------
-- Photos are free stock photos from Pexels (free for commercial use), stored in the site's photos/ folder, as placeholders.
-- Replace them with photos of her own cakes from the app.
insert into public.cakes (name, category, description, price_half, price_1kg, price_2kg, eggless_extra, tag, available, color, top_color, sort_order, image_url)
select * from (values
  ('Chocolate Truffle','Classic','Rich chocolate sponge layered with dark chocolate ganache.',450,800,1550,50,'Bestseller',true,'#4a2618','#2b140c',1,'photos/stock-truffle.jpg'),
  ('Butterscotch','Classic','Soft vanilla sponge with butterscotch cream and crunchy praline.',380,650,1250,50,'',true,'#e8b46a','#f6dfb0',2,'photos/stock-butterscotch.jpg'),
  ('Black Forest','Classic','Chocolate sponge, whipped cream, cherries and chocolate shavings.',380,650,1250,50,'',true,'#3d1f14','#fff4ef',3,'photos/stock-black-forest.jpg'),
  ('Pineapple','Fruit','Light vanilla sponge with fresh cream and pineapple chunks.',330,550,1050,50,'',true,'#f6e3a1','#fff7d6',4,'photos/stock-pineapple.jpg'),
  ('Red Velvet','Premium','Velvety red cocoa sponge with smooth cream cheese frosting.',480,850,1650,50,'Popular',true,'#b3202f','#fff5f2',5,'photos/stock-red-velvet.jpg'),
  ('Rasmalai','Premium','Saffron-cardamom sponge with rasmalai cream and pistachios.',500,900,1750,50,'',true,'#f3e2b8','#fff8e7',6,'photos/stock-rasmalai.jpg'),
  ('Blueberry','Fruit','Vanilla sponge with blueberry compote and whipped cream.',480,850,1650,50,'',true,'#6b5ca5','#eae6ff',7,'photos/stock-blueberry.jpg'),
  ('Fresh Fruit','Fruit','Vanilla sponge topped with seasonal fresh fruits and cream.',450,800,1550,50,'',true,'#f5e6c8','#fffaf0',8,'photos/stock-fresh-fruit.jpg'),
  ('Chocolate Hazelnut','Premium','Chocolate sponge with hazelnut praline cream and roasted nuts.',520,950,1850,50,'',true,'#6b3e26','#a86b3c',9,'photos/stock-hazelnut.jpg'),
  ('Mango','Fruit','Fresh mango cream cake. Back when mangoes are in season.',420,750,1450,50,'',false,'#f8b133','#ffe08a',10,'photos/stock-mango.jpg')
) as v(name, category, description, price_half, price_1kg, price_2kg, eggless_extra, tag, available, color, top_color, sort_order, image_url)
where not exists (select 1 from public.cakes);

-- 5. Orders ---------------------------------------------------------------
-- The website saves each order here when the customer taps "Send order on WhatsApp".
-- Customers can only ADD an order; only the owner can see or change orders.
create table if not exists public.orders (
  id             uuid primary key default gen_random_uuid(),
  code           text not null unique check (code ~ '^CK[0-9]{4}-[A-Z0-9]{4}$'),
  customer_name  text not null check (char_length(customer_name) between 1 and 80),
  customer_phone text not null check (customer_phone ~ '^[0-9]{10,13}$'),
  items          jsonb not null check (jsonb_typeof(items) = 'array' and jsonb_array_length(items) between 1 and 30),
  total          integer not null default 0 check (total between 0 and 500000),
  price_check    boolean not null default false,   -- true if an item didn't match the menu: check the price
  need_date      date not null,
  time_slot      text not null default '' check (char_length(time_slot) <= 40),
  mode           text not null check (mode in ('Pickup', 'Delivery')),
  address        text not null default '' check (char_length(address) <= 400),
  notes          text not null default '' check (char_length(notes) <= 300),
  status         text not null default 'new' check (status in ('new', 'confirmed', 'paid', 'done', 'cancelled')),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

drop trigger if exists orders_touch on public.orders;
create trigger orders_touch before update on public.orders
for each row execute function public.touch_updated_at();

-- Work out the price on the server from the real menu, so an edited
-- WhatsApp message or a tampered website can't change what an order costs.
create or replace function public.price_order()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  it jsonb; c public.cakes%rowtype; unit integer; kg numeric; qty integer;
  priced jsonb := '[]'::jsonb; sum_total integer := 0; mismatch boolean := false;
begin
  for it in select * from jsonb_array_elements(new.items) loop
    qty := greatest(1, least(20, coalesce((it->>'qty')::integer, 1)));
    select * into c from public.cakes where lower(name) = lower(it->>'name') limit 1;
    kg := case it->>'size' when 'half' then 0.5 when 'two' then 2 else 1 end;
    unit := case it->>'size' when 'half' then c.price_half when 'two' then c.price_2kg else c.price_1kg end;
    if c.id is null or unit is null or c.available is not true then
      mismatch := true;
      unit := greatest(0, coalesce((it->>'price')::integer, 0));
    elsif coalesce((it->>'egg')::boolean, false) then
      if c.eggless_extra is null then mismatch := true;
      else unit := unit + round(c.eggless_extra * kg)::integer; end if;
    end if;
    sum_total := sum_total + unit * qty;
    priced := priced || jsonb_build_array(jsonb_build_object(
      'name', left(coalesce(it->>'name', '?'), 80), 'size', it->>'size',
      'egg', coalesce((it->>'egg')::boolean, false), 'qty', qty, 'price', unit,
      'msg', left(coalesce(it->>'msg', ''), 80)));
  end loop;
  new.items := priced; new.total := sum_total; new.price_check := mismatch;
  new.status := 'new';
  return new;
end; $$;

drop trigger if exists orders_price on public.orders;
create trigger orders_price before insert on public.orders
for each row execute function public.price_order();

alter table public.orders enable row level security;

drop policy if exists "Customers can place orders" on public.orders;
create policy "Customers can place orders" on public.orders
  for insert to anon, authenticated with check (status = 'new');

drop policy if exists "Only the owner sees orders" on public.orders;
create policy "Only the owner sees orders" on public.orders
  for select to authenticated using (public.is_admin());

drop policy if exists "Only the owner updates orders" on public.orders;
create policy "Only the owner updates orders" on public.orders
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Only the owner deletes orders" on public.orders;
create policy "Only the owner deletes orders" on public.orders
  for delete to authenticated using (public.is_admin());

-- 6. Payment page lookup: see section 8 (payment_info with delivery breakdown).

-- 7. Table access ---------------------------------------------------------------
-- Newer Supabase projects don't give the website automatic access to new tables,
-- so grant exactly what each role needs. The row-level security rules above still
-- decide WHICH rows each role can touch.
grant usage on schema public to anon, authenticated;
grant select on public.cakes to anon, authenticated;
grant insert, update, delete on public.cakes to authenticated;
grant insert on public.orders to anon, authenticated;
grant select, update, delete on public.orders to authenticated;
grant execute on function public.is_admin() to anon, authenticated;

-- =====================================================================
-- 8. Update 2: pickup-only orders + delivery details, optional number,
--    no eggless pricing, reviews (same as update-2.sql)
-- =====================================================================
-- 8a. Orders: optional number + delivery details ------------------------------
alter table public.orders drop constraint if exists orders_customer_phone_check;
alter table public.orders alter column customer_phone drop not null;
alter table public.orders add constraint orders_customer_phone_check
  check (customer_phone is null or customer_phone ~ '^[0-9]{10,13}$');

alter table public.orders add column if not exists delivery text not null default 'none';
alter table public.orders add column if not exists delivery_fee integer not null default 0;
alter table public.orders add column if not exists delivery_address text not null default '';
alter table public.orders drop constraint if exists orders_delivery_check;
alter table public.orders add constraint orders_delivery_check
  check (delivery in ('none', 'charge', 'rider'));          -- none = pickup, charge = added to the bill, rider = customer pays the rider
alter table public.orders drop constraint if exists orders_delivery_fee_check;
alter table public.orders add constraint orders_delivery_fee_check check (delivery_fee between 0 and 10000);
alter table public.orders drop constraint if exists orders_delivery_address_check;
alter table public.orders add constraint orders_delivery_address_check check (char_length(delivery_address) <= 400);

-- 2. Server-side pricing: from the real menu, no eggless charge,
--    and customers can't set delivery or status themselves.
create or replace function public.price_order()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  it jsonb; c public.cakes%rowtype; unit integer; qty integer;
  priced jsonb := '[]'::jsonb; sum_total integer := 0; mismatch boolean := false;
begin
  for it in select * from jsonb_array_elements(new.items) loop
    qty := greatest(1, least(20, coalesce((it->>'qty')::integer, 1)));
    select * into c from public.cakes where lower(name) = lower(it->>'name') limit 1;
    unit := case it->>'size' when 'half' then c.price_half when 'two' then c.price_2kg else c.price_1kg end;
    if c.id is null or unit is null or c.available is not true then
      mismatch := true;
      unit := greatest(0, coalesce((it->>'price')::integer, 0));
    end if;
    sum_total := sum_total + unit * qty;
    priced := priced || jsonb_build_array(jsonb_build_object(
      'name', left(coalesce(it->>'name', '?'), 80), 'size', it->>'size',
      'qty', qty, 'price', unit, 'msg', left(coalesce(it->>'msg', ''), 80)));
  end loop;
  new.items := priced; new.total := sum_total; new.price_check := mismatch;
  new.status := 'new'; new.mode := 'Pickup';
  new.delivery := 'none'; new.delivery_fee := 0; new.delivery_address := '';
  if new.customer_phone = '' then new.customer_phone := null; end if;
  return new;
end; $$;

-- 3. Payment page: amount with a delivery breakdown -------------------------------
drop function if exists public.payment_info(text);
create function public.payment_info(p_code text)
returns table (code text, total integer, status text, cake_total integer, delivery text, delivery_fee integer)
language sql
stable
security definer
set search_path = public
as $$
  select o.code,
         o.total + case when o.delivery = 'charge' then o.delivery_fee else 0 end,
         o.status, o.total, o.delivery, o.delivery_fee
  from public.orders o
  where o.code = upper(trim(p_code)) limit 1;
$$;
revoke all on function public.payment_info(text) from public;
grant execute on function public.payment_info(text) to anon, authenticated;

-- 4. Reviews -------------------------------------------------------------------
create table if not exists public.reviews (
  id            uuid primary key default gen_random_uuid(),
  order_code    text not null unique references public.orders(code) on delete cascade,
  rating        smallint not null check (rating between 1 and 5),
  comment       text not null default '' check (char_length(comment) <= 600),       -- public
  private_note  text not null default '' check (char_length(private_note) <= 600),  -- only she sees it
  display_name  text not null default '',                                           -- e.g. "Riya S."
  cakes         text not null default '',
  hidden        boolean not null default false,  -- hides the comment; the rating still counts in the average
  reply         text not null default '' check (char_length(reply) <= 600),
  replied_at    timestamptz,
  created_at    timestamptz not null default now()
);
alter table public.reviews enable row level security;

drop policy if exists "Only the owner sees all reviews" on public.reviews;
create policy "Only the owner sees all reviews" on public.reviews
  for select to authenticated using (public.is_admin());
drop policy if exists "Only the owner updates reviews" on public.reviews;
create policy "Only the owner updates reviews" on public.reviews
  for update to authenticated using (public.is_admin()) with check (public.is_admin());
drop policy if exists "Only the owner deletes reviews" on public.reviews;
create policy "Only the owner deletes reviews" on public.reviews
  for delete to authenticated using (public.is_admin());
grant select, update, delete on public.reviews to authenticated;
-- Customers never touch the table directly: they use the functions below.

-- The review page: is this order ready to be reviewed?
create or replace function public.review_lookup(p_code text)
returns table (status text, reviewed boolean, first_name text, cakes text)
language sql
stable
security definer
set search_path = public
as $$
  select o.status,
         exists (select 1 from public.reviews r where r.order_code = o.code),
         split_part(trim(o.customer_name), ' ', 1),
         (select string_agg(distinct i->>'name', ', ') from jsonb_array_elements(o.items) i)
  from public.orders o
  where o.code = upper(trim(p_code)) limit 1;
$$;

-- Submit a review: one per confirmed order.
create or replace function public.submit_review(p_code text, p_rating integer, p_comment text, p_private text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare o public.orders%rowtype; parts text[]; who text;
begin
  select * into o from public.orders where code = upper(trim(p_code));
  if not found then return 'not_found'; end if;
  if o.status not in ('confirmed', 'paid', 'done') then return 'not_ready'; end if;
  if exists (select 1 from public.reviews where order_code = o.code) then return 'already'; end if;
  if p_rating is null or p_rating not between 1 and 5 then return 'bad_rating'; end if;
  parts := regexp_split_to_array(trim(o.customer_name), '\s+');
  who := parts[1] || case when array_length(parts, 1) > 1 then ' ' || upper(left(parts[array_length(parts, 1)], 1)) || '.' else '' end;
  insert into public.reviews (order_code, rating, comment, private_note, display_name, cakes)
  values (o.code, p_rating, left(trim(coalesce(p_comment, '')), 600),
          case when p_rating < 5 then left(trim(coalesce(p_private, '')), 600) else '' end,
          left(who, 40),
          coalesce((select string_agg(distinct i->>'name', ', ') from jsonb_array_elements(o.items) i), ''));
  return 'ok';
end; $$;

-- Website: honest summary over EVERY rating (hidden ones included).
create or replace function public.review_summary()
returns table (review_count integer, average numeric, four_plus integer)
language sql
stable
security definer
set search_path = public
as $$
  select count(*)::integer, round(avg(rating)::numeric, 1), (count(*) filter (where rating >= 4))::integer
  from public.reviews;
$$;

-- Website: the comments she hasn't hidden (never the private notes).
create or replace function public.public_reviews(p_limit integer default 12)
returns table (rating smallint, comment text, display_name text, cakes text, reply text, created_at timestamptz)
language sql
stable
security definer
set search_path = public
as $$
  select r.rating, r.comment, r.display_name, r.cakes, r.reply, r.created_at
  from public.reviews r
  where r.hidden = false and r.comment <> ''
  order by r.created_at desc
  limit least(greatest(coalesce(p_limit, 12), 1), 50);
$$;

revoke all on function public.review_lookup(text) from public;
revoke all on function public.submit_review(text, integer, text, text) from public;
revoke all on function public.review_summary() from public;
revoke all on function public.public_reviews(integer) from public;
grant execute on function public.review_lookup(text) to anon, authenticated;
grant execute on function public.submit_review(text, integer, text, text) to anon, authenticated;
grant execute on function public.review_summary() to anon, authenticated;
grant execute on function public.public_reviews(integer) to anon, authenticated;


-- =====================================================================
-- 9. Update 3: extras (add-ons) in the cart (same as update-3.sql)
-- =====================================================================
-- 1. Extras she sells with cakes (candles, knife, topper…) -------------------
create table if not exists public.addons (
  id          uuid primary key default gen_random_uuid(),
  name        text not null unique check (char_length(name) between 1 and 60),
  price       integer not null default 0 check (price between 0 and 10000),
  available   boolean not null default true,
  sort_order  integer not null default 0,
  created_at  timestamptz not null default now()
);
-- Optional question for the customer when they add this extra, e.g. "Age"
alter table public.addons add column if not exists ask text not null default '';
alter table public.addons drop constraint if exists addons_ask_check;
alter table public.addons add constraint addons_ask_check check (char_length(ask) <= 60);
alter table public.addons enable row level security;

drop policy if exists "Anyone can see the extras" on public.addons;
create policy "Anyone can see the extras" on public.addons
  for select using (true);
drop policy if exists "Only the owner can add extras" on public.addons;
create policy "Only the owner can add extras" on public.addons
  for insert to authenticated with check (public.is_admin());
drop policy if exists "Only the owner can edit extras" on public.addons;
create policy "Only the owner can edit extras" on public.addons
  for update to authenticated using (public.is_admin()) with check (public.is_admin());
drop policy if exists "Only the owner can delete extras" on public.addons;
create policy "Only the owner can delete extras" on public.addons
  for delete to authenticated using (public.is_admin());

grant select on public.addons to anon, authenticated;
grant insert, update, delete on public.addons to authenticated;

-- Sample extras (only if there are none yet). She edits them in her app.
insert into public.addons (name, price, available, sort_order)
select * from (values
  ('Birthday candles', 30, true, 1),
  ('Number candle', 50, true, 2),
  ('Cake knife', 20, true, 3),
  ('"Happy Birthday" topper', 100, true, 4)
) v(name, price, available, sort_order)
where not exists (select 1 from public.addons);
update public.addons set ask = 'Age' where name = 'Number candle' and ask = '';

-- 2. Orders: extras column ---------------------------------------------------
alter table public.orders add column if not exists addons jsonb not null default '[]'::jsonb;
alter table public.orders add column if not exists addons_total integer not null default 0;
alter table public.orders drop constraint if exists orders_addons_check;
alter table public.orders add constraint orders_addons_check
  check (jsonb_typeof(addons) = 'array' and jsonb_array_length(addons) <= 20);

-- 3. Server-side pricing now includes extras, priced from her list ------------
create or replace function public.price_order()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  it jsonb; c public.cakes%rowtype; a public.addons%rowtype; unit integer; qty integer;
  priced jsonb := '[]'::jsonb; extras jsonb := '[]'::jsonb;
  sum_total integer := 0; extra_total integer := 0; mismatch boolean := false;
begin
  for it in select * from jsonb_array_elements(new.items) loop
    qty := greatest(1, least(20, coalesce((it->>'qty')::integer, 1)));
    select * into c from public.cakes where lower(name) = lower(it->>'name') limit 1;
    unit := case it->>'size' when 'half' then c.price_half when 'two' then c.price_2kg else c.price_1kg end;
    if c.id is null or unit is null or c.available is not true then
      mismatch := true;
      unit := greatest(0, coalesce((it->>'price')::integer, 0));
    end if;
    sum_total := sum_total + unit * qty;
    priced := priced || jsonb_build_array(jsonb_build_object(
      'name', left(coalesce(it->>'name', '?'), 80), 'size', it->>'size',
      'qty', qty, 'price', unit, 'msg', left(coalesce(it->>'msg', ''), 80)));
  end loop;

  if jsonb_typeof(coalesce(new.addons, '[]'::jsonb)) = 'array' then
    for it in select * from jsonb_array_elements(coalesce(new.addons, '[]'::jsonb)) loop
      qty := greatest(1, least(20, coalesce((it->>'qty')::integer, 1)));
      select * into a from public.addons where lower(name) = lower(it->>'name') limit 1;
      if a.id is null or a.available is not true then
        mismatch := true;
        unit := greatest(0, coalesce((it->>'price')::integer, 0));
      else
        unit := a.price;
      end if;
      extra_total := extra_total + unit * qty;
      extras := extras || jsonb_build_array(jsonb_build_object(
        'name', left(coalesce(it->>'name', '?'), 60), 'qty', qty, 'price', unit,
        'note', left(trim(coalesce(it->>'note', '')), 40)));
    end loop;
  end if;

  new.items := priced; new.addons := extras; new.addons_total := extra_total;
  new.total := sum_total + extra_total; new.price_check := mismatch;
  new.status := 'new'; new.mode := 'Pickup';
  new.delivery := 'none'; new.delivery_fee := 0; new.delivery_address := '';
  if new.customer_phone = '' then new.customer_phone := null; end if;
  return new;
end; $$;

-- 4. Payment page: show cakes, extras and delivery separately ----------------
drop function if exists public.payment_info(text);
create function public.payment_info(p_code text)
returns table (code text, total integer, status text, cake_total integer, delivery text, delivery_fee integer, addons_total integer)
language sql
stable
security definer
set search_path = public
as $$
  select o.code,
         o.total + case when o.delivery = 'charge' then o.delivery_fee else 0 end,
         o.status, o.total - o.addons_total, o.delivery, o.delivery_fee, o.addons_total
  from public.orders o
  where o.code = upper(trim(p_code)) limit 1;
$$;
revoke all on function public.payment_info(text) from public;
grant execute on function public.payment_info(text) to anon, authenticated;
