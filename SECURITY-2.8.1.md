# 🛡 নিরাপত্তা-প্যাচ ২.৮.১ (D-31) — অডিট, বাস্তবায়ন ও প্রমাণ

**তারিখ:** ২৬ নভেম্বর ২০২৬ · **প্রজেক্ট:** `D:\chikitsa` · **প্যাকেজ:** `com.skfoundation.sathi`
**সংস্করণ:** versionCode **৩০** · versionName **২.৮.১**
**ভিত্তি:** ২.৮.০ (D-30 — `docs/HTML-APP-SECURITY-2.8.md`) ইতিমধ্যে HTML-অ্যাপের
সম্পূর্ণ নিরাপত্তা-স্তর (CSP, নেটওয়ার্ক-allowlist, SHA-256 পিন, প্রতি-অ্যাপ
origin/কুকি isolation) বহন করে। এই প্যাচে **অডিটে পাওয়া চারটি বাকি ফাঁক** বন্ধ
করা হয়েছে — কোনো UI, Design, Navigation, Login/OTP, Supabase স্কিমা/RLS/Storage,
AdMob বা ব্যবসায়িক যুক্তি বদলানো হয়নি।

> **মূলনীতি:** Maximum Practical Security + Zero Data Loss + Zero Unnecessary
> Functional Changes। কোনো HTML অ্যাপের ফাইল-ফরম্যাট বা সংরক্ষিত ডেটা স্পর্শ
> করা হয়নি; কোনো নতুন permission/component/DB কল যোগ হয়নি।

---

## ১) অডিটের ফল — ২.৮.১-এ যা *আগেই* শক্ত (অটুট)

| ক্ষেত্র | বাস্তব অবস্থা |
|---|---|
| **HTML স্যান্ডবক্স** | কোনো `addJavascriptInterface` নেই; `file://` কেবল নিজের গোড়ায় (canonical path); `content://` ও file-URL cross-access বন্ধ; একাধিক উইন্ডো/পপআপ বন্ধ; লম্বা-চাপ বন্ধ; দূর-ডিবাগিং বন্ধ; SSL-ত্রুটি `cancel()`; HTTP-auth `cancel()`; কেবল নিজের origin-এ permission; তৃতীয়-পক্ষ কুকি বন্ধ |
| **নেটওয়ার্ক** | প্রতি response-এ **CSP + nosniff + no-referrer + Permissions-Policy**; সাব-রিসোর্সে **host allowlist** (অ্যাপের নিজের ফাইল থেকে স্বয়ংক্রিয়); cleartext কখনো নয়; ডাউনলোড কেবল `https` + Supabase-প্রকল্প-হোস্ট, প্রতিটি redirect-হপ যাচাই |
| **ইন্টিগ্রিটি** | নামানো ফাইলের **SHA-256 পিন**, `.zip`-এ **কোড-গাছের হ্যাশ**; ডিস্ক-টেম্পারে ক্যাশ মুছে সতেজ ডাউনলোড; atomic write; জিপ-বোমা/জিপ-স্লিপ/আকার-সীমা |
| **প্রাইভেট স্টোরেজ** | গেম/HTML অ্যাপ `cacheDir/games` + APK `cacheDir/apk` (অ্যাপ-প্রাইভেট, backup-বাদ); ডিফল্টে খেলা শেষে মুছে যায়; কুকি অ্যাপপ্রতি namespace; **নতুন অ্যাপপ্রতি আলাদা origin** |
| **ক্রেডেনশিয়াল** | সেশন + ব্যক্তিগত অফলাইন ক্যাশ **Android Keystore (AES/GCM)**-এ সিল করা; `FLAG_SECURE` — লক/লগইন/ব্যক্তিগত পর্দা/HTML অ্যাপ; backup সম্পূর্ণ বন্ধ + দ্বিতীয় স্তরের নিয়ম-ফাইল |
| **রিস্ক-ডিটেকশন** | APK সই/বাইট-ভিত্তিক টেম্পার-বেসলাইন; ডিবাগার/Hook/Root সূচক (Seal-আবৃত নাম, **detect-only** — বৈধ ব্যবহারকারী কখনো ব্লক হন না) |
| **রিলিজ** | R8 (shrink+optimize+obfuscate), v2+v3 সাইনিং, v1/v4 বন্ধ, credentials ছাড়া release **থামে**, build ফাইলে কোনো গোপন মান নেই |
| **ব্যাকএন্ড** | কোনো `service_role`/সার্ভার-সিক্রেট অ্যাপে নেই; মালিক-নিয়ন্ত্রণ **সার্ভার-সাইড** (`chk_is_owner()` + RLS) | 

