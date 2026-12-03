/* ============================================================================
 * Euphorix Finanzsuite – Gemeinsame Berechnungs- & UI-Runtime (UTF-8)
 * Enthält: Rechengrößen 2026, EStG-Tariffunktionen, Safe-Form-Proxy,
 *          Dark-Mode-Sync, Iframe-Auto-Height & Zentralen Hilfe-Drawer
 * ============================================================================ */

/* --- 1. Aktuelle Rechengrößen & Sozialversicherungsparameter (2026) --- */
var aktuelles_jahr = 2026;
var rv_grenzwert = 101400;
var rv_durchschnitt = 51944;
var rv_bezugsgroesse = 47460;

var rv_satz = 18.6;
var pv_satz = 3.6;
var pvz_satz = 0.6;
var av_satz = 2.6;
var kv_grenzwert = 69750;
var kv_pflichtgrenze = 77400;
var kv_pflichtgrenze_vorjahr = 73800;
var kv_satz = 14.6;
var kvs_satz = 1.9;
var kvz_satz = 2.9;
var an_pauschbetrag = 1230;
var pendlerpauschale = 0.38;
var pendlerpauschale21 = 0.38;

var bu_versorgung = 197.75;
var rentenwert = 42.52;
var kinderfreibetrag = 9756;
var inflationsrate = 2.2;

var regelsatz1 = 563;
var regelsatz2 = 506;
var regelsatz18 = 451;
var regelsatz14_17 = 471;
var regelsatz6_13 = 390;
var regelsatz0_5 = 357;

var selbst_u = 2650;
var selbst_p = 2120;
var warmmiete_u = 480;
var warmmiete_p = 380;

var eigenbedarf_u = 1600;
var eigenbedarf_un = 1475;

var gl_faktor = 0.6619;
var midigrenze = 2000;
var minigrenze = 603;
var mindestlohn = 13.90;

var pfaendungsuntergrenze = 1587.40;
var pfaendung_oben = 4866.30;
var pfaendung1 = 597.42;
var pfaendung2 = 332.83;

var kindergeld12 = 259;
var kindergeld3 = 259;
var kindergeld4 = 259;
var kinderzuschlag_max = 297;

var knappschaft_grenzwert = 124800;
var knappschaft_satz = 24.7;
var co2_steuer = 65;

/* --- 2. Jahreslohnsteuer / EStG-Tarif 2026 --- */
var STEUERJAHR = 2026;
var HAUSHALTFREI = 4260;
var KINDFREI = 9756;
var KFB = 0;
var GRUNDFREIBETRAG = 12348;
var KZTAB = 1;

function TABELLENFREIBETRAEGE() {
  KZTAB = 1; SAP = 0; HFB = 0; ANP = 1230;
  switch (STKL) {
    case 1: SAP = 36; KFB = ZKF * KINDFREI; break;
    case 2: SAP = 36; HFB = HAUSHALTFREI; KFB = ZKF * KINDFREI; break;
    case 3: SAP = 36; KZTAB = 2; KFB = ZKF * KINDFREI; break;
    case 4: SAP = 36; KFB = ZKF * KINDFREI / 2; break;
    case 5: KFB = 0; SAP = 36; break;
    case 6: ANP = 0; KFB = 0; break;
  }
  ZTABFB = HFB + ANP + SAP;
  return ZTABFB;
}

function JAHRESSTEUER() {
  var lx;
  if (ZVE < 1) {
    ZVE = 0; lx = 0;
  } else {
    lx = Math.floor(ZVE / KZTAB);
  }
  if (STKL < 5) ST = STEUERBERECHNUNG(lx);
  else ST = mst5_6(lx);
  ST = ST * KZTAB;
}

