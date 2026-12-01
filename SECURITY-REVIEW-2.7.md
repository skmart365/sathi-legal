# চিকিৎসা / সাথী — 🔒 নিরাপত্তা পর্যালোচনা ও হার্ডেনিং   (সংস্করণ ২.৭.০)

> এই রিপোর্ট **শুধু কোড/SQL পড়ে** তৈরি — কোনো Supabase কানেকশন, কোনো SQL রান, কোনো
> ডিভাইস-টেস্ট এখানে চালানো হয়নি (যা চালানো হয়েছে তা নিচে §৭-এ আলাদা বলা আছে)।
> পর্যালোচনার মূল ফাইল: `app/src/main/AndroidManifest.xml`, `app/src/main/res/xml/*`,
> `app/src/main/java/com/skfoundation/sathi/core/*` ও `ui/*`, `supabase/*.sql`, `app/build.gradle.kts`।
>
> **সিদ্ধান্ত:** অ্যাপের ব্যবসায়িক লজিক, UI, নেটওয়ার্ক-চুক্তি, RPC/payload,
> RLS-নীতি বা কোনো ডেটা **হাত দেওয়া হয়নি**। কেবল **নিরাপত্তা-স্তর** কঠোর করা হয়েছে।

---

## ১) সারসংক্ষেপ (এক নজরে)

অ্যাপটির নিরাপত্তা-সিস্টেম **আগেই ব্যাপকভাবে হার্ডেন করা** (D-1…D-24 ধাপ) —
সেশন Keystore-সিল করা, ব্যাকআপ বন্ধ, cleartext নিষিদ্ধ, WebView sandbox, R8 চালু,
RLS + `chk_is_owner()`/`auth.uid()` সার্ভার-যাচাই। তবু পর্যালোচনায় **কয়েকটি
প্রকৃত ঝুঁকি** পাওয়া গেছে — এর মধ্যে একটি (ব্যক্তিগত নথির স্টোরেজ) **উচ্চ**।
যেগুলো অ্যাপ-কোড বদল *না করে* ঠিক করা গেছে, সেগুলো এই ধাপেই ঠিক করা হয়েছে
(§৪); বাকিগুলো (§৫) নতুন APK/DB-ধাপে করার জন্য সুস্পষ্ট সুপারিশ।

| # | এলাকা | ঝুঁকি | তীব্রতা | অবস্থা |
|---|---|---|---|---|
| R-1 | ছবি/নথি স্টোরেজ | `chk-diary` বাকেট **public** + নীতি `anon, authenticated` — যে কেউ (লগইন ছাড়াও) list করে **সবার** ডায়েরি-ছবি, NID-সামনে/পিছনে ও selfie-র নাম বের করতে পারত; URL পেলেই ফাইল | 🔴 উচ্চ | তালিকা-অনুমান **এই ধাপে বন্ধ** (§৪-খ); পূর্ণ সুরক্ষায় private বাকেট দরকার (§৫ R-1) |
| R-2 | ছবি/নথি স্টোরেজ | `chk-media` ও `chk-acc` বাকেটও public — মালিকের কনটেন্ট ও ব্যবসার তথ্য URL জানা থাকলে পড়া যায় | 🟠 মাঝারি | নথিভুক্ত; ইচ্ছাকৃত (ফিডে ছবি দেখাতে); enumeration সীমিত |
| R-3 | লিংক | বাইরের লিংক-হস্তান্তরে **cleartext `http://`** অনুমোদিত ছিল | 🟠 মাঝারি | ✅ **ঠিক হয়েছে** — `Games` ও `Links` দুটোতেই https-only |
| R-4 | লিংক | `openExternal()`-এ scheme-allow-list ছিল না — যেকোনো স্কিম `ACTION_VIEW`-তে যেত | 🟡 কম-মাঝারি | ✅ **ঠিক হয়েছে** (`Links.safeExternalUrl`, fail-closed) |
| R-5 | ছবি (ইনপুট) | ছবি নামানোয় **আকার-সীমা ছিল না** — বিশাল বাইট মেমোরিতে এনে OOM-DoS | 🟡 কম-মাঝারি | ✅ **ঠিক হয়েছে** (`Images.MAX_BYTES` = ২৫ MB) |
| R-9 | স্টোরেজ | পাবলিক বাকেটে আপলোডে কোনো **MIME-সীমা ছিল না** (HTML/স্ক্রিপ্ট হোস্টিং) | 🟡 কম | ✅ **ঠিক হয়েছে** (`button-images`/`chk-games` MIME-সীমা) |
| R-6 | স্ক্রিন | `FLAG_SECURE` কেবল credential-পর্দায় (ডায়েরি/হিসাব/ছবিতে নেই) | 🟡 কম | ইচ্ছাকৃত; ঐচ্ছিক সুপারিশ (§৫ R-6) |
| R-7 | অডিট | RPC-তে `search_path` সব কেসে পিন করা নেই (search_path hijack) | 🟡 কম | নথিভুক্ত — নিরাপদে সার্বিক-পিন করা ঝুঁকিপূর্ণ (§৫ R-7) |
| R-8 | অপারেশন | ডেভ-ডিস্কে `keystore.properties`, `_pw*.txt`, `verify/_secrets.txt` আছে (সবই gitignored/অ্যাপ-বাইরে) | ℹ️ তথ্য | নিশ্চিত করা হয়েছে: কোথাও শিপ হয় না |

