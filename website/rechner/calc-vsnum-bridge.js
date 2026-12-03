/* ============================================================================
 * Euphorix Finanzsuite – ES6-Bridge für /lib2/components/vsnuminput.js
 * Ersetzt alle numerischen Eingabefelder durch echte vsnuminput-Komponenten
 * inkl. korrekter nk-Belegung (nk=0 für Ganzzahlen ohne Nachkommastellen),
 * Schutz vor Legacy-.toFixed()/.replace(".",",")-Überschreibungen und
 * DIN-5008-Formatierung numerischer Ergebnisfelder über vsnumber.
 * ============================================================================ */

import { vsnuminput } from "../lib2/components/vsnuminput.js";
import vsnumber from "../lib2/vsnumber.js";
import vsevent from "../lib2/vsevent.js";

window._vs_number = vsnumber;
window._vs_numinput = vsnuminput;
window._vs_vsevent = vsevent;

const nativeValueDesc = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value');

function parseLegacyNumber(rawVal, nk) {
  if (typeof rawVal === 'number') return isNaN(rawVal) ? null : rawVal;
  if (rawVal === null || rawVal === undefined) return null;
  let s = String(rawVal).trim().replace(/[€%\s]/g, '');
  if (!s) return null;
  if (!/^[+-]?[\d.,]+$/.test(s) || !/\d/.test(s)) return null;

  const commaCount = (s.match(/,/g) || []).length;
  const dotCount = (s.match(/\./g) || []).length;

  if (commaCount > 1) {
    // Durch Legacy-.replace(".", ",") auf "10.000,00" entstandenes "10,000,00"
    const lastComma = s.lastIndexOf(',');
    const afterLast = s.slice(lastComma + 1);
    if (dotCount === 0 && afterLast.length > 0 && afterLast.length !== 3) {
      s = s.slice(0, lastComma).replace(/,/g, '') + '.' + afterLast;
    } else {
      s = s.replace(/[.,]/g, '');
    }
  } else if (commaCount === 1) {
    // Wenn nk === 0 und z.B. "1,000" durch .replace(".", ",") auf "1.000" entstand
    if (nk === 0 && dotCount === 0 && /^[+-]?\d{1,3},\d{3}$/.test(s)) {
      s = s.replace(',', '');
    } else {
      s = s.replace(/\./g, '').replace(',', '.');
    }
  } else if (dotCount > 1) {
    s = s.replace(/\./g, '');
  } else if (dotCount === 1) {
    const parts = s.split('.');
    const intPart = parts[0].replace(/^[+-]/, '');
    const decPart = parts[1];
    // Bei nk === 0 ist "1.000" / "10.000" deutscher Tausenderpunkt;
    // bei nk > 0 ist ein einzelner Punkt (z.B. "10000.00", "26.375", "3.00") Dezimalpunkt
    if (nk === 0 && decPart.length === 3 && intPart.length >= 1 && intPart.length <= 3) {
      s = parts[0] + decPart;
    }
  }

  const n = parseFloat(s);
  return isNaN(n) ? null : n;
}

