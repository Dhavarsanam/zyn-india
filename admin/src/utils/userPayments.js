// ZYN India user payments, as in lib/payments/plans.dart and ad_pricing.dart:
// a subscription to see sellers' numbers, and OLX-style ad posting (free ads
// per category every 30 days, then a paid post; any ad can be Featured).
// Paid through Razorpay; prices include GST. Receipts start with "ZYN-".
import { isFeaturedNow } from './dealerPayments';

/** Placeholder prices until confirmed (Settings › User pricing). */
export const DEFAULT_USER_PRICING = {
  quotaDays: 30,
  plans: [
    { id: 'sub_1m', title: '1 month', price: 99, days: 30 },
    { id: 'sub_3m', title: '3 months', price: 249, days: 90 },
    { id: 'sub_12m', title: '12 months', price: 799, days: 365 },
  ],
  freeAds: { car: 1, bike: 2, phone: 3, electronics: 3, land: 1 },
  postPrice: { car: 149, bike: 49, phone: 29, electronics: 29, land: 199 },
  featuredPrice: 99,
  featuredDays: 7,
  confirmed: false,
};

export const userPricingOf = (db) => {
  const s = db.settings?.userPricing ?? {};
  return {
    ...DEFAULT_USER_PRICING,
    ...s,
    freeAds: { ...DEFAULT_USER_PRICING.freeAds, ...s.freeAds },
    postPrice: { ...DEFAULT_USER_PRICING.postPrice, ...s.postPrice },
    plans: s.plans ?? DEFAULT_USER_PRICING.plans,
  };
};

const DAY = 24 * 3600 * 1000;

/** On a paid (or admin-given) subscription right now. */
export const isSubscribed = (u, now = Date.now()) => !!u?.planUntil && new Date(u.planUntil).getTime() > now;

/** Plan ids: sub_1m, post_car, featured_7d, post_bike+featured_7d … */
export const userPlanTypes = (planId) => [
  ...(planId.startsWith('sub_') ? ['subscription'] : []),
  ...(planId.includes('post_') ? ['ad_post'] : []),
  ...(planId.includes('featured') ? ['featured'] : []),
];
export const USER_PLAN_TYPE_LABELS = { subscription: 'Subscription', ad_post: 'Ad post', featured: 'Featured' };

/** Plan state, free ads left per category, Featured ads and payments for one user. */
export function userPlan(db, user, now = Date.now()) {
  const pr = userPricingOf(db);
  const since = now - pr.quotaDays * DAY;
  const active = isSubscribed(user, now);
  const plan = pr.plans.find((p) => p.id === user.planId);
  const recent = (user.adLog ?? []).filter((e) => new Date(e.at).getTime() > since && e.kind === 'free');
  const freeAdsLeft = Object.fromEntries(
    Object.entries(pr.freeAds).map(([t, n]) => [t, Math.max(0, n - recent.filter((e) => e.type === t).length)]),
  );
  const ads = db.listings.filter((l) => l.sellerId === user.id);
  return {
    active,
    expired: !active && !!user.planUntil,
    title: plan?.title ?? (user.planId ? user.planId : null),
    until: user.planUntil ?? null,
    given: !!user.planGiven,
    freeAdsLeft,
    featuredRunning: ads.filter((l) => isFeaturedNow(l, now)),
    featuredWaiting: ads.filter((l) => l.adPayment?.featured && !l.featuredFrom),
    payments: (db.payments ?? []).filter((p) => p.userId === user.id).sort((a, b) => new Date(b.at) - new Date(a.at)),
  };
}

/** "3 months · till 12 Feb 2027", "Expired 2 Nov 2026" or "Free". */
export function planLabel(db, user, fmt) {
  const p = userPlan(db, user);
  if (p.active) return `${p.title ?? 'Plan'} · till ${fmt(p.until)}`;
  if (p.expired) return `Expired ${fmt(p.until)}`;
  return 'Free';
}
