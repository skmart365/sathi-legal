-- ============================================================================
--  ০২) OWNER PANEL MIGRATION — মালিক প্যানেলের জন্য প্রয়োজনীয় টেবিল/কলাম/ফাংশন
--  চিকিৎসা / সাথী অ্যাপ | ফাইল: docs/owner_panel_sql/02_OWNER_PANEL_MIGRATION.sql
-- ----------------------------------------------------------------------------
--  ✅ কী কাজ করে: অডিটে (AUDIT_REPORT.md §৪/§৯) পাওয়া দরকারগুলোই এখানে —
--     যে টেবিল নেই → তৈরি; যে কলাম নেই → যোগ; যে ফাংশন নেই/পুরোনো → তৈরি।
--  ✅ বারবার চালানো নিরাপদ: `if not exists` / `create or replace` /
--     `on conflict do nothing` ব্যবহার করা হয়েছে।
--  🚫 নেই: DROP TABLE, TRUNCATE, ডেটা মোছা DELETE, কোনো সারির মান বদলানো।
--     (একমাত্র ব্যতিক্রম: chk_signup / chk_reset_password ফাংশন দুটি
--      `drop function if exists` + নতুন করে তৈরি — কারণ PostgreSQL-এ ইনপুট
--      প্যারামিটারের নাম `create or replace` দিয়ে বদলানো যায় না। এতে কোনো
--      ডেটা/লগইন হারায় না; শুধু ফাংশনের সংজ্ঞা হালনাগাদ হয়।)
--  ⚠️ Auth-সংক্রান্ত সতর্কতা: নিচের ধাপ ৬ পুরোনো ফোন-ভিত্তিক chk_signup /
--     chk_reset_password-কে ইমেইল-ভিত্তিক গড়নে বদলায় — অ্যাপ (chikitsa.html)
--     ঠিক এই গড়নই ডাকে। আপনার কাছে মালিকের Account/Auth বদলানোর অনুমতি না
--     থাকলে ধাপ ৬ চালানোর আগে RUN_ORDER.md-এর সতর্কতা পড়ুন।
--  কী চালাবেন: Dashboard → SQL Editor → New query → পুরো ফাইল → Run।
-- ============================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
--  ১) অনুপস্থিত কলাম যোগ করা (টেবিল থাকলে কেবল কলাম; কিছুই মোছে না)
--     টাইপ/ডিফল্ট হুবহু supabase/schema.sql · users-auth.sql · notices.sql ·
--     sathi.sql · fix-missing-columns.sql থেকে নেওয়া — নিজের মতো নয়।
--  ⚠️ chk_items.id কলামটি একেবারেই না থাকলে (খুব অস্বাভাবিক) এই ধাপ text কলাম
--     যোগ করবে কিন্তু PRIMARY KEY দেবে না — তখন RUN_ORDER.md-এর “সমস্যা হলে”
--     অংশ দেখে হাতে সমাধান করুন।
-- ---------------------------------------------------------------------------
do $$
declare r record;
begin
  for r in
    select * from (values
      -- 📦 chk_items
      ('chk_items','id','text'),
      ('chk_items','cat','text not null default ''kabiraji'''),
      ('chk_items','title','text not null default '''''),
      ('chk_items','html','text not null default '''''),
      ('chk_items','link','text default '''''),
      ('chk_items','bg','text default '''''),
      ('chk_items','fg','text default '''''),
      ('chk_items','images','jsonb not null default ''[]''::jsonb'),
      ('chk_items','pdfs','jsonb not null default ''[]''::jsonb'),
      ('chk_items','videos','jsonb not null default ''[]''::jsonb'),
      ('chk_items','sort','integer not null default 0'),
      ('chk_items','created_at','timestamptz not null default now()'),
      ('chk_items','updated_at','timestamptz not null default now()'),
      -- ⚙️ chk_settings
      ('chk_settings','id','integer'),
      ('chk_settings','hero','text default '''''),
      ('chk_settings','phone','text default '''''),
      ('chk_settings','donate','text default '''''),
      ('chk_settings','skf','text default '''''),
      ('chk_settings','contacts','jsonb not null default ''{}''::jsonb'),
      ('chk_settings','updated_at','timestamptz not null default now()'),
      -- 🔄 chk_sync (rev + owner_set)
      ('chk_sync','id','integer'),
      ('chk_sync','rev','bigint not null default 1'),
      ('chk_sync','owner_set','boolean not null default false'),
      ('chk_sync','updated_at','timestamptz not null default now()'),
      -- 🔑 chk_owner_info
      ('chk_owner_info','id','integer'),
      ('chk_owner_info','name','text'),
      ('chk_owner_info','phone','text'),
      ('chk_owner_info','email','text'),
      ('chk_owner_info','updated_at','timestamptz not null default now()'),
      -- 🛡️ chk_owner_only
      ('chk_owner_only','id','integer'),
      ('chk_owner_only','uid','uuid'),
      -- 👥 chk_profiles
      ('chk_profiles','uid','uuid'),
      ('chk_profiles','name','text not null default '''''),
      ('chk_profiles','phone','text default '''''),
      ('chk_profiles','email','text'),
      ('chk_profiles','status','text not null default ''active'''),
      ('chk_profiles','created_at','timestamptz not null default now()'),
      ('chk_profiles','updated_at','timestamptz not null default now()'),
      ('chk_profiles','last_login','timestamptz'),
      -- 📢 chk_notices
      ('chk_notices','id','uuid default gen_random_uuid()'),
      ('chk_notices','title','text not null default '''''),
      ('chk_notices','body','text not null default '''''),
      ('chk_notices','active','boolean not null default true'),
      ('chk_notices','created_at','timestamptz not null default now()'),
      ('chk_notices','updated_at','timestamptz not null default now()'),
      -- 🧾 chk_auth_log
      ('chk_auth_log','id','bigserial'),
      ('chk_auth_log','uid','uuid default auth.uid()'),
      ('chk_auth_log','email','text not null default '''''),
      ('chk_auth_log','event','text not null default ''login'''),
      ('chk_auth_log','at','timestamptz not null default now()')
    ) as v(tbl, col, typ)
  loop
    if to_regclass('public.' || r.tbl) is null then
      raise notice '― টেবিল নেই, এই ধাপে বাদ: % (পরের ধাপ তৈরি করবে)', r.tbl;
    elsif not exists (
      select 1 from information_schema.columns c
      where c.table_schema = 'public' and c.table_name = r.tbl and c.column_name = r.col
    ) then
      execute format('alter table public.%I add column if not exists %I %s', r.tbl, r.col, r.typ);
      raise notice '✔ কলাম যোগ করা হলো: %.%', r.tbl, r.col;
    end if;
  end loop;
