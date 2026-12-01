# 🛡 SATHI ২.৮.৩ (D-33) — নিরাপত্তার শেষ তিনটি কাজ

**তারিখ:** ২৬ নভেম্বর ২০২৬ · **প্যাকেজ:** `com.skfoundation.sathi`
**সংস্করণ:** versionCode **৩২** · versionName **২.৮.৩**
**ভিত্তি:** ২.৮.২ (D-32) অপরিবর্তিত; UI/Design/Button/Navigation/Login/Signup/
OTP/Supabase/AdMob/Database/Business Logic-এ **কোনো পরিবর্তন নেই**।

> এই সংস্করণে কেবল তিনটি কাজ: (১) Storage Isolation আরও কঠিন (ডেটা অটুট),
> (২) নতুন ও আপডেট হওয়া HTML অ্যাপে **Server-Signed Manifest বাধ্যতামূলক**,
> (৩) CSP Hardening (hash + nonce, `unsafe-inline`/`unsafe-eval` কমানো)।
> কোনো ডেটা মোছা হয় না, কোনো HTML অ্যাপের কার্যক্রম বদলায় না, কোনো SQL লাগে না।

---

## ১) Storage Isolation+ (পুরোনো ডেটা অক্ষত রেখে আরও কঠিন)

২.৮.২-এর namespace-শিম অপরিবর্তিত; তার উপরে **তিনটি নতুন স্তর** —
সবই `try/catch`-এ মোড়া, কোনো JS-সেতু নেই, কোনো ডেটা মোছে না:

| নতুন স্তর | আচরণ |
|---|---|
| **ক্রস-অ্যাপ IndexedDB** | অন্য অ্যাপের namespace-নাম (`__chk…`) `indexedDB.open`/`deleteDatabase`-এ এলে সেটি **নিজের namespace-এ সরানো হয়** — অন্য অ্যাপের DB খোলা/মোছা আর সম্ভব নয় (আগে ওই নাম হুবহু চলে যেত) |
| **`indexedDB.databases()`** | তালিকা থেকে অন্য অ্যাপের নতুন (namespaced) DB **বাদ** যায়; legacy DB-র নাম আগের মতোই দেখা যায় (`databases()` না থাকলে কিছুই বদলায় না) |
| **Storage event** | অন্য অ্যাপের prefixed key-র `storage` ইভেন্ট (আর তার `newValue`!) আর পৌঁছায় না; নিজের key ইভেন্টে **আগের (unprefixed) নামেই** দেখায়; legacy key-র ইভেন্ট আগের মতোই (`addEventListener`/`removeEventListener`/`window.onstorage` — তিন পথেই) |

**শূন্য-ডেটা-ক্ষতি প্রমাণ:**
- legacy key/DB/cache-র **নাম বা মান কখনো বদলানো/মোছা হয় না** (আগের মতোই
  প্রথম পড়ায় own namespace-এ **কপি** হয়, legacy অটুট = backup)।
- `Games.STORAGE_ISO_SHIM`-এ legacy key কেবল **নিজে claim করা** হলে মোছে
  (`claimed(...)`); শিমের এই নীতি অপরিবর্তিত (`Security283Test` যাচাই করে)।
- rollback: `html_storage_isolation_v1=false` → শিম কিছুই করে না (আগের storage
  হুবহু)। কোনো UI/বাটন নেই — দরকার হলে ডায়াগনস্টিক/ডেভেলপার থেকে সুইচ।

**সীমা (সৎ):** legacy (শিম-পূর্ব) `localStorage` key-গুলো এখনো সব অ্যাপে
দেখা যায় — সেগুলো মুছলে/লুকালে পুরোনো অ্যাপের ডেটা/আচরণ ভাঙত। **নতুন**
সব key/DB/cache/ইভেন্ট আলাদা; আর ২.৮.৩-এর বাধ্যতামূলক সাইন থাকায় অবিশ্বস্ত
অ্যাপ-কোডই আর ঢুকতে পারে না।

---

## ২) Mandatory Digital Signature (নতুন + আপডেটে বাধ্যতামূলক)

`.sig` (companion signed manifest) একই বাকেটে — ডাউনলোড-পথ অপরিবর্তিত।

