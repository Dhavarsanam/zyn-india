import { useState } from 'react';
import { Plus, X } from 'lucide-react';
import { useData } from '../api/DataContext';
import { CATEGORY_ICONS, Switch, Tabs } from '../components/ui';
import { rentWord } from '../utils/format';

function AddInline({ placeholder, onAdd, withColor }) {
  const [v, setV] = useState('');
  const [color, setColor] = useState('#406367');
  const submit = (e) => {
    e.preventDefault();
    if (!v.trim()) return;
    onAdd(v.trim(), color);
    setV('');
  };
  return (
    <form className="row" onSubmit={submit}>
      {withColor && <input type="color" value={color} onChange={(e) => setColor(e.target.value)} aria-label="Brand colour" style={{ width: 38, height: 38, border: 'none', background: 'none' }} />}
      <input className="input" value={v} onChange={(e) => setV(e.target.value)} placeholder={placeholder} />
      <button className="btn sm primary" disabled={!v.trim()}><Plus size={14} /> Add</button>
    </form>
  );
}

export default function Catalog() {
  const { db, addBrand, removeBrand, addType, removeType, toggleCategory, addCity, removeCity } = useData();
  const [type, setType] = useState('car');
  const c = db.catalog[type];
  const Icon = CATEGORY_ICONS[type];
  const count = db.listings.filter((l) => l.type === type).length;
  const usedBy = (field, value) => db.listings.filter((l) => l.type === type && l[field] === value).length;

  return (
    <>
      <p className="muted" style={{ margin: 0 }}>
        The tiles on the app’s Home (Cars, Bikes, Phones, Electronics, Properties) and the brands, types and cities used by Sell, Filters and Browse by brand.
      </p>
      <div className="card">
        <Tabs
          value={type}
          onChange={setType}
          tabs={Object.entries(db.catalog).map(([t, x]) => ({ value: t, label: x.plural, icon: CATEGORY_ICONS[t] }))}
        />
        <div className="card-body stack">
          <div className="row-wrap">
            <Icon size={22} />
            <b style={{ fontSize: 16 }}>{c.plural}</b>
            <span className="muted">{count} ads</span>
            <div className="spacer" />
            <span className="small bold">Show on Home</span>
            <Switch checked={c.enabled} onChange={() => toggleCategory(type)} label="Show category" />
          </div>
          <div className="row-wrap small">
            <span className="chip">Seller types: {c.sellerTypes.join(', ')}</span>
            {c.fuels.length > 0 && <span className="chip">Fuel: {c.fuels.join(', ')}</span>}
            <span className="chip">{c.rentPeriods.length ? `${rentWord(type)}: per ${c.rentPeriods.join(' / ')}` : 'Sale only'}</span>
          </div>

          {type !== 'land' && (
            <div className="stack" style={{ gap: 10 }}>
              <div className="section-title">Brands ({c.brands.length})</div>
              <div className="row-wrap">
                {c.brands.map((b) => (
                  <span key={b.name} className="chip">
                    <span style={{ width: 10, height: 10, borderRadius: 3, background: b.color }} />
                    {b.name}
                    <span className="muted small">{usedBy('brand', b.name)}</span>
                    <button onClick={() => removeBrand(type, b.name)} aria-label={`Remove ${b.name}`}><X size={13} /></button>
                  </span>
                ))}
              </div>
              <AddInline placeholder="New brand" withColor onAdd={(n, col) => addBrand(type, n, col)} />
            </div>
          )}

          <div className="stack" style={{ gap: 10 }}>
            <div className="section-title">{type === 'land' ? 'Land types' : type === 'car' ? 'Body types' : 'Item types'} ({c.types.length})</div>
            <div className="row-wrap">
              {c.types.map((t) => (
                <span key={t} className="chip">
                  {t}
                  <span className="muted small">{usedBy('bodyType', t)}</span>
                  <button onClick={() => removeType(type, t)} aria-label={`Remove ${t}`}><X size={13} /></button>
                </span>
              ))}
            </div>
            <AddInline placeholder="New type" onAdd={(n) => addType(type, n)} />
          </div>
        </div>
      </div>

      <div className="grid grid-2">
        <div className="card">
          <div className="card-head"><h2>Cities in the city picker</h2></div>
          <div className="card-body stack" style={{ gap: 10 }}>
            <div className="row-wrap">
              {db.cities.map((city) => (
                <span key={city} className="chip">
                  {city}
                  <button onClick={() => removeCity(city)} aria-label={`Remove ${city}`}><X size={13} /></button>
                </span>
              ))}
            </div>
            <AddInline placeholder="City, State" onAdd={addCity} />
          </div>
        </div>
        <div className="card">
          <div className="card-head"><h2>Fixed options</h2></div>
          <div className="card-body stack" style={{ gap: 10 }}>
            {[
              ['Phone condition', db.lists.phoneConditions],
              ['Land approval', db.lists.approvals],
              ['Facing', db.lists.facings],
              ['Insurance', db.lists.insuranceTypes],
              ['Area units', Object.keys(db.lists.areaUnits)],
            ].map(([k, v]) => (
              <div key={k}>
                <div className="muted small bold">{k}</div>
                <div>{v.join(' · ')}</div>
              </div>
            ))}
          </div>
        </div>
      </div>
    </>
  );
}
