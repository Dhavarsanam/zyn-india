import { useMemo, useState } from 'react';
import { Ban, Crown, Download, KeyRound, Pencil, Phone, RotateCcw, UserPlus } from 'lucide-react';
import { useData } from '../api/DataContext';
import { Avatar, Badge, ConfirmButton, Drawer, Empty, ListingCell, Modal, SearchInput, Stars, Tabs } from '../components/ui';
import { downloadCsv, formatDate, formatPhone, isValidMobile, normalizeMobile, priceText, timeAgo } from '../utils/format';
import { isSubscribed, userPlan, userPricingOf } from '../utils/userPayments';
import { rupees } from '../utils/dealerPayments';
import Receipt from '../components/Receipt';

// App accounts. The app signs people up with name + phone + password; there
// is no OTP yet, and only a hash of the password is kept (never shown here).

/** Add a user, or change a user's mobile number and details. */
function UserForm({ initial, onClose }) {
  const { db, saveUser } = useData();
  const [f, setF] = useState({ name: '', phone: '', email: '', city: '', language: 'en', ...initial });
  const [touched, setTouched] = useState(false);
  const set = (k, v) => setF({ ...f, [k]: v });
  const cities = [...new Set(db.cities.map((c) => c.split(',')[0]))];

  const mobile = normalizeMobile(f.phone);
  // The number is the login, so two accounts can't share it.
  const takenBy = db.users.find((u) => u.id !== f.id && normalizeMobile(u.phone) === mobile);
  const dealerWith = db.dealers.find((d) => normalizeMobile(d.phone) === mobile);
  const phoneError = !f.phone.trim()
    ? 'Mobile number is required — they log in with it'
    : !isValidMobile(f.phone)
      ? 'Enter a 10-digit Indian mobile number (starts with 6, 7, 8 or 9)'
      : takenBy
        ? `This number already belongs to ${takenBy.name}`
        : '';
  const emailError = f.email.trim() && !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(f.email.trim()) ? 'Enter a valid email' : '';
  const nameError = f.name.trim().length < 2 ? 'Name is required' : '';
  const ok = !nameError && !phoneError && !emailError;
  const changedPhone = initial?.id && normalizeMobile(initial.phone) !== mobile;

  const submit = (e) => {
    e.preventDefault();
    setTouched(true);
    if (!ok) return;
    saveUser({ ...f, name: f.name.trim(), email: f.email.trim(), phone: mobile });
    onClose();
  };

  return (
    <Drawer title={initial?.id ? `Edit ${initial.name}` : 'Add user'} onClose={onClose}>
      <form className="stack" onSubmit={submit} noValidate>
        <div className="field">
          <label htmlFor="un">Name *</label>
          <input id="un" className="input" value={f.name} onChange={(e) => set('name', e.target.value)} autoFocus />
          {touched && nameError && <span className="error">{nameError}</span>}
        </div>
        <div className="field">
          <label htmlFor="up">Mobile number * (login)</label>
          <div className="row">
            <span className="muted bold">+91</span>
            <input
              id="up"
              className="input"
              style={{ flex: 1 }}
              inputMode="numeric"
              autoComplete="off"
              placeholder="98400 12345"
              value={f.phone}
              onChange={(e) => set('phone', e.target.value)}
              onBlur={() => setTouched(true)}
            />
          </div>
          {touched && phoneError && <span className="error">{phoneError}</span>}
          {!phoneError && dealerWith && <span className="muted small">Note: {dealerWith.name} (dealer) also uses this number.</span>}
          {!phoneError && changedPhone && (
            <span className="muted small">They will log in with the new number. It also replaces the number on their ads.</span>
          )}
        </div>
        <div className="form-grid">
          <div className="field">
            <label htmlFor="ue">Email</label>
            <input id="ue" className="input" type="email" value={f.email} onChange={(e) => set('email', e.target.value)} />
            {touched && emailError && <span className="error">{emailError}</span>}
          </div>
          <div className="field">
            <label htmlFor="uc">City</label>
            <select id="uc" className="select" value={f.city} onChange={(e) => set('city', e.target.value)}>
              <option value="">Choose</option>
              {[...new Set([...cities, f.city].filter(Boolean))].map((c) => <option key={c}>{c}</option>)}
            </select>
          </div>
          <div className="field">
            <label htmlFor="ul">App language</label>
            <select id="ul" className="select" value={f.language} onChange={(e) => set('language', e.target.value)}>
              <option value="en">English</option>
              <option value="ta">தமிழ் (Tamil)</option>
            </select>
          </div>
        </div>
        {!initial?.id && (
          <p className="muted small" style={{ margin: 0 }}>
            No password is set here — they choose one the first time they log in with this number.
          </p>
        )}
        <div className="row">
          <button className="btn primary" disabled={touched && !ok}>{initial?.id ? 'Save' : 'Add user'}</button>
          <button type="button" className="btn" onClick={onClose}>Cancel</button>
        </div>
      </form>
    </Drawer>
  );
}

