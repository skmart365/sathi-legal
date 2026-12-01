# 🛡 SATHI ২.৮.৫ (D-35) — বাস্তব নিরাপত্তা-ফিক্স

**তারিখ:** ২৬ নভেম্বর ২০২৬ · **প্যাকেজ:** `com.skfoundation.sathi`
**সংস্করণ:** versionCode **৩৪** · versionName **২.৮.৫**
**ভিত্তি:** ২.৮.৪ অপরিবর্তিত — UI/Design/Feature/Login/OTP/AdMob/Navigation/
Database Schema/Business Logic-এ **কোনো পরিবর্তন নেই**।

> এই ধাপে **অডিটে প্রমাণিত** দুর্বলতাগুলো ঠিক করা হয়েছে। অনুমানভিত্তিক
> কোনো পরিবর্তন করা হয়নি। Supabase SQL **চালানো হয়নি** — ফাইলটি আপনার
> SQL Editor-এ চালানোর জন্য `supabase/security-fix-2.8.5.sql`-এ দেওয়া।

---

## ১) অডিট → সমাধান (৯ অগ্রাধিকার)

| # | অডিট-প্রমাণ | এই ধাপে সমাধান | অবস্থা |
|---|---|---|---|
| ১ | `chk-acc`-এর INSERT/UPDATE/DELETE/READ নীতিতে কেবল `bucket_id` ছিল; path `party/{Diary.uid()}-…` ⇒ `foldername[1] ≠ auth.uid()` | SQL: read/update/delete-এ owner/uid-ফটক (owner বা owner_id), INSERT-এ `party/%` prefix + `image/jpeg|jpg|png|webp|gif` MIME, ২৫ MB। অ্যাপ: আসল ছবির ম্যাজিক-বাইট যাচাই + ৮ MB সীমা (`AccPhoto.kt`) | ✅ FIX (SQL প্রস্তুত) |
| ২ | `chk-diary` বাকেট `public=true` + read নীতি `anon`; NID/selfie ও পুরোনো ডায়েরি পাবলিক URL-এ | SQL: read নীতি কেবল নিজের uid-ফোল্ডার/স্টাফ (anon listing বন্ধ), নিরাপদ MIME-তালিকা। **বাকেট private করা হয়নি** — পুরোনো অ্যাপের পাবলিক URL/পোস্ট/লোগো/অ্যাভাটার ভাঙত; অ্যাপ-কোড + URL মাইগ্রেশন ছাড়া এটি নিরাপদ নয় | ⚠️ PARTIAL (residual নিচে) |
| ৩ | `keystore/html-signing-private.pem` প্রজেক্ট-ট্রিতে; `keystore.properties`-এ পাসওয়ার্ড | প্রাইভেট-কী `%USERPROFILE%\Chikitsa-Signing\html-signing-private.pem`-এ সরানো (hash মিলিয়ে, পুরোনো কপি মুছে); `keystore.properties` ও ফোল্ডারে ACL (current user+SYSTEM+Administrators, inheritance বন্ধ); `.gitignore`-এ `*.pem/*.p12/*.bks`; `HtmlSign`-এ `CHIKITSA_HTML_SIGN_KEY` fallback; APK-সোর্সে key নেই — JVM টেস্ট | ✅ FIX |
| ৪ | `chk_signup`/`chk_reset_password`/OTP-এ ইনপুট-সীমা ও IP-throttle ছিল না | SQL: নাম/ইমেইল/পাসওয়ার্ড দৈর্ঘ্য+control-char, `chk_signup_guard` (প্রতি-ইমেইল ৩০s), OTP প্রতি-IP ৩০/ঘণ্টা, পাসওয়ার্ড সর্বোচ্চ ১২৮, সাইনআপ-অডিট। ফাংশন-নাম/রিটার্ন-গড়ন/লগইন-ফ্লো অপরিবর্তিত | ✅ FIX (SQL প্রস্তুত) |
| ৫ | `chk_biz_rows`-এ kind/owner/id-অপরিবর্তনীয়তা ও data-validation ছিল না | SQL: `chk_biz_rows_guard` trigger — kind allowlist, id/owner/data-owner মিল, jsonb ≤৫১২ KB; published-পাঠ কেবল shop/product/profile; RLS পুনঃনিশ্চিত | ✅ FIX (SQL প্রস্তুত) |
| ৬ | `chk_btn_unlock`-এ brute-force থ্রটল ছিল না; OTP per-IP সীমা ছিল না | SQL: `chk_btn_guard` (৫ ভুল → ৫ মিনিট), সঠিক পাসওয়ার্ড/`boolean` রিটার্ন অটুট; OTP IP-থ্রটল | ✅ FIX (SQL প্রস্তুত) |
| ৭ | `chk_auth_log`-এ অন্য ইমেইল লেখা যেত; profile-এর sensitve কলামের grant পুনঃনিশ্চিত নয়; notification self-spam | SQL: audit-ইমেইল JWT-ইমেইলে বাঁধা, profile update কেবল name/phone/nid/address/avatar/last_login, self-notification বন্ধ, ব্যক্তিগত টেবিলে anon-অধিকার পুনঃপ্রত্যাহার | ✅ FIX (SQL প্রস্তুত) |
| ৮ | HTML storage/SW/cookie/CSP আগেই ২.৮.২–২.৮.৪-এ কঠোর; লোকাল ব্যবসা-হাবের PII (অর্ডার/প্রোফাইল/রিপোর্ট) plaintext ক্যাশে | `Offline.SEALED`-এ `biz_profiles/shops/orders/cases/sanctions/audit` যোগ (Android Keystore AES-GCM); পাবলিক `biz_products/cats/rules/seq` খোলা | ✅ FIX |
| ৯ | Root/Hook detect-only; APKGuard আছে; Owner/Admin 2FA নেই | Root/Hook/APK integrity আগের মতোই কার্যকর (কোনো regression নেই)। **2FA যোগ করা হয়নি** — Login/Owner-screen বদলাত; Supabase Auth MFA (Dashboard) দিয়ে করতে হবে | ⚠️ NOT APPLIED |

