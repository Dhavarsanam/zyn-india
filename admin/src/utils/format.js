// Same formatting as the app (lib/utils/format.dart, lib/data/dummy_data.dart).

const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/** Groups digits the Indian way: 1234567 -> 12,34,567. */
export function groupIndian(n) {
  if (n == null || Number.isNaN(n)) return '';
  const sign = n < 0 ? '-' : '';
  const s = String(Math.abs(Math.round(n)));
  if (s.length <= 3) return sign + s;
  const last3 = s.slice(-3);
  let rest = s.slice(0, -3);
  const parts = [];
  while (rest.length > 2) {
    parts.unshift(rest.slice(-2));
    rest = rest.slice(0, -2);
  }
  if (rest) parts.unshift(rest);
  return `${sign}${parts.join(',')},${last3}`;
}

export const formatPrice = (p) => `₹ ${groupIndian(p)}`;
export const formatKm = (km) => `${groupIndian(km)} km`;

const trim = (v) => v.toFixed(2).replace(/\.?0+$/, '');

/** Compact price: 545000 -> ₹ 5.45 L, 31500000 -> ₹ 3.15 Cr. */
export function formatLakh(p) {
  if (p >= 10000000) return `₹ ${trim(p / 10000000)} Cr`;
  if (p >= 100000) return `₹ ${trim(p / 100000)} L`;
  return formatPrice(p);
}

export const rentSuffix = { day: '/ day', month: '/ month', year: '/ year' };

export function priceText(l, short = false) {
  const p = short ? formatLakh(l.price) : formatPrice(l.price);
  return l.rentPeriod ? `${p} ${rentSuffix[l.rentPeriod] ?? ''}` : p;
}

export const formatDate = (d) => {
  const x = new Date(d);
  return `${x.getDate()} ${MONTHS[x.getMonth()]} ${x.getFullYear()}`;
};

export const formatTime = (d) => {
  const x = new Date(d);
  const h = x.getHours() % 12 === 0 ? 12 : x.getHours() % 12;
  return `${h}:${String(x.getMinutes()).padStart(2, '0')} ${x.getHours() < 12 ? 'AM' : 'PM'}`;
};

export const formatDateTime = (d) => `${formatDate(d)}, ${formatTime(d)}`;

export function timeAgo(d) {
  const diffMs = Date.now() - new Date(d).getTime();
  const mins = Math.round(diffMs / 60000);
  if (mins < 1) return 'just now';
  if (mins < 60) return `${mins} min ago`;
  const hrs = Math.round(mins / 60);
  if (hrs < 24) return `${hrs} h ago`;
  const days = Math.round(hrs / 24);
  if (days < 7) return `${days} d ago`;
  return formatDate(d);
}

export function listingTitle(l) {
  if (l.customTitle && l.customTitle.trim()) return l.customTitle.trim();
  return [l.brand, l.model, l.variant].filter(Boolean).join(' ');
}

/** "1,200 sq ft", "2 acres", "80 cents" — in the seller's unit. */
export function areaLabel(sqft, unit, units) {
  const factor = units?.[unit] ?? 1;
  if (factor === 1) return `${groupIndian(sqft)} sq ft`;
  const v = sqft / factor;
  const text = v === Math.round(v) ? String(v) : v.toFixed(v < 10 ? 2 : 1).replace(/0+$/, '');
  return `${text} ${unit}`;
}

export const storageLabel = (gb) => (gb >= 1024 ? `${gb / 1024} TB` : `${gb} GB`);

export const transmissionLabel = (type, v) =>
  type !== 'bike' ? v : v === 'Manual' ? 'Geared' : v === 'Automatic' ? 'Gearless' : v;

export const isVehicle = (t) => t === 'car' || t === 'bike';
export const isGadget = (t) => t === 'phone' || t === 'electronics';

/** Short spec line like the app's listing cards. */
export function specLine(l, units) {
  if (l.type === 'land') {
    return [l.areaSqft && areaLabel(l.areaSqft, l.areaUnit, units), l.approval].filter(Boolean).join(' • ');
  }
  if (isGadget(l.type)) {
    return [l.storageGb && storageLabel(l.storageGb), l.ramGb && `${l.ramGb} GB RAM`, l.screenInches && `${l.screenInches}"`, l.condition]
      .filter(Boolean)
      .join(' • ');
  }
  return [l.year, formatKm(l.kmDriven), l.fuel, transmissionLabel(l.type, l.transmission)].filter(Boolean).join(' • ');
}

export const cityOf = (location) => {
  const parts = String(location).split(',').map((s) => s.trim());
  return parts[parts.length - 1] || location;
};

export const initials = (name) =>
  String(name)
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((p) => p[0].toUpperCase())
    .join('');

/** Rentals of every category (land too) are called "Rent" in the admin. */
export const rentWord = () => 'Rent';

/** Seller types that are business accounts; the user app only posts as Individual / Owner. */
export const BUSINESS_TYPES = ['Dealer', 'Agent', 'Builder'];

// Phone numbers sellers type into ad text to get around the subscription
// (only subscribers see numbers). Indian mobiles with optional +91 / 91 / 0
// and single spaces, dashes or dots between digits ("98400 12345",
// "+91-98400-12345", "9.8.4.0.0.1.2.3.4.5"), and landlines ("044-2345 6789").
// Prices ("₹ 14,50,000"), years and km have commas or too few digits, so they don't match.
const PHONE_RE = /(?<!\d)(?:(?:\+|00)?91[\s.-]?|0)?[6-9](?:[\s.-]?\d){9}(?!\d)|(?<!\d)0\d{2,4}[\s-]\d{3,4}[\s-]?\d{3,4}(?!\d)/g;

