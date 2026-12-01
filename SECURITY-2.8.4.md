# 🛡 SATHI ২.৮.৪ (D-34) — বাকি নিরাপত্তা-ফাঁক বন্ধ

**তারিখ:** ২৬ নভেম্বর ২০২৬ · **প্যাকেজ:** `com.skfoundation.sathi`
**সংস্করণ:** versionCode **৩৩** · versionName **২.৮.৪**
**ভিত্তি:** ২.৮.৩ (D-33) অপরিবর্তিত; UI/Design/Button/Navigation/Login/Signup/
OTP/Supabase/AdMob/Database/Business Logic-এ **কোনো পরিবর্তন নেই**।

> এই সংস্করণে **আরও আটটি ফাঁক** বন্ধ করা হয়েছে — দুটিই সবচেয়ে গুরুত্বপূর্ণ:
> (১) ব্যক্তিগত ফাইলের ডাউনলোড-পথ **সেশন-টোকেন অন্য হোস্টে পাঠাতে পারত**,
> (২) মালিকের APK **কোনো যাচাই ছাড়াই** ইনস্টলারে যেত। কোনো ডেটা মোছা হয় না,
> কোনো নতুন অনুমতি/লাইব্রেরি/টেবিল/RPC লাগে না, আর **বাড়তি নেটওয়ার্ক-খরচ শূন্য**
> (নতুন/বদলানো APK-তে একবার ঐচ্ছিক `.sig`-চেক ছাড়া)।

---

## ১) অডিটে যা পাওয়া গেল (সত্য, কোড-প্রমাণিত)

