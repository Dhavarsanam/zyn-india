import { useMemo, useState } from 'react';
import { Bell, Send } from 'lucide-react';
import { AUDIENCES, audienceOf, useData } from '../api/DataContext';
import { AiButton, AiCard, useAi } from '../components/ai';
import { Empty } from '../components/ui';
import { formatDateTime } from '../utils/format';

const EMPTY = { title: '', body: '', audience: 'All users', category: '' };

export default function Notifications() {
  const { db, sendBroadcast } = useData();
  const [form, setForm] = useState(EMPTY);
  const audiences = useMemo(() => [...AUDIENCES, ...new Set([...db.users, ...db.dealers].map((u) => u.city))], [db.users, db.dealers]);
  const reach = audienceOf(db, form.audience).length;
  const [brief, setBrief] = useState('');
  const ai = useAi('write-notification');
  const draft = ai.data;
  const write = () =>
    ai.run({ brief, audience: form.audience, category: form.category ? db.catalog[form.category]?.plural : '' });
  const use = (lang) => setForm({ ...form, title: draft[`title_${lang}`].slice(0, 60), body: draft[`body_${lang}`].slice(0, 200) });

  const submit = (e) => {
    e.preventDefault();
    sendBroadcast(form);
    setForm(EMPTY);
  };

  return (
    <div className="grid grid-3-1" style={{ alignItems: 'start' }}>
      <div className="card">
        <div className="card-head"><h2>Sent</h2></div>
        {db.broadcasts.length === 0 ? (
          <Empty>No notifications sent yet</Empty>
        ) : (
          <ul className="feed">
            {db.broadcasts.map((b) => (
              <li key={b.id}>
                <Bell size={16} style={{ marginTop: 3, flex: 'none' }} />
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div className="bold">{b.title}</div>
                  <div>{b.body}</div>
                  <div className="muted small">
                    {b.audience} · {b.category ? `${db.catalog[b.category]?.plural} · ` : ''}reached {b.reach} users · {formatDateTime(b.sentAt)}
                  </div>
                </div>
              </li>
            ))}
          </ul>
        )}
      </div>

      <form className="card" onSubmit={submit}>
        <div className="card-head"><h2>New notification</h2></div>
        <div className="card-body stack">
          <div className="field">
            <label htmlFor="nbrief">Write with AI (English + தமிழ்)</label>
            <div className="row">
              <input
                id="nbrief"
                className="input"
                style={{ flex: 1 }}
                value={brief}
                placeholder="e.g. Diwali offer: self-drive cars for rent in Chennai"
                onChange={(e) => setBrief(e.target.value)}
                onKeyDown={(e) => e.key === 'Enter' && (e.preventDefault(), brief.trim() && write())}
              />
              <AiButton loading={ai.loading} onClick={(e) => (e.preventDefault(), brief.trim() && write())}>Write</AiButton>
            </div>
          </div>
          <AiCard title="AI drafts" loading={ai.loading} error={ai.error} demo={ai.data?._demo}>
            {draft &&
              [
                ['en', 'English'],
                ['ta', 'தமிழ்'],
              ].map(([lang, label]) => (
                <div key={lang} className="row" style={{ alignItems: 'flex-start' }}>
                  <div style={{ flex: 1 }}>
                    <div className="muted small bold">{label}</div>
                    <div className="bold">{draft[`title_${lang}`]}</div>
                    <div className="small">{draft[`body_${lang}`]}</div>
                  </div>
                  <button type="button" className="btn sm" onClick={() => use(lang)}>Use</button>
                </div>
              ))}
          </AiCard>
          <div className="field">
            <label htmlFor="nt">Title</label>
            <input id="nt" className="input" maxLength={60} value={form.title} onChange={(e) => setForm({ ...form, title: e.target.value })} required />
          </div>
          <div className="field">
            <label htmlFor="nb">Message</label>
            <textarea id="nb" className="input" rows={4} maxLength={200} value={form.body} onChange={(e) => setForm({ ...form, body: e.target.value })} required />
          </div>
          <div className="field">
            <label htmlFor="na">Send to</label>
            <select id="na" className="select" value={form.audience} onChange={(e) => setForm({ ...form, audience: e.target.value })}>
              {audiences.map((a) => <option key={a}>{a}</option>)}
            </select>
          </div>
          <div className="muted small" style={{ marginTop: -8 }}>
            Subscribers / Free users are app users; Dealers are business accounts. A city sends to both.
          </div>
          <div className="field">
            <label htmlFor="nc">Opens category (optional)</label>
            <select id="nc" className="select" value={form.category} onChange={(e) => setForm({ ...form, category: e.target.value })}>
              <option value="">None</option>
              {Object.entries(db.catalog).map(([t, c]) => <option key={t} value={t}>{c.plural}</option>)}
            </select>
          </div>
          {(form.title || form.body) && (
            <div className="card" style={{ padding: 12, background: 'var(--bg)' }}>
              <div className="muted small bold">Preview</div>
              <div className="bold">{form.title}</div>
              <div className="small">{form.body}</div>
            </div>
          )}
          <button className="btn primary"><Send size={15} /> Send to {reach} users</button>
          <p className="muted small" style={{ margin: 0 }}>
            The app shows notifications from its own events today. Push to phones needs a backend (e.g. Firebase Cloud Messaging).
          </p>
        </div>
      </form>
    </div>
  );
}