/** Give a free plan (support / goodwill). */
function GivePlan({ user }) {
  const { db, givePlan } = useData();
  const plans = userPricingOf(db).plans;
  const [open, setOpen] = useState(false);
  const [planId, setPlanId] = useState(plans[0].id);
  return (
    <>
      <button className="btn sm primary" onClick={() => setOpen(true)}><Crown size={15} /> Give plan</button>
      {open && (
        <Modal title={`Give ${user.name} a plan`} onClose={() => setOpen(false)}>
          <div className="field">
            <label htmlFor="gp">Plan</label>
            <select id="gp" className="select" value={planId} onChange={(e) => setPlanId(e.target.value)}>
              {plans.map((p) => <option key={p.id} value={p.id}>{p.title} ({p.days} days)</option>)}
            </select>
          </div>
          <p className="muted small" style={{ margin: 0 }}>
            Free of charge, added to any time left. It shows in Payments as ₹0 “given by admin”.
          </p>
          <div className="row" style={{ justifyContent: 'flex-end' }}>
            <button className="btn" onClick={() => setOpen(false)}>Cancel</button>
            <button className="btn primary" onClick={() => (givePlan(user.id, planId), setOpen(false))}>Give plan</button>
          </div>
        </Modal>
      )}
    </>
  );
}

/** Subscription, free ads left per category, Featured ads and payments. */
function UserPlanSection({ user }) {
  const { db, titleOf } = useData();
  const [receipt, setReceipt] = useState(null);
  const p = userPlan(db, user);
  const pr = userPricingOf(db);
  return (
    <div className="stack" style={{ gap: 10 }}>
      <div className="row">
        <div className="section-title">Plan & payments</div>
        {p.active ? <Badge kind="sub">{p.title}</Badge> : p.expired ? <Badge kind="rejected">Expired</Badge> : <Badge kind="neutral">Free</Badge>}
        {p.given && p.active && <span className="muted small">given by admin</span>}
      </div>
      <div className="specs">
        <div><span>Subscription</span><b>{p.active ? `${p.title} · till ${formatDate(p.until)}` : p.expired ? `Ended ${formatDate(p.until)}` : 'None — chat only'}</b></div>
        <div>
          <span>Free ads left (30 days)</span>
          <b className="small">
            {Object.entries(p.freeAdsLeft).map(([t, n]) => `${db.catalog[t]?.plural ?? t} ${n}/${pr.freeAds[t]}`).join(' · ')}
          </b>
        </div>
      </div>
      {(p.featuredRunning.length > 0 || p.featuredWaiting.length > 0) && (
        <div className="small">
          {p.featuredRunning.map((l) => (
            <div key={l.id}><span className="badge b-featured-ad">Featured</span> {titleOf(l.id)} · ends {formatDate(l.featuredUntil)}</div>
          ))}
          {p.featuredWaiting.map((l) => (
            <div key={l.id} className="muted"><span className="badge b-featured-ad">Featured</span> {titleOf(l.id)} · starts when the ad is approved</div>
          ))}
        </div>
      )}
      {p.payments.length === 0 ? (
        <div className="muted small">No payments yet.</div>
      ) : (
        p.payments.map((x) => (
          <div key={x.receipt} className="row click-row" style={{ padding: '6px 4px', borderBottom: '1px solid var(--divider)' }} onClick={() => setReceipt(x)}>
            <div style={{ minWidth: 0 }}>
              <div className="bold small">{x.planTitle}</div>
              <div className="muted small">{formatDate(x.at)} · {x.receipt}</div>
            </div>
            <div className="spacer" />
            <b className="small nowrap">{rupees(x.paise)}</b>
            <Badge kind={x.status === 'paid' ? 'active' : 'rejected'}>{x.status === 'paid' ? 'Paid' : 'Failed'}</Badge>
            {x.test && <span className="badge b-test">TEST</span>}
          </div>
        ))
      )}
      {receipt && <Receipt payment={receipt} onClose={() => setReceipt(null)} />}
    </div>
  );
}