| # | ফাঁক | ঝুঁকি | সমাধান (এই প্যাচে) |
|---|---|---|---|
| **V-1** | `Downloads.personalOk()` কেবল **পথের গড়ন** দেখত (`/storage/v1/object/…/<আমার-uid>/…`), **হোস্ট নয়**। তাই `https://evil.example/storage/v1/object/public/chk-diary/<আমার-uid>/x.jpg`-ও “নিজের ফাইল” বলে গ্রাহ্য হত, আর `Downloads.saveUrl(withAuth = true)` ওই ঠিকানায় `apikey` + **সেশন-টোকেন** পাঠাত; `instanceFollowRedirects = true` থাকায় redirect-এও যেত। | 🔴 **সেশন-টোকেন বাইরে যাওয়া** (account takeover-এর পথ) | `personalOk`/`publishedOk` এখন **https + হুবহু নিজের প্রকল্প-হোস্ট + default port + `user@` নয়**; `saveUrl`-এ **Egress Firewall** (`HtmlSecurity.downloadAllowed`), redirect **প্রতি হপে যাচাই** (`instanceFollowRedirects = false`), আর `%2e%2e`-ডিকোড-যাচাই। `Supa.exec`-এর ২.৮.১ নীতির হুবহু সমান। |
| **V-2** | `DiaryStore.bytesFor()` পথ `http…` হলে সেটিকেই টোকেন-সহ খুলত (redirect-ও অন্ধভাবে)। | 🔴 টোকেন-বহির্গমন (একই শ্রেণি) | একই Egress gate + প্রতিটি redirect-হপ যাচাই + আকার-সীমা। বাইরের পথ এখন “ফাইল নেই” (fail-closed)। |
| **V-3** | `Games.ensureApk()` নামানো বাইট **যাচাই ছাড়াই** `cache/apk`-এ লিখে ইনস্টলারে দিত। বাকেট/পথ/সারি কোনোভাবে বদলালে ব্যবহারকারী **ক্ষতিকর/ভাঙা APK** ইনস্টল করতে পারতেন। | 🟠 মাঝারি-উচ্চ (malware install) | নতুন **`core/ApkGuard`** — Android-এর নিজের `PackageManager`: বৈধ APK? সাইন-করা? নিজের প্যাকেজ নয়? আগের **সাইন-সার্ট একই**? `.sig` থাকলে **ECDSA P-256** যাচাই; একবার `.sig` যাচাই হলে **signed→unsigned downgrade বন্ধ**। বাতিল হলে ফাইল মুছে `SupaException` (ইনস্টলার কিছুই পায় না)। `MainActivity.installApk`-এ **ইনস্টলারের ঠিক আগে দ্বিতীয় যাচাই**। |
| **V-4** | HTML অ্যাপ `blob:`/`data:` ডাউনলোডে **`.apk`** তৈরি করে `Downloads/Sathi/`-এ সংরক্ষণ করাতে পারত → ব্যবহারকারী হাতে ইনস্টল করলে malware-চেইন। | 🟠 মাঝারি | `Downloads.installable()` (শুদ্ধ) — APK/APKS/XAPK/APKM ও APK-MIME সনাক্ত; `GamePlayer`-এর **দুই** সেভ-পথেই বন্ধ (`data:` + `blob:`)। মালিকের APK আলাদা, যাচাই-করা পথেই যায়। |
| **V-5** | `Images.fetch()` **যেকোনো স্কিম** (`file:`/`content:`/`http:`) খুলত, আর `readBytes()` **সীমাহীন** ছিল → লোকাল ফাইল-পড়া/OOM-DoS; `DiaryEditor.cacheUrl()`-ও অসীম ও অচেনা হোস্টে যেত। | 🟡 কম-মাঝারি | ছবি **https-only** + `Downloads.readLimited` (২৫ MB); ডায়েরি-ফাইল **নিজের প্রকল্প-হোস্ট** + ২০০ MB-সীমা, redirect বন্ধ। |
| **V-6** | অ্যাপ-লকের ১০ মিনিটের ঘড়ি **ডিভাইসের সময়** দেখে; তারিখ/সময় পেছিয়ে দিলে লক এড়ানো যেত। | 🟡 কম-মাঝারি (physical bypass) | `AppLock.clockWentBack()` — ২ মিনিটের বেশি ঘড়ি পেছনে গেলে (সেশন থাকলে) **লক চাওয়া হয়**; স্বাভাবিক NTP-সংশোধন ও সামনের দিকের হিসাব অটুট। |
| **V-7** | `OwnerCloud.cloudSig()` raw `HttpURLConnection` ব্যবহার করত — `Supa.allowedUrl`-এর গেট ছাড়া, আর GET-এ redirect চালু। | 🟡 কম | `Supa.allowedUrl(req.url)` গার্ড + redirect বন্ধ। |
| **V-8** | `HtmlSecurity.downloadAllowed()`-এ নিয়ন্ত্রণ-অক্ষর/দৈর্ঘ্য-যাচাই ছিল না; `Games.externalAllowed()`-ও control-char/দৈর্ঘ্য দেখত না। | 🟡 কম (defence-in-depth) | দুই জায়গায়ই **নিয়ন্ত্রণ-অক্ষর/অ-ASCII ও দৈর্ঘ্য-সীমা** (হেডার/URI-লুকানো প্রতিরোধ)। |

**এক নজরে:** `Downloads`/`DiaryStore`/`Games`/`OwnerCloud` — টোকেন-বহনকারী **সব**
HTTP-পথ এখন একই “শুধু নিজের প্রকল্প-হোস্ট (https)” নীতিতে; redirect প্রতিটি
হপে যাচাই; প্রতিটি পড়া আকার-সীমায় বাঁধা।

---

## ২) APK-ফটক কীভাবে কাজ করে (নতুন `core/ApkGuard.kt`)

