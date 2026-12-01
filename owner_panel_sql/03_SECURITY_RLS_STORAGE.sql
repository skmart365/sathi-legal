-- ============================================================================
--  ০৩) SECURITY / RLS / STORAGE — মালিক প্যানেলের অনুমতি ও স্টোরেজ-নীতি
--  চিকিৎসা / সাথী অ্যাপ | ফাইল: docs/owner_panel_sql/03_SECURITY_RLS_STORAGE.sql
-- ----------------------------------------------------------------------------
--  ✅ এই ফাইল কী করে (সবই idempotent — বারবার চালানো নিরাপদ):
--     • RLS চালু রাখা ও নীতিগুলো (policy) বসানো — “সবাই পড়বে, লিখবে শুধু মালিক”
--     • anon-এর অনুমতি সীমিত করা (পাবলিক টেবিলে শুধু SELECT)
--     • Storage bucket `chk-media` ও তার ৪টি নীতি
--     • Realtime-এ `chk_sync` যোগ করা (guarded)
--     • মালিক-প্যানেলের বাইরের ব্যক্তিগত টেবিলে anon-এর অধিকার বন্ধ (guarded)
--  🚫 নেই: DROP TABLE, TRUNCATE, ডেটা মোছা, ধরন বদলানো, কোনো সারির মান বদলানো।
--     `drop policy if exists` + `create policy` শুধু নীতি পুনঃলিখে — ডেটার কিছুই
--     যায় না (এটিই Supabase-এর প্রচলিত নিরাপদ প্যাটার্ন, বিদ্যমান ফাইলগুলোতেও আছে)।
--  🔒 RLS সবসময় চালু থাকে; কোনো টেবিলে নীতি নেই মানে “কেউ কিছু করতে পারবে না”
--     — অর্থাৎ চূড়ান্ত অবস্থা লুকানো/নিরাপদ, খোলা নয়।
--  ⚠️ চালানোর ক্রম: 02 → 03 (একই সেশনে; 02-এর §৮-খ দেখুন)।
-- ============================================================================

-- ---------------------------------------------------------------------------
--  ১) RLS চালু (নিশ্চিত করা) — chk_auth_log-এ force (মালিক-ফাংশনেও যেন নীতি মানে)
-- ---------------------------------------------------------------------------
alter table public.chk_settings   enable row level security;
alter table public.chk_items      enable row level security;
alter table public.chk_sync       enable row level security;
alter table public.chk_owner_info enable row level security;
alter table public.chk_owner_only enable row level security;   -- কোনো নীতি নেই ⇒ সম্পূর্ণ বন্ধ
alter table public.chk_profiles   enable row level security;
alter table public.chk_notices    enable row level security;
alter table public.chk_auth_log   enable row level security;
alter table public.chk_auth_log   force  row level security;

-- ---------------------------------------------------------------------------
--  ২) নীতি: সাইট-তথ্য (chk_settings) — সবার পড়া, মালিকের লেখা
-- ---------------------------------------------------------------------------
drop policy if exists chk_settings_read on public.chk_settings;
create policy chk_settings_read on public.chk_settings for select to anon, authenticated
  using (true);

drop policy if exists chk_settings_write on public.chk_settings;
create policy chk_settings_write on public.chk_settings for all to authenticated
  using (public.chk_is_owner()) with check (public.chk_is_owner());

-- ---------------------------------------------------------------------------
--  ৩) নীতি: কনটেন্ট/বাটন/প্রোডাক্ট (chk_items) — সবার পড়া, মালিকের লেখা+মোছা
--     (দুটি permissive নীতি OR হয় ⇒ non-owner শুধু পড়তে পারে)
-- ---------------------------------------------------------------------------
drop policy if exists chk_items_read on public.chk_items;
create policy chk_items_read on public.chk_items for select to anon, authenticated
  using (true);

drop policy if exists chk_items_write on public.chk_items;
create policy chk_items_write on public.chk_items for all to authenticated
  using (public.chk_is_owner()) with check (public.chk_is_owner());