end $$;

-- ---------------------------------------------------------------------------
--  ২) টেবিল তৈরি (যেগুলো একেবারেই নেই) — সংজ্ঞা হুবহু বিদ্যমান SQL ফাইল থেকে
-- ---------------------------------------------------------------------------
-- কনটেন্ট বাটন/পোস্ট/প্রোডাক্ট
create table if not exists public.chk_items (
  id          text primary key,
  cat         text not null default 'kabiraji',
  title       text not null,
  html        text not null default '',
  link        text default '',
  bg          text default '',
  fg          text default '',
  images      jsonb not null default '[]'::jsonb,
  pdfs        jsonb not null default '[]'::jsonb,
  videos      jsonb not null default '[]'::jsonb,
  sort        int  not null default 0,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- সাইটের তথ্য (একটাই সারি, id = 1)
create table if not exists public.chk_settings (
  id          int primary key default 1 check (id = 1),
  hero        text default '🌿 আপনার সুস্বাস্থ্যই আমাদের লক্ষ্য 🌿',
  phone       text default '01615859618',
  donate      text,
  skf         text,
  contacts    jsonb not null default '{}'::jsonb,
  updated_at  timestamptz not null default now()
);

-- লাইভ-সিঙ্ক সংস্করণ (+ মালিক লগইন পতাকা owner_set)
create table if not exists public.chk_sync (
  id          int primary key default 1 check (id = 1),
  rev         bigint not null default 1,
  owner_set   boolean not null default false,
  updated_at  timestamptz not null default now()
);

-- মালিকের ব্যক্তিগত তথ্য (পাবলিক নয়)
create table if not exists public.chk_owner_info (
  id          int primary key default 1 check (id = 1),
  name        text,
  phone       text,
  email       text,
  updated_at  timestamptz not null default now()
);

-- মালিকের auth uid (কেউ পড়তে পারে না; শুধু chk_is_owner() দেখে)
create table if not exists public.chk_owner_only (
  id          int primary key default 1 check (id = 1),
  uid         uuid
);

-- ব্যবহারকারী প্রোফাইল (অ্যাপে এখন ইমেইল-ভিত্তিক লগইন ⇒ phone ফাঁকা থাকতে পারে)
create table if not exists public.chk_profiles (
  uid         uuid primary key,
  name        text not null default '',
  phone       text default '',
  email       text,
  status      text not null default 'active'
              check (status in ('active','blocked','suspended')),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  last_login  timestamptz
);

-- বিজ্ঞপ্তি (মালিক প্যানেলের 📢 নোটিশ ট্যাব)
create table if not exists public.chk_notices (
  id          uuid primary key default gen_random_uuid(),
  title       text not null default '',
  body        text not null default '',
  active      boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- লগইন অডিট ট্রেইল (ইউজার সারি লেখে; মালিক পড়তে পারে)
create table if not exists public.chk_auth_log (
  id     bigserial primary key,
  uid    uuid not null default auth.uid(),
  email  text not null default '',
  event  text not null default 'login',
  at     timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
--  ৩) chk_sync-এর একমাত্র সারি (id=1) নিশ্চিত করা + rev ঠিক রাখা
--     on conflict do nothing ⇒ বিদ্যমান rev/owner_set কখনো বদলায় না।
--     🔧 দ্রষ্টব্য: এই প্রজেক্টে chk_sync/chk_settings/chk_owner_info-এর `id`
--        কলামের ধরন **text** হতে পারে (42883: text = integer ত্রুটি থেকে ধরা
--        পড়েছে) — তাই সব **তুলনা** `id::text = '1'` করা হয়েছে; integer-id
--        হলেও হুবহু একই কাজ করে। (insert-এ `values (1, …)` নিরাপদ — assignment
--        cast নিজেই হয়ে যায়; এটি বদলানোর দরকার নেই।)
-- ---------------------------------------------------------------------------
-- chk_sync.owner_set — অডিটে চিহ্নিত ফাঁক (§৮.১-২): টেবিল আগেই থাকলে কেবল
-- কলামটি যোগ হবে; ধাপ ১-এর লুপও একই কাজ করে, এটি বাড়তি নিশ্চয়তা।
alter table public.chk_sync add column if not exists owner_set boolean not null default false;

insert into public.chk_sync (id, rev, owner_set) values (1, 1, false)
on conflict (id) do nothing;

-- ---------------------------------------------------------------------------
--  ৪) chk_profiles — ইমেইল-ভিত্তিক অ্যাকাউন্টের জন্য প্রস্তুত করা
--     • phone-এ পুরোনো `unique` বাধা থাকলে সরানো (খালি ফোনে দ্বিতীয় অ্যাকাউন্ট
--       তৈরি করতে বাধা দিত) — সংজ্ঞা হুবহু supabase/sathi.sql থেকে।
--     • phone কে nullable করা (অ্যাপ আর ফোন নেয় না)।
--     • ইমেইলে unique ইনডেক্স (একই ইমেইলে দুটি অ্যাকাউন্ট না হয়)।
--     🚫 কোনো সারি মোছা হয় না, কোনো অ্যাকাউন্ট বদলানো হয় না।
-- ---------------------------------------------------------------------------
alter table public.chk_profiles alter column phone drop not null;

do $$
declare c text;
begin
  for c in select conname from pg_constraint
            where conrelid = to_regclass('public.chk_profiles') and contype = 'u'
              and pg_get_constraintdef(oid) ilike '%(phone)%'
  loop
    execute format('alter table public.chk_profiles drop constraint %I', c);
    raise notice '✔ পুরোনো phone-unique বাধা সরানো হলো: %', c;
  end loop;

  for c in select indexname from pg_indexes
            where schemaname = 'public' and tablename = 'chk_profiles'
              and indexdef ilike '%UNIQUE%' and indexdef ilike '%(phone)%'
  loop
    execute format('drop index if exists public.%I', c);
    raise notice '✔ পুরোনো phone-unique ইনডেক্স সরানো হলো: %', c;
  end loop;
end $$;

create unique index if not exists chk_profiles_email_uniq
  on public.chk_profiles (lower(email)) where email is not null;
create index if not exists chk_profiles_email_idx on public.chk_profiles (lower(email));

-- ---------------------------------------------------------------------------
--  ৫) ফাংশন — ট্রিগার-সহায়ক (touch_updated_at, bump_sync) ও মালিকানা
-- ---------------------------------------------------------------------------
create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$
begin new.updated_at = now(); return new; end $$;

