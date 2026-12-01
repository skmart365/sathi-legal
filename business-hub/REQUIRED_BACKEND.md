# 🛍 ব্যবসা হাব — প্রয়োজনীয় backend সুবিধার রিপোর্ট

> ✅ **সর্বশেষ অবস্থা:** ব্যবসা হাবের ক্লাউড-সংরক্ষণ এখন **অনুমোদিত ও তৈরি**।
> একটি টেবিল **`chk_biz_rows`** (সব ধরন — দোকান/পণ্য/অর্ডার/রিপোর্ট/শাস্তি/
> অডিট/ক্যাটাগরি/নিয়ম; প্রতিটি সারির `data` = অ্যাপের হুবহু JSON) রইল
> **`supabase/business-hub.sql`**-এ — Supabase SQL Editor-এ **একবার** Run করলেই
> চালু (idempotent; আবার চালালেও কিছু ভাঙে না)। অ্যাপের দিক `core/BizCloud.kt`
> (push/pull) + `core/BizStore.kt`-এর `write()`/`syncCloud()`-এ রইল।
> লেখা/পড়ার সকল নিয়ম **সার্ভারের RLS**-এ: নিজের সারি নিজে, প্রকাশ/অনুমোদন
> কেবল `chk_is_owner()`। `supabase/`-এর অন্য কোনো ফাইল, চাবি বা Storage
> বদলানো হয়নি। নিচের অংশটি ঐতিহাসিক রিপোর্ট (অনুমোদনের আগের অবস্থা)।

## ১) অডিটের আসল ফল (কী আছে, কী নেই)

| দরকার | ক্লাউডে অবস্থা | প্রমাণ |
|---|---|---|
| মালিক চেনা | ✅ আছে | `chk_is_owner()` · `chk_is_admin()` · `chk_is_staff()` RPC |
| ব্যবহারকারীর প্রোফাইল ও অবস্থা | ✅ আছে | `chk_profiles` (uid, name, phone, email, status, created_at, last_login) + `chk_set_user_status` (active/blocked/suspended) |
| অ্যাকাউন্ট নিয়ন্ত্রণ | ✅ আছে | `chk_set_user_role` (কেবল মালিক) · `chk_delete_user` (মালিক/এডমিন) — সার্ভারেই যাচাই |
| লগইন অডিট | ⚠️ আংশিক | `chk_auth_log` টেবিল + `chk_auth_log(p_event)` — নীতি ও ফাংশন **কেবল** `login`/`logout`/`pw_change`/`otp_reset` গ্রহণ করে |
| মিডিয়া Storage | ✅ আছে (পুনর্ব্যবহার) | পাবলিক `chk-media`, `chk-diary` (নিজের ফোল্ডার), `chk-games`, `button-images` |
| **দোকান/বিক্রেতা** | ❌ নেই | `chk_shops`-জাতীয় কোনো টেবিল/RPC/RLS নেই |
| **পণ্য/বিজ্ঞাপন** | ❌ নেই | `chk_products`/`chk_listings` নেই (`chk_acc_products` = হিসাবের স্টক, ভিন্ন কাজ) |
| **অর্ডার ও অবস্থা** | ❌ নেই | `chk_orders`/`chk_order_items`/অবস্থার ইতিহাস নেই |
| **রিপোর্ট/অভিযোগ/বিরোধ** | ❌ নেই | `chk_reports`/`chk_disputes` নেই |
| **ব্যবসার ক্যাটাগরি/নিয়ম** | ❌ নেই | `chk_biz_categories`/`chk_biz_rules` নেই |
| **ব্যবসার অডিট লগ** | ❌ নেই | নতুন ইভেন্ট-নাম লিখতে হলে `chk_auth_log`-এর নীতি/ফাংশন বদলাতে হবে |

## ২) তাই এখন অ্যাপ কী করে (সৎ বর্ণনা)

* **ডিভাইসে (local)**: দোকান, পণ্য/সেবা/বিজ্ঞাপন, অর্ডার, রিপোর্ট/অভিযোগ,
  শাস্তি, ক্যাটাগরি, নিয়ম ও অডিট-লগ — সব অ্যাপের নিজস্ব স্টোরে
  (`core/Offline` → `core/BizStore.kt`) থাকে। অ্যাপের প্রতিটি ব্যবসা পাতায়
  এ কথাটি স্পষ্ট লেখা থাকে (কোনো মিথ্যা “ক্লাউড-সিঙ্ক” দাবি নেই)।
