import { useEffect, useState } from 'react';
import { Check, FileText, Paperclip, Plus, RotateCcw, Trash2, X } from 'lucide-react';
import { useData } from '../api/DataContext';
import { ACCEPT, MAX_FILE_MB, getFile, saveFile } from '../api/files';
import { Badge, ConfirmButton, Modal } from '../components/ui';
import { formatDate } from '../utils/format';
import { DOC_TYPES, checkDocNumber, kycSummary } from '../utils/kyc';

/** Shows a stored photo or PDF. */
function FileViewer({ doc, onClose }) {
  const [url, setUrl] = useState(null);
  const [missing, setMissing] = useState(false);
  useEffect(() => {
    let objectUrl;
    getFile(doc.fileId).then((f) => {
      if (!f) return setMissing(true);
      objectUrl = URL.createObjectURL(f.blob);
      setUrl({ src: objectUrl, type: f.type });
    });
    return () => objectUrl && URL.revokeObjectURL(objectUrl);
  }, [doc.fileId]);
  return (
    <Modal title={`${DOC_TYPES[doc.type]?.label} · ${doc.number}`} onClose={onClose}>
      {missing && <div className="error">The file isn’t in this browser (it was added on another device or the browser data was cleared).</div>}
      {url?.type === 'application/pdf' && <iframe title="Document" src={url.src} style={{ width: '100%', height: '60vh', border: 0 }} />}
      {url && url.type !== 'application/pdf' && <img alt="Document" src={url.src} style={{ maxWidth: '100%', maxHeight: '60vh', objectFit: 'contain' }} />}
      <div className="row" style={{ justifyContent: 'flex-end' }}>
        {url && <a className="btn sm" href={url.src} target="_blank" rel="noreferrer">Open in new tab</a>}
        <button className="btn sm" onClick={onClose}>Close</button>
      </div>
    </Modal>
  );
}

function AddDocForm({ dealer, onDone }) {
  const { addKycDoc } = useData();
  const [type, setType] = useState('pan');
  const [number, setNumber] = useState('');
  const [nameOnDoc, setNameOnDoc] = useState(dealer.contactPerson || dealer.name);
  const [file, setFile] = useState(null);
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);
  const check = checkDocNumber(type, number, dealer);
  const taken = (dealer.kyc ?? []).some((d) => d.type === type && d.status !== 'rejected');

  const submit = async (e) => {
    e.preventDefault();
    setError('');
    if (check.error) return setError(check.error);
    setBusy(true);
    try {
      const fileId = file ? await saveFile(file) : null;
      addKycDoc(dealer.id, { type, number: check.number, nameOnDoc: nameOnDoc.trim(), fileId, fileName: file?.name ?? '' });
      onDone();
    } catch (err) {
      setError(err.message);
    } finally {
      setBusy(false);
    }
  };

  return (
    <form className="card stack" style={{ padding: 12, gap: 10 }} onSubmit={submit}>
      <div className="form-grid">
        <div className="field">
          <label htmlFor="kt">Document</label>
          <select id="kt" className="select" value={type} onChange={(e) => (setType(e.target.value), setNumber(''), setError(''))}>
            {Object.entries(DOC_TYPES).map(([k, t]) => <option key={k} value={k}>{t.label}</option>)}
          </select>
        </div>
        <div className="field">
          <label htmlFor="kn">Number</label>
          <input
            id="kn"
            className="input"
            autoComplete="off"
            placeholder={DOC_TYPES[type].placeholder}
            value={number}
            onChange={(e) => setNumber(e.target.value)}
          />
        </div>
        <div className="field">
          <label htmlFor="kname">Name on document</label>
          <input id="kname" className="input" value={nameOnDoc} onChange={(e) => setNameOnDoc(e.target.value)} />
        </div>
      </div>
      {number && check.error && <div className="error small">{check.error}</div>}
      {number && !check.error && check.note && (
        <div className={check.warn ? 'error small' : 'muted small'}>{check.warn ? '⚠️ ' : '✓ '}{check.note}</div>
      )}
      {taken && <div className="muted small">They already have a {DOC_TYPES[type].label} on file; this adds another one.</div>}
      <div className="field">
        <label htmlFor="kf">Photo or PDF (max {MAX_FILE_MB} MB)</label>
        <input id="kf" type="file" accept={ACCEPT} onChange={(e) => setFile(e.target.files?.[0] ?? null)} />
      </div>
      {error && <div className="error">{error}</div>}
      <div className="row">
        <button className="btn sm primary" disabled={busy || !number.trim()}>{busy ? 'Saving…' : 'Add document'}</button>
        <button type="button" className="btn sm" onClick={onDone}>Cancel</button>
      </div>
      {type === 'aadhaar' && (
        <p className="muted small" style={{ margin: 0 }}>
          The full Aadhaar number is checked and then thrown away; only XXXX XXXX + last 4 digits are kept. Ask for a masked Aadhaar copy for the photo.
        </p>
      )}
    </form>
  );
}

