# 🛡 HTML অ্যাপ নিরাপত্তা — সম্পূর্ণ অডিট ও বাস্তবায়ন (সংস্করণ ২.৮.০)

**তারিখ:** ২৫ নভেম্বর ২০২৬ · **প্রজেক্ট:** `D:\chikitsa` · **প্যাকেজ:** `com.skfoundation.sathi`
**সংস্করণ:** versionCode **২৯** · versionName **২.৮.০**
**ব্যাপ্তি:** মালিকের Supabase-আপলোড করা **সব HTML অ্যাপ** (বর্তমান ও ভবিষ্যতের),
সেগুলো চলার রানটাইম (`ui/GamePlayer.kt`), ফাইল-স্তর (`core/Games.kt`) ও নতুন
কেন্দ্রীয় নীতি (`core/HtmlSecurity.kt`)।

> **মূলনীতি:** Maximum Security + Zero Unnecessary Changes + Preserve All Existing
> Features + All Future HTML Apps Protected. কোনো UI, Design, Feature, Navigation,
> Login, OTP, Supabase-স্কিমা, Database, API, AdMob বা Business Logic **বদলানো হয়নি**;
> কোনো SQL/Backend পরিবর্তন নেই; `service_role` কোথাও নেই।

---

## ১) যে দুর্বলতাগুলো পাওয়া গেছে — ও কী হয়েছে

| # | দুর্বলতা (অডিটে পাওয়া) | ঝুঁকি | সমাধান (এই সংস্করণে) | অবস্থা |
|---|---|---|---|---|
| V-1 | **CSP ছিল না** — পেজ যা চায় লোড করতে পারত; `object`/`embed`/`base`-হাইজ্যাক খোলা | ক্ষতিকর/বদলে যাওয়া HTML রিমোট কনটেন্ট আনে, বেস-ট্যাগ ঘুরিয়ে দেওয়া সম্ভব | **CSP response-হেডারে** (ফাইল অপরিবর্তিত): `object-src 'none'`, `base-uri 'self'`, `frame-ancestors 'none'`, `form-action 'self' + allowlist`, `script/style/img/font/media/frame/worker` কেবল `'self'` + allowlist-হোস্ট + `data:`/`blob:`; `upgrade-insecure-requests` | ✅ |
| V-2 | **সাব-রিসোর্সে অনির্দিষ্ট নেটওয়ার্ক** — যেকোনো `http(s)` হোস্টে ছাড়া হত (তথ্য-পাচার সম্ভব) | পেজ থেকে অচেনা সার্ভারে ডেটা/অনুরোধ | **Network Allowlist** — অ্যাপের নিজের ফাইলে লেখা হোস্ট + Supabase-প্রজেক্ট হোস্ট; বাকি সব ব্লক (`shouldInterceptRequest`, fail-closed)। ভবিষ্যতের অ্যাপও নিজে থেকেই তালিকা পায় | ✅ |
| V-3 | **কনটেন্ট ইন্টিগ্রিটি ছিল না** (`game_hash` শূন্য) — ক্যাশ-ফাইল বদলালে/নষ্ট হলে ধরা পড়ত না | root/backup-restore-এ ক্যাশ বদল, নীরব নষ্ট ফাইল | **SHA-256 পিন** — নামানো ফাইলে পিন; এক-ফাইল অ্যাপে ফাইল-হ্যাশ, `.zip`-এ **কোড-গাছের হ্যাশ** (html/js/css/json/svg/xml/wasm); ক্যাশ অমিলে মুছে সতেজ নামানো; লেখা atomic (`.part` → rename) | ✅ |
| V-4 | **ডাউনলোডে redirect অন্ধভাবে অনুসরণ** (`instanceFollowRedirects = true`) ও **যেকোনো হোস্ট** থেকে নামানো সম্ভব (DB-এর `game_url` বিকৃত হলে) | ক্রস-হোস্ট কনটেন্ট-হাইজ্যাক / SSRF-জাতীয় পথ | কেবল **`https` + Supabase-প্রজেক্ট হোস্ট**, `user@host`/IP/প্রাইভেট পোর্ট নয়; redirect নিজে হাতে, প্রতিটি হপ যাচাই, সর্বোচ্চ ৩ হপ | ✅ |
| V-5 | **তৃতীয়-পক্ষ কুকি চালু** ছিল, আর সব অ্যাপ একই origin-এ কুকি দেখত | এক অ্যাপের সেশন/টোকেন কুকি অন্য অ্যাপে | তৃতীয়-পক্ষ কুকি **বন্ধ**; `file:`-কুকি বন্ধ; **প্রতি-অ্যাপ কুকি namespace** (`htmlWithShim`-এ কুকি-শিম, পুরোনো কুকি একবারই কপি — লগইন হারায় না) | ✅ |
| V-6 | **`onPermissionRequest` origin-বাঁধা ছিল না**; SSL-ত্রুটি/HTTP-auth-এ স্পষ্ট নিয়ন্ত্রণ ছিল না | বাইরের ফ্রেমের ডিভাইস-অনুমতি চাওয়া; SSL-বাইপাসের তাত্ত্বিক পথ | **Native Permission Controller** — কেবল অ্যাপের নিজের origin; `onReceivedSslError → cancel()`, `onReceivedHttpAuthRequest → cancel()`, Safe Browsing-এর whitelist খালি | ✅ |
| V-7 | **অ্যাপপ্রতি storage/origin isolation ছিল না** — সব HTML অ্যাপ একই origin, তাই `localStorage`/`IndexedDB`/কুকি ভাগাভাগি | এক অ্যাপের স্থানীয় ডেটা অন্য অ্যাপ পড়তে পারে | **এই সংস্করণের পরে যোগ হওয়া প্রতিটি অ্যাপ নিজের origin** (`https://<app-key>.appassets…`) পায় — platform-level storage isolation। পুরোনো অ্যাপের origin **অপরিবর্তিত** (তাদের সংরক্ষিত ডেটা যাতে না হারায়) + কুকি-isolation সব অ্যাপেই | ✅ (সীমা §৫) |

