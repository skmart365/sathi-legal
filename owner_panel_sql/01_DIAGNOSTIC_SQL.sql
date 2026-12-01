-- ============================================================================
--  ০১) DIAGNOSTIC SQL — মালিক প্যানেলের ডেটাবেস-অবস্থা পড়ে দেখার কোয়েরি
--  চিকিৎসা / সাথী অ্যাপ | ফাইল: docs/owner_panel_sql/01_DIAGNOSTIC_SQL.sql
-- ----------------------------------------------------------------------------
--  🔒 এই ফাইল শুধু SELECT করে — কোনো CREATE / ALTER / DROP / INSERT / UPDATE /
--     DELETE নেই। নির্ভয়ে Supabase Dashboard → SQL Editor-এ পুরো ফাইল পেস্ট করে
--     Run করুন। কোনো ডেটা বদলাবে না।
--
--  কীভাবে পড়বেন: প্রতিটি ব্লকের উপরে কমেন্টে বলা আছে “কী দেখতে হবে”। কোথাও
--  ত্রুটি (42703 = column missing, 42P01/PGRST205 = table missing) এলে সেটিও
--  তথ্য — সেই অনুযায়ী 02/03 ফাইল চালানোর দরকার আছে কি না বুঝবেন।
--
--  🔧 সংশোধন (১): এই প্রজেক্টে এক-সারির টেবিলগুলোর `id` কলাম **text** ধরণের —
--     তাই সব তুলনা `id::text = '1'` / `to_jsonb(row)->>'id' = '1'` করা হয়েছে
--     (text ও integer দুই ক্ষেত্রেই নিরাপদে চলে)। `where id = 1` লিখলে
--     42883 (text = integer) ত্রুটি আসে।
--  🔧 সংশোধন (২): chk_notices-এ `active`/`body` কলাম না থাকলেও যেন ফাইলটি না
--     থামে, তাই §১১-§১৩ এখন `to_jsonb(row)` দিয়ে পড়ে (কলাম না থাকলে NULL আসে,
--     ত্রুটি নয়)। আর §১৪ সরাসরি বলে দেয় — কোন কোন কলাম **অনুপস্থিত**।
--  🔧 সংশোধন (৩): chk_auth_log টেবিলটিই না থাকলেও (42P01) যেন না থামে —
--     §১১/§১২/§১৩/§১৫ এখন to_regclass + information_schema দিয়ে আগে যাচাই করে,
--     তারপর query_to_xml() দিয়ে পড়ে।
--  🔧 সংশোধন (৪): query_to_xml() খালি ফলাফলে (০ সারি) “could not parse XML
--     document” (2200M) দিত — তাই §১১/§১২-এর ভেতরের কোয়েরিগুলো এখন সর্বদা
--     **একটি সারি** ফেরে (scalar subquery + coalesce + limit 1)।
--
--  কোডের সত্য (অডিট রিপোর্ট §৪) অনুযায়ী যে অবজেক্টগুলো দরকার:
--   টেবিল: chk_items, chk_settings, chk_sync, chk_owner_info, chk_owner_only,
--          chk_profiles, chk_notices, chk_auth_log
--   ফাংশন: chk_is_owner, chk_owner_lock, chk_public_flags, chk_signup,
--           chk_reset_password, chk_set_user_status, chk_auth_log, chk_pw_ok,
--           touch_updated_at, bump_sync
--   Storage: bucket chk-media + chk_media_* নীতি | Realtime: chk_sync
-- ============================================================================

-- ---------------------------------------------------------------------------
-- ১) টেবিলগুলো সত্যিই আছে কি না (null = নেই)
--    প্রত্যাশা: ৮টি সারিতেই টেবিলের নাম দেখা যাবে।
-- ---------------------------------------------------------------------------
select t.tbl as "টেবিল", to_regclass('public.' || t.tbl) is not null as "আছে"
from (values
  ('chk_items'), ('chk_settings'), ('chk_sync'), ('chk_owner_info'),
  ('chk_owner_only'), ('chk_profiles'), ('chk_notices'), ('chk_auth_log')
) as t(tbl)
order by t.tbl;

-- ---------------------------------------------------------------------------
-- ২) প্রতিটি টেবিলের কলাম (মালিক প্যানেল-সংক্রান্ত)
--    “কোড চায়” কলামটি না থাকলে অ্যাপ 42703 পাবে → 02 ফাইল চালান।
-- ---------------------------------------------------------------------------
select table_name as "টেবিল", column_name as "কলাম", data_type as "ধরন",
       is_nullable as "ফাঁকা চলে", column_default as "ডিফল্ট"
