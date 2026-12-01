# 🛍 PLAY STORE আপলোড — চূড়ান্ত ধাপে ধাপে (সাথী ২.৮.৯)

**তারিখ:** ১ ডিসেম্বর ২০২৬ · **প্যাকেজ:** `com.skfoundation.sathi`
**versionCode 38 · versionName 2.8.9 · minSdk 24 · targetSdk 37**

এই ফাইলটি **একমাত্র চেকলিস্ট**। উপরের থেকে নিচে গেলে কোনো কিছু বাদ পড়বে না।

---

## ✅ ০) যা ইতিমধ্যে যাচাই-করা (কোডে কিছু করার নেই)

| বিষয় | ফল |
|---|---|
| AAB (প্যাকেজ `com.skfoundation.sathi`) | `dist/Sathi-2.8.9-com.skfoundation.sathi-release-signed-20261201-2006.aab` (৮,৬০৪,৯২১ বাইট) |
| AAB SHA-256 | `9A9988016DE92E5DC67B511AB0D49B6DAA56CAE97DA8F8935072D13FFD33975B` |
| APK (প্যাকেজ `com.skfoundation.sathi`) | `dist/Sathi-2.8.9-com.skfoundation.sathi-release-20261201-2010.apk` (৪,৯৩৫,৩৮১ বাইট) |
| APK SHA-256 | `D9690317C8424CC67448C3E2314D4082DA64ABBC1E736D0B611D26E3D6CAAE000` |
| সাইনিং | v1 বন্ধ · **v2 ✅ · v3 ✅** · ১ সাইনকারী |
| সার্টিফিকেট SHA-256 | `AA:B2:B5:B3:7E:B0:7A:44:FC:95:65:FA:1A:A8:CF:31:5D:71:62:2E:0D:72:97:73:83:05:3A:40:6A:58:94:62` |
| অনুমতি | `READ_CONTACTS` ❌ নেই · `REQUEST_INSTALL_PACKAGES` ❌ নেই · `QUERY_ALL_PACKAGES` ❌ নেই · `MANAGE_EXTERNAL_STORAGE` ❌ নেই |
| ব্যাকআপ | `allowBackup=false` + backup/data-extraction rules (দ্বিতীয় স্তর) |
| নেটওয়ার্ক | cleartext বন্ধ · user-CA বিশ্বাস করে না (MITM প্রতিরোধ) |
| R8 | চালু (shrink + optimize + obfuscate), keep-নিয়ম সীমিত |
| AdMob | আসল App ID · `AD_ID` অনুমতি · UMP কনসেন্ট · ডিবাগে টেস্ট-ইউনিট |
| স্টোর অ্যাসেট | 512×512 আইকন · 1024×500 feature graphic · ৩টি স্ক্রিনশট (1080×2160) |
| নীতি-পেজ | `docs/privacy-policy.html`, `account-deletion.html`, `moderation-policy.html`, `index.html` |
| JVM টেস্ট | ৮৯৯/৮৯৯ পাস (শেষ বিল্ডে) |
| ডিভাইস | API 37 এমুলেটরে versionCode 38 ইনস্টল + লঞ্চ OK |

**প্রি-আপলোড গেট (একবার চালান):**
```powershell
powershell -ExecutionPolicy Bypass -File tools\verify-play-ready.ps1
```
সব PASS/সবসময়-যা-দরকার সব সবুজ হলে তবেই আপলোড করুন। FAIL থাকলে নিচের ধাপ দেখুন।

---

## 🔴 ১) Supabase SQL — **সবচেয়ে জরুরি** (একবার)

Play-এর **Data deletion** ও **UGC** নীতির জন্য সার্ভারে দুটো জিনিস থাকতেই হবে।
বর্তমানে লাইভ-যাচাইয়ে এগুলো **অনুপস্থিত** (REST চেক: `404`)।

1. https://supabase.com/dashboard → আপনার প্রজেক্ট → **SQL Editor** → **New query**
2. `supabase/PLAY_READY_RUN_ONCE.sql` ফাইলের **পুরো** লেখা পেস্ট করুন → **Run**
   (ফাইলটি idempotent — বারবার চালালেও ক্ষতি নেই, ডেটা মোছে না)
3. শেষে দুটি ফল দেখুন:
   - **VERIFY-১:** `chk_ugc_reports`, `chk_ugc_blocks` — দুটোই আছে, `rls_enabled = true`
   - **VERIFY-২:** `chk_delete_me` — `anon_can_execute = false`, `auth_can_execute = true`
