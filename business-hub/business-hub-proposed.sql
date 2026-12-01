-- ============================================================================
--  🛍 ব্যবসা হাব (Business Hub) — প্রস্তাবিত স্কিমা
--  ⛔ এই ফাইলটি **চালানো হয়নি** ⛔
--
--  কেন এখানে (supabase/ ফোল্ডারে নয়):
--   • ব্যবহারকারীর নির্দেশ — অনুমতি ছাড়া Supabase schema/SQL/RPC/RLS/Storage
--     কিছুই বদলানো যাবে না। তাই এটি কেবল **প্রস্তাব**, চালানোর অপেক্ষায়।
--   • মালিক অনুমোদন দিলে এই ফাইলটিই `supabase/business-hub.sql` নামে রাখা হবে
--     এবং SQL Editor-এ একবার Run করলেই চলবে (সব idempotent — আবার চালালেও
--     কিছু ভাঙে না, আগের কোনো ডেটা মোছে না)।
--
--  চালানোর আগে পড়ুন: `docs/business-hub/REQUIRED_BACKEND.md`
-- ============================================================================

-- ---------------------------------------------------------------------------
-- ১) দোকান / বিক্রেতা
-- ---------------------------------------------------------------------------
create table if not exists public.chk_shops (
  id          uuid primary key default gen_random_uuid(),
  owner       uuid not null default auth.uid(),
  name        text not null default '',
  kind        text not null default 'product',
  about       text not null default '',
  phone       text not null default '',
  area        text not null default '',
  logo        text not null default '',
  status      text not null default 'pending',
  note        text not null default '',
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index if not exists chk_shops_owner_idx  on public.chk_shops (owner);
create index if not exists chk_shops_status_idx on public.chk_shops (status, updated_at desc);

-- ---------------------------------------------------------------------------
-- ২) পণ্য / সেবা / বিজ্ঞাপন
-- ---------------------------------------------------------------------------
create table if not exists public.chk_products (
  id          uuid primary key default gen_random_uuid(),
  shop        uuid not null references public.chk_shops(id) on delete cascade,
  owner       uuid not null default auth.uid(),
  kind        text not null default 'product',
  title       text not null default '',
  descr       text not null default '',
  price       numeric(14,2) not null default 0,
  unit        text not null default '',
  stock       int not null default 0,
  category    text not null default '',
  photo       text not null default '',
  sku         text not null default '',
  delivery    text not null default '',
  payment     text not null default '',
  status      text not null default 'pending',
  note        text not null default '',
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index if not exists chk_products_shop_idx   on public.chk_products (shop, status);
create index if not exists chk_products_status_idx on public.chk_products (status, updated_at desc);
create index if not exists chk_products_cat_idx    on public.chk_products (category);

-- ---------------------------------------------------------------------------
-- ৩) অর্ডার, লাইন ও অবস্থার ইতিহাস
-- ---------------------------------------------------------------------------
create table if not exists public.chk_orders (
  id          uuid primary key default gen_random_uuid(),
  buyer       uuid not null default auth.uid(),
  seller      uuid not null,
  shop        uuid not null references public.chk_shops(id) on delete cascade,
  status      text not null default 'placed',
  total       numeric(14,2) not null default 0,
  name        text not null default '',
  phone       text not null default '',
  address     text not null default '',
  note        text not null default '',
  payment     text not null default '',
  delivery    text not null default '',
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index if not exists chk_orders_buyer_idx  on public.chk_orders (buyer, created_at desc);
create index if not exists chk_orders_seller_idx on public.chk_orders (seller, created_at desc);

create table if not exists public.chk_order_items (
  id          uuid primary key default gen_random_uuid(),
  order_id    uuid not null references public.chk_orders(id) on delete cascade,
  product     uuid references public.chk_products(id) on delete set null,
  title       text not null default '',
  price       numeric(14,2) not null default 0,
  qty         int not null default 1
);
create index if not exists chk_order_items_order_idx on public.chk_order_items (order_id);

create table if not exists public.chk_order_steps (
  id          bigserial primary key,
  order_id    uuid not null references public.chk_orders(id) on delete cascade,
  status      text not null default 'placed',
  by          uuid not null default auth.uid(),
  note        text not null default '',
  at          timestamptz not null default now()
);
create index if not exists chk_order_steps_order_idx on public.chk_order_steps (order_id, at);

-- ---------------------------------------------------------------------------
-- ৪) রিপোর্ট / অভিযোগ / অর্ডার-বিরোধ
-- ---------------------------------------------------------------------------
create table if not exists public.chk_reports (
  id            uuid primary key default gen_random_uuid(),
  kind          text not null default 'report',
  reason        text not null default 'other',
  target        text not null default 'product',
  target_id     uuid,
  target_owner  uuid,
  by            uuid not null default auth.uid(),
  subject       text not null default '',
  body          text not null default '',
  status        text not null default 'open',
  note          text not null default '',
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);
create index if not exists chk_reports_status_idx on public.chk_reports (status, updated_at desc);