function UserDrawer({ user, onClose, onEdit }) {
  const { db, ratingFor, setUserStatus, endPlan, resetPassword } = useData();
  const subscribed = isSubscribed(user);
  const ads = db.listings.filter((l) => l.sellerId === user.id);
  const reviews = db.reviews.filter((r) => r.sellerId === user.id);
  const rating = ratingFor(user.id);

  return (
    <Drawer
      title={user.name}
      onClose={onClose}
      extra={<button className="btn sm" onClick={onEdit}><Pencil size={14} /> Edit</button>}
      footer={
        <>
          <GivePlan user={user} />
          {subscribed && (
            <ConfirmButton
              className="btn sm"
              message={`End ${user.name}’s plan now? They go back to chat only. Any refund is done from the Razorpay dashboard.`}
              onConfirm={() => endPlan(user.id)}
              confirmLabel="End plan"
            >
              End plan
            </ConfirmButton>
          )}
          <ConfirmButton
            className="btn sm"
            message={`Clear ${user.name}’s password? They will set a new one the next time they log in with ${formatPhone(user.phone)}.`}
            onConfirm={() => resetPassword(user.id)}
            confirmLabel="Reset password"
          >
            <KeyRound size={15} /> Reset password
          </ConfirmButton>
          <div className="spacer" />
          {user.status === 'blocked' ? (
            <button className="btn sm primary" onClick={() => setUserStatus(user.id, 'active')}><RotateCcw size={15} /> Unblock</button>
          ) : (
            <ConfirmButton message={`Block ${user.name}? Their live ads will be hidden.`} onConfirm={() => setUserStatus(user.id, 'blocked')} confirmLabel="Block">
              <Ban size={15} /> Block
            </ConfirmButton>
          )}
        </>
      }
    >
      <div className="row">
        <Avatar name={user.name} />
        <div>
          <div className="row-wrap" style={{ gap: 6 }}>
            <b>{user.name}</b>
            {subscribed ? <Badge kind="sub">Subscriber</Badge> : <Badge kind="neutral">Free</Badge>}
            <Badge kind={user.status} />
          </div>
          <div className="muted small">{ads.length ? `Sells as ${ads[0].sellerType}` : 'Buyer'} · {user.city}</div>
        </div>
      </div>
      <div className="specs">
        <div>
          <span>Mobile (login)</span>
          {user.phone ? (
            <b>{formatPhone(user.phone)}</b>
          ) : (
            <button className="btn sm" onClick={onEdit}><Phone size={14} /> Add number</button>
          )}
        </div>
        <div><span>Email</span><b>{user.email || '—'}</b></div>
        <div><span>Password</span><b>{user.passwordSet ? 'Set' : 'Not set — sets one at next login'}</b></div>
        <div><span>Number on their ads</span><b>{user.showPhoneOnAds ? 'Shown to subscribers' : 'Hidden (chat only)'}</b></div>
        <div><span>App language</span><b>{user.language === 'ta' ? 'தமிழ் (Tamil)' : 'English'}</b></div>
        <div><span>Joined</span><b>{formatDate(user.joinedAt)}</b></div>
        <div><span>Last active</span><b>{timeAgo(user.lastActive)}</b></div>
      </div>
      <p className="muted small" style={{ margin: 0 }}>
        Subscribers can see sellers’ phone numbers and call or WhatsApp them. Free users contact sellers by chat.
      </p>
      <UserPlanSection user={user} />

      {ads.length > 0 && (
        <div>
          <div className="section-title" style={{ marginBottom: 8 }}>Ads ({ads.length})</div>
          {ads.map((a) => (
            <div key={a.id} className="row" style={{ padding: '6px 0', borderBottom: '1px solid var(--divider)' }}>
              <ListingCell listing={a} />
              <div className="spacer" />
              <div style={{ textAlign: 'right' }}>
                <div className="bold small nowrap">{priceText(a, true)}</div>
                <Badge kind={a.status} />
              </div>
            </div>
          ))}
        </div>
      )}
      {reviews.length > 0 && (
        <div>
          <div className="section-title" style={{ marginBottom: 8 }}>
            Reviews {rating && <>· <Stars value={rating} /> {rating.toFixed(1)}</>}
          </div>
          {reviews.map((r) => (
            <div key={r.id} style={{ padding: '6px 0' }}>
              <Stars value={r.rating} /> <b className="small">{r.author}</b>
              {r.status === 'hidden' && <Badge kind="hidden" />}
              <div className="small">{r.text}</div>
            </div>
          ))}
        </div>
      )}
    </Drawer>
  );
}