---

## ২) পরিবর্তিত ফাইল

| ফাইল | পরিবর্তন |
|---|---|
| `app/src/main/java/.../core/AccPhoto.kt` | `imageMime()` (JPEG/PNG/GIF/WebP ম্যাজিক), `MAX_BYTES=8 MB`, canonical Content-Type |
| `app/src/main/java/.../core/Diary.kt` | `uploadMime()` — HTML/JS/SVG/XML/`text`-জাতীয় MIME বাতিল, ৫০ MB সীমা, canonical image MIME |
| `app/src/main/java/.../core/DiaryStore.kt` | private `diary-files` আপলোডেও একই `uploadMime` |
| `app/src/main/java/.../core/Offline.kt` | ব্যবসা-হাবের ব্যক্তিগত কী Keystore-এ সিল |
| `app/build.gradle.kts` | versionCode **34** · versionName **2.8.5** |
| `.gitignore` | `*.pem`, `*.p12`, `*.bks` |
| `tools/HtmlSign.java` | `CHIKITSA_HTML_SIGN_KEY` fallback, external-key hint |
| `keystore/README.txt` | নতুন কী-অবস্থান + ACL নোট |
| `docs/SECURITY-2.8.2/3/4.md` | কী-পাথের নির্দেশ নতুন অবস্থানে |
| `app/src/main/res/raw/lang_en.txt` | ৫টি নতুন বার্তার ইংরেজি |
| `app/src/test/.../SecurityFix285Test.kt` **(নতুন)** | ৫টি JVM পরীক্ষা |
| `app/src/test/.../SecurityHardeningPatchTest.kt` | version 34/2.8.5 |
| `app/src/androidTest/.../AppIntegrityInstrumentedTest.kt` | versionCode 34 |
| `supabase/security-fix-2.8.5.sql` **(নতুন)** | নিচের সব SQL |
| `docs/SECURITY-2.8.5.md` **(নতুন)** | এই রিপোর্ট |

**ছোঁয়া হয়নি:** `AndroidManifest.xml`, `res/xml/*`, UI/লেআউট/লেখা, Auth/OTP
স্ক্রিন/ফ্লো, AdMob, Navigation, HTML অ্যাপের ফাইল-ফরম্যাট, বিদ্যমান DB schema।

---

## ৩) প্রয়োজনীয় SQL (নিজে Execute করবেন না — আপনি চালাবেন)

**ফাইল:** `supabase/security-fix-2.8.5.sql` (idempotent; read-only precheck →
fix → verify → rollback)।

