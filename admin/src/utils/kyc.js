// Dealer KYC: the ID and business documents the ZYN team checks before
// marking a business "Verified dealer".
import {
  cleanDocNumber, isValidAadhaar, isValidGstin, isValidPan, maskAadhaar, panHolder, panInGstin,
} from './format';

/**
 * group: what the document proves. A dealer needs one verified document from
 * each of 'pan', 'id' and 'business' (see kycSummary).
 */
export const DOC_TYPES = {
  pan: { label: 'PAN card', group: 'pan', placeholder: 'ABCDE1234F' },
  aadhaar: { label: 'Aadhaar card', group: 'id', placeholder: '1234 5678 9012' },
  voter: { label: 'Voter ID', group: 'id', placeholder: 'ABC1234567' },
  passport: { label: 'Passport', group: 'id', placeholder: 'A1234567' },
  licence: { label: 'Driving licence', group: 'id', placeholder: 'TN01 20190012345' },
  gst: { label: 'GST certificate', group: 'business', placeholder: '33ABCDE1234F1Z5' },
  trade: { label: 'Trade licence / Shop & Establishment', group: 'business', placeholder: 'Licence number' },
  rera: { label: 'RERA registration', group: 'business', placeholder: 'TN/01/Agent/0001/2024' },
  address: { label: 'Address proof (EB bill, rent agreement)', group: 'address', placeholder: 'Bill / document number' },
};

export const KYC_NEEDS = [
  ['pan', 'PAN card'],
  ['id', 'Owner ID (Aadhaar, Voter ID, Passport or Driving licence)'],
  ['business', 'Business proof (GST, Trade licence or RERA)'],
];

/**
 * Checks a typed number for [type]. Returns { number, error, note }:
 * `number` is what gets stored — for Aadhaar only the masked last 4 digits,
 * because businesses shouldn't keep full Aadhaar numbers.
 */
export function checkDocNumber(type, raw, dealer) {
  const v = cleanDocNumber(raw);
  if (!v) return { error: 'Enter the document number' };
  if (type === 'pan') {
    if (!isValidPan(v)) return { error: 'PAN is 5 letters, 4 digits, 1 letter (e.g. ABCDE1234F)' };
    const inGst = dealer?.gstin && isValidGstin(dealer.gstin) ? panInGstin(dealer.gstin) : '';
    if (inGst && inGst !== v) return { number: v, note: `Doesn't match the PAN inside their GSTIN (${inGst})`, warn: true };
    return { number: v, note: `${panHolder(v)} PAN` };
  }
  if (type === 'aadhaar') {
    if (!isValidAadhaar(v)) return { error: 'Not a valid Aadhaar number (12 digits, check digit failed)' };
    return { number: maskAadhaar(v), note: 'Only the last 4 digits are kept' };
  }
  if (type === 'gst') {
    if (!isValidGstin(v)) return { error: 'Not a valid GSTIN (15 characters, check character failed)' };
    if (dealer?.gstin && cleanDocNumber(dealer.gstin) !== v) return { number: v, note: `Different from the GSTIN on their profile (${dealer.gstin})`, warn: true };
    return { number: v, note: `PAN inside: ${panInGstin(v)}` };
  }
  if (v.length < 5) return { error: 'Number looks too short' };
  return { number: v };
}

/** Which requirements are met by verified documents, and what's waiting. */
export function kycSummary(dealer) {
  const docs = dealer.kyc ?? [];
  const verifiedGroups = new Set(docs.filter((d) => d.status === 'verified').map((d) => DOC_TYPES[d.type]?.group));
  const met = KYC_NEEDS.map(([g, label]) => ({ group: g, label, ok: verifiedGroups.has(g) }));
  return {
    docs,
    met,
    done: met.filter((m) => m.ok).length,
    total: met.length,
    complete: met.every((m) => m.ok),
    pending: docs.filter((d) => d.status === 'pending').length,
    rejected: docs.filter((d) => d.status === 'rejected').length,
  };
}