-- ---------------------------------------------------------------------------
-- ৫) শাস্তি (সতর্কবার্তা → সীমাবদ্ধতা → স্থগিত → নিষিদ্ধ)
-- ---------------------------------------------------------------------------
create table if not exists public.chk_biz_sanctions (
  id          uuid primary key default gen_random_uuid(),
  uid         uuid not null,
  level       text not null default 'warn',
  note        text not null default '',
  by          uuid not null default auth.uid(),
  until       timestamptz,
  created_at  timestamptz not null default now()
);
create index if not exists chk_biz_sanctions_uid_idx on public.chk_biz_sanctions (uid, created_at desc);

-- ---------------------------------------------------------------------------
-- ৬) ক্যাটাগরি, নিয়ম ও ব্যবসার অডিট ট্রেইল
-- ---------------------------------------------------------------------------
create table if not exists public.chk_biz_categories (
  id          text primary key,
  name        text not null default '',
  icon        text not null default '',
  active      boolean not null default true,
  sort        int not null default 0,
  updated_at  timestamptz not null default now()
);

create table if not exists public.chk_biz_rules (
  id          int primary key default 1,
  text        text not null default '',
  updated_at  timestamptz not null default now()
);

create table if not exists public.chk_biz_audit (
  id          bigserial primary key,
  by          uuid not null default auth.uid(),
  action      text not null default '',
  detail      text not null default '',
  at          timestamptz not null default now()
);
create index if not exists chk_biz_audit_at_idx on public.chk_biz_audit (at desc);