* **সার্ভারে (আসল যাচাই)**: অ্যাকাউন্ট-নিয়ন্ত্রণ — চালু/স্থগিত/ব্লক, ভূমিকা,
  ডিলিট — **আগের বিদ্যমান RPC** দিয়েই যায় (`chk_set_user_status`,
  `chk_set_user_role`, `chk_delete_user`); সার্ভারই `chk_is_owner()`/
  `chk_is_staff()` দেখে সিদ্ধান্ত নেয়। মালিক-সেশন খুললে `chk_is_owner`
  যাচাই হয়, আর প্যানেলের “🔐 সেশন নতুন করে যাচাই” বোতামটি আবার সেটিই করে।
* **ছবি**: পণ্যের ছবি আগের `Diary.upload` পথেই (নিজের ফোল্ডার, পাবলিক
  `chk-diary` বাকেট) ওঠে — নতুন বাকেট/নীতি লাগে না।

> ⚠️ অর্থাৎ: **বিক্রেতা/দোকান/পণ্য/অর্ডারের server-side RLS এখনো নেই।**
> তাই ক্লাউড-নীতির ভিত্তিতে “নিরাপদ হয়ে গেছে” বলা যায় না — সেই অনুমোদন
> এই ডকুমেন্টের ৩ নম্বর অংশ চালানোর পরেই দেওয়া যাবে।

## ৩) অনুমোদিত হলে যা চালানো হবে (একবার, idempotent)

সম্পূর্ণ প্রস্তাবিত SQL এখানে রাখা হয়েছে:
[`business-hub-proposed.sql`](./business-hub-proposed.sql)

সেটি চালালে যা যুক্ত হবে (নতুন কিছু মোছে না):

1. `chk_shops` — দোকান/বিক্রেতা (owner uid, নাম, kind, এলাকা, phone, logo,
   status: draft/pending/published/rejected/unpublished/suspended/banned, note)।
2. `chk_products` — পণ্য/সেবা/বিজ্ঞাপন (shop, owner, kind, title, desc, price,
   unit, stock, category, photo, status, sku, delivery, payment)।
3. `chk_orders` + `chk_order_items` + `chk_order_steps` — অর্ডার, লাইন ও
   অবস্থার ইতিহাস (placed → confirmed → ready → delivered / cancelled / returned)।
4. `chk_reports` — রিপোর্ট/অভিযোগ/বিরোধ (kind, reason, target, target_owner,
   subject, body, status, note)।
5. `chk_biz_sanctions` — সতর্কবার্তা→সীমাবদ্ধতা→স্থগিত→নিষিদ্ধ (uid, level,
   note, by, until)।
6. `chk_biz_categories` + `chk_biz_rules` — ক্যাটাগরি ও নিয়ম।
7. `chk_biz_audit` — ব্যবসার নিয়ন্ত্রণ-কার্যক্রমের অডিট ট্রেইল।
8. RLS নীতি (কঠোর): পড়া = প্রকাশিত সারি সবাই, আর নিজের সারি নিজে;
   লেখা/বদল = নিজের সারি (auth.uid()), **প্রকাশ/অপসারণ/শাস্তি কেবল
   `chk_is_owner()`**; খসড়া/যাচাইয়ের অপেক্ষাধীন সারি কেউ দেখতে পারে না।
9. RPC: `chk_biz_upsert_shop`, `chk_biz_upsert_product`, `chk_biz_review`,
   `chk_biz_order_place`, `chk_biz_order_status`, `chk_biz_report`,
   `chk_biz_decide_case`, `chk_biz_sanction` — প্রতিটির ভিতরে
   `auth.uid()` ও `chk_is_owner()` যাচাই + `chk_biz_audit`-এ লগ।
10. Storage: `chk-biz-media` (পাবলিক পড়া; লেখা কেবল নিজের ফোল্ডারে)।

চালানোর পর অ্যাপের `core/BizStore.kt`-এ কেবল একটি জায়গা বদলাতে হবে —
লোকাল JSON-স্টোরের পাশে একই মডেলের `POST`/`RPC` পাঠানো (কাঠামো ইতিমধ্যেই
প্রস্তুত; মডেল/নাম/অবস্থা সব `core/Biz.kt`-এ একই আছে)।