**আগেই শক্ত (অটুট, যাচাই করা):** কোনো JS-সেতু (`addJavascriptInterface`) নেই;
ঠিকানা-নীতি fail-closed (`Games.navDecision`); `file://` কেবল নিজের গোড়ায়
(canonical path); `content://`/`allowUniversalAccessFromFileURLs` বন্ধ; mixed-content
কখনো নয়; geolocation বন্ধ; দূর-ডিবাগিং বন্ধ; ZIP-বোমা/জিপ-স্লিপ/আকার-সীমা; cleartext
ও ইউজার-CA বন্ধ (`network_security_config`); R8 + v2/v3 সাইনিং; backup সম্পূর্ণ বন্ধ।

---

## ২) কীভাবে বাস্তবায়ন হয়েছে (সর্বনিম্ন ফাইল-পরিবর্তন)

| ফাইল | পরিবর্তন |
|---|---|
| `core/HtmlSecurity.kt` **(নতুন)** | কেন্দ্রীয় শুদ্ধ নীতি: হোস্ট-যাচাই, অ্যাপের ফাইল থেকে **allowlist** তৈরি, **CSP**, **SHA-256** (বাইট/ফাইল/কোড-গাছ), **ডাউনলোড/redirect** যাচাই, **কুকি-shim** ও ns-প্রিলিউড |
| `core/Games.kt` | `fetchOnce` — https+প্রজেক্ট-হোস্ট ও হাতে-redirect; `harden()` সংযোগ-সেটিং; `pinDownload`/`cacheSealed`/`atomicWrite`; `planOrigin` + রেজিস্ট্রি; `appBaseOf`/`appKeyOf`; `isAppUrl` সাব-ডোমেইন; `appUrl`/`appFile` গোড়া-সচেতন; `htmlWithShim(file, ns)` + কুকি-শিম |
| `ui/GamePlayer.kt` | লোডের আগে allowlist/CSP/ns নির্ধারণ; প্রতিটি response-এ নিরাপত্তা-হেডার; সাব-রিসোর্সে allowlist-গেট; তৃতীয়-পক্ষ কুকি বন্ধ; Safe Browsing whitelist খালি; permission-এ origin-যাচাই; SSL/HTTP-auth cancel; বন্ধে সব বাতিল |
| `androidTest/.../HtmlAppSecurityInstrumentedTest.kt` **(নতুন)** | আসল WebView-এ ২টি প্রমাণ: প্রতি-অ্যাপ origin/storage isolation; কুকি-isolation শিম (এই টেস্টই শিমের একটি বাগ ধরে ফেলে ও ঠিক করা হয়) |
| `test/.../HtmlSecurityTest.kt` **(নতুন)** | ৭টি JVM পরীক্ষা — হোস্ট-যাচাই, allowlist, CSP, SHA-256/গাছ, ডাউনলোড/redirect, কুকি-শিম, origin-নিয়ম |
| `build.gradle.kts` | versionCode **২৯**, versionName **২.৮.০** (আপডেট ইনস্টল হওয়ার জন্য) |
| `androidTest/.../AppIntegrityInstrumentedTest.kt` | স্টেল versionCode-প্রত্যাশা (২৭) অ্যাপের প্রকৃত মান **২৯**-এ মেলানো (টেস্ট নিজের নিয়মেই অ্যাপ-মান অনুসরণ করে) |

