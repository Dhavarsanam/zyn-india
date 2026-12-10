import { StrictMode, useState } from 'react';
import { createRoot } from 'react-dom/client';
import { HashRouter, Navigate, Route, Routes } from 'react-router-dom';
import { DataProvider, getSession, signOut } from './api/DataContext';
import Layout from './components/Layout';
import { Toasts } from './components/ui';
import Login from './pages/Login';
import Dashboard from './pages/Dashboard';
import Listings from './pages/Listings';
import Reports from './pages/Reports';
import UsersPage from './pages/Users';
import Dealers from './pages/Dealers';
import Assistant from './pages/Assistant';
import Approvals from './pages/Approvals';
import Payments from './pages/Payments';
import Reviews from './pages/Reviews';
import Chats from './pages/Chats';
import Catalog from './pages/Catalog';
import Notifications from './pages/Notifications';
import SettingsPage from './pages/Settings';
import './styles.css';

function App() {
  const [session, setSession] = useState(getSession);

  if (!session) return <Login onSignIn={setSession} />;

  return (
    <HashRouter>
      <Routes>
        <Route element={<Layout session={session} onSignOut={() => (signOut(), setSession(null))} />}>
          <Route index element={<Dashboard />} />
          <Route path="listings" element={<Listings />} />
          <Route path="reports" element={<Reports />} />
          <Route path="users" element={<UsersPage />} />
          <Route path="dealers" element={<Dealers />} />
          <Route path="ai" element={<Assistant />} />
          <Route path="approvals" element={<Approvals />} />
          <Route path="payments" element={<Payments />} />
          <Route path="reviews" element={<Reviews />} />
          <Route path="chats" element={<Chats />} />
          <Route path="catalog" element={<Catalog />} />
          <Route path="notifications" element={<Notifications />} />
          <Route path="settings" element={<SettingsPage />} />
          <Route path="*" element={<Navigate to="/" replace />} />
        </Route>
      </Routes>
    </HashRouter>
  );
}

createRoot(document.getElementById('root')).render(
  <StrictMode>
    <DataProvider>
      <App />
      <Toasts />
    </DataProvider>
  </StrictMode>,
);
