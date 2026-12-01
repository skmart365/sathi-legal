# চিকিৎসা / সাথী — মালিক প্যানেল অডিট রিপোর্ট

> এই রিপোর্ট **শুধু কোড পড়ে** তৈরি (কোনো Supabase কানেকশন, কোনো SQL রান করা হয়নি)।
> অডিটের মূল ফাইল: `app/src/main/assets/chikitsa.html` (শিপ্ড অ্যাপ; Android asset),
> `app/src/main/assets/acc-engine.js`, এবং `supabase/*.sql` (বিদ্যমান ডেটাবেস-সংজ্ঞা হিসাবে ব্যবহৃত)।
> `verify/*` ফোল্ডারের ফাইলগুলো হলো টেস্ট/প্রোব আর্টিফ্যাক্ট (APK-তে যায় না) — সেগুলো অডিটে শুধু
> ক্রস-চেকের জন্য দেখা হয়েছে।
>
> অডিট করা হয়নি / নিশ্চিত নয় এমন কিছু থাকলে তা **§৮ “নিশ্চিত নয়”** তালিকায় আলাদা করে বলা আছে —
> অনুমানকে সত্য হিসাবে দেখানো হয়নি।

---

## ১) মালিক প্যানেলের প্রবেশ ও সেশন (Auth — পরিবর্তন করা হয়নি, শুধু বর্ণনা)

| ধাপ | কোড | ক্লাউডে কী হয় |
|---|---|---|
| গোপন প্রবেশ | হোম পেজে “সাথী” লেখায় টানা ৫ ট্যাপ (`tap5`, `ownerGate`) | কিছুই নয় (শুধু সেশন-মেমোরি) |
| লগইন | `doLogin` → `sbLogin` → `POST /auth/v1/token?grant_type=password` | Supabase Auth (email + bcrypt) |
| অনুমতি যাচাই | `ownerState()` → `rpc('chk_is_owner')` | `chk_owner_only` টেবিল |
| প্রথম লগইন লক | `rpc('chk_owner_lock')` | `chk_sync.owner_set = true` |
| মালিকের পরিচয় | `pullOwner()` / `pushOwner()` | `chk_owner_info` (id=1) |
| সেশন | টোকেন `sessionStorage` + IndexedDB (`idbJwt`); ৩০ মিনিট নিষ্ক্রিয় থাকলে অটো-লগআউট (`touch`, `tickSes`) | 401 হলে `sbRefresh()` দিয়ে টোকেন রিফ্রেশ |
| ব্রুট-ফোর্স রোধ | ৫ ভুল → ১৫ মিনিট লক (`failTry`, IndexedDB-তে সংরক্ষিত) | সার্ভারে অতিরিক্ত রেট-লিমিট (Dashboard সেটিং) |
| লগআউট | `doLogout` → `POST /auth/v1/logout` | — |

**নিরাপত্তার সিদ্ধান্ত:** অ্যাপ কোথাও `service_role` / secret key ব্যবহার করে না; শুধু publishable
key + মালিকের Auth টোকেন। মালিক-অনুমতি **ক্লায়েন্ট থেকে পাঠানো কোনো মানের উপর নির্ভর করে না** —
প্রতিটি লেখা (`chk_items`, `chk_settings`, `chk_owner_info`) `chk_is_owner()` RPC/RLS দিয়ে
সার্ভারে যাচাই হয়।

---

## ২) মেনু / ট্যাব ভিত্তিক ফিচার ↔ ডেটাবেস ম্যাপ (কোড-সত্য)

মালিক প্যানেলের ট্যাব (`TABS`, chikitsa.html:1058):
`dash, content, users, notice, settings, sec, pub`

### ২.১ 📊 ড্যাশবোর্ড (`tabDash`)
- `stats()` — `db.items` (লোকাল ক্যাশ, `chk_items` থেকে নামানো) থেকে ছবি/PDF/ভিডিও/সাইজ গোনে।
- `syncInfo()` — `chk_sync.rev` (ক্লাউড সিঙ্ক-সংস্করণ)।
- `logHtml()` — মালিকের অডিট লগ **লোকাল** (`SS.log`, sessionStorage/IndexedDB) — কোনো টেবিল নেই।
- **DB writes: নেই।** Reads: `chk_items` (pull), `chk_sync.rev`।

