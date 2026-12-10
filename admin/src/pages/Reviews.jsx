import { useState } from 'react';
import { Eye, EyeOff } from 'lucide-react';
import { useData } from '../api/DataContext';
import { Badge, Empty, SearchInput, Stars, Tabs } from '../components/ui';
import { formatDate } from '../utils/format';

export default function Reviews() {
  const { db, userById, setReviewStatus } = useData();
  const [tab, setTab] = useState('all');
  const [q, setQ] = useState('');

  const rows = db.reviews
    .filter((r) => {
      const ok = tab === 'all' || (tab === 'low' && r.rating <= 2) || (tab === 'hidden' && r.status === 'hidden');
      const n = q.trim().toLowerCase();
      const seller = userById[r.sellerId]?.name ?? '';
      return ok && (!n || `${r.text} ${r.author} ${seller}`.toLowerCase().includes(n));
    })
    .sort((a, b) => new Date(b.date) - new Date(a.date));

  const avg = db.reviews.length ? db.reviews.reduce((s, r) => s + r.rating, 0) / db.reviews.length : 0;

  return (
    <>
      <div className="row-wrap">
        <div className="card" style={{ padding: '12px 16px' }}>
          <div className="muted small bold">Average seller rating</div>
          <div className="row"><b style={{ fontSize: 22 }}>{avg.toFixed(1)}</b><Stars value={avg} /></div>
        </div>
        {[5, 4, 3, 2, 1].map((s) => (
          <div key={s} className="card" style={{ padding: '12px 16px' }}>
            <div className="muted small bold">{s} ★</div>
            <b style={{ fontSize: 22 }}>{db.reviews.filter((r) => r.rating === s).length}</b>
          </div>
        ))}
      </div>
      <div className="card">
        <Tabs
          value={tab}
          onChange={setTab}
          tabs={[
            { value: 'all', label: 'All', count: db.reviews.length },
            { value: 'low', label: '1–2 stars', count: db.reviews.filter((r) => r.rating <= 2).length },
            { value: 'hidden', label: 'Hidden', count: db.reviews.filter((r) => r.status === 'hidden').length },
          ]}
        />
        <div className="card-body" style={{ paddingBottom: 14 }}>
          <SearchInput value={q} onChange={setQ} placeholder="Search review, author, seller" />
        </div>
        <div className="table-wrap">
          <table className="t">
            <thead>
              <tr>
                <th>Review</th>
                <th>Seller</th>
                <th className="hide-sm">By</th>
                <th>Status</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {rows.map((r) => (
                <tr key={r.id}>
                  <td style={{ minWidth: 240 }}>
                    <Stars value={r.rating} />
                    <div>{r.text}</div>
                  </td>
                  <td>{userById[r.sellerId]?.name ?? r.sellerId}</td>
                  <td className="hide-sm">
                    {r.author}
                    <div className="muted small">{formatDate(r.date)}</div>
                  </td>
                  <td><Badge kind={r.status} /></td>
                  <td>
                    {r.status === 'visible' ? (
                      <button className="btn sm danger" onClick={() => setReviewStatus(r.id, 'hidden')}><EyeOff size={14} /> Hide</button>
                    ) : (
                      <button className="btn sm" onClick={() => setReviewStatus(r.id, 'visible')}><Eye size={14} /> Show</button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          {rows.length === 0 && <Empty>No reviews</Empty>}
        </div>
      </div>
    </>
  );
}