4. অ্যাপে লগইন করে পরীক্ষা করুন:
   - কোনো পোস্টে **🚨 রিপোর্ট** ও **🚫 ব্লক** → ত্রুটি আসবে না
   - প্রোফাইল → **🗑 অ্যাকাউন্ট ও ডেটা মুছুন** → (টেস্ট-অ্যাকাউন্টে) লগইন পর্দায় ফেরে
5. আবার চালান: `powershell -ExecutionPolicy Bypass -File tools\verify-play-ready.ps1`
   → `Supabase table ... exists` ও `RPC chk_delete_me exists` সবুজ হতে হবে।

> ⚠️ **ডিলিট টেস্ট করুন কেবল নতুন/ফেলে দেওয়া টেস্ট-অ্যাকাউন্টে** — নিজের আসল
> অ্যাকাউন্টে নয় (মুছে গেলে ফেরানো যায় না)।

### ১.১) Storage — এক-মিনিটের চোখের চেক (গোপনীয়তার জন্য জরুরি)
Supabase Dashboard → **Storage**:
- `chk-verify` বাকেট → **Private** (পাবলিক আইকন নেই) — NID/selfie কেবল এখানে।
- `chk-diary`, `chk-media`, `button-images`, `chk-games` → Public থাকতে পারে
  (unlisted, অনুমান-কঠিন URL — নীতিতে স্বচ্ছভাবে লেখা আছে)।
- `chk-verify`-এ কোনো ফাইল `…/object/public/chk-verify/…` পথে খোলে না — এমনটাই থাকতে হবে।
  পাবলিক দেখালে `supabase/private-media-2.8.7.sql` একবার Run করুন।

---

## 🌐 ২) তিনটি পাবলিক URL হোস্ট করুন

বিস্তারিত: **`docs/HOSTING.md`** (GitHub Pages — ৫ মিনিট, ফ্রি, স্থায়ী)।
হোস্ট করার পর Play Console-এ বসাবেন:

| Console-এর ঘর | URL |
|---|---|
| Privacy policy | `__________________/privacy-policy.html` |
| Account deletion | `__________________/account-deletion.html` |
| UGC/moderation (ঘোষণার লেখায়) | `__________________/moderation-policy.html` |

**যাচাই:** incognito উইন্ডো + মোবাইল-ডেটায় ৩টি খুলে দেখুন — লগইন ছাড়াই লেখা আসবে।

---

## 🧾 ৩) Play Console — অ্যাপ তৈরি ও লিস্টিং

1. https://play.google.com/console → **Create app**
   - App name: **সাথী (Sathi)** · Default language: **বাংলা (bn-BD)**
   - App or game: **App** · Free/Paid: **Free**
   - Declarations: দুটো টিক দিয়ে **Create app**
2. **Dashboard → Set up your app** ধাপগুলো পূরণ করুন।
3. **Store listing** (`PLAY_STORE_LISTING.md` §০–§২ থেকে কপি-পেস্ট):
   - Short description (≤80): বাংলা ৬৯ / English ৬৮ অক্ষর — ফাইলে দেওয়া আছে
   - Full description (≤4000): ফাইলে দেওয়া বাংলা/ইংরেজি
   - App icon: `verify/play-store/icon-512.png`
   - Feature graphic: `verify/play-store/feature-graphic-1024x500.png`
   - Phone screenshots (≥2): `verify/play-store/screenshots/01-home.png`,
     `02-dark-mode.png`, `03-welcome.png` (1080×2160)
   - Category: **Lifestyle** (বিকল্প: Productivity — Health & Fitness নয়, নিচে §৪ দেখুন)
   - Contact email: **skmart365@gmail.com** · Website (ঐচ্ছিক): হোস্ট করা `index.html`
4. **Store settings → App category/tags → Ads:** নিচে §৪-এ।

## 🧩 ৪) App content — ঘরে ঘরে হুবহু উত্তর

### ৪.১ Ads
**“Does your app contain ads?” → Yes.**
(AdMob শুধু সাধারণ ব্যবহারকারীর জন্য; মালিক/এডমিন/প্রিমিয়াম/“বিজ্ঞাপন বন্ধ” অ্যাকাউন্টে নেই।)

### ৪.২ Target audience
**Age groups:** শুধু **18+** (18 and over) নির্বাচন করুন।
শিশু-শ্রেণি (০–১২ / ১৩–১৭) **কখনো নির্বাচন করবেন না** → Families নীতি প্রযোজ্য হবে না।
“Is your app designed for children?” → **No**।