### ২.২ 🗂 কনটেন্ট (`tabContent`, `renderOwnerList`, `dupItem`, `delItem`, `viewManage`, `moveItem`, `viewEdit`, `saveItem`)
- পড়া: `GET /rest/v1/chk_items?select=id,cat,title,html,link,bg,fg,images,pdfs,videos,sort&order=sort.asc,created_at.asc,id.asc&limit=500&offset=…` (পাতা-পাতা) — `sbPull()`
- লেখা/আপডেট: `POST /rest/v1/chk_items?on_conflict=id` + `Prefer: resolution=merge-duplicates,return=minimal` — `sbPush()`
  → **`id` কে PRIMARY KEY/UNIQUE হতে হবে** (`on_conflict=id`), নাহলে upsert ব্যর্থ হবে।
- মুছুন: `DELETE /rest/v1/chk_items?id=in.(…)` (লোকাল তালিকা থেকে বাদ পড়া সারিগুলো) — অর্থাৎ
  ক্লাউড **full reconcile** করে: যা বদলেছে upsert, যা নেই delete।
- ক্যাটাগরি: `chk_items.cat` (text)। **ক্যাটাগরি টেবিল ডেটাবেসে নেই** — কোডে হার্ডকোড
  `const CATS=[…]` (chikitsa.html:441-448): `kabiraji, allopathy, homeopathy, unani, emergency, govt`
  (+ রঙ `c:'c1'…'c6'`)। সাবক্যাটাগরি ধারণাটি কোডে নেই ⇒ SQL বানানো হয়নি।
- ছবি/PDF/ভিডিও: `chk_items.images/pdfs/videos` (jsonb অ্যারে, `[{url|link|name}]`)।
- বাটনের “গোপন লিংক”: `chk_items.link`।
- `sort` — ইউজারদের দেখার ক্রম (`moveItem` ও `rowOf(it,n)` সেট করে)।
- মিডিয়া ফাইল: Storage bucket **`chk-media`**, path = `items/<jwt.uid>-<safeName>` (`sbUpload`);
  ডিলিট = `DELETE /storage/v1/object/chk-media` body `{prefixes:[…]}` (`sbDeleteMedia`)।
- এডিটরের ইনলাইন ছবি: `inlineToCloud()` data: URL → `chk-media`-তে আপলোড করে `chk_items.html`-এ শুধু URL রাখে।

### ২.৩ 👥 ব্যবহারকারী (`tabUsers`, `loadUsers`, `setUserStatus`)
- পড়া: `GET /rest/v1/chk_profiles?select=uid,name,phone,status,created_at,last_login&order=created_at.desc&limit=500`
- ব্লক/স্থগিত/চালু: `rpc('chk_set_user_status', {p_uid, p_status})` → `chk_profiles.status`
  (`active|blocked|suspended`)। সার্ভারেই `chk_is_owner()` চেক হয় — ক্লায়েন্টের `uid` অন্ধভাবে বিশ্বাস করা হয় না।
- **রোল/অ্যাডমিন টেবিল নেই** — শুধু এক-স্তরের মালিক (`chk_owner_only`) + `status`।

### ২.৪ 📢 নোটিশ (`tabNotice`, `loadNoticeMgr`, `addNotice`, `toggleNotice`, `delNotice`)
- পড়া: `GET /rest/v1/chk_notices?select=id,title,body,active,created_at&order=created_at.desc&limit=100`
- প্রকাশ: `POST /rest/v1/chk_notices` body `{title,body,active:true}` (id/dates = DB default)
- বন্ধ/চালু: `PATCH /rest/v1/chk_notices?id=eq.<id>` body `{active:bool}`
- মুছুন: `DELETE /rest/v1/chk_notices?id=eq.<id>`
- ইউজার-সাইড: `chk_notices?select=id,title,body,created_at&active=eq.true&order=created_at.desc&limit=50`
  (লগইনের পর নোটিফিকেশন স্ক্রিন) → চালু নোটিশ **সবার পড়ার** অনুমতি দরকার।