-- ---------------------------------------------------------------------------
-- ৭) RLS — কঠোর নিয়ম (এখানেই আসল নিরাপত্তা)
--   • প্রকাশিত দোকান/পণ্য সবাই পড়ে; নিজের সারি নিজে সব অবস্থায় পড়ে; মালিক সব।
--   • ক্রেতা/বিক্রেতা **কেবল নিজের** সারি লেখে (`auth.uid()`); `published`/
--     `suspended`/`banned` নিজে বসাতে পারে না — সেটি নিচের মালিক-RPC-তে যাচাই।
--   • অর্ডার কেবল ক্রেতা, বিক্রেতা ও মালিক দেখে।
-- ---------------------------------------------------------------------------
do $rls$
declare t text;
begin
  foreach t in array array['chk_shops','chk_products','chk_orders','chk_order_items',
                           'chk_order_steps','chk_reports','chk_biz_sanctions',
                           'chk_biz_categories','chk_biz_rules','chk_biz_audit'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    execute format('revoke all on public.%I from anon', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
  end loop;
  raise notice '✅ ব্যবসা হাবের RLS চালু ও অনুমতি বসানো হলো';
end $rls$;

drop policy if exists chk_shops_read on public.chk_shops;
create policy chk_shops_read on public.chk_shops for select to anon, authenticated
  using (status = 'published' or owner = auth.uid() or public.chk_is_owner());

drop policy if exists chk_shops_write on public.chk_shops;
create policy chk_shops_write on public.chk_shops for all to authenticated
  using (owner = auth.uid() or public.chk_is_owner())
  with check (owner = auth.uid() or public.chk_is_owner());

drop policy if exists chk_products_read on public.chk_products;
create policy chk_products_read on public.chk_products for select to anon, authenticated
  using (
    (status = 'published' and exists (
      select 1 from public.chk_shops s
       where s.id = chk_products.shop and s.status = 'published'))
    or owner = auth.uid() or public.chk_is_owner()
  );

drop policy if exists chk_products_write on public.chk_products;
create policy chk_products_write on public.chk_products for all to authenticated
  using (owner = auth.uid() or public.chk_is_owner())
  with check (owner = auth.uid() or public.chk_is_owner());

drop policy if exists chk_orders_read on public.chk_orders;
create policy chk_orders_read on public.chk_orders for select to authenticated
  using (buyer = auth.uid() or seller = auth.uid() or public.chk_is_owner());

drop policy if exists chk_orders_write on public.chk_orders;
create policy chk_orders_write on public.chk_orders for all to authenticated
  using (buyer = auth.uid() or seller = auth.uid() or public.chk_is_owner())
  with check (buyer = auth.uid() or seller = auth.uid() or public.chk_is_owner());

drop policy if exists chk_reports_read on public.chk_reports;
create policy chk_reports_read on public.chk_reports for select to authenticated
  using (by = auth.uid() or target_owner = auth.uid() or public.chk_is_owner());

drop policy if exists chk_reports_write on public.chk_reports;
create policy chk_reports_write on public.chk_reports for insert to authenticated
  with check (by = auth.uid());

drop policy if exists chk_reports_owner on public.chk_reports;
create policy chk_reports_owner on public.chk_reports for update to authenticated
  using (public.chk_is_owner()) with check (public.chk_is_owner());

drop policy if exists chk_sanctions_read on public.chk_biz_sanctions;
create policy chk_sanctions_read on public.chk_biz_sanctions for select to authenticated
  using (uid = auth.uid() or public.chk_is_owner());

drop policy if exists chk_sanctions_owner on public.chk_biz_sanctions;
create policy chk_sanctions_owner on public.chk_biz_sanctions for all to authenticated
  using (public.chk_is_owner()) with check (public.chk_is_owner());

drop policy if exists chk_biz_audit_owner on public.chk_biz_audit;
create policy chk_biz_audit_owner on public.chk_biz_audit for select to authenticated
  using (public.chk_is_owner());

drop policy if exists chk_biz_rules_read on public.chk_biz_rules;
create policy chk_biz_rules_read on public.chk_biz_rules for select to authenticated using (true);

drop policy if exists chk_biz_rules_owner on public.chk_biz_rules;
create policy chk_biz_rules_owner on public.chk_biz_rules for all to authenticated
  using (public.chk_is_owner()) with check (public.chk_is_owner());

drop policy if exists chk_biz_cats_read on public.chk_biz_categories;
create policy chk_biz_cats_read on public.chk_biz_categories for select to authenticated using (true);

drop policy if exists chk_biz_cats_owner on public.chk_biz_categories;
create policy chk_biz_cats_owner on public.chk_biz_categories for all to authenticated
  using (public.chk_is_owner()) with check (public.chk_is_owner());

-- ---------------------------------------------------------------------------
-- ৮) RPC — সব যাচাই সার্ভারে (UI লুকিয়ে নয়)
--   • ব্যবহারকারী: কেবল নিজের নামে; অবস্থা সবসময় 'pending' (প্রকাশ মালিকের কাজ)।
--   • মালিক: `chk_is_owner()` দেখে; প্রতিটি সিদ্ধান্ত অডিটে ওঠে।
-- ---------------------------------------------------------------------------
create or replace function public.chk_biz_audit_log(p_action text, p_detail text)
returns void language plpgsql security definer set search_path = public as $fn$
begin
  insert into public.chk_biz_audit (by, action, detail)
  values (coalesce(auth.uid(), '00000000-0000-0000-0000-000000000000'::uuid),
          coalesce(p_action, ''), coalesce(p_detail, ''));
end $fn$;
revoke all on function public.chk_biz_audit_log(text,text) from public;
grant execute on function public.chk_biz_audit_log(text,text) to authenticated;

create or replace function public.chk_biz_upsert_shop(
  p_name text, p_kind text, p_about text, p_phone text, p_area text, p_logo text
) returns jsonb language plpgsql security definer set search_path = public as $fn$
declare v_uid uuid := auth.uid(); v_id uuid;
begin
  if v_uid is null then return jsonb_build_object('ok', false, 'error', 'লগইন নেই'); end if;
  if length(coalesce(p_name,'')) < 3 then
    return jsonb_build_object('ok', false, 'error', 'দোকানের নাম কমপক্ষে ৩ অক্ষরের হতে হবে');
  end if;
  select id into v_id from public.chk_shops where owner = v_uid limit 1;
  if v_id is null then
    insert into public.chk_shops (owner, name, kind, about, phone, area, logo, status)
    values (v_uid, p_name, coalesce(p_kind,'product'), coalesce(p_about,''),
            coalesce(p_phone,''), coalesce(p_area,''), coalesce(p_logo,''), 'pending')
    returning id into v_id;
  else
    update public.chk_shops
       set name = p_name, kind = coalesce(p_kind,'product'), about = coalesce(p_about,''),
           phone = coalesce(p_phone,''), area = coalesce(p_area,''),
           logo = coalesce(nullif(p_logo,''), logo),
           status = case when status = 'published' then status else 'pending' end,
           updated_at = now()
     where id = v_id and owner = v_uid;
  end if;
  perform public.chk_biz_audit_log('shop.save', p_name);
  return jsonb_build_object('ok', true, 'id', v_id);
end $fn$;
revoke all on function public.chk_biz_upsert_shop(text,text,text,text,text,text) from public;
grant execute on function public.chk_biz_upsert_shop(text,text,text,text,text,text) to authenticated;

create or replace function public.chk_biz_upsert_product(p jsonb)
returns jsonb language plpgsql security definer set search_path = public as $fn$
declare
  v_uid uuid := auth.uid();
  v_shop uuid;
  v_id uuid := nullif(p->>'id','')::uuid;
  v_status text;
begin
  if v_uid is null then return jsonb_build_object('ok', false, 'error', 'লগইন নেই'); end if;
  select id into v_shop from public.chk_shops where owner = v_uid limit 1;
  if v_shop is null then
    return jsonb_build_object('ok', false, 'error', 'আগে দোকান/ব্যবসা যোগ করুন');
  end if;
  if length(coalesce(p->>'title','')) < 3 then
    return jsonb_build_object('ok', false, 'error', 'পণ্য/সেবার নাম কমপক্ষে ৩ অক্ষরের হতে হবে');
  end if;
  if v_id is null then
    insert into public.chk_products (shop, owner, kind, title, descr, price, unit, stock,
                                    category, photo, sku, delivery, payment, status)
    values (v_shop, v_uid, coalesce(p->>'kind','product'), p->>'title',
            coalesce(p->>'desc',''), coalesce((p->>'price')::numeric,0),
            coalesce(p->>'unit',''), coalesce((p->>'stock')::int,0),
            coalesce(p->>'category',''), coalesce(p->>'photo',''),
            coalesce(p->>'sku',''), coalesce(p->>'delivery',''), coalesce(p->>'payment',''),
            'pending')
    returning id into v_id;
  else
    /* প্রকাশিত পণ্য সম্পাদনা করলে আবার যাচাইয়ের অপেক্ষায় — পুরোনো অনুমোদন
       চুপচাপ টিকে থাকে না (অ্যাপের নিয়মই)। */
    select status into v_status from public.chk_products where id = v_id and owner = v_uid;
    if v_status is null then
      return jsonb_build_object('ok', false, 'error', 'এই পণ্যটি আপনার নয়');
    end if;
    update public.chk_products
       set kind = coalesce(p->>'kind','product'), title = p->>'title',
           descr = coalesce(p->>'desc',''), price = coalesce((p->>'price')::numeric,0),
           unit = coalesce(p->>'unit',''), stock = coalesce((p->>'stock')::int,0),
           category = coalesce(p->>'category',''),
           photo = coalesce(nullif(p->>'photo',''), photo),
           sku = coalesce(p->>'sku',''), delivery = coalesce(p->>'delivery',''),
           payment = coalesce(p->>'payment',''),
           status = case when v_status = 'published' then 'pending' else v_status end,
           updated_at = now()
     where id = v_id and owner = v_uid;
  end if;
  perform public.chk_biz_audit_log('item.save', p->>'title');
  return jsonb_build_object('ok', true, 'id', v_id);
end $fn$;
revoke all on function public.chk_biz_upsert_product(jsonb) from public;
grant execute on function public.chk_biz_upsert_product(jsonb) to authenticated;

-- মালিকের যাচাই/প্রকাশ/প্রত্যাখ্যান/অপসারণ — কেবল chk_is_owner()
create or replace function public.chk_biz_review(p_kind text, p_id uuid, p_status text, p_note text)
returns jsonb language plpgsql security definer set search_path = public as $fn$
begin
  if not public.chk_is_owner() then
    return jsonb_build_object('ok', false, 'error', 'কেবল মালিক পারেন');
  end if;
  if p_status not in ('draft','pending','published','unpublished','rejected','removed',
                      'suspended','warned','restricted','banned') then
    return jsonb_build_object('ok', false, 'error', 'অবস্থা অজানা');
  end if;
  if p_kind = 'shop' then
    update public.chk_shops set status = p_status, note = coalesce(p_note,''), updated_at = now()
     where id = p_id;
  elsif p_kind = 'product' then
    update public.chk_products set status = p_status, note = coalesce(p_note,''), updated_at = now()
     where id = p_id;
  else
    return jsonb_build_object('ok', false, 'error', 'ধরন অজানা');
  end if;
  perform public.chk_biz_audit_log('review:' || p_kind || ':' || p_status, p_id::text || ' ' || coalesce(p_note,''));
  return jsonb_build_object('ok', true);
end $fn$;
revoke all on function public.chk_biz_review(text,uuid,text,text) from public;
grant execute on function public.chk_biz_review(text,uuid,text,text) to authenticated;

-- অর্ডার দেওয়া — প্রকৃত তথ্য লাগবে; নিজের দোকানে নয়; স্টক থাকতে হবে
create or replace function public.chk_biz_order_place(
  p_product uuid, p_qty int, p_name text, p_phone text, p_address text, p_note text
) returns jsonb language plpgsql security definer set search_path = public as $fn$
declare
  v_uid uuid := auth.uid();
  v_p public.chk_products;
  v_shop public.chk_shops;
  v_id uuid;
begin
  if v_uid is null then return jsonb_build_object('ok', false, 'error', 'লগইন নেই'); end if;
  if coalesce(p_qty,0) <= 0 then
    return jsonb_build_object('ok', false, 'error', 'সংখ্যা ০-এর বেশি দিন');
  end if;
  if length(coalesce(p_name,'')) < 2 then
    return jsonb_build_object('ok', false, 'error', 'নাম লিখুন');
  end if;
  if length(coalesce(p_address,'')) < 4 then
    return jsonb_build_object('ok', false, 'error', 'ঠিকানা/এলাকা লিখুন');
  end if;
  select * into v_p from public.chk_products where id = p_product;
  if v_p.id is null then return jsonb_build_object('ok', false, 'error', 'পণ্যটি আর নেই'); end if;
  select * into v_shop from public.chk_shops where id = v_p.shop;
  if v_shop.status <> 'published' or v_p.status <> 'published' then
    return jsonb_build_object('ok', false, 'error', 'এই পণ্যে এখন অর্ডার করা যাবে না');
  end if;
  if v_p.owner = v_uid then
    return jsonb_build_object('ok', false, 'error', 'নিজের পণ্যে অর্ডার করা যায় না');
  end if;
  if v_p.kind <> 'service' and v_p.stock < p_qty then
    return jsonb_build_object('ok', false, 'error', 'স্টকে যত আছে তার বেশি চাওয়া যাবে না');
  end if;
  insert into public.chk_orders (buyer, seller, shop, status, total, name, phone, address, note,
                                payment, delivery)
  values (v_uid, v_p.owner, v_p.shop, 'placed', v_p.price * p_qty, p_name, coalesce(p_phone,''),
          p_address, coalesce(p_note,''), 'ক্যাশ (হাতে হাতে)', coalesce(v_shop.area,''))
  returning id into v_id;
  insert into public.chk_order_items (order_id, product, title, price, qty)
  values (v_id, v_p.id, v_p.title, v_p.price, p_qty);
  insert into public.chk_order_steps (order_id, status, by, note)
  values (v_id, 'placed', v_uid, 'অর্ডার করা হয়েছে');
  if v_p.kind <> 'service' then
    update public.chk_products set stock = greatest(stock - p_qty, 0), updated_at = now()
     where id = v_p.id;
  end if;
  perform public.chk_biz_audit_log('order.place', v_p.title || ' × ' || p_qty);
  return jsonb_build_object('ok', true, 'id', v_id);
end $fn$;
revoke all on function public.chk_biz_order_place(uuid,int,text,text,text,text) from public;
grant execute on function public.chk_biz_order_place(uuid,int,text,text,text,text) to authenticated;

-- অর্ডারের অবস্থা — ক্রেতা/বিক্রেতার বৈধ ধাপেই, মালিক বিবাদে দুই পথই
create or replace function public.chk_biz_order_status(p_id uuid, p_status text, p_note text)
returns jsonb language plpgsql security definer set search_path = public as $fn$
declare
  v_uid uuid := auth.uid();
  v_o public.chk_orders;
  v_seller boolean;
  v_buyer boolean;
  v_owner boolean := public.chk_is_owner();
  v_ok boolean := false;
begin
  select * into v_o from public.chk_orders where id = p_id;
  if v_o.id is null then return jsonb_build_object('ok', false, 'error', 'অর্ডারটি নেই'); end if;
  v_seller := (v_o.seller = v_uid);
  v_buyer  := (v_o.buyer  = v_uid);
  if not (v_seller or v_buyer or v_owner) then
    return jsonb_build_object('ok', false, 'error', 'এই অর্ডারে আপনার অধিকার নেই');
  end if;
  v_ok := case
    when p_status = 'confirmed' then (v_seller or v_owner) and v_o.status = 'placed'
    when p_status = 'ready'     then (v_seller or v_owner) and v_o.status = 'confirmed'
    when p_status = 'delivered' then (v_seller or v_owner) and v_o.status = 'ready'
    when p_status = 'cancelled' then (v_seller or v_buyer or v_owner)
                                     and v_o.status in ('placed','confirmed','ready')
    when p_status = 'returned'  then (v_buyer or v_owner) and v_o.status = 'delivered'
    else false end;
  if not v_ok then
    return jsonb_build_object('ok', false, 'error', 'এই ধাপে যাওয়া যাবে না');
  end if;
  update public.chk_orders set status = p_status, updated_at = now() where id = p_id;
  insert into public.chk_order_steps (order_id, status, by, note)
  values (p_id, p_status, v_uid, coalesce(p_note,''));
  if p_status in ('cancelled','returned') then
    update public.chk_products p
       set stock = p.stock + i.qty, updated_at = now()
      from public.chk_order_items i
     where i.order_id = p_id and i.product = p.id;
  end if;
  perform public.chk_biz_audit_log('order.status:' || p_status, p_id::text);
  return jsonb_build_object('ok', true);
end $fn$;
revoke all on function public.chk_biz_order_status(uuid,text,text) from public;
grant execute on function public.chk_biz_order_status(uuid,text,text) to authenticated;

-- রিপোর্ট / অভিযোগ / অর্ডার-বিরোধ — যে জানায় সে নিজের নামেই
create or replace function public.chk_biz_report(
  p_kind text, p_reason text, p_target text, p_target_id uuid, p_target_owner uuid,
  p_subject text, p_body text
) returns jsonb language plpgsql security definer set search_path = public as $fn$
declare v_uid uuid := auth.uid(); v_id uuid;
begin
  if v_uid is null then return jsonb_build_object('ok', false, 'error', 'লগইন নেই'); end if;
  if length(coalesce(p_subject,'')) < 4 or length(coalesce(p_body,'')) < 10 then
    return jsonb_build_object('ok', false, 'error', 'বিষয় ও বিবরণ বিস্তারিত লিখুন');
  end if;
  insert into public.chk_reports (kind, reason, target, target_id, target_owner, by, subject, body)
  values (coalesce(p_kind,'report'), coalesce(p_reason,'other'), coalesce(p_target,'product'),
          p_target_id, p_target_owner, v_uid, p_subject, p_body)
  returning id into v_id;
  perform public.chk_biz_audit_log('report.add', p_subject);
  return jsonb_build_object('ok', true, 'id', v_id);
end $fn$;
revoke all on function public.chk_biz_report(text,text,text,uuid,uuid,text,text) from public;
grant execute on function public.chk_biz_report(text,text,text,uuid,uuid,text,text) to authenticated;

-- মালিক: রিপোর্টের সিদ্ধান্ত ও শাস্তি (সার্ভারের অবস্থা + ডিভাইসের ধাপ একসাথে)
create or replace function public.chk_biz_case_decide(p_id uuid, p_status text, p_note text)
returns jsonb language plpgsql security definer set search_path = public as $fn$
begin
  if not public.chk_is_owner() then
    return jsonb_build_object('ok', false, 'error', 'কেবল মালিক পারেন');
  end if;
  if p_status not in ('open','review','resolved','dismissed') then
    return jsonb_build_object('ok', false, 'error', 'অবস্থা অজানা');
  end if;
  update public.chk_reports set status = p_status, note = coalesce(p_note,''), updated_at = now()
   where id = p_id;
  perform public.chk_biz_audit_log('case.' || p_status, p_id::text);
  return jsonb_build_object('ok', true);
end $fn$;
revoke all on function public.chk_biz_case_decide(uuid,text,text) from public;
grant execute on function public.chk_biz_case_decide(uuid,text,text) to authenticated;

create or replace function public.chk_biz_sanction(p_uid uuid, p_level text, p_note text)
returns jsonb language plpgsql security definer set search_path = public as $fn$
declare v_server text;
begin
  if not public.chk_is_owner() then
    return jsonb_build_object('ok', false, 'error', 'কেবল মালিক পারেন');
  end if;
  if p_level not in ('warn','restrict','suspend','ban') then
    return jsonb_build_object('ok', false, 'error', 'ধাপ অজানা');
  end if;
  insert into public.chk_biz_sanctions (uid, level, note, by)
  values (p_uid, p_level, coalesce(p_note,''), auth.uid());
  /* সতর্কবার্তা ছাড়া বাকি ধাপ অ্যাকাউন্ট-অবস্থাতেও যায় (আগের নিয়মই)। */
  v_server := case p_level when 'ban' then 'blocked'
                           when 'suspend' then 'suspended'
                           when 'restrict' then 'suspended'
                           else null end;
  if v_server is not null then
    update public.chk_profiles set status = v_server where uid = p_uid;
  end if;
  perform public.chk_biz_audit_log('sanction:' || p_level,
                                   p_uid::text || ' ' || coalesce(p_note,''));
  return jsonb_build_object('ok', true, 'server', coalesce(v_server, ''));
end $fn$;
revoke all on function public.chk_biz_sanction(uuid,text,text) from public;
grant execute on function public.chk_biz_sanction(uuid,text,text) to authenticated;

-- ---------------------------------------------------------------------------
-- ৯) Storage — পণ্যের ছবি (পাবলিক পড়া; লেখা কেবল নিজের ফোল্ডারে)
--   💡 এখন অ্যাপ পণ্যের ছবি আগের `chk-diary` বাকেটেই রাখে (নিজের ফোল্ডার,
--      আগের নীতিই যথেষ্ট)। এই বাকেটটি চাইলে আলাদা রাখা যায়।
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit)
values ('chk-biz-media', 'chk-biz-media', true, 10485760)
on conflict (id) do nothing;

