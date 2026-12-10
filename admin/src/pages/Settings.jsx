import { useState } from 'react';
import { RotateCcw, Save } from 'lucide-react';
import { useData } from '../api/DataContext';
import { Badge, ConfirmButton, Switch } from '../components/ui';
import { DEFAULT_PRICING } from '../utils/dealerPayments';
import { DEFAULT_USER_PRICING, isSubscribed } from '../utils/userPayments';

const FEATURES = [
  ['rent', 'Rent', 'Cars and bikes per day or month, land per month or year'],
  ['emi', 'EMI calculator', 'Car tools and land loan EMI on the detail page'],
  ['titleSuggest', 'Ad title suggestions', 'The ✨ Suggest button in Sell'],
  ['dealerSearch', 'Dealer search', 'Search matches dealer names and opens their ads'],
  ['maps', 'Maps', 'Approximate area map and Map view in results'],
  ['nearMe', 'Near me (GPS)', '“Cars near you” and distance sort'],
  ['tamil', 'Tamil language', 'தமிழ் option in onboarding, Account and Settings'],
];

export default function SettingsPage() {
  const { db, saveSettings, resetData } = useData();
  const [s, setS] = useState(db.settings);
  const set = (k, v) => setS({ ...s, [k]: v });
  const setFeature = (k, v) => setS({ ...s, features: { ...s.features, [k]: v } });
  const setSub = (k, v) => setS({ ...s, subscription: { ...s.subscription, [k]: v } });
  const pricing = { ...DEFAULT_PRICING, ...s.dealerPricing };
  const setPricing = (k, v) => setS({ ...s, dealerPricing: { ...pricing, [k]: v } });
  // Older saved settings have no approvals block.
  const approvals = { adEdits: true, verifiedDealerAdEdits: false, profileChanges: true, dealerChanges: true, ...s.approvals };
  const setApproval = (k, v) => setS({ ...s, approvals: { ...approvals, [k]: v } });
  const subscribers = db.users.filter((u) => isSubscribed(u)).length;
  const up = {
    ...DEFAULT_USER_PRICING,
    ...s.userPricing,
    freeAds: { ...DEFAULT_USER_PRICING.freeAds, ...s.userPricing?.freeAds },
    postPrice: { ...DEFAULT_USER_PRICING.postPrice, ...s.userPricing?.postPrice },
    plans: s.userPricing?.plans ?? DEFAULT_USER_PRICING.plans,
  };
  const setUp = (k, v) => setS({ ...s, userPricing: { ...up, [k]: v } });
  const dirty = JSON.stringify(s) !== JSON.stringify(db.settings);

  return (
    <>
      <div className="grid grid-2" style={{ alignItems: 'start' }}>
        <div className="card">
          <div className="card-head"><h2>General</h2></div>
          <div className="card-body form-grid">
            <div className="field">
              <label>App name</label>
              <input className="input" value={s.appName} onChange={(e) => set('appName', e.target.value)} />
            </div>
            <div className="field">
              <label>Support email</label>
              <input className="input" type="email" value={s.supportEmail} onChange={(e) => set('supportEmail', e.target.value)} />
            </div>
            <div className="field">
              <label>Support phone</label>
              <input className="input" value={s.supportPhone} onChange={(e) => set('supportPhone', e.target.value)} />
            </div>
            <div className="field">
              <label>Default language</label>
              <select className="select" value={s.defaultLanguage} onChange={(e) => set('defaultLanguage', e.target.value)}>
                <option value="en">English</option>
                <option value="ta">தமிழ் (Tamil)</option>
              </select>
            </div>
            <div className="field">
              <label>Default theme</label>
              <select className="select" value={s.defaultTheme} onChange={(e) => set('defaultTheme', e.target.value)}>
                <option value="light">Light</option>
                <option value="dark">Dark</option>
                <option value="system">System</option>
              </select>
            </div>
          </div>
        </div>

        <div className="card">
          <div className="card-head"><h2>Ads & moderation</h2></div>
          <div className="card-body stack">
            <div className="row">
              <div style={{ flex: 1 }}>
                <b>Auto-approve new ads</b>
                <div className="muted small">Off = new ads wait in Listings › Pending</div>
              </div>
              <Switch checked={s.autoApproveAds} onChange={(v) => set('autoApproveAds', v)} label="Auto-approve" />
            </div>
            <div className="section-title" style={{ marginTop: 4 }}>Needs approval (when the app sends requests)</div>
            {[
              ['adEdits', 'Ad edits', 'Price, title, description, photos, deposit'],
              ['verifiedDealerAdEdits', 'Ad edits by verified dealers', 'Off = their edits go live straight away'],
              ['profileChanges', 'User profile changes', 'Name, email and mobile number (the login)'],
              ['dealerChanges', 'Dealer profile changes', 'Business name, GSTIN, address, phone'],
            ].map(([k, label, hint]) => (
              <div key={k} className="row">
                <div style={{ flex: 1 }}>
                  <b>{label}</b>
                  <div className="muted small">{hint}</div>
                </div>
                <Switch checked={approvals[k]} onChange={(v) => setApproval(k, v)} label={label} />
              </div>
            ))}
            <p className="muted small" style={{ margin: 0 }}>
              New ads follow “Auto-approve new ads” above; KYC documents always need a check. These switches take effect once the app sends its changes through a backend.
            </p>
            <div className="row">
              <div style={{ flex: 1 }}>
                <b>Remove phone numbers when approving</b>
                <div className="muted small">Numbers in the title or description become “[number removed]”, so only subscribers see sellers’ numbers</div>
              </div>
              <Switch checked={s.autoStripPhones ?? true} onChange={(v) => set('autoStripPhones', v)} label="Remove phone numbers" />
            </div>
            <div className="form-grid">
              {[
                ['maxPhotos', 'Max photos per ad'],
                ['maxCompare', 'Max ads to compare'],
                ['adExpiryDays', 'Ad expires after (days)'],
              ].map(([k, label]) => (
                <div key={k} className="field">
                  <label>{label}</label>
                  <input className="input" type="number" min={1} value={s[k]} onChange={(e) => set(k, Number(e.target.value))} />
                </div>
              ))}
            </div>
          </div>
        </div>
      </div>

      <div className="card">
        <div className="card-head">
          <h2>Dealer pricing</h2>
          {!pricing.confirmed && <Badge kind="pending">Placeholder</Badge>}
          <div className="spacer" />
          <span className="muted small hide-sm">ZYN Business · prices include GST</span>
        </div>
        <div className="card-body stack">
          <div className="form-grid">
            {[
              ['freeCarAds', 'Free car ads per 30 days (Free plan)', ''],
              ['carAdPrice', 'Price per car ad after that', '₹'],
              ['featuredPrice', 'Featured price', '₹'],
              ['featuredDays', 'Featured days (start on approval)', ''],
              ['premiumPrice', 'Premium price per 30 days', '₹'],
              ['premiumFreeFeatured', 'Free Featured per 30 days (Premium)', ''],
            ].map(([k, label, unit]) => (
              <div key={k} className="field">
                <label htmlFor={`dp-${k}`}>{label}</label>
                <div className="row">
                  {unit && <span className="muted bold">{unit}</span>}
                  <input id={`dp-${k}`} className="input" style={{ flex: 1 }} type="number" min={0} value={pricing[k]} onChange={(e) => setPricing(k, Math.max(0, Number(e.target.value)))} />
                </div>
              </div>
            ))}
          </div>
          <div className="row">
            <div style={{ flex: 1 }}>
              <b>Prices confirmed</b>
              <div className="muted small">Off = shown as “Placeholder” in the admin. Premium = unlimited car ads; ad payments never turn Premium on.</div>
            </div>
            <Switch checked={pricing.confirmed} onChange={(v) => setPricing('confirmed', v)} label="Prices confirmed" />
          </div>
          <p className="muted small" style={{ margin: 0 }}>
            This doesn’t change the ZYN Business app yet: its prices live in <code>zyn-business/lib/payments/ad_pricing.dart</code> and <code>plans.dart</code>, and the ZYN server must charge the same amounts (it never takes the amount from the app).
          </p>
        </div>
      </div>

      <div className="card">
        <div className="card-head">
          <h2>User pricing</h2>
          {!up.confirmed && <Badge kind="pending">Placeholder</Badge>}
          <div className="spacer" />
          <span className="muted small hide-sm">ZYN India · {subscribers} of {db.users.length} users on a plan</span>
        </div>
        <div className="card-body stack">
          <div className="row">
            <div style={{ flex: 1 }}>
              <b>Hide sellers’ numbers from free users</b>
              <div className="muted small">On = only subscribers see phone numbers and can call or WhatsApp; free users use chat</div>
            </div>
            <Switch checked={s.subscription?.enabled ?? true} onChange={(v) => setSub('enabled', v)} label="Subscription" />
          </div>
          <div className="section-title">Subscription plans</div>
          <div className="form-grid">
            {up.plans.map((p, i) => (
              <div key={p.id} className="field">
                <label htmlFor={`up-${p.id}`}>{p.title} ({p.days} days)</label>
                <div className="row">
                  <span className="muted bold">₹</span>
                  <input
                    id={`up-${p.id}`}
                    className="input"
                    style={{ flex: 1 }}
                    type="number"
                    min={0}
                    value={p.price}
                    onChange={(e) => setUp('plans', up.plans.map((x, j) => (j === i ? { ...x, price: Math.max(0, Number(e.target.value)) } : x)))}
                  />
                </div>
              </div>
            ))}
          </div>
          <div className="section-title">Ads, per category (every 30 days)</div>
          <div className="table-wrap">
            <table className="t">
              <thead>
                <tr><th>Category</th><th>Free ads</th><th>Post price after that (₹)</th></tr>
              </thead>
              <tbody>
                {Object.keys(up.freeAds).map((t) => (
                  <tr key={t}>
                    <td className="bold">{db.catalog[t]?.plural ?? t}</td>
                    <td><input className="input" style={{ width: 90 }} type="number" min={0} aria-label={`Free ${t} ads`} value={up.freeAds[t]} onChange={(e) => setUp('freeAds', { ...up.freeAds, [t]: Math.max(0, Number(e.target.value)) })} /></td>
                    <td><input className="input" style={{ width: 110 }} type="number" min={0} aria-label={`${t} post price`} value={up.postPrice[t]} onChange={(e) => setUp('postPrice', { ...up.postPrice, [t]: Math.max(0, Number(e.target.value)) })} /></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <div className="form-grid">
            <div className="field">
              <label htmlFor="up-fp">Featured price</label>
              <div className="row"><span className="muted bold">₹</span><input id="up-fp" className="input" style={{ flex: 1 }} type="number" min={0} value={up.featuredPrice} onChange={(e) => setUp('featuredPrice', Math.max(0, Number(e.target.value)))} /></div>
            </div>
            <div className="field">
              <label htmlFor="up-fd">Featured days (start on approval)</label>
              <input id="up-fd" className="input" type="number" min={1} value={up.featuredDays} onChange={(e) => setUp('featuredDays', Math.max(1, Number(e.target.value)))} />
            </div>
          </div>
          <div className="row">
            <div style={{ flex: 1 }}>
              <b>Prices confirmed</b>
              <div className="muted small">Off = shown as “Placeholder” in the admin.</div>
            </div>
            <Switch checked={up.confirmed} onChange={(v) => setUp('confirmed', v)} label="User prices confirmed" />
          </div>
          <p className="muted small" style={{ margin: 0 }}>
            This doesn’t change the ZYN India app yet: its prices live in <code>lib/payments/plans.dart</code> and <code>ad_pricing.dart</code>, and the ZYN server must charge the same amounts.
          </p>
        </div>
      </div>

      <div className="card">
        <div className="card-head"><h2>App features</h2></div>
        <div className="card-body grid" style={{ gridTemplateColumns: 'repeat(auto-fit, minmax(280px, 1fr))' }}>
          {FEATURES.map(([k, label, hint]) => (
            <div key={k} className="row" style={{ alignItems: 'flex-start' }}>
              <div style={{ flex: 1 }}>
                <b>{label}</b>
                <div className="muted small">{hint}</div>
              </div>
              <Switch checked={s.features[k]} onChange={(v) => setFeature(k, v)} label={label} />
            </div>
          ))}
        </div>
      </div>

      <div className="row-wrap">
        <button className="btn primary" disabled={!dirty} onClick={() => saveSettings(s)}><Save size={15} /> Save settings</button>
        <button className="btn" disabled={!dirty} onClick={() => setS(db.settings)}>Discard</button>
        <div className="spacer" />
        <ConfirmButton
          className="btn danger"
          message="Restore the demo data? Every change made in this admin panel will be lost."
          onConfirm={() => {
            resetData();
            location.reload();
          }}
          confirmLabel="Restore"
        >
          <RotateCcw size={15} /> Restore demo data
        </ConfirmButton>
      </div>
    </>
  );
}
