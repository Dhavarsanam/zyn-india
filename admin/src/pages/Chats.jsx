import { useState } from 'react';
import { Flag } from 'lucide-react';
import { useData } from '../api/DataContext';
import { chatPayload } from '../api/ai';
import { AiButton, AiCard, RiskBadge, useAi } from '../components/ai';
import { Badge, Drawer, Empty, SearchInput, Tabs } from '../components/ui';
import { formatDateTime, timeAgo } from '../utils/format';

/** AI reads the whole chat for scam signs the word list can miss. */
function ChatScan({ chat }) {
  const { toggleChatFlag } = useData();
  const ai = useAi('chat-scan');
  const r = ai.data;
  return (
    <>
      <div>
        <AiButton loading={ai.loading} onClick={() => ai.run(chatPayload(chat))}>AI scam check</AiButton>
      </div>
      <AiCard title="AI scam check" loading={ai.loading} error={ai.error} demo={ai.data?._demo}>
        {r && (
          <>
            <RiskBadge risk={r.risk} />
            {r.signals.length > 0 && (
              <ul className="small">
                {r.signals.map((s) => <li key={s}>{s}</li>)}
              </ul>
            )}
            <div className="small">{r.advice}</div>
            {r.risk !== 'low' && !chat.flagged && (
              <div>
                <button className="btn sm danger" onClick={() => toggleChatFlag(chat.id)}><Flag size={14} /> Flag chat</button>
              </div>
            )}
          </>
        )}
      </AiCard>
    </>
  );
}

// Words that often mean a scam in marketplace chats.
const RISKY = /advance|upi|otp|gift card|send money|pay first|courier charge/i;

export default function Chats() {
  const { db, toggleChatFlag } = useData();
  const [tab, setTab] = useState('all');
  const [q, setQ] = useState('');
  const [openId, setOpenId] = useState(null);

  const risky = (c) => c.messages.some((m) => RISKY.test(m.text));
  const hasOffer = (c) => c.messages.some((m) => m.text.startsWith('💰'));

  const rows = db.chats.filter((c) => {
    const ok = tab === 'all' || (tab === 'flagged' && c.flagged) || (tab === 'risky' && risky(c)) || (tab === 'offers' && hasOffer(c));
    const n = q.trim().toLowerCase();
    return ok && (!n || `${c.listingTitle} ${c.buyer} ${c.sellerName}`.toLowerCase().includes(n));
  });
  const open = db.chats.find((c) => c.id === openId);

  return (
    <>
      <p className="muted" style={{ margin: 0 }}>
        Buyer ↔ seller chats, including offers (💰). Messages with words like “advance” or “UPI” are marked risky.
      </p>
      <div className="card">
        <Tabs
          value={tab}
          onChange={setTab}
          tabs={[
            { value: 'all', label: 'All', count: db.chats.length },
            { value: 'flagged', label: 'Flagged', count: db.chats.filter((c) => c.flagged).length },
            { value: 'risky', label: 'Risky words', count: db.chats.filter(risky).length },
            { value: 'offers', label: 'With offers', count: db.chats.filter(hasOffer).length },
          ]}
        />
        <div className="card-body" style={{ paddingBottom: 14 }}>
          <SearchInput value={q} onChange={setQ} placeholder="Search ad, buyer, seller" />
        </div>
        <div className="table-wrap">
          <table className="t">
            <thead>
              <tr>
                <th>Ad</th>
                <th>Buyer → Seller</th>
                <th className="hide-sm">Last message</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {rows.map((c) => {
                const last = c.messages[c.messages.length - 1];
                return (
                  <tr key={c.id} className="click" onClick={() => setOpenId(c.id)}>
                    <td>
                      <b>{c.listingTitle}</b>
                      <div className="muted small">{c.listingId}</div>
                    </td>
                    <td>{c.buyer} → {c.sellerName}</td>
                    <td className="hide-sm" style={{ maxWidth: 320 }}>
                      <div style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{last?.text}</div>
                      <div className="muted small">{last && timeAgo(last.time)}</div>
                    </td>
                    <td>
                      <div className="row-wrap">
                        {c.flagged && <Badge kind="flagged">Flagged</Badge>}
                        {risky(c) && <Badge kind="pending">Risky</Badge>}
                      </div>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
          {rows.length === 0 && <Empty>No chats</Empty>}
        </div>
      </div>
      {open && (
        <Drawer
          title={open.listingTitle}
          onClose={() => setOpenId(null)}
          footer={
            <button className={`btn sm ${open.flagged ? '' : 'danger'}`} onClick={() => toggleChatFlag(open.id)}>
              <Flag size={14} /> {open.flagged ? 'Remove flag' : 'Flag chat'}
            </button>
          }
        >
          <div className="muted small">{open.buyer} (buyer) ↔ {open.sellerName} (seller)</div>
          <ChatScan key={open.id} chat={open} />
          <div className="bubbles">
            {open.messages.map((m, i) => (
              <div key={i} className={`bubble ${m.from}`} style={RISKY.test(m.text) ? { outline: '2px solid var(--danger)' } : undefined}>
                {m.text}
                <time>{m.from === 'buyer' ? open.buyer : open.sellerName} · {formatDateTime(m.time)}</time>
              </div>
            ))}
          </div>
        </Drawer>
      )}
    </>
  );
}
