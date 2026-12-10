import { useEffect, useRef, useState } from 'react';
import { Send, Sparkles, Trash2 } from 'lucide-react';
import { useData } from '../api/DataContext';
import { aiStatus, callAi, snapshot } from '../api/ai';
import { DemoBadge } from '../components/ai';

const SUGGESTIONS = [
  'Which pending ads should I review first, and why?',
  'Chennai la evlo live car ads irukku? Average price enna?',
  'Which dealers are not verified yet and what do they sell?',
  'Summarise the open reports and suggest what to do with each.',
  'இந்த வாரம் எத்தனை புதிய ads வந்தது?',
  'Which ads have the most views but no chats?',
];

const KEY = 'zyn_admin_ai_chat';
function loadChat() {
  try {
    return JSON.parse(sessionStorage.getItem(KEY)) || [];
  } catch {
    return [];
  }
}

export default function Assistant() {
  const { db } = useData();
  const [msgs, setMsgs] = useState(loadChat);
  const [text, setText] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [status, setStatus] = useState(null);
  const end = useRef(null);

  useEffect(() => {
    aiStatus().then(setStatus);
  }, []);
  useEffect(() => {
    try {
      sessionStorage.setItem(KEY, JSON.stringify(msgs));
    } catch {
      /* ignore */
    }
    end.current?.scrollIntoView({ behavior: 'smooth' });
  }, [msgs, busy]);

  const ask = async (q) => {
    const question = q.trim();
    if (!question || busy) return;
    setText('');
    setError('');
    setMsgs((m) => [...m, { role: 'user', content: question }]);
    setBusy(true);
    try {
      const history = msgs.map(({ role, content }) => ({ role, content }));
      const { answer, _demo } = await callAi('ask', { question, history, snapshot: snapshot(db) });
      setMsgs((m) => [...m, { role: 'assistant', content: answer, demo: !!_demo }]);
    } catch (e) {
      setError(e.message);
      // Drop the unanswered question so history stays user/assistant pairs.
      setMsgs((m) => m.slice(0, -1));
      setText(question);
    } finally {
      setBusy(false);
    }
  };

  return (
    <>
      {status && !status.configured && (
        <div className="ai-card">
          <b>Demo mode — no API key yet</b>
          <div className="small">
            Every AI button works with <b>demo answers</b> made by simple rules from your data, so you can see how it behaves. For real Claude answers, put <code>ANTHROPIC_API_KEY=…</code> in <code>admin/.env</code> and restart <code>npm run dev</code>. The key stays on the server.
          </div>
        </div>
      )}
      <div className="card ai-chat">
        <div className="card-head">
          <Sparkles size={18} color="#7c5cff" />
          <h2>ZYN AI assistant</h2>
          <span className="muted small hide-sm">Ask about ads, users, dealers and reports — English, தமிழ் or Tanglish</span>
          <div className="spacer" />
          {msgs.length > 0 && (
            <button className="btn sm ghost" onClick={() => setMsgs([])} title="Clear chat">
              <Trash2 size={15} /> Clear
            </button>
          )}
        </div>
        <div className="ai-msgs">
          {msgs.length === 0 && (
            <div className="stack" style={{ margin: 'auto', maxWidth: 560, textAlign: 'center' }}>
              <Sparkles size={32} color="#7c5cff" style={{ margin: '0 auto' }} />
              <div className="muted">The assistant reads the current admin data (no phone numbers, emails or ID numbers) and answers in your language.</div>
              <div className="ai-chips" style={{ justifyContent: 'center' }}>
                {SUGGESTIONS.map((s) => (
                  <button key={s} className="chip" onClick={() => ask(s)}>{s}</button>
                ))}
              </div>
            </div>
          )}
          {msgs.map((m, i) => (
            <div key={i} className={`ai-msg ${m.role}`}>
              {m.demo && <div style={{ marginBottom: 4 }}><DemoBadge /></div>}
              {m.content}
            </div>
          ))}
          {busy && <div className="ai-msg assistant muted">Thinking…</div>}
          {error && <div className="error">{error}</div>}
          <div ref={end} />
        </div>
        <form
          className="ai-input"
          onSubmit={(e) => {
            e.preventDefault();
            ask(text);
          }}
        >
          <textarea
            className="input"
            rows={2}
            value={text}
            placeholder="Ask anything about your ZYN data…"
            onChange={(e) => setText(e.target.value)}
            onKeyDown={(e) => {
              if (e.key === 'Enter' && !e.shiftKey) {
                e.preventDefault();
                ask(text);
              }
            }}
          />
          <button className="btn ai primary" disabled={busy || !text.trim()} aria-label="Send">
            <Send size={16} />
          </button>
        </form>
      </div>
    </>
  );
}
