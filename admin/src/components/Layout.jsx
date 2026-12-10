import { useEffect, useState } from 'react';
import { NavLink, Outlet, useLocation } from 'react-router-dom';
import {
  Bell, ClipboardCheck, IndianRupee, Flag, FolderTree, LayoutDashboard, List, LogOut, Menu, MessagesSquare,
  Moon, Settings, Sparkles, Star, Store, Sun, Users,
} from 'lucide-react';
import { useData } from '../api/DataContext';
import { pendingItems } from '../utils/approvals';
import { Avatar, Logo } from './ui';

const TITLES = {
  '/': 'Dashboard',
  '/ai': 'AI assistant',
  '/approvals': 'Approvals',
  '/payments': 'Payments',
  '/listings': 'Listings',
  '/reports': 'Reports & moderation',
  '/users': 'App users',
  '/dealers': 'Dealers, agents & builders',
  '/reviews': 'Reviews',
  '/chats': 'Chats',
  '/catalog': 'Categories & catalog',
  '/notifications': 'Notifications',
  '/settings': 'App settings',
};

function useTheme() {
  const [theme, setTheme] = useState(() => {
    try {
      return localStorage.getItem('zyn_admin_theme') || 'light';
    } catch {
      return 'light';
    }
  });
  useEffect(() => {
    document.documentElement.dataset.theme = theme;
    try {
      localStorage.setItem('zyn_admin_theme', theme);
    } catch {
      /* ignore */
    }
  }, [theme]);
  return [theme, setTheme];
}

export default function Layout({ session, onSignOut }) {
  const { db } = useData();
  const [open, setOpen] = useState(false);
  const [theme, setTheme] = useTheme();
  const { pathname } = useLocation();
  useEffect(() => setOpen(false), [pathname]);

  const pendingAds = db.listings.filter((l) => l.status === 'pending').length;
  const openReports = db.reports.filter((r) => r.status === 'open').length;
  const waiting = pendingItems(db).length;
  const toVerify =db.dealers.filter((d) => !d.verified && d.status === 'active').length;
  const flaggedChats = db.chats.filter((c) => c.flagged).length;

  const nav = [
    { section: 'Overview' },
    { to: '/', icon: LayoutDashboard, label: 'Dashboard', end: true },
    { to: '/approvals', icon: ClipboardCheck, label: 'Approvals', count: waiting },
    { to: '/ai', icon: Sparkles, label: 'AI assistant' },
    { section: 'Marketplace' },
    { to: '/listings', icon: List, label: 'Listings', count: pendingAds },
    { to: '/reports', icon: Flag, label: 'Reports', count: openReports },
    { to: '/chats', icon: MessagesSquare, label: 'Chats', count: flaggedChats },
    { section: 'People' },
    { to: '/users', icon: Users, label: 'Users' },
    { to: '/dealers', icon: Store, label: 'Dealers', count: toVerify },
    { to: '/payments', icon: IndianRupee, label: 'Payments' },
    { to: '/reviews', icon: Star, label: 'Reviews' },
    { section: 'App' },
    { to: '/catalog', icon: FolderTree, label: 'Catalog' },
    { to: '/notifications', icon: Bell, label: 'Notifications' },
    { to: '/settings', icon: Settings, label: 'Settings' },
  ];

  const title = TITLES[pathname] ?? 'ZYN Admin';
  useEffect(() => {
    document.title = `${title} · ZYN Admin`;
  }, [title]);

  return (
    <div className="shell">
      <div className={`scrim ${open ? 'open' : ''}`} onClick={() => setOpen(false)} />
      <aside className={`sidebar ${open ? 'open' : ''}`}>
        <div className="logo">
          <Logo />
        </div>
        {nav.map((n, i) =>
          n.section ? (
            <div key={i} className="nav-section">{n.section}</div>
          ) : (
            <NavLink key={n.to} to={n.to} end={n.end} className="nav-link">
              <n.icon size={18} />
              {n.label}
              {n.count > 0 && <span className="count">{n.count}</span>}
            </NavLink>
          ),
        )}
        <div className="spacer" />
        <div className="row" style={{ padding: '12px 8px 0', borderTop: '1px solid rgba(255,255,255,.1)', marginTop: 12 }}>
          <Avatar name={session.name} />
          <div style={{ minWidth: 0 }}>
            <div className="bold">{session.name}</div>
            <div className="small" style={{ color: '#7fa3a6' }}>{session.email}</div>
          </div>
        </div>
      </aside>
      <div className="main">
        <header className="topbar">
          <button className="btn ghost icon menu-btn" onClick={() => setOpen(true)} aria-label="Open menu">
            <Menu size={20} />
          </button>
          <h1>{title}</h1>
          <div className="spacer" />
          <button
            className="btn ghost icon"
            onClick={() => setTheme(theme === 'dark' ? 'light' : 'dark')}
            aria-label="Toggle theme"
            title="Light / dark"
          >
            {theme === 'dark' ? <Sun size={18} /> : <Moon size={18} />}
          </button>
          <button className="btn sm" onClick={onSignOut}>
            <LogOut size={15} /> <span className="hide-sm">Sign out</span>
          </button>
        </header>
        <main className="content">
          <Outlet />
        </main>
      </div>
    </div>
  );
}