function RejectButton({ onReject }) {
  const [open, setOpen] = useState(false);
  const [reason, setReason] = useState('');
  return (
    <>
      <button className="btn sm danger" onClick={() => setOpen(true)}><X size={14} /> Reject</button>
      {open && (
        <Modal title="Reject this document?" onClose={() => setOpen(false)}>
          <div className="field">
            <label htmlFor="rr">Reason (shown to the team)</label>
            <select id="rr" className="select" value={reason} onChange={(e) => setReason(e.target.value)}>
              <option value="">Choose</option>
              <option>Photo is blurred or cut off</option>
              <option>Name doesn’t match the business</option>
              <option>Number doesn’t match the document</option>
              <option>Document expired</option>
              <option>Looks edited or fake</option>
            </select>
          </div>
          <div className="row" style={{ justifyContent: 'flex-end' }}>
            <button className="btn" onClick={() => setOpen(false)}>Cancel</button>
            <button className="btn danger primary" disabled={!reason} onClick={() => (onReject(reason), setOpen(false))}>Reject</button>
          </div>
        </Modal>
      )}
    </>
  );
}

/** KYC checklist and documents for one dealer. */
export default function DealerKyc({ dealer }) {
  const { setKycStatus, removeKycDoc } = useData();
  const [adding, setAdding] = useState(false);
  const [viewing, setViewing] = useState(null);
  const k = kycSummary(dealer);

  return (
    <div className="stack" style={{ gap: 10 }}>
      <div className="row">
        <div className="section-title">ID proof & KYC</div>
        <Badge kind={k.complete ? 'active' : 'pending'}>{k.complete ? 'KYC complete' : `KYC ${k.done}/${k.total}`}</Badge>
        <div className="spacer" />
        {!adding && <button className="btn sm" onClick={() => setAdding(true)}><Plus size={14} /> Add document</button>}
      </div>
      <ul className="small" style={{ listStyle: 'none', margin: 0, padding: 0 }}>
        {k.met.map((m) => (
          <li key={m.group}>{m.ok ? '✅' : '⬜'} {m.label}</li>
        ))}
      </ul>
      {adding && <AddDocForm dealer={dealer} onDone={() => setAdding(false)} />}
      {k.docs.length === 0 && !adding && <div className="muted small">No documents yet.</div>}
      {k.docs.map((d) => (
        <div key={d.id} className="card" style={{ padding: 10 }}>
          <div className="row-wrap" style={{ gap: 6 }}>
            <FileText size={16} />
            <b>{DOC_TYPES[d.type]?.label ?? d.type}</b>
            <Badge kind={d.status === 'verified' ? 'active' : d.status === 'rejected' ? 'rejected' : 'pending'}>{d.status}</Badge>
            <div className="spacer" />
            <span className="small" style={{ fontFamily: 'ui-monospace, monospace' }}>{d.number}</span>
          </div>
          <div className="muted small" style={{ margin: '4px 0 8px' }}>
            {d.nameOnDoc && <>Name: {d.nameOnDoc} · </>}added {formatDate(d.addedAt)}
            {d.checkedAt && <> · checked {formatDate(d.checkedAt)}</>}
            {d.reason && <> · <span className="error">{d.reason}</span></>}
          </div>
          <div className="row-wrap">
            {d.fileId ? (
              <button className="btn sm" onClick={() => setViewing(d)}><Paperclip size={14} /> View {d.fileName ? `“${d.fileName}”` : 'file'}</button>
            ) : (
              <span className="muted small">No file attached</span>
            )}
            <div className="spacer" />
            {d.status !== 'verified' && (
              <button className="btn sm primary" onClick={() => setKycStatus(dealer.id, d.id, 'verified')}><Check size={14} /> Verify</button>
            )}
            {d.status !== 'rejected' && <RejectButton onReject={(reason) => setKycStatus(dealer.id, d.id, 'rejected', reason)} />}
            {d.status !== 'pending' && (
              <button className="btn sm ghost" title="Back to pending" onClick={() => setKycStatus(dealer.id, d.id, 'pending')}><RotateCcw size={14} /></button>
            )}
            <ConfirmButton className="btn sm ghost icon" title="Remove document" message={`Remove this ${DOC_TYPES[d.type]?.label}? Its file is deleted too.`} onConfirm={() => removeKycDoc(dealer.id, d.id)} confirmLabel="Remove">
              <Trash2 size={14} />
            </ConfirmButton>
          </div>
        </div>
      ))}
      {viewing && <FileViewer doc={viewing} onClose={() => setViewing(null)} />}
    </div>
  );
}