function mst5_6(lx) {
  W1STKL5 = 14071;
  W2STKL5 = 34939;
  W3STKL5 = 222260;
  var zzx = lx, lzx, lST, VERGL, HOCH;
  if (zzx > W2STKL5) {
    lzx = W2STKL5;
    lST = UP56(lzx);
    lST = Math.floor(lST + (Math.min(zzx, W3STKL5) - W2STKL5) * 0.42);
    lST = Math.floor(lST + Math.max(zzx - W3STKL5, 0) * 0.45);
  } else {
    lzx = zzx;
    lST = UP56(lzx);
    if (zzx > W1STKL5) {
      VERGL = lST;
      lzx = W1STKL5;
      lST = UP56(lzx);
      HOCH = Math.floor(lST + (zzx - W1STKL5) * 0.42);
      lST = (HOCH < VERGL) ? HOCH : VERGL;
    }
  }
  return lST;
}

function UP56(lzx) {
  var lST, ST1, ST2, lx, lmist, ldiff;
  lx = lzx * 1.25;
  ST1 = STEUERBERECHNUNG(lx);
  lx = lzx * 0.75;
  ST2 = STEUERBERECHNUNG(lx);
  ldiff = (ST1 - ST2) * 2;
  lmist = Math.floor(lzx * 0.14);
  lST = (lmist > ldiff) ? lmist : ldiff;
  return lST;
}

function STEUERBERECHNUNG(lx) {
  grundfrei = 12348;
  if (lx < grundfrei + 1) {
    ST = 0;
  } else if (lx < 17799) {
    y = (lx - grundfrei) / 10000;
    ST = (914.51 * y + 1400) * y;
  } else if (lx < 69879) {
    z = (lx - 17799) / 10000;
    ST = (173.10 * z + 2397) * z + 1034.87;
  } else if (lx < 277826) {
    ST = lx * 0.42 - 11135.63;
  } else {
    ST = lx * 0.45 - 19470.38;
  }
  return Math.floor(ST);
}

function JVS(x1, x2, x3) {
  var VP1, VP2, VSP_1, VSP_2, VSK;
  VSK = (STKL == 3) ? 3000 : 1900;
  VP1 = (x1 > KPGRENZ) ? KPGRENZ : x1;
  VP2 = (x1 > ARBGRENZ) ? ARBGRENZ : x1;
  x = VP1 * ((kv_satz / 2 - 0.3 + kvz_satz / 2 + PV / 2 + PV23 + PVS) / 100);
  y = VP1 * 0.12;
  if (y > VSK) y = VSK;
  if (x2 == true) VSP_1 = Math.max(x, y);
  if (x2 == false) {
    VSP_1 = VP1 * 0.12;
    if (STKL == 3) {
      if (VSP_1 > VSK) VSP_1 = VSK;
    } else {
      if (VSP_1 > 1900) VSP_1 = 1900;
    }
  }
  VSP_2 = (x3 == true) ? (VP2 * RV / 200) : 0;
  VSP = Math.ceil(VSP_1 + VSP_2);
  return VSP;
}

function SOLIBERECHNUNG(lx) {
  var SOLZFREI = 20350 * KZTAB;
  var SOLZJ = 0, SOLZMIN;
  ST = lx;
  if (ST > SOLZFREI) {
    SOLZJ = Math.floor(ST * 5.5) / 100;
    SOLZMIN = (ST - SOLZFREI) * 0.119;
    if (SOLZMIN < SOLZJ) SOLZJ = SOLZMIN;
  }
  return SOLZJ;
}

/* --- 3. Globale Variablen-Fallbacks --- */
var jetzt = new Date();
var p = 0, p1 = 0, p2 = 0, x = 0, y = 0, z = 0, n = 0, s = 0, r = 0, m = 0, q = 1, i = 0;
var PVSATZAN = 0.022, PVZSATZ = 0.006, KVSATZAN = 0.073, RVSATZAN = 0.093, AVSATZAN = 0.013;
var RVSATZAG = 0.093, KVSATZAG = 0.0855, AVSATZAG = 0.013, PVSATZAG = 0.022;
var STKL = 1, ZKF = 0, SAP = 36, HFB = 0, ANP = 1230, KISTEU = 0, ZVE = 0, ST = 0, ZTABFB = 0, VSP = 0;
var PV = 3.6, PV23 = 0, RV = 18.6;
var KPGRENZ = 5175, ARBGRENZ = 7550, KVPFLICHT = 5175;
var AKVZ = 1.7, PVS = 0, KV_FLAG = true;
var evorteil = 0, avorteil = 0, famz = 0, sach_antragsteller = 185, sach_partner = 165;
var steuer = 0, lohnsteuer = 0, soli = 0, kirchensteuer = 0;
var grundfrei = 12348, split = 1, jahr = 2026, zve = 0, steuer2 = 0, kist = 0, dsteuer = 0, e = 0;
var rate2 = 0, abf = 0, abf3 = 0, brutto = 0, netto = 0, diff = 0, mist = 0, zx = 0;
var detailflag = "false";