### ২.৫ ⚙️ সেটিংস (`tabSettings`, `saveSet`, `saveOwn`, `saveLinks`, `cleanContacts`)
- পড়া: `GET /rest/v1/chk_settings?select=hero,phone,donate,skf,contacts&id=eq.1`
- লেখা: `POST /rest/v1/chk_settings?on_conflict=id` body `{id:1, hero, phone, donate, skf, contacts}` (+merge-duplicates)
- `contacts` = jsonb; কোড থেকে নিশ্চিত কী-গুলো:
  `wa, msg, imo, tg, mail, fb` (যোগাযোগ মাধ্যম), `list:[{name,address,phone}]` (মালিকের নাম্বার-বুক),
  `links:{home,diary,contact,acc,donate,skf,cat_<catId>}` (বাটনের গোপন লিংক)।
  ⇒ **নতুন কোনো টেবিল/কলাম লাগে না; jsonb-এর ভেতরেই থাকে।**

### ২.৬ 🔐 নিরাপত্তা (`tabSec`, `changeInfo`, `revokeTrust`)
- মালিকের নাম/ফোন: `chk_owner_info` (id=1) — `pullOwner` / `pushOwner` (on_conflict=id)।
- পাসওয়ার্ড বদল: `sbLogin(বর্তমান)` → `PUT /auth/v1/user {password}` (Supabase Auth; আমরা নিজে কোনো টেবিল ছুঁই না)।
- `chk_is_owner()` — টোকেন বৈধতা ও মালিকানা।
- ডিভাইস-বিশ্বস্ততা প্রত্যাহার = লোকাল (IndexedDB), DB-তে কিছু নয়।

### ২.৭ 📦 ব্যাকআপ ও প্রকাশ (`tabPub`, `syncNow`, `exportDB`, `importDB`)
- `syncNow()`: `uploadAll()` (মিডিয়া → Storage) + `sbPush()` (chk_items+chk_settings reconcile)।
- `exportDB()`: **লোকাল JSON ফাইল ডাউনলোড** (settings + items) — DB-তে কিছু লেখে না।
- `importDB()`: লোকাল JSON পড়ে `db.items/settings` প্রতিস্থাপন → `save()` → `sbPush()` + অপ্রয়োজনীয় মিডিয়া Storage থেকে মুছে দেয়।

### ২.৮ মালিক নিবন্ধন (`viewSetup`, `doSetup`)
- প্রথম লগইনের পর নাম+মোবাইল চাই → `chk_owner_info` upsert (id=1)।

### ২.৯ মালিক লগইন লুকানো (`chk_public_flags`, `chk_sync.owner_set`)
- বুটে: `rpc('chk_public_flags', {}, anon=true)` → `{owner_set}`; ব্যর্থ হলে
  `GET /rest/v1/chk_sync?select=owner_set&id=eq.1` (fallback)।
- ⇒ `chk_sync`-এ **`owner_set boolean` কলাম** থাকা বাধ্যতামূলক (পুরোনো DB-তে না থাকলে 42703)।

---

## ৩) ক্লাউড-লেয়ার (কোড থেকে যেভাবে কাজ করে)

- `sbf()` — সব কলে `apikey: <publishable>`; `Authorization: Bearer <টোকেন বা anon key>`; `401` পেলে
  একবার `sbRefresh()` করে রিট্রাই।
- `sbPull()` — `chk_items` (পাতা-পাতা), `chk_settings`, `chk_sync.rev`; ফলে যায় `db.items` (ক্যাশ)।
- `sbPush()` — শুধু বদলানো/নতুন সারি upsert, ক্লাউডে থাকা কিন্তু লোকালে না থাকা সারি DELETE।
- Realtime — `WebSocket /realtime/v1/websocket` topic `realtime:public:chk_sync` (event UPDATE) +
  প্রতি ১২ সেকেন্ডে `checkRev()` (তাই rev বদলালেই ইউজার অ্যাপ আপডেট হয়) +
  `cloudSig()` = `chk_items?select=updated_at&order=updated_at.desc&limit=1` + `Prefer: count=exact`
  (সারির সংখ্যা ও সর্বশেষ `updated_at`)।