-- ---------------------------------------------------------------------------
--  ৪) নীতি: লাইভ-সিঙ্ক পতাকা (chk_sync) — সবার পড়া, সরাসরি লেখা কেউ নয়
--     (লেখে security-definer ফাংশন chk_owner_lock ও ট্রিগার bump_sync)
-- ---------------------------------------------------------------------------
drop policy if exists chk_sync_read on public.chk_sync;
create policy chk_sync_read on public.chk_sync for select to anon, authenticated
  using (true);

-- ---------------------------------------------------------------------------
--  ৫) নীতি: মালিকের ব্যক্তিগত তথ্য (chk_owner_info) — শুধু মালিক
-- ---------------------------------------------------------------------------
drop policy if exists chk_owner_info_owner on public.chk_owner_info;
create policy chk_owner_info_owner on public.chk_owner_info for all to authenticated
  using (public.chk_is_owner()) with check (public.chk_is_owner());
-- chk_owner_only: কোনো নীতি নেই ⇒ মালিক-চেনা ফাংশন ছাড়া কেউ পড়তেও পারবে না

-- ---------------------------------------------------------------------------
--  ৬) নীতি: ব্যবহারকারী প্রোফাইল (chk_profiles)
--     • ইউজার নিজের সারি পড়ে; মালিক সব পড়ে (👥 ব্যবহারকারী ট্যাব)
--     • ইউজার শুধু নিজের নাম ও শেষ-লগইন আপডেট করে (status নয়!)
--     • status বদলায় শুধু chk_set_user_status() RPC (security definer + মালিক-চেক)
-- ---------------------------------------------------------------------------
drop policy if exists chk_profiles_read on public.chk_profiles;
create policy chk_profiles_read on public.chk_profiles for select to authenticated
  using (uid = auth.uid() or public.chk_is_owner());

drop policy if exists chk_profiles_self_update on public.chk_profiles;
create policy chk_profiles_self_update on public.chk_profiles for update to authenticated
  using (uid = auth.uid()) with check (uid = auth.uid());

-- ---------------------------------------------------------------------------
--  ৭) নীতি: বিজ্ঞপ্তি (chk_notices) — চালু নোটিশ সবার পড়া, মালিকের সব
-- ---------------------------------------------------------------------------
drop policy if exists chk_notices_read on public.chk_notices;
create policy chk_notices_read on public.chk_notices for select to anon, authenticated
  using (active or public.chk_is_owner());

drop policy if exists chk_notices_write on public.chk_notices;
create policy chk_notices_write on public.chk_notices for all to authenticated
  using (public.chk_is_owner()) with check (public.chk_is_owner());

-- ---------------------------------------------------------------------------
--  ৮) নীতি: লগইন অডিট (chk_auth_log) — ইউজার নিজের ইভেন্ট লেখে/পড়ে; মালিক পড়ে
--     event-এর তালিকা সীমিত (ইচ্ছামতো লেখা যাবে না)
-- ---------------------------------------------------------------------------
drop policy if exists chk_auth_log_ins on public.chk_auth_log;
create policy chk_auth_log_ins on public.chk_auth_log for insert to authenticated
  with check (uid = auth.uid() and event in ('login','logout','pw_change','otp_reset'));

drop policy if exists chk_auth_log_read on public.chk_auth_log;
create policy chk_auth_log_read on public.chk_auth_log for select to authenticated
  using (uid = auth.uid() or public.chk_is_owner());

-- ---------------------------------------------------------------------------
--  ৯) টেবিল-লেভেল অনুমতি (grant/revoke)
--     anon: পাবলিক টেবিলে শুধু পড়া | ব্যক্তিগত টেবিলে কিছুই নয়
--     authenticated: অ্যাপের দরকারমতো (নীতিগুলোই শেষ কথা)
-- ---------------------------------------------------------------------------
grant usage on schema public to anon, authenticated;

-- পাবলিক-পাঠ্য (মালিক প্যানেলের কনটেন্ট ও সাইট-তথ্য)
grant select on public.chk_items, public.chk_settings, public.chk_sync, public.chk_notices
  to anon, authenticated;
revoke insert, update, delete, truncate, references, trigger
  on public.chk_items, public.chk_settings, public.chk_sync, public.chk_notices from anon;