-- প্রতিটি কনটেন্ট বদলে rev বাড়ে ⇒ ইউজার অ্যাপের Realtime/poll আপডেট ধরে
create or replace function public.bump_sync() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.chk_sync (id, rev, updated_at) values (1, 2, now())
  on conflict (id) do update set rev = public.chk_sync.rev + 1, updated_at = now();
  return null;
end $$;

-- মালিক চেনার একমাত্র ফাংশন (পাসওয়ার্ড/uid কেউ দেখতে পায় না)
create or replace function public.chk_is_owner() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.chk_owner_only o
    where o.uid is not null and o.uid = auth.uid()
  )
$$;
revoke all on function public.chk_is_owner() from public;
grant execute on function public.chk_is_owner() to anon, authenticated;

-- পাসওয়ার্ড নীতি (chk_signup / chk_reset_password-এর ভেতরে ব্যবহৃত)
create or replace function public.chk_pw_ok(p_pw text) returns text
language sql immutable as $$
  select case
    when length(coalesce(p_pw,'')) < 8 then 'পাসওয়ার্ড কমপক্ষে ৮ অক্ষরের হতে হবে'
    when coalesce(p_pw,'') !~ '[A-Za-z]' then 'পাসওয়ার্ডে অন্তত একটি অক্ষর (A-Z) থাকতে হবে'
    when coalesce(p_pw,'') !~ '[0-9]' then 'পাসওয়ার্ডে অন্তত একটি সংখ্যা (0-9) থাকতে হবে'
    else null end;