| অবস্থা | আচরণ (২.৮.৩) |
|---|---|
| কনটেন্ট **অপরিবর্তিত** (আগে গৃহীত pin-ই মিলে যায়) | যাচাই লাগে না, নেট-কলও নয় |
| **নতুন অ্যাপ** (২.৮.৩-এর snapshot-এ নেই, আগে নামেনি) | `.sig` **বাধ্যতামূলক**; না থাকলে/ভুল হলে **নিরাপদে বাতিল** |
| **আপডেট** (আগে নামানো অ্যাপের কনটেন্ট বদলেছে) | `.sig` **বাধ্যতামূলক**; না থাকলে/ভুল হলে বাতিল |
| **পুরোনো অ্যাপের প্রথম ইনস্টল** (snapshot-এ আছে, pin নেই) | আগের TOFU — পুরোনো অ্যাপ আটকায় না (backward compatibility) |
| একবার signed-যাচাই হওয়া অ্যাপ | `.sig` হারালে/ভুল হলে **downgrade বন্ধ** (আগের মতোই) |
| rollback | `html_signature_enforce_v1=false` → হুবহু ২.৮.২-এর নীতি |

> 🩹 **২.৮.৬ সংশোধন (D-36):** “নতুন/আপডেট অ্যাপে `.sig` বাধ্যতামূলক” নীতিটি
> মালিক প্যানেলের আপলোডের সঙ্গে মেলেনি — ওই আপলোড `.sig` তৈরি করে না, তাই
> **প্রতিটি নতুন গেম/অ্যাপ** ডাউনলোডের সময় `LOAD_FAIL` (“ইন্টারনেট দেখে আবার
> চেষ্টা করুন”) পেত। এখন: `.sig` **থাকলে** যাচাই বাধ্যতামূলক, **না থাকলে**
> TOFU (SHA-256 pin, ২.৮.২-এর মতো), আর signed→unsigned downgrade কখনোই নয়।
> বিস্তারিত: `docs/FIX-2.8.6-NEW-APP-LOAD.md`।

- **snapshot** (`sig_baseline_v1`): ২.৮.৩ প্রথমবার চলার সময় ডিভাইসে-জানা
  অ্যাপগুলোর key একবার লিখে রাখা হয়; তালিকা এখনো না-এলে `isGrandfathered`
  **compatibility-first** (কোনো পুরোনো অ্যাপ অকারণে আটকায় না)।
- **Reject নিরাপদ:** নামানো বাইট কেবল মেমোরিতে; বাতিল হলে কিছুই ডিস্কে লেখা
  হয় না, cache-এ থাকা **আগের কপি অটুট** — অ্যাপ চলতেই থাকে।
- manifest-যাচাই আগের মতোই: ECDSA P-256 + SHA-256, embedded public-key,
  `sha256`+`bytes` মিল, `keyId`। **নতুন:** অজানা `"v"` (≠1) সরাসরি বাতিল।

## ৩) CSP Hardening (hash + nonce; unsafe-* যতটা সম্ভব কম)

| স্তর | কী বদলাল |
|---|---|
| **hash-নীতির কভারেজ** | HTML মন্তব্য (`<!-- … -->`) থাকলেই কঠোর নীতি বাদ পড়ত; এখন মন্তব্যের ভেতরের অংশ **বাদ দিয়ে** প্রকৃত inline `<script>`-এর SHA-256 বের হয় — তাই আরও অ্যাপ hash-নীতিতে ঢোকে (অসম্পূর্ণ মন্তব্য/অচেনা nonce হলে আগের CSP-ই) |
| **nonce** | প্রতি-সেশনে `SecureRandom` nonce (২৪ অক্ষর, base64url); ইনজেক্ট করা শিম-স্ক্রিপ্টে `nonce="…"` বসে ও **কঠোর CSP-তে `'nonce-…'`** অনুমোদিত হয়। hash-ই প্রধান (কনটেন্ট-বাঁধা, বেশি কঠোর); nonce দ্বিতীয় অনুমোদন |
| **`script-src-attr 'none'`** | অ্যাপে কোনো inline `on…=`, `javascript:`, `srcdoc`, `setAttribute('on…')`, `el.onclick = …` **এবং** কোনো CDN/remote script না থাকলে — hash-অযোগ্য পুরোনো পেজেও attr-নীতি বসে (রানটাইমে handler ঢোকানো বন্ধ)। সন্দেহ হলেই আগের CSP (fail-safe; পুরোনো WebView ডিরেক্টিভটি উপেক্ষা করে = হুবহু আগের আচরণ) |
| **style-src** | আগের মতোই `'unsafe-inline'` — inline `style="…"` ছাড়া অ্যাপের চেহারা/লেআউট ভাঙত |
| **অপরিবর্তিত** | `object-src 'none'`, `base-uri 'self'`, `frame-ancestors 'none'`, host-allowlist, `upgrade-insecure-requests`, `'wasm-unsafe-eval'` |

**আসল হিসাব-অ্যাপ (১.৩ MB) অপরিবর্তিত:** সেখানে inline handler (১২) +
`document.write` (৬) আছে — তাই সে **আগের CSP-ই** পায় (কোনো hash/attr/nonce
জোর করা হয় না); `Security283Test` হুবহু এটিই প্রমাণ করে।