### ৪.৩ Content rating (IARC প্রশ্নপত্র)
| প্রশ্ন | উত্তর |
|---|---|
| Violence, blood, sexual content, nudity | **No** |
| Profanity / crude humour | **No** |
| Drugs, alcohol, tobacco, gambling | **No** |
| Users can interact / share content (UGC) | **Yes** (পোস্ট/কমেন্ট/লাইভ) |
| Users can share personal information | **Yes** (প্রোফাইল/পোস্ট) |
| Shares current location | **No** |
| Digital purchases | **No** |
| Unrestricted web access | **Yes** (HTML অ্যাপ/ভিডিও লিংক WebView-এ) |
| Contains ads | **Yes** |

প্রত্যাশিত রেটিং: **Teen / Mature 17+** (UGC + user info-এর কারণে)। সার্টিফিকেট পাওয়ার পর
সেটাই রাখুন — নিজে থেকে রেটিং বদলাবেন না।

### ৪.৪ Data safety — নিচের টেবিল অনুযায়ী (একটাও বাদ দেবেন না)
**সব ক্ষেত্রে:** “Data is encrypted in transit” = **Yes** · “You can request data deletion” = **Yes** ·
“Committed to Play Families policy” = **No** · “Independent security review” = **No**

| # | Category → Data type | Collected | Shared | Optional | Purpose |
|---|---|---|---|---|---|
| 1 | Personal info → Name | Yes | No | No | App functionality, Account management |
| 2 | Personal info → Email address | Yes | No | No | App functionality, Account management, Fraud prevention |
| 3 | Personal info → Phone number | Yes | No | Yes | App functionality, Account management |
| 4 | Personal info → Address | Yes | No | Yes | App functionality, Account management |
| 5 | Personal info → **Government IDs (NID)** | Yes | No | Yes | App functionality (verification), Account management |
| 6 | Personal info → User IDs | Yes | No | No | App functionality, Account management |
| 7 | Photos → Photos | Yes | No | Yes | App functionality |
| 8 | Videos → Videos | Yes | No | Yes | App functionality |
| 9 | Audio → **Voice or sound recordings** (লাইভ) | Yes | No | Yes | App functionality |
| 10 | Files and docs → Files and docs | Yes | No | Yes | App functionality |
| 11 | Health and fitness → Health info | Yes | No | Yes | App functionality |
| 12 | Financial info → Other financial info (ইনভয়েস/লেনদেন) | Yes | No | Yes | App functionality |
| 13 | Messages → Other in-app messages (পোস্ট/কমেন্ট) | Yes | No | Yes | App functionality |
| 14 | App activity → Other user-generated content | Yes | No | Yes | App functionality |
| 15 | App activity → Other actions (লাইক/শেয়ার) | Yes | No | Yes | App functionality |
| 16 | Device or other IDs → Device or other IDs | Yes | **Yes (Google)** | Yes | **Advertising or marketing** |

> **AdMob-এর জন্য #16 বাধ্যতামূলক** (“shared with Google” + Advertising)। Google-এর নিজস্ব
> নির্দেশনা অনুযায়ী Console কিছু ক্ষেত্রে **Approximate location** ও **App activity → Other actions**
> “shared, advertising” হিসেবে চাইতে পারে — Console-এ Google-এর দেখানো টেবিলটি **যোগ করলে
> বেশি নিরাপদ** (কম দেওয়া > সমস্যা, বেশি দেওয়া > নিরাপদ)।
> **NID/selfie কখনো “shared” নয়** — private bucket, শুধু আপনি ও অনুমোদিত মডারেটর দেখেন।

**Data deletion:** “Delete account URL” → §২-এর `account-deletion.html` URL।
অ্যাপের ভেতরের পথ: **প্রোফাইল → 🗑 অ্যাকাউন্ট ও ডেটা মুছুন**।

### ৪.৫ App access (রিভিউ টিম কীভাবে ঢুকবে)
“All or some functionality is restricted” → **Yes** → **Add instructions**:
> The app opens on a welcome/login screen. Existing accounts need email + password + email OTP.
> **Create new account** is open (no OTP): tap “নতুন অ্যাকাউন্ট” → enter name, email, phone,
> password → submit, then browse Home, Diary, Accounts, Business hub, Profile.
> Owner/admin screens are hidden by design. Demo account (if provided):
> email `__________` / password `__________` (OTP হলে রিভিউয়ার ইমেইলে কোড যায়)।

**সুপারিশ:** রিভিউয়ের জন্য একটি আলাদা ডেমো-অ্যাকাউন্ট বানিয়ে (নাম “Play Reviewer”)
ইমেইল/পাসওয়ার্ড লিখে দিন এবং OTP-এর সমস্যা এড়াতে **signup পথটাই প্রধান** হিসেবে লিখুন।

