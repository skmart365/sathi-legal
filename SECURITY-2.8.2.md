# 🛡 SATHI ২.৮.২ (D-32) — তিনটি নিরাপত্তা-কাজের বাস্তবায়ন

**তারিখ:** ২৬ নভেম্বর ২০২৬ · **প্যাকেজ:** `com.skfoundation.sathi`
**সংস্করণ:** versionCode **৩১** · versionName **২.৮.২**
**ভিত্তি:** ২.৮.১ (D-31) অপরিবর্তিত; UI/Design/Navigation/Login/OTP/Supabase/
AdMob/Database/Business Logic-এ **কোনো পরিবর্তন নেই**।

> এই সংস্করণে কেবল তিনটি কাজ: (১) Legacy HTML Storage Isolation,
> (২) Server-Signed HTML Verification, (৩) CSP Hardening। কোনো SQL/স্কিমা
> পরিবর্তন লাগে না; কোনো HTML অ্যাপের ফাইল-ফরম্যাট বা সংরক্ষিত ডেটা মোছা হয় না।

---

## ১) Legacy HTML Storage Isolation

**সমস্যা:** ২.৮.০-এর আগে যোগ হওয়া HTML অ্যাপগুলো একই origin
(`appassets.androidplatform.net`) ব্যবহার করে — তাই তাদের `localStorage`/
`sessionStorage`/IndexedDB/CacheStorage একে অপরের সাথে ভাগাভাগি ছিল।

**সমাধান (non-destructive namespace শিম):**

| স্টোরেজ | আচরণ |
|---|---|
| `localStorage` / `sessionStorage` | প্রতি-অ্যাপ prefix `__chk<ns>_`; প্রথম **পড়ায়** legacy মান own namespace-এ **কপি** হয়; `setItem` prefixed; `removeItem`/`clear` কেবল নিজের (+ claimed) key; legacy key **কখনো নিজে থেকে মোছে না** |
| IndexedDB | **আগে থেকে থাকা (legacy) DB-র নাম বদলায় না** — ওগুলোতে হাত দিলে ডেটা হারানোর ঝুঁকি; `indexedDB.databases()` দিয়ে পুরোনো নাম own-রেজিস্ট্রিতে লিপিবদ্ধ হয়, আর **নতুন** DB-ই `__chk<ns>_` নাম পায়। `deleteDatabase`-ও একই ম্যাপিং |
| CacheStorage | `caches.open(name)` → `__chk<ns>_name`; legacy cache থাকলে তার **কপি** হয় (legacy অটুট); `has/keys/delete` namespace-সচেতন। `caches.match` ইচ্ছাকৃতভাবে **আগের মতোই** (service-worker offline lookup ভাঙে না) |
| Cookie | আগের namespace শিম + **নতুন migration marker** — logout-এ মুছে ফেলা কুকি আর legacy থেকে ফিরে আসে না |

**Backup ও Rollback (zero data loss):**
- কোনো destructive migration নেই — legacy key/DB/cache **অটুট** থাকে (এটাই backup)।
- `Games.storageIsolationEnabled(ctx)` (pref `html_storage_isolation_v1`, ডিফল্ট `true`)।
  `false` করলে শিম কিছুই করে না → পুরোনো storage হুবহু আগের মতো (rollback)।
  কোনো UI/বাটন বদলায়নি; দরকার হলে ডেভেলপার/ডায়াগনস্টিক থেকে সুইচ করা যায়।
- শিম কোনো নেটওয়ার্ক-কল করে না, কোনো JS-সেতু নেই; প্রতিটি অংশ `try/catch`।

**সীমা (সৎ):** পুরোনো IndexedDB/localStorage-এর *নাম* বদলানো হয়নি, তাই
legacy ডেটা এখনো shared (আগের মতোই); **নতুন** ডেটা/DB/cache আলাদা হয়।
IndexedDB-র নাম জোর করে বদলালে ব্যবহারকারীর হিসাব-ডেটা হারানোর ঝুঁকি ছিল —
তাই “safe alternative” বেছে নেওয়া হয়েছে।

