import { useEffect, useRef, useState } from 'react';
import { Ban, EyeOff, X } from 'lucide-react';
import { useData } from '../api/DataContext';
import { reportPayload } from '../api/ai';
import { AiButton, AiCard, useAi } from '../components/ai';
import { Badge, ConfirmButton, Empty, ListingCell, Modal, Tabs } from '../components/ui';
import { timeAgo } from '../utils/format';
import ListingDrawer from './ListingDrawer';

const ACTION_LABEL = { dismiss: 'Dismiss report', remove: 'Remove ad', block: 'Block seller' };

/** AI reads the report, the ad, other reports and chats, and suggests what to do. */
function ReportAi({ report, onClose }) {
  const { db, resolveReport, toast } = useData();
  const ai = useAi('report-advice');
  const started = useRef(false);
  useEffect(() => {
    // Once per open (StrictMode runs effects twice in dev).
    if (started.current) return;
    started.current = true;
    ai.run(reportPayload(db, report));
  }, [ai, db, report]);
  const a = ai.data;
  return (
    <Modal title={`AI suggestion · ${report.reason}`} onClose={onClose}>
      <AiCard loading={ai.loading} error={ai.error} demo={ai.data?._demo}>
        {a && (
          <>
            <div className="row-wrap">
              <Badge kind={a.action === 'dismiss' ? 'dismissed' : 'rejected'}>{ACTION_LABEL[a.action]}</Badge>
              <span className="muted small">{a.confidence} confidence</span>
            </div>
            <div>{a.reason}</div>
            {a.message_to_seller && (
              <div className="small">
                <b>Message to seller:</b> {a.message_to_seller}{' '}
                <button className="btn sm ghost" onClick={() => (navigator.clipboard?.writeText(a.message_to_seller), toast('Message copied'))}>Copy</button>
              </div>
            )}
          </>
        )}
      </AiCard>
      <div className="row" style={{ justifyContent: 'flex-end' }}>
        <button className="btn" onClick={onClose}>Close</button>
        {ai.error && <AiButton loading={ai.loading} onClick={() => ai.run(reportPayload(db, report))}>Try again</AiButton>}
        {a && (
          <button
            className={`btn primary ${a.action === 'dismiss' ? '' : 'danger'}`}
            onClick={() => {
              resolveReport(report.id, a.action);
              onClose();
            }}
          >
            {ACTION_LABEL[a.action]}
          </button>
        )}
      </div>
    </Modal>
  );
}

export default function Reports() {
  const { db, listingById, resolveReport } = useData();
  const [tab, setTab] = useState('open');
  const [openAd, setOpenAd] = useState(null);
  const [aiReport, setAiReport] = useState(null);

  const rows = db.reports
    .filter((r) => (tab === 'open' ? r.status === 'open' : r.status !== 'open'))
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt));

  // Same ad reported by several people moves to the top of the queue.
  const timesReported = (id) => db.reports.filter((r) => r.listingId === id).length;

  return (
    <>
      <p className="muted" style={{ margin: 0 }}>
        In the app, “Report this ad” hides the ad for that user. Here you decide what happens for everyone.
      </p>
      <div className="card">
        <Tabs
          value={tab}
          onChange={setTab}
          tabs={[
            { value: 'open', label: 'Open', count: db.reports.filter((r) => r.status === 'open').length },
            { value: 'closed', label: 'Closed', count: db.reports.filter((r) => r.status !== 'open').length },
          ]}
        />
        <div className="table-wrap">
          <table className="t">
            <thead>
              <tr>
                <th>Reported ad</th>
                <th>Reason</th>
                <th className="hide-sm">Reported by</th>
                <th>Status</th>
                <th>{tab === 'open' ? 'Action' : ''}</th>
              </tr>
            </thead>
            <tbody>
              {rows.map((r) => {
                const l = listingById[r.listingId];
                const n = timesReported(r.listingId);
                return (
                  <tr key={r.id}>
                    <td>
                      <ListingCell listing={l} onClick={() => l && setOpenAd(l.id)} />
                    </td>
                    <td>
                      <b>{r.reason}</b>
                      {n > 1 && <span className="badge b-flagged" style={{ marginLeft: 6 }}>{n}× reported</span>}
                      {r.note && <div className="muted small" style={{ maxWidth: 280 }}>“{r.note}”</div>}
                    </td>
                    <td className="hide-sm">
                      {r.reporter}
                      <div className="muted small">{timeAgo(r.createdAt)}</div>
                    </td>
                    <td><Badge kind={r.status} /></td>
                    <td>
                      {r.status === 'open' && (
                        <div className="row-wrap">
                          <AiButton onClick={() => setAiReport(r)}>AI suggest</AiButton>
                          <button className="btn sm" onClick={() => resolveReport(r.id, 'dismiss')} title="Ad is fine">
                            <X size={14} /> Dismiss
                          </button>
                          <button className="btn sm danger" onClick={() => resolveReport(r.id, 'remove')} title="Hide this ad">
                            <EyeOff size={14} /> Remove ad
                          </button>
                          {l && (
                            <ConfirmButton
                              message={`Block ${l.sellerName}? All of their ads will be hidden from the app.`}
                              onConfirm={() => resolveReport(r.id, 'block')}
                              confirmLabel="Block seller"
                            >
                              <Ban size={14} /> Block seller
                            </ConfirmButton>
                          )}
                        </div>
                      )}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
          {rows.length === 0 && <Empty>{tab === 'open' ? 'No open reports — all clear' : 'No closed reports yet'}</Empty>}
        </div>
      </div>
      {openAd && <ListingDrawer id={openAd} onClose={() => setOpenAd(null)} />}
      {aiReport && <ReportAi key={aiReport.id} report={aiReport} onClose={() => setAiReport(null)} />}
    </>
  );
}