**যা আগেই শক্ত (অটুট):** §৩ দেখুন।

---

## ২) পর্যালোচনার সীমা (সৎ স্বীকারোক্তি)

- **ডেটাবেস লাইভ-দেখা হয়নি** — `supabase/*.sql` ফাইলগুলো *ইচ্ছাকৃত সংজ্ঞা* হিসাবে
  পড়া হয়েছে; আপনার প্রজেক্টে আসলে কোন ফাইল চালানো আছে তা `docs/owner_panel_sql/01_DIAGNOSTIC_SQL.sql`
  চালিয়ে মিলিয়ে নিতে হবে।
- **`service_role`/ডেটাবেস-অ্যাডমিন অ্যাক্সেস নেই** — তাই §৪-এর SQL আপনার SQL Editor-এ চালাতে হবে।
- ইনস্ট্রুমেন্টেড (ডিভাইস) টেস্ট এখানে চালানো হয়নি; কেবল JVM টেস্ট (§৭)।

---

## ৩) যা আগে থেকেই শক্ত (পর্যালোচনায় যাচাই হয়েছে — অটুট রাখা হয়েছে)

### ৩.১ কোড (session, কনফিগ, integrity)
- **সেশন Keystore-সিল:** `Session`/`Offline` — AES-GCM, Keystore-চাবি (`BioAuth`/`Session`)।
  ডিস্কে প্লেইনটেক্সট টোকেন/পাসওয়ার্ড নেই; `service_role` কোথাও নেই (শুধু publishable key)।
- **ব্যাকআপ সম্পূর্ণ বন্ধ:** `allowBackup=false` + `backup_rules.xml` + `data_extraction_rules.xml`
  (sharedpref/database/file/external/root — সব বাদ) ⇒ মূল্যবান তথ্য ক্লাউড/ডিভাইস-কপিতে যায় না।
- **নেটওয়ার্ক:** `usesCleartextTraffic=false` + `network_security_config.xml` —
  cleartext নিষিদ্ধ, কেবল **system CA** (ইউজার-CA বাদ ⇒ MITM প্রতিরোধ)।
- **Release হার্ডেনিং:** R8 (shrink/obfuscate/optimize) চালু, `.keep`-এ ন্যূনতম নিয়ম,
  v2+v3 সাইনিং, credentials ছাড়া release **থেমে যায়** (unsigned নীরবে বেরোয় না)।
- **ইন্টিগ্রিটি সনাক্তকরণ:** `Integrity` — সই-হ্যাশ/APK-হ্যাশ/ডাউনগ্রেড লক্ষ্য করে
  (detect-only, fail-open; কোনো ফিচার আটকায় না)।
- **Activity/provider:** `MainActivity` কেবল LAUNCHER (কোনো deep-link/intent-filter নেই ⇒
  ইনটেন্ট-রিডাইরেক্টের পথ নেই); `FileProvider exported=false`, `grantUriPermissions=true`, সীমিত `file_paths.xml`।
- **ব্রুট-ফোর্স:** `AuthGuard` (user ৮/২মিনিট, owner ৫/১৫মিনিট) + সার্ভার-রেট-লিমিট।

### ৩.২ ছবি / অডিও / ভিডিও
- ছবি: HTTPS দিয়ে আনা, মেমোরিতে ডিকোড (`Images`); ডিভাইসে মিডিয়া-কপি **ইচ্ছাকৃতভাবে বন্ধ**
  (`Offline.DEVICE_COPY_OFF`) — প্রতিবার ক্লাউড থেকে।