| ধাপ | যা দেখা হয় | না মিললে |
|---|---|---|
| ১ | `PackageManager.getPackageArchiveInfo` — ফাইলটি সত্যিই APK, প্যাকেজ-নাম আছে | `INVALID` (ভাঙা/ভুয়া ফাইল) |
| ২ | `signingInfo` (API 28+) / `signatures` (API 24-27) — অন্তত একটি সাইন-সার্ট | `UNSIGNED` |
| ৩ | প্যাকেজ-নাম = `com.skfoundation.sathi` কি না (নিজেকে বদলে দেওয়া) | `SELF` |
| ৪ | আগে যাচাই হওয়া **একই প্যাকেজের সাইন-সার্ট** একই কি না | `REPACKAGED` |
| ৫ | `<file>.apk.sig` থাকলে **ECDSA P-256 + SHA-256** (`sha256`+`bytes` মিল) | `SIGNATURE` |
| ৬ | আগে `.sig` যাচাই হয়েছিল, এখন `.sig` নেই/ভুল | `DOWNGRADE` |

- **প্রথম ইনস্টল = কোনো বাধা নয়** (কোনো সাইন-পিন নেই) — বৈধ মালিক-আপলোড অকারণে
  আটকায় না। ফাইলটি একবার যাচাই হলেই ওই প্যাকেজের সাইন ডিভাইসে **পিন** হয়ে যায়;
  এরপর অন্য সাইনে (রিপ্যাক) “আপডেট” **চলে না**।
- **`.sig` ঐচ্ছিক:** থাকলে প্রথম ইনস্টলও **শতভাগ** মালিকের কী-তে বাঁধা। সাইন করা:
  ```powershell
  java tools/HtmlSign.java "$env:USERPROFILE\Chikitsa-Signing\html-signing-private.pem" "D:\app\my-shop.apk"
  # → my-shop.apk.sig তৈরি হবে; .apk ও .sig — দুটোই একই বাকেট/পথে আপলোড করুন
  ```
- **খরচ শূন্য:** হুবহু একই APK-বাইট আগে যাচাই হয়ে থাকলে কোনো দ্বিতীয় যাচাই/নেট-কল
  হয় না; `.sig` শুধু **নতুন/বদলানো** ফাইলে একবার (≤ ৬৪ KB) চাওয়া হয়।
- **Rollback (UI-হীন, ডায়াগনস্টিক):** `html_app_security` prefs →
  `apk_guard_v1=false` (পুরো ফটক বন্ধ) · `apk_signer_pin_v1=false` (কেবল সাইন-পিন বন্ধ)।

---

## ৩) পরিবর্তিত ফাইল

| ফাইল | পরিবর্তন |
|---|---|
| `core/ApkGuard.kt` **(নতুন)** | `Facts`/`Reject`, শুদ্ধ `decide()`, `signersMatch()`, ডিভাইস-স্তরের `facts()`/`verify()`/`recheck()`, বাংলা বার্তা, rollback-সুইচ |
| `core/Games.kt` | `ensureApk`-এ `ApkGuard.isVerified` (ক্যাশ) + `ApkGuard.verify` (নতুন কপি; বাতিলে ফাইল মুছে `SupaException`); নতুন `apkManifest()` (`<file>.apk.sig`); `externalAllowed`-এ control-char/দৈর্ঘ্য-সীমা |
| `core/HtmlSignature.kt` | `manifestUrlForApk()` — `.apk`-র companion manifest; `manifestUrlFor()` **হুবহু আগের মতোই** |
| `core/Downloads.kt` | `personalOk`/`publishedOk` — https + প্রকল্প-হোস্ট + port/userinfo/decoded-traversal যাচাই; `saveUrl`-এ Egress gate + হাতে-redirect + `readLimited()`; `installable()`; `Result.Package` + বার্তা |
| `core/DiaryStore.kt` | `bytesFor` — Egress gate + হাতে-redirect + আকার-সীমা |
| `core/AppLock.kt` | `CLOCK_BACK_MS` + `clockWentBack()`; `lockShouldShow`-এ ঘড়ি-পেছানো নিয়ম |
| `core/OwnerCloud.kt` | `cloudSig` — `Supa.allowedUrl` + redirect বন্ধ |
| `core/HtmlSecurity.kt` | `downloadAllowed`-এ নিয়ন্ত্রণ-অক্ষর/অ-ASCII ও দৈর্ঘ্য-সীমা |
| `ui/GamePlayer.kt` | `data:` ও `blob:` — দুই সেভ-পথেই `Downloads.installable` ফটক |
| `ui/Images.kt` | https-only + `Downloads.readLimited` (২৫ MB) |
| `ui/DiaryEditor.kt` | পুরোনো `cacheUrl` — প্রকল্প-হোস্ট + আকার-সীমা + redirect বন্ধ |
| `MainActivity.kt` | `installApk`-এ **ইনস্টলারের আগে** `ApkGuard.recheck` |
| `app/build.gradle.kts` | versionCode **৩৩** · versionName **২.৮.৪** |
| `res/raw/lang_en.txt` | নতুন ৪টি বার্তার ইংরেজি অনুবাদ |
| `app/src/test/.../Security284Test.kt` **(নতুন)** | ১০টি JVM পরীক্ষা |
| `app/src/androidTest/.../ApkGuardInstrumentedTest.kt` **(নতুন)** | ৩টি আসল-ডিভাইস পরীক্ষা |
| `SecurityHardeningPatchTest`, `AppIntegrityInstrumentedTest` | সংস্করণ-প্রত্যাশা ৩৩/২.৮.৪ |

