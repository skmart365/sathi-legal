# 🛍 SATHI ২.৮.৯ (D-39) — Play-safe ফাইনাল

**তারিখ:** ১ ডিসেম্বর ২০২৬ · **প্যাকেজ:** `com.skfoundation.sathi`
**versionCode 38 · versionName 2.8.9 · minSdk 24 · targetSdk 37**

## ১) যা বদলাল

| ফাইল/অংশ | কাজ |
|---|---|
| `AndroidManifest.xml` | `READ_CONTACTS` ও `REQUEST_INSTALL_PACKAGES` **সরানো**; microphone `required=false` |
| `MainActivity.kt` | কন্টাক্ট = Android ফোন-পিকার (`ACTION_PICK` → Phone data), কোনো অনুমতি নেই |
| `core/Permits.kt` | `CONTACTS = []`, `ALL = MEDIA` (ক্যামেরা+মাইক) |
| `core/Games.kt` / `Downloads.kt` / `GamePlayer.kt` / `HomeScreen.kt` / `OwnerGames.kt` | Play-safe বিল্ডে APK ডাউনলোড/ইনস্টল সম্পূর্ণ বন্ধ |
| `core/Moderation.kt` **(নতুন)** | `chk_ugc_reports` রিপোর্ট, `chk_ugc_blocks` ব্লক/আনব্লক |
| `ui/PostScreen.kt` | পোস্টে 🚨 রিপোর্ট + 🚫 ব্লক; ব্লক-করা লেখকের পোস্ট/লাইভ লুকানো |
| `ui/SocialBar.kt` | কমেন্টে 🚨 রিপোর্ট + 🚫 ব্লক; ব্লক-করা কমেন্ট লুকানো |
| `ui/LiveScreen.kt` | লাইভে 🚨 রিপোর্ট + 🚫 ব্লক |
| `ui/AccountScreen.kt` | প্রোফাইলে 🚫 ব্লক করা ব্যবহারকারী → আনব্লক |
| `supabase/ugc-moderation-2.8.9.sql` **(নতুন)** | `chk_ugc_reports` + `chk_ugc_blocks` + RLS |
| `supabase/account-deletion-2.8.9.sql` **(নতুন)** | রিপোর্ট/ব্লক/লাইভ-ফাইলসহ সম্পূর্ণ ডিলিট |
| `docs/privacy-policy.html` | ২.৮.৯ নীতি (Live audio/video, NID, UGC, public-URL transparency) |
| `docs/moderation-policy.html` **(নতুন)** | UGC নীতি/রিপোর্ট/২৪ ঘণ্টা/আপিল |
| `app/build.gradle.kts` | versionCode 38 · versionName 2.8.9 · `resValues = true` |

## ২) যাচাই

- JVM টেস্ট: **৮৯৯/৮৯৯, ০ ব্যর্থ**
- Release build (R8 + lintVital): **BUILD SUCCESSFUL**
- APK badging: **`READ_CONTACTS` নেই**, **`REQUEST_INSTALL_PACKAGES` নেই**, microphone not required
- APK: v2/v3 true · ১ সাইনকারী · সার্ট SHA-256 `AA:B2:…:94:62`
- API 37 এমুলেটরে `versionCode 38` ইনস্টল + লঞ্চ **OK** (কোনো `FATAL EXCEPTION` নেই)
- AAB: versionCode 38, versionName 2.8.9; SHA-256 `9A998801...33975B`

**AAB:** `dist/Sathi-2.8.9-com.skfoundation.sathi-release-signed-20261201-2006.aab`
**APK:** `dist/Sathi-2.8.9-com.skfoundation.sathi-release-20261201-2010.apk`

## ৩) বাকি (অ্যাকাউন্ট-মালিক)

1. `supabase/ugc-moderation-2.8.9.sql` → `supabase/account-deletion-2.8.9.sql` Run।
2. `docs/privacy-policy.html`, `account-deletion.html`, `moderation-policy.html` হোস্ট।
3. Play Console-এর Data safety/Content rating/Ads/Target audience/Health/App access ফর্ম।
4. Internal testing → ডিভাইস স্মোক-টেস্ট → Production।

বিস্তারিত: `docs/PLAY-READINESS-2.8.9.md` · `PLAY_STORE_LISTING.md`।