- Storage — `chk-media` (public read), path `items/<uid>-<name>`, `x-upsert: true`।
- `cloudSig`-এর `count=exact` ও `updated_at` দরকার ⇒ `chk_items.created_at/updated_at` কলাম এবং
  `updated_at`-এ `touch_updated_at` ট্রিগার থাকা জরুরি।

---

## ৪) ডেটাবেস অবজেক্ট ইনভেন্টরি (শুধু কোডে সত্যিই ব্যবহৃত/প্রয়োজনীয়)

### ৪.১ টেবিল ও কলাম (মালিক প্যানেল-কেন্দ্রিক)

| টেবিল | কলাম (কোড যেগুলো পড়ে/লেখে) | প্রয়োজনীয় শর্ত |
|---|---|---|
| `chk_items` | `id, cat, title, html, link, bg, fg, images, pdfs, videos, sort, created_at, updated_at` | `id` PK/UNIQUE (upsert), `created_at/updated_at` (sigma), `cat+sort` ইনডেক্স |
| `chk_settings` | `id=1, hero, phone, donate, skf, contacts, updated_at` | `id` PK (on_conflict=id) |
| `chk_sync` | `id=1, rev, owner_set, updated_at` | `id` PK; `owner_set boolean not null default false` |
| `chk_owner_info` | `id=1, name, phone, email, updated_at` | `id` PK; **RLS: শুধু মালিক** |
| `chk_owner_only` | `id=1, uid` | **কোনো policy নেই** (কেউ পড়তে/লিখতে পারে না) |
| `chk_profiles` | `uid, name, phone, email, status, created_at, updated_at, last_login` | `uid` PK; `status in (active/blocked/suspended)`; RLS নিজের সারি + মালিক পড়তে পারে |
| `chk_notices` | `id, title, body, active, created_at, updated_at` | `id` PK uuid; চালু নোটিশ সবার পড়া |
| `chk_auth_log` | `id, uid, email, event, at` | force RLS; নিজের সারি insert/select + মালিক পড়তে পারে |

### ৪.২ Database Functions (কোড যেগুলো ডাকে)

| ফাংশন | কোথায় দরকার | কোডে কল |
|---|---|---|
| `chk_is_owner()` | সব মালিক-অনুমতি | `rpc('chk_is_owner')` |
| `chk_owner_lock()` | প্রথম লগইনে `owner_set=true` | `rpc('chk_owner_lock')` |
| `chk_public_flags()` | লগইনের আগেই `owner_set` জানা | `rpc('chk_public_flags',{},anon)` |
| `chk_signup(p_name,p_email,p_password)` | নতুন ইউজার অ্যাকাউন্ট (ইমেইল-ভিত্তিক) | `rpc('chk_signup',{p_name,p_email,p_password})` |
| `chk_reset_password(p_email,p_password)` | OTP-রিকভারির পর পাসওয়ার্ড | `rpc('chk_reset_password',{p_email,p_password})` |
| `chk_set_user_status(p_uid,p_status)` | ব্যবহারকারী ব্লক/আনব্লক | `rpc('chk_set_user_status',{p_uid,p_status})` |
| `chk_auth_log(p_event,p_email)` | লগইন অডিট ট্রেইল | `rpc('chk_auth_log',{...})` |
| `chk_pw_ok(text)` | পাসওয়ার্ড নীতি (signup/reset ভেতরে) | সরাসরি কল হয় না, ফাংশনের ভেতরে |
| `touch_updated_at()` | `updated_at` স্বয়ংক্রিয় | ট্রিগার |
| `bump_sync()` | প্রতিটি কনটেন্ট পরিবর্তনে `rev+1` → রিয়েলটাইম | ট্রিগার |

### ৪.৩ Trigger / Index / Storage / Realtime

- Trigger: `chk_items_updated`, `chk_settings_updated` (`touch_updated_at`),
  `chk_items_sync`, `chk_settings_sync` (`bump_sync`), `chk_profiles_updated`, `chk_notices_updated`।