function formatResultValue(rawVal, fieldName) {
  if (rawVal === null || rawVal === undefined) return '';
  const str = String(rawVal).trim();
  if (!str) return '';

  // Datumsangaben (z.B. 01.01.2026) nicht verändern
  if (/^\d{1,2}\.\d{1,2}\.\d{2,4}$/.test(str)) return str;

  // Jahreszahlen (z.B. "2026" in berechnungsjahr / rjahr1 / dat0) nicht mit Tausenderpunkt versehen
  const lowName = String(fieldName || '').toLowerCase();
  if (/^(19|20|21)\d{2}$/.test(str)) return str;
  if ((lowName.indexOf('jahr') !== -1 || /^dat\d*$/.test(lowName)) && !/[€%,]/.test(str) && /^\d{4}$/.test(str)) {
    return str;
  }

  // Optionales Präfix (z.B. "Lohnsteuer "), Zahl, optionales Suffix (z.B. " €", " %", " Jahre")
  const m = str.match(/^([^0-9+-]*?)([+-]?\d+(?:[.,]\d+)*)(\s*(?:€|%|Euro|EUR|Jahre|Jahr|Monate|Monat|Tage|Tag|Std\.?|Stunden|kWh|km|EP|Punkte|Ct|Cent)?\s*)$/i);
  if (!m) return str;

  const prefix = m[1] || '';
  const numToken = m[2];
  const suffix = (m[3] || '').trim();

  // Wenn das Suffix leer ist und im Präfix auf eine Jahreszahl hingewiesen wird (z.B. "Jahr 2026")
  if (!suffix && /^(19|20|21)\d{2}$/.test(numToken)) return str;

  // Dezimalstellenanzahl aus dem Zahlen-Token bestimmen
  let nk = 0;
  let parsed = null;
  const commaCount = (numToken.match(/,/g) || []).length;
  const dotCount = (numToken.match(/\./g) || []).length;

  if (commaCount === 1) {
    const decPart = numToken.split(',')[1];
    nk = decPart.length;
    parsed = parseFloat(numToken.replace(/\./g, '').replace(',', '.'));
  } else if (commaCount === 0 && dotCount === 1) {
    const parts = numToken.split('.');
    const intPart = parts[0].replace(/^[+-]/, '');
    const decPart = parts[1];
    if (decPart.length === 3 && intPart.length >= 1 && intPart.length <= 3 && !suffix && decPart === '000') {
      nk = 0;
      parsed = parseFloat(parts[0] + decPart);
    } else {
      nk = decPart.length;
      parsed = parseFloat(numToken);
    }
  } else if (commaCount === 0 && dotCount > 1) {
    nk = 0;
    parsed = parseFloat(numToken.replace(/\./g, ''));
  } else if (commaCount > 1) {
    const lastComma = numToken.lastIndexOf(',');
    const afterLast = numToken.slice(lastComma + 1);
    if (afterLast.length > 0 && afterLast.length !== 3) {
      nk = afterLast.length;
      parsed = parseFloat(numToken.slice(0, lastComma).replace(/,/g, '') + '.' + afterLast);
    } else {
      nk = 0;
      parsed = parseFloat(numToken.replace(/,/g, ''));
    }
  } else {
    nk = 0;
    parsed = parseFloat(numToken);
  }

  if (parsed === null || isNaN(parsed)) return str;
  const formattedNum = vsnumber.n2s(parsed, Math.min(nk, 6));
  const cleanPrefix = prefix ? prefix.replace(/\s+$/, '') + ' ' : '';
  const cleanSuffix = suffix ? ' ' + suffix : '';
  return (cleanPrefix + formattedNum + cleanSuffix).trim();
}

function installVsNumValueGuard(numEl, nk) {
  if (!nativeValueDesc || numEl._vs_guard_installed) return;
  numEl._vs_guard_installed = true;

  Object.defineProperty(numEl, 'value', {
    configurable: true,
    get() {
      return nativeValueDesc.get.call(this);
    },
    set(rawVal) {
      if (this._vs_internal) {
        nativeValueDesc.set.call(this, rawVal);
        return;
      }

      const currentVal = nativeValueDesc.get.call(this);
      const strVal = (rawVal === null || rawVal === undefined) ? '' : String(rawVal);

      // Schutz gegen Legacy-Schleife: el.value = el.value.replace(".", ",")
      if (currentVal && strVal === currentVal.replace('.', ',')) {
        return;
      }

      // Leeren Wert zulassen (z.B. clear_ergebnis() oder optionale Felder)
      if (strVal.trim() === '') {
        nativeValueDesc.set.call(this, '');
        if (window._fxCalcRunning) this.oldvalue = '';
        return;
      }

      const parsedNew = parseLegacyNumber(strVal, nk);

      // Während der Benutzer aktiv tippt, darf berechne() die Eingabe nicht mit toFixed() überschreiben
      if (window._fxCalcRunning && document.activeElement === this) {
        const parsedCur = parseLegacyNumber(currentVal, nk);
        if (parsedNew === null || parsedCur === null || Math.abs(parsedNew - parsedCur) < 1e-6) {
          return;
        }
      }

      if (parsedNew !== null) {
        const formatted = vsnumber.n2s(parsedNew, nk);
        nativeValueDesc.set.call(this, formatted);
        if (window._fxCalcRunning) this.oldvalue = formatted;
      } else {
        nativeValueDesc.set.call(this, strVal);
        if (window._fxCalcRunning) this.oldvalue = strVal;
      }
    }
  });
}

