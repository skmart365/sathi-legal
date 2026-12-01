# 🌐 নীতি-পেজ হোস্টিং — সাথী (Sathi) · Play Console-এর ৩টি URL

Google Play Console **তিনটি পাবলিক, লগইন-ছাড়া, স্থায়ী HTTPS URL** চায়:

| Play Console-এ ঘর | যে পেজ হোস্ট করবেন | কী কাজে |
|---|---|---|
| Privacy policy | `privacy-policy.html` | গোপনীয়তা নীতি |
| Data deletion / Account deletion | `account-deletion.html` | অ্যাকাউন্ট ও ডেটা মুছে ফেলার পাবলিক পেজ |
| User-generated content (নীতির লেখায় লিংক) | `moderation-policy.html` | UGC/মডারেশন নীতি |

`index.html` হলো তিনটির ল্যান্ডিং পেজ (URL পরীক্ষা করতে/ভবিষ্যতে ব্যবহারে সুবিধা)।

> ⚠️ **কখনোই** `file:///...`, Google Drive-এর “Download” লিংক, বা অস্থায়ী ফাইল-হোস্ট
> (যেমন `0x0.st`, `transfer.sh`) ব্যবহার করবেন না — Play রিভিউতে 403/404 হলে
> অ্যাপ **প্রত্যাখ্যাত** হয়। লগইন/কুকি-ওয়াল ছাড়া খোলা যাবে — এমন হোস্টই লাগবে।

---

## ✅ সবচেয়ে সহজ ও স্থায়ী: GitHub Pages (ফ্রি)

### ধাপ ১ — GitHub-এ অ্যাকাউন্ট ও repo
1. https://github.com → **Sign up** (আগে থেকে থাকলে লগইন)।
2. উপরে **+ → New repository** → নাম দিন `sathi-legal` → **Public** → **Create**।
3. **Add file → Upload files** → শুধু এই ৪টি ফাইল আপলোড করুন (ফোল্ডার নয়):
   `index.html`, `privacy-policy.html`, `account-deletion.html`, `moderation-policy.html`
   → নিচে **Commit changes**।
   *(`docs/.nojekyll` দরকার নেই যদি শুধু এই ৪টি ফাইল root-এ রাখেন।)*

### ধাপ ২ — Pages চালু
1. repo → **Settings** → বাঁ দিকে **Pages**।
2. **Source:** `Deploy from a branch` · **Branch:** `main` · **Folder:** `/ (root)` → **Save**।
3. ১–৩ মিনিট অপেক্ষা করুন; উপরে দেখাবে:
   `Your site is live at https://<username>.github.io/sathi-legal/`

### ধাপ ৩ — URL-গুলো (Play Console-এ হুবহু এগুলো দিন)
```
Privacy policy        : https://<username>.github.io/sathi-legal/privacy-policy.html
Account deletion      : https://<username>.github.io/sathi-legal/account-deletion.html
UGC / moderation      : https://<username>.github.io/sathi-legal/moderation-policy.html
ল্যান্ডিং (ঐচ্ছিক)      : https://<username>.github.io/sathi-legal/
```
`<username>` = আপনার GitHub ব্যবহারকারীর নাম (ছোট হাতের অক্ষরে)।

### ধাপ ৪ — যাচাই (বাধ্যতামূলক)
- ব্রাউজারে **incognito/private** উইন্ডো খুলে ৩টি URL দেখুন → লেখা দেখা যাবে, কোনো লগইন চাইবে না।
- ফোনের মোবাইল-ডেটা দিয়ে (Wi-Fi বন্ধ) খুলে দেখুন — সবখানে খোলে কি না।
- পেজে যেন **“2.8.9”** ও **skmart365@gmail.com** দেখা যায়।

> 💡 ভবিষ্যতে নীতি বদলালে শুধু GitHub-এ নতুন ফাইল commit করবেন — URL একই থাকবে,
> Play Console-এ আবার কিছু দিতে হবে না।

---

## বিকল্প (একই ফল)

- **Netlify:** https://app.netlify.com/drop → `docs` ফোল্ডারটি ড্র্যাগ করুন → সাইট-নাম
  বদলে স্থায়ী করুন → `https://<name>.netlify.app/privacy-policy.html` ইত্যাদি।
- **Cloudflare Pages / Vercel:** একই ফোল্ডার আপলোড; ফ্রি প্ল্যানে স্থায়ী HTTPS।
- **নিজের ডোমেইন/হোস্টিং:** `https://yourdomain.com/legal/` ফোল্ডারে ৪টি ফাইল রাখুন।

**কোনো অবস্থাতেই** Google Docs-এর সম্পাদনাযোগ্য ডককে Play-এর Privacy policy URL হিসেবে
ব্যবহার করবেন না — “view” লিংক কাজ করলেও পরে শেয়ারিং বদলে গেলে অ্যাপ প্রত্যাখ্যাত হতে পারে।
Docs কেবল অ্যাপের ভেতরের বাটনের জন্য (Google Doc) রাখতে পারেন, তবে **Play Console-এ
উপরের HTML URL দিন**।

---

## অ্যাপের ভেতরের “🔒 গোপনীয়তা নীতি” বাটন

অ্যাপটি এখন Google Docs-এর ঠিকানায় যায় (`core/Privacy.kt` → `POLICY_URL`)। দুটি নিরাপদ পথ:

1. **সহজ (কোনো নতুন বিল্ড লাগে না):** ওই Google Doc-এর ভেতরের লেখা
   `docs/privacy-policy.html`-এর বাংলা অংশের সাথে **হুবহু মিলিয়ে** আপডেট করুন
   (২.৮.৯ · কার্যকর ১ ডিসেম্বর ২০২৬) এবং শেয়ারিং **Anyone with the link → Viewer** রাখুন।
2. **ভবিষ্যতে (নতুন বিল্ডে):** হোস্ট করা URL-টি বসিয়ে দিন —
   - `app/src/main/java/com/skfoundation/sathi/core/Privacy.kt` → `POLICY_URL`
   - `app/src/test/java/com/skfoundation/sathi/PrivacyPolicyTest.kt` → একই স্ট্রিং (পিন করা)
   তারপর `gradlew.bat :app:testDebugUnitTest :app:bundleRelease`।

---

## হোস্টিং-চেকলিস্ট
- [ ] ৩টি URL incognito-তে 200 OK, লগইন ছাড়া খোলে
- [ ] মোবাইল-ডেটাতেও খোলে
- [ ] পেজে 2.8.9 + যোগাযোগ (skmart365@gmail.com / 01615859617) আছে
- [ ] URL তিনটি Play Console-এ বসানো হয়েছে
- [ ] URL কোথাও হারিয়ে না যায় — `docs/PLAY-UPLOAD-FINAL.md`-এ টুকে রাখুন