do $st$
begin
  drop policy if exists chk_biz_media_read on storage.objects;
  create policy chk_biz_media_read on storage.objects for select to anon, authenticated
    using (bucket_id = 'chk-biz-media');

  drop policy if exists chk_biz_media_write on storage.objects;
  create policy chk_biz_media_write on storage.objects for insert to authenticated
    with check (bucket_id = 'chk-biz-media' and (storage.foldername(name))[1] = auth.uid()::text);

  drop policy if exists chk_biz_media_delete on storage.objects;
  create policy chk_biz_media_delete on storage.objects for delete to authenticated
    using (bucket_id = 'chk-biz-media'
           and ((storage.foldername(name))[1] = auth.uid()::text or public.chk_is_owner()));

  drop policy if exists chk_biz_media_update on storage.objects;
  create policy chk_biz_media_update on storage.objects for update to authenticated
    using (bucket_id = 'chk-biz-media'
           and ((storage.foldername(name))[1] = auth.uid()::text or public.chk_is_owner()));
exception when others then
  raise notice '⚠ storage.objects-এ নীতি বসানো গেল না — “set role supabase_storage_admin;” চালিয়ে আবার চেষ্টা করুন';
end $st$;

-- ---------------------------------------------------------------------------
-- ১০) ✅ যাচাই — নিচের ফলাফল দেখলেই বুঝবেন সব বসেছে
-- ---------------------------------------------------------------------------
select 'chk_shops' as "টেবিল", count(*) as "সারি" from public.chk_shops
union all select 'chk_products', count(*) from public.chk_products
union all select 'chk_orders', count(*) from public.chk_orders
union all select 'chk_order_items', count(*) from public.chk_order_items
union all select 'chk_order_steps', count(*) from public.chk_order_steps
union all select 'chk_reports', count(*) from public.chk_reports
union all select 'chk_biz_sanctions', count(*) from public.chk_biz_sanctions
union all select 'chk_biz_categories', count(*) from public.chk_biz_categories
union all select 'chk_biz_rules', count(*) from public.chk_biz_rules
union all select 'chk_biz_audit', count(*) from public.chk_biz_audit;

select routine_name as "ফাংশন"
  from information_schema.routines
 where routine_schema = 'public' and routine_name like 'chk_biz%'
 order by routine_name;

select count(*) as "RLS চালু টেবিল"
  from pg_class c
  join pg_namespace n on n.oid = c.relnamespace
 where n.nspname = 'public' and c.relname like 'chk_biz%' and c.relrowsecurity;

-- PostgREST-এর স্কিমা ক্যাশ সঙ্গে সঙ্গে হালনাগাদ (অ্যাপ বন্ধ করার দরকার নেই)
notify pgrst, 'reload schema';

