import { useMemo, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { Ban, BadgeCheck, Download, List, Pencil, Plus, RotateCcw } from 'lucide-react';
import { useData } from '../api/DataContext';
import { dealerPayload } from '../api/ai';
import { AiButton, AiCard, useAi } from '../components/ai';
import { kycSummary } from '../utils/kyc';
import DealerKyc from './DealerKyc';
import Receipt from '../components/Receipt';
import { dealerPlan, pricingOf, rupees } from '../utils/dealerPayments';
import { Avatar, Badge, ConfirmButton, Drawer, Empty, ListingCell, SearchInput, Stars, Switch, Tabs } from '../components/ui';
import { BUSINESS_TYPES, downloadCsv, formatDate, formatPhone, priceText, timeAgo } from '../utils/format';

// Dealers (cars / bikes), agents and builders (land). The user app doesn't
// let anyone sign up as one, so the ZYN team adds them here and verifies
// them; verified ones show "Verified dealer" on their ads.

const EMPTY = {
  name: '',
  businessType: 'Dealer',
  contactPerson: '',
  phone: '',
  email: '',
  city: '',
  address: '',
  gstin: '',
  verified: false,
  exchange: false,
  finance: false,
};

function DealerForm({ initial, onClose }) {
  const { db, saveDealer } = useData();
  const [f, setF] = useState({ ...EMPTY, ...initial });
  const set = (k, v) => setF({ ...f, [k]: v });
  const phoneOk = f.phone.replace(/\D/g, '').length >= 10;
  const cities = [...new Set(db.cities.map((c) => c.split(',')[0]))];

  const submit = (e) => {
    e.preventDefault();
    if (!f.name.trim() || !phoneOk) return;
    saveDealer({ ...f, name: f.name.trim(), phone: f.phone.replace(/\D/g, '').slice(-10) });
    onClose();
  };

  return (
    <Drawer title={initial?.id ? `Edit ${initial.name}` : 'Add dealer'} onClose={onClose}>
      <form className="stack" onSubmit={submit}>
        <div className="field">
          <label htmlFor="dn">Business name *</label>
          <input id="dn" className="input" value={f.name} onChange={(e) => set('name', e.target.value)} required autoFocus />
        </div>
        <div className="form-grid">
          <div className="field">
            <label htmlFor="dt">Type</label>
            <select id="dt" className="select" value={f.businessType} onChange={(e) => set('businessType', e.target.value)}>
              {BUSINESS_TYPES.map((t) => <option key={t}>{t}</option>)}
            </select>
          </div>
          <div className="field">
            <label htmlFor="dc">Contact person</label>
            <input id="dc" className="input" value={f.contactPerson} onChange={(e) => set('contactPerson', e.target.value)} />
          </div>
          <div className="field">
            <label htmlFor="dp">Phone *</label>
            <input id="dp" className="input" inputMode="tel" value={f.phone} onChange={(e) => set('phone', e.target.value)} required />
            {f.phone && !phoneOk && <span className="error">Enter a 10-digit number</span>}
          </div>
          <div className="field">
            <label htmlFor="de">Email</label>
            <input id="de" className="input" type="email" value={f.email} onChange={(e) => set('email', e.target.value)} />
          </div>
          <div className="field">
            <label htmlFor="dcity">City</label>
            <select id="dcity" className="select" value={f.city} onChange={(e) => set('city', e.target.value)}>
              <option value="">Choose</option>
              {cities.map((c) => <option key={c}>{c}</option>)}
            </select>
          </div>
          <div className="field">
            <label htmlFor="dg">GSTIN</label>
            <input id="dg" className="input" maxLength={15} value={f.gstin} onChange={(e) => set('gstin', e.target.value.toUpperCase())} />
          </div>
        </div>
        <div className="field">
          <label htmlFor="da">Showroom / office address</label>
          <input id="da" className="input" value={f.address} onChange={(e) => set('address', e.target.value)} />
        </div>
        {[
          ['verified', 'Verified dealer', 'Documents checked by the ZYN team; shown on their ads'],
          ['exchange', 'Takes exchange', 'Buyer’s old vehicle in exchange (cars and bikes for sale)'],
          ['finance', 'Arranges loans', 'Finance available (cars and bikes for sale)'],
        ].map(([k, label, hint]) => (
          <div key={k} className="row" style={{ alignItems: 'flex-start' }}>
            <div style={{ flex: 1 }}>
              <b>{label}</b>
              <div className="muted small">{hint}</div>
            </div>
            <Switch checked={f[k]} onChange={(v) => set(k, v)} label={label} />
          </div>
        ))}
        <div className="row">
          <button className="btn primary" disabled={!f.name.trim() || !phoneOk}>{initial?.id ? 'Save' : 'Add dealer'}</button>
          <button type="button" className="btn" onClick={onClose}>Cancel</button>
        </div>
      </form>
    </Drawer>
  );
}

const ADVICE = {
  verify: ['active', 'Looks ready to verify'],
  ask_for_documents: ['pending', 'Ask for documents first'],
  do_not_verify: ['rejected', 'Do not verify yet'],
};

/** AI checklist for the "Verified dealer" decision. */
function DealerCheck({ dealer }) {
  const { db, setDealerVerified } = useData();
  const ai = useAi('dealer-check');
  const r = ai.data;
  return (
    <>
      <div>
        <AiButton loading={ai.loading} onClick={() => ai.run(dealerPayload(db, dealer))}>AI verification check</AiButton>
      </div>
      <AiCard title="AI verification check" loading={ai.loading} error={ai.error} demo={ai.data?._demo}>
        {r && (
          <>
            <Badge kind={ADVICE[r.recommendation][0]}>{ADVICE[r.recommendation][1]}</Badge>
            <div>{r.summary}</div>
            <ul className="small" style={{ listStyle: 'none', paddingLeft: 0 }}>
              {r.checks.map((c) => (
                <li key={c.item} style={{ padding: '2px 0' }}>
                  {c.ok ? '✅' : '⚠️'} <b>{c.item}</b> — {c.note}
                </li>
              ))}
            </ul>
            {r.recommendation === 'verify' && !dealer.verified && (
              <div>
                <button className="btn sm primary" onClick={() => setDealerVerified(dealer.id, true)}><BadgeCheck size={15} /> Verify dealer</button>
              </div>
            )}
          </>
        )}
      </AiCard>
    </>
  );
}

/** ZYN Business plan, free ads left, Featured cars and payments. */
function DealerPlan({ dealer }) {
  const { db, titleOf } = useData();
  const [receipt, setReceipt] = useState(null);
  const p = dealerPlan(db, dealer);
  const pr = pricingOf(db);
  return (
    <div className="stack" style={{ gap: 10 }}>
      <div className="row">
        <div className="section-title">Plan & payments</div>
        {p.premium ? <Badge kind="sub">Premium</Badge> : <Badge kind="neutral">Free plan</Badge>}
      </div>
      <div className="specs">
        <div><span>Plan</span><b>{p.premium ? `Premium till ${formatDate(p.premiumUntil)}` : 'Free'}</b></div>
        <div>
          <span>Free car ads left (30 days)</span>
          <b>{p.premium ? 'Unlimited' : `${p.freeAdsLeft} of ${pr.freeCarAds}`}{!p.premium && p.freeAdsLeft === 0 && ` · next ad ${rupees(pr.carAdPrice * 100)}`}</b>
        </div>
        {p.premium && <div><span>Free Featured left</span><b>{p.freeFeaturedLeft} of {pr.premiumFreeFeatured}</b></div>}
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

function DealerDrawer({ dealer, onClose, onEdit }) {
  const { db, ratingFor, setUserStatus, setDealerVerified } = useData();
  const navigate = useNavigate();
  const openAd = (adId) => navigate(`/listings?dealer=${dealer.id}${adId ? `&ad=${adId}` : ''}`);
  const ads = db.listings.filter((l) => l.sellerId === dealer.id);
  const reviews = db.reviews.filter((r) => r.sellerId === dealer.id);
  const rating = ratingFor(dealer.id);
  const reports = db.reports.filter((r) => ads.some((a) => a.id === r.listingId)).length;
  const kyc = kycSummary(dealer);

  return (
    <Drawer
      title={dealer.name}
      onClose={onClose}
      extra={<button className="btn sm" onClick={onEdit}><Pencil size={14} /> Edit</button>}
      footer={
        <>
          {dealer.verified ? (
            <button className="btn sm" onClick={() => setDealerVerified(dealer.id, false)}>Remove verified</button>
          ) : kyc.complete ? (
            <button className="btn sm primary" onClick={() => setDealerVerified(dealer.id, true)}><BadgeCheck size={15} /> Verify dealer</button>
          ) : (
            <ConfirmButton
              className="btn sm primary"
              message={`KYC isn’t complete (${kyc.done}/${kyc.total}): ${kyc.met.filter((m) => !m.ok).map((m) => m.label).join('; ')} not verified yet. Verify ${dealer.name} anyway?`}
              onConfirm={() => setDealerVerified(dealer.id, true)}
              confirmLabel="Verify anyway"
            >
              <BadgeCheck size={15} /> Verify dealer
            </ConfirmButton>
          )}
          <div className="spacer" />
          {dealer.status === 'blocked' ? (
            <button className="btn sm primary" onClick={() => setUserStatus(dealer.id, 'active')}><RotateCcw size={15} /> Unblock</button>
          ) : (
            <ConfirmButton message={`Block ${dealer.name}? All their live ads will be hidden.`} onConfirm={() => setUserStatus(dealer.id, 'blocked')} confirmLabel="Block">
              <Ban size={15} /> Block
            </ConfirmButton>
          )}
        </>
      }
    >
      <div className="row">
        <Avatar name={dealer.name} />
        <div>
          <div className="row-wrap" style={{ gap: 6 }}>
            <b>{dealer.name}</b>
            {dealer.verified ? <Badge kind="active">Verified dealer</Badge> : <Badge kind="pending">Not verified</Badge>}
            <Badge kind={dealer.status} />
          </div>
          <div className="muted small">{dealer.businessType} · {dealer.city}{rating && <> · <Stars value={rating} /> {rating.toFixed(1)}</>}</div>
        </div>
      </div>
      <DealerCheck key={dealer.id} dealer={dealer} />
      <div className="specs">
        <div><span>Contact person</span><b>{dealer.contactPerson || '—'}</b></div>
        <div><span>Phone</span><b>{formatPhone(dealer.phone) || '—'}</b></div>
        <div><span>Email</span><b>{dealer.email || '—'}</b></div>
        <div><span>GSTIN</span><b>{dealer.gstin || 'Not given'}</b></div>
        <div><span>Address</span><b>{dealer.address || '—'}</b></div>
        <div><span>Member since</span><b>{dealer.memberSince || formatDate(dealer.joinedAt)}</b></div>
        <div><span>Exchange / Loans</span><b>{dealer.exchange ? 'Exchange' : 'No exchange'} · {dealer.finance ? 'Loans' : 'No loans'}</b></div>
        <div><span>Reports on their ads</span><b>{reports}</b></div>
      </div>
      <DealerPlan dealer={dealer} />
      <DealerKyc dealer={dealer} />
      <div>
        <div className="row" style={{ marginBottom: 8 }}>
          <div className="section-title">Ads ({ads.length})</div>
          <div className="spacer" />
          {ads.length > 0 && <button className="btn sm" onClick={() => openAd()}><List size={14} /> Open in Listings</button>}
        </div>
        {ads.length === 0 && <div className="muted">No ads yet</div>}
        {ads.map((a) => (
          <div
            key={a.id}
            className="row click-row"
            style={{ padding: '6px 0', borderBottom: '1px solid var(--divider)' }}
            onClick={() => openAd(a.id)}
            title="Open this ad"
          >
            <ListingCell listing={a} />
            <div className="spacer" />
            <div style={{ textAlign: 'right' }}>
              <div className="bold small nowrap">{priceText(a, true)}</div>
              <Badge kind={a.status} />
            </div>
          </div>
        ))}
      </div>
      {reviews.length > 0 && (
        <div>
          <div className="section-title" style={{ marginBottom: 8 }}>Reviews</div>
          {reviews.map((r) => (
            <div key={r.id} style={{ padding: '6px 0' }}>
              <Stars value={r.rating} /> <b className="small">{r.author}</b>
              <div className="small">{r.text}</div>
            </div>
          ))}
        </div>
      )}
    </Drawer>
  );
}

export default function Dealers() {
  const { db } = useData();
  const [tab, setTab] = useState('all');
  const [q, setQ] = useState('');
  const [params, setParams] = useSearchParams();
  const navigate = useNavigate();
  // In the URL, so Listings can link back to a dealer (?open=<id>).
  const openId = params.get('open');
  const setOpenId = (id) => setParams(id ? { open: id } : {}, { replace: true });
  const [editing, setEditing] = useState(null); // {} = new dealer

  const stats = useMemo(() => {
    const m = {};
    db.listings.forEach((l) => {
      const s = (m[l.sellerId] ||= { ads: 0, live: 0, rent: 0 });
      s.ads++;
      if (l.status === 'active') s.live++;
      if (l.rentPeriod) s.rent++;
    });
    return m;
  }, [db.listings]);

  const filters = {
    all: () => true,
    unverified: (d) => !d.verified && d.status === 'active',
    verified: (d) => d.verified,
    rentals: (d) => stats[d.id]?.rent > 0,
    kyc: (d) => kycSummary(d).pending > 0 || !kycSummary(d).complete,
    blocked: (d) => d.status === 'blocked',
  };
  const count = (fn) => db.dealers.filter(fn).length;
  const rows = db.dealers.filter((d) => {
    const n = q.trim().toLowerCase();
    return filters[tab](d) && (!n || `${d.name} ${d.contactPerson} ${d.phone} ${d.city} ${d.gstin}`.toLowerCase().includes(n));
  });
  const open = db.dealers.find((d) => d.id === openId);

  return (
    <>
      <p className="muted" style={{ margin: 0 }}>
        The user app is for individuals. Dealers, agents and builders are added and verified here; buyers find them with dealer search.
      </p>
      <div className="card">
        <Tabs
          value={tab}
          onChange={setTab}
          tabs={[
            { value: 'all', label: 'All', count: db.dealers.length },
            { value: 'unverified', label: 'To verify', count: count(filters.unverified) },
            { value: 'verified', label: 'Verified', count: count(filters.verified) },
            { value: 'kyc', label: 'KYC to check', count: count(filters.kyc) },
            { value: 'rentals', label: 'Rentals', count: count(filters.rentals) },
            { value: 'blocked', label: 'Blocked', count: count(filters.blocked) },
          ]}
        />
        <div className="card-body row-wrap" style={{ paddingBottom: 14 }}>
          <SearchInput value={q} onChange={setQ} placeholder="Search business, contact, phone, GSTIN" />
          <div className="spacer" />
          <button
            className="btn sm"
            onClick={() =>
              downloadCsv(
                'zyn-dealers.csv',
                rows.map(({ id, name, businessType, contactPerson, phone, email, city, gstin, verified, status }) => ({ id, name, businessType, contactPerson, phone, email, city, gstin, verified, status })),
              )
            }
          >
            <Download size={15} /> CSV
          </button>
          <button className="btn sm primary" onClick={() => setEditing({})}><Plus size={15} /> Add dealer</button>
        </div>
        <div className="table-wrap">
          <table className="t">
            <thead>
              <tr>
                <th>Business</th>
                <th>Type</th>
                <th className="hide-sm">City</th>
                <th className="num">Ads</th>
                <th>KYC</th>
                <th className="hide-sm">Offers</th>
                <th className="hide-sm">Last active</th>
                <th>Status</th>
              </tr>
            </thead>
            <tbody>
              {rows.map((d) => (
                <tr key={d.id} className="click" onClick={() => setOpenId(d.id)}>
                  <td>
                    <div className="row">
                      <Avatar name={d.name} />
                      <div>
                        <div className="bold row" style={{ gap: 4 }}>
                          {d.name} {d.verified && <BadgeCheck size={15} color="var(--success)" aria-label="Verified dealer" />}
                          {d.premiumUntil && new Date(d.premiumUntil) > Date.now() && <Badge kind="sub">Premium</Badge>}
                        </div>
                        <div className="muted small">{d.contactPerson ? `${d.contactPerson} · ` : ''}{formatPhone(d.phone)}</div>
                      </div>
                    </div>
                  </td>
                  <td>{d.businessType}</td>
                  <td className="hide-sm">{d.city}</td>
                  <td className="num nowrap">
                    <button
                      className="btn sm"
                      disabled={!stats[d.id]?.ads}
                      title="See all of this dealer’s ads"
                      onClick={(e) => (e.stopPropagation(), navigate(`/listings?dealer=${d.id}`))}
                    >
                      <List size={14} /> {stats[d.id]?.ads ?? 0} ads
                    </button>
                    <div className="muted small">
                      {stats[d.id]?.live ?? 0} live{stats[d.id]?.rent > 0 ? ` · ${stats[d.id].rent} rent` : ''}
                    </div>
                  </td>
                  <td className="nowrap">
                    {(() => {
                      const k = kycSummary(d);
                      return (
                        <>
                          <Badge kind={k.complete ? 'active' : k.docs.length ? 'pending' : 'rejected'}>
                            {k.complete ? 'Complete' : k.docs.length ? `${k.done}/${k.total}` : 'No docs'}
                          </Badge>
                          {k.pending > 0 && <div className="muted small">{k.pending} to check</div>}
                        </>
                      );
                    })()}
                  </td>
                  <td className="hide-sm small">{[d.exchange && 'Exchange', d.finance && 'Loans'].filter(Boolean).join(' · ') || <span className="muted">—</span>}</td>
                  <td className="hide-sm muted small">{timeAgo(d.lastActive)}</td>
                  <td>
                    <div className="row-wrap" style={{ gap: 4 }}>
                      <Badge kind={d.status} />
                      {!d.verified && d.status === 'active' && <Badge kind="pending">To verify</Badge>}
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          {rows.length === 0 && <Empty>No dealers here</Empty>}
        </div>
      </div>
      {open && !editing && <DealerDrawer dealer={open} onClose={() => setOpenId(null)} onEdit={() => setEditing(open)} />}
      {editing && <DealerForm initial={editing} onClose={() => setEditing(null)} />}
    </>
  );
}