from information_schema.columns
where table_schema = 'public'
  and table_name in ('chk_items','chk_settings','chk_sync','chk_owner_info',
                     'chk_owner_only','chk_profiles','chk_notices','chk_auth_log')
order by table_name, ordinal_position;

-- ---------------------------------------------------------------------------
-- ৩) functions — আছে কি, গড়ন (argument names) কী
--    ⚠️ সবচেয়ে জরুরি: chk_signup / chk_reset_password-এর আর্গুমেন্ট-নাম।
--       p_email থাকলে = নতুন (ইমেইল) গড়ন ✔ | p_phone থাকলে = পুরোনো গড়ন → 02 চালান
--    chk_auth_log ফাংশনটি তালিকায় না থাকলে (শুধু টেবিল আছে) → 02 চালান।
-- ---------------------------------------------------------------------------
select p.proname as "ফাংশন",
       array_to_string(p.proargnames, ', ') as "আর্গুমেন্ট-নাম",
       pg_get_function_identity_arguments(p.oid) as "প্রকার",
       p.prosecdef as "security_definer"
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname in ('chk_is_owner','chk_owner_lock','chk_public_flags','chk_signup',
                    'chk_reset_password','chk_set_user_status','chk_auth_log','chk_pw_ok',
                    'touch_updated_at','bump_sync')
order by p.proname;

-- ---------------------------------------------------------------------------
-- ৪) RLS নীতি (কোন টেবিলে কী নীতি আছে)
--    প্রত্যাশা (মালিক প্যানেল): chk_items/chk_settings-এ read + write,
--    chk_sync-এ read, chk_owner_info-এ owner-only, chk_owner_only-এ কিছুই না,
--    chk_profiles-এ read + self_update, chk_notices-এ read + write, chk_auth_log-এ ins + read
-- ---------------------------------------------------------------------------
select tablename as "টেবিল", policyname as "নীতি", cmd as "কাজ",
       array_to_string(roles, ',') as "কে",
       qual as "শর্ত", with_check as "লেখার-শর্ত"
from pg_policies
where schemaname = 'public' and tablename like 'chk\_%'
order by tablename, policyname;

-- ---------------------------------------------------------------------------
-- ৫) Trigger (updated_at + sync rev বাড়ানো)
-- ---------------------------------------------------------------------------
select event_object_table as "টেবিল", trigger_name as "ট্রিগার",
       action_timing as "কখন", event_manipulation as "ঘটনা"
from information_schema.triggers
where trigger_schema = 'public'
order by event_object_table, trigger_name;

-- ---------------------------------------------------------------------------
-- ৬) Index / unique বাধা (on_conflict=id ও order=sort-এর জন্য দরকারি)
--    প্রত্যাশা: chk_items-এ PRIMARY KEY(id) + chk_items_cat_sort_idx;
--    chk_profiles-এ chk_profiles_email_uniq (unique, lower(email))।
-- ---------------------------------------------------------------------------
select tablename as "টেবিল", indexname as "ইনডেক্স", indexdef as "সংজ্ঞা"
from pg_indexes
where schemaname = 'public' and tablename like 'chk\_%'
order by tablename, indexname;

-- ---------------------------------------------------------------------------
-- ৭) RLS চালু আছে কি (rls) এবং জোর করে চালু আছে কি (force_rls)
--    প্রত্যাশা: মালিক-প্যানেলের সব টেবিলে rls = true;
--    chk_auth_log-এ force = true; chk_owner_only-এ rls = true।
-- ---------------------------------------------------------------------------
select c.relname as "টেবিল",
       c.relrowsecurity as "RLS চালু",
       c.relforcerowsecurity as "force RLS",
       (select count(*) from pg_policies p
         where p.schemaname = 'public' and p.tablename = c.relname) as "নীতির সংখ্যা"
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind = 'r' and c.relname like 'chk\_%'
order by c.relname;