---

## ২) Server-Signed HTML Verification

**পদ্ধতি:** SHA-256 TOFU-র পাশাপাশি **ECDSA P-256 + SHA-256** ডিজিটাল-সাইন।
অ্যাপ-ফাইলের পাশে একই বাকেটে `<file>.sig` (JSON envelope) থাকলে:

```json
{"v":1,"keyId":"sathi-html-1","payload":"<base64url>","sig":"<base64url-DER>"}
```
`payload` = `{"v":1,"sha256":"…","bytes":1234,"issued":…,"allowEval":false}`।

- **Trust anchor:** অ্যাপে embedded পাবলিক-কী ([`HtmlSignature.PUBLIC_KEY_B64`]);
  প্রাইভেট-কী কেবল মালিকের কাছে — `%USERPROFILE%\Chikitsa-Signing\html-signing-private.pem`
  (প্রজেক্টের বাইরে; `.gitignore`-এ `*.pem`) + `keystore/html-signing-private.pem.pub`।
- **বর্তমান Supabase ডাউনলোড-পথ অটুট:** manifest একই বাকেটের companion ফাইল;
  কোনো নতুন টেবিল/RPC/কলাম/SQL নেই। `chk-games`-এ `application/json`/`octet-stream`
  MIME আগেই অনুমোদিত।
- **Fallback:** `.sig` না থাকলে আগের TOFU (পুরোনো অ্যাপ ভাঙে না)।
- **Downgrade বন্ধ:** একবার signed-যাচাই হওয়া অ্যাপের `.sig` হারালে/ভুল হলে
  নতুন আপডেট **বাতিল** (`Games.verifySigned` → `LOAD_FAIL`)।
- **নেটওয়ার্ক-খরচ:** ফাইল-হ্যাশ আগের পিনের সঙ্গে হুবহু মিললে manifest আর
  নামানো হয় না — প্রথম ইনস্টল/আপডেটে-ই যাচাই।
- **CSP override:** manifest-এ `allowEval` থাকলে সেটিই অ্যাপের eval-নীতি
  (owner-নিশ্চিত), না থাকলে কোড-স্ক্যান।

**মালিকের ব্যবহার (একবার সেটআপ):**
```powershell
# ১) (ঐচ্ছিক) নতুন কী — পুরোনো কী হারালে/rotate করতে
java tools/HtmlSign.java --keygen "$env:USERPROFILE\Chikitsa-Signing\html-signing-private.pem"

# ২) অ্যাপ আপলোডের আগে সাইন (ফাইলের পাশে .sig তৈরি হয়)
java tools/HtmlSign.java "$env:USERPROFILE\Chikitsa-Signing\html-signing-private.pem" "D:\app\my-app.zip"
#    --strict  = অ্যাপ eval-free (CSP unsafe-eval বাদ)
#    --legacy  = unsafe-eval চালু রাখো

# ৩) my-app.zip এবং my-app.zip.sig — দুটোই একই বাকেট/পথে আপলোড করুন
```
> ⚠️ `keystore/` gitignored; প্রাইভেট-কী আলাদা জায়গায় ব্যাকআপ রাখুন।
> কী rotate করলে নতুন পাবলিক-কী অ্যাপে embed করতে হবে (নতুন বিল্ড)।

---

## ৩) CSP Hardening

দুটি স্বাধীন স্তর — কোনোোটিই জোর করে অ্যাপ ভাঙে না:

1. **`unsafe-eval` বাদ (প্রমাণিত হলে):** অ্যাপের সব টেক্সট-ফাইলে `eval(`,
   `new Function`, `setTimeout("…")` ইত্যাদি **নেই** এবং কোনো **বাইরের CDN
   script/import** নেই — কেবল তখনই `'unsafe-eval'` বাদ; বদলে
   `'wasm-unsafe-eval'` (WebAssembly অটুট)। CDN-লাইব্রেরি থাকলে রক্ষণশীলভাবে
   eval রাখা হয় (লাইব্রেরি নিজে eval ব্যবহার করতে পারে)।