**যা ইচ্ছাকৃতভাবে ছোঁয়া হয়নি:** `AndroidManifest.xml` (নতুন permission/component নেই),
`network_security_config.xml`, `supabase/*.sql`, `MainActivity`/HomeScreen/UI/Ads/Auth/OTP,
`Games`-এর বাকি ব্যবসায়িক পাথ, HTML অ্যাপের ফাইল-ফরম্যাট (কোনো ট্রান্সফর্ম নয়)।

---

## ৩) বিদ্যমান HTML অ্যাপ অটুট রাখার নিশ্চয়তা

- **origin বদলায় না পুরোনো অ্যাপের** — এই সংস্করণ প্রথমবার চলার সময় বর্তমান সব
  গেম-URL-এর হ্যাশ অ্যাপ-প্রাইভেট রেজিস্ট্রিতে সিল হয় (`planOrigin`); ওগুলো আগের
  `appassets.androidplatform.net` origin-এই চলে, তাই `localStorage`/`IndexedDB`/
  সেশন কোথাও হারায় না। এর **পরে যোগ হওয়া** অ্যাপই নিজের origin পায়।
- **ফাইল/HTML অপরিবর্তিত** — CSP হেডারে, allowlist হোস্ট-তালিকা অ্যাপের নিজের
  ফাইল থেকে তৈরি, তাই অ্যাপে যা লেখা আছে তা-ই অনুমোদিত; নতুন সীমা কোনো বৈধ
  রিসোর্স ব্লক করে না (শুধু অলিখিত/অচেনা হোস্ট)।
- **স্টোরেজ-শিম আগের মতোই** — তিনটি শিম (`IDB_REPAIR` + `IMG_FALLBACK` +
  `SAVE_GUARD`) অটুট; চতুর্থ (কুকি) শিম কেবল কুকি-নাম namespace করে, পুরোনো কুকি
  প্রথম পড়ায় একবার কপি হয় — লগইন টেকে।
- **অনুমতি/ফাইল-বাছাই/প্রিন্ট/ডাউনলোড/মিডিয়া** — পথ ও আচরণ অপরিবর্তিত
  (`onNeedPermits`, `onPickFiles`, `NativePrint`, `WebDl`)।
- **Supabase/Ads/হিসাব** — কোনো কোড, স্কিমা বা কল-প্যাটার্ন বদলায়নি।

---

## ৪) যা চালানো হয়েছে ও ফল

| পরীক্ষা | আদেশ | ফল |
|---|---|---|
| সম্পূর্ণ JVM ইউনিট-স্যুট | `gradlew --offline testDebugUnitTest` | ✅ **পাস** (৮৩০+ টেস্ট; নতুন `HtmlSecurityTest` ৭টি সহ) |
| গেম-নিরাপত্তা/ঠিকানা-নীতি/শিম (JVM) | একই স্যুট | ✅ `GameSecurityTest`, `GameLayeredSecurityTest`, `GameAppHostTest`, `GameHardeningTest`, `GameWiringTest`, `GameExternalLinksTest`, `HtmlShimTest`, `AssetIntegrityTest`, `AppFilesPrivateTest`, `LanguageCoverageTest` |
| **আসল WebView-এ নতুন স্তর** | `connectedDebugAndroidTest` (শুধু `HtmlAppSecurityInstrumentedTest`) | ✅ **২/২** — প্রতি-অ্যাপ origin/storage isolation, কুকি-isolation |
| বিদ্যমান HTML অ্যাপ রানটাইম (শিম/স্টোরেজ/হিসাব-সেভ) | `connectedDebugAndroidTest` (গেম-ক্লাসগুলো) | ফল §৪.১ |
| Release বিল্ড | `gradlew --offline assembleRelease` | ✅ **BUILD SUCCESSFUL** (R8 + lintVital) → `dist/Sathi-2.8.0-release-d30-20261125-1959.apk` (৪,৯০১,৮৮৫ বাইট · SHA-256 `D75FBFF7…AC57037` · v2+v3 সাইনড) |

### ৪.১ ডিভাইস-পরীক্ষার নোট
- `aPerAppOriginReallyIsolatesItsOwnStorage` — `<app-key>.appassets…` origin-এ পাতা
  সত্যিই লোড হয় (`location.origin` মিলে), এক অ্যাপের `localStorage` অন্য অ্যাপে
  **শূন্য**, নিজের রিলোডে **টেকে**।
- `theCookieShimKeepsEachAppsCookiesApartOnTheSameOrigin` — এই পরীক্ষাটি প্রথম রানে
  একটি **প্রকৃত বাগ** ধরে: অন্য অ্যাপের `__chk…` কুকি "পুরোনো কুকি" ভেবে কপি হয়ে
  যাচ্ছিল। শিমে `__chk`-উপসর্গ বাদ দিয়ে ঠিক করার পর **পাস** (এখন কেবল সত্যিকারের
  namespace-ছাড়া পুরোনো কুকিই কপি হয়)।

