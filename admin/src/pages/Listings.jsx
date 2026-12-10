import { useMemo, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { BadgeCheck, Check, Download, EyeOff, Phone, PhoneOff, Store, X } from 'lucide-react';
import { useData } from '../api/DataContext';
import { Badge, CATEGORY_ICONS, Empty, ListingCell, SearchInput, Tabs } from '../components/ui';
import { BUSINESS_TYPES, cityOf, downloadCsv, formatDate, hasPhone, listingTitle, priceText, rentWord, specLine, timeAgo } from '../utils/format';
import { isFeaturedNow } from '../utils/dealerPayments';
import ListingDrawer from './ListingDrawer';

const STATUSES = ['all', 'active', 'pending', 'sold', 'rejected', 'removed'];

export default function Listings() {
  const { db, bulkStatus, removePhones } = useData();
  const [params, setParams] = useSearchParams();
  const navigate = useNavigate();
  const [q, setQ] = useState('');
  const [type, setType] = useState('all');
  const [deal, setDeal] = useState('all');
  const [city, setCity] = useState('all');
  const [seller, setSeller] = useState('all');
  const [sort, setSort] = useState('newest');
  const [selected, setSelected] = useState([]);
  const status = params.get('status') || 'all';
  const openId = params.get('ad');
  // One dealer's ads, e.g. from Dealers › View ads.
  const dealerId = params.get('dealer') || 'all';
  const dealer = db.dealers.find((d) => d.id === dealerId);

  const setParam = (k, v) => {
    const p = new URLSearchParams(params);
    if (v && v !== 'all') p.set(k, v);
    else p.delete(k);
    setParams(p, { replace: true });
  };

  const cities = useMemo(() => [...new Set(db.listings.map((l) => cityOf(l.location)))].sort(), [db.listings]);

  const rows = useMemo(() => {
    const needle = q.trim().toLowerCase();
    const list = db.listings.filter(
      (l) =>
        (type === 'all' || l.type === type) &&
        (status === 'all' || l.status === status) &&
        (deal === 'all' ||
          (deal === 'sale' && !l.rentPeriod) ||
          (deal === 'rent' && l.rentPeriod) ||
          (deal === 'negotiable' && l.negotiable) ||
          (deal === 'phone' && hasPhone(l))) &&
        (seller === 'all' ||
          (seller === 'individual' && !BUSINESS_TYPES.includes(l.sellerType)) ||
          (seller === 'business' && BUSINESS_TYPES.includes(l.sellerType)) ||
          (seller === 'verified' && l.sellerVerified)) &&
        (dealerId === 'all' || l.sellerId === dealerId) &&
        (city === 'all' || cityOf(l.location) === city) &&
        (!needle || `${listingTitle(l)} ${l.id} ${l.sellerName} ${l.location}`.toLowerCase().includes(needle)),
    );
    const by = {
      newest: (a, b) => new Date(b.postedAt) - new Date(a.postedAt),
      priceHigh: (a, b) => b.price - a.price,
      priceLow: (a, b) => a.price - b.price,
      views: (a, b) => (b.views || 0) - (a.views || 0),
      // Featured cars first (soonest ending first), then newest.
      featured: (a, b) =>
        isFeaturedNow(b) - isFeaturedNow(a) ||
        (isFeaturedNow(a) ? new Date(a.featuredUntil) - new Date(b.featuredUntil) : 0) ||
        new Date(b.postedAt) - new Date(a.postedAt),
    }[sort];
    return list.sort(by);
  }, [db.listings, q, type, status, deal, city, seller, dealerId, sort]);

  const withPhones = useMemo(() => db.listings.filter(hasPhone), [db.listings]);

  const counts = useMemo(() => {
    const c = { all: db.listings.length };
    for (const l of db.listings) c[l.type] = (c[l.type] || 0) + 1;
    return c;
  }, [db.listings]);

  const allSelected = rows.length > 0 && rows.every((r) => selected.includes(r.id));
  const toggle = (id) => setSelected((s) => (s.includes(id) ? s.filter((x) => x !== id) : [...s, id]));
  const doBulk = (st) => {
    bulkStatus(selected, st);
    setSelected([]);
  };

  const exportCsv = () =>
    downloadCsv(
      'zyn-listings.csv',
      rows.map((l) => ({
        id: l.id,
        category: l.type,
        title: listingTitle(l),
        price: l.price,
        rent: l.rentPeriod,
        status: l.status,
        seller: l.sellerName,
        location: l.location,
        posted: l.postedAt,
      })),
    );

  return (
    <>
      <div className="card">
        <Tabs
          value={type}
          onChange={(v) => (setType(v), setSelected([]))}
          tabs={[
            { value: 'all', label: 'All', count: counts.all },
            ...Object.entries(db.catalog).map(([t, c]) => ({ value: t, label: c.plural, icon: CATEGORY_ICONS[t], count: counts[t] || 0 })),
          ]}
        />
        <div className="card-body row-wrap" style={{ paddingBottom: 14 }}>
          <SearchInput value={q} onChange={setQ} placeholder="Search title, ID, seller, place" />
          <select className="select" value={status} onChange={(e) => setParam('status', e.target.value)} aria-label="Status">
            {STATUSES.map((s) => <option key={s} value={s}>{s === 'all' ? 'Any status' : s[0].toUpperCase() + s.slice(1)}</option>)}
          </select>
          <select className="select" value={deal} onChange={(e) => setDeal(e.target.value)} aria-label="Deal">
            <option value="all">Sale & rent</option>
            <option value="sale">For sale</option>
            <option value="rent">For rent</option>
            <option value="negotiable">Negotiable</option>
            <option value="phone">Phone number in text</option>
          </select>
          <select className="select" value={seller} onChange={(e) => setSeller(e.target.value)} aria-label="Seller">
            <option value="all">Any seller</option>
            <option value="individual">Individuals & owners</option>
            <option value="business">Dealers, agents & builders</option>
            <option value="verified">Verified dealers</option>
          </select>
          <select className="select" value={dealerId} onChange={(e) => setParam('dealer', e.target.value)} aria-label="Dealer">
            <option value="all">All dealers</option>
            {[...db.dealers]
              .sort((a, b) => a.name.localeCompare(b.name))
              .map((d) => (
                <option key={d.id} value={d.id}>
                  {d.name} ({db.listings.filter((l) => l.sellerId === d.id).length})
                </option>
              ))}
          </select>
          <select className="select" value={city} onChange={(e) => setCity(e.target.value)} aria-label="City">
            <option value="all">All cities</option>
            {cities.map((c) => <option key={c}>{c}</option>)}
          </select>
          <select className="select" value={sort} onChange={(e) => setSort(e.target.value)} aria-label="Sort">
            <option value="newest">Newest first</option>
            <option value="priceHigh">Price: high to low</option>
            <option value="priceLow">Price: low to high</option>
            <option value="views">Most viewed</option>
            <option value="featured">Featured first</option>
          </select>
          <div className="spacer" />
          <button className="btn sm" onClick={exportCsv}><Download size={15} /> CSV</button>
        </div>
        {withPhones.length > 0 && deal !== 'phone' && (
          <div className="row-wrap" style={{ padding: '10px 18px', borderTop: '1px solid var(--divider)', background: 'color-mix(in srgb, var(--warn) 10%, var(--surface))' }}>
            <Phone size={16} color="var(--warn)" />
            <span>
              <b>{withPhones.length} ad{withPhones.length > 1 ? 's' : ''}</b> have a phone number in the title or description — only subscribers should see numbers.
            </span>
            <div className="spacer" />
            <button className="btn sm" onClick={() => setDeal('phone')}>Show them</button>
            <button className="btn sm primary" onClick={() => removePhones(withPhones.map((l) => l.id))}><PhoneOff size={14} /> Remove all</button>
          </div>
        )}
        {dealer && (
          <div className="row-wrap" style={{ padding: '10px 18px', borderTop: '1px solid var(--divider)', background: 'var(--bg)' }}>
            <Store size={16} />
            <span>
              Ads by <b>{dealer.name}</b> {dealer.verified && <BadgeCheck size={14} color="var(--success)" aria-label="Verified dealer" />}
              <span className="muted small"> · {dealer.businessType} · {dealer.city}</span>
            </span>
            <span className="muted small">
              {['active', 'pending', 'sold', 'removed']
                .map((s) => [s, db.listings.filter((l) => l.sellerId === dealer.id && l.status === s).length])
                .filter(([, n]) => n)
                .map(([s, n]) => `${n} ${s}`)
                .join(' · ')}
            </span>
            <div className="spacer" />
            <button className="btn sm" onClick={() => navigate(`/dealers?open=${dealer.id}`)}>Dealer details</button>
            <button className="btn sm ghost" onClick={() => setParam('dealer', null)}><X size={14} /> All ads</button>
          </div>
        )}
        {selected.length > 0 && (
          <div className="row-wrap" style={{ padding: '10px 18px', background: 'var(--teal-light)', borderTop: '1px solid var(--divider)' }}>
            <b>{selected.length} selected</b>
            <button className="btn sm primary" onClick={() => doBulk('active')}><Check size={14} /> Approve</button>
            <button className="btn sm" onClick={() => doBulk('rejected')}><X size={14} /> Reject</button>
            <button className="btn sm danger" onClick={() => doBulk('removed')}><EyeOff size={14} /> Hide</button>
            <button className="btn sm" onClick={() => (removePhones(selected), setSelected([]))}><PhoneOff size={14} /> Remove numbers</button>
            <button className="btn sm ghost" onClick={() => setSelected([])}>Clear</button>
          </div>
        )}
        <div className="table-wrap">
          <table className="t">
            <thead>
              <tr>
                <th style={{ width: 36 }}>
                  <input type="checkbox" checked={allSelected} onChange={() => setSelected(allSelected ? [] : rows.map((r) => r.id))} aria-label="Select all" />
                </th>
                <th>Ad</th>
                <th className="hide-sm">Details</th>
                <th className="num">Price</th>
                <th className="hide-sm">Seller</th>
                <th>Status</th>
                <th className="hide-sm">Posted</th>
              </tr>
            </thead>
            <tbody>
              {rows.map((l) => {
                const Icon = CATEGORY_ICONS[l.type];
                return (
                  <tr key={l.id} className="click" onClick={() => setParam('ad', l.id)}>
                    <td onClick={(e) => e.stopPropagation()}>
                      <input type="checkbox" checked={selected.includes(l.id)} onChange={() => toggle(l.id)} aria-label={`Select ${l.id}`} />
                    </td>
                    <td>
                      <ListingCell listing={l} />
                      {isFeaturedNow(l) && (
                        <span className="badge b-featured-ad" style={{ marginTop: 4 }}>Featured · till {formatDate(l.featuredUntil)}</span>
                      )}
                    </td>
                    <td className="hide-sm small">
                      <div className="row muted"><Icon size={14} /> {l.bodyType}</div>
                      <div>{specLine(l, db.lists.areaUnits)}</div>
                    </td>
                    <td className="num nowrap">
                      <b>{priceText(l, true)}</b>
                      <div className="row" style={{ justifyContent: 'flex-end', gap: 4, marginTop: 2 }}>
                        {l.rentPeriod && <Badge kind="rent">{rentWord(l.type)}</Badge>}
                        {l.negotiable && <Badge kind="teal">Nego</Badge>}
                        {hasPhone(l) && <Badge kind="pending">📞 Number</Badge>}
                      </div>
                    </td>
                    <td className="hide-sm">
                      <div className="row" style={{ gap: 4 }}>
                        {l.sellerName} {l.sellerVerified && <BadgeCheck size={14} color="var(--success)" aria-label="Verified dealer" />}
                      </div>
                      <div className="muted small">{l.sellerType}</div>
                    </td>
                    <td><Badge kind={l.status} /></td>
                    <td className="hide-sm muted small nowrap">{timeAgo(l.postedAt)}</td>
                  </tr>
                );
              })}
            </tbody>
          </table>
          {rows.length === 0 && <Empty>No ads match these filters</Empty>}
        </div>
      </div>
      <p className="muted small" style={{ margin: 0 }}>{rows.length} of {db.listings.length} ads</p>
      {openId && <ListingDrawer id={openId} onClose={() => setParam('ad', null)} />}
    </>
  );
}
