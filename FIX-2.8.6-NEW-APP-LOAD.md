# 🩹 SATHI ২.৮.৬ (D-36) — “নতুন আপলোড করা গেম/অ্যাপ আর supabase থেকে ডাউনলোড হয় না”

**তারিখ:** ২৬ নভেম্বর ২০২৬ · **প্যাকেজ:** `com.skfoundation.sathi`
**সংস্করণ:** versionCode **৩৫** · versionName **২.৮.৬**
**ভিত্তি:** ২.৮.৫ অপরিবর্তিত (UI/Design/Button/Navigation/Login/Signup/OTP/
Supabase/AdMob/Database/Business Logic-এ কোনো পরিবর্তন নেই; কোনো SQL লাগে না)।

---

## ১) লক্ষণ (ঠিক যেমন রিপোর্ট হয়েছে)

- 🎮 **পুরোনো** সব গেম/অ্যাপ supabase থেকে ঠিকই নামে ও চলে;
- 📤 **মালিক প্যানেল থেকে নতুন** কোনো গেম/অ্যাপ আপলোড করলে সেটি নামে না —
  লেখা ভেসে ওঠে: **“গেমটি লোড করা যায়নি — ইন্টারনেট দেখে আবার চেষ্টা করুন।”**
  (`Games.LOAD_FAIL`) অথচ ইন্টারনেট ও Supabase দুটোই ঠিক আছে।

## ২) আসল কারণ (আন্দাজ নয় — লাইভ মাপা)

| ধাপ | লাইভ প্রমাণ |
|---|---|
| নতুন আপলোড ঠিকই Storage-এ ওঠে | `chk_items.game_url` = `…/object/public/**chk-media**/items/game-…` (সর্বশেষ ৫টি গেম) |
| পুরোনো গেম অন্য বাকেটে | `…/object/public/**chk-games**/games/<uid>-<file>.html` |
| ফাইলটি সত্যিই পাওয়া যায় | সেই নতুন URL-এ GET = **200** (`chk-media` পাবলিক; `authenticated` পথেও 200) |
| কিন্তু companion `.sig` নেই | একই পাথে `<file>.html.sig` → **400 Object not found** |

২.৮.৩-এ যোগ হওয়া নিয়ম (`Games.verifySigned`):

```kotlin
val required = signatureEnforced(ctx) && (!isGrandfathered(ctx, url) || oldPin != null)
...
if (prior == "1" || required) reject()          // reject → SupaException(400, LOAD_FAIL)
```

- `sigBaseline` = ২.৮.৩ প্রথম চালুর সময়কার গেম-তালিকার **snapshot**
  (`sig_baseline_v1`), আর সেটি আর বদলায় না;
- **নতুন** আপলোড ওই snapshot-এ থাকে না ⇒ `isGrandfathered = false` ⇒
  `required = true` ⇒ `.sig` বাধ্যতামূলক;
- মালিক প্যানেলের আপলোড (`Games.upload`) companion `.sig` **তৈরি করে না**
  (`tools/HtmlSign.java` আলাদা চালাতে হয়; প্রাইভেট-কী কখনো অ্যাপে/রিপোতে থাকে না);
- ⇒ প্রতিটি **নতুন/আপডেট** HTML/ZIP অ্যাপ বাতিল → `LOAD_FAIL` (ভুল বার্তা:
  “ইন্টারনেট দেখে আবার চেষ্টা করুন”)।
- পুরোনো গেম snapshot-এ থাকায় `required = false` ⇒ TOFU ⇒ ঠিকই চলত —
  **তাই শুধু নতুনগুলো ব্যর্থ হচ্ছিল**। (একই কারণে পুরোনো গেমের ফাইল **বদলালেও**
  `oldPin != null` হওয়ায় সেটিও আটকে যেত।)

> 📲 নতুন **APK** আপলোড আলাদা পথে (`Games.ensureApk` → `ApkGuard`) — সেখানে
> `.sig` ঐচ্ছিক, তাই APK আটকাত না; বাগটি HTML/ZIP অ্যাপ-গেমের।

## ৩) সমাধান (`core/Games.kt`)

নীতি এখন **শুদ্ধ ও এক জায়গায়** — `Games.sigVerdict(enforced, signedBefore, state)`:

