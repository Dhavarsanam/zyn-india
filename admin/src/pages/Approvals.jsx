import { useMemo, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { AlertTriangle, Ban, Check, ClipboardCheck, ExternalLink, X } from 'lucide-react';
import { useData } from '../api/DataContext';
import { AiButton, AiCard, RiskBadge, useAi } from '../components/ai';
import { Badge, ConfirmButton, Empty, ListingCell, Modal, Tabs } from '../components/ui';
import { formatDateTime, priceText, timeAgo } from '../utils/format';
import { FIELD_LABELS, KINDS, flagsFor, pendingItems, showValue, titleFor } from '../utils/approvals';
import { DOC_TYPES } from '../utils/kyc';
import { adPaidPaise, adPaymentTag, rupees } from '../utils/dealerPayments';

const REASONS = {
  default: ['Looks like a scam or bait price', 'Phone number in the text', 'Wrong or misleading details', 'Couldn’t confirm with the user', 'Duplicate request'],
  kyc_doc: ['Photo is blurred or cut off', 'Name doesn’t match the business', 'Number doesn’t match the document', 'Document expired', 'Looks edited or fake'],
};

function RejectModal({ kind, onReject, onClose }) {
  const [reason, setReason] = useState('');
  const list = REASONS[kind] ?? REASONS.default;
  return (
    <Modal title="Reject this request?" onClose={onClose}>
      <div className="field">
        <label htmlFor="rj">Reason</label>
        <select id="rj" className="select" value={reason} onChange={(e) => setReason(e.target.value)}>
          <option value="">Choose</option>
          {list.map((r) => <option key={r}>{r}</option>)}
        </select>
      </div>
      <div className="row" style={{ justifyContent: 'flex-end' }}>
        <button className="btn" onClick={onClose}>Cancel</button>
        <button className="btn danger primary" disabled={!reason} onClick={() => (onReject(reason), onClose())}>Reject</button>
      </div>
    </Modal>
  );
}

/** Before → after table for the changed fields. */
function Diff({ changes }) {
  return (
    <div className="diff">
      {Object.entries(changes).map(([f, { from, to }]) => (
        <div key={f} className="diff-row">
          <div className="diff-field">{FIELD_LABELS[f] ?? f}</div>
          {f === 'photos' ? (
            <>
              <div className="diff-old"><Thumbs urls={from} /></div>
              <div className="diff-new"><Thumbs urls={to} /></div>
            </>
          ) : (
            <>
              <div className="diff-old">{showValue(f, from)}</div>
              <div className="diff-new">{showValue(f, to)}</div>
            </>
          )}
        </div>
      ))}
    </div>
  );
}

const Thumbs = ({ urls }) => (
  <div className="row-wrap" style={{ gap: 4 }}>
    {urls.map((u) => <img key={u} src={u} alt="" referrerPolicy="no-referrer" style={{ width: 48, height: 36, objectFit: 'cover', borderRadius: 4 }} />)}
    <span className="small muted">{urls.length}</span>
  </div>
);

function ItemCard({ item }) {
  const { db, setListingStatus, approveRequest, rejectRequest, setKycStatus } = useData();
  const navigate = useNavigate();
  const [rejecting, setRejecting] = useState(false);
  const ai = useAi('change-review');
  const flags = flagsFor(db, item);
  const blocked = flags.some((f) => f.level === 'block');
  const listing = (item.kind === 'new_ad' || item.kind === 'ad_edit') && db.listings.find((l) => l.id === item.targetId);

  const approve = () => {
    if (item.kind === 'new_ad') setListingStatus(item.targetId, 'active');
    else if (item.kind === 'kyc_doc') setKycStatus(item.targetId, item.doc.id, 'verified');
    else approveRequest(item.id);
  };
  const reject = (reason) => {
    if (item.kind === 'new_ad') setListingStatus(item.targetId, 'rejected');
    else if (item.kind === 'kyc_doc') setKycStatus(item.targetId, item.doc.id, 'rejected', reason);
    else rejectRequest(item.id, reason);
  };
  const open = () => {
    if (listing) navigate(`/listings?ad=${listing.id}`);
    else if (item.kind === 'profile_change') navigate('/users');
    else navigate(`/dealers?open=${item.targetId}`);
  };
  const askAi = () =>
    ai.run({
      kind: KINDS[item.kind],
      by: { name: item.byName, type: listing?.sellerType ?? (item.kind === 'profile_change' ? 'App user' : 'Dealer'), verifiedDealer: !!listing?.sellerVerified },
      // Phone numbers are shown as "number changed", never sent.
      changes: Object.fromEntries(
        Object.entries(item.changes ?? {}).map(([f, v]) => [f, f === 'phone' ? 'changed' : f === 'photos' ? { from: v.from.length, to: v.to.length } : v]),
      ),
      ad: listing ? { title: titleFor(db, item), category: listing.type, price: listing.price, rent: listing.rentPeriod || undefined, description: item.kind === 'new_ad' ? listing.description : undefined } : undefined,
      similarPrices: listing
        ? db.listings.filter((x) => x.id !== listing.id && x.type === listing.type && x.status === 'active' && !!x.rentPeriod === !!listing.rentPeriod && (x.model === listing.model || x.bodyType === listing.bodyType)).slice(0, 8).map((x) => x.price)
        : undefined,
      document: item.kind === 'kyc_doc' ? { type: DOC_TYPES[item.doc.type]?.label, hasFile: !!item.doc.fileId, nameOnDoc: item.doc.nameOnDoc, businessName: item.byName } : undefined,
      note: item.note || undefined,
      warnings: flags.map((f) => f.text),
    });

  return (
    <div className="card approval">
      <div className="row-wrap">
        <Badge kind="teal">{KINDS[item.kind]}</Badge>
        <b>{titleFor(db, item)}</b>
        {item.subtitle && <span className="muted small">{item.subtitle}</span>}
        <div className="spacer" />
        <span className="muted small" title={formatDateTime(item.createdAt)}>{timeAgo(item.createdAt)}</span>
      </div>
      <div className="muted small">
        by <b>{item.byName}</b>
        {listing && <> · {listing.id} · {priceText(listing, true)}</>}
      </div>
      {item.note && <div className="small">“{item.note}”</div>}

      {item.kind === 'new_ad' && listing && <ListingCell listing={listing} />}
      {item.kind === 'new_ad' && listing?.adPayment && (
        <div className="row-wrap">
          <Badge kind={listing.adPayment.kind === 'paid' ? 'sub' : listing.adPayment.kind === 'premium' ? 'teal' : 'neutral'}>{adPaymentTag(listing)}</Badge>
          {listing.adPayment.featured && !listing.featuredFrom && (
            <span className="badge b-featured-ad">
              {listing.adPayment.featured.included ? 'Featured (Premium)' : `Featured ${rupees(listing.adPayment.featured.paise)}`} – starts on approval
            </span>
          )}
          {listing.adPayment.receipt && <span className="muted small">receipt {listing.adPayment.receipt}</span>}
        </div>
      )}
      {item.changes && <Diff changes={item.changes} />}
      {item.kind === 'kyc_doc' && (
        <div className="small">
          {item.doc.number} {item.doc.nameOnDoc && <>· name: {item.doc.nameOnDoc}</>} {item.doc.fileId ? '· file attached' : ''}
        </div>
      )}

      {flags.map((f) => (
        <div key={f.text} className={`flag ${f.level}`}>
          {f.level === 'block' ? <Ban size={14} /> : <AlertTriangle size={14} />} {f.text}
        </div>
      ))}

      <AiCard title="AI check" loading={ai.loading} error={ai.error} demo={ai.data?._demo}>
        {ai.data && (
          <>
            <div className="row-wrap">
              <Badge kind={ai.data.recommendation === 'approve' ? 'active' : 'rejected'}>{ai.data.recommendation}</Badge>
              <RiskBadge risk={ai.data.risk} />
            </div>
            <div className="small">{ai.data.reason}</div>
          </>
        )}
      </AiCard>

      <div className="row-wrap">
        <button className="btn sm primary" disabled={blocked} onClick={approve} title={blocked ? 'Fix the blocking problem first' : ''}><Check size={14} /> Approve</button>
        {item.kind === 'new_ad' && listing && adPaidPaise(listing) > 0 ? (
          <ConfirmButton
            className="btn sm danger"
            message={`Paid ${rupees(adPaidPaise(listing))} – refund from the Razorpay dashboard (receipt ${listing.adPayment.receipt ?? '—'}). Reject this ad?`}
            onConfirm={() => reject()}
            confirmLabel="Reject"
          >
            <X size={14} /> Reject
          </ConfirmButton>
        ) : item.kind === 'new_ad' ? (
          <button className="btn sm danger" onClick={() => reject()}><X size={14} /> Reject</button>
        ) : (
          <button className="btn sm danger" onClick={() => setRejecting(true)}><X size={14} /> Reject</button>
        )}
        <button className="btn sm ghost" onClick={open}><ExternalLink size={14} /> Open</button>
        <div className="spacer" />
        <AiButton loading={ai.loading} onClick={askAi}>AI check</AiButton>
      </div>
      {rejecting && <RejectModal kind={item.kind} onReject={reject} onClose={() => setRejecting(false)} />}
    </div>
  );
}

export default function Approvals() {
  const { db, setListingStatus, approveRequest, setKycStatus } = useData();
  const [tab, setTab] = useState('all');
  const items = useMemo(() => pendingItems(db), [db]);
  const count = (k) => items.filter((i) => i.kind === k).length;
  const shown = tab === 'all' ? items : items.filter((i) => i.kind === tab);
  const clean = items.filter((i) => flagsFor(db, i).length === 0);
  const history = (db.requests ?? []).filter((r) => r.status !== 'pending').sort((a, b) => new Date(b.decidedAt) - new Date(a.decidedAt));

  const approveClean = () =>
    clean.forEach((i) => {
      if (i.kind === 'new_ad') setListingStatus(i.targetId, 'active');
      else if (i.kind === 'kyc_doc') setKycStatus(i.targetId, i.doc.id, 'verified');
      else approveRequest(i.id);
    });

  return (
    <>
      <p className="muted" style={{ margin: 0 }}>
        New ads, ad edits, profile and number changes, dealer changes and KYC documents wait here until you approve them. Chats, offers and favourites don’t need approval.
      </p>
      <div className="card">
        <Tabs
          value={tab}
          onChange={setTab}
          tabs={[
            { value: 'all', label: 'All waiting', count: items.length },
            ...Object.entries(KINDS).map(([k, label]) => ({ value: k, label, count: count(k) })),
            { value: 'history', label: 'History', count: history.length },
          ]}
        />
        {tab !== 'history' && (
          <div className="card-body row-wrap" style={{ paddingBottom: 0 }}>
            <span className="muted small">{clean.length} of {items.length} have no warnings.</span>
            <div className="spacer" />
            {clean.length > 0 && (
              <ConfirmButton
                className="btn sm"
                message={`Approve ${clean.length} item${clean.length > 1 ? 's' : ''} that have no warnings? Items with warnings stay here.`}
                onConfirm={approveClean}
                confirmLabel="Approve"
              >
                <ClipboardCheck size={15} /> Approve all without warnings
              </ConfirmButton>
            )}
          </div>
        )}
        <div className="card-body stack">
          {tab === 'history' ? (
            history.length === 0 ? (
              <Empty>No decisions yet</Empty>
            ) : (
              history.map((r) => (
                <div key={r.id} className="row-wrap" style={{ borderBottom: '1px solid var(--divider)', paddingBottom: 8 }}>
                  <Badge kind={r.status === 'approved' ? 'active' : 'rejected'}>{r.status}</Badge>
                  <b>{KINDS[r.kind]}</b> · {titleFor(db, r)} <span className="muted small">by {r.byName}</span>
                  <div className="spacer" />
                  <span className="muted small">
                    {Object.keys(r.changes).map((f) => FIELD_LABELS[f] ?? f).join(', ')}
                    {r.reason && <> · {r.reason}</>} · {timeAgo(r.decidedAt)}
                  </span>
                </div>
              ))
            )
          ) : shown.length === 0 ? (
            <Empty>Nothing waiting — all caught up</Empty>
          ) : (
            shown.map((i) => <ItemCard key={i.id} item={i} />)
          )}
        </div>
      </div>
    </>
  );
}
