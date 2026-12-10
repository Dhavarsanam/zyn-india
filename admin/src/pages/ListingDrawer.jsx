import { useEffect, useState } from 'react';
import { Check, Pencil, PhoneOff, Trash2, X } from 'lucide-react';
import { useData } from '../api/DataContext';
import { listingReviewPayload } from '../api/ai';
import { AiButton, AiCard, RiskBadge, useAi } from '../components/ai';
import { adPaymentTag, isFeaturedNow } from '../utils/dealerPayments';
import { isSubscribed } from '../utils/userPayments';
import { Badge, ConfirmButton, Drawer, Stars } from '../components/ui';
import {
  BUSINESS_TYPES, PHONE_SPLIT, areaLabel, findPhones, formatDate, formatKm, formatPhone, formatPrice, groupIndian, isGadget, isVehicle,
  listingTitle, priceText, rentWord, storageLabel, stripPhones, timeAgo, transmissionLabel,
} from '../utils/format';

const yes = (b) => (b ? 'Yes' : 'No');
const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/** Detail fields by category, like the app's car_detail_screen. */
function specsFor(l, units) {
  if (l.type === 'land') {
    return [
      ['Land type', l.bodyType],
      ['Area', l.areaSqft && areaLabel(l.areaSqft, l.areaUnit, units)],
      ['₹ per sq ft', l.areaSqft && `₹ ${groupIndian(Math.round(l.price / l.areaSqft))}`],
      ['Approval', l.approval],
      ['Facing', l.facing],
      ['Road width', l.roadWidthFt && `${l.roadWidthFt} ft`],
      ['Corner plot', yes(l.cornerPlot)],
      ['Patta / Chitta', yes(l.patta)],
      ['Gated community', yes(l.gated)],
      ['Listed by', l.sellerType],
    ];
  }
  if (isGadget(l.type)) {
    return [
      ['Type', l.bodyType],
      ['Year', l.year],
      ['Condition', l.condition],
      ['Storage', l.storageGb && storageLabel(l.storageGb)],
      ['RAM', l.ramGb && `${l.ramGb} GB`],
      ['Screen', l.screenInches && `${l.screenInches}"`],
      ['Battery health', l.batteryHealth && `${l.batteryHealth}%`],
      ['Box / Bill', `${yes(l.hasBox)} / ${yes(l.hasBill)}`],
      ['Warranty left', l.warrantyMonths ? `${l.warrantyMonths} months` : 'None'],
      ['Colour', l.colour],
    ];
  }
  return [
    ['Year', l.makeMonth ? `${MONTHS[l.makeMonth - 1]} ${l.year}` : l.year],
    ['KM driven', formatKm(l.kmDriven)],
    ['Fuel', l.fuel],
    [l.type === 'bike' ? 'Gears' : 'Transmission', transmissionLabel(l.type, l.transmission)],
    ['Owners', l.owners],
    [l.type === 'bike' ? 'Bike type' : 'Body type', l.bodyType],
    ['Engine', l.engineCc && `${l.engineCc} cc`],
    ['Registration', l.registration],
    ['Insurance', l.insurance],
    ['Colour', l.colour],
    ['Seller type', l.sellerType],
    ...(l.rentPeriod ? [] : [['Exchange', yes(l.exchange)], ['Loan available', yes(l.finance)]]),
  ];
}