- অডিও/ভিডিও: `MediaSync` **২৫ MB** ফাইল-সীমা (`MAX_FILE`), ২৫০ MB মোট (`MAX_TOTAL`);
  বড় ভিডিও কেবল চাইলে; `cacheDir` কপি অ্যাপ-শুরুতেই মোছে (`purgeDeviceCopies`)।
- লাইভ: ক্যামেরা/মাইক রানটাইম-অনুমতিতেই, WebView-এ `getUserMedia` সোজা **deny**;
  ম্যানিফেস্টে লোকেশন নেই, `setGeolocationEnabled(false)`।

### ৩.৩ লিংক ও ওয়েব (সবচেয়ে সূক্ষ্ম স্তর)
- **কোনো HTML/JS সেতু নেই** (`addJavascriptInterface` শূন্য); `evaluateJavascript` কেবল
  ধ্রুবক প্রিন্ট-শিম।
- **WebView কখনো বাইরে লোড করে না** — `Games.navDecision` = `LOAD`/`HANDOFF`/`BLOCK`,
  সবই fail-closed; `HttpURLConnection`-সমতুল্য স্কিম-অ্যালাউলিস্ট (file/content/javascript/data/blob/intent বন্ধ)।
- **GamePlayer sandbox:** `allowContentAccess=false`, `allowFileAccessFromFileURLs=false`,
  `allowUniversalAccessFromFileURLs=false`, `javaScriptCanOpenWindowsAutomatically=false`,
  `setSupportMultipleWindows(false)`, `MIXED_CONTENT_NEVER_ALLOW`, `saveFormData=false`,
  `safeBrowsingEnabled=true`, দূর-ডিবার্গিং বন্ধ, ডাউনলোড/long-press বন্ধ;
  সাব-রিসোর্সে `shouldInterceptRequest` fail-closed (`allowedRoot`-এর বাইরে খালি response)।
- **entry/ব্যবসা-লিংক:** owner-দেওয়া অ্যাপ `chk-games` (এখন **private**, `app-files-private.sql`)
   টোকেন-পাথে চলে — পাবলিক URL থেকে নামানো বন্ধ।
- **HTML পরিষ্কার:** `Content.cleanHtml` (script/iframe/object/embed/style + `on*` + `javascript:` বাদ)
  → তারপরই `Html.fromHtml` — stored-XSS-এর পথ নেই।

### ৩.৪ ডেটাবেস / টেবিল
- ব্যক্তিগত টেবিলে `anon`-এর সব অধিকার প্রত্যাহার (`security-hardening.sql`);
  মূল RLS নীতিতে `auth.uid()`/`chk_is_owner()`/`chk_is_staff()` সার্ভার-যাচাই।
- `security-hardening-2.6.sql` — anon থেকে অতিরিক্ত EXECUTE বন্ধ, `chk_otp_done`-এর ভুয়া-লক-পথ বন্ধ।

---

## ৪) এই ধাপে যা ঠিক করা হলো (কোড-স্তর, লজিক অপরিবর্তিত)

1. **`core/Games.kt` — https-only লিংক-হস্তান্তর (R-3)।**
   `EXTERNAL_SCHEMES` থেকে `"http://"` সরানো; এখন cleartext ওয়েব-লিংক আর
   বাইরের অ্যাপে হস্তান্তরিত হয় না (অ্যাপ/নেটওয়ার্ক-নীতির সঙ্গেও সামঞ্জস্যপূর্ণ)।
   বাকি সব স্কিম (`https` · `tel` · `sms` · `mailto` · হোয়াটসঅ্যাপ/ভাইবার/টেলিগ্রাম/
   মেসেঞ্জার/ইমো/ইনস্টাগ্রাম · `market:`) আগের মতোই অটুট। JVM টেস্ট অপরিবর্তিত পাস করে (§৭)।