$$;

-- 📌 অডিটে চিহ্নিত ফাঁক (§৮.১-১): sathi.sql/all-in-one.sql শুধু *টেবিল* বানায়,
--    অ্যাপ কিন্তু `rpc('chk_auth_log',{p_event,p_email})` ডাকে — তাই ফাংশনটি
--    এখানে যোগ করা হলো (সংজ্ঞা হুবহু supabase/fix-signup-404.sql ধাপ ৭ থেকে)।
create or replace function public.chk_auth_log(p_event text, p_email text)
returns jsonb
language plpgsql security invoker set search_path = public as $$
declare
  v_uid uuid := auth.uid();
  v_ev  text := coalesce(nullif(btrim(coalesce(p_event,'')),''), 'login');
begin
  if v_uid is null then
    return jsonb_build_object('ok', false, 'error', 'লগইন নেই');
  end if;
  if v_ev not in ('login','logout','pw_change','otp_reset') then
    v_ev := 'login';
  end if;
  insert into public.chk_auth_log (uid, email, event)
  values (v_uid, lower(btrim(coalesce(p_email,''))), v_ev);
  return jsonb_build_object('ok', true);
end $$;

-- ---------------------------------------------------------------------------
--  ৬) ফাংশন — অ্যাকাউন্ট/পাসওয়ার্ড (অ্যাপের ঠিক ডাকা নাম-ধরন)
--     ⚠️ এখানে আগে `drop function if exists` করা হয়, কারণ পুরোনো ফাংশনে
--        প্যারামিটারের নাম p_phone ছিল; PostgreSQL `create or replace` দিয়ে
--        নাম বদলাতে দেয় না (“cannot change name of input parameter”) —
--        এতেই 404 PGRST202 আসত। ড্রপ করলে শুধু ফাংশনের সংজ্ঞা যায়, কোনো
--        ব্যবহারকারী/ডেটা যায় না। শেষে grant আবার দেওয়া হয়।
-- ---------------------------------------------------------------------------
drop function if exists public.chk_signup(text,text,text);
create or replace function public.chk_signup(p_name text, p_email text, p_password text)
returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare
  v_name text := btrim(coalesce(p_name,''));
  v_mail text := lower(btrim(coalesce(p_email,'')));
  v_bad  text := public.chk_pw_ok(p_password);
  v_uid  uuid;