-- ---------------------------------------------------------------------------
-- ৮) টেবিল-লেভেল অনুমতি (grant) — anon কী কী করতে পারে
--    প্রত্যাশা: মালিক-প্যানেলের ব্যক্তিগত টেবিলে (chk_profiles, chk_auth_log,
--    chk_owner_info, chk_owner_only) anon-এর সব = false।
--    chk_items/chk_settings/chk_sync/chk_notices-এ anon শুধু SELECT = true।
-- ---------------------------------------------------------------------------
select c.relname as "টেবিল",
       has_table_privilege('anon', c.oid, 'SELECT') as "anon পড়া",
       has_table_privilege('anon', c.oid, 'INSERT') as "anon লেখা",
       has_table_privilege('anon', c.oid, 'UPDATE') as "anon বদল",
       has_table_privilege('anon', c.oid, 'DELETE') as "anon মোছা",
       has_table_privilege('authenticated', c.oid, 'SELECT') as "auth পড়া",
       has_table_privilege('authenticated', c.oid, 'INSERT') as "auth লেখা",
       has_table_privilege('authenticated', c.oid, 'DELETE') as "auth মোছা"
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind = 'r' and c.relname like 'chk\_%'
order by c.relname;

-- ---------------------------------------------------------------------------
-- ৯) Storage — bucket ও তার নীতি (মালিক প্যানেলের মিডিয়া = chk-media)
--    প্রত্যাশা: chk-media public = true, file_size_limit = 52428800 (৫০ MB);
--    chk_media_read/write/update/delete চারটি নীতি।
-- ---------------------------------------------------------------------------
select id as "bucket", public as "পাবলিক", file_size_limit as "সীমা (বাইট)"
from storage.buckets
where id in ('chk-media','chk-diary')
order by id;

select policyname as "নীতি", cmd as "কাজ", array_to_string(roles, ',') as "কে",
       qual as "শর্ত", with_check as "লেখার-শর্ত"
from pg_policies
where schemaname = 'storage' and tablename = 'objects'
order by policyname;

-- ---------------------------------------------------------------------------
-- ১০) Realtime — chk_sync publication-এ আছে কি
--     না থাকলে ইউজার অ্যাপ সঙ্গে সঙ্গে আপডেট পাবে না (শুধু পোলিং ধরা পড়বে)।
-- ---------------------------------------------------------------------------
select pubname as "publication", schemaname as "স্কিমা", tablename as "টেবিল"
from pg_publication_tables
where pubname = 'supabase_realtime'
order by schemaname, tablename;

-- ---------------------------------------------------------------------------
-- ১১) মালিকের পরিচয় (টেবিল বা কলাম না থাকলেও ত্রুটি দেয় না)
--     🔧 সংশোধন (৪): query_to_xml() খালি ফলাফলে (০ সারি) “could not parse XML
--        document” (2200M) দিত। তাই ভেতরের প্রতিটি কোয়েরি এখন এমনভাবে লেখা
--        যে **সর্বদা একটি সারি** ফেরে (scalar subquery + coalesce + limit 1)।
-- ---------------------------------------------------------------------------
with f(lbl, tbl, col, sql) as (values
  ('owner_only_uid', 'chk_owner_only', 'uid',
     'select coalesce((select o.uid::text from public.chk_owner_only o
                       where o.id::text = ''1'' limit 1), ''—'') as v'),
  ('owner_email',    'chk_owner_only', 'uid',
     'select coalesce((select u.email from auth.users u where u.id::text =
                       (select o.uid::text from public.chk_owner_only o
                         where o.id::text = ''1'' limit 1)), ''—'') as v'),
  ('owner_name',     'chk_owner_info', 'name',
     'select coalesce((select name from public.chk_owner_info
                       where id::text = ''1'' limit 1), ''—'') as v'),
  ('owner_phone',    'chk_owner_info', 'phone',
     'select coalesce((select phone from public.chk_owner_info
                       where id::text = ''1'' limit 1), ''—'') as v'),
  ('sync_rev',       'chk_sync',       'rev',
     'select coalesce((select rev::text from public.chk_sync
                       where id::text = ''1'' limit 1), ''—'') as v')
)
select f.lbl as "তথ্য",
       (case when to_regclass('public.' || f.tbl) is not null
              and exists (select 1 from information_schema.columns c
                          where c.table_schema = 'public' and c.table_name = f.tbl
                            and c.column_name = f.col)
             then (xpath('/row/v/text()', query_to_xml(f.sql, false, true, '')))[1]::text
             else null end) as "মান"
from f
order by f.lbl;