function installResultValueFormatter(resEl) {
  if (!nativeValueDesc || resEl._vs_res_guard) return;
  resEl._vs_res_guard = true;
  const fieldName = resEl.getAttribute('name') || resEl.id || '';

  Object.defineProperty(resEl, 'value', {
    configurable: true,
    get() {
      return nativeValueDesc.get.call(this);
    },
    set(rawVal) {
      const currentVal = nativeValueDesc.get.call(this);
      const strVal = (rawVal === null || rawVal === undefined) ? '' : String(rawVal);
      if (currentVal && strVal === currentVal.replace('.', ',')) {
        return;
      }
      const formatted = formatResultValue(strVal, fieldName);
      nativeValueDesc.set.call(this, formatted);
    }
  });

  // Falls bereits ein Initialwert gesetzt ist, direkt sauber formatieren
  const initVal = nativeValueDesc.get.call(resEl);
  if (initVal && initVal.trim() !== '') {
    nativeValueDesc.set.call(resEl, formatResultValue(initVal, fieldName));
  }
}

function mountVsNumInputs() {
  const placeholders = document.querySelectorAll('input[data-vs-num="1"]');
  placeholders.forEach((oldEl) => {
    if (oldEl._vs_mounted) return;

    const id = oldEl.id || oldEl.name || ('vsnum_' + Math.random().toString(36).slice(2, 8));
    const name = oldEl.getAttribute('name') || id;
    const rawNk = oldEl.getAttribute('data-nk');
    const nk = (rawNk !== null && rawNk !== '' && !isNaN(rawNk)) ? parseInt(rawNk, 10) : 2;
    const rawDefault = oldEl.getAttribute('data-default-val');
    const initialVal = (rawDefault !== null) ? rawDefault : (oldEl.value ?? '');
    const isEmptyDefault = String(initialVal).trim() === '';

    // Echte vsnuminput-Komponente aus /lib2/components/vsnuminput.js erzeugen
    const numEl = vsnuminput(id, isEmptyDefault ? '0' : initialVal, nk);
    numEl._vs_mounted = true;
    numEl.setAttribute('name', name);
    numEl.setAttribute('autocomplete', 'off');
    numEl.setAttribute('data-vs-num', '1');
    numEl.setAttribute('data-nk', String(nk));
    numEl.setAttribute('data-default-val', String(initialVal));
    numEl.setAttribute('inputmode', nk === 0 ? 'numeric' : 'decimal');

    if (isEmptyDefault && nativeValueDesc) {
      nativeValueDesc.set.call(numEl, '');
      numEl.oldvalue = '';
    }

    const oc = oldEl.getAttribute('onclick');
    if (oc) numEl.setAttribute('onclick', oc);
    const och = oldEl.getAttribute('onchange');
    if (och) numEl.setAttribute('onchange', och);

    installVsNumValueGuard(numEl, nk);

    // Bei Enter direkt über vsnumber.fz formatieren & neu berechnen
    numEl.addEventListener('keydown', (ev) => {
      if (ev.key === 'Enter') {
        ev.preventDefault();
        const cur = nativeValueDesc ? nativeValueDesc.get.call(numEl) : numEl.value;
        const formatted = cur.trim() === '' ? '' : vsnumber.fz(cur, nk);
        numEl._vs_internal = true;
        if (nativeValueDesc) nativeValueDesc.set.call(numEl, formatted);
        else numEl.value = formatted;
        numEl._vs_internal = false;
        numEl.oldvalue = formatted;
        if (window.EuphorixCalc) window.EuphorixCalc.trigger();
      }
    });

    if (oldEl.parentNode) {
      oldEl.parentNode.replaceChild(numEl, oldEl);
    }
  });

  // Numerische Ergebnisfelder (readonly) ebenfalls DIN-5008-konform über vsnumber formatieren
  const resultInputs = document.querySelectorAll('input.fx-result-input');
  resultInputs.forEach((resEl) => {
    installResultValueFormatter(resEl);
  });

  // Bei Wertänderung durch vsnuminput (blur / setValue) automatisch neu berechnen
  vsevent.handle('changevalue', () => {
    if (window.EuphorixCalc) window.EuphorixCalc.trigger();
  }, true);

  if (window.EuphorixCalc && typeof window.EuphorixCalc.onVsReady === 'function') {
    window.EuphorixCalc.onVsReady();
  }
}

if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', mountVsNumInputs);
} else {
  mountVsNumInputs();
}