- Index: `chk_items(cat,sort)`, `chk_profiles(status)`, `chk_profiles(created_at desc)`,
  `chk_profiles(lower(email)) unique where email is not null`, `chk_notices(active, created_at desc)`,
  `chk_auth_log(at desc)`।
- Storage bucket: `chk-media` (public = true, ৫০ MB) + `chk_media_read/write/update/delete` policy।
- Realtime: publication `supabase_realtime`-এ `chk_sync` টেবিল।

---

## ৫) নিরাপত্তা / RLS বিশ্লেষণ (কোড কী চায় ↔ কোন নীতি দরকার)

| টেবিল | কোডের আসল চাহিদা | দরকারি RLS নীতি |
|---|---|---|
| `chk_items` | anon+authenticated পড়ে (হোম পেজ); মালিক লেখে/মোছে; non-owner কখনো লিখবে না | `select to anon, authenticated using(true)` + `for all to authenticated using chk_is_owner() with check chk_is_owner()` (দুটো permissive নীতি OR হয়, তাই non-owner-ও পড়তে পারে) |
| `chk_settings` | সবার পড়া (phone/donate/links ইউজার দেখে); শুধু মালিক লেখে | একই প্যাটার্ন |
| `chk_sync` | সবার পড়া (`rev`, `owner_set`) — কেউ সরাসরি লিখে না (লেখে definer ফাংশন/ট্রিগার) | শুধু `select` নীতি |
| `chk_owner_info` | **শুধু মালিক** পড়ে/লেখে | `for all to authenticated using chk_is_owner()` |
| `chk_owner_only` | কেউ পড়তে/লিখতে পারবে না (শুধু definer `chk_is_owner()` দেখে) | **কোনো policy নেই** |
| `chk_profiles` | ইউজার নিজের সারি পড়ে + শুধু `last_login` PATCH করে; মালিক সব পড়ে; status বদলায় শুধু RPC (`chk_set_user_status`) | `select: uid=auth.uid() or chk_is_owner()`; `update: uid=auth.uid()`; **column-grant শুধু `name,last_login`** |
| `chk_notices` | চালু নোটিশ সবার পড়া; মালিক সব + লিখে | `select to anon,authenticated using (active or chk_is_owner())`; `for all to authenticated using chk_is_owner()` |
| `chk_auth_log` | ইউজার নিজের লগইন-ইভেন্ট লেখে (RPC, security invoker), নিজের সারি পড়ে; মালিক সব পড়ে | `insert: uid=auth.uid() and event in (…)`; `select: uid=auth.uid() or chk_is_owner()`; + `force row level security` |
| `storage.objects` (`chk-media`) | সবাই পড়ে (public URL); শুধু মালিক insert/update/delete | ৪টি নীতি, write-এ `chk_is_owner()` |

**নিরাপত্তা-পর্যালোচনার সারকথা (কোড পড়ে যাচাই করা):**
- ক্লায়েন্ট থেকে আসা `role`, `owner_id`, `uid` কোনো লেখায় **অন্ধভাবে বিশ্বাস করা হয় না** —
  status বদল, মালিক-অনুমতি, owner flags সবই `security definer` + `chk_is_owner()` দিয়ে সার্ভারে যাচাই।
- `chk_public_flags()` শুধু একটি boolean (`owner_set`) ফেরত দেয় — SECURITY DEFINER হলেও ফাঁস কিছু নেই।
- `service_role`/secret key কোডে বা ডকে কোথাও নেই (শুধু `sb_publishable_…`)।
- `chk_owner_only`-এ কোনো policy নেই ⇒ anon/authenticated কেউই সারি পড়তে পারবে না।
- `chk_items` DELETE মালিক-নীতির আওতায় ⇒ সাধারণ কেউ কনটেন্ট মুছতে পারবে না।

---

## ৬) তালিকায় ছিল, কিন্তু কোডে **নেই** — তাই SQL বানানো হয়নি ✅

নিচের ফিচার/টেবিলের কোনো চিহ্ন শিপ্ড কোডে (chikitsa.html / acc-engine.js) নেই; সেজন্য **কোনো
নতুন টেবিল/কলাম/ফাংশন বানানো হয়নি** (ব্যবসায়িক নিয়ম বা UI বদলানো যাবে না):