begin
  if length(v_name) < 2 then
    return jsonb_build_object('ok', false, 'error', 'সঠিক নাম লিখুন');
  end if;
  if v_mail !~ '^[^[:space:]@]+@[^[:space:]@]+\.[A-Za-z]{2,}$' then
    return jsonb_build_object('ok', false, 'error', 'সঠিক জিমেইল (ইমেইল) লিখুন');
  end if;
  if v_bad is not null then
    return jsonb_build_object('ok', false, 'error', v_bad);
  end if;

  select id into v_uid from auth.users where lower(email) = v_mail limit 1;
  if v_uid is not null then
    return jsonb_build_object('ok', false, 'error', 'এই ইমেইলে আগেই অ্যাকাউন্ট আছে — লগইন করুন');
  end if;

  v_uid := gen_random_uuid();
  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, recovery_token, email_change_token_new, email_change
  ) values (
    '00000000-0000-0000-0000-000000000000', v_uid, 'authenticated', 'authenticated',
    v_mail, crypt(p_password, gen_salt('bf')), now(),
    '{"provider":"email","providers":["email"]}'::jsonb,
    jsonb_build_object('name', v_name),
    now(), now(), '', '', '', ''
  );
  insert into auth.identities (
    provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at
  ) values (
    v_uid::text, v_uid,
    jsonb_build_object('sub', v_uid::text, 'email', v_mail, 'email_verified', true),
    'email', now(), now(), now()
  );

  insert into public.chk_profiles (uid, name, phone, email, status)
  values (v_uid, v_name, '', v_mail, 'active')
  on conflict (uid) do update set name = excluded.name, email = excluded.email;

  return jsonb_build_object('ok', true, 'email', v_mail, 'uid', v_uid);
end $$;

drop function if exists public.chk_reset_password(text,text);
create or replace function public.chk_reset_password(p_email text, p_password text)
returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare
  v_mail text := lower(btrim(coalesce(p_email,'')));
  v_uid  uuid := auth.uid();
  v_bad  text := public.chk_pw_ok(p_password);
begin
  if v_uid is null then
    return jsonb_build_object('ok', false, 'error', 'আগে জিমেইলে পাঠানো OTP কোড যাচাই করুন');
  end if;
  if not exists (select 1 from auth.users u where u.id = v_uid and lower(u.email) = v_mail) then
    return jsonb_build_object('ok', false, 'error', 'এই সেশনটি এই ইমেইলের নয় — আবার OTP নিন');
  end if;
  if v_bad is not null then
    return jsonb_build_object('ok', false, 'error', v_bad);
  end if;

  update auth.users
     set encrypted_password = crypt(p_password, gen_salt('bf')),
         email_confirmed_at = coalesce(email_confirmed_at, now()),
         updated_at         = now()
   where id = v_uid;

  update public.chk_profiles set email = v_mail where uid = v_uid and coalesce(email,'') = '';

  return jsonb_build_object('ok', true);
end $$;

