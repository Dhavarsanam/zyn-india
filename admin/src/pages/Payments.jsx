import { useMemo, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { AlertTriangle, Download, IndianRupee, Store, Users } from 'lucide-react';
import { useData } from '../api/DataContext';
import Receipt from '../components/Receipt';
import { Badge, Empty, SearchInput, StatCard, Tabs } from '../components/ui';
import { PLAN_TYPE_LABELS, planTypes, pricingOf, rupees } from '../utils/dealerPayments';
import { USER_PLAN_TYPE_LABELS, userPlanTypes, userPricingOf } from '../utils/userPayments';
import { downloadCsv, formatDate, formatTime } from '../utils/format';

const startOfMonth = () => {
  const d = new Date();
  return new Date(d.getFullYear(), d.getMonth(), 1).getTime();
};

// ZYN India (users) and ZYN Business (dealers) pay for different things.
const APPS = {
  india: { label: 'Users · ZYN India', types: USER_PLAN_TYPE_LABELS, typesOf: userPlanTypes, payer: 'User', search: 'Search user or receipt no.' },
  business: { label: 'Dealers · ZYN Business', types: PLAN_TYPE_LABELS, typesOf: planTypes, payer: 'Showroom', search: 'Search showroom or receipt no.' },
};
const appOf = (p) => (p.app === 'india' ? 'india' : 'business');
const payerOf = (p) => p.showroom ?? p.name;

export default function Payments() {
  const { db } = useData();
  const [params, setParams] = useSearchParams();
  const tab = params.get('app') === 'business' ? 'business' : 'india';
  const [q, setQ] = useState('');
  const [status, setStatus] = useState('all');
  const [type, setType] = useState('all');
  const [from, setFrom] = useState('');
  const [to, setTo] = useState('');
  const [open, setOpen] = useState(null);
  const all = db.payments ?? [];
  const app = APPS[tab];
  const placeholder = !pricingOf(db).confirmed || !userPricingOf(db).confirmed;

  const switchTab = (v) => {
    setParams({ app: v }, { replace: true });
    setType('all');
  };

  const rows = useMemo(() => {
    const n = q.trim().toLowerCase();
    const fromMs = from ? new Date(`${from}T00:00:00`).getTime() : -Infinity;
    const toMs = to ? new Date(`${to}T23:59:59`).getTime() : Infinity;
    return all
      .filter((p) => {
        const t = new Date(p.at).getTime();
        return (
          appOf(p) === tab &&
          (status === 'all' || p.status === status) &&
          (type === 'all' || app.typesOf(p.planId).includes(type)) &&
          t >= fromMs &&
          t <= toMs &&
          (!n || `${payerOf(p)} ${p.receipt}`.toLowerCase().includes(n))
        );
      })
      .sort((a, b) => new Date(b.at) - new Date(a.at));
  }, [all, tab, app, q, status, type, from, to]);

  const month = all.filter((p) => new Date(p.at).getTime() >= startOfMonth());
  const paidSum = (list) => list.filter((p) => p.status === 'paid').reduce((s, p) => s + p.paise, 0);
  const users = month.filter((p) => appOf(p) === 'india');
  const dealers = month.filter((p) => appOf(p) === 'business');

  const exportCsv = () =>
    downloadCsv(
      tab === 'india' ? 'zyn-user-payments.csv' : 'zyn-dealer-payments.csv',
      rows.map((p) => ({
        receipt: p.receipt,
        date: p.at,
        [app.payer.toLowerCase()]: payerOf(p),
        ...(tab === 'business' ? { gstin: p.gstin } : {}),
        plan: p.planTitle,
        amount_rupees: p.paise / 100,
        status: p.status,
        payment_id: p.paymentId ?? '',
        order_id: p.orderId ?? '',
        valid_till: p.validUntil ?? '',
        failure_reason: p.error ?? '',
        test: p.test,
        given_by_admin: !!p.given,
      })),
    );

  return (
    <>
      <p className="muted" style={{ margin: 0 }}>
        Users pay ZYN for a subscription (to see sellers’ numbers) and for ad posts / Featured; dealers pay for Premium and car ads / Featured. All through Razorpay. Money for the items themselves goes between buyer and seller and never through the app.
        {placeholder && <> Prices are <Badge kind="pending">placeholder</Badge> (Settings).</>}
      </p>
      <div className="grid grid-stats">
        <StatCard icon={IndianRupee} label="Paid this month" value={rupees(paidSum(month))} sub={`Users ${rupees(paidSum(users))} · Dealers ${rupees(paidSum(dealers))}`} color="var(--success)" />
        <StatCard icon={AlertTriangle} label="Failed this month" value={month.filter((p) => p.status === 'failed').length} sub={`Users ${users.filter((p) => p.status === 'failed').length} · Dealers ${dealers.filter((p) => p.status === 'failed').length}`} color="var(--danger)" />
        <StatCard
          icon={tab === 'india' ? Users : Store}
          label={tab === 'india' ? 'User payments' : 'Dealer payments'}
          value={all.filter((p) => appOf(p) === tab).length}
          sub={all.some((p) => p.test) ? 'Test payments — no money moved' : 'Live'}
          color="var(--blue)"
        />
      </div>
      <div className="card">
        <Tabs
          value={tab}
          onChange={switchTab}
          tabs={Object.entries(APPS).map(([k, a]) => ({ value: k, label: a.label, count: all.filter((p) => appOf(p) === k).length }))}
        />
        <div className="card-body row-wrap" style={{ paddingBottom: 14 }}>
          <SearchInput value={q} onChange={setQ} placeholder={app.search} />
          <select className="select" value={status} onChange={(e) => setStatus(e.target.value)} aria-label="Status">
            <option value="all">Paid & failed</option>
            <option value="paid">Paid</option>
            <option value="failed">Failed</option>
          </select>
          <select className="select" value={type} onChange={(e) => setType(e.target.value)} aria-label="Plan type">
            <option value="all">All plans</option>
            {Object.entries(app.types).map(([k, v]) => <option key={k} value={k}>{v}</option>)}
          </select>
          <label className="row small">From <input className="input" type="date" value={from} onChange={(e) => setFrom(e.target.value)} /></label>
          <label className="row small">To <input className="input" type="date" value={to} onChange={(e) => setTo(e.target.value)} /></label>
          <div className="spacer" />
          <button className="btn sm" onClick={exportCsv} disabled={!rows.length}><Download size={15} /> CSV</button>
        </div>
        <div className="table-wrap">
          <table className="t">
            <thead>
              <tr>
                <th>Date</th>
                <th>{app.payer}</th>
                <th>Plan</th>
                <th className="num">Amount</th>
                <th>Status</th>
                <th className="hide-sm">Receipt no.</th>
              </tr>
            </thead>
            <tbody>
              {rows.map((p) => (
                <tr key={p.receipt} className="click" onClick={() => setOpen(p)}>
                  <td className="nowrap">
                    {formatDate(p.at)}
                    <div className="muted small">{formatTime(p.at)}</div>
                  </td>
                  <td>
                    <b>{payerOf(p)}</b>
                    {tab === 'business' && <div className="muted small" style={{ fontFamily: 'ui-monospace, monospace' }}>{p.gstin || 'No GSTIN'}</div>}
                  </td>
                  <td>{p.planTitle}</td>
                  <td className="num bold nowrap">{rupees(p.paise)}</td>
                  <td className="nowrap">
                    <Badge kind={p.status === 'paid' ? 'active' : 'rejected'}>{p.status === 'paid' ? 'Paid' : 'Failed'}</Badge>{' '}
                    {p.test && <span className="badge b-test">TEST</span>}
                    {p.given && <span className="badge b-teal">Given</span>}
                    {p.error && <div className="muted small">{p.error}</div>}
                  </td>
                  <td className="hide-sm small" style={{ fontFamily: 'ui-monospace, monospace' }}>{p.receipt}</td>
                </tr>
              ))}
            </tbody>
          </table>
          {rows.length === 0 && <Empty>No payments match</Empty>}
        </div>
      </div>
      <p className="muted small" style={{ margin: 0 }}>
        {rows.length} of {all.filter((p) => appOf(p) === tab).length} payments · receipts start with {tab === 'india' ? 'ZYN-' : 'ZYNB-'} · refunds are done from the Razorpay dashboard.
      </p>
      {open && <Receipt payment={open} onClose={() => setOpen(null)} />}
    </>
  );
}
