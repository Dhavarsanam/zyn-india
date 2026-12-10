// ZYN Business dealer payments, as in zyn-business/lib/payments/ad_pricing.dart
// and plans.dart. Dealers pay ZYN for Premium and for car ads / Featured on
// ZYN India — never for the cars themselves (buyer ↔ dealer money stays
// outside the app). Paid through Razorpay; prices include GST.

/** Placeholder prices until confirmed (Settings › Dealer pricing). */
export const DEFAULT_PRICING = {
  quotaDays: 30,
  freeCarAds: 3,
  carAdPrice: 149,
  featuredPrice: 99,
  featuredDays: 7,
  premiumPrice: 1999,
  premiumDays: 30,
  premiumFreeFeatured: 5,
  confirmed: false,
};

export const pricingOf = (db) => ({ ...DEFAULT_PRICING, ...db.settings?.dealerPricing });

/** "Paid by" company shown on receipts. */
export const COMPANY = 'Zynora Technology Private Limited';

const DAY = 24 * 3600 * 1000;

/** ₹ with Indian grouping from paise, like the app's rupeeText: 12500000 → "₹1,25,000". */
export function rupees(paise) {
  const r = String(Math.round((paise ?? 0) / 100));
  if (r.length <= 3) return `₹${r}`;
  let rest = r.slice(0, -3);
  const groups = [];
  while (rest.length > 2) {
    groups.unshift(rest.slice(-2));
    rest = rest.slice(0, -2);
  }
  if (rest) groups.unshift(rest);
  return `₹${groups.join(',')},${r.slice(-3)}`;
}

/** Plan ids: premium_1m, car_post, featured_7d, car_post+featured_7d. */
export const isPremiumPlan = (planId) => planId.startsWith('premium');
export const planTypes = (planId) => [
  ...(isPremiumPlan(planId) ? ['premium'] : []),
  ...(planId.includes('car_post') ? ['car_ad'] : []),
  ...(planId.includes('featured') ? ['featured'] : []),
];
export const PLAN_TYPE_LABELS = { premium: 'Premium', car_ad: 'Car ad', featured: 'Featured' };

/** Whether [l] is Featured right now. */
export const isFeaturedNow = (l, now = Date.now()) =>
  !!l.featuredUntil && new Date(l.featuredFrom ?? 0).getTime() <= now && new Date(l.featuredUntil).getTime() > now;

/** Tag for a dealer car ad in Approvals: "Free ad", "Paid ₹149" or "Premium". */
export function adPaymentTag(l) {
  const p = l.adPayment;
  if (!p) return null;
  if (p.kind === 'premium') return 'Premium';
  if (p.kind === 'paid') return `Paid ${rupees(p.adPaise)}`;
  return 'Free ad';
}

/** What the dealer paid for this ad in total (car ad + Featured), in paise. */
export const adPaidPaise = (l) => (l.adPayment?.adPaise ?? 0) + (l.adPayment?.featured?.paise ?? 0);

/** Plan, free ads left, Featured cars running and payments for one dealer. */
export function dealerPlan(db, dealer, now = Date.now()) {
  const pr = pricingOf(db);
  const since = now - pr.quotaDays * DAY;
  const premium = dealer.premiumUntil && new Date(dealer.premiumUntil).getTime() > now;
  const recent = (dealer.carAdLog ?? []).filter((e) => new Date(e.at).getTime() > since);
  const freeUsed = recent.filter((e) => e.kind === 'free').length;
  const featuredUsed = recent.filter((e) => e.featuredIncluded).length;
  const cars = db.listings.filter((l) => l.sellerId === dealer.id);
  return {
    premium,
    premiumUntil: premium ? dealer.premiumUntil : null,
    freeAdsLeft: premium ? null : Math.max(0, pr.freeCarAds - freeUsed),
    freeFeaturedLeft: premium ? Math.max(0, pr.premiumFreeFeatured - featuredUsed) : 0,
    featuredRunning: cars.filter((l) => isFeaturedNow(l, now)),
    featuredWaiting: cars.filter((l) => l.adPayment?.featured && !l.featuredFrom),
    payments: (db.payments ?? []).filter((p) => p.dealerId === dealer.id).sort((a, b) => new Date(b.at) - new Date(a.at)),
  };
}