**ছোঁয়া হয়নি:** `AndroidManifest.xml`, `res/xml/*`, `supabase/**` (কোনো SQL নেই),
UI/লেআউট/লেখা, Auth/OTP/AdMob, ব্যবসায়িক যুক্তি, HTML অ্যাপের ফাইল-ফরম্যাট বা
তাদের সংরক্ষিত ডেটা।

---

## ৪) ক্যাশ করা APK-ও যাচাই-করা (upgrade-পথ বন্ধ)

`Games.ensureApk` আগে ক্যাশে ফাইল থাকলেই সেটি ফেরত দিত — অর্থাৎ **২.৮.৪-এর আগে
নামানো (যাচাই-না-করা) কপি** ইনস্টলারে যেতে পারত। এখন `ApkGuard.isVerified()`
(নেট-কল নেই, কেবল SHA-256-তুলনা) প্রমাণ না দিলে ফাইলটি মুছে **সতেজ কপি**
আনা হয়, আর সেটিই পুরো যাচাই-চেইন পায়। ফলে “যাচাই হয়নি এমন APK কখনো
ইনস্টলারে যায় না” — এটি একটি invariant।

---

## ৫) পরীক্ষার ফল

| পরীক্ষা | ফল |
|---|---|
| সম্পূর্ণ JVM ইউনিট-স্যুট | ✅ **PASS — ৮৬৬/৮৬৬, ০ ব্যর্থ** (`Security284Test` ১০টি সহ) |
| Device (এমুলেটর API 37) — নতুন APK-ফটক | ✅ **৩/৩** (`ApkGuardInstrumentedTest`) |
| Device — ইন্টিগ্রিটি (versionCode 33) | ✅ **৩/৩** (`AppIntegrityInstrumentedTest`) |
| Device — HTML অ্যাপ origin/cookie isolation | ✅ **২/২** (`HtmlAppSecurityInstrumentedTest`) |
| Device — storage/CSP ২.৮.৩ পুনরায় | ✅ **২/২** (`HtmlStorageCsp283InstrumentedTest`) |
| Device — আসল হিসাব-অ্যাপ সেভ/শিম | ✅ **৩/৩** (`HisabAppSaveInstrumentedTest`) |
| Device — শিম-বিতরণ (৫) | ✅ **৫/৫** (`GameShimDeliveryInstrumentedTest`) |
| Release build (R8 + lintVital) | ✅ **BUILD SUCCESSFUL** (৬ মিনিট ১৬ সেকেন্ড) |
| APK সাইনিং | ✅ v1 false · **v2 true · v3 true** · v3.1 false · v4 false · ১ সাইনকারী |
| APK পরিচয় | ✅ `com.skfoundation.sathi` · **versionCode 33 · versionName 2.8.4** |
| Release DEX-এ ফটক আছে? | ✅ `classes.dex`-এ `apk_guard_v1`, `apk_signer_pin_v1`, `getPackageArchiveInfo`, `apk_manifest_` |
| Instrumented সোর্স কম্পাইল | ✅ `assembleDebugAndroidTest` BUILD SUCCESSFUL |

