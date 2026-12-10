import { useData } from '../api/DataContext';
import { COMPANY, rupees } from '../utils/dealerPayments';
import { formatDate, formatDateTime } from '../utils/format';
import { Modal } from './ui';

/** Full receipt for one dealer payment, laid out like the ZYN Business app's. */
export default function Receipt({ payment: p, onClose }) {
  const { listingById, titleOf } = useData();
  const paid = p.status === 'paid';
  const business = p.app !== 'india';
  const rows = [
    ['App', business ? 'ZYN Business (dealer)' : 'ZYN India (user)'],
    ['Plan', p.planTitle],
    ['Date', formatDateTime(p.at)],
    ['Receipt no.', p.receipt],
    p.paymentId && ['Payment ID', p.paymentId],
    ['Order ID', p.orderId ?? 'Not created (needs the ZYN server)'],
    p.validUntil && ['Valid till', formatDate(p.validUntil)],
    p.error && ['Reason', p.error],
    p.listingId && ['For ad', listingById[p.listingId] ? `${titleOf(p.listingId)} (${p.listingId})` : p.listingId],
    ['Billed to', p.showroom ?? p.name],
    // B2B receipts carry the showroom's GSTIN; users have none.
    business && ['GSTIN', p.gstin || 'Not given'],
  ].filter(Boolean);

  return (
    <Modal title={paid ? 'Payment receipt' : 'Payment failed'} onClose={onClose}>
      <div className="row">
        <div style={{ fontSize: 28, fontWeight: 900, color: paid ? 'var(--success)' : 'var(--danger)' }}>{rupees(p.paise)}</div>
        <div className="spacer" />
        {p.test && <span className="badge b-test">TEST</span>}
        {p.given && <span className="badge b-teal">Given by admin</span>}
      </div>
      <div className="specs" style={{ gridTemplateColumns: '1fr' }}>
        {rows.map(([k, v]) => (
          <div key={k} className="row" style={{ alignItems: 'flex-start' }}>
            <span style={{ width: 110, flex: 'none' }}>{k}</span>
            <b style={{ userSelect: 'all' }}>{v}</b>
          </div>
        ))}
      </div>
      <div className="muted small">
        {p.given
          ? 'Given by the ZYN team — no money was paid.'
          : `Paid to ${COMPANY} via Razorpay. Prices include GST. A GST invoice is sent by email once billing is live.`}
        {p.test && ' Test payment — no money moved.'}
      </div>
      <div className="row" style={{ justifyContent: 'flex-end' }}>
        <button className="btn" onClick={onClose}>Close</button>
      </div>
    </Modal>
  );
}
