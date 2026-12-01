# 🛍 Play Store আপলোড-রেডিনেস অডিট — সাথী (Sathi) ২.৮.৮

**তারিখ:** ১ ডিসেম্বর ২০২৬ · **প্যাকেজ:** `com.skfoundation.sathi`
**সংস্করণ:** versionCode **৩৭** · versionName **২.৮.৮** · minSdk **২৪** · targetSdk **৩৭**
**রায়:** ❌ **এখনো ১০০% প্রস্তুত নয়।** বিল্ড, AAB, সাইনিং ও স্টোর-অ্যাসেট প্রস্তুত;
কিন্তু নিচের **৩টি কঠিন ব্লকার** ও কয়েকটি পলিসি-ঝুঁকি বাকি আছে।

---

## ১) যা মেশিনে যাচাই হয়েছে — ✅ পাস

| পরীক্ষা | ফল | প্রমাণ |
|---|---|---|
| JVM ইউনিট-স্যুট | ✅ **৮৯৫/৮৯৫, ০ ব্যর্থ, ০ এরর** (১০৬ টেস্ট-ফাইল) | `:app:testDebugUnitTest`, ১ ডিসে ২০২৬ |
| Release বিল্ড (R8 + lintVital) | ✅ **BUILD SUCCESSFUL** | `:app:assembleRelease :app:bundleRelease`, ১৪:১৩ |
| AAB ম্যানিফেস্ট | ✅ `com.skfoundation.sathi` · versionCode **37** · versionName **2.8.8** · targetSdk **37** · minSdk **24** | `bundletool 1.18.3 dump manifest` |
| AAB বৈধতা | ✅ `bundletool validate` — Feature module: `base` | bundletool 1.18.3 |
| AAB সাইনিং | ✅ JAR-signed · ১ সাইনকারী · SHA-256 `AA:B2:B5:B3:7E:B0:7A:44:FC:95:65:FA:1A:A8:CF:31:5D:71:62:2E:0D:72:97:73:83:05:3A:40:6A:58:94:62` | `keytool -printcert -jarfile` |
| APK সাইনিং | ✅ v1 `false` · **v2 `true` · v3 `true`** · v4 `false` · একই সার্ট | `apksigner verify --print-certs -v` |
| APK পরিচয় | ✅ `com.skfoundation.sathi` · versionCode **37** · versionName **2.8.8** | `aapt2 dump badging` |
| নেটিভ কোড / ৬৪-বিট | ✅ কোনো `native-code` নেই → ৬৪-বিট বাধ্যবাধকতা প্রযোজ্য নয় | `aapt2 dump badging` |
| ডিবাগ/টেস্ট-ফ্ল্যাগ | ✅ `debuggable` নেই · `testOnly` নেই · `allowBackup="false"` · `usesCleartextTraffic="false"` | AAB/APK ম্যানিফেস্ট |
| Obfuscation map | ✅ AAB-তে `BUNDLE-METADATA/.../proguard.map` আছে; `mapping/release/mapping.txt` (৫১ MB) তৈরি | AAB এন্ট্রি + build outputs |
| স্টোর আইকন | ✅ ৫১২×৫১২ PNG · 24bpp · alpha নেই | `verify/play-store/icon-512.png` |
| Feature graphic | ✅ ১০২৪×৫০০ PNG · 24bpp · alpha নেই | `verify/play-store/feature-graphic-1024x500.png` |
| ফোন স্ক্রিনশট | ✅ ৩টি · ১০৮০×২১৬০ (৯:১৬) — Play-এর ন্যূনতম ২টি পূরণ | `verify/play-store/screenshots/` |
| Listing দৈর্ঘ্য | ✅ Title **১২** · Short BN **৬৯** / EN **৬৮** · Full BN **১০৯২** / EN **১১০২** (সীমা ৩০/৮০/৮০/৪০০০) | `PLAY_STORE_LISTING.md` |
| ব্যাকআপ/নেটওয়ার্ক | ✅ `backup_rules.xml` + `data_extraction_rules.xml`-এ সব ব্যক্তিগত ডোমেইন বাদ; শুধু system CA, cleartext বন্ধ | `res/xml/*` |

**এই অডিটের AAB:** `dist/Sathi-2.8.8-release-signed-20261201-1413.aab` (৮,৫৮৩,৭৮৩ বাইট)
SHA-256: `EEE33432B9A5B6CA0F3DF284A4E3804810812A58B154CB4D0768FE1F74782EC9`

**এই অডিটের APK:** `dist/Sathi-2.8.8-release-20261201-1413.apk` (৪,৯২৮,৫৮৫ বাইট)
SHA-256: `E6B82B007B92023A6B121E00336893BE5B09C8EC9932BDCA14C027D573A55B12`

> ⚠️ ২৯ নভেম্বরের পুরোনো AAB/APK-এর বদলে **১ ডিসেম্বরের এই নতুন ফাইল দুটিই** ব্যবহার করুন —
> ২৯ নভেম্বরের পরে UI/টেক্সট সোর্স বদলেছিল, তাই পুরোনো AAB-তে সর্বশেষ কোড নেই।