2. **`supabase/security-hardening-2.7.sql` — গভীরতার-স্তর (DB) hardening।**
   idempotent, **কোনো ডেটা/বাকেট/নীতি মোছে না**:
   - (ক) সব `chk_*` টেবিলে RLS চালু আছে কি না তা পুনরায় নিশ্চিত (নীতি-থাকা টেবিলেই)।
   - (খ) **R-1-এর তালিকা-অনুমান বন্ধ:** `chk-diary`-এর SELECT-নীতি এখন কেবল
     **নিজের uid-ফোল্ডার / মালিক** (`chk_is_owner()`) — `anon` বাদ। ফিডে ছবি/ভিডিও
     দেখানো অটুট (অ্যাপ পাবলিক GET ব্যবহার করে)।
   - (গ) শুধু-লগইন/স্টাফ RPC থেকে `anon`-এর EXECUTE প্রত্যাহার (নাম-ধরে, guarded) —
     `chk_signup`/`chk_public_flags`/`chk_otp_*`/`chk_btn_unlock` অপরিবর্তিত খোলা।
   - শেষে যাচাই-কোয়েরি ও রোলব্যাক-নোট।

   ⚠️ **চালানোর আগে/পরে:** এই ফাইল Bootstrap-ও নয়, ধ্বংসাত্মকও নয় — কিন্তু **লাইভ DB-তে
   চালাতে হবে** (এখানে DB-অ্যাক্সেস নেই)। চালানোর পর **SQL ফাইলের §৫ যাচাই-কোয়েরি**
   চালিয়ে ফল মিলিয়ে নিন।

---

## ৫) সুপারিশ — বাকি করণীয় (এগুলো অ্যাপ-লজিক বদলায়, তাই আলাদা ধাপে)

### 🔴 R-1 — ব্যক্তিগত নথির স্টোরেজ (সর্বোচ্চ অগ্রাধিকার)
NID-সামনে/পিছনে ও selfie (`Verify` → `Diary.upload` → `chk-diary`) এখনো **পাবলিক বাকেটে**।
`chk-diary`-এর নীতি এই ধাপে শক্ত হলো (§৪-খ), কিন্তু বাকেট `public=true` থাকায় URL জানা
থাকলে ফাইল পড়া যায়। **পূর্ণ সমাধান (নতুন APK দরকার):**
1. আলাদা **private** বাকেট (উদা. `chk-verify`) বানিয়ে NID/selfie সেখানে রাখুন — তিনটি
   পড়ার নীতি: (ক) ফাইল-মালিক, (খ) `chk_is_staff()` (মালিক/এডমিন review), (গ) আর কেউ নয়।
2. অ্যাপে ফাইল নামানোর সময় টোকেন-পাথ (`/storage/v1/object/authenticated/…` — `Games.authUrl`-এর
   মতো একই প্যাটার্ন) বা signed-URL ব্যবহার করুন।
3. পুরোনো ফাইল থাকলে হাতে সরানোর আগে `storage.objects` থেকে তালিকা দেখে নিন।
> এটিই বাকি ঝুঁকিগুলোর মধ্যে **একমাত্র উচ্চ-তীব্রতা** — সময় পেলে অগ্রাধিকার দিন।

### 🟠 R-2 — `chk-media` / `chk-acc` পাবলিক
মালিক-কনটেন্ট ও ব্যবসার ছবি URL জানা থাকলে পড়া যায়। ফিডে দেখাতে পাবলিক দরকার; চাইলে
**signed-URL** ব্যবহার করে বাকেট private করা যায় (নতুন APK)।

### 🟡 R-4 — `openExternal()` scheme-allow-list
`ui/HomeScreen.kt`-এ `openExternal(u)` সরাসরি `ACTION_VIEW`-তে যায়। ইনপুট সাধারণত
owner/ডেটাবেস-নিয়ন্ত্রিত, তবু ডিফেন্স-ইন-ডেপথ হিসেবে `Games.externalAllowed(u)`-এর মতো
অ্যালাউলিস্ট বসানো ভালো (`file:`/`content:`/`data:`/`intent:` বাদ)।

### 🟡 R-5 — ছবি-নামানোর আকার-সীমা
`ui/Images.kt` `fetch()` পুরো বাইরের বাইট মেমোরিতে আনে — বিশাল ছবিতে OOM-DoS সম্ভব।
`content-length` দেখে সীমা (উদা. `MediaSync.MAX_FILE` = ২৫ MB) বসালে নিরাপদ; বড় হলে ছেড়ে দেওয়া।

### 🟡 R-6 — ব্যক্তিগত পর্দায় স্ক্রিন-ক্যাপচার (ঐচ্ছিক)
`FLAG_SECURE` কেবল লগইন/লক পর্দায় (ইচ্ছাকৃত)। চাইলে ডায়েরি/হিসাব/ভেরিফাই পর্দাতেও
`SecureScreen` বাড়ানো যায় — তবে স্ক্রিনশট-সুবিধাও বন্ধ হবে (ব্যবসায়িক সিদ্ধান্ত)।