- **অর্ডার / চেকআউট / কার্ট** — নেই (`order` শব্দটি শুধু CSS/কোড-অর্ডার অর্থে ব্যবহৃত)।
- **পেমেন্ট গেটওয়ে / ট্রানজেকশন টেবিল** — নেই (bKash নম্বর শুধু টেক্সটে; কোনো পেমেন্ট API কল নেই)।
- **কুপন / ডিসকাউন্ট কোড** — নেই।
- **রিভিউ / রেটিং** — নেই (`review` শুধু CSS ক্লাস/কোড-ভিউ অর্থে)।
- **ব্যানার / বিজ্ঞাপন** — নেই (হোম পেজের শুভেচ্ছা বার্তা = `chk_settings.hero`; আলাদা টেবিল নেই)।
- **প্রোডাক্ট ক্যাটাগরি / সাবক্যাটাগরি টেবিল** — নেই; ক্যাটাগরি কোডে হার্ডকোড (`CATS`), DB-তে শুধু `chk_items.cat` টেক্সট।
- **রোল / অ্যাডমিন পারমিশন টেবিল** — নেই; এক-স্তরের মালিক (`chk_owner_only`) + ইউজার `status`।
- **আলাদা “প্রোডাক্ট” টেবিল** — নেই; কনটেন্ট/বাটন/প্রোডাক্ট সবই `chk_items` (`images/pdfs/videos/link/html`)।
- **পুশ-নোটিফিকেশন (FCM) টেবিল** — নেই; নোটিফিকেশন = ইন-অ্যাপ `chk_notices`।
- **মালিক-প্যানেলের জন্য আলাদা অডিট/লগ টেবিল** — নেই; মালিকের অডিট **লোকাল** (`SS.log`)।
  (শুধু *ইউজার*-সাইড লগইন অডিট আছে: `chk_auth_log`।)

---

## ৭) মালিক প্যানেলের বাইরে, কিন্তু একই ডেটাবেসে (আউট অফ স্কোপ)

এগুলো অডিটে দেখা হয়েছে যাতে মালিক প্যানেলের অনুমতি/ডেটার সঙ্গে সংঘর্ষ না হয়, কিন্তু **এগুলোর জন্য
নতুন SQL তৈরি করা হয়নি** — এদের নিজস্ব বিদ্যমান ফাইল আছে:

| মডিউল | টেবিল | বিদ্যমান SQL |
|---|---|---|
| 📔 ডাইরি (ব্যক্তিগত) | `chk_diary`, `chk_diary_lock` + bucket `chk-diary` | `supabase/diary-contact.sql` |
| 📇 কন্টাক্ট (ব্যক্তিগত) | `chk_contacts`, `chk_contacts_lock` | `diary-contact.sql`, `contact-password.sql` |
| 🧮 হিসাব (লগইন-করা ইউজারের নিজস্ব) | `chk_acc_*` (settings, parties, products, accounts, categories, invoices, invoice_items, txns, moves, audit, lock) + RPC (`chk_acc_save`, `chk_acc_post_invoice`, `chk_acc_post_txn`, `chk_acc_post_transfer`, `chk_acc_adjust_stock`, `chk_acc_void_invoice`, `chk_acc_void_txn`, `chk_acc_restore`, `chk_acc_party_photo`, `chk_acc_next_no`) | `supabase/accounting.sql`, `accounting-voucher.sql`, `sathi.sql` |
| ইউজার লগইন/OTP | `chk_profiles`, `chk_auth_log` | `users-auth.sql`, `sathi.sql`, `fix-signup-404.sql` |

> এই মডিউলগুলোর RLS `uid = auth.uid()` — অর্থাৎ **মালিকও অন্য ব্যবহারকারীর ডাইরি/কন্টাক্ট/হিসাব
> পড়তে পারেন না** (কোডের ফিচার নয়, তাই বদলানো হয়নি)।

---

## ৮) অডিটে পাওয়া গুরুত্বপূর্ণ ফাঁক ও “নিশ্চিত নয়” তালিকা