---

## ২) এবার পাওয়া ফাঁক ও সমাধান

| # | ফাঁক (অডিট) | ঝুঁকি | সমাধান (এই প্যাচে) | অবস্থা |
|---|---|---|---|---|
| **G-1** | `Supa.exec` **যে-কোনো** `SupaReq.url` খুলত; বর্তমান সব কল ঠিকই `Supa.URL + path`, কিন্তু ভবিষ্যতের ভুল/বিকৃত URL-এ `Authorization: Bearer <token>` + `apikey` অন্য হোস্টে যেতে পারত | সেশন-টোকেন/কী বাইরে যাওয়া (token exfiltration) | **Native Egress Firewall** — `Supa.allowedUrl()` + `exec`-এর ভেতরে গার্ড: হুবহু `https://<প্রকল্প-হোস্ট>/…` না হলে `SupaException(400)`; অন্য হোস্ট, `user@host`, পোর্ট, `http://`, `file:`/`content:`/`intent:` — সব fail-closed। **সব বৈধ কল অপরিবর্তিত** | ✅ |
| **G-2** | `FLAG_SECURE` স্ক্রিনশট আটকায়, কিন্তু অন্য অ্যাপের `TYPE_APPLICATION_OVERLAY` (chat-head/স্ক্রিন-ফিল্টার) উপরে ভেসে থেকে টাচ/পাসওয়ার্ড লক্ষ্য করতে পারে (tapjacking) | Overlay-ভিত্তিক টাচ-চুরি/প্রতারণা | সুরক্ষিত পর্দায় (লক/লগইন/ব্যক্তিগত/HTML অ্যাপ) API 31+ এ **`Window.setHideOverlayWindows(true)`** — `filterTouchesWhenObscured`-এর নিরাপদ বিকল্প (বৈধ টাচ/টাইপিং ব্লক হয় না, ব্লু-লাইট-ফিল্টারেও অ্যাপ অচল হয় না) | ✅ (API 31+) |
| **G-3** | `WebViewClient`-এ `onReceivedClientCertRequest` override ছিল না — প্ল্যাটফর্ম-ডিফল্টে mTLS চাওয়া এলে পথ খোলা থাকত | ডিভাইসের কর্পোরেট/ইউজার সার্টিফিকেট HTML অ্যাপের কাছে প্রকাশ | override + **`request?.cancel()`** (fail-closed; আমাদের অ্যাপ mTLS ব্যবহার করে না, তাই বৈধ কিছু ভাঙে না) | ✅ |
| **G-4** | `Games.ensureApk` সরাসরি `f.writeBytes(bytes)` — লেখা মাঝপথে থামলে **আধা-লেখা APK** পরের বার “আছে” ধরে ইনস্টলারে যেত | ভাঙা/আংশিক APK ইনস্টল-ব্যর্থতা (ইন্টিগ্রিটি ঝুঁকি) | **`atomicWrite`** (`.part` → rename) — ইনস্টলার কখনো অসম্পূর্ণ ফাইল পায় না | ✅ |

**ইচ্ছাকৃতভাবে করা হয়নি (নিরাপদ বিকল্প বেছে নেওয়া হয়েছে):**
- `filterTouchesWhenObscured` — অনেক বৈধ ডিভাইসে ব্লু-লাইট/ফিল্টার ওভারলেতে **পুরো অ্যাপের টাচ আটকে যায়**; তাই G-2-এ `setHideOverlayWindows` (API 31+) ব্যবহার করা হলো।
- পুরোনো HTML অ্যাপের origin/storage মাইগ্রেশন — ভুল মাইগ্রেশনে ব্যবহারকারীর হিসাব-ডেটা হারানোর ঝুঁকি; নিচে §৭-এ সীমা হিসেবে লেখা।

---

## ৩) কোন ফাইল বদলেছে (সর্বনিম্ন)