/* --- 4. DIN-5008-konformes Zahlen-Parsing (kompatibel mit vsnuminput / vsnumber) --- */
function auslesen(wert) {
  if (typeof wert === 'number') return isNaN(wert) ? 0 : wert;
  if (wert === null || wert === undefined) return 0;
  var raw = String(wert).trim().replace(/[€%\s]/g, '');
  if (!raw) return 0;

  // Wenn vsnumber.js geladen ist, bevorzugt dessen DIN-5008-Parser verwenden
  if (window._vs_number && typeof window._vs_number.s2n === 'function') {
    // Spezialfall: Falls ein Roh-Skript eine englische Dezimalzahl ohne Komma übergibt
    // (z.B. "3.5", "10000.00", "0.375", "26.375" – nicht deutsches Tausenderformat "10.000")
    if (raw.indexOf(',') === -1) {
      var dotParts = raw.split('.');
      if (dotParts.length === 2) {
        var intPart = dotParts[0].replace(/^[+-]/, '');
        var decPart = dotParts[1];
        if (decPart.length !== 3 || intPart === '0' || intPart.length > 3 || (intPart.length <= 2 && decPart !== '000')) {
          var direct = parseFloat(raw);
          return isNaN(direct) ? 0 : direct;
        }
      }
    }
    return window._vs_number.s2n(raw, 6);
  }

  // Fallback bevor ES6-Modul fertig geladen ist
  if (raw.indexOf(',') !== -1) {
    raw = raw.replace(/\./g, '').replace(/,/g, '.');
  } else if (/^-?\d{1,3}(\.\d{3})+$/.test(raw)) {
    raw = raw.replace(/\./g, '');
  }
  var num = parseFloat(raw);
  return isNaN(num) ? 0 : num;
}

/* --- 5. Safe DOM & Form Proxy --- */
function safeFormElem(form, key) {
  var dummy = { value: '', checked: false, selectedIndex: 0, style: {}, focus: function(){}, blur: function(){} };
  if (!form) return dummy;
  var el = form[key];
  if (el) return el;
  if (form.elements) {
    if (form.elements[key]) return form.elements[key];
    if (!isNaN(key)) {
      var idx = parseInt(key, 10);
      if (form.elements[idx]) return form.elements[idx];
    }
  }
  return dummy;
}

var _fxOrigGetElementById = document.getElementById.bind(document);
document.getElementById = function(id) {
  var el = _fxOrigGetElementById(id);
  if (!el) {
    return { style: {}, value: '', innerHTML: '', textContent: '', focus: function(){}, blur: function(){} };
  }
  return el;
};

function installSafeFormProxy(formName) {
  var realForm = document.forms[formName] || document.querySelector('form[name="' + formName + '"]');
  if (!realForm) return;

  var dummyObj = { value: '', checked: false, selectedIndex: 0, style: {}, focus: function(){}, blur: function(){} };
  var formProxy = new Proxy(realForm, {
    get: function(target, prop) {
      if (prop in target) {
        var v = target[prop];
        if (typeof v === 'function') return v.bind(target);
        return v;
      }
      if (target.elements) {
        if (prop in target.elements) return target.elements[prop];
        if (!isNaN(prop)) {
          var idx = parseInt(prop, 10);
          if (target.elements[idx]) return target.elements[idx];
        }
      }
      var docEl = document.querySelector('[name="' + prop + '"], #' + prop);
      if (docEl) return docEl;
      return dummyObj;
    },
    set: function(target, prop, val) {
      if (prop in target) { target[prop] = val; return true; }
      if (target.elements) {
        var el = target.elements[prop];
        if (el) { el.value = val; return true; }
        if (!isNaN(prop)) {
          var idx = parseInt(prop, 10);
          if (target.elements[idx]) { target.elements[idx].value = val; return true; }
        }
      }
      var docEl = document.querySelector('[name="' + prop + '"], #' + prop);
      if (docEl) { docEl.value = val; return true; }
      return true;
    }
  });

  try {
    Object.defineProperty(document, formName, {
      get: function() { return formProxy; },
      configurable: true
    });
  } catch (err) {
    document[formName] = formProxy;
  }
  window[formName] = formProxy;
}