### ৮.১ নিশ্চিতভাবে পাওয়া ফাঁক (কোড ↔ বিদ্যমান SQL-এর অসঙ্গতি)

1. **`chk_auth_log` RPC ফাংশনটি কোথাও নেই (শুধু টেবিল আছে)।** অ্যাপ লগইন/লগআউট/পাসওয়ার্ড
   বদলের পর `rpc('chk_auth_log',{p_event,p_email})` ডাকে (`chikitsa.html:1944,1995,2022,2026`)।
   `supabase/sathi.sql` ও `supabase/all-in-one.sql` শুধু **টেবিল** বানায় — ফাংশন বানায় না;
   শুধু `supabase/fix-signup-404.sql` (ধাপ ৭) ফাংশনটি বানায়। ⇒ `all-in-one.sql` দিয়ে সেট-আপ করা
   ডেটাবেসে ওই অডিট লেখাগুলো চুপচাপ ব্যর্থ হচ্ছে (`try/catch`)। **এই ফাঁক
   `02_OWNER_PANEL_MIGRATION.sql`-এ পূরণ করা হয়েছে।**
2. **`chk_sync.owner_set` কলামটি `schema.sql`-এ নেই** — আছে `sathi.sql` / `fix-signup-404.sql` /
   `fix-missing-columns.sql` / `all-in-one*.sql`-এ। ⇒ শুধু `schema.sql` চালানো ডেটাবেসে
   `chk_sync?select=owner_set` 42703 দেবে (fallback ব্যর্থ হলে অ্যাপ তবু চলবে, কারণ দেখাবে)।
   মাইগ্রেশনে কলামটি যোগ করা হয়েছে।
3. **`chk_profiles.email` কলাম ও ইমেইল-ভিত্তিক `chk_signup`/`chk_reset_password`** —
   `users-auth.sql` পুরোনো **ফোন-ভিত্তিক** গড়ন; অ্যাপ এখন **ইমেইল-ভিত্তিক** ডাকে
   (`{p_name,p_email,p_password}`)। PostgreSQL-এ ইনপুট প্যারামিটারের *নাম* বদলানো যায় না
   (`cannot change name of input parameter`), তাই `create or replace` করলে ফাংশনটাই হালনাগাদ
   হয় না → `404 PGRST202`। তাই মাইগ্রেশনে **আগে `drop function`, পরে `create function`**।

### ৮.২ “নিশ্চিত নয়” — ডেটাবেস না দেখে যাচাই করা অসম্ভব (০১-ডায়াগনস্টিক দিয়ে মিলিয়ে নিন)

- আপনার প্রজেক্টে বর্তমানে কোন কোন SQL ফাইল চালানো হয়েছে (কোন কলাম/ফাংশন/নীতি সত্যিই আছে)।
- `chk_signup` এখন ইমেইল-গড়নে না ফোন-গড়নে (`proargnames` দেখে শনাক্তযোগ্য)।
- `chk-media` bucket ও তার ৪টি storage policy বর্তমানে আছে কি না।
- `chk_profiles`-এ পুরোনো `phone … unique` বাধা এখনো আছে কি না (ইমেইল লগইনে বাধা নয়, কিন্তু
  খালি ফোনে দ্বিতীয় অ্যাকাউন্ট বানাতে বাধা দিতে পারে)।
- `supabase_realtime` publication-এ `chk_sync` যোগ করা আছে কি না (না থাকলে রিয়েলটাইম কাজ করে না,
  শুধু ১২ সেকেন্ডের পোলিং ধরা পড়ে)।
- বর্তমানে মালিকের `auth.users.id` এবং `chk_owner_only.uid` একই কি না।

> উপরের সব প্রশ্নের উত্তর `01_DIAGNOSTIC_SQL.sql` চালালেই পাওয়া যাবে — সেটি শুধু পড়ে, কিছু বদলায় না।

---

## ৯) কোড ↔ SQL সমন্বয়-যাচাইয়ের সারসংক্ষেপ