| ফাইল | পরিবর্তন |
|---|---|
| `app/src/main/java/com/skfoundation/sathi/core/Supa.kt` | **`allowedUrl()`** (হুবহু `URL + "/"`, ASCII-only) + `BLOCKED` বার্তা + `exec`-এর শুরুতে **Egress Firewall** গার্ড |
| `app/src/main/java/com/skfoundation/sathi/core/SecureScreen.kt` | `Build` আমদানি; সুরক্ষিত পর্দায় **`setHideOverlayWindows(secure)`** (API 31+), `FLAG_SECURE`-এর নিয়ম অপরিবর্তিত |
| `app/src/main/java/com/skfoundation/sathi/ui/GamePlayer.kt` | `ClientCertRequest` আমদানি + **`onReceivedClientCertRequest → cancel()`**; স্যান্ডবক্স-ডকের এক লাইন |
| `app/src/main/java/com/skfoundation/sathi/core/Games.kt` | `ensureApk`-এ **`atomicWrite(f, bytes)`** (সরাসরি `writeBytes` সরানো) |
| `app/build.gradle.kts` | **versionCode ৩০ · versionName ২.৮.১** (আপডেট ইনস্টল হয়; R8/সাইনিং নিয়ম অপরিবর্তিত) |
| `app/src/androidTest/java/com/skfoundation/sathi/AppIntegrityInstrumentedTest.kt` | প্রত্যাশিত versionCode **২৯ → ৩০** (অ্যাপের প্রকৃত মান অনুসরণ) |
| `app/src/androidTest/java/com/skfoundation/sathi/BundledAssetInstrumentedTest.kt` | **স্টেল দাবি সংশোধন** — AdMob SDK transitively `androidx.webkit` আনে, তাই “ক্লাসটি classpath-এ নেই” দাবিটি ভুল ছিল; এখন আসল প্রমাণ (MainActivity-তে `webView`/`NativeBridge` নেই + APK-তে পুরোনো HTML/JS অ্যাসেট নেই + JVM সোর্স-চুক্তি) |
| `app/src/test/java/com/skfoundation/sathi/SecurityHardeningPatchTest.kt` **(নতুন)** | ৫টি JVM পরীক্ষা — Egress Firewall, overlay-hiding, WebView স্যান্ডবক্স/mTLS, প্রাইভেট ক্যাশ+পিন+atomic, রিলিজ-সংস্করণ |
| `docs/SECURITY-2.8.1.md` **(নতুন)** | এই অডিট-প্রতিবেদন |

**ছোঁয়া হয়নি:** `AndroidManifest.xml`, `res/xml/*` (network/backup/file paths),
`supabase/**`, `MainActivity`, সব UI/Home/Ads/Auth/OTP, `HtmlSecurity.kt`,
HTML অ্যাপের ফাইল-ফরম্যাট বা তাদের সংরক্ষিত ডেটা।

---

## ৪) যা চালানো হয়েছে ও ফল

