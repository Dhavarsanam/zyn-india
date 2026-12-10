// Browser side of ZYN AI. Calls /api/ai/* on the admin's own server
// (server/ai.js), which holds the API key and talks to Claude.
import { BUSINESS_TYPES, cityOf, listingTitle } from '../utils/format';
import { isSubscribed } from '../utils/userPayments';
import { demoAnswer } from './aiDemo';

/**
 * Asks the real AI. With no API key (or no AI server, e.g. a static build)
 * it answers with a labelled demo answer instead, so every AI feature can be
 * tried. Other errors (rate limits, network) are shown as errors.
 */
export async function callAi(task, payload) {
  let res;
  try {
    res = await fetch(`/api/ai/${task}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
    });
  } catch {
    return demoOr(task, payload, 'Cannot reach the AI server. Is `npm run dev` running?');
  }
  const body = await res.json().catch(() => ({}));
  if (res.status === 401 || res.status === 404) return demoOr(task, payload, body.error);
  if (!res.ok) throw new Error(body.error || `AI request failed (${res.status})`);
  return body;
}

async function demoOr(task, payload, error) {
  const answer = demoAnswer(task, payload);
  if (!answer) throw new Error(error || 'AI is not set up');
  // Feels like a real request, and shows the loading state.
  await new Promise((r) => setTimeout(r, 700));
  return answer;
}

export const aiStatus = () => fetch('/api/ai/status').then((r) => r.json()).catch(() => null);

// Only what the AI needs; phone numbers, emails and ID numbers stay out.
const adFields = (l) => ({
  id: l.id,
  category: l.type,
  title: listingTitle(l),
  brand: l.brand,
  model: l.model,
  variant: l.variant,
  type: l.bodyType,
  year: l.year,
  price: l.price,
  rentPeriod: l.rentPeriod || undefined,
  deposit: l.deposit ?? undefined,
  negotiable: l.negotiable,
  location: l.location,
  status: l.status,
  seller: l.sellerName,
  sellerType: l.sellerType,
  verifiedDealer: l.sellerVerified,
  postedAt: l.postedAt,
});

const fullAd = (l) => ({
  ...adFields(l),
  kmDriven: l.kmDriven || undefined,
  fuel: l.fuel || undefined,
  transmission: l.transmission || undefined,
  owners: l.type === 'car' || l.type === 'bike' ? l.owners : undefined,
  registration: l.registration || undefined,
  insurance: l.insurance || undefined,
  condition: l.condition || undefined,
  storageGb: l.storageGb ?? undefined,
  ramGb: l.ramGb ?? undefined,
  batteryHealth: l.batteryHealth ?? undefined,
  box: l.hasBox,
  bill: l.hasBill,
  areaSqft: l.areaSqft ?? undefined,
  approval: l.approval || undefined,
  facing: l.facing || undefined,
  patta: l.type === 'land' ? l.patta : undefined,
  exchange: l.exchange,
  loan: l.finance,
  photos: l.photos?.length ?? 0,
  description: l.description,
});

export function listingReviewPayload(db, l) {
  const similar = db.listings
    .filter((x) => x.id !== l.id && x.type === l.type && x.status === 'active' && !!x.rentPeriod === !!l.rentPeriod)
    .map((x) => ({ ...adFields(x), same: (x.brand === l.brand && x.model === l.model) || x.bodyType === l.bodyType }))
    .sort((a, b) => b.same - a.same)
    .slice(0, 12);
  return { listing: fullAd(l), similar };
}

export function reportPayload(db, r) {
  const l = db.listings.find((x) => x.id === r.listingId);
  return {
    report: { reason: r.reason, note: r.note, reportedAt: r.createdAt },
    listing: l && fullAd(l),
    otherReports: db.reports.filter((x) => x.listingId === r.listingId && x.id !== r.id).map((x) => ({ reason: x.reason, status: x.status })),
    sellerAds: l ? db.listings.filter((x) => x.sellerId === l.sellerId && x.id !== l.id).map(adFields) : [],
    chats: db.chats.filter((c) => c.listingId === r.listingId).map((c) => c.messages.map((m) => `${m.from}: ${m.text}`)),
  };
}

export const chatPayload = (c) => ({
  chat: { ad: c.listingTitle, messages: c.messages.map((m) => ({ from: m.from, text: m.text, time: m.time })) },
});

export function dealerPayload(db, d) {
  const ads = db.listings.filter((l) => l.sellerId === d.id);
  return {
    dealer: {
      name: d.name,
      type: d.businessType,
      contactPerson: d.contactPerson,
      hasPhone: !!d.phone,
      city: d.city,
      address: d.address,
      gstin: d.gstin,
      exchange: d.exchange,
      loans: d.finance,
      memberSince: d.memberSince,
      verified: d.verified,
    },
    // Document types and their check status only — never the numbers or files.
    kycDocuments: (d.kyc ?? []).map((k) => ({ type: k.type, status: k.status, reason: k.reason || undefined, hasFile: !!k.fileId, nameOnDoc: k.nameOnDoc })),
    ads: ads.map(fullAd),
    reviews: db.reviews.filter((r) => r.sellerId === d.id).map(({ rating, text }) => ({ rating, text })),
    reports: db.reports.filter((r) => ads.some((a) => a.id === r.listingId)).map(({ reason, status }) => ({ reason, status })),
  };
}

/** Compact view of the whole admin for the assistant. */
export function snapshot(db) {
  const today = new Date().toISOString().slice(0, 10);
  return {
    today,
    ads: db.listings.map((l) => ({ ...adFields(l), city: cityOf(l.location), views: l.views, chats: l.chats })),
    users: db.users.map((u) => ({ name: u.name, city: u.city, subscribed: isSubscribed(u), plan: u.planId ?? undefined, planUntil: u.planUntil?.slice(0, 10), passwordSet: u.passwordSet, status: u.status, joined: u.joinedAt?.slice(0, 10) })),
    dealers: db.dealers.map((d) => ({ name: d.name, type: d.businessType, city: d.city, verified: d.verified, status: d.status, gstin: !!d.gstin })),
    reports: db.reports.map((r) => ({ ad: r.listingId, reason: r.reason, status: r.status, at: r.createdAt?.slice(0, 10) })),
    reviews: db.reviews.map((r) => ({ seller: r.sellerId, rating: r.rating, status: r.status })),
    businessTypes: BUSINESS_TYPES,
  };
}