| কোডের দাবি | আমাদের SQL ফাইলে কী আছে |
|---|---|
| `chk_items` upsert + delete + `select=…&order=sort` | 02: টেবিল/কলাম/ইনডেক্স; 03: read + owner-write policy, grants |
| `chk_settings` id=1 upsert/read | 02: টেবিল/কলাম; 03: read + owner-write policy |
| `chk_sync.rev` read, `owner_set` read | 02: `owner_set` কলাম + `bump_sync` ট্রিগার + id=1 সারি; 03: read policy, anon SELECT grant |
| `chk_owner_info` মালিকের জন্য read/write | 02: টেবিল; 03: **owner-only** policy (non-owner পড়তেও পারবে না) |
| `chk_owner_only` = একমাত্র অনুমতির উৎস | 02: টেবিল (ডিফল্ট সারি সৃষ্টি করা হয় না; বিদ্যমান মালিক অটুট); 03: কোনো policy নেই |
| `chk_profiles` users tab + last_login PATCH | 02: টেবিল + `email` কলাম + ইনডেক্স; 03: self/owner read, self update, শুধু `name,last_login` grant |
| `chk_notices` CRUD + ইউজার read (active only) | 02: টেবিল/ইনডেক্স/ট্রিগার; 03: read(active or owner) + owner-write |
| `chk_auth_log(p_event,p_email)` RPC | 02: টেবিল + **ফাংশন (নতুন যোগ)**; 03: force RLS + insert/select নীতি |
| `chk_is_owner` / `chk_owner_lock` / `chk_public_flags` | 02: তিনটি ফাংশন (create or replace, নিরাপদ) |
| `chk_signup` / `chk_reset_password` (ইমেইল) | 02: **drop + create** (প্যারামিটার-নাম বদলের ফাঁদ এড়াতে) |
| `chk_set_user_status` | 02: create or replace (নাম অপরিবর্তিত, নিরাপদ) |
| Storage `chk-media` (items/<uid>-…) | 03: bucket (public, 50MB) + ৪টি policy |
| Realtime `chk_sync` | 03: publication-এ যোগ (guarded) |

> **যা করা হয়নি (ইচ্ছাকৃত):** কোনো `DROP TABLE`, `TRUNCATE`, সারি-মোছা `DELETE`, `chk_acc_*` /
> `chk_diary` / `chk_contacts` পুনঃনির্মাণ, `chk_settings`-এর ডিফল্ট লেখা জোর করে লেখা (on conflict do nothing),
> **মালিকের Auth অ্যাকাউন্ট তৈরি/মুছে ফেলা**।

---

## ১০) মালিকের Auth অ্যাকাউন্ট — কেন আমরা হাত দিইনি (আপনার নিশ্চিতকরণ প্রয়োজন)

`schema.sql`-এর ৮ নম্বর ধাপ (পুরনো `chikitsa.owner@gmail.com` অ্যাকাউন্ট **মুছে** নতুন
`skmart365@gmail.com` বানানো) **আমরা মাইগ্রেশনে দিইনি**, কারণ:

- সেখানে `v_pass` হাতে বসাতে হয় এবং পুরনো অ্যাকাউন্ট **DELETE** হয় — আপনি বলেছেন Auth, Login,
  ব্যবহারকারীর অ্যাকাউন্ট “স্পষ্ট অনুমতি ছাড়া” বদলানো যাবে না।
- আপনার প্রজেক্টে মালিক ইতিমধ্যেই লগইন করতে পারছেন ⇒ `chk_owner_only.uid` সঠিক আছেই।

তাই আমরা করেছি: `chk_owner_only`-কে **ডিফল্টে ছোঁয়া হয়নি**; শুধু `01_DIAGNOSTIC_SQL.sql` দিয়ে
“মালিকের uid/ইমেইল ঠিক আছে কি না” দেখার কোয়েরি দিয়েছি। যদি মালিকের uid আসলে **ভুল/ফাঁকা**
থাকে, তাহলে `02_OWNER_PANEL_MIGRATION.sql`-এর শেষে একটি **কমেন্ট-করা (disabled)** ব্লক রাখা আছে —
আপনি নিজে দেখে-বুঝে `uid` মিলিয়ে সেটি চালাবেন (`DROP`/`DELETE` নেই, শুধু `chk_owner_only`-এর
uid আপডেট)।