-- ---------------------------------------------------------------------------
-- ১২) chk_sync — owner_set / rev আছে কি (টেবিল/কলাম না থাকলেও নিরাপদ)
-- ---------------------------------------------------------------------------
with f(lbl, tbl, col, sql) as (values
  ('chk_sync টেবিল আছে (1/0)',   'chk_sync', 'id',
     'select (to_regclass(''public.chk_sync'') is not null)::text as v'),
  ('owner_set কলাম আছে (1/0)',   'chk_sync', 'id',
     'select (select count(*) from information_schema.columns
              where table_schema = ''public'' and table_name = ''chk_sync''
                and column_name = ''owner_set'')::text as v'),
  ('owner_set মান',              'chk_sync', 'owner_set',
     'select coalesce((select owner_set::text from public.chk_sync
                       where id::text = ''1'' limit 1), ''—'') as v'),
  ('rev মান',                    'chk_sync', 'rev',
     'select coalesce((select rev::text from public.chk_sync
                       where id::text = ''1'' limit 1), ''—'') as v')
)
select f.lbl as "চেক",
       (case when to_regclass('public.' || f.tbl) is not null
              and exists (select 1 from information_schema.columns c
                          where c.table_schema = 'public' and c.table_name = f.tbl
                            and c.column_name = f.col)
             then (xpath('/row/v/text()', query_to_xml(f.sql, false, true, '')))[1]::text
             else null end) as "মান"
from f
order by f.lbl;

-- ---------------------------------------------------------------------------
-- ১৩) সারি সংখ্যা (row count) — টেবিল না থাকলেও চলে (dynamic; ত্রুটি দেয় না)
-- ---------------------------------------------------------------------------
with t(tbl) as (values
  ('chk_items'), ('chk_settings'), ('chk_sync'), ('chk_owner_info'),
  ('chk_owner_only'), ('chk_profiles'), ('chk_notices'), ('chk_auth_log')
)
select t.tbl as "টেবিল",
       (to_regclass('public.' || t.tbl) is not null) as "টেবিল আছে",
       case when to_regclass('public.' || t.tbl) is not null
            then (xpath('/row/c/text()',
                        query_to_xml('select count(*) as c from public.' || t.tbl,
                                     false, true, '')))[1]::text::bigint
            else null end as "সারি সংখ্যা"
from t
order by t.tbl;

-- chk-media-তে কতটি ফাইল (storage.objects সবসময় থাকে — নিরাপদ)
select count(*) as "chk-media ফাইল"
from storage.objects where bucket_id = 'chk-media';

-- ---------------------------------------------------------------------------
-- ১৪) 🔎 অ্যাপের প্রয়োজনীয় কলাম আছে কি না — অনুপস্থিত কলামের সরাসরি তালিকা
--     প্রত্যাশা: “❌ অনুপস্থিত” কলামে সব সারিতে শুধু ‘—’ (কিছুই নেই)।
--     কিছু দেখা গেলে ⇒ 02_OWNER_PANEL_MIGRATION.sql চালান (এটিই সেই ফাঁক পূরণ করে)।
--     (কলাম না থাকলেও এই কোয়েরি চলে — ত্রুটি দেয় না।)
-- ---------------------------------------------------------------------------
with req(tbl, col) as (values
  ('chk_items','id'),('chk_items','cat'),('chk_items','title'),('chk_items','html'),
  ('chk_items','link'),('chk_items','bg'),('chk_items','fg'),('chk_items','images'),
  ('chk_items','pdfs'),('chk_items','videos'),('chk_items','sort'),
  ('chk_items','created_at'),('chk_items','updated_at'),
  ('chk_settings','id'),('chk_settings','hero'),('chk_settings','phone'),
  ('chk_settings','donate'),('chk_settings','skf'),('chk_settings','contacts'),
  ('chk_settings','updated_at'),
  ('chk_sync','id'),('chk_sync','rev'),('chk_sync','owner_set'),('chk_sync','updated_at'),
  ('chk_owner_info','id'),('chk_owner_info','name'),('chk_owner_info','phone'),
  ('chk_owner_info','email'),('chk_owner_info','updated_at'),
  ('chk_owner_only','id'),('chk_owner_only','uid'),
  ('chk_profiles','uid'),('chk_profiles','name'),('chk_profiles','phone'),
  ('chk_profiles','email'),('chk_profiles','status'),('chk_profiles','created_at'),
  ('chk_profiles','updated_at'),('chk_profiles','last_login'),
  ('chk_notices','id'),('chk_notices','title'),('chk_notices','body'),
  ('chk_notices','active'),('chk_notices','created_at'),('chk_notices','updated_at'),
  ('chk_auth_log','id'),('chk_auth_log','uid'),('chk_auth_log','email'),
  ('chk_auth_log','event'),('chk_auth_log','at')
)
select req.tbl                                                              as "টেবিল",
       (to_regclass('public.' || req.tbl) is not null)                       as "টেবিল আছে",
       count(*)                                                              as "দরকারি কলাম",
       count(*) filter (where c.column_name is not null)                      as "আছে",
       coalesce(string_agg(req.col, ', ' order by req.col)
                filter (where c.column_name is null), '—')                   as "❌ অনুপস্থিত"
