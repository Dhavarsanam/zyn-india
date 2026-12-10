import { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import { load, reset, save } from './db';
import { deleteFile } from './files';
import { isSubscribed, userPricingOf } from '../utils/userPayments';
import { formatPhone, hasPhone, isValidMobile, listingTitle, normalizeMobile, stripPhones } from '../utils/format';

const DataContext = createContext(null);

let toastId = 0;

export function DataProvider({ children }) {
  const [db, setDb] = useState(load);
  const [toasts, setToasts] = useState([]);

  useEffect(() => save(db), [db]);

  const toast = useCallback((text, kind = 'ok') => {
    const id = ++toastId;
    setToasts((t) => [...t, { id, text, kind }]);
    setTimeout(() => setToasts((t) => t.filter((x) => x.id !== id)), 3200);
  }, []);

  /** Applies [fn] to a copy of the db and logs [log] in the activity feed. */
  const mutate = useCallback((fn, log) => {
    setDb((prev) => {
      const next = structuredClone(prev);
      fn(next);
      if (log) {
        next.activity.unshift({ id: `A${Date.now()}${Math.random()}`, text: log, time: new Date().toISOString() });
        next.activity = next.activity.slice(0, 200);
      }
      return next;
    });
  }, []);

  const actions = useMemo(() => {
    const findListing = (d, id) => d.listings.find((l) => l.id === id);
    // Featured days start when the ad is approved (ZYN Business rule).
    const startFeatured = (l) => {
      const f = l.adPayment?.featured;
      if (!f || l.featuredFrom) return;
      const now = Date.now();
      l.featuredFrom = new Date(now).toISOString();
      l.featuredUntil = new Date(now + f.days * 24 * 3600 * 1000).toISOString();
    };
    const goLive = (d, l) => {
      if (d.settings.autoStripPhones !== false) cleanPhones(l);
      startFeatured(l);
    };
    const cleanPhones = (l) => {
      l.description = stripPhones(l.description);
      if (l.customTitle) l.customTitle = stripPhones(l.customTitle);
    };
    const findAccount = (d, id) => d.users.find((x) => x.id === id) ?? d.dealers.find((x) => x.id === id);
    return {
      // ---- listings
      setListingStatus(id, status) {
        mutate((d) => {
          const l = findListing(d, id);
          if (!l) return;
          l.status = status;
          if (status === 'active') goLive(d, l);
        }, `Ad ${id} marked ${status}`);
        toast(`Ad ${id} is now ${status}`);
      },
      bulkStatus(ids, status) {
        mutate((d) => {
          for (const l of d.listings) {
            if (!ids.includes(l.id)) continue;
            l.status = status;
            if (status === 'active') goLive(d, l);
          }
        }, `${ids.length} ads marked ${status}`);
        toast(`${ids.length} ads marked ${status}`);
      },
      /** Replaces phone numbers in the title and description with "[number removed]". */
      removePhones(ids) {
        const n = db.listings.filter((l) => ids.includes(l.id) && hasPhone(l)).length;
        if (!n) return toast('No phone numbers found');
        mutate((d) => d.listings.forEach((l) => ids.includes(l.id) && cleanPhones(l)), `Phone numbers removed from ${n} ad${n > 1 ? 's' : ''}`);
        toast(`Phone numbers removed from ${n} ad${n > 1 ? 's' : ''}`);
      },
      updateListing(id, changes) {
        mutate((d) => {
          const l = findListing(d, id);
          if (l) Object.assign(l, changes);
        }, `Ad ${id} edited`);
        toast('Ad saved');
      },
      deleteListing(id) {
        mutate((d) => {
          d.listings = d.listings.filter((l) => l.id !== id);
          d.reports = d.reports.filter((r) => r.listingId !== id);
        }, `Ad ${id} deleted`);
        toast('Ad deleted', 'warn');
      },

      // ---- reports
      resolveReport(reportId, action) {
        mutate((d) => {
          const r = d.reports.find((x) => x.id === reportId);
          if (!r) return;
          const l = findListing(d, r.listingId);
          if (action === 'dismiss') r.status = 'dismissed';
          if (action === 'remove') {
            r.status = 'resolved';
            if (l) l.status = 'removed';
          }
          if (action === 'block' && l) {
            r.status = 'resolved';
            const u = findAccount(d, l.sellerId);
            if (u) u.status = 'blocked';
            d.listings.forEach((x) => x.sellerId === l.sellerId && (x.status = 'removed'));
          }
        }, `Report ${reportId}: ${action}`);
        toast(action === 'dismiss' ? 'Report dismissed' : 'Action taken');
      },

      // ---- users and dealers (blocking works the same for both)
      setUserStatus(userId, status) {
        mutate((d) => {
          const u = findAccount(d, userId);
          if (u) u.status = status;
          if (status === 'blocked') d.listings.forEach((l) => l.sellerId === userId && l.status === 'active' && (l.status = 'removed'));
        }, `Account ${userId} ${status}`);
        toast(status === 'blocked' ? 'Account blocked and their ads hidden' : 'Account active again');
      },
      /**
       * Gives a subscription plan for free (support, goodwill). It is kept as a
       * ₹0 payment marked "given by admin", and adds to any time left.
       */
      givePlan(userId, planId) {
        const plan = userPricingOf(db).plans.find((p) => p.id === planId);
        if (!plan) return;
        mutate((d) => {
          const u = d.users.find((x) => x.id === userId);
          if (!u) return;
          const now = Date.now();
          const from = Math.max(now, new Date(u.planUntil ?? 0).getTime());
          const until = new Date(from + plan.days * 24 * 3600 * 1000).toISOString();
          Object.assign(u, { planId: plan.id, planUntil: until, planGiven: true });
          const t = new Date(now);
          const two = (x) => String(x).padStart(2, '0');
          d.payments = [
            ...(d.payments ?? []),
            {
              receipt: `ZYN-${t.getFullYear()}${two(t.getMonth() + 1)}${two(t.getDate())}-A${now.toString(36).slice(-4).toUpperCase()}`,
              app: 'india',
              userId: u.id,
              name: u.name,
              planId: plan.id,
              planTitle: `${plan.title} (given by admin)`,
              paise: 0,
              at: t.toISOString(),
              status: 'paid',
              paymentId: null,
              orderId: null,
              validUntil: until,
              error: null,
              test: false,
              given: true,
            },
          ];
        }, `${plan.title} plan given to ${userId}`);
        toast(`${plan.title} plan given — they can see sellers’ numbers`);
      },
      /** Ends the plan now (no refund here — that is done in Razorpay). */
      endPlan(userId) {
        mutate((d) => {
          const u = d.users.find((x) => x.id === userId);
          if (u) u.planUntil = new Date().toISOString();
        }, `Plan ended for ${userId}`);
        toast('Plan ended — chat only now', 'warn');
      },
      /** Like the app's profiles from before passwords: the next login sets a new one. */
      resetPassword(userId) {
        mutate((d) => {
          const u = d.users.find((x) => x.id === userId);
          if (u) u.passwordSet = false;
        }, `Password reset for ${userId}`);
        toast('Password cleared — they set a new one at next login');
      },
      /**
       * Adds an app user, or updates one. The mobile number is their login,
       * so a new user sets a password at first login (like the app's older
       * profiles without one). Name and number changes reach their ads.
       */
      saveUser(input) {
        const added = !input.id;
        const now = new Date().toISOString();
        const user = added
          ? {
              ...input,
              id: `user_${input.name.toLowerCase().replace(/\W+/g, '_')}_${Date.now().toString(36)}`,
              memberSince: '',
              joinedAt: now,
              lastActive: now,
              status: 'active',
              planId: null,
              planUntil: null,
              planGiven: false,
              adLog: [],
              passwordSet: false,
              showPhoneOnAds: true,
            }
          : input;
        mutate((d) => {
          const u = d.users.find((x) => x.id === user.id);
          if (!u) {
            d.users.unshift(user);
            return;
          }
          Object.assign(u, user);
          d.listings.forEach((l) => {
            if (l.sellerId !== u.id) return;
            l.sellerName = u.name;
            if (l.sellerPhone) l.sellerPhone = u.phone;
          });
        }, added ? `User ${user.name} added (${user.phone})` : `User ${user.name} updated`);
        toast(added ? `${user.name} added — they log in with ${formatPhone(user.phone)}` : 'User saved');
      },
      // ---- change requests (Approvals)
      /** Applies a pending ad edit, profile change or dealer change. */
      approveRequest(id) {
        const r = db.requests?.find((x) => x.id === id);
        if (!r || r.status !== 'pending') return;
        if (r.kind === 'profile_change' && r.changes.phone) {
          const to = normalizeMobile(r.changes.phone.to);
          const other = db.users.find((u) => u.id !== r.targetId && normalizeMobile(u.phone) === to);
          if (other || !isValidMobile(to)) return toast('Can’t approve: that mobile number is invalid or already used', 'warn');
        }
        mutate((d) => {
          const req = d.requests.find((x) => x.id === id);
          const to = Object.fromEntries(Object.entries(req.changes).map(([k, v]) => [k, v.to]));
          if (req.kind === 'ad_edit') {
            const l = findListing(d, req.targetId);
            if (l) {
              Object.assign(l, to);
              if (d.settings.autoStripPhones !== false) cleanPhones(l);
            }
          }
          if (req.kind === 'profile_change') {
            const u = d.users.find((x) => x.id === req.targetId);
            if (u) {
              Object.assign(u, to);
              d.listings.forEach((l) => {
                if (l.sellerId !== u.id) return;
                l.sellerName = u.name;
                if (l.sellerPhone) l.sellerPhone = u.phone;
              });
            }
          }
          if (req.kind === 'dealer_change') {
            const x = d.dealers.find((y) => y.id === req.targetId);
            if (x) {
              Object.assign(x, to);
              d.listings.forEach((l) => {
                if (l.sellerId !== x.id) return;
                l.sellerName = x.name;
                l.sellerPhone = x.phone;
              });
            }
          }
          Object.assign(req, { status: 'approved', decidedAt: new Date().toISOString() });
        }, `Request ${id} approved (${r.byName})`);
        toast('Approved — change applied');
      },
      rejectRequest(id, reason) {
        mutate((d) => {
          const req = d.requests.find((x) => x.id === id);
          if (req) Object.assign(req, { status: 'rejected', reason, decidedAt: new Date().toISOString() });
        }, `Request ${id} rejected: ${reason}`);
        toast('Rejected — nothing changed', 'warn');
      },

      // ---- dealer KYC documents
      addKycDoc(dealerId, doc) {
        mutate((d) => {
          const x = d.dealers.find((y) => y.id === dealerId);
          if (!x) return;
          x.kyc = [
            ...(x.kyc ?? []),
            { ...doc, id: `KYC${Date.now().toString(36)}`, status: 'pending', reason: '', addedAt: new Date().toISOString(), checkedAt: null },
          ];
        }, `KYC document added for ${dealerId}`);
        toast('Document added — waiting for check');
      },
      setKycStatus(dealerId, docId, status, reason = '') {
        mutate((d) => {
          const doc = d.dealers.find((y) => y.id === dealerId)?.kyc?.find((k) => k.id === docId);
          if (!doc) return;
          Object.assign(doc, { status, reason, checkedAt: new Date().toISOString() });
        }, `KYC ${docId} ${status}`);
        toast(status === 'verified' ? 'Document verified' : status === 'rejected' ? 'Document rejected' : 'Document back to pending');
      },
      removeKycDoc(dealerId, docId) {
        let fileId;
        mutate((d) => {
          const x = d.dealers.find((y) => y.id === dealerId);
          if (!x?.kyc) return;
          fileId = x.kyc.find((k) => k.id === docId)?.fileId;
          x.kyc = x.kyc.filter((k) => k.id !== docId);
        }, `KYC ${docId} removed`);
        // The file lives outside the main data; drop it too.
        setTimeout(() => fileId && deleteFile(fileId), 0);
        toast('Document removed', 'warn');
      },
      // Verified dealer shows as "Verified dealer" on their ads in the app.
      setDealerVerified(dealerId, on) {
        mutate((d) => {
          const x = d.dealers.find((y) => y.id === dealerId);
          if (x) x.verified = on;
          d.listings.forEach((l) => l.sellerId === dealerId && (l.sellerVerified = on));
        }, `Dealer ${dealerId} ${on ? 'verified' : 'unverified'}`);
        toast(on ? 'Dealer verified' : 'Verification removed');
      },
      saveDealer(input) {
        const added = !input.id;
        const now = new Date().toISOString();
        const dealer = added
          ? {
              ...input,
              id: `dealer_${input.name.toLowerCase().replace(/\W+/g, '_')}_${Date.now().toString(36)}`,
              memberSince: new Date().toLocaleDateString('en-IN', { month: 'short', year: 'numeric' }),
              joinedAt: now,
              lastActive: now,
              status: 'active',
            }
          : input;
        mutate((d) => {
          const x = d.dealers.find((y) => y.id === dealer.id);
          if (x) {
            Object.assign(x, dealer);
            // Keep the name, type, phone and offers on their ads in step.
            d.listings.forEach((l) => {
              if (l.sellerId !== dealer.id) return;
              Object.assign(l, { sellerName: dealer.name, sellerType: dealer.businessType, sellerPhone: dealer.phone, sellerVerified: dealer.verified });
              if (l.type === 'car' || l.type === 'bike') Object.assign(l, { exchange: dealer.exchange && !l.rentPeriod, finance: dealer.finance && !l.rentPeriod });
            });
          } else {
            d.dealers.unshift(dealer);
          }
        }, `Dealer ${dealer.name} ${added ? 'added' : 'saved'}`);
        toast(added ? `${dealer.name} added` : 'Dealer saved');
      },

      // ---- reviews
      setReviewStatus(id, status) {
        mutate((d) => {
          const r = d.reviews.find((x) => x.id === id);
          if (r) r.status = status;
        }, `Review ${id} ${status}`);
        toast(status === 'hidden' ? 'Review hidden' : 'Review visible');
      },

      // ---- chats
      toggleChatFlag(id) {
        mutate((d) => {
          const c = d.chats.find((x) => x.id === id);
          if (c) c.flagged = !c.flagged;
        }, `Chat ${id} flag changed`);
      },

      // ---- catalog
      addBrand(type, name, color) {
        mutate((d) => d.catalog[type].brands.push({ name, color }), `Brand ${name} added to ${type}`);
        toast(`${name} added`);
      },
      removeBrand(type, name) {
        mutate((d) => (d.catalog[type].brands = d.catalog[type].brands.filter((b) => b.name !== name)), `Brand ${name} removed`);
        toast(`${name} removed`, 'warn');
      },
      addType(type, name) {
        mutate((d) => d.catalog[type].types.push(name), `Type ${name} added to ${type}`);
      },
      removeType(type, name) {
        mutate((d) => (d.catalog[type].types = d.catalog[type].types.filter((t) => t !== name)), `Type ${name} removed`);
      },
      toggleCategory(type) {
        mutate((d) => (d.catalog[type].enabled = !d.catalog[type].enabled), `Category ${type} toggled`);
      },
      addCity(city) {
        mutate((d) => d.cities.push(city), `City ${city} added`);
        toast(`${city} added`);
      },
      removeCity(city) {
        mutate((d) => (d.cities = d.cities.filter((c) => c !== city)), `City ${city} removed`);
      },

      // ---- notifications
      sendBroadcast(b) {
        mutate((d) => {
          const reach = audienceOf(d, b.audience).length;
          d.broadcasts.unshift({ ...b, id: `BC${Date.now()}`, sentAt: new Date().toISOString(), reach });
        }, `Notification sent: ${b.title}`);
        toast('Notification queued for the app');
      },

      // ---- settings
      saveSettings(settings) {
        mutate((d) => (d.settings = settings), 'Settings updated');
        toast('Settings saved');
      },
      resetData() {
        setDb(reset());
        toast('Demo data restored', 'warn');
      },
    };
  }, [mutate, toast, db]);

  // Lookups used by many pages.
  const helpers = useMemo(() => {
    const listingById = Object.fromEntries(db.listings.map((l) => [l.id, l]));
    const userById = Object.fromEntries([...db.users, ...db.dealers].map((u) => [u.id, u]));
    const ratingFor = (sellerId) => {
      const list = db.reviews.filter((r) => r.sellerId === sellerId && r.status === 'visible');
      return list.length ? list.reduce((s, r) => s + r.rating, 0) / list.length : null;
    };
    return { listingById, userById, ratingFor, titleOf: (id) => (listingById[id] ? listingTitle(listingById[id]) : id) };
  }, [db]);

  const value = useMemo(() => ({ db, ...actions, ...helpers, toast, toasts }), [db, actions, helpers, toast, toasts]);
  return <DataContext.Provider value={value}>{children}</DataContext.Provider>;
}

export const useData = () => useContext(DataContext);

export const AUDIENCES = ['All users', 'Subscribers', 'Free users', 'Dealers'];

/** Active accounts a notification goes to: a group above, or a city. */
export function audienceOf(d, audience) {
  const users = d.users.filter((u) => u.status === 'active');
  const dealers = d.dealers.filter((u) => u.status === 'active');
  if (audience === 'All users') return [...users, ...dealers];
  if (audience === 'Subscribers') return users.filter((u) => isSubscribed(u));
  if (audience === 'Free users') return users.filter((u) => !isSubscribed(u));
  if (audience === 'Dealers') return dealers;
  return [...users, ...dealers].filter((u) => u.city === audience);
}

// ---------------------------------------------------------------- auth
// Front-end only demo login. Real admin auth must live on the backend.

const AUTH_KEY = 'zyn_admin_session';
export const DEMO_ADMIN = { email: 'admin@zyn.in', password: 'admin123', name: 'ZYN Admin' };

export function getSession() {
  try {
    return JSON.parse(sessionStorage.getItem(AUTH_KEY));
  } catch {
    return null;
  }
}

export function signIn(email, password) {
  if (email.trim().toLowerCase() !== DEMO_ADMIN.email || password !== DEMO_ADMIN.password) return null;
  const s = { name: DEMO_ADMIN.name, email: DEMO_ADMIN.email };
  try {
    sessionStorage.setItem(AUTH_KEY, JSON.stringify(s));
  } catch {
    /* ignore */
  }
  return s;
}

export function signOut() {
  try {
    sessionStorage.removeItem(AUTH_KEY);
  } catch {
    /* ignore */
  }
}
