// What the Approvals page shows: stored change requests (ad edits, profile and
// dealer changes) plus things already waiting elsewhere — pending new ads and
// pending KYC documents — so the admin has one queue.
import {
  BUSINESS_TYPES, findPhones, formatPhone, formatPrice, isValidGstin, isValidMobile,
  listingTitle, normalizeMobile, panInGstin,
} from './format';
import { DOC_TYPES } from './kyc';
import { adPaidPaise, rupees } from './dealerPayments';

export const KINDS = {
  new_ad: 'New ad',
  ad_edit: 'Ad edit',
  profile_change: 'Profile change',
  dealer_change: 'Dealer profile change',
  kyc_doc: 'KYC document',
};

export const FIELD_LABELS = {
  price: 'Price',
  deposit: 'Deposit',
  customTitle: 'Title',
  description: 'Description',
  photos: 'Photos',
  location: 'Location',
  negotiable: 'Negotiable',
  name: 'Name',
  phone: 'Mobile number',
  email: 'Email',
  city: 'City',
  gstin: 'GSTIN',
  address: 'Address',
  contactPerson: 'Contact person',
};

export function showValue(field, v) {
  if (v == null || v === '') return '—';
  if (field === 'price' || field === 'deposit') return formatPrice(v);
  if (field === 'phone') return formatPhone(v);
  if (field === 'photos') return `${v.length} photo${v.length === 1 ? '' : 's'}`;
  if (typeof v === 'boolean') return v ? 'Yes' : 'No';
  return String(v);
}

/**
 * Warnings for one item: [{ level: 'block' | 'warn', text }].
 * 'block' means approving would break something (e.g. a login number clash).
 */
export function flagsFor(db, item) {
  const out = [];
  const add = (level, text) => out.push({ level, text });
  const ch = item.changes ?? {};

  if (item.kind === 'ad_edit' || item.kind === 'new_ad') {
    const l = db.listings.find((x) => x.id === item.targetId);
    if (!l) add('block', 'The ad no longer exists');
    if (ch.price && ch.price.from) {
      const pct = Math.round(((ch.price.to - ch.price.from) / ch.price.from) * 100);
      if (pct <= -25) add('warn', `Price cut by ${-pct}% — check it isn’t a bait price`);
      if (pct >= 50) add('warn', `Price raised by ${pct}%`);
    }
    for (const f of ['customTitle', 'description']) {
      const text = item.kind === 'new_ad' ? l?.[f] : ch[f]?.to;
      const phones = findPhones(text);
      if (phones.length) add('warn', `Phone number in the ${FIELD_LABELS[f].toLowerCase()} (${phones[0].trim()})`);
    }
    if (item.kind === 'new_ad' && l && adPaidPaise(l) > 0) {
      add('warn', `Paid ${rupees(adPaidPaise(l))} – if you reject, refund it from the Razorpay dashboard`);
    }
    if (ch.photos && ch.photos.to.length < ch.photos.from.length) {
      const n = ch.photos.from.length - ch.photos.to.length;
      add('warn', `Removes ${n} photo${n > 1 ? 's' : ''}`);
    }
    if (ch.deposit && ch.deposit.to < ch.deposit.from / 2) add('warn', 'Deposit cut by more than half');
  }

  if (item.kind === 'profile_change' && ch.phone) {
    const to = normalizeMobile(ch.phone.to);
    if (!isValidMobile(to)) add('block', 'New number isn’t a valid mobile number');
    const other = db.users.find((u) => u.id !== item.targetId && normalizeMobile(u.phone) === to);
    if (other) add('block', `${other.name} already logs in with this number`);
    else add('warn', 'Mobile is the login — confirm the user asked for this (e.g. call the old number)');
  }

  if (item.kind === 'dealer_change') {
    const d = db.dealers.find((x) => x.id === item.targetId);
    if (ch.gstin) {
      if (!isValidGstin(ch.gstin.to)) add('block', 'New GSTIN isn’t valid');
      const pan = (d?.kyc ?? []).find((k) => k.type === 'pan' && k.status !== 'rejected')?.number;
      if (pan && isValidGstin(ch.gstin.to) && panInGstin(ch.gstin.to) !== pan) add('warn', `GSTIN’s PAN (${panInGstin(ch.gstin.to)}) doesn’t match their PAN on file (${pan})`);
    }
    if (d?.verified && (ch.name || ch.gstin)) add('warn', 'Verified dealer — the badge stays on after this change');
  }

  if (item.kind === 'kyc_doc' && !item.doc.fileId) add('warn', 'No photo or PDF attached');
  return out;
}

/** Everything waiting, newest first. */
export function pendingItems(db) {
  const items = [];
  for (const l of db.listings) {
    if (l.status !== 'pending') continue;
    items.push({
      id: `new_${l.id}`,
      kind: 'new_ad',
      targetId: l.id,
      byId: l.sellerId,
      byName: l.sellerName,
      createdAt: l.postedAt,
      status: 'pending',
      subtitle: [l.rentPeriod ? 'Rental' : 'For sale', BUSINESS_TYPES.includes(l.sellerType) ? l.sellerType : null].filter(Boolean).join(' · '),
    });
  }
  for (const r of db.requests ?? []) if (r.status === 'pending') items.push(r);
  for (const d of db.dealers) {
    for (const doc of d.kyc ?? []) {
      if (doc.status !== 'pending') continue;
      items.push({ id: `kyc_${doc.id}`, kind: 'kyc_doc', targetId: d.id, byId: d.id, byName: d.name, createdAt: doc.addedAt, status: 'pending', doc });
    }
  }
  return items.sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt));
}

/** One-line title for an item. */
export function titleFor(db, item) {
  if (item.kind === 'new_ad' || item.kind === 'ad_edit') {
    const l = db.listings.find((x) => x.id === item.targetId);
    return l ? listingTitle(l) : item.targetId;
  }
  if (item.kind === 'kyc_doc') return DOC_TYPES[item.doc.type]?.label ?? 'Document';
  return item.byName;
}
