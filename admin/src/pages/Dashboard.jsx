import { useMemo } from 'react';
import { Link } from 'react-router-dom';
import { Area, AreaChart, Bar, BarChart, CartesianGrid, Cell, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts';
import { CalendarClock, Eye, Flag, Hourglass, IndianRupee, Info, List, Store, Users } from 'lucide-react';
import { useData } from '../api/DataContext';
import { Badge, CATEGORY_COLORS, CATEGORY_ICONS, ListingCell, StatCard } from '../components/ui';
import { BUSINESS_TYPES, formatLakh, groupIndian, priceText, timeAgo } from '../utils/format';
import { pendingItems } from '../utils/approvals';
import { rupees } from '../utils/dealerPayments';
import { isSubscribed } from '../utils/userPayments';

const tooltipStyle = {
  contentStyle: { background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 6, color: 'var(--primary)' },
  cursor: { fill: 'var(--bg)' },
};

export default function Dashboard() {
  const { db, titleOf } = useData();
  const { listings, users, dealers, reports, catalog } = db;

  const waiting = pendingItems(db).length;
  const revenue = useMemo(() => {
    const d = new Date();
    const since = new Date(d.getFullYear(), d.getMonth(), 1).getTime();
    const paid = (db.payments ?? []).filter((p) => p.status === 'paid' && new Date(p.at).getTime() >= since);
    const sum = (app) => paid.filter((p) => (p.app === 'india') === (app === 'india')).reduce((s, p) => s + p.paise, 0);
    return { users: sum('india'), dealers: sum('business') };
  }, [db.payments]);
  const stats = useMemo(() => {
    const live = listings.filter((l) => l.status === 'active');
    const sale = live.filter((l) => !l.rentPeriod);
    return {
      live: live.length,
      pending: listings.filter((l) => l.status === 'pending').length,
      sold: listings.filter((l) => l.status === 'sold').length,
      rent: live.filter((l) => l.rentPeriod).length,
      dealerAds: live.filter((l) => BUSINESS_TYPES.includes(l.sellerType)).length,
      saleValue: sale.reduce((s, l) => s + l.price, 0),
      views: listings.reduce((s, l) => s + (l.views || 0), 0),
      subscribers: users.filter((u) => isSubscribed(u)).length,
      premiumDealers: dealers.filter((d) => d.premiumUntil && new Date(d.premiumUntil) > Date.now()).length,
      dealersVerified: dealers.filter((d) => d.verified).length,
      toVerify: dealers.filter((d) => !d.verified && d.status === 'active').length,
      openReports: reports.filter((r) => r.status === 'open').length,
    };
  }, [listings, users, dealers, reports]);

  const byCategory = Object.keys(catalog).map((t) => ({
    type: t,
    name: catalog[t].plural,
    ads: listings.filter((l) => l.type === t && l.status === 'active').length,
  }));

  const byDay = useMemo(() => {
    const days = [];
    for (let i = 13; i >= 0; i--) {
      const d = new Date();
      d.setHours(0, 0, 0, 0);
      d.setDate(d.getDate() - i);
      const next = new Date(d);
      next.setDate(d.getDate() + 1);
      days.push({
        day: d.toLocaleDateString('en-IN', { day: 'numeric', month: 'short' }),
        ads: listings.filter((l) => new Date(l.postedAt) >= d && new Date(l.postedAt) < next).length,
      });
    }
    return days;
  }, [listings]);

  const byCity = useMemo(() => {
    const m = {};
    listings.forEach((l) => {
      const c = l.location.split(',').pop().trim();
      m[c] = (m[c] || 0) + 1;
    });
    return Object.entries(m).sort((a, b) => b[1] - a[1]).slice(0, 6);
  }, [listings]);
  const maxCity = byCity[0]?.[1] || 1;

  const pending = listings.filter((l) => l.status === 'pending');
  const openReports = reports.filter((r) => r.status === 'open').slice(0, 5);

  return (
    <>
      <div className="grid grid-stats">
        <StatCard icon={List} label="Live ads" value={stats.live} sub={`${stats.rent} for rent`} color="var(--blue)" />
        <Link to="/approvals" style={{ textDecoration: 'none' }}>
          <StatCard icon={Hourglass} label="Waiting approval" value={waiting} sub={`${stats.pending} new ads · ${waiting - stats.pending} changes & documents`} color="var(--warn)" />
        </Link>
        <StatCard icon={Flag} label="Open reports" value={stats.openReports} sub="Need a decision" color="var(--danger)" />
        <StatCard icon={Users} label="App users" value={users.length} sub={`${stats.subscribers} on a plan`} color="var(--success)" />
        <StatCard icon={Store} label="Dealers" value={dealers.length} sub={`${stats.premiumDealers} Premium · ${stats.toVerify} to verify`} color="#e2a526" />
        <Link to="/payments" style={{ textDecoration: 'none' }}>
          <StatCard icon={IndianRupee} label="Paid this month" value={rupees(revenue.users + revenue.dealers)} sub={`Users ${rupees(revenue.users)} · Dealers ${rupees(revenue.dealers)}`} color="var(--success)" />
        </Link>
        <StatCard icon={IndianRupee} label="Value on sale" value={formatLakh(stats.saleValue)} sub={`${stats.dealerAds} live dealer ads`} color="#8E5BD6" />
        <StatCard icon={Eye} label="Ad views" value={groupIndian(stats.views)} sub="All ads" color="var(--blue)" />
      </div>

      <div className="grid grid-3-1">
        <div className="card">
          <div className="card-head"><h2>New ads, last 14 days</h2></div>
          <div className="card-body" style={{ height: 260 }}>
            <ResponsiveContainer>
              <AreaChart data={byDay} margin={{ left: -20, right: 8, top: 8 }}>
                <defs>
                  <linearGradient id="g" x1="0" x2="0" y1="0" y2="1">
                    <stop offset="0" stopColor="#23E5DB" stopOpacity={0.5} />
                    <stop offset="1" stopColor="#23E5DB" stopOpacity={0} />
                  </linearGradient>
                </defs>
                <CartesianGrid stroke="var(--divider)" vertical={false} />
                <XAxis dataKey="day" tick={{ fill: 'var(--muted)', fontSize: 11 }} tickLine={false} axisLine={false} interval={1} />
                <YAxis allowDecimals={false} tick={{ fill: 'var(--muted)', fontSize: 11 }} tickLine={false} axisLine={false} />
                <Tooltip {...tooltipStyle} />
                <Area type="monotone" dataKey="ads" stroke="#14b8ae" strokeWidth={2} fill="url(#g)" />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </div>
        <div className="card">
          <div className="card-head"><h2>Live ads by category</h2></div>
          <div className="card-body" style={{ height: 260 }}>
            <ResponsiveContainer>
              <BarChart data={byCategory} layout="vertical" margin={{ left: 10, right: 16 }}>
                <XAxis type="number" hide allowDecimals={false} />
                <YAxis type="category" dataKey="name" width={84} tick={{ fill: 'var(--primary)', fontSize: 12 }} tickLine={false} axisLine={false} />
                <Tooltip {...tooltipStyle} />
                <Bar dataKey="ads" radius={[0, 4, 4, 0]} barSize={18} label={{ position: 'right', fill: 'var(--muted)', fontSize: 12 }}>
                  {byCategory.map((c) => <Cell key={c.type} fill={CATEGORY_COLORS[c.type]} />)}
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>
      </div>

      <div className="grid grid-2">
        <div className="card">
          <div className="card-head">
            <h2>Ads waiting for review</h2>
            <div className="spacer" />
            <Link to="/approvals" className="btn sm">Review all</Link>
          </div>
          {pending.length === 0 ? (
            <div className="empty">All caught up</div>
          ) : (
            <div className="table-wrap">
              <table className="t">
                <tbody>
                  {pending.map((l) => {
                    const Icon = CATEGORY_ICONS[l.type];
                    return (
                      <tr key={l.id}>
                        <td><ListingCell listing={l} /></td>
                        <td className="nowrap"><Icon size={14} /> {priceText(l, true)}</td>
                        <td className="muted small nowrap">{timeAgo(l.postedAt)}</td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          )}
        </div>

        <div className="card">
          <div className="card-head">
            <h2>Open reports</h2>
            <div className="spacer" />
            <Link to="/reports" className="btn sm">Moderate</Link>
          </div>
          {openReports.length === 0 ? (
            <div className="empty">No open reports</div>
          ) : (
            <ul className="feed">
              {openReports.map((r) => (
                <li key={r.id}>
                  <Badge kind="open">{r.reason}</Badge>
                  <div style={{ minWidth: 0 }}>
                    <div className="bold">{titleOf(r.listingId)}</div>
                    <div className="muted small">by {r.reporter} · {timeAgo(r.createdAt)}</div>
                  </div>
                </li>
              ))}
            </ul>
          )}
        </div>
      </div>

      <div className="grid grid-2">
        <div className="card">
          <div className="card-head"><h2>Top cities</h2></div>
          <div className="card-body stack" style={{ gap: 12 }}>
            {byCity.map(([city, n]) => (
              <div key={city}>
                <div className="row small"><b>{city}</b><span className="spacer" /><span className="muted">{n} ads</span></div>
                <div className="bar" style={{ marginTop: 4 }}><i style={{ width: `${(n / maxCity) * 100}%` }} /></div>
              </div>
            ))}
          </div>
        </div>
        <div className="card">
          <div className="card-head">
            <h2>Recent admin activity</h2>
            <div className="spacer" />
            <CalendarClock size={16} className="muted" />
          </div>
          <ul className="feed" style={{ maxHeight: 280, overflowY: 'auto' }}>
            {db.activity.slice(0, 12).map((a) => (
              <li key={a.id}>
                <span className="dot" />
                <div>
                  <div>{a.text}</div>
                  <div className="muted small">{timeAgo(a.time)}</div>
                </div>
              </li>
            ))}
          </ul>
        </div>
      </div>
      <p className="muted small" style={{ margin: 0 }}>
        <Info size={12} /> Data is the app’s sample marketplace, saved in this browser until ZYN has a backend.
      </p>
    </>
  );
}
