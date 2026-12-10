import { useEffect, useState } from 'react';
import { Bike, Car, ImageOff, Laptop, Search, Smartphone, Trees, X } from 'lucide-react';
import { useData } from '../api/DataContext';
import { initials, listingTitle } from '../utils/format';

export const CATEGORY_ICONS = { car: Car, bike: Bike, phone: Smartphone, electronics: Laptop, land: Trees };
export const CATEGORY_COLORS = { car: '#3A77FF', bike: '#EF6C00', phone: '#23B5AD', electronics: '#8E5BD6', land: '#1B8A5A' };

export function Logo({ size = 22, label = 'Admin' }) {
  const tiles = [
    ['Z', '#1E7BE3', '-3deg', 0],
    ['Y', '#DD3530', '3deg', 2],
    ['N', '#E2A526', '-2deg', -1],
  ];
  return (
    <span className="zyn-logo">
      <span className="zyn-tiles">
        {tiles.map(([ch, bg, rot, y]) => (
          <span key={ch} style={{ background: bg, transform: `rotate(${rot}) translateY(${y}px)`, width: size, height: size }}>
            {ch}
          </span>
        ))}
      </span>
      {label && <span style={{ fontSize: 15, letterSpacing: '.04em' }}>{label}</span>}
    </span>
  );
}

export const Badge = ({ kind, children }) => <span className={`badge b-${kind}`}>{children ?? kind}</span>;

export function StatCard({ icon: Icon, label, value, sub, color = 'var(--teal)' }) {
  return (
    <div className="card stat">
      <div className="icon" style={{ background: `color-mix(in srgb, ${color} 16%, transparent)`, color }}>
        <Icon size={20} />
      </div>
      <div>
        <div className="label">{label}</div>
        <div className="value">{value}</div>
        {sub && <div className="sub muted">{sub}</div>}
      </div>
    </div>
  );
}

export function SearchInput({ value, onChange, placeholder = 'Search' }) {
  return (
    <label className="search">
      <Search size={16} />
      <input className="input" value={value} onChange={(e) => onChange(e.target.value)} placeholder={placeholder} />
    </label>
  );
}

export function Tabs({ tabs, value, onChange }) {
  return (
    <div className="tabs" role="tablist">
      {tabs.map((t) => (
        <button key={t.value} role="tab" className={`tab ${value === t.value ? 'active' : ''}`} onClick={() => onChange(t.value)}>
          {t.icon && <t.icon size={15} />}
          {t.label}
          {t.count != null && <span className="n">{t.count}</span>}
        </button>
      ))}
    </div>
  );
}

export function Switch({ checked, onChange, label }) {
  return (
    <label className="switch" title={label}>
      <input type="checkbox" checked={checked} onChange={(e) => onChange(e.target.checked)} aria-label={label} />
      <span />
    </label>
  );
}

function useEscape(onClose) {
  useEffect(() => {
    const h = (e) => e.key === 'Escape' && onClose();
    window.addEventListener('keydown', h);
    return () => window.removeEventListener('keydown', h);
  }, [onClose]);
}

export function Drawer({ title, onClose, children, footer, extra }) {
  useEscape(onClose);
  return (
    <div className="overlay" onMouseDown={(e) => e.target === e.currentTarget && onClose()}>
      <aside className="drawer" role="dialog" aria-label={title}>
        <div className="drawer-head">
          <h3>{title}</h3>
          {extra}
          <button className="btn ghost icon" onClick={onClose} aria-label="Close">
            <X size={18} />
          </button>
        </div>
        <div className="drawer-body">{children}</div>
        {footer && <div className="drawer-foot">{footer}</div>}
      </aside>
    </div>
  );
}

export function Modal({ title, onClose, children }) {
  useEscape(onClose);
  return (
    <div className="overlay" onMouseDown={(e) => e.target === e.currentTarget && onClose()}>
      <div className="modal" role="dialog" aria-label={title}>
        <h3>{title}</h3>
        {children}
      </div>
    </div>
  );
}

/** Button that asks before doing something destructive. */
export function ConfirmButton({ children, message, onConfirm, className = 'btn sm danger', confirmLabel = 'Confirm', title }) {
  const [open, setOpen] = useState(false);
  return (
    <>
      <button className={className} onClick={(e) => (e.stopPropagation(), setOpen(true))} title={title}>
        {children}
      </button>
      {open && (
        <Modal title="Are you sure?" onClose={() => setOpen(false)}>
          <p className="muted" style={{ margin: 0 }}>{message}</p>
          <div className="row" style={{ justifyContent: 'flex-end' }}>
            <button className="btn" onClick={() => setOpen(false)}>Cancel</button>
            <button className="btn danger primary" onClick={() => (setOpen(false), onConfirm())}>{confirmLabel}</button>
          </div>
        </Modal>
      )}
    </>
  );
}

export function Thumb({ listing, size }) {
  const [broken, setBroken] = useState(false);
  const Icon = CATEGORY_ICONS[listing?.type] ?? ImageOff;
  const src = listing?.photos?.[0];
  const style = size ? { width: size, height: size * 0.75 } : undefined;
  return (
    <div className="thumb" style={{ ...style, background: src && !broken ? undefined : `${listing?.color ?? '#406367'}22` }}>
      {src && !broken ? (
        <img src={src} alt="" loading="lazy" onError={() => setBroken(true)} referrerPolicy="no-referrer" />
      ) : (
        <Icon size={20} color={listing?.color} />
      )}
    </div>
  );
}

export const Avatar = ({ name }) => <div className="avatar">{initials(name)}</div>;

export const Stars = ({ value }) => (
  <span className="stars" aria-label={`${value} out of 5`}>
    {'★'.repeat(Math.round(value))}
    <span style={{ opacity: 0.25 }}>{'★'.repeat(5 - Math.round(value))}</span>
  </span>
);

export const Empty = ({ children = 'Nothing here' }) => <div className="empty">{children}</div>;

export function ListingCell({ listing, onClick }) {
  if (!listing) return <span className="muted">Deleted ad</span>;
  return (
    <div className="cell-main" onClick={onClick} style={onClick ? { cursor: 'pointer' } : undefined}>
      <Thumb listing={listing} />
      <div style={{ minWidth: 0 }}>
        <div className="title">{listingTitle(listing)}</div>
        <div className="muted small">{listing.id} · {listing.location}</div>
      </div>
    </div>
  );
}

export function Toasts() {
  const { toasts } = useData();
  return (
    <div className="toasts" aria-live="polite">
      {toasts.map((t) => (
        <div key={t.id} className={`toast ${t.kind}`}>{t.text}</div>
      ))}
    </div>
  );
}