| ধাপ | কী |
|---|---|
| §০ | read-only: bucket/policy/owner/RPC-grant দেখা |
| §১ | `chk-acc` owner-gate + `party/` + image MIME |
| §২ | `chk-diary` read-scope (anon listing বন্ধ) + safe MIME; **bucket public অটুট** |
| §৩ | `chk_signup`/`chk_reset_password`/OTP ইনপুট-সীমা + per-email/IP throttle |
| §৪ | `chk_biz_rows_guard` trigger + কঠোর RLS |
| §৫ | `chk_btn_guard` + `chk_btn_unlock` brute-force থ্রটল |
| §৬ | audit-email binding, profile column grants, notification self-spam, anon revokes |
| §৭ | verify SELECT-গুলো (সব `t`/প্রত্যাশিত) |
| §৮ | rollback (প্রতিটি ধাপের আগের সংজ্ঞা/ফাইল) |

**চালানোর নিয়ম:** §০ চালিয়ে ফল দেখুন → §১…§৬ → §৭-এ যাচাই → কোনো ফিচার
ভাঙলে §৮-এর সংশ্লিষ্ট rollback। **কোনো ডেটা/ফাইল মোছা হয় না।**

> 🔧 **42P13 (`cannot change return type`) হলে:** §২-ক-তে পুরোনো
> `chk_signup/chk_reset_password/chk_pw_ok/chk_otp_* /chk_btn_unlock`-এর
> signature `drop function if exists …` দিয়ে বাদ দেওয়া হয়েছে। পুরো ফাইল
> একবারে Run করলেই হবে। কোনো `dependent objects`-এর error এলে `CASCADE`
> দেবেন না — আগে জানান।

---

## ৪) পরীক্ষার ফল (এই পরিবেশ)

| পরীক্ষা | ফল |
|---|---|
| সম্পূর্ণ JVM ইউনিট-স্যুট | ✅ **৮৭১/৮৭১, ০ ব্যর্থ** (৫টি নতুন `SecurityFix285Test` সহ) |
| Release build (R8 + lintVital) | ✅ **BUILD SUCCESSFUL** (৫ মিনিট ৫৮ সেকেন্ড) |
| Device (emulator API 37) — APK integrity (versionCode 34) | ✅ ৩/৩ |
| Device — HTML origin/cookie isolation | ✅ ২/২ |
| Device — HTML storage/CSP ২.৮.৩ | ✅ ২/২ |
| Device — আসল হিসাব-অ্যাপ সেভ/শিম | ✅ ৩/৩ |
| Device — শিম-বিতরণ | ✅ ৫/৫ |
| Device — Game storage | ✅ ২/২ |
| APK সাইনিং | ✅ v1 false · **v2 true · v3 true** · v3.1 false · v4 false · ১ সাইনকারী |
| APK পরিচয় | ✅ `com.skfoundation.sathi` · **versionCode 34 · versionName 2.8.5** |
| সাইনিং সার্ট SHA-256 | ✅ `aab2b5b37eb07a44fc9565fa1aa8cf315d71622e0d72977383053a406a589462` (আগের মতোই) |
| APK-তে নতুন কোড | ✅ `classes.dex`-এ `image/webp` (নতুন MIME-যাচাই) |
| SQL static check | ✅ quote/paren/dollar-tag balanced; কোনো `truncate`/data-delete নেই (কেবল throttle-row cleanup) |
| HtmlSign (moved key) | ✅ source-mode compile + `.sig` লেখা (299 B) |

**APK:** `dist/Sathi-2.8.5-release-d35-20261126-1810.apk`
**আকার:** ৪,৯১৩,৬০৯ বাইট
**SHA-256:** `8539147C695B9E5BF0DD631841E3994B10B9F805CBD2E9F9923F37778E77821E`

---

## ৫) অবশিষ্ট ঝুঁকি (সৎ)

1. **`chk-diary` এখনো পাবলিক বাকেট** — পুরোনো অ্যাপ/পোস্ট/লোগো/অ্যাভাটার/ডায়েরির
   পাবলিক URL ভাঙা যাবে না, তাই private করা হয়নি। যা বন্ধ হয়েছে: anon/cross-user
   **listing** ও unauthenticated storage-GET। URL জানা থাকলে ফাইল এখনো পড়া যায়।
   **পূর্ণ সমাধান:** নতুন APK-তে signed-URL পথ + পুরোনো URL/data মাইগ্রেশন +
   বাস্তব ফোনে টেস্ট; তারপর বাকেট private। (ডেটা হারানোর ঝুঁকি ছাড়া এখন করা যায় না।)