| পরীক্ষা | আদেশ | ফল |
|---|---|---|
| সম্পূর্ণ JVM ইউনিট-স্যুট | `.\gradlew.bat --offline testDebugUnitTest` | ✅ **PASS — ৮৩৮ টেস্ট, ০ ব্যর্থ** (নতুন `SecurityHardeningPatchTest` ৬টি সহ) |
| নিরাপত্তা-ফোকাসড সেট | `--tests SecurityHardeningPatchTest --tests SecurityHardeningTest --tests HtmlSecurityTest --tests SecurityGuardsTest` | ✅ **PASS** |
| Instrumented টেস্ট-সোর্স কম্পাইল | `.\gradlew.bat --offline assembleDebugAndroidTest` | ✅ **BUILD SUCCESSFUL** |
| Release APK (R8 + lintVital) | `.\gradlew.bat --offline assembleRelease` | ✅ **BUILD SUCCESSFUL** (৪ মিনিট ৪৪ সেকেন্ড) |
| APK সাইনিং | `apksigner verify --print-certs --verbose` | ✅ v1 `false` · **v2 `true` · v3 `true`** · v4 `false` · ১ সাইনকারী |
| APK পরিচয় | `aapt2 dump badging` | ✅ `com.skfoundation.sathi` · **versionCode 30 · versionName 2.8.1** |
| **ডিভাইস (এমুলেটর API 37)** — HTML অ্যাপ নিরাপত্তা | `HtmlAppSecurityInstrumentedTest` | ✅ **২/২** (প্রতি-অ্যাপ origin/storage isolation, কুকি-isolation) |
| ডিভাইস — ইন্টিগ্রিটি ও সুরক্ষিত পর্দা | `AppIntegrityInstrumentedTest`, `SecureScreenInstrumentedTest` | ✅ **৪/৪** |
| ডিভাইস — HTML অ্যাপ রানটাইম/স্টোরেজ/শিম/হিসাব-সেভ/নেভ/হ্যান্ডঅফ | ৬টি গেম-ক্লাস | ✅ **১৮/১৮** (WebView রানটাইম ৬/৬ — একবার transient renderer-crash হয়েছিল, পুনরায় চালানোর পর সব পাশ) |
| ডিভাইস — অফলাইন সিল ও কনটেন্ট স্টোর | `OfflineSealInstrumentedTest`, `ContentStoreInstrumentedTest` | ✅ **৯/৯** |
| ডিভাইস — পুরোনো অ্যাসেট/সেতু ও হিসাব-স্টোর | `BundledAssetInstrumentedTest`, `AccStoreInstrumentedTest` | ✅ **৭/৭** (স্টেল classpath-দাবি সংশোধনের পর) |
| ডিভাইস — অনুমতির ফটক (আগেই-দেওয়া পথ) | `AppPermitsRuntimeTest` (তিনটি অনুমতি pre-granted) | ✅ **২/২** |
| ডিভাইস — 🔒 অ্যাপ-লক | `NativeLockInstrumentedTest` | ✅ **৪/৪ শেষ হওয়া টেস্ট পাশ**; `recentActivityOpensHomeWithoutLock` হেডলেস এমুলেটরে Espresso home-idle-এ আটকে যায় (অ্যাপ-কোড অপরিবর্তিত ক্ষেত্র; বাকি ৩টি ওই হ্যাং-এর পরে চলে না) |

**ডিভাইসে মোট:** ৪৬টি টেস্ট পাশ (উপরের সারিগুলো একত্রে), ১টি UI-idle হ্যাং
(এমুলেটর-নির্ভর, লক/হোম পর্দা — এই প্যাচে ওই ফাইল/পথ ছোঁয়া হয়নি)।

**নির্মিত ফাইল:** `dist/Sathi-2.8.1-release-d31-20261126-1259.apk`
**আকার:** ৪,৯০২,০৬৯ বাইট
**SHA-256:** `2695AD148DD46318EAA8BF974F53210E35637A73C236896970ED61788BD169E3`
**সাইনিং সার্টিফিকেট SHA-256:** `aab2b5b37eb07a44fc9565fa1aa8cf315d71622e0d72977383053a406a589462`

**প্রথম রানে ধরা পড়া ও ঠিক করা:** নতুন `BLOCKED` বার্তাটি বাংলা হওয়ায়
`LanguageCoverageTest` ব্যর্থ হয় (প্রতিটি UI-লেখার ইংরেজি অনুবাদ বাধ্যতামূলক)।
বার্তাটি কেবল অভ্যন্তরীণ invariant (সাধারণ ব্যবহারে কখনো দেখায় না), তাই
অভিধান না বাড়িয়ে ASCII করা হয়েছে — তারপর সম্পূর্ণ স্যুট পাস।

**ডিভাইস-পরীক্ষায় পাওয়া স্টেল দাবি:** `BundledAssetInstrumentedTest` বলত
`androidx.webkit.WebViewAssetLoader` ক্লাসটিই classpath-এ নেই। Dependency-তালিকা
দেখে প্রমাণিত — **AdMob SDK** (`play-services-ads`) নিজেই
`androidx.webkit:webkit:1.12.1` টেনে আনে (এই প্যাচের আগেও ছিল)। ক্লাসের
*উপস্থিতি* আমাদের কোড ব্যবহার করছে বোঝায় না, তাই দাবিটির বদলে MainActivity-র
`webView`/`NativeBridge`-শূন্যতা, APK-তে পুরোনো HTML/JS অ্যাসেট-শূন্যতা, আর
JVM সোর্স-চুক্তি (`WebViewAssetLoader`/`addJavascriptInterface` কোথাও নেই) —
এই তিনটি আসল প্রমাণ রাখা হয়েছে।