---

## ২) কঠিন ব্লকার — ❌ এগুলো ছাড়া আপলোড করলে রিজেক্ট/অসম্পূর্ণ

### ২.১ অ্যাকাউন্ট-ডিলিট RPC লাইভ সার্ভারে নেই
`core/AccountDeletion.kt` → `chk_delete_me` ডাকে, কিন্তু লাইভ Supabase-এ ফাংশনটি নেই:
`POST /rest/v1/rpc/chk_delete_me` → **404 PGRST202** (“Could not find the function …”),
অর্থাৎ `supabase/account-deletion-2.8.8.sql` **এখনো চালানো হয়নি**। ফলে প্রোফাইলের
“🗑 অ্যাকাউন্ট ও ডেটা মুছুন” বাটন ব্যর্থ হবে — Play-এর **Data deletion** নীতি অসম্পূর্ণ।

**করণীয়:** Supabase Dashboard → SQL Editor-এ `supabase/account-deletion-2.8.8.sql`
(ও আগে না চালানো থাকলে `supabase/private-media-2.8.7.sql`) Run করে একটি টেস্ট-অ্যাকাউন্টে
ইন-অ্যাপ ডিলিট সত্যিই কাজ করে দেখুন।

### ২.২ পাবলিক URL দুটি হোস্ট করা হয়নি
`docs/privacy-policy.html` ও `docs/account-deletion.html` লোকাল ফাইল — Play Console-এ
HTTPS পাবলিক URL লাগে। অ্যাপের ভেতরের লিংক (`core/Privacy.kt`) এখন Google Docs-এ
(পাবলিকভাবে খোলা যায়), কিন্তু Play-এর জন্য স্থায়ী হোস্টিং + অ্যাকাউন্ট-ডিলিট URL দরকার।

**করণীয়:** দুটি HTML পাবলিকভাবে হোস্ট করুন (GitHub Pages/নিজের সাইট/Google Sites) →
Play Console → Privacy policy ও Data deletion-এ URL দিন। চাইলে `Privacy.POLICY_URL`
নতুন হোস্টেড URL-এ বদলে AAB আবার বানান।

### ২.৩ পাবলিক UGC-এ ইন-অ্যাপ রিপোর্ট ও ইউজার-ব্লক নেই
অ্যাপে পাবলিক পোস্ট/কমেন্ট/লাইভ/ব্যবসা-হাব আছে, কিন্তু `PostScreen`/`SocialBar`-এ
কেবল **নিজের** পোস্ট/কমেন্ট মোছা যায়; অন্যের কনটেন্ট **রিপোর্ট** বা ইউজার **ব্লক**
করার বাটন নেই (`LiveIgnore` কেবল ডিভাইস-লোকাল “আর দেখাবেন না”)। Play-এর
**User Generated Content** নীতিতে ইন-অ্যাপ রিপোর্টিং + ব্লকিং + moderation policy
আবশ্যক — এগুলো ছাড়া রিজেক্টের ঝুঁকি।

**করণীয়:** সোশ্যাল ফিড/কমেন্ট/লাইভে “🚨 রিপোর্ট” ও “🚫 ব্লক” যোগ করুন (ব্যবসা-হাবে
রিপোর্ট/অভিযোগের পথ আগেই আছে), সঙ্গে moderation policy ও যোগাযোগের ঠিকানা দিন।

---

## ৩) পলিসি-ঝুঁকি — ⚠️ আপলোডের আগে সিদ্ধান্ত নিন