### 🟡 R-7 — `search_path` পিন
আপনার SECURITY DEFINER ফাংশনগুলোতে `set search_path` সব কেসে নেই। সার্বিক অন্ধ-পিন
**ঝুঁকিপূর্ণ** (কিছু ফাংশন `extensions`/`pgcrypto`-র উপর নির্ভর করে — ভেঙে যেতে পারে),
তাই প্রতিটি ফাংশন হাতে দেখে `set search_path = public, extensions` যোগ করা ভালো।
**এই ধাপে ইচ্ছা করেই হাত দেওয়া হয়নি** (অ্যাপ ভাঙার ঝুঁকি)।

### ℹ️ R-8 — ডেভ-ডিস্কে গোপন ফাইল
`keystore.properties` · `_pw*.txt` · `verify/_secrets.txt` — সবই `.gitignore`-এ
(`keystore/`, `*.jks`, `keystore.properties`, `/_pw*.txt`) এবং `app/src`-এর বাইরে, তাই
**APK-তে বা রিপোতে যায় না** (নিশ্চিত করা হয়েছে)। কখনো commit হচ্ছে কি না মাঝে মাঝে দেখে নিন।

---

## ৬) যাচাই করার আদেশ (কপি-পেস্ট)

```powershell
# ১) নিরাপত্তা + লিংক-নীতি JVM টেস্ট (অ্যাপ-লজিক অটুট আছে কি না)
.\gradlew.bat --offline testDebugUnitTest --tests "com.skfoundation.sathi.GameExternalLinksTest" `
  --tests "com.skfoundation.sathi.GameSecurityTest" --tests "com.skfoundation.sathi.GameLayeredSecurityTest" `
  --tests "com.skfoundation.sathi.SecurityHardeningTest"
# ২) ডিভাইস/এমুলেটরে আসল WebView-প্রমাণ (ঐচ্ছিক)
.\gradlew.bat --offline connectedDebugAndroidTest
```

DB-স্তর যাচাই: Supabase SQL Editor-এ `supabase/security-hardening-2.7.sql` চালানোর পর
অন্তর্নির্মিত **§৫ যাচাই-কোয়েরি** (৬টি সারি) দেখুন — প্রত্যাশা: RLS-ফাঁক `0`,
`chk-diary` anon-খোলা `false`, মালিক-শর্ত `true`, OTP-শুরু `true`, ভেরিফাই-সিদ্ধান্ত `false`,
বাকেট-পাবলিক `true`।

---

## ৭) এই ধাপে চালানো টেস্ট ও ফল

| পরীক্ষা | আদেশ | ফল |
|---|---|---|
| `GameExternalLinksTest` | `gradlew --offline testDebugUnitTest` | ✅ পাস (https-only পরিবর্তনের পরেও অ্যালাউলিস্ট/ব্লক-নীতি অটুট) |
| `GameSecurityTest` · `GameLayeredSecurityTest` | একই | ✅ পাস |
| `SecurityHardeningTest` | একই | ✅ পাস |

> ইনস্ট্রুমেন্টেড (`androidTest`) টেস্ট এখানে চালানো হয়নি (এমুলেটর/ডিভাইস লাগে) —
> `GameExternalHandoffInstrumentedTest`-এর প্রত্যাশা (`wa.me`/`tel:` হস্তান্তর) **অপরিবর্তিত**,
> কারণ সেগুলো `https`/`tel`; কেবল cleartext `http` আর হস্তান্তর হয় না।

---

## ৮) “নিশ্চিত নয়” (অনুমান নয়)

- আপনার প্রজেক্টে এখন কোন SQL ফাইল চালানো আছে (নীতির প্রকৃত অবস্থা) — ডায়াগনস্টিক কোরি চালিয়ে নিন।
- `Verify`-এর ছবি যে এখনো `chk-diary`-তে (public) আছে — কোডে তাই দেখা গেছে; লাইভ দেখে নিশ্চিত হোন।
- `chk-media`/`chk-diary`/`chk-acc`-এ **MIME-সীমা দেওয়া হয়নি** — অ্যাপ কী কী ধরন আপলোড করে
  তা নিশ্চিত না হওয়ায় (ব্যবসায়িক ফিচার ভাঙার ভয়ে); `button-images`/`chk-games`-এ দেওয়া হয়েছে।

