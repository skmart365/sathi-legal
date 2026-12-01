/* ============================================================================
   চিকিৎসা (Chikitsa) — 💰 হিসাব ইঞ্জিন (pure, DOM/নেটওয়ার্ক-মুক্ত)
   ----------------------------------------------------------------------------
   কেন আলাদা ফাইল: হিসাবের সব সূত্র এক জায়গায় (single source of truth) —
   স্ক্রিন, রিপোর্ট, ইনভয়েস ও টেস্ট সবাই একই ফাংশন ব্যবহার করে।
   • সব টাকা **পয়সা** (integer) — float গণনা নেই, এক পয়সাও গরমিল হয় না।
   • পরিমাণ **মিলি-ইউনিট** (qty_m = পরিমাণ × ১০০০)।
   • নিয়ম:
       – বিক্রয়/বিক্রয়-ফেরত  → টাকা ঢোকে (direction 'in')
       – ক্রয়/ক্রয়-ফেরত      → টাকা বেরোয় (direction 'out')
       – গ্রাহকের বাকি = প্রারম্ভিক + বিক্রয় − ফেরত − জমা + ফেরত-টাকা
       – সরবরাহকারীর দেনা = প্রারম্ভিক + ক্রয় − ফেরত − পরিশোধ + ফেরত-টাকা
       – অ্যাকাউন্টের ব্যালেন্স = প্রারম্ভিক + সব 'in' − সব 'out'
         (স্থানান্তর = দুইটি সারি: এক হিসাব থেকে 'out', অন্য হিসাবে 'in' →
          কোনো টাকা দুইবার গোনা হয় না)
       – বাতিল (voided) সারি কোনো হিসাবেই ধরা হয় না
   ============================================================================ */
