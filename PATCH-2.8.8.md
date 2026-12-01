# 🛍 SATHI ২.৮.৮ (D-38) — Play Store আপলোড-প্রস্তুতি

**তারিখ:** ২৯ নভেম্বর ২০২৬ · **প্যাকেজ:** `com.skfoundation.sathi`
**সংস্করণ:** versionCode **৩৭** · versionName **২.৮.৮**
**ভিত্তি:** ২.৮.৭ অপরিবর্তিত — UI/Design/Navigation/Login/OTP/Supabase/AdMob/
Database/Business Logic-এ **কোনো পরিবর্তন নেই**; কোনো SQL ছাড়াও অ্যাপ আগের মতোই চলে।

---

## ১) যা যোগ হলো (কেবল নতুন পথ — পুরোনো লজিক অটুট)

| ফাইল | কাজ |
|---|---|
| `core/AccountDeletion.kt` **(নতুন)** | `chk_delete_me` RPC-র একমাত্র কলার; টোকেন ছাড়া কল করে না |
| `ui/AccountScreen.kt` | প্রোফাইলে **“🗑 অ্যাকাউন্ট ও ডেটা মুছুন”** → নিশ্চিতকরণ → RPC → সেশন শেষ → লগইন পর্দা (আগের `onLoggedOut()` পথেই)। লগআউট/অন্যান্য বাটন হুবহু আগের মতো |
| `supabase/account-deletion-2.8.8.sql` **(নতুন)** | `public.chk_delete_me()` — SECURITY DEFINER, `auth.uid()`-সীমিত; নিজের Storage-ফাইল + `uid/user_id/auth_uid` সারি + `auth.users`; anon-এ বন্ধ, authenticated-এ খোলা |
| `res/raw/lang_en.txt` | নতুন ৭টি লেখার ইংরেজি অনুবাদ |
| `tools/icongen/IconGen.java` | `play` মোড — ৫১২×৫১২ আইকন ও ১০২৪×৫০০ feature graphic |
| `docs/privacy-policy.html` **(নতুন)** | হোস্ট করার জন্য চূড়ান্ত দ্বিভাষিক নীতি (১৮+, NID, কন্টাক্ট, AdMob, ইন-অ্যাপ ডিলিট) |
| `docs/account-deletion.html` **(নতুন)** | Play-এর **Data-deletion URL** (ইন-অ্যাপ ধাপ + ইমেইল/ফোন + ৩০ দিন) |
| `PLAY_STORE_LISTING.md` | Data safety-তে Contacts সারি, Install-packages ও Health ঘোষণার প্রস্তুত লেখা, Console চেকলিস্ট |

> ⚠️ SQL না চালালেও অ্যাপের কিছুই ভাঙে না — শুধু মোছার বাটনে “মুছে ফেলা যায়নি…”
> বার্তা + ইমেইল-বিকল্প দেখায় (fail-safe)।

## ২) যাচাই (মেশিনে মাপা)

| পরীক্ষা | ফল |
|---|---|
| সম্পূর্ণ JVM ইউনিট-স্যুট | ✅ **৮৮১/৮৮১, ০ ব্যর্থ, ০ এরর** (১০৪ স্যুট; নতুন `AccountDeletionTest` ৪টি সহ) |
| Release বিল্ড (R8 + lintVital) | ✅ **BUILD SUCCESSFUL** |
| APK পরিচয় | ✅ `com.skfoundation.sathi` · **versionCode 37 · versionName 2.8.8** |
| AAB সাইনিং | ✅ v2/v3 · ১ সাইনকারী · সার্ট SHA-256 `AA:B2:B5:…:94:62` (অপরিবর্তিত) |
| AAB SHA-256 | `43AD34308EE53F1C4AF5EBB20578045E41F6EDA56A89C668C72A091039E445BD` |
| APK SHA-256 | `46DAD1F9F9C719E2F9752C20A1EE4387A166AFB6617EF076D85329F2392EC7B1` |

**AAB:** `dist/Sathi-2.8.8-release-signed-20261129.aab` (৮,৫৬৬,৯৯১ বাইট)
**APK:** `dist/Sathi-2.8.8-release-20261129.apk` (৪,৯১৮,১৭৭ বাইট)

## ৩) অ্যাকাউন্ট-মালিকের বাকি ৩টি ধাপ

1. Supabase-এ `supabase/account-deletion-2.8.8.sql` (ও দরকার হলে `private-media-2.8.7.sql`) Run।
2. `docs/privacy-policy.html` ও `docs/account-deletion.html` পাবলিকভাবে হোস্ট করে URL দুটো Play Console-এ দিন।
3. Console-এর App content ফর্ম (Ads · Target audience · Content rating · Data safety ·
   Health · Install packages · App access ডেমো) পূরণ করে AAB আপলোড → Internal testing → Production।

বিস্তারিত কপি-পেস্ট লেখা: **`PLAY_STORE_LISTING.md` §৫–§৯**।

---

## ৪) ১ ডিসেম্বর ২০২৬ — সর্বশেষ সোর্স থেকে পুনর্নির্মাণ

২৯ নভেম্বরের AAB তৈরি হওয়ার পরে UI/টেক্সট সোর্স (যেমন `HomeScreen.kt`, `OwnerPanel.kt`,
`ContentStore.kt`, `MainActivity.kt`, `ProfileLegal.kt`, `res/raw/lang_en.txt`) বদলেছিল,
তাই পুরোনো `dist/Sathi-2.8.8-release-signed-20261129.aab`-এ সর্বশেষ কোড ছিল না।
১ ডিসেম্বর ১৪:১৩-এ `:app:assembleRelease :app:bundleRelease` চালিয়ে নতুন AAB/APK
বানানো হয়েছে (BUILD SUCCESSFUL, R8 + lintVital)।

| ফাইল | আকার | SHA-256 |
|---|---|---|
| `dist/Sathi-2.8.8-release-signed-20261201-1413.aab` | ৮,৫৮৩,৭৮৩ বাইট | `EEE33432B9A5B6CA0F3DF284A4E3804810812A58B154CB4D0768FE1F74782EC9` |
| `dist/Sathi-2.8.8-release-20261201-1413.apk` | ৪,৯২৮,৫৮৫ বাইট | `E6B82B007B92023A6B121E00336893BE5B09C8EC9932BDCA14C027D573A55B12` |

**যাচাই:** `bundletool 1.18.3` — AAB valid, versionCode **37**, versionName **2.8.8**,
targetSdk **37**, minSdk **24**; AAB/APK সার্ট SHA-256 `AA:B2:…:94:62` (অপরিবর্তিত);
APK v2+v3 true; JVM টেস্ট **৮৯৫/৮৯৫** (০ ব্যর্থ)।

**⚠️ এখনো বাকি (Play ব্লকার):** লাইভ Supabase-এ `chk_delete_me` RPC নেই
(`POST /rest/v1/rpc/chk_delete_me` → 404 PGRST202) — `supabase/account-deletion-2.8.8.sql`
এখনো চালানো হয়নি; প্রাইভেসি/অ্যাকাউন্ট-ডিলিট URL হোস্ট করা হয়নি; সোশ্যাল UGC-তে
ইন-অ্যাপ রিপোর্ট/ব্লক নেই; রিভিউ টিমের প্রবেশ-নির্দেশনা/ডেমো এখনো Console-এ দেওয়া হয়নি
(signup খোলা, তবু App access পূরণ করতে হবে)। বিস্তারিত: **`docs/PLAY-READINESS-2.8.8.md`**।