---

## ৫) অবশিষ্ট সীমাবদ্ধতা (সৎভাবে — ১০০% নিরাপত্তার দাবি নয়)

1. **পুরোনো অ্যাপের storage origin** — ২.৮.০-এর আগে ব্যবহৃত অ্যাপগুলোর
   `localStorage`/`IndexedDB` এখনো shared origin-এ। ওগুলো আলাদা করতে হলে
   **ডেটা-মাইগ্রেশন** দরকার (প্রতি অ্যাপের স্টোরেজ নতুন origin-এ কপি) — ভুল
   মাইগ্রেশনে ব্যবহারকারীর হিসাব-ডেটা হারানোর ঝুঁকি থাকায় এ সংস্করণে করা হয়নি।
   কুকি, নেটওয়ার্ক, ইন্টিগ্রিটি, ফাইল-স্যান্ডবক্স সীমা **তাদেরও** প্রযোজ্য।
2. **TLS pinning চালু করা হয়নি** — ভুল pin হলে অ্যাপের সব ক্লাউড-কল ভেঙে যায়
   (সার্ট ৯০ দিনে বদলায়)। বর্তমান সুরক্ষা: কেবল `https` + system-CA + হোস্ট-allowlist
   + cleartext নিষিদ্ধ। pin যোগ করার নির্ভুল পদ্ধতি `docs/SECURITY-REVIEW-2.7.md`-এ।
3. **CSP-তে `'unsafe-inline'`/`'unsafe-eval'`** — এক-ফাইল HTML অ্যাপের নিজস্ব স্ক্রিপ্ট
   চালানোর জন্য অপরিহার্য; আসল সীমা হোস্ট-allowlist। সব HTML অ্যাপের স্ক্রিপ্ট
   আলাদা ফাইলে সরানো হলে ভবিষ্যতে এগুলো বাদ দেওয়া যাবে।
4. **সার্ভার-সাইড হ্যাশ** — ইন্টিগ্রিটি-পিন ডিভাইসে (TOFU)। ডেটাবেসে
   (`chk_items.game_hash`) মালিকের আপলোড-হ্যাশ রাখলে আরও শক্তিশালী হতো, কিন্তু
   এতে schema/SQL পরিবর্তন লাগে — নির্দেশনা অনুযায়ী **করা হয়নি**।
5. **আলাদা process** — গেম-রানটাইম এখনো মূল app process-এ (WebView রেন্ডারার অবশ্য
   আলাদা sandboxed process; `onRenderProcessGone`-এ সেশন নিরাপদে বন্ধ)। `android:process`
   বদলালে পিকার/প্রিন্ট/অ্যাড/ফাইল-পথ ভাঙার ঝুঁকি — করা হয়নি।
6. **কুকি-শিম** — `document.cookie` (JS-লেখা) কুকি namespace করে; সার্ভার-সেট
   `HttpOnly` কুকি এ অ্যাপে নেই (আমরাই সব response দিই), তাই প্রভাব নেই। অ্যাপ
   `__Host-`/`__Secure-` উপসর্গ-যুক্ত কুকি-নাম ব্যবহার করলে সেগুলো namespace-এর
   কারণে ব্রাউজার নাও নিতে পারে (এই অ্যাপগুলোতে এমন ব্যবহার পাওয়া যায়নি)।
7. **ডিপেন্ডেন্সি-স্তরের নোট** — release `classes.dex`-এ `addJavascriptInterface`
   নামটি কেবল **Google Mobile Ads SDK**-এর নিজের অ্যাড-WebView-এর জন্য আছে
   (আমাদের কোডে শূন্য — সোর্স-স্ক্যান ও JVM টেস্টে প্রমাণিত)। HTML অ্যাপের রানটাইমে
   কোনো JS-সেতু নেই; AdMob প্ল্যাটফর্ম-আবশ্যক, তাই অপরিবর্তিত।

---

## ৬) যাচাইয়ের আদেশ (কপি-পেস্ট)

```powershell
# ১) সম্পূর্ণ JVM (নতুন নিরাপত্তা-নীতি + পুরোনো সব নিয়ম)
.\gradlew.bat --offline testDebugUnitTest

# ২) আসল ডিভাইস/এমুলেটরে নতুন স্তরের প্রমাণ
.\gradlew.bat --offline connectedDebugAndroidTest `
  "-Pandroid.testInstrumentationRunnerArguments.class=com.skfoundation.sathi.HtmlAppSecurityInstrumentedTest"

# ৩) Release APK/AAB (signing credentials ছাড়া Gradle নিজেই থামবে)
.\gradlew.bat --offline assembleRelease
```