---

## ৪) পরিবর্তিত ফাইল

| ফাইল | পরিবর্তন |
|---|---|
| `core/Games.kt` | `STORAGE_ISO_SHIM`-এ ক্রস-অ্যাপ IndexedDB + `databases()` ফিল্টার + storage-ইভেন্ট isolation; `signatureEnforced`/`sigBaseline`/`isGrandfathered` + `verifySigned`-এ বাধ্যতামূলক নীতি; `shimTag(ns, iso, nonce)` ও `htmlWithShim(file, ns, iso, nonce)` |
| `core/HtmlSecurity.kt` | **মন্তব্য-সচেতন** `strictInlineHashes(html, nonce)`; `csp(...)`-এ `attrNone`+`nonce` (ডিফল্ট = পুরোনো আউটপুট); `attrNoneSafe(root)`; `validNonce`/`newNonce` |
| `core/HtmlSignature.kt` | manifest-এর অজানা `"v"` (≠1) বাতিল |
| `ui/GamePlayer.kt` | attr-নীতি ব্যাকগ্রাউন্ডে একবার; প্রতি-সেশনে nonce + শিম-ট্যাগে nonce; পেজ-ভিত্তিক CSP (strict = hash+nonce, legacy = attr-নীতি যোগ্য হলে) |
| `app/src/test/.../Security283Test.kt` **(নতুন)** | ১০টি JVM পরীক্ষা (মন্তব্য/hash, attr-নীতি, nonce, শিম-চুক্তি, আসল হিসাব-ফাইল, manifest `v`, enforcement-চুক্তি) |
| `app/src/androidTest/.../HtmlStorageCsp283InstrumentedTest.kt` **(নতুন)** | ২টি আসল-WebView পরীক্ষা (ক্রস-অ্যাপ IndexedDB/storage-ইভেন্ট; hash+nonce ও attr-নীতির রানটাইম প্রমাণ) |
| `build.gradle.kts`, `AppIntegrityInstrumentedTest.kt`, `SecurityHardeningPatchTest.kt` | version **৩২ / ২.৮.৩** |
| `docs/SECURITY-2.8.3.md`, `verify/d33/D33-SECURITY-2.8.3.md` **(নতুন)** | এই রিপোর্ট |

**ছোঁয়া হয়নি:** `AndroidManifest.xml`, `res/xml/*`, `supabase/**`, `MainActivity`,
UI/Home/Ads/Auth/OTP/হিসাব/ডায়েরি, `tools/HtmlSign.java` (মালিকের টুল অপরিবর্তিত)।

---

## ৫) পরীক্ষার ফল

| পরীক্ষা | ফল |
|---|---|
| সম্পূর্ণ JVM ইউনিট-স্যুট | ✅ **PASS — ৮৫৬/৮৫৬, ০ ব্যর্থ** (`Security283Test` ১০টি সহ) |
| Device (এমুলেটর API 37) — ২.৮.৩ নতুন | ✅ **২/২** (`HtmlStorageCsp283InstrumentedTest`) |
| Device — ২.৮.২-এর HTML নিরাপত্তা পুনরায় | ✅ `HtmlStorageCspInstrumentedTest` ৩/৩, `HtmlAppSecurityInstrumentedTest` ২/২ |
| Device — হিসাব/স্টোরেজ/শিম/রানটাইম | ✅ `HisabAppSave` ৩/৩, `GameStorage` ২/২, `GameShimDelivery` ৫/৫, `GameWebRuntime` ৬/৬ |
| Device — ইন্টিগ্রিটি/সিকিউর-স্ক্রিন/নেভ | ✅ `AppIntegrity` ৩/৩ (versionCode **32**), `SecureScreen` ১/১, `GameNav` ১/১, `NativeLock` ৬/৬ |
| Device — সম্পূর্ণ connectedDebugAndroidTest | **৬৩ টেস্ট, ৫৯ পাস · ৪ ব্যর্থ** — চারটিই **পূর্ব-বিদ্যমান** (নিচে) |
| Release build (R8 + lintVital) | ✅ **BUILD SUCCESSFUL** (৭ মিনিট ১৩ সেকেন্ড) |
| APK সাইনিং | ✅ v1 false · **v2 true · v3 true** · v4 false · ১ সাইনকারী |
| APK পরিচয় | ✅ `com.skfoundation.sathi` · **versionCode 32 · versionName 2.8.3** |