export default function UsersPage() {
  const { db } = useData();
  const [tab, setTab] = useState('all');
  const [q, setQ] = useState('');
  const [openId, setOpenId] = useState(null);
  const [editing, setEditing] = useState(null); // {} = new user

  const adCount = useMemo(() => {
    const m = {};
    db.listings.forEach((l) => (m[l.sellerId] = (m[l.sellerId] || 0) + 1));
    return m;
  }, [db.listings]);

  const count = (fn) => db.users.filter(fn).length;
  const filters = {
    all: () => true,
    subscribers: (u) => isSubscribed(u),
    expired: (u) => !isSubscribed(u) && !!u.planUntil,
    free: (u) => !isSubscribed(u) && !u.planUntil,
    sellers: (u) => adCount[u.id] > 0,
    noPassword: (u) => !u.passwordSet,
    noPhone: (u) => !isValidMobile(u.phone),
    blocked: (u) => u.status === 'blocked',
  };

  const rows = db.users.filter((u) => {
    const n = q.trim().toLowerCase();
    return filters[tab](u) && (!n || `${u.name} ${u.email} ${u.phone} ${u.city}`.toLowerCase().includes(n));
  });
  const open = db.users.find((u) => u.id === openId);

  return (
    <>
      <div className="grid grid-stats">
        {[
          ['App users', db.users.length],
          ['On a plan', count(filters.subscribers)],
          ['Selling', count(filters.sellers)],
          ['Password not set', count(filters.noPassword)],
        ].map(([k, v]) => (
          <div key={k} className="card stat" style={{ display: 'block' }}>
            <div className="label">{k}</div>
            <div className="value">{v}</div>
          </div>
        ))}
      </div>
      <div className="card">
        <Tabs
          value={tab}
          onChange={setTab}
          tabs={[
            { value: 'all', label: 'All', count: db.users.length },
            { value: 'subscribers', label: 'On a plan', count: count(filters.subscribers) },
            { value: 'expired', label: 'Plan expired', count: count(filters.expired) },
            { value: 'free', label: 'Free', count: count(filters.free) },
            { value: 'sellers', label: 'Selling', count: count(filters.sellers) },
            { value: 'noPassword', label: 'No password', count: count(filters.noPassword) },
            { value: 'noPhone', label: 'No mobile', count: count(filters.noPhone) },
            { value: 'blocked', label: 'Blocked', count: count(filters.blocked) },
          ]}
        />
        <div className="card-body row-wrap" style={{ paddingBottom: 14 }}>
          <SearchInput value={q} onChange={setQ} placeholder="Search name, phone, email, city" />
          <div className="spacer" />
          <button
            className="btn sm"
            onClick={() =>
              downloadCsv(
                'zyn-users.csv',
                rows.map(({ id, name, phone, email, city, planId, planUntil, passwordSet, status }) => ({ id, name, phone, email, city, plan: planId ?? '', plan_until: planUntil ?? '', passwordSet, status })),
              )
            }
          >
            <Download size={15} /> CSV
          </button>
          <button className="btn sm primary" onClick={() => setEditing({})}><UserPlus size={15} /> Add user</button>
        </div>
        <div className="table-wrap">
          <table className="t">
            <thead>
              <tr>
                <th>User</th>
                <th>Plan</th>
                <th className="hide-sm">City</th>
                <th className="num">Ads</th>
                <th className="hide-sm">Password</th>
                <th className="hide-sm">Last active</th>
                <th>Status</th>
              </tr>
            </thead>
            <tbody>
              {rows.map((u) => (
                <tr key={u.id} className="click" onClick={() => setOpenId(u.id)}>
                  <td>
                    <div className="row">
                      <Avatar name={u.name} />
                      <div>
                        <div className="bold">{u.name}</div>
                        <div className="muted small">{u.phone ? formatPhone(u.phone) : <span className="error">No mobile number</span>}</div>
                      </div>
                    </div>
                  </td>
                  <td className="nowrap">
                    {isSubscribed(u) ? (
                      <>
                        <Badge kind="sub">{userPlan(db, u).title}</Badge>
                        <div className="muted small">till {formatDate(u.planUntil)}</div>
                      </>
                    ) : u.planUntil ? (
                      <>
                        <Badge kind="rejected">Expired</Badge>
                        <div className="muted small">{formatDate(u.planUntil)}</div>
                      </>
                    ) : (
                      <span className="muted">Free</span>
                    )}
                  </td>
                  <td className="hide-sm">{u.city}</td>
                  <td className="num">{adCount[u.id] || 0}</td>
                  <td className="hide-sm">{u.passwordSet ? 'Set' : <Badge kind="pending">Not set</Badge>}</td>
                  <td className="hide-sm muted small">{timeAgo(u.lastActive)}</td>
                  <td><Badge kind={u.status} /></td>
                </tr>
              ))}
            </tbody>
          </table>
          {rows.length === 0 && <Empty>No users found</Empty>}
        </div>
      </div>
      {open && !editing && <UserDrawer user={open} onClose={() => setOpenId(null)} onEdit={() => setEditing(open)} />}
      {editing && <UserForm initial={editing} onClose={() => setEditing(null)} />}
    </>
  );
}
