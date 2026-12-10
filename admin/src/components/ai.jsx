import { useCallback, useState } from 'react';
import { Loader2, Sparkles } from 'lucide-react';
import { callAi } from '../api/ai';

/** Runs one AI task and keeps its loading / error / result state. */
export function useAi(task) {
  const [state, setState] = useState({ loading: false, error: '', data: null });
  const run = useCallback(
    async (payload) => {
      setState({ loading: true, error: '', data: null });
      try {
        const data = await callAi(task, payload);
        setState({ loading: false, error: '', data });
        return data;
      } catch (e) {
        setState({ loading: false, error: e.message, data: null });
        return null;
      }
    },
    [task],
  );
  const clear = useCallback(() => setState({ loading: false, error: '', data: null }), []);
  return { ...state, run, clear };
}

export function AiButton({ loading, onClick, children = 'Ask AI', className = 'btn sm ai' }) {
  return (
    <button type="button" className={className} onClick={onClick} disabled={loading}>
      {loading ? <Loader2 size={15} className="spin" /> : <Sparkles size={15} />} {loading ? 'Thinking…' : children}
    </button>
  );
}

/** Card that shows an AI answer, its error, or nothing. */
export function AiCard({ title = 'ZYN AI', loading, error, demo, children }) {
  if (!loading && !error && !children) return null;
  return (
    <div className="ai-card">
      <div className="row ai-card-head">
        <Sparkles size={15} /> <b>{title}</b>
        {demo && !loading && <DemoBadge />}
      </div>
      {loading && <div className="muted small">Reading the data…</div>}
      {error && <div className="error">{error}</div>}
      {!loading && !error && children}
      {!loading && !error && children && (
        <div className="muted small ai-note">
          {demo ? 'Demo answer from simple rules, not Claude — add an API key for real AI.' : 'AI suggestion — check before acting.'}
        </div>
      )}
    </div>
  );
}

export const DemoBadge = () => (
  <span className="badge b-test" title="No API key: this is a sample answer made by simple rules, not by Claude">
    Demo answer
  </span>
);

const TONE = { low: 'active', medium: 'pending', high: 'rejected' };
export const RiskBadge = ({ risk }) => <span className={`badge b-${TONE[risk] ?? 'neutral'}`}>{risk} risk</span>;
