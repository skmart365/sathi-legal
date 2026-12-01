# 🛍 Play Store রেডিনেস — সাথী (Sathi) ২.৮.৯

**তারিখ:** ১ ডিসেম্বর ২০২৬ · **প্যাকেজ:** `com.skfoundation.sathi`
**versionCode:** ৩৮ · **versionName:** ২.৮.৯ · minSdk ২৪ · targetSdk ৩৭

## ১) ✅ যা শেষ (কোডে)

| বিষয় | ফল |
|---|---|
| `READ_CONTACTS` | ✅ সরানো — Android-এর নিজের ফোন-পিকার (`ACTION_PICK` → Phone data) |
| `REQUEST_INSTALL_PACKAGES` / ইন-অ্যাপ APK | ✅ সরানো — HTML গেম/অ্যাপ শুধু অ্যাপের ভেতরে WebView-এ |
| UGC রিপোর্ট | ✅ পোস্ট/কমেন্ট/লাইভে 🚨 রিপোর্ট (`chk_ugc_reports`) |
| UGC ব্লক/আনব্লক | ✅ 🚫 ব্লক + প্রোফাইল → ব্লক করা ব্যবহারকারী → আনব্লক (`chk_ugc_blocks`) |
| মডারেশন পলিসি | ✅ `docs/moderation-policy.html` |
| Data safety/privacy | ✅ `docs/privacy-policy.html` ২.৮.৯ (Live audio/video, NID, UGC, public-URL transparency) |
| APK/AAB | ✅ versionCode 38 · v2/v3 signed · সার্ট `AA:B2:…:94:62` |
| JVM টেস্ট | ✅ **৮৯৯/৮৯৯, ০ ব্যর্থ** |
| ডিভাইস স্মোক-টেস্ট | ✅ API 37 এমুলেটরে `versionCode 38` ইনস্টল + লঞ্চ OK (`pid 2765`, কোনো `FATAL EXCEPTION` নেই) |
| Release build (R8 + lintVital) | ✅ **BUILD SUCCESSFUL** |
| অনুমতি (APK badging) | ✅ `READ_CONTACTS` নেই · `REQUEST_INSTALL_PACKAGES` নেই · microphone `required=false` |

**AAB:** `dist/Sathi-2.8.9-com.skfoundation.sathi-release-signed-20261201-2006.aab` (৮,৬০৪,৯২১ বাইট)
SHA-256: `9A9988016DE92E5DC67B511AB0D49B6DAA56CAE97DA8F8935072D13FFD33975B`

**APK:** `dist/Sathi-2.8.9-com.skfoundation.sathi-release-20261201-2010.apk` (৪,৯৩৫,৩৮১ বাইট)
SHA-256: `D9690317C8424CC67448C3E2314D4082DA64ABBC1E736D0B611D26E3D6CAAE000`

## ২) ⚠️ অ্যাকাউন্ট-মালিককে যা করতে হবে (কোডে করা যায় না)

1. **SQL চালান (এই ক্রমে):**
   - `supabase/ugc-moderation-2.8.9.sql`
   - `supabase/account-deletion-2.8.9.sql`
   শেষে VERIFY/Kontrol কোয়েরি দেখুন। এরপর `POST /rest/v1/rpc/chk_delete_me` আর 404 নয়।
2. **পাবলিক পেজ হোস্ট করুন** (Google Sites সবচেয়ে সহজ):
   - `docs/privacy-policy.html`
   - `docs/account-deletion.html`
   - `docs/moderation-policy.html`
   তিনটি URL Play Console-এ দিন (Privacy policy, Data deletion, UGC/moderation)।
3. **Play Console ফর্ম:** Data safety (Audio, Health, Government IDs, Contacts, Photos/Files/Financial/App activity/Device IDs), Content rating, Ads=Yes, Target audience 18+, Health declaration, App access (ডেমো বা “Sign up → …” ধাপ)।
4. **Internal testing → Production:** নতুন AAB আপলোড; **ইনস্টল/লঞ্চ ইতিমধ্যে API 37 এমুলেটরে ✅**;
   Internal testing-এ লগইন/signup → পোস্ট/কমেন্ট/লাইভ → রিপোর্ট/ব্লক → অ্যাকাউন্ট ডিলিট যাচাই করুন।
5. **Data deletion URL** যাচাই: ছোট টেস্ট-অ্যাকাউন্টে ইন-অ্যাপ ডিলিট চালিয়ে দেখুন।

## ৩) সংক্ষিপ্ত রায়

**কোড/বিল্ড/AAB/সাইনিং/নীতি — প্রস্তুত।** Play Console-এর URL/ফর্ম ও SQL চালানো
সম্পূর্ণ হলে তবেই “১০০% Play-ready”। ডকুমেন্ট: `PLAY_STORE_LISTING.md`।