-- মালিক কর্তৃক ব্যবহারকারীর স্ট্যাটাস (ব্লক / আনব্লক / স্থগিত)
-- (আর্গুমেন্ট-নাম অপরিবর্তিত ⇒ create or replace নিরাপদ)
create or replace function public.chk_set_user_status(p_uid uuid, p_status text)
returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if not public.chk_is_owner() then
    return jsonb_build_object('ok', false, 'error', 'অনুমতি নেই');
  end if;
  if p_status not in ('active','blocked','suspended') then
    return jsonb_build_object('ok', false, 'error', 'ভুল স্ট্যাটাস');
  end if;
  update public.chk_profiles set status = p_status where uid = p_uid;
  return jsonb_build_object('ok', true);
end $$;

-- মালিক লগইন লক: প্রথম সফল মালিক-লগইনেই owner_set = true
create or replace function public.chk_owner_lock()
returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if not public.chk_is_owner() then
    return jsonb_build_object('ok', false, 'error', 'অনুমতি নেই');
  end if;
  insert into public.chk_sync (id, rev, owner_set) values (1, 1, true)
  on conflict (id) do update set owner_set = true;
  return jsonb_build_object('ok', true);
end $$;

-- পাবলিক পতাকা (লগইনের আগে anon-ও পড়তে পারে) — শুধু একটি boolean ফেরত দেয়
create or replace function public.chk_public_flags()
returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'owner_set', coalesce((select owner_set from public.chk_sync where id::text = '1'), false));
$$;

-- ফাংশন-অনুমতি (ড্রপ করার পর আবার দেওয়া আবশ্যক)
revoke all on function public.chk_signup(text,text,text)       from public;
revoke all on function public.chk_reset_password(text,text)    from public;
revoke all on function public.chk_set_user_status(uuid,text)   from public;
revoke all on function public.chk_owner_lock()                 from public;
revoke all on function public.chk_public_flags()               from public;
revoke all on function public.chk_auth_log(text,text)          from public;
revoke all on function public.chk_pw_ok(text)                  from public;

grant execute on function public.chk_signup(text,text,text)      to anon, authenticated;
grant execute on function public.chk_reset_password(text,text)   to authenticated;
grant execute on function public.chk_set_user_status(uuid,text)  to authenticated;
grant execute on function public.chk_owner_lock()                to authenticated;
grant execute on function public.chk_public_flags()              to anon, authenticated;
grant execute on function public.chk_auth_log(text,text)         to authenticated;

-- ---------------------------------------------------------------------------
--  ৭) Trigger (updated_at + rev) — drop+create (বারবার চালানো নিরাপদ)
-- ---------------------------------------------------------------------------
drop trigger if exists chk_items_updated on public.chk_items;
create trigger chk_items_updated before insert or update on public.chk_items
  for each row execute function public.touch_updated_at();

drop trigger if exists chk_settings_updated on public.chk_settings;
create trigger chk_settings_updated before insert or update on public.chk_settings
  for each row execute function public.touch_updated_at();

drop trigger if exists chk_profiles_updated on public.chk_profiles;
create trigger chk_profiles_updated before insert or update on public.chk_profiles
  for each row execute function public.touch_updated_at();

drop trigger if exists chk_notices_updated on public.chk_notices;
create trigger chk_notices_updated before insert or update on public.chk_notices
  for each row execute function public.touch_updated_at();

drop trigger if exists chk_items_sync on public.chk_items;
create trigger chk_items_sync after insert or update or delete on public.chk_items
  for each statement execute function public.bump_sync();

drop trigger if exists chk_settings_sync on public.chk_settings;
create trigger chk_settings_sync after insert or update on public.chk_settings
  for each statement execute function public.bump_sync();