2. **Hash-based inline `script-src`:** পেজে কোনো inline `on…=` handler,
   `javascript:` URL, `srcdoc`, `document.write`, `createElement('script')`,
   HTML comment, বা runtime-এ `setAttribute('on…')` না থাকলে এবং সব inline
   script-এর SHA-256 বের করা গেলে — `script-src 'self' 'sha256-…' …` +
   `script-src-attr 'none'` (`'unsafe-inline'` বাদ)। নাহলে **পুরোনো CSP**
   (inline handler-থাকা হিসাব/গেম অ্যাপ অটুট)।
3. **style-src** আগের মতোই `'unsafe-inline'` — inline `style="…"` attribute
   সাধারণ HTML অ্যাপে সর্বত্র; বাদ দিলে চেহারা/লেআউট ভাঙত।
4. সব রূপে `object-src 'none'`, `base-uri 'self'`, `frame-ancestors 'none'`,
   host-allowlist, `upgrade-insecure-requests` অপরিবর্তিত।

পেজ-ভিত্তিক হিসাব `GamePlayer.cspForPage()`-এ (শিম-সহ served বাইটের হ্যাশ),
ফল ক্যাশ করা; ইন্টারসেপ্ট-থ্রেড-নিরাপদ।

---

## ৪) পরিবর্তিত ফাইল

| ফাইল | পরিবর্তন |
|---|---|
| `core/HtmlSecurity.kt` | কঠোর/সামঞ্জস্যপূর্ণ `csp(...)` overload, SHA-256 base64/hash, `scriptPolicyOf`, `strictInlineHashes`; cookie **migration marker** (logout-resurrection বন্ধ) |
| `core/Games.kt` | `STORAGE_ISO_SHIM` (localStorage/sessionStorage/IndexedDB/CacheStorage), `storageIsolationEnabled` rollback-সুইচ, `verifySigned` (signed manifest), `cspPolicyOf`, `shimTag/htmlWithShim(iso=…)` |
| `core/HtmlSignature.kt` **(নতুন)** | ECDSA P-256 manifest parse/verify, embedded trust-key, manifest URL, base64url |
| `ui/GamePlayer.kt` | সেশন-প্রস্তুতিতে script-নীতি + isolation; পেজ-ভিত্তিক hash-CSP; সেশন-রিসেট |
| `tools/HtmlSign.java` **(নতুন)** | মালিকের কী-জেনারেশন + `.sig` সাইনিং টুল |
| `app/src/test/.../Security282Test.kt` **(নতুন)** | ৮টি JVM পরীক্ষা (CSP/hash/signature/shim/tool-fixture) |
| `app/src/androidTest/.../HtmlStorageCspInstrumentedTest.kt` **(নতুন)** | ৩টি আসল-WebView পরীক্ষা (localStorage isolation, cookie non-resurrection, hash-CSP/eval/legacy fallback) |
| `app/src/test/assets/hisab.html.sig` **(নতুন)** | আসল টুল দিয়ে সাইন করা fixture |
| `build.gradle.kts`, `AppIntegrityInstrumentedTest.kt` | version **31 / 2.8.2** |
| `docs/SECURITY-2.8.2.md` **(নতুন)** | এই রিপোর্ট |

**ছোঁয়া হয়নি:** `AndroidManifest.xml`, `res/xml/*`, `supabase/**`, `MainActivity`,
UI/Home/Ads/Auth/OTP/হিসাব/ডায়েরি — কিছুই নয়।

---

## ৫) পরীক্ষার ফল

