// Local mock database for the admin panel.
//
// The ZYN app has no backend yet, so the admin keeps its data in
// localStorage. Listings and the catalog come from the app's own sample data
// (src/data/seed.json, exported by `flutter test tool/export_admin_seed_test.dart`).
// App users, dealers, reports, reviews and chats are generated around them.
// Bookings (rent requests, site visits) are not part of the admin.
// When a backend exists, replace load()/save() and the actions in
// DataContext.jsx with API calls — the data shapes match the app's models.

import seed from '../data/seed.json';
import { BUSINESS_TYPES, cityOf, gstinCheckChar, listingTitle } from '../utils/format';
import { DEFAULT_PRICING } from '../utils/dealerPayments';
import { DEFAULT_USER_PRICING } from '../utils/userPayments';

const KEY = 'zyn_admin_db_v2';
const VERSION = 2;

// Small seeded random, so every fresh install gets the same demo data.
function rng(seedNum) {
  let a = seedNum >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const BUYERS = [
  'Dinesh K', 'Lakshmi P', 'Rahul Menon', 'Divya S', 'Sathish Kumar', 'Meena R',
  'Aravind J', 'Nisha V', 'Gokul T', 'Revathi M', 'Imran Khan', 'Swathi N',
];

const REPORT_REASONS = [
  'Fraud / scam', 'Wrong price', 'Already sold', 'Duplicate ad',
  'Offensive content', 'Wrong category', 'Fake photos',
];

const REVIEW_TEXTS = [
  [5, 'Genuine seller, exactly as described. Smooth deal.'],
  [5, 'Very honest and quick to respond. Recommended!'],
  [4, 'Good condition, small negotiation and done.'],
  [4, 'Documents were all in order. Happy with the purchase.'],
  [3, 'Okay experience, took time to reply.'],
  [2, 'Item had more scratches than shown in photos.'],
  [1, 'Did not turn up for the meeting. Wasted my time.'],
];

const CHAT_LINES = [
  'Hi, is this still available?',
  'Yes, it is available.',
  'What is the final price?',
  'Price slightly negotiable after inspection.',
  'Can I see it this weekend?',
  'Sure, Saturday morning works.',
];

const slug = (name) => name.toLowerCase().replace(/\s+/g, '_');
const iso = (ms) => new Date(ms).toISOString();

export function buildSeed() {
  const now = Date.now();
  const r = rng(42);
  const pick = (arr) => arr[Math.floor(r() * arr.length)];
  const H = 3600 * 1000;

  // Listings: re-anchor dates to now and give each an admin status.
  const listings = seed.listings.map((l, i) => ({
    ...l,
    postedAt: iso(now - l.hoursAgo * H),
    status: i % 17 === 5 ? 'pending' : i % 23 === 7 ? 'sold' : 'active',
    views: 40 + Math.floor(r() * 900),
    chats: Math.floor(r() * 18),
    favourites: Math.floor(r() * 60),
  }));
  // Sellers often type their number into the text to skip the subscription;
  // a few demo ads do too, so Listings › "Phone number in text" has examples.
  for (const [i, line] of [
    [5, '\n\nCall or WhatsApp 98400 12345, no brokers please.'],
    [12, '\n\nFor quick reply ph: +91-90031-55678'],
    [39, '\n\nContact 9.8.7.6.5.0.1.2.3.4 or office 044-2345 6789'],
  ]) {
    if (listings[i]) listings[i].description += line;
  }

  // Accounts, from the listings. The user app only makes Individual / Owner
  // accounts (phone + password, optional subscription). Dealers, agents and
  // builders are business accounts the ZYN team adds and verifies.
  const users = [];
  const dealers = [];
  const bySeller = {};
  for (const l of listings) (bySeller[l.sellerId] ||= []).push(l);
  for (const [id, ads] of Object.entries(bySeller)) {
    const first = ads[0];
    const business = ads.find((a) => BUSINESS_TYPES.includes(a.sellerType));
    const base = {
      id,
      name: first.sellerName,
      phone: first.sellerPhone || '',
      email: `${slug(first.sellerName).replace(/_/g, '.')}@example.com`,
      city: cityOf(first.location),
      memberSince: first.sellerSince,
      joinedAt: iso(now - (60 + Math.floor(r() * 900)) * 24 * H),
      lastActive: iso(now - Math.floor(r() * 96) * H),
      status: 'active',
      language: r() > 0.55 ? 'ta' : 'en',
    };
    if (business) {
      // Made-up but well-formed PAN / GSTIN, so the format checks pass.
      const letters = () => String.fromCharCode(65 + Math.floor(r() * 26));
      const holder = business.sellerType === 'Dealer' ? 'F' : 'P';
      const pan = `${letters()}${letters()}${letters()}${holder}${base.name[0].toUpperCase()}${1000 + Math.floor(r() * 8999)}${letters()}`;
      const g14 = `33${pan}1Z`;
      const gstin = r() > 0.3 ? g14 + gstinCheckChar(g14) : '';
      const verified = ads.some((a) => a.sellerVerified);
      const at = (days) => iso(now - days * 24 * H);
      const doc = (type, number, status, days) => ({
        id: `KYC${id.slice(-6)}${type}`,
        type,
        number,
        nameOnDoc: business.sellerType === 'Dealer' ? base.name : first.sellerName,
        fileId: null, // demo documents have no file
        fileName: '',
        status,
        reason: '',
        addedAt: at(days + 2),
        checkedAt: status === 'pending' ? null : at(days),
      });
      const aadhaarLast4 = String(1000 + Math.floor(r() * 8999));
      dealers.push({
        ...base,
        businessType: business.sellerType,
        contactPerson: pick(['Senthil Kumar', 'Mohan Raj', 'Bala S', 'Faisal A', 'Kumaravel P']),
        gstin,
        address: first.location,
        verified,
        exchange: ads.some((a) => a.exchange),
        finance: ads.some((a) => a.finance),
        // Verified dealers have their papers checked; the others are waiting.
        kyc: verified
          ? [
              doc('pan', pan, 'verified', 30),
              doc('aadhaar', `XXXX XXXX ${aadhaarLast4}`, 'verified', 30),
              gstin ? doc('gst', gstin, 'verified', 29) : doc('trade', `TN/CHN/${2000 + Math.floor(r() * 7999)}`, 'verified', 29),
            ]
          : [doc('pan', pan, 'pending', 0), doc('aadhaar', `XXXX XXXX ${aadhaarLast4}`, 'pending', 0)],
      });
    } else {
      users.push({
        ...base,
        subscribed: r() > 0.65,
        passwordSet: r() > 0.12,
        showPhoneOnAds: r() > 0.25,
      });
    }
  }
  // Buyers who only browse, chat and rent.
  for (const name of BUYERS) {
    users.push({
      id: `user_${slug(name)}`,
      name,
      phone: `8${Math.floor(100000000 + r() * 899999999)}`,
      email: `${slug(name).replace(/_/g, '.')}@example.com`,
      city: pick(['Chennai', 'Coimbatore', 'Madurai', 'Bengaluru', 'Salem']),
      memberSince: '',
      joinedAt: iso(now - Math.floor(r() * 120) * 24 * H),
      lastActive: iso(now - Math.floor(r() * 48) * H),
      status: 'active',
      language: r() > 0.5 ? 'ta' : 'en',
      subscribed: r() > 0.6,
      passwordSet: true,
      showPhoneOnAds: true,
    });
  }
  for (const u of users) u.subscribedAt = u.subscribed ? iso(now - Math.floor(r() * 30) * 24 * H) : null;
  // One buyer is already blocked, to show the state.
  users[users.length - 1].status = 'blocked';

  const reviews = [];
  [...users.filter((u) => bySeller[u.id]), ...dealers].forEach((s, i) => {
    const n = 1 + Math.floor(r() * 3);
    for (let k = 0; k < n; k++) {
      const [rating, text] = REVIEW_TEXTS[(i + k * 3) % REVIEW_TEXTS.length];
      reviews.push({
        id: `RV${1000 + reviews.length}`,
        sellerId: s.id,
        rating,
        text,
        author: pick(BUYERS),
        date: iso(now - Math.floor(r() * 40) * 24 * H),
        status: 'visible',
      });
    }
  });

  const reports = [];
  for (let i = 0; i < 9; i++) {
    const l = listings[(i * 7 + 3) % listings.length];
    reports.push({
      id: `RP${2000 + i}`,
      listingId: l.id,
      reason: REPORT_REASONS[i % REPORT_REASONS.length],
      note: i % 3 === 0 ? 'Seller asked for advance payment before showing the item.' : '',
      reporter: pick(BUYERS),
      createdAt: iso(now - Math.floor(r() * 72) * H),
      status: i < 6 ? 'open' : i === 6 ? 'dismissed' : 'resolved',
    });
  }

  const chats = [];
  for (let i = 0; i < 10; i++) {
    const l = listings[(i * 6 + 2) % listings.length];
    const buyer = BUYERS[i % BUYERS.length];
    const start = now - (10 + Math.floor(r() * 60)) * H;
    const count = 2 + Math.floor(r() * 4);
    const messages = [];
    for (let k = 0; k < count; k++) {
      messages.push({
        from: k % 2 === 0 ? 'buyer' : 'seller',
        text: CHAT_LINES[k],
        time: iso(start + k * 25 * 60 * 1000),
      });
    }
    if (i % 3 === 0) {
      messages.push({
        from: 'buyer',
        text: `💰 I would like to make an offer of ₹ ${Math.round((l.price * 0.9) / 1000) * 1000} for your ${l.model}.`,
        time: iso(start + count * 25 * 60 * 1000),
      });
    }
    if (i === 4) {
      messages.push({ from: 'seller', text: 'Send ₹5000 advance to my UPI first, then I will show the item.', time: iso(start + 4 * H) });
    }
    chats.push({
      id: `CH${4000 + i}`,
      listingId: l.id,
      listingTitle: listingTitle(l),
      buyer,
      sellerId: l.sellerId,
      sellerName: l.sellerName,
      messages,
      flagged: i === 4,
    });
  }

  const broadcasts = [
    {
      id: 'BC1',
      title: 'Land for rent is live',
      body: 'You can now rent out land per month or year on ZYN.',
      audience: 'All users',
      category: 'land',
      sentAt: iso(now - 5 * 24 * H),
      reach: users.length,
    },
    {
      id: 'BC2',
      title: 'Rent a car for the weekend',
      body: 'Self-drive cars and bikes for rent near you on ZYN.',
      audience: 'Chennai',
      category: 'car',
      sentAt: iso(now - 2 * 24 * H),
      reach: users.filter((u) => u.city === 'Chennai').length,
    },
  ];

  const catalog = JSON.parse(JSON.stringify(seed.catalog));
  for (const t of Object.keys(catalog)) catalog[t].enabled = true;

  const built = {
    version: VERSION,
    listings,
    users,
    dealers,
    requests: buildRequests({ listings, users, dealers, now }),
    reviews,
    reports,
    chats,
    broadcasts,
    catalog,
    cities: [...seed.cities],
    lists: {
      transmissions: seed.transmissions,
      insuranceTypes: seed.insuranceTypes,
      phoneConditions: seed.phoneConditions,
      approvals: seed.approvals,
      facings: seed.facings,
      areaUnits: seed.areaUnits,
      colours: seed.colours,
    },
    settings: {
      appName: 'ZYN',
      supportEmail: 'support@zyn.in',
      supportPhone: '+91 44 4000 0000',
      defaultLanguage: 'en',
      defaultTheme: 'light',
      autoApproveAds: false,
      // Which changes from the app need the admin's OK (used once the app
      // sends requests through a backend).
      approvals: {
        adEdits: true,
        verifiedDealerAdEdits: false,
        profileChanges: true,
        dealerChanges: true,
      },
      // Approving an ad also replaces phone numbers in its text.
      autoStripPhones: true,
      maxPhotos: 20,
      maxCompare: 3,
      adExpiryDays: 60,
      // ZYN Business plan and ad prices (placeholders until confirmed).
      dealerPricing: { ...DEFAULT_PRICING },
      // ZYN India subscription and ad prices (placeholders until confirmed).
      userPricing: structuredClone(DEFAULT_USER_PRICING),
      // Only subscribers see sellers' numbers.
      subscription: { enabled: true },
      features: {
        rent: true,
        emi: true,
        titleSuggest: true,
        dealerSearch: true,
        maps: true,
        nearMe: true,
        tamil: true,
      },
    },
    activity: [
      { id: 'A0', text: 'Admin panel set up with the app’s sample data', time: iso(now) },
    ],
  };
  addDealerPayments(built, now);
  addUserPayments(built, now);
  return built;
}

/**
 * Change requests waiting for the admin: ad edits, user profile changes and
 * dealer profile changes. (New ads and KYC documents already wait in their
 * own records — status "pending" — so the Approvals page reads them there.)
 * With a backend, the app creates these when a user or dealer saves a change.
 */
function buildRequests({ listings, users, dealers, now }) {
  const H = 3600 * 1000;
  const at = (hours) => new Date(now - hours * H).toISOString();
  const ad = (id) => listings.find((l) => l.id === id);
  const out = [];
  const req = (kind, target, by, changes, hours, note = '') =>
    target &&
    out.push({
      id: `RQ${7000 + out.length}`,
      kind,
      targetId: target.id,
      byId: by.id ?? by.sellerId,
      byName: by.name ?? by.sellerName,
      changes,
      note,
      createdAt: at(hours),
      status: 'pending',
      reason: '',
      decidedAt: null,
    });

  // Ad edits.
  const creta = ad('ZYN1002');
  if (creta) req('ad_edit', creta, creta, { price: { from: creta.price, to: 945000 } }, 2, 'Need to sell fast, relocating.');
  const iphone = ad('ZYN3001');
  if (iphone) {
    req('ad_edit', iphone, iphone, {
      description: { from: iphone.description, to: `${iphone.description}\n\nCall me directly on 98765 01234 for a better price.` },
    }, 4);
  }
  const plot = ad('ZYN5001');
  if (plot) {
    req('ad_edit', plot, plot, {
      customTitle: { from: plot.customTitle ?? '', to: '1200 sq ft DTCP plot near OMR, gated layout' },
      price: { from: plot.price, to: 3990000 },
    }, 6);
  }
  const swift = ad('ZYN6001');
  if (swift) {
    req('ad_edit', swift, swift, {
      deposit: { from: swift.deposit ?? 0, to: 2000 },
      photos: { from: swift.photos, to: swift.photos.slice(0, Math.max(1, swift.photos.length - 2)) },
    }, 9);
  }

  // Profile changes. Karthik asks for a number another account already uses.
  const karthik = users.find((u) => u.name === 'Karthik R');
  const lakshmi = users.find((u) => u.name === 'Lakshmi N');
  if (karthik && lakshmi) req('profile_change', karthik, karthik, { phone: { from: karthik.phone, to: lakshmi.phone } }, 3);
  const divya = users.find((u) => u.id === 'user_divya_s');
  if (divya) {
    req('profile_change', divya, divya, {
      name: { from: divya.name, to: 'Divya Shankar' },
      email: { from: divya.email, to: 'divya.shankar@example.com' },
    }, 12);
  }

  // Dealer profile changes. The new GSTIN carries a different PAN than the one on file.
  const ccw = dealers.find((d) => d.name === 'Chennai Car World');
  if (ccw) {
    const g14 = '33AAACZ9999Q1Z';
    req('dealer_change', ccw, ccw, { gstin: { from: ccw.gstin, to: g14 + gstinCheckChar(g14) } }, 5);
  }
  const madurai = dealers.find((d) => d.name === 'Madurai Travels');
  if (madurai) {
    req('dealer_change', madurai, madurai, {
      address: { from: madurai.address, to: 'Bypass Road, Madurai' },
      phone: { from: madurai.phone, to: '9790012345' },
    }, 20, 'Moved to a bigger yard.');
  }
  return out;
}

/**
 * Demo ZYN Business payments: dealer plans (Free / Premium), what each car ad
 * cost, Featured cars, and the Razorpay payment records with receipts.
 * Prices are the placeholders in utils/dealerPayments.js. All are TEST
 * payments — no live Razorpay key exists yet.
 */
function addDealerPayments(db, now) {
  const DAY = 24 * 3600 * 1000;
  const pr = DEFAULT_PRICING;
  const iso = (ms) => new Date(ms).toISOString();
  const dealer = (name) => db.dealers.find((d) => d.name === name);
  const ad = (id) => db.listings.find((l) => l.id === id);
  const payments = [];
  const pay = (d, planId, planTitle, rupees, daysAgo, { failed, days, listingId } = {}) => {
    const at = now - daysAgo * DAY;
    const p = {
      receipt: '', // numbered below, in date order
      dealerId: d.id,
      showroom: d.name,
      gstin: d.gstin || '',
      planId,
      planTitle,
      paise: rupees * 100,
      at: iso(at),
      status: failed ? 'failed' : 'paid',
      paymentId: failed ? null : `pay_${Math.random().toString(36).slice(2, 16)}`,
      // Razorpay orders need the ZYN server; none yet.
      orderId: null,
      validUntil: failed || !days ? null : iso(at + days * DAY),
      error: failed || null,
      test: true,
      listingId: listingId ?? null,
    };
    payments.push(p);
    return p;
  };
  const posted = (d, entry) => (d.carAdLog ??= []).push(entry);

  for (const d of db.dealers) {
    d.plan = 'free';
    d.premiumUntil = null;
    d.carAdLog = [];
  }

  // Prime Motors OMR: Premium (renewed 4 days ago). Unlimited car ads,
  // 5 free Featured cars a month: one running, one waiting for approval.
  const prime = dealer('Prime Motors OMR');
  if (prime) {
    pay(prime, 'premium_1m', 'Premium for 1 month', pr.premiumPrice, 36, { days: pr.premiumDays });
    const renew = pay(prime, 'premium_1m', 'Premium for 1 month', pr.premiumPrice, 4, { days: pr.premiumDays });
    Object.assign(prime, { plan: 'premium', premiumUntil: renew.validUntil });
    const fortuner = ad('ZYN1010');
    if (fortuner) {
      fortuner.adPayment = { kind: 'premium', adPaise: 0, featured: { paise: 0, days: pr.featuredDays, included: true } };
      Object.assign(fortuner, { featuredFrom: iso(now - 3 * DAY), featuredUntil: iso(now + (pr.featuredDays - 3) * DAY) });
      posted(prime, { at: iso(now - 3 * DAY), kind: 'premium', listingId: fortuner.id, featuredIncluded: true });
    }
    const hector = ad('ZYN1017');
    if (hector) {
      hector.adPayment = { kind: 'premium', adPaise: 0, featured: { paise: 0, days: pr.featuredDays, included: true } };
      if (hector.status === 'active') hector.status = 'pending';
      hector.postedAt = iso(now - 5 * 3600 * 1000);
      posted(prime, { at: hector.postedAt, kind: 'premium', listingId: hector.id, featuredIncluded: true });
    }
  }

  // Chennai Car World: Free plan, 3 free ads already used this month, so the
  // Honda City was a paid ad + Featured in one payment (after one failed try).
  const ccw = dealer('Chennai Car World');
  if (ccw) {
    for (const [days, title] of [[24, 'Hyundai i20 Asta'], [17, 'Maruti Baleno Zeta'], [9, 'Kia Seltos HTX']]) {
      posted(ccw, { at: iso(now - days * DAY), kind: 'free', title });
    }
    const city = ad('ZYN1004');
    if (city) {
      pay(ccw, 'car_post+featured_7d', 'Car ad + Featured', pr.carAdPrice + pr.featuredPrice, 1.2, { failed: 'Bank declined the payment', listingId: city.id });
      const p = pay(ccw, 'car_post+featured_7d', 'Car ad + Featured', pr.carAdPrice + pr.featuredPrice, 1, { days: pr.featuredDays, listingId: city.id });
      city.adPayment = { kind: 'paid', adPaise: pr.carAdPrice * 100, receipt: p.receipt, featured: { paise: pr.featuredPrice * 100, days: pr.featuredDays } };
      if (city.status === 'active') city.status = 'pending';
      posted(ccw, { at: p.at, kind: 'paid', listingId: city.id });
    }
  }

  // Anna Nagar Self Drive: free ad, Featured bought separately and running.
  const anna = dealer('Anna Nagar Self Drive');
  const swift = ad('ZYN6001');
  if (anna && swift) {
    const p = pay(anna, 'featured_7d', 'Featured car', pr.featuredPrice, 0.05, { days: pr.featuredDays, listingId: swift.id });
    swift.adPayment = { kind: 'free', adPaise: 0, receipt: p.receipt, featured: { paise: pr.featuredPrice * 100, days: pr.featuredDays } };
    Object.assign(swift, { featuredFrom: iso(now - 0.04 * DAY), featuredUntil: iso(now + (pr.featuredDays - 0.04) * DAY) });
    posted(anna, { at: swift.postedAt, kind: 'free', listingId: swift.id });
  }

  // Free ads for the other rental dealers; Salem tried Premium and it failed.
  for (const [name, id] of [['Madurai Travels', 'ZYN6002'], ['Salem Car Rentals', 'ZYN6003']]) {
    const d = dealer(name);
    const l = ad(id);
    if (!d || !l) continue;
    l.adPayment = { kind: 'free', adPaise: 0 };
    posted(d, { at: l.postedAt, kind: 'free', listingId: l.id });
  }
  const salem = dealer('Salem Car Rentals');
  if (salem) pay(salem, 'premium_1m', 'Premium for 1 month', pr.premiumPrice, 2, { failed: 'Payment cancelled by the user' });
  const madurai = dealer('Madurai Travels');
  if (madurai) pay(madurai, 'car_post', 'Car ad on ZYN India', pr.carAdPrice, 12, { days: pr.quotaDays });

  // Receipt numbers go up with time, like the app's counter.
  payments.sort((a, b) => new Date(a.at) - new Date(b.at));
  payments.forEach((p, i) => {
    const d = new Date(p.at);
    const two = (x) => String(x).padStart(2, '0');
    p.receipt = `ZYNB-${d.getFullYear()}${two(d.getMonth() + 1)}${two(d.getDate())}-${4821 + i}`;
    const l = p.status === 'paid' && p.listingId && ad(p.listingId);
    if (l?.adPayment) l.adPayment.receipt = p.receipt;
  });
  db.payments = payments;
}

/**
 * Demo ZYN India user payments: subscription plans (1 / 3 / 12 months, one
 * expired, one failed try), ad posts after the free ads per category, and
 * Featured ads. Turns the old `subscribed` switch into planId / planUntil.
 * All TEST payments; prices are the placeholders in utils/userPayments.js.
 */
function addUserPayments(db, now) {
  const DAY = 24 * 3600 * 1000;
  const pr = DEFAULT_USER_PRICING;
  const iso = (ms) => new Date(ms).toISOString();
  const payments = [];
  const pay = (u, planId, planTitle, rupees, at, { failed, days, listingId } = {}) => {
    const p = {
      receipt: '',
      app: 'india',
      userId: u.id,
      name: u.name,
      planId,
      planTitle,
      paise: rupees * 100,
      at: iso(at),
      status: failed ? 'failed' : 'paid',
      paymentId: failed ? null : `pay_${Math.random().toString(36).slice(2, 16)}`,
      orderId: null,
      validUntil: failed || !days ? null : iso(at + days * DAY),
      error: failed || null,
      test: true,
      listingId: listingId ?? null,
    };
    payments.push(p);
    return p;
  };

  // Subscriptions: whoever had the old switch on gets a real plan.
  db.users.forEach((u, i) => {
    const had = u.subscribed;
    Object.assign(u, { planId: null, planUntil: null, planGiven: false, adLog: [] });
    delete u.subscribed;
    delete u.subscribedAt;
    if (!had) return;
    const plan = pr.plans[i % 3];
    const at = now - ((i * 7) % Math.min(plan.days - 1, 25) + 1) * DAY;
    const p = pay(u, plan.id, plan.title, plan.price, at, { days: plan.days });
    Object.assign(u, { planId: plan.id, planUntil: p.validUntil });
  });
  // One plan that ran out, and one payment that failed.
  const free = db.users.filter((u) => !u.planId && u.status === 'active');
  if (free[0]) {
    const p = pay(free[0], 'sub_1m', '1 month', pr.plans[0].price, now - 40 * DAY, { days: 30 });
    Object.assign(free[0], { planId: 'sub_1m', planUntil: p.validUntil });
  }
  if (free[1]) pay(free[1], 'sub_3m', '3 months', pr.plans[1].price, now - 1.5 * DAY, { failed: 'UPI payment timed out' });

  // Ads: free ads per category in 30 days, then a paid post.
  const byUser = {};
  for (const l of db.listings) if (db.users.some((u) => u.id === l.sellerId)) (byUser[l.sellerId] ||= []).push(l);
  for (const u of db.users) {
    const ads = (byUser[u.id] ?? []).sort((a, b) => new Date(a.postedAt) - new Date(b.postedAt));
    const used = {};
    for (const l of ads) {
      const recent = new Date(l.postedAt).getTime() > now - pr.quotaDays * DAY;
      const n = (used[l.type] = (used[l.type] ?? 0) + (recent ? 1 : 0));
      if (!recent || n <= pr.freeAds[l.type]) {
        l.adPayment = { kind: 'free', adPaise: 0 };
        u.adLog.push({ at: l.postedAt, type: l.type, kind: 'free', listingId: l.id });
      } else {
        const p = pay(u, `post_${l.type}`, 'Ad post', pr.postPrice[l.type], new Date(l.postedAt).getTime() - 60000, { days: pr.quotaDays, listingId: l.id });
        l.adPayment = { kind: 'paid', adPaise: p.paise };
        u.adLog.push({ at: l.postedAt, type: l.type, kind: 'paid', listingId: l.id });
      }
    }
  }

  // A pending car ad: free car ad already used, so Ad post + Featured paid together.
  const xuv = db.listings.find((l) => l.id === 'ZYN1006');
  const owner = xuv && db.users.find((u) => u.id === xuv.sellerId);
  if (owner) {
    owner.adLog = owner.adLog.filter((e) => e.listingId !== xuv.id);
    owner.adLog.push({ at: iso(now - 12 * DAY), type: 'car', kind: 'free', title: 'Maruti Alto LXi (sold)' });
    pay(owner, 'post_car+featured_7d', 'Ad post + Featured', pr.postPrice.car + pr.featuredPrice, now - 26 * 3600 * 1000, { failed: 'Card declined by the bank', listingId: xuv.id });
    const p = pay(owner, 'post_car+featured_7d', 'Ad post + Featured', pr.postPrice.car + pr.featuredPrice, now - 25 * 3600 * 1000, { days: pr.featuredDays, listingId: xuv.id });
    xuv.adPayment = { kind: 'paid', adPaise: pr.postPrice.car * 100, featured: { paise: pr.featuredPrice * 100, days: pr.featuredDays } };
    if (xuv.status === 'active') xuv.status = 'pending';
    owner.adLog.push({ at: p.at, type: 'car', kind: 'paid', listingId: xuv.id });
  }
  // A live ad with Featured bought later.
  const iphone = db.listings.find((l) => l.id === 'ZYN3001');
  const vignesh = iphone && db.users.find((u) => u.id === iphone.sellerId);
  if (vignesh && iphone.status === 'active') {
    pay(vignesh, 'featured_7d', 'Featured ad', pr.featuredPrice, now - 2 * DAY, { days: pr.featuredDays, listingId: iphone.id });
    iphone.adPayment = { ...(iphone.adPayment ?? { kind: 'free', adPaise: 0 }), featured: { paise: pr.featuredPrice * 100, days: pr.featuredDays } };
    Object.assign(iphone, { featuredFrom: iso(now - 2 * DAY), featuredUntil: iso(now + (pr.featuredDays - 2) * DAY) });
  }

  // ZYN India receipts: ZYN-YYYYMMDD-n, going up with time.
  payments.sort((a, b) => new Date(a.at) - new Date(b.at));
  payments.forEach((p, i) => {
    const d = new Date(p.at);
    const two = (x) => String(x).padStart(2, '0');
    p.receipt = `ZYN-${d.getFullYear()}${two(d.getMonth() + 1)}${two(d.getDate())}-${3101 + i}`;
    const l = p.status === 'paid' && p.listingId && db.listings.find((x) => x.id === p.listingId);
    if (l?.adPayment) l.adPayment.receipt = p.receipt;
  });
  db.payments = [...(db.payments ?? []).map((p) => ({ app: 'business', ...p })), ...payments];
}

export function load() {
  try {
    const raw = localStorage.getItem(KEY);
    if (raw) {
      const db = JSON.parse(raw);
      if (db.version === VERSION) {
        // Saved before Approvals existed: add the demo requests (same ids every time).
        db.requests ??= buildRequests({ ...db, now: Date.now() });
        // Saved before dealer payments existed: add the demo plans and payments.
        if (!db.payments) addDealerPayments(db, Date.now());
        db.settings.dealerPricing ??= { ...DEFAULT_PRICING };
        // Saved before user plans existed: real plans instead of the old switch.
        if (!db.settings.userPricing) {
          addUserPayments(db, Date.now());
          db.settings.userPricing = structuredClone(DEFAULT_USER_PRICING);
          delete db.settings.subscription?.planName;
          delete db.settings.subscription?.monthlyPrice;
        }
        // Bookings were taken out of the admin; drop what older saves kept.
        delete db.rentRequests;
        delete db.siteVisits;
        delete db.lists?.timeSlots;
        delete db.lists?.idProofTypes;
        delete db.settings?.features?.rentRequests;
        delete db.settings?.features?.siteVisits;
        // "Lease" is called "rent" now; fix the older demo notification.
        const bc = db.broadcasts?.find((b) => b.id === 'BC1' && /lease/i.test(b.title));
        if (bc) Object.assign(bc, { title: 'Land for rent is live', body: 'You can now rent out land per month or year on ZYN.' });
        // Sample ads that still say "lease" get the app's new "rent" text.
        for (const l of db.listings) {
          const fresh = seed.listings.find((x) => x.id === l.id);
          if (!fresh) continue;
          if (/\blease/i.test(l.customTitle ?? '')) l.customTitle = fresh.customTitle;
          if (/\blease/i.test(l.description ?? '')) l.description = fresh.description;
        }
        return db;
      }
    }
  } catch {
    /* fall through to a fresh seed */
  }
  return buildSeed();
}

export function save(db) {
  try {
    localStorage.setItem(KEY, JSON.stringify(db));
  } catch {
    /* storage full or blocked — keep working in memory */
  }
}

export function reset() {
  try {
    localStorage.removeItem(KEY);
  } catch {
    /* ignore */
  }
  return buildSeed();
}