| # | বিষয় | অবস্থা / প্রমাণ | সুপারিশ |
|---|---|---|---|
| ১ | **ইন-অ্যাপ APK ইনস্টল** — `REQUEST_INSTALL_PACKAGES` + `MainActivity.installApk` + মালিকের আপলোড করা `.apk` | ম্যানিফেস্টে অনুমতি; Play-এর restricted-permission ডিক্লারেশন লাগে; “app store” ব্যতীত অ্যাপে APK ইনস্টল প্রায়ই রিজেক্ট হয় | Play-বিল্ড থেকে এই ফিচার/অনুমতি বাদ দিন, বা আলাদা (Play-বহির্ভূত) ডিস্ট্রিবিউশন রাখুন |
| ২ | **`READ_CONTACTS`** — পুরো কন্টাক্ট-তালিকা পড়ে নাম/নম্বর বাছাই | সংবেদনশীল অনুমতি; Play-এর core-functionality যাচাই | সিস্টেম Contact Picker (`ACTION_PICK`) ব্যবহার করে অনুমতিটি বাদ দিন |
| ৩ | **রিভিউ টিমের প্রবেশ/ডেমো** — signup খোলা থাকায় reviewer নিজে অ্যাকাউন্ট খুলতে পারেন; OTP-লগইন ও মালিক-ফিচারের নির্দেশনা দরকার | `AuthScreen`-এ “নতুন অ্যাকাউন্ট” ট্যাব আছে (OTP ছাড়া), কিন্তু রিপোতে ডেমো/ধাপ নেই | Play Console → App access-এ “Sign up → …” ধাপ বা ডেমো অ্যাকাউন্ট দিন |
| ৪ | **লাইভের অডিও/ভিডিও** — `LiveScreen` MediaRecorder দিয়ে ক্যামেরা+মাইক রেকর্ড করে `Diary.upload`-এ `chk-diary`-তে আপলোড করে | Data safety-তে **Audio** ও **Video** সংগ্রহ/শেয়ার ঘর এখনো নেই; প্রাইভেসি নীতিতেও লাইভ-রেকর্ডিং আলাদা করে লেখা নেই | Data safety + privacy policy-তে লাইভ রেকর্ডিং যোগ করুন |
| ৫ | **পাবলিক বাকেটে ব্যক্তিগত মিডিয়া** — `private-media-2.8.7.sql` অনুযায়ী `chk-diary`/`chk-media`/`chk-acc` **public**, শুধু `chk-verify` private | ডায়েরির ছবি/ভিডিও ও হিসাবের ছবি public URL-এ পড়া যায়; “ডিভাইসে সিল” কেবল ক্যাশের দাবি | বাকেট private + signed URL করুন, নাহলে privacy policy/listing-এ স্পষ্টভাবে জানান |
| ৬ | **`uses-feature android.hardware.microphone` required** | APK badging-এ required; মাইক-নেই এমন ডিভাইসে Play ফিল্টার করে | দরকার হলে `required="false"` করুন |
| ৭ | **Data safety-তে Government IDs** | অ্যাপ NID নম্বর ও NID/selfie সংগ্রহ করে (ঐচ্ছিক) | Data safety-তে Government IDs + Photos/Videos আলাদা ঘরে দিন |
| ৮ | **versionCode 37** | ২৯ নভে ২.৮.৮ (37) আগে আপলোড হয়ে থাকলে একই কোডে নতুন AAB গৃহীত হবে না | Play Console-এ সর্বশেষ প্রকাশিত কোড দেখে দরকার হলে **38 / 2.8.9** করুন |

---

## ৪) Play Console-এ এখনো বাকি (কোডে করা যায় না)

- [ ] **Data safety** — `PLAY_STORE_LISTING.md` §৩ টেবিল + Audio/Health/Government IDs যোগ
- [ ] **Content rating** — IARC প্রশ্নপত্র
- [ ] **Ads** — “Contains ads” ✅ (AdMob; owner/admin/premium-এ নেই)
- [ ] **Target audience** — ১৮+ (শিশু নয়)
- [ ] **Health declaration** — ডিসক্লেইমার কোডে আছে; Console-এ ঘোষণা দিন
- [ ] **Install packages** — `REQUEST_INSTALL_PACKAGES` ডিক্লারেশন (বা ফিচার বাদ)
- [ ] **App access** — ডেমো অ্যাকাউন্ট/OTP নির্দেশনা
- [ ] **Privacy policy URL** + **Account deletion URL** — হোস্ট করা লিংক
- [ ] **Store listing** — App name “সাথী (Sathi)”, short/full description, আইকন/গ্রাফিক/স্ক্রিনশট
- [ ] **Internal testing → Production** — নতুন AAB আপলোড, ডিভাইসে স্মোক-টেস্ট

---

## ৫) যন্ত্র/ডিভাইস-যাচাইয়ের সীমা

এই অডিটে `adb devices` খালি ছিল (কোনো ফোন/এমুলেটর সংযুক্ত নয়), তাই **নতুন AAB/APK
ডিভাইসে ইনস্টল করে লঞ্চ/লগইন/ডিলিট স্মোক-টেস্ট করা হয়নি**। আগের ডকুমেন্টে (২.৮.x)
ডিভাইস-টেস্টের ফল আছে, কিন্তু সেগুলো ১ ডিসেম্বরের নতুন বিল্ডে পুনরাবৃত্ত নয়।

**করণীয়:** API 24+ ও API 37 ডিভাইস/এমুলেটরে `Sathi-2.8.8-release-20261201-1413.apk`
ইনস্টল করে—লঞ্চ, লগইন/OTP, ডায়েরি/হিসাব, লাইভ, এবং “🗑 অ্যাকাউন্ট মুছুন”—যাচাই করুন।

---

## ৬) সংক্ষিপ্ত রায়

| অংশ | অবস্থা |
|---|---|
| কোড/বিল্ড/AAB/সাইনিং | ✅ প্রস্তুত (নতুন AAB) |
| JVM টেস্ট | ✅ ৮৯৫/৮৯৫ |
| Play Console ফর্ম/URL/ডেমো | ❌ বাকি |
| সার্ভার SQL (ডিলিট RPC) | ❌ বাকি |
| UGC/নীতি/ডেটা-সেফটি | ⚠️ ঝুঁকি |
| ডিভাইস স্মোক-টেস্ট | ⬜ বাকি |

**শুধু “AAB আপলোড” করা যায়, কিন্তু ১০০% Play-ready নয়।** উপরের §২-এর তিনটি
ব্লকার শেষ হলে এবং §৩-এর পলিসি-সিদ্ধান্ত নেওয়া হলে তবেই “১০০% প্রস্তুত” বলা যাবে।