export default function ListingDrawer({ id, onClose }) {
  const { db, listingById, userById, ratingFor, setListingStatus, updateListing, deleteListing, removePhones } = useData();
  const l = listingById[id];
  const [editing, setEditing] = useState(false);
  const [form, setForm] = useState(null);
  const ai = useAi('review-listing');
  const { clear: clearAi } = ai;
  useEffect(() => clearAi(), [id, clearAi]);
  if (!l) return null;
  const verdict = ai.data;
  const phones = [...findPhones(l.customTitle), ...findPhones(l.description)];

  const seller = userById[l.sellerId];
  const rating = ratingFor(l.sellerId);
  const reports = db.reports.filter((r) => r.listingId === l.id);
  const specs = specsFor(l, db.lists.areaUnits).filter(([, v]) => v !== '' && v != null && v !== 0);

  const startEdit = () => {
    setForm({
      customTitle: listingTitle(l),
      price: l.price,
      location: l.location,
      description: l.description,
      negotiable: !!l.negotiable,
    });
    setEditing(true);
  };
  const saveEdit = () => {
    updateListing(l.id, { ...form, price: Number(form.price) || l.price });
    setEditing(false);
  };

  const footer = (
    <>
      {l.status === 'pending' && (
        <>
          <button className="btn primary sm" onClick={() => setListingStatus(l.id, 'active')}><Check size={15} /> Approve</button>
          <button className="btn danger sm" onClick={() => setListingStatus(l.id, 'rejected')}><X size={15} /> Reject</button>
        </>
      )}
      {l.status === 'active' && <button className="btn sm" onClick={() => setListingStatus(l.id, 'sold')}>Mark sold</button>}
      {l.status === 'active' && <button className="btn danger sm" onClick={() => setListingStatus(l.id, 'removed')}>Hide ad</button>}
      {['removed', 'rejected', 'sold'].includes(l.status) && (
        <button className="btn sm" onClick={() => setListingStatus(l.id, 'active')}>Make live again</button>
      )}
      <div className="spacer" />
      <ConfirmButton message={`Delete ${l.id} permanently? It cannot be restored.`} onConfirm={() => (deleteListing(l.id), onClose())} confirmLabel="Delete">
        <Trash2 size={15} /> Delete
      </ConfirmButton>
    </>
  );

  return (
    <Drawer
      title={listingTitle(l)}
      onClose={onClose}
      footer={footer}
      extra={!editing && <button className="btn sm" onClick={startEdit}><Pencil size={14} /> Edit</button>}
    >
      <div className="row-wrap">
        <Badge kind={l.status} />
        {l.rentPeriod && <Badge kind="rent">For {rentWord(l.type).toLowerCase()}</Badge>}
        {l.negotiable && <Badge kind="teal">Negotiable</Badge>}
        {l.sellerVerified && <Badge kind="active">Verified dealer</Badge>}
        {isFeaturedNow(l) && <span className="badge b-featured-ad">Featured · till {formatDate(l.featuredUntil)}</span>}
        {l.adPayment?.featured && !l.featuredFrom && <span className="badge b-featured-ad">Featured – starts on approval</span>}
        {l.adPayment && <Badge kind="neutral">{adPaymentTag(l)}</Badge>}
        <span className="muted small">{l.id} · posted {timeAgo(l.postedAt)}</span>
        <div className="spacer" />
        <AiButton loading={ai.loading} onClick={() => ai.run(listingReviewPayload(db, l))}>AI check</AiButton>
      </div>

      {phones.length > 0 && (
        <div className="row-wrap phone-warn">
          <PhoneOff size={16} />
          <span>
            Phone number in the ad text: <b>{phones.join(', ')}</b>. Only subscribers should see numbers.
          </span>
          <div className="spacer" />
          <button className="btn sm primary" onClick={() => removePhones([l.id])}>Remove numbers</button>
        </div>
      )}

      <AiCard title="AI ad check" loading={ai.loading} error={ai.error} demo={ai.data?._demo}>
        {verdict && (
          <>
            <div className="row-wrap">
              <Badge kind={{ approve: 'active', needs_changes: 'pending', reject: 'rejected' }[verdict.verdict]}>
                {verdict.verdict.replace('_', ' ')}
              </Badge>
              <RiskBadge risk={verdict.risk} />
            </div>
            <div>{verdict.summary}</div>
            {verdict.issues.length > 0 && (
              <ul className="small">
                {verdict.issues.map((x) => <li key={x}>{x}</li>)}
              </ul>
            )}
            <div className="small"><b>Price:</b> {verdict.price_check}</div>
            {verdict.suggested_title && verdict.suggested_title !== listingTitle(l) && (
              <div className="row-wrap small">
                <b>Better title:</b> “{verdict.suggested_title}”
                <button className="btn sm" onClick={() => updateListing(l.id, { customTitle: verdict.suggested_title.slice(0, 70) })}>Use it</button>
              </div>
            )}
          </>
        )}
      </AiCard>

      {editing ? (
        <div className="stack">
          <div className="field">
            <label>Ad title</label>
            <input className="input" maxLength={70} value={form.customTitle} onChange={(e) => setForm({ ...form, customTitle: e.target.value })} />
          </div>
          <div className="form-grid">
            <div className="field">
              <label>Price (₹)</label>
              <input className="input" type="number" min={0} value={form.price} onChange={(e) => setForm({ ...form, price: e.target.value })} />
            </div>
            <div className="field">
              <label>Location</label>
              <input className="input" value={form.location} onChange={(e) => setForm({ ...form, location: e.target.value })} />
            </div>
          </div>
          <div className="field">
            <label>Description</label>
            <textarea className="input" rows={6} value={form.description} onChange={(e) => setForm({ ...form, description: e.target.value })} />
            {findPhones(`${form.customTitle} ${form.description}`).length > 0 && (
              <span className="error">
                This text has a phone number.{' '}
                <button
                  type="button"
                  className="btn sm"
                  onClick={() => setForm({ ...form, customTitle: stripPhones(form.customTitle), description: stripPhones(form.description) })}
                >
                  Remove it
                </button>
              </span>
            )}
          </div>
          <label className="row small">
            <input type="checkbox" checked={form.negotiable} onChange={(e) => setForm({ ...form, negotiable: e.target.checked })} /> Price negotiable
          </label>
          <div className="row">
            <button className="btn primary" onClick={saveEdit}>Save</button>
            <button className="btn" onClick={() => setEditing(false)}>Cancel</button>
          </div>
        </div>
      ) : (
        <>
          <div>
            <div style={{ fontSize: 24, fontWeight: 800 }}>{priceText(l)}</div>
            {l.deposit && <div className="muted small">Deposit {formatPrice(l.deposit)}</div>}
            <div className="muted">{l.location}</div>
          </div>
          {l.photos.length > 0 && (
            <div className="gallery">
              {l.photos.slice(0, 6).map((p) => <img key={p} src={p} alt="" loading="lazy" referrerPolicy="no-referrer" />)}
            </div>
          )}
          <div>
            <div className="section-title" style={{ marginBottom: 10 }}>Details</div>
            <div className="specs">
              {specs.map(([k, v]) => (
                <div key={k}><span>{k}</span><b>{v}</b></div>
              ))}
            </div>
          </div>
          <div>
            <div className="section-title" style={{ marginBottom: 6 }}>Description</div>
            <div style={{ whiteSpace: 'pre-line', lineHeight: 1.5 }}>
              {/* Split keeps the matched numbers at odd indexes, so they can be marked. */}
              {l.description.split(PHONE_SPLIT).map((part, i) => (i % 2 ? <mark key={i} className="phone-mark">{part}</mark> : part))}
            </div>
          </div>
        </>
      )}

      <div className="grid" style={{ gridTemplateColumns: 'repeat(3, 1fr)', gap: 8 }}>
        {[['Views', l.views], ['Chats', l.chats], ['Saved', l.favourites]].map(([k, v]) => (
          <div key={k} className="card" style={{ padding: 10, textAlign: 'center' }}>
            <div style={{ fontWeight: 800, fontSize: 18 }}>{v ?? 0}</div>
            <div className="muted small">{k}</div>
          </div>
        ))}
      </div>

      <div>
        <div className="section-title" style={{ marginBottom: 8 }}>Seller</div>
        <div className="card" style={{ padding: 12 }}>
          <div className="row-wrap" style={{ gap: 6 }}>
            <b>{l.sellerName}</b>
            {l.sellerVerified && <Badge kind="active">Verified dealer</Badge>}
            {isSubscribed(seller) && <Badge kind="sub">Subscriber</Badge>}
            {seller?.status === 'blocked' && <Badge kind="blocked" />}
          </div>
          <div className="muted small">
            {l.sellerType} · member since {l.sellerSince}
            {rating && <> · <Stars value={rating} /> {rating.toFixed(1)}</>}
          </div>
          <div className="small">
            {l.sellerPhone ? `${formatPhone(l.sellerPhone)} · shown to subscribers only` : 'No number shared · chat only'}
          </div>
          {seller && (
            <a className="small bold" href={`#/${BUSINESS_TYPES.includes(l.sellerType) ? 'dealers' : 'users'}`}>
              Open in {BUSINESS_TYPES.includes(l.sellerType) ? 'Dealers' : 'Users'} →
            </a>
          )}
        </div>
      </div>

      {(isVehicle(l.type) || l.type === 'land') && l.insuranceValidTill && (
        <div className="muted small">Insurance valid till {formatDate(l.insuranceValidTill)}</div>
      )}

      {reports.length > 0 && (
        <div>
          <div className="section-title" style={{ marginBottom: 8 }}>Reports ({reports.length})</div>
          {reports.map((r) => (
            <div key={r.id} className="row small" style={{ padding: '4px 0' }}>
              <Badge kind={r.status} /> {r.reason} <span className="muted">· {r.reporter}</span>
            </div>
          ))}
        </div>
      )}
    </Drawer>
  );
}