| পরীক্ষা | ফল |
|---|---|
| সম্পূর্ণ JVM ইউনিট-স্যুট | ✅ **PASS — ৮৪৬/৮৪৬, ০ ব্যর্থ** (`Security282Test` ৮টি সহ) |
| Device (এমুলেটর API 37) — নতুন ২.৮.২ | ✅ **৩/৩** (localStorage isolation; cookie logout; hash-CSP/eval-block/legacy fallback) |
| Device — হিসাব/স্টোরেজ/শিম | ✅ **১০/১০** (`HisabAppSave` ৩, `GameStorage` ২, `GameShimDelivery` ৫) |
| Device — WebView runtime | ✅ **৬/৬** |
| Device — HTML security/integrity/assets | ✅ **৮/৮** |
| Device — চূড়ান্ত কোডে নতুন+হিসাব+HTML সিকিউরিটি পুনরায় | ✅ **৮/৮** |
| Release build (R8 + lintVital) | ✅ **BUILD SUCCESSFUL** |
| APK সাইনিং | ✅ v1 false · **v2 true · v3 true** · v4 false · ১ সাইনকারী |
| APK পরিচয় | ✅ `com.skfoundation.sathi` · **versionCode 31 · versionName 2.8.2** |

**APK:** `dist/Sathi-2.8.2-release-d32-20261126-1431.apk`
**আকার:** ৪,৯০৮,৫৯৭ বাইট
**SHA-256:** `4DB26AD354E8F1D40E2F3DF279154E636351A47619A6A3C2C18068C508603B29`
**সাইনিং সার্ট SHA-256:** `aab2b5b37eb07a44fc9565fa1aa8cf315d71622e0d72977383053a406a589462`

---

## ৬) Supabase / SQL

**কোনো SQL বা ব্যাকএন্ড-পরিবর্তন নেই।** signed manifest একই বাকেটের companion
`.sig` ফাইল; `chk-games`-এ `application/json`/`application/octet-stream` MIME
আগেই অনুমোদিত; `chk-media`-তে MIME-সীমা নেই। কোনো নতুন টেবিল/RPC/কলাম লাগে না।

---

## ৭) অবশিষ্ট ঝুঁকি (সৎ)

1. **Legacy IndexedDB/cache নাম** ইচ্ছাকৃতভাবে বদলানো হয়নি (ডেটা-হারানোর ঝুঁকি);
   পুরোনো ডেটা আগের মতোই shared, **নতুন** DB/cache আলাদা। পুরোনো
   `localStorage` key enumeration-এ এখনো দৃশ্যমান (সামঞ্জস্য), তবে নিজের
   key-গুলো prefixed ও অন্য অ্যাপের নতুন key দেখা যায় না।
2. `indexedDB.databases()` resolve হওয়ার আগে খোলা DB legacy হিসেবে চিহ্নিত হয়;
   ফলে startup-এ তৈরি নতুন DB আলাদা নাও হতে পারে (safe side)।
3. `caches.match` আগের মতোই global — service-worker offline lookup ভাঙে না;
   `caches.open` namespace/copy করা, তাই নতুন cache আলাদা।
4. **CSP:** `style-src 'unsafe-inline'` অপরিহার্য (inline style attribute);
   inline `on…=` handler-থাকা অ্যাপ আগের CSP-ই পায়; CDN-লাইব্রেরি থাকলে
   রক্ষণশীলভাবে `'unsafe-eval'` রাখা হয়। Nonce ব্যবহার করা হয়নি (hash-ই
   নির্বাচিত, ফাইল-বদল ছাড়া)।
5. **Signed manifest:** `.sig` না-থাকা পুরোনো অ্যাপ TOFU-তেই চলে; মালিককে
   সাইন করে একই পাথে আপলোড করতে হবে। প্রাইভেট-কী হারালে নতুন অ্যাপ সাইন করা
   যাবে না (কী rotate করলে নতুন বিল্ডে পাবলিক-কী embed করতে হবে)। প্রথম
   ইনস্টল/আপডেটে একবার `.sig` নেটওয়ার্ক-কল হয় (unchanged হলে নয়)।
6. লাইভ Supabase/OTP/AdMob ইন্টিগ্রেশন এই পরিবেশে লাইভ পরীক্ষা করা হয়নি
   (আসল অ্যাকাউন্ট/ডেটা দরকার); কোড/স্কিমা অপরিবর্তিত এবং বিদ্যমান টেস্ট পাস।