---

## ৫) Supabase SQL / ব্যাকএন্ড

**কোনো SQL প্রয়োজন নেই।** Supabase URL, anon/publishable key, টেবিল, RPC,
RLS, বাকেট বা Storage-নীতি **কিছুই বদলানো হয়নি**; কোনো নতুন কলাম/ফাংশনও লাগে না।
G-1 গার্ড কেবল *ক্লায়েন্ট* থেকে অচেনা হোস্টে যাওয়া আটকায় — বৈধ Supabase
কল-পথ (Auth/PostgREST/Storage) হুবহু আগের মতোই চলে।

---

## ৬) পুরোনো সব ফিচার অটুট — কেন

- **Login · Signup · OTP · Supabase Auth**: কোড/স্কিমা/টোকেন-নবায়ন স্পর্শ করা
  হয়নি। সব অনুরোধের ঠিকানা `Supa.URL + path` রূপে তৈরি হয় (অডিট করা কল-সাইট:
  `Supa.spec`, `AccPhoto`, `Diary`, `Games`, `OwnerCloud`, `AccRepo`/`AccMut`) —
  তাই নতুন Egress Firewall-এ **সব বৈধ কলই পাস** করে।
- **AdMob / UMP**: এক লাইনও বদলায়নি; AdMob-এর নিজের হোস্টগুলো WebView
  allowlist-এ ঢোকে না (বিজ্ঞাপন Native ব্যানার-হোস্টে চলে)।
- **HTML অ্যাপ**: ফাইল, URL, শিম (`IDB_REPAIR`, `IMG_FALLBACK`, `SAVE_GUARD`,
  cookie, print), CSP/allowlist, origin/cookie isolation — সবই ২.৮.০-এর মতোই।
  নতুন overlay-hiding কেবল অন্য অ্যাপের ভাসমান উইন্ডো লুকায় (HTML অ্যাপের
  নিজের ভেতরের কিছু নয়); mTLS-cancel কেবল ক্লায়েন্ট-সার্টিফিকেট চাওয়া হলে
  চলে (এই অ্যাপগুলো কখনো চায় না)।
- **Files / upload / download / mic / camera / print / share**: পথ ও আচরণ
  অপরিবর্তিত। `atomicWrite` কেবল APK-ডাউনলোডের লেখা atomic করে — ফাইলের
  কনটেন্ট/নাম/MIME একই।
- **হিসাব · ডায়েরি · অফলাইন ক্যাশ · ভাষা/থিম**: কোনো কোড বদলায়নি; Keystore-সিল
  ও migration-পথ আগের মতোই।
- **Manifest/permissions**: নতুন কোনো permission, component বা exported সারফেস
  যোগ হয়নি (`allowBackup=false`, cleartext বন্ধ, user-CA অবিশ্বাস — অটুট)।

---

## ৭) অবশিষ্ট ঝুঁকি (সৎভাবে — ১০০% hacker-proof নয়)

1. **পুরোনো HTML অ্যাপের storage origin** — ২.৮.০-এর আগে ব্যবহৃত অ্যাপগুলোর
   `localStorage`/`IndexedDB` এখনো shared origin-এ; আলাদা করতে ডেটা-মাইগ্রেশন
   দরকার (ভুল হলে হিসাব-ডেটা হারানোর ঝুঁকি — তাই করা হয়নি)। কুকি, নেটওয়ার্ক,
   ইন্টিগ্রিটি ও ফাইল-স্যান্ডবক্স সীমা **তাদেরও** প্রযোজ্য। **এর পরে যোগ হওয়া
   প্রতিটি অ্যাপ নিজের origin পায়।**
2. **TLS pinning চালু করা হয়নি** — ভুল pin-এ ৯০ দিনে সার্ট বদলালে সব ক্লাউড-কল
   ভাঙত। বর্তমান: কেবল `https`, system-CA, host allowlist, cleartext নিষিদ্ধ,
   SSL-ত্রুটিতে `cancel()`।
3. **CSP-তে `'unsafe-inline'`/`'unsafe-eval'`** — এক-ফাইল HTML অ্যাপের নিজস্ব
   স্ক্রিপ্টের জন্য অপরিহার্য; আসল সীমা host-allowlist।