**পূর্ব-বিদ্যমান ৪টি ব্যর্থতা (এই প্যাচে তৈরি নয়):**
- `AccAdvanceClickInstrumentedTest` ×৩ — «খাতা (লেজার)» সিড করা ক্যাশ-সেশনেও
  দেখা যায় না (এমুলেটর/E2E-ডেটা-নির্ভর; `dist/REPORT-D8.md`: “৬ ব্যর্থ …
  ১ `AccAdvanceClick`, যেটি **baseline-কোডেও ব্যর্থ**”)।
- `HomeActionsInstrumentedTest` ×১ — «🤝 সাথী» হোম-হেডার Espresso-তে
  দেখা যায় না (`dist/REPORT-2.6.0.md`-এ **একই ব্যর্থতা** নথিভুক্ত)।

**APK:** `dist/Sathi-2.8.3-release-d33-20261126-1538.apk`
**আকার:** ৪,৯১০,৬৬১ বাইট
**SHA-256:** `0D77A0529E6D4312F0D8ED2302B660A880EE587F07516A8E00606F6085206F7A`
**সাইনিং সার্ট SHA-256:** `aab2b5b37eb07a44fc9565fa1aa8cf315d71622e0d72977383053a406a589462`

---

## ৬) Supabase / SQL

**কোনো SQL বা ব্যাকএন্ড-পরিবর্তন নেই — চ্যাটে দেওয়ার মতো কিছু নেই।**
signed manifest আগের মতোই একই বাকেটের companion `.sig` ফাইল; `chk-games`-এ
`application/json`/`application/octet-stream` MIME আগেই অনুমোদিত। নতুন
কোনো টেবিল/RPC/কলাম/নীতি লাগে না। OTP/Login/Supabase কোড ছোঁয়া হয়নি।

---

## ৭) অবশিষ্ট ঝুঁকি (সৎ)

1. **legacy localStorage key** (শিম-পূর্ব) এখনো সব অ্যাপে দেখা যায় — লুকালে
   পুরোনো অ্যাপের ডেটা/আচরণ ভাঙত; তাই ইচ্ছাকৃতভাবে রাখা হয়েছে।
2. **Sub-frame**: শিম কেবল **মূল-ফ্রেমের** HTML-এ বসে (fetch-করা HTML
   টেম্পলেট নষ্ট না করতে)। একই-origin `iframe`-এর ভেতর থেকে শিম-পূর্ব
   raw API ব্যবহারের তত্ত্বীয় পথ আছে — বাধ্যতামূলক সাইন থাকায় অবিশ্বস্ত
   অ্যাপ-কোডই ঢুকতে পারে না।
3. **`style-src 'unsafe-inline'`** অপরিহার্য (inline `style="…"`); inline
   handler-থাকা পুরোনো অ্যাপে `'unsafe-inline'`/manifest-অনুমোদিত
   `'unsafe-eval'` আগের মতোই থাকে — না হলে হিসাব/গেম অ্যাপ ভাঙত।
4. **attr-নীতি** কেবল প্রমাণিত-নিরাপদ অ্যাপে; CDN-লাইব্রেরি/`el.onclick =`
   থাকলে বসে না (fail-safe)। পুরোনো WebView (CSP3 নেই) ডিরেক্টিভটি উপেক্ষা
   করে → হুবহু আগের আচরণ।
5. **সাইন বাধ্যতামূলক**: নতুন/আপডেট অ্যাপে `.sig` না থাকলে অ্যাপ খুলবে না
   (মালিককে `tools/HtmlSign.java` দিয়ে সাইন করে একই পাথে আপলোড করতে হবে)।
   জরুরি প্রয়োজনে `html_signature_enforce_v1=false` (ডায়াগনস্টিক)।
6. লাইভ Supabase/OTP/AdMob এই পরিবেশে লাইভ পরীক্ষা করা হয়নি (আসল
   অ্যাকাউন্ট/ডেটা দরকার); কোড/স্কিমা অপরিবর্তিত, বিদ্যমান টেস্ট পাস।

---

## ৮) মালিকের জন্য (নতুন/আপডেট অ্যাপ)

```powershell
# ১) আপডেট/নতুন অ্যাপ সাইন করুন (ফাইলের পাশে .sig তৈরি হয়)
java tools/HtmlSign.java "$env:USERPROFILE\Chikitsa-Signing\html-signing-private.pem" "D:\app\my-app.zip"
#    --strict = অ্যাপ eval-free (CSP unsafe-eval বাদ) | --legacy = unsafe-eval রাখো

# ২) my-app.zip এবং my-app.zip.sig — দুটোই একই বাকেট/পথে আপলোড করুন
```
> ⚠️ `.sig` না দিলে **নতুন অ্যাপ ও আপডেট** আর চলবে না (এটাই উদ্দেশ্য)।
> পুরোনো, আগে থেকে চলা অ্যাপ আগের মতোই চলবে (cache/TOFU compatibility)।