-- ---------------------------------------------------------------------------
--  ৮) Index
-- ---------------------------------------------------------------------------
create index if not exists chk_items_cat_sort_idx      on public.chk_items (cat, sort);
create index if not exists chk_profiles_status_idx     on public.chk_profiles (status);
create index if not exists chk_profiles_created_idx    on public.chk_profiles (created_at desc);
create index if not exists chk_notices_active_idx      on public.chk_notices (active, created_at desc);
create index if not exists chk_auth_log_at_idx         on public.chk_auth_log (at desc);
create index if not exists chk_auth_log_uid_idx        on public.chk_auth_log (uid, at desc);

-- ---------------------------------------------------------------------------
--  ৮-খ) RLS চালু করা (নীতি নয় — নীতিগুলো 03_SECURITY_RLS_STORAGE.sql-এ)
--    কেন এখানেই: 02 নতুন টেবিল বানালে Supabase-এর ডিফল্ট grant-এ সেটি anon-এর
--    কাছে খোলা থাকতে পারত। RLS চালু করে দিলে (নীতি ছাড়া) ডিফল্ট অবস্থা হয়
--    “সব বন্ধ” — তারপর 03 নীতিগুলো বসালে ঠিকঠাক খোলে। এটি idempotent।
--    ⚠️ তাই 02 চালানোর সঙ্গে সঙ্গেই 03 চালানো আবশ্যক (RUN_ORDER.md)।
-- ---------------------------------------------------------------------------
alter table public.chk_items      enable row level security;
alter table public.chk_settings   enable row level security;
alter table public.chk_sync       enable row level security;
alter table public.chk_owner_info enable row level security;
alter table public.chk_owner_only enable row level security;
alter table public.chk_profiles   enable row level security;
alter table public.chk_notices    enable row level security;
alter table public.chk_auth_log   enable row level security;
alter table public.chk_auth_log   force  row level security;

-- ---------------------------------------------------------------------------
--  ৯) ডিফল্ট সাইট-তথ্য ও প্রাথমিক কনটেন্ট
--     `on conflict do nothing` ⇒ মালিকের সম্পাদনা করা কিছুই কখনো মুছে/বদলাবে না;
--     শুধু একেবারে খালি ডেটাবেসে বসে (supabase/schema.sql ধাপ ৭-এর মতো)।
--     চাইলে এই ধাপটি বাদ দিলেও অ্যাপ চলবে (settings/items খালি থাকবে)।
-- ---------------------------------------------------------------------------
insert into public.chk_settings (id, hero, phone, contacts) values
  (1, '🌿 আপনার সুস্বাস্থ্যই আমাদের লক্ষ্য 🌿', '01615859618', '{}'::jsonb)
on conflict (id) do nothing;

insert into public.chk_items (id, cat, title, html, sort) values
  ('seed-1', 'emergency', '৯৯৯ — জাতীয় জরুরি সেবা (পুলিশ/ফায়ার/অ্যাম্বুলেন্স)',
   '<p style="font-size:22px"><b><span style="color:#dc2626">জরুরি নম্বর:</span></b> <a href="tel:999" style="color:#166534;font-weight:700">999</a></p><p>নম্বরে চাপ দিলেই কল করা যাবে।</p>', 0),
  ('seed-2', 'emergency', '১৬২৬৩ — স্বাস্থ্য বাতায়ন (সরকারি স্বাস্থ্য সেবা)',
   '<p style="font-size:22px"><b><span style="color:#dc2626">জরুরি নম্বর:</span></b> <a href="tel:16263" style="color:#166534;font-weight:700">16263</a></p><p>নম্বরে চাপ দিলেই কল করা যাবে।</p>', 1),
  ('seed-3', 'emergency', '১০৯ — নারী ও শিশু নির্যাতন প্রতিরোধ হেল্পলাইন',
   '<p style="font-size:22px"><b><span style="color:#dc2626">জরুরি নম্বর:</span></b> <a href="tel:109" style="color:#166534;font-weight:700">109</a></p><p>নম্বরে চাপ দিলেই কল করা যাবে।</p>', 2),
  ('seed-4', 'govt', '৩৩৩ — জাতীয় তথ্য সেবা',
   '<p style="font-size:22px"><a href="tel:333" style="color:#166534;font-weight:700">333</a></p><p>সরকারি যেকোনো সেবার তথ্যের জন্য।</p>', 3),
  ('seed-5', 'govt', '১৬৪৩০ — জাতীয় আইনগত সহায়তা',
   '<p style="font-size:22px"><a href="tel:16430" style="color:#166534;font-weight:700">16430</a></p><p>বিনামূল্যে আইনি সহায়তার জন্য।</p>', 4)
