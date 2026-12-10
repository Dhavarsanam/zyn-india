import { useState } from 'react';
import { DEMO_ADMIN, signIn } from '../api/DataContext';
import { Logo } from '../components/ui';

export default function Login({ onSignIn }) {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');

  const submit = (e) => {
    e.preventDefault();
    const s = signIn(email, password);
    if (s) onSignIn(s);
    else setError('Wrong email or password');
  };

  return (
    <div className="login">
      <form className="card" onSubmit={submit}>
        <Logo size={28} label="" />
        <div>
          <h2 style={{ fontSize: 20, fontWeight: 800 }}>ZYN Admin</h2>
          <p className="muted" style={{ margin: '4px 0 0' }}>Manage ads, users and the app.</p>
        </div>
        <div className="field">
          <label htmlFor="email">Email</label>
          <input id="email" className="input" type="email" value={email} onChange={(e) => setEmail(e.target.value)} autoFocus />
        </div>
        <div className="field">
          <label htmlFor="pw">Password</label>
          <input id="pw" className="input" type="password" value={password} onChange={(e) => setPassword(e.target.value)} />
        </div>
        {error && <div className="error">{error}</div>}
        <button className="btn primary" style={{ height: 44 }}>Sign in</button>
        <div className="hint">
          Demo login (no backend yet): <b>{DEMO_ADMIN.email}</b> / <b>{DEMO_ADMIN.password}</b>
        </div>
      </form>
    </div>
  );
}