/** Same pattern with one capture group, for text.split() that keeps the numbers. */
export const PHONE_SPLIT = new RegExp(`(${PHONE_RE.source})`);

export const findPhones = (text) => String(text ?? '').match(PHONE_RE) ?? [];
export const hasPhone = (l) => findPhones(l.description).length + findPhones(l.customTitle).length > 0;
export const stripPhones = (text) => String(text ?? '').replace(PHONE_RE, '[number removed]');

// ---------------------------------------------------------------- KYC numbers
// Format checks only — they catch typos, not fake documents. The team still
// checks the document itself.

const clean = (v) => String(v ?? '').toUpperCase().replace(/[\s-]/g, '');

/** PAN: 5 letters, 4 digits, 1 letter. The 4th letter is the holder type. */
export const isValidPan = (v) => /^[A-Z]{3}[ABCFGHLJPT][A-Z]\d{4}[A-Z]$/.test(clean(v));
const PAN_HOLDER = { P: 'Individual', C: 'Company', F: 'Firm / LLP', H: 'HUF', A: 'Association', T: 'Trust', B: 'Body of individuals', L: 'Local authority', J: 'Artificial juridical person', G: 'Government' };
export const panHolder = (v) => PAN_HOLDER[clean(v)[3]] ?? '';

// Verhoeff checksum, used by Aadhaar's last digit.
const VD = [[0,1,2,3,4,5,6,7,8,9],[1,2,3,4,0,6,7,8,9,5],[2,3,4,0,1,7,8,9,5,6],[3,4,0,1,2,8,9,5,6,7],[4,0,1,2,3,9,5,6,7,8],[5,9,8,7,6,0,4,3,2,1],[6,5,9,8,7,1,0,4,3,2],[7,6,5,9,8,2,1,0,4,3],[8,7,6,5,9,3,2,1,0,4],[9,8,7,6,5,4,3,2,1,0]];
const VP = [[0,1,2,3,4,5,6,7,8,9],[1,5,7,6,2,8,3,0,9,4],[5,8,0,3,7,9,6,1,4,2],[8,9,1,6,0,4,3,5,2,7],[9,4,5,3,1,2,6,8,7,0],[4,2,8,6,5,7,3,9,0,1],[2,7,9,3,8,0,6,4,1,5],[7,0,4,6,9,1,3,2,5,8]];
/** Aadhaar: 12 digits, not starting with 0 or 1, valid Verhoeff check digit. */
export function isValidAadhaar(v) {
  const d = String(v ?? '').replace(/\D/g, '');
  if (!/^[2-9]\d{11}$/.test(d)) return false;
  let c = 0;
  [...d].reverse().forEach((ch, i) => (c = VD[c][VP[i % 8][+ch]]));
  return c === 0;
}
/** Only the last 4 digits are ever kept: "XXXX XXXX 1234". */
export const maskAadhaar = (v) => `XXXX XXXX ${String(v ?? '').replace(/\D/g, '').slice(-4)}`;

const GST_CHARS = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
/** GSTIN check character over the first 14 characters (mod 36). */
export function gstinCheckChar(first14) {
  let sum = 0;
  [...first14].forEach((ch, i) => {
    const p = GST_CHARS.indexOf(ch) * (i % 2 ? 2 : 1);
    sum += Math.floor(p / 36) + (p % 36);
  });
  return GST_CHARS[(36 - (sum % 36)) % 36];
}
/** GSTIN: state code + PAN + entity no. + Z + check character. */
export function isValidGstin(v) {
  const g = clean(v);
  return /^\d{2}[A-Z]{5}\d{4}[A-Z][1-9A-Z]Z[0-9A-Z]$/.test(g) && gstinCheckChar(g.slice(0, 14)) === g[14];
}
/** The PAN inside a GSTIN (characters 3–12). */
export const panInGstin = (v) => clean(v).slice(2, 12);
export const cleanDocNumber = clean;

/** 10-digit mobile from "+91 98400 12345", "098400-12345" or "9840012345". */
export function normalizeMobile(v) {
  let d = String(v ?? '').replace(/\D/g, '');
  if (d.length === 12 && d.startsWith('91')) d = d.slice(2);
  else if (d.length === 11 && d.startsWith('0')) d = d.slice(1);
  return d;
}
/** Indian mobile: 10 digits starting 6–9 (the app's login number). */
export const isValidMobile = (v) => /^[6-9]\d{9}$/.test(normalizeMobile(v));

/** "98765 43210" for display. */
export const formatPhone = (p) => {
  const d = String(p ?? '').replace(/\D/g, '').slice(-10);
  return d.length === 10 ? `+91 ${d.slice(0, 5)} ${d.slice(5)}` : p || '';
};

export function downloadCsv(filename, rows) {
  if (!rows.length) return;
  const cols = Object.keys(rows[0]);
  const esc = (v) => `"${String(v ?? '').replace(/"/g, '""')}"`;
  const csv = [cols.join(','), ...rows.map((r) => cols.map((c) => esc(r[c])).join(','))].join('\n');
  const a = document.createElement('a');
  a.href = URL.createObjectURL(new Blob([csv], { type: 'text/csv' }));
  a.download = filename;
  a.click();
  URL.revokeObjectURL(a.href);
}