on conflict (id) do nothing;

-- ---------------------------------------------------------------------------
--  ১০) যাচাই — সব ঠিক থাকলে প্রতিটি সারিতে true / সঠিক মান দেখা উচিত
-- ---------------------------------------------------------------------------
select
  (select count(*) from information_schema.columns
     where table_schema='public' and table_name='chk_sync' and column_name='owner_set')      as "owner_set কলাম আছে (১ হবে)",
  (select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace
     where n.nspname='public' and p.proname='chk_auth_log')                                  as "chk_auth_log ফাংশন আছে (≥১)",
  (select array_to_string(proargnames, ',') from pg_proc
     where proname='chk_signup' limit 1)                                                     as "chk_signup আর্গুমেন্ট (p_email থাকতে হবে)",
  (select array_to_string(proargnames, ',') from pg_proc
     where proname='chk_reset_password' limit 1)                                             as "chk_reset_password আর্গুমেন্ট (p_email থাকতে হবে)",
  (select count(*) from public.chk_sync where id::text = '1')                                        as "chk_sync সারি (১ হবে)",
  (select count(*) from public.chk_items)                                                    as "মোট কনটেন্ট",
  (select count(*) from public.chk_profiles)                                                 as "মোট ব্যবহারকারী",
  (select count(*) from public.chk_notices)                                                  as "মোট বিজ্ঞপ্তি";

-- PostgREST-এর স্কিমা ক্যাশ রিফ্রেশ (অ্যাপ বন্ধ করার দরকার নেই)
notify pgrst, 'reload schema';

-- ============================================================================
-- ১১) 🔴 ইচ্ছাকৃতভাবে বন্ধ রাখা (কমেন্ট) — শুধু আপনার নিশ্চিত সিদ্ধান্তে চালাবেন
-- ----------------------------------------------------------------------------
--  কেন: আপনার অ্যাপের মালিক ঠিক কোন Auth অ্যাকাউন্ট, তা ডেটাবেস না দেখে
--  নিশ্চিত নয় (01_DIAGNOSTIC_SQL.sql ধাপ ১১ দেখুন)। তাই আমরা মালিকের
--  অ্যাকাউন্ট/uid নিজে থেকে বদলাইনি।
--
--  ⚠️ নিচের ব্লকটি কেবল তখনই চালাবেন যদি ০১-এর ফলাফলে দেখা যায়
--     chk_owner_only.uid এবং owner_email মিলছে না বা uid খালি — এবং তখন
--     নিচের v_mail-এ আপনার নিজের মালিক-ইমেইল বসিয়ে, কমেন্ট খুলে চালাবেন।
--     (এতে কোনো অ্যাকাউন্ট তৈরি/মুছে ফেলা হয় না — শুধু মালিক-পতাকা ঠিক হয়।)
-- ----------------------------------------------------------------------------
-- do $$
-- declare
--   v_mail text := 'skmart365@gmail.com';   -- 👈 আপনার মালিক-অ্যাকাউন্টের ইমেইল
--   v_uid  uuid;
-- begin
--   select id into v_uid from auth.users where lower(email) = lower(v_mail) limit 1;
--   if v_uid is null then
--     raise notice 'মালিক অ্যাকাউন্ট (%) পাওয়া যায়নি — Dashboard → Authentication → Users দেখুন', v_mail;
--   else
--     insert into public.chk_owner_only (id, uid) values (1, v_uid)
--     on conflict (id) do update set uid = excluded.uid;
--     raise notice '✔ chk_owner_only.uid = % (%), এখন থেকে এই অ্যাকাউন্টই মালিক', v_uid, v_mail;
--   end if;
-- end $$;
-- ============================================================================