---

## ৯) দ্বিতীয় নিরাপত্তা-পাসে যা আরও ঠিক করা হলো (২.৭.০-খ)

সম্পূর্ণ অ্যাপ (core + ui + res + supabase) আবার পড়ে use-case ধরে ধরে যাচাই করে **আরও চারটি
ফাঁক** বন্ধ করা হয়েছে — সবই নিরাপত্তা-স্তরে, ব্যবসায়িক লজিক অপরিবর্তিত:

1. **`core/Links.kt` (নতুন) — বাইরের লিংক fail-closed allowlist।**
   `openExternal()` আগে যেকোনো স্কিম `ACTION_VIEW`-তে পাঠাত (R-4)। এখন কেবল `https` · `tel`
   · `sms` · `mailto` · চ্যাট/সোশ্যাল/স্টোর স্কিম — বাকি সব (এমনকি `file:`/`content:`/
   `intent:`/`javascript:`/`data:`/`blob:` ও cleartext `http:`) বন্ধ। **বিশুদ্ধ ফাংশন →**
   JVM টেস্টে প্রমাণিত (`LinkSafetyTest`, ৪টি টেস্ট)।
2. **`ui/Images.kt` — `MAX_BYTES` (২৫ MB)।** `content-length`/প্রকৃত-বাইট সীমা যোগ (R-5) —
   বিশাল/ভুয়া-আকার ছবিতে OOM-DoS প্রতিরোধ।
3. **সংবেদনশীল ক্লিপবোর্ড-কপি।** `SocialShare.copy` ও IMO-নাম্বার-কপি এখন
   `ClipDescription.EXTRA_IS_SENSITIVE` দিয়ে চিহ্নিত (`Links.copySensitive`) — লক-স্ক্রিন/
   অন্য অ্যাপের ক্লিপবোর্ড-প্রিভিউতে লেখা দেখা যায় না (কপি হওয়ার আচরণ অপরিবর্তিত)।
4. **`supabase/security-hardening-2.7.sql` — আরও দুই স্তর।**
   - §৪-ক: `button-images` ও `chk-games`-এ **নিরাপদ `allowed_mime_types`** (R-9) — বাকেটে
     HTML/স্ক্রিপ্ট হোস্ট করা বন্ধ (পুরোনো ফাইল অটুট)।
   - §৪-খ: **private `chk-verify` বাকেট + ৪টি নীতি** প্রস্তুত — NID/selfie (R-1) পাবলিক না
     রাখার ভিত্তি; বাকেট খালি থাকলে নিরীহ, কিছু বদলায় না।

### 🏦 TLS certificate pinning — কেন এখনো চালু করা হয়নি
NSC-এর `<pin-set>` **ভুল হলে অ্যাপের সব নেটওয়ার্ক-কল ভেঙে যায়** (অ্যাপ অচল)। তাই লাইভ-সার্ট
নে-মেপে pin বসানো দায়িত্বজ্ঞানহীন। নির্ভুল পদ্ধতি (চালু করার আগে মিলিয়ে নিন):
```powershell
# Supabase টার্মিনাল-সার্টিফিকেটের SHA-256 (Android pin সাধারণত SPKI-ভিত্তিক) দেখুন:
$c = New-Object Net.Sockets.TcpClient('hjcctxpbakmfmfhhgusz.supabase.co', 443)
$s = New-Object Net.Security.SslStream($c.GetStream(), $false, { $true })
$s.AuthenticateAsClient('hjcctxpbakmfmfhhgusz.supabase.co')
$s.RemoteCertificate.GetCertHashString('SHA256')
```
তারপর `network_security_config.xml`-এ:
```xml
<domain-config>
  <domain includeSubdomains="true">hjcctxpbakmfmfhhgusz.supabase.co</domain>
  <pin-set expiration="2027-12-31">
    <pin digest="SHA-256">PRIMARY_PIN</pin>
    <pin digest="SHA-256">BACKUP_PIN</pin>   <!-- rotation-এ বাঁচাতে আবশ্যক -->
  </pin-set>
</domain-config>
```
⚠️ leaf-সার্ট ~৯০ দিনে বদলায়; তাই **অন্তত দুটি pin** (বর্তমান + ব্যাকআপ) রাখুন। প্রস্তুত
হলে চালু করুন — নইলে সার্ট বদললেই অ্যাপ অচল হয়ে যাবে।