| অবস্থা | সিদ্ধান্ত |
|---|---|
| `.sig` আছে ও যাচাই ঠিক (`VALID`) | ✅ SIGNED (দলিল/`allowEval` হিসেবেও রাখা হয়) |
| `.sig` আছে কিন্তু ভুল/বদলানো (`INVALID`) | ❌ REJECT — **কোনো অবস্থাতেই** গ্রাহ্য নয় |
| `.sig` নেই (`ABSENT`) | ✅ TOFU — SHA-256 pin (২.৮.২-এর হুবহু আচরণ); **নতুন আপলোড চলে** |
| নেট অনিশ্চিত (`UNKNOWN`) | signed-যাচাই হওয়া অ্যাপ হলে ❌ REJECT (downgrade), নাহলে ✅ TOFU |

- `verifySigned` এখন কেবল `sigVerdict`-ই মানে (নেট-কলের ফল কেবল ইনপুট);
- signed → unsigned **downgrade** আগের মতোই বন্ধ (`signatureEnforced` চালু);
- rollback সুইচ `html_signature_enforce_v1=false` → হুবহু ২.৮.২;
- `sigBaseline`/`isGrandfathered` ডায়াগনস্টিক হিসেবে থাকল, কিন্তু
  accept/reject আর snapshot-এর উপর নির্ভর করে না;
- নতুন বার্তা `Games.SIGN_FAIL` — ভুল-সাইনে আর ভুলভাবে “ইন্টারনেট দেখুন”
  বলা হয় না (অভিধানে ইংরেজি অনুবাদও যোগ করা হয়েছে)।

**পরিবর্তিত ফাইল:** `app/src/main/java/com/skfoundation/sathi/core/Games.kt`,
`app/src/main/res/raw/lang_en.txt`, `app/build.gradle.kts`,
`app/src/test/.../Security283Test.kt` (পুরোনো নিয়মের দাবি → নতুন নিয়ম),
`app/src/androidTest/.../AppIntegrityInstrumentedTest.kt` (versionCode ৩৫),
`app/src/test/.../SecurityHardeningPatchTest.kt` (version ২.৮.৬)।
**নতুন:** `app/src/test/.../NewAppDownloadFixTest.kt` (৬টি JVM পরীক্ষা),
`app/src/androidTest/.../NewAppDownloadLiveInstrumentedTest.kt` (লাইভ প্রমাণ)।

## ৪) যা অটুট (কোনো ঢিল নেই)

- ভুল/বদলানো `.sig` → বাতিল (আগের মতোই);
- একবার signed-যাচাই হওয়া অ্যাপের `.sig` হারালে/না-পেলে **downgrade বাতিল**;
- SHA-256 pin + ক্যাশ-সিল, কঠোর ঠিকানা-নীতি (`https` + নিজের হোস্ট),
  `.apk`-র `ApkGuard`, Egress Firewall — সবই অপরিবর্তিত;
- কোনো SQL/বাকেট/নীতি বদলানো হয়নি; পুরোনো গেম ও ডেটা অটুট।

## ৫) পরীক্ষার ফল

| পরীক্ষা | ফল |
|---|---|
| সম্পূর্ণ JVM ইউনিট-স্যুট | ✅ **৮৭৭/৮৭৭, ০ ব্যর্থ** (`NewAppDownloadFixTest` ৬টি সহ) |
| 🧪 **এমুলেটর (API 37) — আসল Supabase** | ✅ `NewAppDownloadLiveInstrumentedTest` **1/1 PASS** — পরীক্ষাটি হুবহু ব্যবহারকারীর অবস্থা বানায় (`sig_baseline_v1`-এ নতুন অ্যাপটি নেই, `.sig` নেই) এবং লাইভ URL (`chk-media/items/game-…html`) থেকে নামিয়ে ফাইলের আকার (১৮৬,২০৪ বাইট) মিলিয়ে দেখে |
| পুরোনো আচরণের প্রত্যাশা | ❌ আগে এই একই অবস্থায় `required = true` → `LOAD_FAIL` (তাই বাগটি ধরা পড়েছিল) |

**APK:** `dist/Sathi-2.8.6-release-d36-20261126-2137.apk`
**আকার:** ৪,৯১২,৯৩৩ বাইট
**SHA-256:** `297EBA3016FD961A14E8B3815FB3F8B414816C28C34D5200761420591D0B4909`
**সাইনিং:** v1 false · **v2 true · v3 true** · v4 false · ১ সাইনকারী
**সাইনিং সার্ট SHA-256:** `aab2b5b37eb07a44fc9565fa1aa8cf315d71622e0d72977383053a406a589462` (আগের মতোই)
**APK পরিচয়:** ✅ `com.skfoundation.sathi` · **versionCode 35 · versionName 2.8.6** · minSdk 24 · targetSdk 37
**Release build (R8 + lintVital):** ✅ **BUILD SUCCESSFUL** (৫ মিনিট ৪৯ সেকেন্ড)