from req
left join information_schema.columns c
       on c.table_schema = 'public' and c.table_name = req.tbl and c.column_name = req.col
group by req.tbl
order by req.tbl;

-- ---------------------------------------------------------------------------
-- ১৫) অ্যাপের ছয়টি আসল কোয়েরি — “চালানো যাবে কি?” + সারি সংখ্যা
--     (কোনো কলাম/টেবিল অনুপস্থিত থাকলে ভুলের বদলে “চালানো যাবে = false”
--      দেখাবে — তাই এই ধাপও কখনো থামবে না।)
--     “চালানো যাবে = false” মানে ⇒ 02_OWNER_PANEL_MIGRATION.sql চালান।
-- ---------------------------------------------------------------------------
with q(lbl, tbl, need, sql) as (values
  ('ক) chk_items তালিকা (sbPull)',
     'chk_items', 'id,cat,title,html,link,bg,fg,images,pdfs,videos,sort,created_at,updated_at',
     'select count(*) as c from public.chk_items'),
  ('খ) chk_settings সাইট-তথ্য (id=1)',
     'chk_settings', 'id,hero,phone,donate,skf,contacts',
     'select count(*) as c from public.chk_settings where id::text = ''1'''),
  ('গ) chk_sync rev',
     'chk_sync', 'id,rev',
     'select count(*) as c from public.chk_sync where id::text = ''1'''),
  ('ঘ) chk_notices চালু বিজ্ঞপ্তি',
     'chk_notices', 'id,title,body,active,created_at',
     'select count(*) as c from public.chk_notices where active = true'),
  ('ঙ) chk_profiles ব্যবহারকারী তালিকা',
     'chk_profiles', 'uid,name,phone,status,created_at,last_login',
     'select count(*) as c from public.chk_profiles'),
  ('চ) chk_owner_info মালিকের তথ্য',
     'chk_owner_info', 'id,name,phone,email',
     'select count(*) as c from public.chk_owner_info where id::text = ''1''')
)
select q.lbl as "অ্যাপের কোয়েরি",
       (to_regclass('public.' || q.tbl) is not null
        and not exists (
          select 1 from unnest(string_to_array(q.need, ',')) as n(col)
          where not exists (
            select 1 from information_schema.columns c
            where c.table_schema = 'public' and c.table_name = q.tbl
              and c.column_name = btrim(n.col))))                       as "চালানো যাবে",
       case when to_regclass('public.' || q.tbl) is not null
             and not exists (
               select 1 from unnest(string_to_array(q.need, ',')) as n(col)
               where not exists (
                 select 1 from information_schema.columns c
                 where c.table_schema = 'public' and c.table_name = q.tbl
                   and c.column_name = btrim(n.col)))
            then (xpath('/row/c/text()', query_to_xml(q.sql, false, true, '')))[1]::text::bigint
            else null end                                              as "সারি সংখ্যা"
from q
order by q.lbl;

-- ============================================================================
--  ফলাফল দেখে সিদ্ধান্ত:
--   ① §১৪-এ “❌ অনুপস্থিত” সব সারিতে ‘—’ + §১৫-এ সব “চালানো যাবে = true”
--      + §৪/§৭/§৯/§১০ ঠিক → 02/03 চালানোর দরকার নেই।
--   ② §১৪-এ অনুপস্থিত কলাম, বা §১৫-এ কোথাও “চালানো যাবে = false”, বা §৩-এ
--      chk_signup-এ p_phone, বা chk_auth_log ফাংশন নেই
--      → 02_OWNER_PANEL_MIGRATION.sql চালান।
--   ③ অনুমতি (grant) / storage / realtime বাদ পড়া → 03_SECURITY_RLS_STORAGE.sql চালান।
--  ⚠️ এই ফাইল আপনার ডেটা কিছুই বদলায় না — নিরাপদে বারবার চালানো যায়।
-- ============================================================================