**APK:** `dist/Sathi-2.8.4-release-d34-20261126-1707.apk`
**আকার:** ৪,৯১২,৫০৯ বাইট
**SHA-256:** `D44B0BAC779857AB8F0DE0A331EEC9D21620BDA132698410B7D6B5DBC54D50266`
**সাইনিং সার্ট SHA-256:** `aab2b5b37eb07a44fc9565fa1aa8cf315d71622e0d72977383053a406a589462`

---

## ৬) অবশিষ্ট ঝুঁকি (সৎ — “১০০% hacker-proof” কোনো অ্যাপেই সম্ভব নয়)

1. **প্রথম ইনস্টলের APK** — ডিভাইসে ওই প্যাকেজের আগের সাইন না থাকলে সাইন-পিন
   কাজ শুরু করে *পরে*; প্রথমবার **শতভাগ** মালিকের কী-তে বাঁধতে `.apk.sig`
   লাগবে (একই টুল)। `.sig` ছাড়া স্ট্রাকচার+সাইন যাচাই তবু কার্যকর।
2. **সার্ভার-সাইড হ্যাশ/সাইন** — ডেটাবেসে মালিকের আপলোড-হ্যাশ রাখলে আরও
   শক্তিশালী হতো; স্কিমা-পরিবর্তন লাগত (এখন প্রয়োজন নেই)।
3. **TLS pinning** চালু করা হয়নি — ভুল pin-এ সার্ট-বদলে সব ক্লাউড-কল ভাঙত;
   বর্তমান: https-only, system-CA, host-allowlist, SSL-ত্রুটিতে `cancel()`।
4. **Root/Hook/ডিবাগার সনাক্তকরণ detect-only** — আসল অনুমতি সার্ভার-সাইড RLS-এ।
5. **legacy HTML অ্যাপের shared origin/storage** (২.৮.০-পূর্ব) — সরালে
   হিসাব-ডেটা হারানোর ঝুঁকি, তাই অপরিবর্তিত; নতুন সব অ্যাপ আলাদা origin পায়।
6. **`Device`-পরীক্ষার সীমা** — `NativeLockInstrumentedTest` এই রানে সম্পূর্ণ হয়নি
   (এমুলেটরের UI-idle-এ আটকে যায় — D-31 রিপোর্টে একই পূর্ব-বিদ্যমান হ্যাং
   নথিভুক্ত; `AppLock`-এর শুদ্ধ নিয়ম JVM-টেস্টে যাচাই করা)। লাইভ
   Supabase/OTP/AdMob ও আসল APK-ইনস্টলেশন এই পরিবেশে লাইভ চালানো হয়নি।

---

## ৭) মালিকের জন্য (একবার)

```powershell
# (ঐচ্ছিক, সম্পূর্ণ সুরক্ষা) নতুন/আপডেট APK আগে সাইন করুন
java tools/HtmlSign.java "$env:USERPROFILE\Chikitsa-Signing\html-signing-private.pem" "D:\app\my-shop.apk"
# → my-shop.apk.sig তৈরি হবে; .apk ও .sig একই বাকেট/পথে আপলোড করুন
```
> `.sig` না দিলেও ইনস্টল চলবে (স্ট্রাকচার + সাইন-পিন + পুনঃযাচাই), কিন্তু
> প্রথম ইনস্টল মালিকের কী-তে বাঁধা থাকবে না।