/* --- 6. Euphorix UI Controller (Theme, Resize, Live-KPI, Zentrales Wissen) --- */
window.EuphorixCalc = (function() {
  var _wissenCache = null;
  var _formName = '';
  var _calcId = '';
  var _primaryFn = '';

  function applyTheme(theme) {
    if (theme === 'dark') {
      document.documentElement.setAttribute('data-theme', 'dark');
    } else {
      document.documentElement.removeAttribute('data-theme');
    }
  }

  function syncTheme() {
    try {
      if (window.parent && window.parent !== window && window.parent.document) {
        var parentTheme = window.parent.document.documentElement.getAttribute('data-theme');
        if (parentTheme === 'dark') { applyTheme('dark'); return; }
        if (parentTheme !== null) { applyTheme('light'); return; }
      }
    } catch (e) {}
    try {
      var stored = localStorage.getItem('vs-theme');
      applyTheme(stored === 'dark' ? 'dark' : 'light');
    } catch (e) {}
  }

  function observeParentTheme() {
    syncTheme();
    window.addEventListener('storage', function(ev) {
      if (ev.key === 'vs-theme') applyTheme(ev.newValue === 'dark' ? 'dark' : 'light');
    });
    window.addEventListener('message', function(ev) {
      if (ev.data && ev.data.type === 'fx-theme') {
        applyTheme(ev.data.theme);
      }
    });
    try {
      if (window.parent && window.parent !== window && window.parent.document) {
        var obs = new MutationObserver(syncTheme);
        obs.observe(window.parent.document.documentElement, { attributes: true, attributeFilter: ['data-theme'] });
      }
    } catch (e) {}
  }

  function notifyHeight() {
    if (window.parent && window.parent !== window) {
      var h = Math.max(
        document.body.scrollHeight,
        document.documentElement.scrollHeight
      );
      window.parent.postMessage({ type: 'fx-resize', height: h + 24 }, '*');
    }
  }

  function syncKpi() {
    var form = document.forms[_formName] || document[_formName];
    var kpiValEl = _fxOrigGetElementById('kpi_primary_val');
    var kpiLblEl = _fxOrigGetElementById('kpi_primary_lbl');
    var mobValEl = _fxOrigGetElementById('mob_kpi_val');
    var mobLblEl = _fxOrigGetElementById('mob_kpi_lbl');
    if (!kpiValEl) return;

    var outputs = (form && form.querySelectorAll)
      ? form.querySelectorAll('input[readonly]')
      : document.querySelectorAll('input[readonly]');

    var chosenVal = '—';
    var chosenLbl = 'Hauptergebnis';
    var chosenUnit = '';

    // Bevorzuge das letzte bedeutsame sichtbare Hauptergebnis (oft Endkapital / Netto / Gesamt)
    // oder das erste nicht-leere Ergebnis
    var candidates = [];
    for (var idx = 0; idx < outputs.length; idx++) {
      var inp = outputs[idx];
      var row = inp.closest ? inp.closest('.fx-result-row') : null;
      if (row && row.offsetParent === null) continue;
      var raw = (inp.value != null) ? String(inp.value).trim() : '';
      if (!raw) continue;
      var lblEl = row ? row.querySelector('.fx-result-label') : null;
      var unitEl = row ? row.querySelector('.fx-result-unit') : null;
      candidates.push({
        val: raw,
        lbl: lblEl ? lblEl.textContent.trim() : 'Ergebnis',
        unit: unitEl ? unitEl.textContent.trim() : ''
      });
    }

    var picked = null;
    for (var j = 0; j < candidates.length; j++) {
      var c = candidates[j];
      var low = c.lbl.toLowerCase();
      if (low.indexOf('netto') !== -1 || low.indexOf('endkapital') !== -1 || low.indexOf('gesamt') !== -1 || low.indexOf('monatliche rate') !== -1 || low.indexOf('ergebnis') !== -1) {
        if (c.val !== '0' && c.val !== '0,00' && c.val !== '0,00 €') {
          picked = c;
          break;
        }
      }
    }
    if (!picked) {
      for (var k = 0; k < candidates.length; k++) {
        var c2 = candidates[k];
        if (c2.val !== '0' && c2.val !== '0,00' && c2.val !== '0,00 €' && c2.val !== '0 €') {
          picked = c2;
          break;
        }
      }
    }
    if (!picked && candidates.length > 0) picked = candidates[0];

    if (picked) {
      chosenLbl = picked.lbl;
      chosenUnit = picked.unit;
      var displayVal = picked.val;
      if (chosenUnit && displayVal.indexOf(chosenUnit) === -1) {
        displayVal += ' ' + chosenUnit;
      }
      chosenVal = displayVal;
    }

    kpiValEl.textContent = chosenVal;
    if (kpiLblEl) kpiLblEl.textContent = chosenLbl;
    if (mobValEl) mobValEl.textContent = chosenVal;
    if (mobLblEl) mobLblEl.textContent = chosenLbl;
    notifyHeight();
  }

  function trigger() {
    window._fxCalcRunning = true;
    try {
      if (typeof berechne1 === 'function') { try { berechne1(); } catch (e1) {} }
      if (typeof berechne2 === 'function') { try { berechne2(); } catch (e2) {} }
      if (_primaryFn && typeof window[_primaryFn] === 'function') {
        window[_primaryFn]();
      } else if (typeof berechne === 'function') {
        berechne();
      } else if (typeof berechnen === 'function') {
        berechnen();
      } else if (typeof rechner === 'function') {
        rechner();
      } else if (typeof berechnung === 'function') {
        berechnung();
      }
    } catch (err) {
      console.warn('Berechnungshinweis:', err);
    } finally {
      window._fxCalcRunning = false;
    }
    setTimeout(syncKpi, 35);
  }

  function resetForm() {
    var form = document.forms[_formName];
    if (form) {
      form.reset();
      var vsFields = form.querySelectorAll('input[data-vs-num="1"]');
      vsFields.forEach(function(el) {
        var defVal = el.getAttribute('data-default-val');
        if (defVal !== null) {
          if (defVal.trim() === '') {
            el.value = '';
          } else if (typeof el.setValue === 'function') {
            el.setValue(defVal);
          } else {
            el.value = defVal;
          }
        }
      });
      trigger();
    }
  }

  function escapeHtml(str) {
    return String(str || '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function navigateCalculator(filename) {
    if (window.parent && window.parent !== window) {
      window.parent.postMessage({ type: 'fx-open-calc', filename: filename }, '*');
    } else {
      window.location.href = filename;
    }
  }

  function renderHelpContent(entry) {
    var body = _fxOrigGetElementById('fx_drawer_body');
    var titleEl = _fxOrigGetElementById('fx_drawer_title');
    if (!body) return;
    if (!entry) {
      body.innerHTML = '<p>Für diesen Rechner liegen derzeit keine zusätzlichen Erläuterungen vor.</p>';
      return;
    }
    if (titleEl) titleEl.textContent = 'Erläuterungen: ' + (entry.title || '');
    var html = '';
    if (entry.summary) {
      html += '<div class="fx-doc-summary">' + escapeHtml(entry.summary) + '</div>';
    }
    if (entry.sections && entry.sections.length > 0) {
      for (var sIdx = 0; sIdx < entry.sections.length; sIdx++) {
        var sec = entry.sections[sIdx];
        if (sec.heading) html += '<h3>' + escapeHtml(sec.heading) + '</h3>';
        if (sec.paragraphs && sec.paragraphs.length > 0) {
          for (var pIdx = 0; pIdx < sec.paragraphs.length; pIdx++) {
            html += '<p>' + escapeHtml(sec.paragraphs[pIdx]) + '</p>';
          }
        }
        if (sec.bullets && sec.bullets.length > 0) {
          html += '<ul>';
          for (var bIdx = 0; bIdx < sec.bullets.length; bIdx++) {
            html += '<li>' + escapeHtml(sec.bullets[bIdx]) + '</li>';
          }
          html += '</ul>';
        }
      }
    } else {
      html += '<p>Präzise Berechnung nach aktuellen deutschen Steuer- und Finanzparametern.</p>';
    }

    if (entry.related && entry.related.length > 0) {
      html += '<div class="fx-doc-related"><h3>Verwandte Rechner</h3><div class="fx-doc-related-chips">';
      for (var rIdx = 0; rIdx < entry.related.length; rIdx++) {
        var rel = entry.related[rIdx];
        html += '<button type="button" class="fx-related-chip" data-calc="' + escapeHtml(rel.file) + '">' + escapeHtml(rel.label) + '</button>';
      }
      html += '</div></div>';
    }
    body.innerHTML = html;

    var chips = body.querySelectorAll('.fx-related-chip');
    chips.forEach(function(btn) {
      btn.addEventListener('click', function() {
        closeHelp();
        navigateCalculator(btn.getAttribute('data-calc'));
      });
    });
  }

  function openHelp() {
    var backdrop = _fxOrigGetElementById('fx_drawer_backdrop');
    var drawer = _fxOrigGetElementById('fx_drawer');
    var body = _fxOrigGetElementById('fx_drawer_body');
    if (backdrop) backdrop.classList.add('open');
    if (drawer) drawer.classList.add('open');

    if (_wissenCache) {
      renderHelpContent(_wissenCache[_calcId]);
      return;
    }
    if (body) body.innerHTML = '<p>Lade zentrale Erläuterungen …</p>';
    fetch('wissen.json')
      .then(function(res) { return res.json(); })
      .then(function(data) {
        _wissenCache = {};
        var list = Array.isArray(data) ? data : (data.calculators || []);
        for (var idx = 0; idx < list.length; idx++) {
          _wissenCache[list[idx].id] = list[idx];
        }
        renderHelpContent(_wissenCache[_calcId]);
      })
      .catch(function() {
        if (body) body.innerHTML = '<p>Erläuterungen konnten nicht geladen werden.</p>';
      });
  }

  function closeHelp() {
    var backdrop = _fxOrigGetElementById('fx_drawer_backdrop');
    var drawer = _fxOrigGetElementById('fx_drawer');
    if (backdrop) backdrop.classList.remove('open');
    if (drawer) drawer.classList.remove('open');
  }

  function scrollToResults() {
    var el = _fxOrigGetElementById('fx_results_card');
    if (el && el.scrollIntoView) {
      el.scrollIntoView({ behavior: 'smooth', block: 'start' });
    }
  }

  function init(config) {
    _formName = config.formName || '';
    _calcId = config.calcId || '';
    _primaryFn = config.primaryFn || '';

    if (window.parent && window.parent !== window) {
      document.body.classList.add('is-embedded');
    }
    observeParentTheme();
    installSafeFormProxy(_formName);

    var form = document.forms[_formName];
    if (form) {
      form.addEventListener('input', trigger);
      form.addEventListener('change', trigger);
    }

    document.addEventListener('keydown', function(ev) {
      if (ev.key === 'Escape') closeHelp();
    });

    if (typeof ResizeObserver !== 'undefined') {
      var ro = new ResizeObserver(notifyHeight);
      ro.observe(document.body);
    }

    trigger();
    setTimeout(notifyHeight, 120);
  }

  function onVsReady() {
    if (_formName) {
      installSafeFormProxy(_formName);
      trigger();
    }
  }

  return {
    init: init,
    onVsReady: onVsReady,
    trigger: trigger,
    reset: resetForm,
    openHelp: openHelp,
    closeHelp: closeHelp,
    scrollToResults: scrollToResults,
    syncKpi: syncKpi
  };
})();