(function (g) {
  'use strict';
  var BN = '০১২৩৪৫৬৭৮৯';
  var AR = '٠١٢٣٤٥٦٧٨٩';

  function digits(s) {
    return String(s == null ? '' : s)
      .replace(/[০-৯]/g, function (c) { return String(BN.indexOf(c)); })
      .replace(/[٠-٩]/g, function (c) { return String(AR.indexOf(c)); })
      .replace(/[,\s\u200c\u200d\u00a0৳]/g, '');
  }
  function bn(s) { return String(s).replace(/\d/g, function (d) { return BN[+d]; }); }

  /* ---- টাকা: লেখা → পয়সা (integer)। ভুল হলে null ---- */
  function paisa(v) {
    if (typeof v === 'number') { if (!isFinite(v)) return null; v = v.toFixed(2); }
    var s = digits(v);
    if (!s || !/^[-+]?[\d.]*$/.test(s)) return null;
    var neg = s.charAt(0) === '-';
    s = s.replace(/^[-+]/, '');
    var m = /^(\d*)(?:\.(\d*))?$/.exec(s);
    if (!m || (!m[1] && !m[2])) return null;
    var fp = (m[2] || '') + '000';
    var p = parseInt(m[1] || '0', 10) * 100 + parseInt(fp.slice(0, 2), 10);
    if (fp.charAt(2) >= '5') p += 1;            /* .৫+ → এক পয়সা ওপরে */
    return neg ? -p : p;
  }
  /* ---- পয়সা → লেখা: 123456 → "১,২৩৪.৫৬" ---- */
  function money(p, lang) {
    p = Math.round(Number(p) || 0);
    var neg = p < 0; p = Math.abs(p);
    var t = Math.floor(p / 100), c = p % 100;
    var s = String(t).replace(/\B(?=(\d{3})+(?!\d))/g, ',') + '.' + (c < 10 ? '0' : '') + c;
    if (neg) s = '-' + s;
    return lang === 'en' ? s : bn(s);
  }
  function taka(p, lang) { return '৳ ' + money(p, lang); }

  /* ---- পরিমাণ: লেখা → মিলি-ইউনিট ("১.৫" → 1500) ---- */
  function qty(v) {
    if (typeof v === 'number') { if (!isFinite(v)) return null; v = v.toFixed(3); }
    var s = digits(v);
    if (!s || !/^[-+]?[\d.]*$/.test(s)) return null;
    var neg = s.charAt(0) === '-';
    s = s.replace(/^[-+]/, '');
    var m = /^(\d*)(?:\.(\d*))?$/.exec(s);
    if (!m || (!m[1] && !m[2])) return null;
    var fp = (m[2] || '') + '0000';
    var q = parseInt(m[1] || '0', 10) * 1000 + parseInt(fp.slice(0, 3), 10);
    if (fp.charAt(3) >= '5') q += 1;
    return neg ? -q : q;
  }
  function qfmt(m, lang) {
    m = Math.round(Number(m) || 0);
    var neg = m < 0; m = Math.abs(m);
    var f = ('00' + (m % 1000)).slice(-3).replace(/0+$/, '');
    var s = String(Math.floor(m / 1000)) + (f ? '.' + f : '');
    if (neg) s = '-' + s;
    return lang === 'en' ? s : bn(s);
  }

  /* ---- লাইনের হিসাব: (পরিমাণ × দর) − ছাড় — সব integer-এ ---- */
  function mulDiv(qm, price) {
    var neg = (qm < 0) !== (price < 0);
    var a = Math.abs(Math.round(qm) || 0), b = Math.abs(Math.round(price) || 0);
    var v = Math.floor(a / 1000) * b + Math.round((a % 1000) * b / 1000);
    return neg ? -v : v;
  }
  function lineTotal(qm, price, disc) {
    var t = mulDiv(qm, price) - (Math.round(disc) || 0);
    return t < 0 ? 0 : t;
  }
  function lineCost(qm, cost) { return mulDiv(qm, cost); }

  /* ---- ইনভয়েসের মোট (সার্ভারেও ঠিক একই সূত্রে আবার হিসাব হয়) ---- */
  function invTotals(items, disc, extra) {
    var sub = 0, lines = [];
    (items || []).forEach(function (it) {
      var lt = lineTotal(it.qty_m, it.price_p, it.disc_p);
      lines.push(lt); sub += lt;
    });
    var total = sub - (Math.round(disc) || 0) + (Math.round(extra) || 0);
    return { subtotal_p: sub, total_p: total < 0 ? 0 : total, lines: lines };
  }

  function settleDir(kind) { return (kind === 'sale' || kind === 'sale_return') ? 'in' : 'out'; }
  function stockSign(kind) {
    if (kind === 'purchase' || kind === 'sale_return') return 1;
    if (kind === 'sale' || kind === 'purchase_return') return -1;
    return 0;
  }
  function isReturn(kind) { return kind === 'sale_return' || kind === 'purchase_return'; }
  function inRange(at, from, to) {
    var t = at ? new Date(at).getTime() : 0;
    if (!isFinite(t)) t = 0;
    return (!from || t >= from) && (!to || t <= to);
  }
  function sum(a, f) { var s = 0; (a || []).forEach(function (x) { s += Number(f ? f(x) : x) || 0; }); return s; }
  function live(x) { return !!x && !x.voided; }


  /* ---- একটি ইনভয়েসের পরিশোধ/বাকি (শুধু ওই ইনভয়েসের সঙ্গে যুক্ত লেনদেন) ---- */
  function invPaid(inv, txns) {
    var dir = settleDir(inv.kind), paid = 0, back = 0;
    (txns || []).forEach(function (t) {
      if (!live(t) || t.invoice_id !== inv.id) return;
      var a = Number(t.amount_p) || 0;
      if (t.direction === dir) paid += a; else back += a;
    });
    var net = paid - back;
    return { paid_p: net, refund_p: back, due_p: (Number(inv.total_p) || 0) - net };
  }

  /* ---- পক্ষের বাকি/দেনা (অগ্রিম হলে ঋণাত্মক) ---- */
  function partyDue(p, invoices, txns) {
    var dir = p.kind === 'supplier' ? 'out' : 'in';
    var billed = 0, returned = 0, paid = 0, back = 0;
    (invoices || []).forEach(function (v) {
      if (!live(v) || v.party_id !== p.id) return;
      if (isReturn(v.kind)) returned += Number(v.total_p) || 0;
      else billed += Number(v.total_p) || 0;
    });
    (txns || []).forEach(function (t) {
      if (!live(t) || t.party_id !== p.id || t.transfer_id) return;
      var a = Number(t.amount_p) || 0;
      if (t.direction === dir) paid += a; else back += a;
    });
    return {
      billed_p: billed, returned_p: returned, paid_p: paid, back_p: back,
      due_p: (Number(p.opening_p) || 0) + billed - returned - paid + back
    };
  }

  /* ---- নগদ/ব্যাংক/মোবাইল ব্যালেন্স ---- */
  function acctBal(a, txns) {
    var inS = 0, outS = 0;
    (txns || []).forEach(function (t) {
      if (!live(t) || t.account_id !== a.id) return;
      var amt = Number(t.amount_p) || 0;
      if (t.direction === 'in') inS += amt; else outS += amt;
    });
    return { in_p: inS, out_p: outS, bal_p: (Number(a.opening_p) || 0) + inS - outS };
  }

  /* ---- স্টক (সবসময় লেজারের যোগফল) ---- */
  function stockOf(pid, moves) {
    var s = 0;
    (moves || []).forEach(function (m) { if (m.product_id === pid) s += Number(m.qty_m) || 0; });
    return s;
  }
  function stockValue(products, moves) {
    var v = 0;
    (products || []).forEach(function (p) {
      var q = stockOf(p.id, moves);
      if (q) v += mulDiv(q, Number(p.cost_p) || 0);
    });
    return v;
  }

  /* ---- লাভ-ক্ষতি: বিক্রয় − ফেরত − বিক্রিত পণ্যের খরচ + অন্য আয় − পরিচালন ব্যয় ---- */
  function pnl(from, to, d) {
    var inv = d.invoices || [], items = d.items || [], txns = d.txns || [], cats = d.cats || [];
    var byInv = {}, byCat = {};
    inv.forEach(function (v) { byInv[v.id] = v; });
    cats.forEach(function (c) { byCat[c.id] = c; });
    var sales = 0, saleRet = 0, pur = 0, purRet = 0, disc = 0, extra = 0;
    inv.forEach(function (v) {
      if (!live(v) || !inRange(v.at, from, to)) return;
      var tot = Number(v.total_p) || 0;
      if (v.kind === 'sale') { sales += tot; disc += Number(v.disc_p) || 0; extra += Number(v.extra_p) || 0; }
      else if (v.kind === 'sale_return') saleRet += tot;
      else if (v.kind === 'purchase') pur += tot;
      else purRet += tot;
    });
    var cogs = 0, cogsRet = 0;
    items.forEach(function (it) {
      var v = byInv[it.invoice_id];
      if (!v || !live(v) || !inRange(v.at, from, to)) return;
      var c = lineCost(it.qty_m, it.cost_p);
      if (v.kind === 'sale') cogs += c; else if (v.kind === 'sale_return') cogsRet += c;
    });
    var othIn = 0, exp = 0;
    txns.forEach(function (t) {
      if (!live(t) || t.invoice_id || !inRange(t.at, from, to)) return;
      var c = byCat[t.category_id];
      if (!c) return;
      if (c.kind === 'income') othIn += Number(t.amount_p) || 0;
      else if (c.kind === 'expense') exp += Number(t.amount_p) || 0;
    });
    var gross = (sales - saleRet) - (cogs - cogsRet);
    return {
      sales_p: sales, sales_return_p: saleRet, purchase_p: pur, purchase_return_p: purRet,
      cogs_p: cogs - cogsRet, gross_p: gross, income_p: othIn, expense_p: exp,
      net_p: gross + othIn - exp, discount_p: disc, extra_p: extra
    };
  }

  /* ---- বাকির বয়স (০-৩০ / ৩১-৬০ / ৬১-৯০ / ৯০+) ---- */
  function ageing(pid, invoices, txns, now) {
    now = now || Date.now();
    var b = [0, 0, 0, 0], day = 86400000, list = [];
    (invoices || []).filter(function (v) { return live(v) && v.party_id === pid && !isReturn(v.kind); })
      .forEach(function (v) {
        var due = invPaid(v, txns).due_p;
        if (due <= 0) return;
        var age = Math.floor((now - new Date(v.at).getTime()) / day);
        var i = age <= 30 ? 0 : age <= 60 ? 1 : age <= 90 ? 2 : 3;
        b[i] += due; list.push({ id: v.id, no: v.no, at: v.at, due_p: due, age: age });
      });
    list.sort(function (x, y) { return x.age > y.age ? -1 : 1; });
    return { b30: b[0], b60: b[1], b90: b[2], b90p: b[3], total: b[0] + b[1] + b[2] + b[3], list: list };
  }

  /* ---- ক্যাশবুক: প্রারম্ভিক + চলতি ব্যালেন্স ---- */
  function cashbook(acct, txns, from, to) {
    var list = (txns || []).filter(function (t) { return live(t) && t.account_id === acct.id; })
      .sort(function (x, y) { return new Date(x.at) - new Date(y.at); });
    var opening = Number(acct.opening_p) || 0, run = opening, rows = [];
    list.forEach(function (t) {
      var ts = new Date(t.at).getTime(), amt = Number(t.amount_p) || 0;
      if (from && ts < from) opening += t.direction === 'in' ? amt : -amt;
    });
    run = opening;
    list.forEach(function (t) {
      var ts = new Date(t.at).getTime(), amt = Number(t.amount_p) || 0;
      if (from && ts < from) return;
      if (to && ts > to) return;
      run += t.direction === 'in' ? amt : -amt;
      rows.push({ id: t.id, at: t.at, direction: t.direction, amount_p: amt, ref: t.ref, note: t.note, bal_p: run });
    });
    return { opening_p: opening, rows: rows, closing_p: run };
  }

  /* ---- CSV (Excel/Sheets-এ খোলে; কমা/উদ্ধৃতি/নতুন লাইন নিরাপদে হ্যান্ডেল) ---- */
  function csv(rows) {
    return (rows || []).map(function (r) {
      return (r || []).map(function (c) {
        var s = c == null ? '' : String(c);
        return /[",\n\r;]/.test(s) ? '"' + s.replace(/"/g, '""') + '"' : s;
      }).join(',');
    }).join('\r\n');
  }

  /* ---- কথায় টাকা (বাংলা: কোটি/লক্ষ/হাজার · ইংরেজি: million/thousand) ---- */
  var BNW = ('শূন্য এক দুই তিন চার পাঁচ ছয় সাত আট নয় দশ এগারো বারো তেরো চৌদ্দ পনেরো ষোল সতেরো আঠারো উনিশ কুড়ি ' +
    'একুশ বাইশ তেইশ চব্বিশ পঁচিশ ছাব্বিশ সাতাশ আটাশ ঊনত্রিশ ত্রিশ একত্রিশ বত্রিশ তেত্রিশ চৌত্রিশ পঁয়ত্রিশ ছত্রিশ সাঁইত্রিশ আটত্রিশ ঊনচল্লিশ চল্লিশ ' +
    'একচল্লিশ বিয়াল্লিশ তেতাল্লিশ চুয়াল্লিশ পঁয়তাল্লিশ ছেচল্লিশ সাতচল্লিশ আটচল্লিশ ঊনপঞ্চাশ পঞ্চাশ একান্ন বায়ান্ন তিপ্পান্ন চুয়ান্ন পঞ্চান্ন ছাপ্পান্ন সাতান্ন আটান্ন ঊনষাট ষাট ' +
    'একষট্টি বাষট্টি তেষট্টি চৌষট্টি পঁয়ষট্টি ছেষট্টি সাতষট্টি আটষট্টি ঊনসত্তর সত্তর একাত্তর বাহাত্তর তিয়াত্তর চুয়াত্তর পঁচাত্তর ছিয়াত্তর সাতাত্তর আটাত্তর ঊনআশি আশি ' +
    'একাশি বিরাশি তিরাশি চুরাশি পঁচাশি ছিয়াশি সাতাশি আটাশি ঊননব্বই নব্বই একানব্বই বিরানব্বই তিরানব্বই চুরানব্বই পঁচানব্বই ছিয়ানব্বই সাতানব্বই আটানব্বই নিরানব্বই').split(' ');
  var EN1 = 'zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen'.split(' ');
  var EN10 = 'twenty thirty forty fifty sixty seventy eighty ninety'.split(' ');
  function bnW(n) {
    if (n < 0) return 'ঋণাত্মক ' + bnW(-n);
    if (n < 100) return BNW[n];
    var o = [], cr = Math.floor(n / 1e7); n %= 1e7;
    var lk = Math.floor(n / 1e5); n %= 1e5;
    var th = Math.floor(n / 1000); n %= 1000;
    var hd = Math.floor(n / 100); n %= 100;
    if (cr) o.push(bnW(cr) + ' কোটি');
    if (lk) o.push(bnW(lk) + ' লক্ষ');
    if (th) o.push(bnW(th) + ' হাজার');
    if (hd) o.push(BNW[hd] + 'শত');
    if (n) o.push(BNW[n]);
    return o.join(' ');
  }
  function enW(n) {
    if (n < 0) return 'minus ' + enW(-n);
    if (n < 20) return EN1[n];
    if (n < 100) return EN10[Math.floor(n / 10) - 2] + (n % 10 ? ' ' + EN1[n % 10] : '');
    if (n < 1000) return EN1[Math.floor(n / 100)] + ' hundred' + (n % 100 ? ' ' + enW(n % 100) : '');
    var u = [[1e9, 'billion'], [1e6, 'million'], [1000, 'thousand']];
    for (var i = 0; i < u.length; i++) {
      if (n >= u[i][0]) {
        var q = Math.floor(n / u[i][0]);
        return enW(q) + ' ' + u[i][1] + (n % u[i][0] ? ' ' + enW(n % u[i][0]) : '');
      }
    }
    return String(n);
  }
  function words(p, lang) {
    p = Math.round(Number(p) || 0);
    var neg = p < 0; p = Math.abs(p);
    var tk = Math.floor(p / 100), ps = p % 100;
    if (lang === 'en') {
      var s = enW(tk) + ' Taka' + (ps ? ' and ' + enW(ps) + ' Paisa' : '') + ' only';
      return (neg ? 'Minus ' : '') + s.charAt(0).toUpperCase() + s.slice(1);
    }
    return (neg ? 'ঋণাত্মক ' : '') + bnW(tk) + ' টাকা' + (ps ? ' ' + bnW(ps) + ' পয়সা' : '') + ' মাত্র';
  }

  /* ---- জমা দেওয়ার আগে যাচাই: ভুল ইনপুট, শূন্য/ঋণাত্মক, ছাড়ের সীমা, স্টক ---- */
  function validateInvoice(draft, ctx) {
    ctx = ctx || {};
    var errs = [], warns = [];
    var items = (draft.items || []).filter(function (i) { return i.product_id || String(i.name || '').trim(); });
    var tot = invTotals(items, draft.disc_p, draft.extra_p);
    if (!items.length) errs.push('কমপক্ষে একটি পণ্য/সেবা যোগ করুন');
    items.forEach(function (it, i) {
      var qm = Number(it.qty_m) || 0, pr = Number(it.price_p) || 0, d = Number(it.disc_p) || 0;
      if (qm <= 0) errs.push((i + 1) + ' নম্বর লাইনে পরিমাণ ০ বা ঋণাত্মক হতে পারে না');
      if (pr < 0) errs.push((i + 1) + ' নম্বর লাইনে দর ঋণাত্মক হতে পারে না');
      if (d < 0) errs.push((i + 1) + ' নম্বর লাইনে ছাড় ঋণাত্মক হতে পারে না');
      else if (d > lineTotal(qm, pr, 0)) errs.push((i + 1) + ' নম্বর লাইনে ছাড় দরের চেয়ে বেশি');
    });
    if ((Number(draft.disc_p) || 0) < 0 || (Number(draft.extra_p) || 0) < 0) errs.push('ছাড় বা অতিরিক্ত চার্জ ঋণাত্মক হতে পারে না');
    if ((Number(draft.disc_p) || 0) > tot.subtotal_p) errs.push('মোট ছাড় উপ-মোটের চেয়ে বেশি হতে পারে না');
    var paid = Number(draft.paid_p) || 0;
    if (paid < 0) errs.push('পরিশোধ ঋণাত্মক হতে পারে না');
    if (paid > tot.total_p) errs.push('পরিশোধ মোট টাকার চেয়ে বেশি হতে পারে না');
    if (paid > 0 && !draft.account_id) errs.push('টাকা কোথায় ঢুকল/বেরোল — একটি হিসাব নির্বাচন করুন');
    var needsParty = draft.kind === 'purchase' || draft.kind === 'purchase_return' || paid < tot.total_p;
    if (needsParty && !draft.party_id) errs.push('গ্রাহক/সরবরাহকারী নির্বাচন করুন (বাকি তার খাতায় যাবে)');
    if (draft.kind === 'sale' && ctx.products) {
      var byId = {}, st = {};
      ctx.products.forEach(function (p) { byId[p.id] = p; });
      (ctx.moves || []).forEach(function (m) { st[m.product_id] = (st[m.product_id] || 0) + (Number(m.qty_m) || 0); });
      items.forEach(function (it) {
        var p = byId[it.product_id]; if (!p) return;
        var avail = st[p.id] || 0;
        if (avail > 0 && (Number(it.qty_m) || 0) > avail) {
          warns.push(p.name + ': স্টকে আছে ' + qfmt(avail) + ', বিক্রয় হচ্ছে ' + qfmt(it.qty_m));
        }
      });
    }
    return { errors: errs, warns: warns, totals: tot };
  }

  g.AccEngine = {
    digits: digits, bn: bn, paisa: paisa, money: money, taka: taka, qty: qty, qfmt: qfmt,
    mulDiv: mulDiv, lineTotal: lineTotal, lineCost: lineCost, invTotals: invTotals,
    settleDir: settleDir, stockSign: stockSign, isReturn: isReturn, inRange: inRange, sum: sum, live: live,
    invPaid: invPaid, partyDue: partyDue, acctBal: acctBal, stockOf: stockOf, stockValue: stockValue,
    pnl: pnl, ageing: ageing, cashbook: cashbook, csv: csv, words: words, validateInvoice: validateInvoice
  };
})(typeof window !== 'undefined' ? window : this);

