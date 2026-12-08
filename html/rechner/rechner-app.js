/**
 * Euphorix Clean-Room Finanzrechner UI-Engine (ES6 Modul).
 * Rendert alle 47 Rechner direkt im Portal ohne Iframes, mit echten vsnuminput-
 * Komponenten nach DIN 5008 und 100 % Berechnung in der Euphorix VM
 * (POST /api/rechner/<id> -> eu_include/finanz/*.e).
 */

import { vsnuminput } from '../lib2/components/vsnuminput.js';
import vsnumber from '../lib2/vsnumber.js';
import { CALCULATORS, CALCULATOR_MAP, CALCULATOR_ALIASES } from './rechner-defs.js';

let activeCategory = 'ALL';
let activeCalcId = null;
let activeControls = {};
let apiAvailable = false;
let engineVersion = '';
let calcSeq = 0;

const gridEl = document.getElementById('rechner-grid');
const catBar = document.getElementById('cat-filter-bar');
const searchEl = document.getElementById('rechner-search');
const countEl = document.getElementById('rechner-count');
const stageEl = document.getElementById('calc-stage');

function esc(s) {
  return String(s ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

export function formatUnitValue(value, unit) {
  if (unit === 'text' || typeof value === 'string') {
    return String(value ?? '');
  }
  const n = Number(value);
  if (Number.isNaN(n)) return '–';
  switch (unit) {
    case 'eur':
      return `${vsnumber.n2s(n, 2)} €`;
    case 'pct':
      return `${vsnumber.n2s(n, 2)} %`;
    case 'int':
      return vsnumber.n2s(Math.round(n), 0);
    case 'years':
      return `${vsnumber.n2s(n, 1)} Jahre`;
    case 'hours':
      return `${vsnumber.n2s(n, 2)} Std.`;
    case 'min':
      return `${vsnumber.n2s(Math.round(n), 0)} Min.`;
    case 'kwh':
      return `${vsnumber.n2s(Math.round(n), 0)} kWh`;
    default:
      return vsnumber.n2s(n, 2);
  }
}

function resolveCalcId(raw) {
  if (!raw) return null;
  const cleaned = String(raw).trim().toLowerCase();
  if (CALCULATOR_MAP[cleaned]) return cleaned;
  if (CALCULATOR_ALIASES[cleaned]) return CALCULATOR_ALIASES[cleaned];
  const withoutHtml = cleaned.replace(/\.html$/, '');
  if (CALCULATOR_MAP[withoutHtml]) return withoutHtml;
  return null;
}

function readFieldValues(calc) {
  const values = {};
  for (const field of calc.fields) {
    const ctrl = activeControls[field.key];
    if (!ctrl) {
      values[field.key] = field.default;
      continue;
    }
    if (field.type === 'num') {
      let n = typeof ctrl.getNumValue === 'function'
        ? ctrl.getNumValue()
        : vsnumber.s2n(ctrl.value, field.nk ?? 2);
      if (Number.isNaN(n)) n = field.default;
      if (field.min !== undefined && n < field.min) n = field.min;
      if (field.max !== undefined && n > field.max) n = field.max;
      values[field.key] = n;
    } else if (field.type === 'select') {
      values[field.key] = field.valueType === 'number' ? Number(ctrl.value) : ctrl.value;
    } else if (field.type === 'checkbox') {
      values[field.key] = Boolean(ctrl.checked);
    } else if (field.type === 'time') {
      values[field.key] = ctrl.value || field.default;
    } else {
      values[field.key] = ctrl.value;
    }
  }
  return values;
}

function renderResults(calc, res) {
  const primaryLabelEl = document.getElementById('calc-primary-label');
  const primaryValueEl = document.getElementById('calc-primary-value');
  const detailsEl = document.getElementById('calc-details-card');
  const tableSectionEl = document.getElementById('calc-table-section');

  if (!primaryLabelEl || !primaryValueEl || !detailsEl || !tableSectionEl) return;

  primaryLabelEl.textContent = res.primary.label;
  primaryValueEl.textContent = formatUnitValue(res.primary.value, res.primary.unit);

  detailsEl.innerHTML = (res.results || [])
    .map((item) => {
      const isText = item.unit === 'text' || typeof item.value === 'string';
      return `<div class="calc-detail-row">` +
        `<span class="calc-detail-label">${esc(item.label)}</span>` +
        `<span class="calc-detail-val${isText ? ' is-text' : ''}">${esc(formatUnitValue(item.value, item.unit))}</span>` +
        `</div>`;
    })
    .join('');

  if (res.table && Array.isArray(res.table.rows) && res.table.rows.length > 0) {
    const thead = res.table.headers.map((h) => `<th>${esc(h)}</th>`).join('');
    const tbody = res.table.rows
      .map((row) => {
        const tds = row
          .map((cell, idx) => {
            const u = res.table.units[idx] || 'eur';
            const formatted = idx === 0 && u === 'int' ? `Jahr ${Math.round(Number(cell))}` : formatUnitValue(cell, u);
            return `<td>${esc(formatted)}</td>`;
          })
          .join('');
        return `<tr>${tds}</tr>`;
      })
      .join('');
    tableSectionEl.style.display = 'block';
    tableSectionEl.innerHTML = `<div class="calc-table-card">` +
      `<h4 class="calc-table-title">${esc(res.table.title)}</h4>` +
      `<div class="calc-table-wrap"><table class="calc-table"><thead><tr>${thead}</tr></thead><tbody>${tbody}</tbody></table></div>` +
      `</div>`;
  } else {
    tableSectionEl.style.display = 'none';
    tableSectionEl.innerHTML = '';
  }
}

function updateEngineBadge(state) {
  const badgeEl = document.getElementById('calc-engine-badge');
  if (!badgeEl) return;
  const ver = engineVersion ? ` ${engineVersion}` : '';
  if (state === 'offline') {
    badgeEl.className = 'calc-engine-badge is-offline';
    badgeEl.textContent = 'Euphorix VM · Offline';
  } else if (state === 'loading') {
    badgeEl.className = 'calc-engine-badge is-api';
    badgeEl.textContent = `Euphorix VM${ver} · Berechne…`;
  } else {
    badgeEl.className = 'calc-engine-badge is-api';
    badgeEl.textContent = `Euphorix VM${ver} · Live`;
  }
}

function renderError(calc, detailMsg) {
  const primaryLabelEl = document.getElementById('calc-primary-label');
  const primaryValueEl = document.getElementById('calc-primary-value');
  const detailsEl = document.getElementById('calc-details-card');
  const tableSectionEl = document.getElementById('calc-table-section');

  if (!primaryLabelEl || !primaryValueEl || !detailsEl || !tableSectionEl) return;

  primaryLabelEl.textContent = 'Euphorix VM nicht erreichbar';
  primaryValueEl.textContent = '–';
  detailsEl.innerHTML =
    `<div class="calc-error-banner" role="alert">` +
      `<strong>Rechenserver <code>/api/rechner/${esc(calc.id)}</code> antwortet nicht.</strong>` +
      `<p>Alle 47 Finanz- und Steuerrechner rechnen ausschließlich nativ in der Euphorix VM (<code>eu_include/finanz/*.e</code>).</p>` +
      `<p>Starten Sie lokal <code>./euphorix demo/website_server.ex</code> oder aktivieren Sie den <code>/api/</code>-Proxy in <code>lighttpd</code>.</p>` +
      (detailMsg ? `<p class="calc-error-detail">Details: ${esc(detailMsg)}</p>` : '') +
    `</div>`;
  tableSectionEl.style.display = 'none';
  tableSectionEl.innerHTML = '';
}

async function runCalculation(calc) {
  const seq = ++calcSeq;
  const values = readFieldValues(calc);
  const payload = typeof calc.toApiPayload === 'function' ? calc.toApiPayload(values) : values;

  updateEngineBadge('loading');

  try {
    const resp = await fetch(`/api/rechner/${encodeURIComponent(calc.id)}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      cache: 'no-store',
      body: JSON.stringify(payload),
    });

    if (seq !== calcSeq) return;

    if (!resp.ok) {
      apiAvailable = false;
      updateEngineBadge('offline');
      renderError(calc, `HTTP ${resp.status} ${resp.statusText || ''}`.trim());
      return;
    }

    const data = await resp.json();
    if (seq !== calcSeq) return;

    if (data && data.ok && data.primary) {
      apiAvailable = true;
      updateEngineBadge('live');
      renderResults(calc, data);
    } else {
      updateEngineBadge('offline');
      renderError(calc, data?.error || 'Ungültige Antwort der Euphorix VM.');
    }
  } catch (err) {
    if (seq !== calcSeq) return;
    apiAvailable = false;
    updateEngineBadge('offline');
    renderError(calc, err?.message || 'Netzwerkfehler');
  }
}

function buildFieldRow(calc, field, onDebouncedChange, onImmediateChange) {
  const wrap = document.createElement('div');
  wrap.className = 'calc-field';
  const inputId = `cf_${calc.id}_${field.key}`;

  if (field.type === 'checkbox') {
    const lbl = document.createElement('label');
    lbl.className = 'calc-checkbox-label';
    lbl.setAttribute('for', inputId);

    const cb = document.createElement('input');
    cb.type = 'checkbox';
    cb.id = inputId;
    cb.checked = Boolean(field.default);
    cb.addEventListener('change', onImmediateChange);

    const span = document.createElement('span');
    span.textContent = field.label;

    lbl.appendChild(cb);
    lbl.appendChild(span);
    wrap.appendChild(lbl);
    activeControls[field.key] = cb;
    return wrap;
  }

  const lbl = document.createElement('label');
  lbl.setAttribute('for', inputId);
  lbl.textContent = field.label;
  wrap.appendChild(lbl);

  if (field.type === 'select') {
    const sel = document.createElement('select');
    sel.id = inputId;
    sel.className = 'calc-select';
    for (const opt of field.options) {
      const o = document.createElement('option');
      o.value = String(opt.value);
      o.textContent = opt.label;
      if (String(opt.value) === String(field.default)) o.selected = true;
      sel.appendChild(o);
    }
    sel.addEventListener('change', onImmediateChange);
    wrap.appendChild(sel);
    activeControls[field.key] = sel;
    return wrap;
  }

  const group = document.createElement('div');
  group.className = 'calc-input-group';

  if (field.type === 'time') {
    const inp = document.createElement('input');
    inp.type = 'time';
    inp.id = inputId;
    inp.value = field.default || '08:00';
    inp.setAttribute('value', inp.value);
    inp.addEventListener('change', onImmediateChange);
    inp.addEventListener('input', onDebouncedChange);
    group.appendChild(inp);

    const addon = document.createElement('span');
    addon.className = 'calc-unit-addon';
    addon.textContent = 'Uhr';
    group.appendChild(addon);

    wrap.appendChild(group);
    activeControls[field.key] = inp;
    return wrap;
  }

  // Echte vsnuminput-Komponente nach DIN 5008
  const nk = field.nk === undefined ? 2 : field.nk;
  const numEl = vsnuminput(inputId, field.default, nk);
  numEl.setAttribute('value', numEl.value);
  numEl.setAttribute('autocomplete', 'off');
  numEl.setAttribute('aria-label', field.label);
  numEl.setAttribute('data-vs-type', 'vsnuminput');
  numEl.setAttribute('data-nk', String(nk));

  numEl.addEventListener('blur', () => {
    let val = numEl.getNumValue();
    if (field.min !== undefined && val < field.min) {
      numEl.setNumValue(field.min);
    } else if (field.max !== undefined && val > field.max) {
      numEl.setNumValue(field.max);
    }
    onImmediateChange();
  });

  numEl.addEventListener('input', onDebouncedChange);
  numEl.addEventListener('keydown', (ev) => {
    if (ev.key === 'Enter') {
      ev.preventDefault();
      numEl.value = vsnumber.fz(numEl.value, nk);
      onImmediateChange();
    }
  });

  group.appendChild(numEl);

  if (field.unit) {
    const addon = document.createElement('span');
    addon.className = 'calc-unit-addon';
    addon.textContent = field.unit;
    group.appendChild(addon);
  }

  wrap.appendChild(group);
  activeControls[field.key] = numEl;
  return wrap;
}

function openCalculator(rawId, pushState = true) {
  const id = resolveCalcId(rawId);
  const calc = id ? CALCULATOR_MAP[id] : null;
  if (!calc || !stageEl) return;

  activeCalcId = calc.id;
  activeControls = {};
  stageEl.style.display = 'block';

  const ver = engineVersion ? ` ${engineVersion}` : '';
  const engineLabel = apiAvailable ? `Euphorix VM${ver} · Live` : 'Euphorix VM · Verbinde…';
  const engineCls = 'calc-engine-badge is-api';

  const relatedHtml = (calc.related || [])
    .filter((rid) => CALCULATOR_MAP[rid])
    .map((rid) => `<button type="button" class="calc-related-chip" data-open="${esc(rid)}">${esc(CALCULATOR_MAP[rid].title)}</button>`)
    .join('');

  const grundlagenHtml = (calc.wissen?.grundlagen || [])
    .map((g) => `<li>${esc(g)}</li>`)
    .join('');

  stageEl.innerHTML = `
    <div class="calc-stage-header">
      <div class="calc-stage-heading">
        <div class="calc-stage-meta">
          <span class="rechner-cat">${esc(calc.category)}</span>
          <span id="calc-engine-badge" class="${engineCls}">${esc(engineLabel)}</span>
          <span class="meta-tag">DIN 5008 vsnuminput</span>
        </div>
        <h2 class="calc-stage-title">${esc(calc.title)}</h2>
        <p class="calc-stage-desc">${esc(calc.description)}</p>
      </div>
      <div class="calc-stage-actions">
        <button type="button" id="calc-reset-btn" class="btn btn-secondary" style="padding: 8px 14px; font-size: 0.85rem;">↺ Standardwerte</button>
        <button type="button" id="calc-close-btn" class="btn btn-emerald" style="padding: 8px 14px; font-size: 0.85rem;">↑ Alle 47 Rechner</button>
      </div>
    </div>

    <div class="calc-body">
      <form id="calc-form" class="calc-form-panel" novalidate>
        <h3 class="calc-panel-title">Eingabeparameter</h3>
        <div id="calc-fields-grid" class="calc-fields-grid"></div>
        <div class="calc-form-footer">
          <button type="submit" class="btn btn-primary btn-calc-submit">Berechnen</button>
        </div>
      </form>

      <div class="calc-result-panel">
        <div class="calc-primary-kpi">
          <div id="calc-primary-label" class="calc-primary-label">Ergebnis</div>
          <div id="calc-primary-value" class="calc-primary-value">–</div>
        </div>
        <div id="calc-details-card" class="calc-details-card"></div>
      </div>
    </div>

    <div id="calc-table-section" class="calc-table-section" style="display:none;"></div>

    <div class="calc-wissen-section">
      <h4>Rechengrundlagen &amp; Hinweise</h4>
      <p>${esc(calc.wissen?.kurz || '')}</p>
      ${grundlagenHtml ? `<ul class="calc-wissen-list">${grundlagenHtml}</ul>` : ''}
      ${relatedHtml ? `<div class="calc-related-bar"><span class="calc-related-label">Verwandte Rechner:</span>${relatedHtml}</div>` : ''}
    </div>
  `;

  const fieldsGrid = document.getElementById('calc-fields-grid');
  const formEl = document.getElementById('calc-form');
  let timer = null;
  const onDebouncedChange = () => {
    clearTimeout(timer);
    timer = setTimeout(() => runCalculation(calc), 140);
  };
  const onImmediateChange = () => {
    clearTimeout(timer);
    runCalculation(calc);
  };

  for (const field of calc.fields) {
    fieldsGrid.appendChild(buildFieldRow(calc, field, onDebouncedChange, onImmediateChange));
  }

  formEl.addEventListener('submit', (ev) => {
    ev.preventDefault();
    for (const field of calc.fields) {
      const ctrl = activeControls[field.key];
      if (field.type === 'num' && ctrl) {
        const nk = field.nk === undefined ? 2 : field.nk;
        ctrl.value = vsnumber.fz(ctrl.value, nk);
      }
    }
    onImmediateChange();
  });

  document.getElementById('calc-reset-btn')?.addEventListener('click', () => {
    openCalculator(calc.id, false);
  });

  document.getElementById('calc-close-btn')?.addEventListener('click', closeCalculator);

  stageEl.querySelectorAll('.calc-related-chip').forEach((btn) => {
    btn.addEventListener('click', () => openCalculator(btn.getAttribute('data-open'), true));
  });

  if (pushState && window.history?.replaceState) {
    window.history.replaceState(null, '', `?calc=${encodeURIComponent(calc.id)}`);
  }

  renderGrid();
  runCalculation(calc);
  stageEl.scrollIntoView({ behavior: 'smooth', block: 'start' });
}

function closeCalculator() {
  activeCalcId = null;
  activeControls = {};
  if (stageEl) {
    stageEl.style.display = 'none';
    stageEl.innerHTML = '';
  }
  if (window.history?.replaceState) {
    window.history.replaceState(null, '', 'rechner.html');
  }
  renderGrid();
}

function renderCategories() {
  if (!catBar) return;
  const counts = {};
  for (const c of CALCULATORS) {
    counts[c.category] = (counts[c.category] || 0) + 1;
  }
  const cats = Object.keys(counts);
  let html = `<button type="button" class="flat-filter-tab${activeCategory === 'ALL' ? ' active' : ''}" data-cat="ALL">Alle (${CALCULATORS.length})</button>`;
  for (const cat of cats) {
    html += `<button type="button" class="flat-filter-tab${activeCategory === cat ? ' active' : ''}" data-cat="${esc(cat)}">${esc(cat)} (${counts[cat]})</button>`;
  }
  catBar.innerHTML = html;
  catBar.querySelectorAll('.flat-filter-tab').forEach((btn) => {
    btn.addEventListener('click', () => {
      activeCategory = btn.getAttribute('data-cat');
      renderCategories();
      renderGrid();
    });
  });
}

function renderGrid() {
  if (!gridEl || !countEl) return;
  const q = (searchEl?.value || '').toLowerCase().trim();
  const list = CALCULATORS.filter((c) => {
    if (activeCategory !== 'ALL' && c.category !== activeCategory) return false;
    if (!q) return true;
    const hay = `${c.title} ${c.category} ${c.description} ${c.id}`.toLowerCase();
    return hay.includes(q);
  });

  countEl.textContent = `${list.length} von ${CALCULATORS.length} Rechnern`;
  if (list.length === 0) {
    gridEl.innerHTML = '<div style="grid-column:1/-1; padding:32px; background:#fff; border:1px solid var(--border-light); border-radius:10px; color:var(--text-muted);">Keine passenden Finanzrechner gefunden.</div>';
    return;
  }

  gridEl.innerHTML = list
    .map((c) => {
      const isAct = c.id === activeCalcId ? ' is-active' : '';
      return `<article class="rechner-card${isAct}" data-id="${esc(c.id)}" tabindex="0" role="button">` +
        `<div>` +
          `<span class="rechner-cat">${esc(c.category)}</span>` +
          `<h3 style="margin-top:10px;">${esc(c.title)}</h3>` +
          `<p style="margin-top:6px;">${esc(c.description)}</p>` +
        `</div>` +
        `<div class="rechner-card-foot">` +
          `<span>${c.fields.length} Eingabefelder</span><span>Starten →</span>` +
        `</div>` +
      `</article>`;
    })
    .join('');

  gridEl.querySelectorAll('.rechner-card').forEach((card) => {
    const launch = () => openCalculator(card.getAttribute('data-id'), true);
    card.addEventListener('click', launch);
    card.addEventListener('keydown', (ev) => {
      if (ev.key === 'Enter' || ev.key === ' ') {
        ev.preventDefault();
        launch();
      }
    });
  });
}

async function detectApi() {
  try {
    const resp = await fetch('/api/health', { cache: 'no-store' });
    if (resp.ok) {
      const data = await resp.json();
      if (data && data.ok && data.engine) {
        apiAvailable = true;
        engineVersion = data.version ? String(data.version) : '';
      }
    }
  } catch (_) {
    apiAvailable = false;
  }
}

async function init() {
  renderCategories();
  renderGrid();
  if (searchEl) searchEl.addEventListener('input', renderGrid);

  await detectApi();

  const params = new URLSearchParams(window.location.search);
  const initial = params.get('calc');
  if (initial) {
    openCalculator(initial, false);
  }
}

// Für automatisierte Tests & Deep-Links exponieren
window._euphorixRechner = { CALCULATORS, openCalculator, closeCalculator };

init();