-- মালিকের কনটেন্ট/সেটিংস লেখা (RLS আবারও মালিকানা যাচাই করে)
grant select, insert, update, delete
  on public.chk_items, public.chk_settings, public.chk_owner_info to authenticated;

-- ব্যবহারকারী প্রোফাইল: পড়া + শুধু name/last_login আপডেট (status নয়)
grant select on public.chk_profiles to authenticated;
grant update (name, last_login) on public.chk_profiles to authenticated;
revoke insert, delete, truncate, references, trigger on public.chk_profiles
  from anon, authenticated;

-- বিজ্ঞপ্তি
grant select on public.chk_notices to anon, authenticated;
grant insert, update, delete on public.chk_notices to authenticated;

-- অডিট লগ
grant select, insert on public.chk_auth_log to authenticated;
grant usage, select on sequence public.chk_auth_log_id_seq to authenticated;
revoke all on public.chk_auth_log from anon;

-- ব্যক্তিগত টেবিল: anon-এর সব অধিকার প্রত্যাহার
revoke all on public.chk_owner_info from anon;
revoke all on public.chk_owner_only from anon, authenticated;

-- ---------------------------------------------------------------------------
--  ১০) Storage — মালিকের মিডিয়া bucket (chk-media)
--      পড়া: সবার (public URL — অ্যাপ ছবি/PDF/ভিডিও সরাসরি দেখায়)
--      লেখা/বদল/মোছা: শুধু মালিক (chk_is_owner())
--      পথ: items/<মালিকের uid>-<ফাইলের নাম>  (কোড: sbUpload)
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit)
values ('chk-media', 'chk-media', true, 52428800)
on conflict (id) do update set public = true, file_size_limit = 52428800;

drop policy if exists chk_media_read on storage.objects;
create policy chk_media_read on storage.objects for select to anon, authenticated
  using (bucket_id = 'chk-media');

drop policy if exists chk_media_write on storage.objects;
create policy chk_media_write on storage.objects for insert to authenticated
  with check (bucket_id = 'chk-media' and public.chk_is_owner());

drop policy if exists chk_media_update on storage.objects;
create policy chk_media_update on storage.objects for update to authenticated
  using (bucket_id = 'chk-media' and public.chk_is_owner())
  with check (bucket_id = 'chk-media' and public.chk_is_owner());

drop policy if exists chk_media_delete on storage.objects;
create policy chk_media_delete on storage.objects for delete to authenticated
  using (bucket_id = 'chk-media' and public.chk_is_owner());

-- ---------------------------------------------------------------------------
--  ১১) Realtime — chk_sync টেবিল publication-এ থাকলে মালিক কিছু বদলালেই
--       ইউজার অ্যাপ সঙ্গে সঙ্গে আপডেট পায় (নাহলে ১২ সেকেন্ডের পোলিং ধরে)
-- ---------------------------------------------------------------------------
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (
       select 1 from pg_publication_tables
       where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'chk_sync'
     ) then
    alter publication supabase_realtime add table public.chk_sync;
    raise notice '✔ chk_sync Realtime publication-এ যোগ করা হলো';
  else
    raise notice '― chk_sync ইতিমধ্যেই Realtime-এ আছে (বা publication নেই)';
  end if;
end $$;

-- ---------------------------------------------------------------------------
--  ১২) মালিক প্যানেলের বাইরের ব্যক্তিগত টেবিল (ডাইরি/কন্টাক্ট/হিসাব) — anon বন্ধ
--      নিরাপদ নীতি: যেসব টেবিলে ইতিমধ্যেই RLS নীতি আছে, সেগুলোতে RLS চালু
--      রাখা হয়; যেগুলোতে নীতি নেই, সেগুলোকে ছোঁয়া হয় না (নাহলে অ্যাপ আটকে যেত)।
--      কোনো নীতি/ডেটা বদলানো বা মোছা হয় না।
-- ---------------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array[
    'chk_diary','chk_diary_lock','chk_contacts','chk_contacts_lock',
    'chk_acc_settings','chk_acc_parties','chk_acc_products','chk_acc_accounts',
    'chk_acc_categories','chk_acc_invoices','chk_acc_invoice_items','chk_acc_txns',
    'chk_acc_moves','chk_acc_audit','chk_acc_lock'
  ] loop
    if to_regclass('public.' || t) is not null then
      execute format('revoke all on public.%I from anon', t);
      if exists (select 1 from pg_policies where schemaname = 'public' and tablename = t) then
        execute format('alter table public.%I enable row level security', t);
      else
        raise notice '― % : RLS নীতি নেই, তাই ছোঁয়া হলো না (নিজস্ব SQL ফাইল চালান)', t;
      end if;
    end if;
  end loop;