### ৪.৬ অন্য ঘর
| ঘর | উত্তর |
|---|---|
| **Health apps** | অ্যাপ কোনো health permission/API ব্যবহার করে না, রোগ নির্ণয়/চিকিৎসা/প্রেসক্রিপশন দেয় না → ফর্ম এলে **“No / information-only content”**; নিচের লেখাটি ব্যবহার করুন |
| **Financial features** | **No** (শুধু নিজের হিসাব/ইনভয়েস; কোনো পেমেন্ট/লোন/ব্রোকারেজ নেই) |
| **Government apps** | **No** |
| **News apps** | **No** (স্বাস্থ্য-তথ্য স্থায়ী কনটেন্ট, দৈনিক সংবাদ নয়) |
| **User-generated content** | **Yes** → নিচের ঘোষণা |
| **Restricted permissions** | কিছু নেই — `READ_CONTACTS`, `REQUEST_INSTALL_PACKAGES`, `QUERY_ALL_PACKAGES` সরানো হয়েছে |

**Health declaration (কপি-পেস্ট):**
> Sathi publishes general health-information articles (allopathy, homeopathy, unani,
> traditional/kabiraji) for information and education only. It does not diagnose, treat,
> prescribe, sell medicine or guarantee a cure, and shows a medical disclaimer on the welcome
> card, every content page and “About the app”. Emergency guidance points to 999.

**UGC declaration (কপি-পেস্ট):**
> Public posts, comments, live video and business-hub items have in-app **Report** and **Block**.
> Blocked users’ content is hidden; blocks can be removed in Profile → Blocked users. Reports are
> reviewed by owner/admin and illegal, child-safety, violence/threat or clear-fraud reports are
> actioned within 24 hours. Full policy: `moderation-policy.html` (public URL) and in-app.

## ⬆️ ৫) AAB আপলোড (Internal testing → Production)

1. Play Console → বাঁ দিকে **Testing → Internal testing** → **Create new release**।
2. **App signing:** প্রথমবার হলে **Play App Signing** ব্যবহার করতে সম্মতি দিন
   (Google-এর ডিফল্ট — আপলোড-কী হিসেবে আপনার বিদ্যমান `chikitsa` কী-ই থাকবে)।
3. **Upload** → `dist/Sathi-2.8.9-com.skfoundation.sathi-release-signed-20261201-2006.aab` নির্বাচন করুন।
   (APK **নয়** — Play-এ AAB জমা হয়; APK শুধু নিজে টেস্ট করতে।)
4. Release name: `2.8.9 (38)` · Release notes (≤500 অক্ষর):
   `UGC report/block, in-app account deletion, privacy & moderation pages, Play-safe permissions.`
5. **Save → Review release → Start rollout to Internal testing**।
6. **Testers** ট্যাব → ইমেইল-লিস্ট যোগ করুন → opt-in লিংক দিয়ে ইনস্টল করে দেখুন:
   signup → home → diary → accounts → post/comment/live → report/block → profile → delete account।
7. ঠিক থাকলে **Closed testing** (চাইলে) → **Production** → **Staged rollout 20%** →
   ২–৩ দিন দেখে **100%**।

**⚠️ নতুন ব্যক্তিগত ডেভেলপার অ্যাকাউন্ট হলে:** Production-এর আগে **১২ জন টেস্টার দিয়ে
অন্তত ১৪ দিন Closed testing** বাধ্যতামূলক (Google-এর নিয়ম)। সংস্থার (organization)
অ্যাকাউন্টে এই শর্ত নেই — তবে D-U-N-S ও ঠিকানা-যাচাই লাগবে।

### রিভিউয়ার-নোটে (ঐচ্ছিক, কিন্তু উপকারী)
> Reviewer notes: Health articles are information/education only (disclaimer on welcome card,
> every content page, About). Live camera/mic are used only when the user taps “Start live”.
> No contacts or install-packages permission. Report/Block exist on all public content.
> Account deletion works in-app (Profile → Delete account & data) and on the public URL.

---

## 🔁 যদি versionCode 38 আগেই আপলোড হয়ে থাকে

Play একই versionCode দুবার নেয় না। তখন **৩৯ / ২.৯.০** করে নতুন AAB বানান:

1. `app/build.gradle.kts` →
   `versionCode = 39` · `versionName = "2.9.0"`
