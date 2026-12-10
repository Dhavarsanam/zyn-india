// Demo answers for ZYN AI, used while no Anthropic API key is set, so the
// admin can see how each AI feature looks and works. They are simple rules
// over the same data the real AI gets — not Claude. Every answer carries
// `_demo: true` and the UI labels it "Demo answer".
import { findPhones } from '../utils/format';

const RISKY = /advance|upi|otp|gift card|send money|pay first|courier charge/i;
const median = (xs) => {
  const s = [...xs].sort((a, b) => a - b);
  return s.length ? s[Math.floor(s.length / 2)] : null;
};
const inr = (n) => `₹${Number(n).toLocaleString('en-IN')}`;
const plural = (n, word) => `${n} ${word}${n === 1 ? '' : 's'}`;

const demo = {
  'review-listing'({ listing: l, similar = [] }) {
    const issues = [];
    const phones = findPhones(`${l.title} ${l.description}`);
    if (phones.length) issues.push(`Phone number in the ad text (${phones[0].trim()}) — only subscribers should see numbers.`);
    if (!l.photos) issues.push('No photos.');
    if ((l.description ?? '').length < 60) issues.push('Description is very short; ask for condition and reason for selling.');
    if (/advance|token amount|pay first/i.test(l.description ?? '')) issues.push('Asks for an advance payment — a common scam sign.');
    const same = similar.filter((s) => s.same).map((s) => s.price);
    const m = median(same.length ? same : similar.map((s) => s.price));
    let priceCheck = 'Not enough similar ads to compare.';
    let low = false;
    if (m) {
      const pct = Math.round(((l.price - m) / m) * 100);
      low = pct <= -35;
      priceCheck = `${inr(l.price)} vs a typical ${inr(m)} for similar live ads (${pct >= 0 ? '+' : ''}${pct}%).${low ? ' Much lower than usual — check it isn’t a bait price.' : pct >= 40 ? ' On the high side.' : ' Looks normal.'}`;
      if (low) issues.push('Price far below similar ads.');
    }
    const risk = low || issues.some((i) => /scam/.test(i)) ? 'high' : issues.length ? 'medium' : 'low';
    return {
      verdict: risk === 'high' ? 'reject' : issues.length ? 'needs_changes' : 'approve',
      risk,
      summary:
        risk === 'high'
          ? 'Signs of a bait or scam ad — hold it and contact the seller.'
          : issues.length
            ? 'Mostly fine, but fix the points below before it goes live.'
            : 'Complete details, normal price and no warning signs.',
      issues,
      price_check: priceCheck,
      suggested_title: l.title && l.title.length < 18 ? `${l.title} ${l.year ?? ''} ${l.fuel ?? ''}`.replace(/\s+/g, ' ').trim().slice(0, 70) : '',
    };
  },

  'report-advice'({ report, listing, otherReports = [], chats = [] }) {
    const chatText = chats.flat().join(' ');
    const scam = report.reason === 'Fraud / scam' || RISKY.test(`${report.note} ${chatText}`);
    const repeated = otherReports.length >= 1;
    const action = scam && (repeated || RISKY.test(chatText)) ? 'block' : scam || ['Offensive content', 'Fake photos', 'Already sold'].includes(report.reason) ? 'remove' : repeated ? 'remove' : 'dismiss';
    const reason = {
      block: `Reported as “${report.reason}”${RISKY.test(chatText) ? ' and the chat asks for money up front' : ''}${repeated ? `, with ${otherReports.length + 1} reports on this ad` : ''}. That is a clear fraud pattern, so block the seller.`,
      remove: `“${report.reason}” is a fair complaint for this ad${repeated ? ` and it has ${otherReports.length + 1} reports` : ''}. Hide the ad; the seller can post it again with correct details.`,
      dismiss: `“${report.reason}” alone doesn’t break the rules and the ad looks normal. Keep it live.`,
    }[action];
    return {
      action,
      confidence: action === 'dismiss' ? 'medium' : scam ? 'high' : 'medium',
      reason,
      message_to_seller:
        action === 'dismiss'
          ? ''
          : `Hi ${listing?.seller ?? ''}, your ad “${listing?.title ?? ''}” was ${action === 'block' ? 'removed and your account is blocked' : 'hidden'} after a buyer report (${report.reason}). Please contact ZYN support if you think this is a mistake.`,
    };
  },

  'chat-scan'({ chat }) {
    const signals = [];
    for (const m of chat.messages) {
      if (/advance|pay first|token/i.test(m.text)) signals.push(`${m.from} asks for money before meeting: “${m.text.slice(0, 60)}”`);
      else if (/upi|gpay|phonepe/i.test(m.text)) signals.push(`UPI payment mentioned by ${m.from}`);
      else if (/otp/i.test(m.text)) signals.push('Asks for an OTP — never share OTPs');
      else if (findPhones(m.text).length) signals.push(`${m.from} shares a phone number to move off ZYN chat`);
    }
    const risk = signals.some((s) => /money|OTP/.test(s)) ? 'high' : signals.length ? 'medium' : 'low';
    return {
      risk,
      signals,
      advice: risk === 'high' ? 'Flag the chat, warn the buyer not to pay before seeing the item, and review the seller’s other ads.' : risk === 'medium' ? 'Keep an eye on it; no action needed yet.' : 'Normal buyer–seller chat. Nothing to do.',
    };
  },

  'dealer-check'({ dealer, ads = [], reviews = [], reports = [], kycDocuments = [] }) {
    const ok = (type) => kycDocuments.some((k) => k.type === type && k.status === 'verified');
    const idOk = ['aadhaar', 'voter', 'passport', 'licence'].some(ok);
    const bizOk = ['gst', 'trade', 'rera'].some(ok);
    const gstinOk = /^33[A-Z]{5}\d{4}[A-Z][1-9A-Z]Z[0-9A-Z]$/.test(dealer.gstin ?? '');
    const avg = reviews.length ? reviews.reduce((s, r) => s + r.rating, 0) / reviews.length : null;
    const checks = [
      { item: 'PAN card', ok: ok('pan'), note: ok('pan') ? 'Verified' : 'Not verified yet' },
      { item: 'Owner ID', ok: idOk, note: idOk ? 'Verified' : 'Aadhaar / Voter ID / Passport / DL needed' },
      { item: 'Business proof', ok: bizOk, note: bizOk ? 'Verified' : 'GST, Trade licence or RERA needed' },
      { item: 'GSTIN', ok: !dealer.gstin || gstinOk, note: dealer.gstin ? (gstinOk ? 'Tamil Nadu GSTIN, format OK' : 'Format looks wrong') : 'Not given (fine for small dealers)' },
      { item: 'Address vs ads', ok: ads.every((a) => a.location?.includes(dealer.city)), note: `${plural(ads.length, 'ad')}, around ${dealer.city}` },
      { item: 'Reviews & reports', ok: reports.length === 0 && (avg ?? 5) >= 3, note: `${plural(reviews.length, 'review')}${avg ? `, ${avg.toFixed(1)}★` : ''}; ${plural(reports.length, 'report')}` },
    ];
    const allKyc = ok('pan') && idOk && bizOk;
    return {
      recommendation: allKyc && reports.length === 0 ? 'verify' : reports.length > 1 ? 'do_not_verify' : 'ask_for_documents',
      checks,
      summary: allKyc ? 'KYC is complete and nothing looks wrong — fine to verify.' : 'Some KYC documents are missing or not checked yet. Ask the dealer for them first.',
    };
  },

  'write-notification'({ brief }) {
    const b = brief.trim().replace(/\.$/, '');
    return {
      title_en: b.length > 40 ? `${b.slice(0, 40).trim()}…` : b,
      body_en: `${b}. Open ZYN now and check the latest ads near you.`.slice(0, 200),
      title_ta: 'ZYN-ல் புதியது!',
      body_ta: `${b}. உங்கள் அருகில் உள்ள புதிய விளம்பரங்களை இப்போதே ZYN-ல் பாருங்கள்.`.slice(0, 200),
    };
  },

  'change-review'({ warnings = [], kind }) {
    const block = warnings.some((w) => /already logs in|isn’t valid|no longer exists/.test(w));
    const serious = warnings.some((w) => /bait|Phone number|doesn’t match/.test(w));
    return {
      recommendation: block || serious ? 'reject' : 'approve',
      risk: block ? 'high' : serious ? 'medium' : 'low',
      reason: block
        ? `This ${kind.toLowerCase()} can’t go through as is: ${warnings[0]}.`
        : serious
          ? `${warnings[0]}. Ask the person to fix it, then approve.`
          : `Nothing unusual in this ${kind.toLowerCase()}.`,
    };
  },

  ask({ question, snapshot: s }) {
    const q = question.toLowerCase();
    const live = s.ads.filter((a) => a.status === 'active');
    const lines = [];
    if (/pending|review first|first/.test(q)) {
      const p = s.ads.filter((a) => a.status === 'pending');
      lines.push(`${p.length} ads are waiting:`, ...p.map((a) => `• ${a.title} (${a.id}) — ${inr(a.price)}, ${a.sellerType}`), 'Start with the paid ones and any with a phone number in the text.');
    } else if (/chennai|car|average|evlo/.test(q)) {
      const cars = live.filter((a) => a.category === 'car' && a.city === 'Chennai');
      const avg = cars.length ? Math.round(cars.reduce((t, a) => t + a.price, 0) / cars.length) : 0;
      lines.push(`Chennai-la ${cars.length} live car ads irukku. Average price ${inr(avg)}.`, ...cars.slice(0, 5).map((a) => `• ${a.title} — ${inr(a.price)}`));
    } else if (/dealer|verif/.test(q)) {
      const d = s.dealers.filter((x) => !x.verified);
      lines.push(
        d.length === 1 ? '1 dealer isn’t verified:' : d.length ? `${d.length} dealers aren’t verified:` : 'All dealers are verified.',
        ...d.map((x) => `• ${x.name} (${x.type}, ${x.city})`),
      );
    } else if (/report/.test(q)) {
      const r = s.reports.filter((x) => x.status === 'open');
      lines.push(`${r.length} open reports:`, ...r.map((x) => `• ${x.ad}: ${x.reason}`));
    } else if (/view/.test(q)) {
      const v = [...live].sort((a, b) => b.views - a.views).filter((a) => a.chats < 3).slice(0, 5);
      lines.push('Most viewed ads with few chats:', ...v.map((a) => `• ${a.title} — ${a.views} views, ${a.chats} chats`), 'The price or photos may be putting buyers off.');
    } else if (/வாரம்|week|new ads|புதிய/.test(q)) {
      const wk = s.ads.filter((a) => Date.now() - new Date(a.postedAt) < 7 * 864e5);
      lines.push(`இந்த வாரம் ${wk.length} புதிய ads வந்துள்ளன.`, ...wk.slice(0, 5).map((a) => `• ${a.title}`));
    } else {
      lines.push(
        `Right now: ${live.length} live ads, ${s.ads.filter((a) => a.status === 'pending').length} waiting, ${s.reports.filter((r) => r.status === 'open').length} open reports, ${s.users.filter((u) => u.subscribed).length} users on a plan, ${s.dealers.length} dealers.`,
        'Ask about pending ads, a city, dealers, reports or views for details.',
      );
    }
    return { answer: lines.join('\n') };
  },
};

export function demoAnswer(task, payload) {
  const fn = demo[task];
  return fn ? { ...fn(payload), _demo: true } : null;
}