2. **NID/selfie** এখনো `chk-diary`-তেই যায় (প্রাইভেট `chk-verify` ব্যবহার করলে
   পুরোনো অ্যাপ/পুরোনো সারির URL ভাঙত)। MIME/আকার যাচাই যোগ হয়েছে।
3. **`chk-acc`/`chk-media`/`chk-games`** পাবলিক বাকেট — অ্যাপের পাবলিক দেখানোর
   জন্য ইচ্ছাকৃত। `chk-acc`-এ এখন read/update/delete listing owner/staff-এ সীমিত,
   কিন্তু পাবলিক URL (পুরোনো অ্যাপের ছবি) এখনো পড়া যায়; বাকেট private করলে
   পুরোনো অ্যাপের পক্ষ-ছবি ভাঙত।
4. **`chk_signup` email-মালিকানা যাচাই করে না** (Supabase Auth-এর autoconfirm/OTP
   ফ্লো অপরিবর্তিত রাখতে)। per-email ৩০s থ্রটল যোগ হয়েছে; bulk/targeted
   pre-hijack সম্পূর্ণ বন্ধ করতে OTP-before-signup বা captcha দরকার — **UI/Login
   পরিবর্তন** হবে, তাই করা হয়নি।
5. **OTP DoS** — per-IP ৩০/ঘণ্টা যোগ হয়েছে; বিতরণকৃত বটনেট/IP-rotation সম্পূর্ণ
   থামাতে Supabase Edge/rate-limit দরকার (SQL-এর বাইরে)।
6. **Owner/Admin 2FA** — যোগ করা হয়নি (Owner Login UI/ফ্লো বদলাত)। Supabase
   Dashboard → Auth → MFA চালু করে মালিক-অ্যাকাউন্টে TOTP/Phone MFA যোগ করুন।
7. **Social `chk_follows_read = true`** — ফলোয়ার-সংখ্যা/তালিকা সব লগইন-করা
   ব্যবহারকারী দেখে (অ্যাপের বিদ্যমান ফিচার)। বন্ধ করতে নতুন count-RPC/অ্যাপ-কোড
   দরকার; তাই অপরিবর্তিত।
8. **Live Supabase যাচাই = `BLOCKED-NO-ACCESS`** — এই পরিবেশে CLI/DB-টোকেন নেই।
   SQL-টি **সোর্স-প্রস্তুত, live-এ চালানো হয়নি**; চালানোর পর §৭-এর ফল দেখে
   নিশ্চিত করুন। আসল ফোনে (`BLOCKED-NO-DEVICE`) পূর্ণ রিগ্রেশন বাকি (এমুলেটরে
   ১৭টি টার্গেটেড টেস্ট পাস)।
9. **TLS pinning নেই** — https-only + host-allowlist + system-CA (আগের মতোই)।

---

## ৬) Rollback

- কোড: `backup/security-fix-2.8.5/`-এ আগের `AccPhoto.kt`, `Diary.kt`,
  `DiaryStore.kt`, `Offline.kt`, `build.gradle.kts`, `.gitignore`,
  `HtmlSign.java`, docs, tests-এর কপি + `BEFORE-SHA256.txt`।
- SQL: ফাইলের **§৮**-এ প্রতিটি ধাপের rollback (আগের `fix-signup-404.sql`,
  `app-lock-otp.sql`, `security-hardening-2.6.sql`, `business-hub.sql`,
  `button-lock-system.sql` আবার Run + নতুন trigger/table drop)।
- কী: পুরোনো `keystore/html-signing-private.pem` সরানো হয়েছে; বাইরের কপি
  `%USERPROFILE%\Chikitsa-Signing\html-signing-private.pem` (SHA-256
  `921E391497D7BF5E804B6D5395C5275CD3EC09B304D41E5DE7F80618A4BD6E71`)।
  ফেরাতে চাইলে ওই ফাইলটি কপি করলেই হবে (hash যাচাই করা)।