2. `app/src/test/java/com/skfoundation/sathi/PlayReadiness289Test.kt` →
   `versionCode = 39` ও `versionName = "2.9.0"` (মিলিয়ে দিন)
3. `app/src/androidTest/java/com/skfoundation/sathi/AppIntegrityInstrumentedTest.kt` →
   `assertEquals(..., 39L, f.versionCode)`
4. বিল্ড + টেস্ট:
   ```powershell
   .\gradlew.bat :app:testDebugUnitTest :app:bundleRelease
   ```
5. নতুন AAB `app/build/outputs/bundle/release/app-release.aab` → কপি করে `dist/`-এ
   নাম দিন `Sathi-2.9.0-release-signed-YYYYMMDD.aab`, তারপর
   `tools\verify-play-ready.ps1` চালিয়ে সবুজ দেখুন।

---

## 🔑 ৬) কী-সুরক্ষা (একবার হারালে আর কখনো আপডেট দেওয়া যাবে না)

- `keystore/chikitsa-release.jks` (বা `keystore.properties`-এ দেওয়া path) — **৩ জায়গায়**
  ব্যাকআপ: (ক) পেনড্রাইভ/এনক্রিপ্টেড ড্রাইভ, (খ) পাসওয়ার্ড-ম্যানেজার, (গ) প্রিন্ট করা কোড-নোট।
- `keystore.properties`-এর `storePassword` / `keyPassword` / `keyAlias` — একইভাবে সংরক্ষণ।
- এই ফাইলগুলো **কখনো** GitHub/ক্লাউড পাবলিক ফোল্ডারে যাবে না (`.gitignore`-এ আছে)।
- Play App Signing চালু থাকলে আসল অ্যাপ-সাইনিং কী Google-এর কাছে থাকে; আপনার আপলোড-কী
  হারালেও **support-এ key reset** করা যায় — তবু ব্যাকআপ রাখুন।

---

## 📢 ৭) লঞ্চের পরের ৭ দিন

- **AdMob:** AdMob → Apps → Sathi → **App settings → app-ads.txt** নির্দেশনা অনুযায়ী
  ওয়েবসাইটের root-এ `app-ads.txt` রাখুন (আয়-যাচাই ও ফ্রড-প্রতিরোধে সাহায্য করে)।
- **Android vitals:** ANR/crash < 1% রাখুন; প্রথম সপ্তাহে প্রতিদিন দেখুন।
- **রিভিউ:** ২৪–৪৮ ঘণ্টায় প্রথম রিভিউ হয়; প্রত্যাখ্যান হলে কারণ পড়ে ঠিক করুন, তারপর
  একই AAB **আবার আপলোড করবেন না** — নতুন versionCode দিয়ে করুন।
- **ব্যাকআপ:** প্রোডাকশনে ওঠার পর এই AAB ও সার্ট SHA-256 (`AA:B2:…:94:62`) সংরক্ষণ করুন।
- **পরিবর্তন:** পরে কিছু বদলালে `PLAY_STORE_LISTING.md` ও `docs/PLAY-READINESS-*.md`-এর
  মতো ডকুমেন্ট আপডেট করে রাখুন — পুনরাবৃত্তি সহজ হবে।

---

## 🚦 ৮) শেষ চেকলিস্ট (টিক দিতে দিতে যান)

- [ ] `tools\verify-play-ready.ps1` → **FAIL=0**
- [ ] Supabase: `PLAY_READY_RUN_ONCE.sql` Run → VERIFY-১ (২ সারি, RLS true) + VERIFY-২ (anon false, auth true)
- [ ] অ্যাপে রিপোর্ট/ব্লক কাজ করে; টেস্ট-অ্যাকাউন্টে ডিলিট কাজ করে
- [ ] ৩টি পাবলিক URL incognito-তে খোলে (মোবাইল-ডেটাতেও)
- [ ] Play Console: Privacy URL + Data deletion URL + UGC ঘোষণা
- [ ] Ads=Yes · Target=18+ · Content rating সম্পন্ন · Data safety (১৬ সারি) সম্পন্ন
- [ ] App access-এ signup-পথ/ডেমো-অ্যাকাউন্ট লেখা
- [ ] Store listing: নাম/শর্ট/ফুল/আইকন/ফিচার-গ্রাফিক/৩ স্ক্রিনশট
- [ ] Internal testing-এ AAB (38) আপলোড → ইনস্টল + স্মোক-টেস্ট
- [ ] (নতুন ব্যক্তিগত অ্যাকাউন্ট হলে) ১২ টেস্টার × ১৪ দিন closed testing
- [ ] Staged rollout 20% → 100%