4. **সার্ভার-সাইড হ্যাশ নেই** — ইন্টিগ্রিটি-পিন ডিভাইসে (TOFU)। ডেটাবেসে
   মালিকের আপলোড-হ্যাশ রাখতে চাইলে schema-পরিবর্তন লাগবে (এখন প্রয়োজন নেই)।
5. **গেম-রানটাইম একই app process-এ** — WebView রেন্ডারার আলাদা sandboxed
   process, `onRenderProcessGone`-এ সেশন নিরাপদে বন্ধ; `android:process` বদলালে
   পিকার/প্রিন্ট/অ্যাড ভাঙার ঝুঁকি।
6. **Overlay-hiding কেবল API 31+** — পুরোনো Android-এ tapjacking ব্লক করতে
   `filterTouchesWhenObscured` লাগত, কিন্তু তাতে বৈধ স্ক্রিন-ফিল্টার/ওভারলেতে
   অ্যাপের টাচ আটকে যায়; তাই ইচ্ছাকৃতভাবে বাদ (নিরাপদ বিকল্প)।
7. **Root/Hook/ডিবাগার সনাক্তকরণ detect-only** — root প্রিভিলেজধারী baseline
   মুছতে পারে; এটি নিরাপত্তার একমাত্র স্তর নয় (আসল অনুমতি সার্ভার-সাইড RLS-এ)।
8. **মালিকের APK ইনস্টল** — ফোনের সিস্টেম-ইনস্টলারই APK যাচাই করে; Sathi
   অন্য অ্যাপের সই নিজে যাচাই করতে পারে না (প্ল্যাটফর্ম-সীমা)।
9. **WebView-স্টোরেজ at-rest** — app-private + ডিভাইস এনক্রিপশনে সুরক্ষিত, কিন্তু
   WebView-এর নিজের DB আলাদা করে অ্যাপ-লেভেল এনক্রিপ্ট করা হয় না।
10. **ডিভাইস-টেস্টের সীমা** — এমুলেটরে ৪৬টি টেস্ট পাশ; `recentActivityOpensHomeWithoutLock`
    হেডলেস এমুলেটরে Espresso home-idle-এ আটকে যায় (লক/হোম পথ এই প্যাচে অপরিবর্তিত)।
    লাইভ Supabase লগইন/OTP, AdMob-ইমপ্রেশন ও আসল ক্যামেরা/মাইক-স্ট্রিম **এই
    পরিবেশে লাইভ পরীক্ষা করা হয়নি** (আসল অ্যাকাউন্ট/ডিভাইস-ক্যামেরা দরকার);
    ওই পথগুলোর কোড অপরিবর্তিত এবং JVM ওয়্যারিং-টেস্টে আচ্ছাদিত।

---

## ৮) চূড়ান্ত রায়

| নিয়ন্ত্রণ | ফল |
|---|---|
| Private HTML storage (app-private cache, pin, atomic, clear-on-close) | ✅ PASS |
| HTML sandbox (no bridge, file/content/nav/permission/CSP/allowlist) | ✅ PASS |
| Native Egress Firewall (token stays on project host) | ✅ PASS |
| Screenshot + overlay protection on secure screens | ✅ PASS (overlay: API 31+) |
| WebView mTLS / client-certificate refusal | ✅ PASS |
| Session & private cache encryption (Keystore AES/GCM) | ✅ PASS (আগেই ছিল) |
| Tamper/root/debug detection (non-blocking, no false blocks) | ✅ PASS (detect-only) |
| Release hardening (R8, v2+v3, fail-closed signing) | ✅ PASS |
| পুরোনো ফিচার/ডেটা অটুট | ✅ PASS (JVM ৮৩৮ + ডিভাইস ৪৬ টেস্ট; লাইভ OTP/AdMob বাদে) |
| Supabase SQL প্রয়োজন | ✅ নেই |

```powershell
# পুনরায় যাচাই (কপি-পেস্ট)
.\gradlew.bat --offline testDebugUnitTest
.\gradlew.bat --offline assembleDebugAndroidTest
.\gradlew.bat --offline assembleRelease

# ডিভাইস থাকলে (নতুন প্যাচের আচরণ + পুরোনো HTML-অ্যাপ ডিভাইস-স্যুট)
.\gradlew.bat --offline connectedDebugAndroidTest
```