end $$;

notify pgrst, 'reload schema';

-- ---------------------------------------------------------------------------
--  ১৩) চূড়ান্ত যাচাই — চালানোর পরেই ফলাফল দেখুন
-- ---------------------------------------------------------------------------
-- ক) মালিক প্যানেলের সব নীতি (প্রত্যাশা: নিচের ১২টি নাম দেখা যাবে)
select tablename as "টেবিল", policyname as "নীতি", cmd as "কাজ",
       array_to_string(roles, ',') as "কে"
from pg_policies
where schemaname = 'public'
  and policyname in ('chk_items_read','chk_items_write','chk_settings_read','chk_settings_write',
                     'chk_sync_read','chk_owner_info_owner','chk_profiles_read','chk_profiles_self_update',
                     'chk_notices_read','chk_notices_write','chk_auth_log_ins','chk_auth_log_read')
order by tablename, policyname;

-- খ) anon আসলে কী করতে পারে (প্রত্যাশা: ব্যক্তিগত টেবিলে সব false)
select c.relname as "টেবিল",
       c.relrowsecurity as "RLS চালু",
       has_table_privilege('anon', c.oid, 'SELECT') as "anon পড়া",
       has_table_privilege('anon', c.oid, 'INSERT') as "anon লেখা",
       has_table_privilege('anon', c.oid, 'UPDATE') as "anon বদল",
       has_table_privilege('anon', c.oid, 'DELETE') as "anon মোছা"
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind = 'r'
  and c.relname in ('chk_items','chk_settings','chk_sync','chk_owner_info','chk_owner_only',
                    'chk_profiles','chk_notices','chk_auth_log')
order by c.relname;

-- গ) Storage bucket ও নীতি
select id as "bucket", public as "পাবলিক", file_size_limit as "সীমা (বাইট)"
from storage.buckets where id = 'chk-media';

select policyname as "স্টোরেজ নীতি", cmd as "কাজ",
       array_to_string(roles, ',') as "কে", with_check as "লেখার-শর্ত"
from pg_policies
where schemaname = 'storage' and tablename = 'objects'
  and policyname in ('chk_media_read','chk_media_write','chk_media_update','chk_media_delete')
order by policyname;

-- ঘ) Realtime
select tablename as "Realtime টেবিল" from pg_publication_tables
where pubname = 'supabase_realtime' and schemaname = 'public' order by tablename;

-- ============================================================================
--  ফলাফল ব্যাখ্যা:
--   • (ক)-তে ১২টি সারি এল ⇒ মালিক-প্যানেলের সব নীতি বসে গেছে।
--   • (খ)-তে chk_profiles / chk_owner_info / chk_owner_only / chk_auth_log-এ
--     anon-এর সব = false ⇒ সাধারণ ব্যবহারকারী মালিকের অনুমতি নিতে পারবে না।
--   • (গ)-তে ৪টি storage নীতি + chk-media (public=true, 52428800)।
--   • (ঘ)-তে chk_sync দেখা গেলে মালিকের বদল সঙ্গে সঙ্গে ইউজারদের কাছে যাবে।
--  ⚠️ কোনো ধাপে “must be owner of relation objects” এলে:
--     SQL Editor-এ `set role supabase_storage_admin;` লিখে Run করুন, তারপর
--     storage (ধাপ ১০) অংশটুকু চালান, শেষে `reset role;` (README-তেও এটিই লেখা)।
-- ============================================================================
