/* ============================================================================
 * Euphorix Finanzsuite – ES6-Bridge für /lib2/components/vsnuminput.js
 * Ersetzt alle numerischen Eingabefelder durch echte vsnuminput-Komponenten
 * inkl. korrekter nk-Belegung (nk=0 für Ganzzahlen ohne Nachkommastellen).
 * ============================================================================ */

import { vsnuminput } from "/lib2/components/vsnuminput.js";
import vsnumber from "/lib2/vsnumber.js";
import vsevent from "/lib2/vsevent.js";

window._vs_number = vsnumber;
window._vs_numinput = vsnuminput;
window._vs_vsevent = vsevent;

function mountVsNumInputs() {
  const placeholders = document.querySelectorAll('input[data-vs-num="1"]');
  placeholders.forEach((oldEl) => {
    if (oldEl._vs_mounted) return;

    const id = oldEl.id || oldEl.name || ('vsnum_' + Math.random().toString(36).slice(2, 8));
    const name = oldEl.getAttribute('name') || id;
    const rawNk = oldEl.getAttribute('data-nk');
    const nk = (rawNk !== null && rawNk !== '' && !isNaN(rawNk)) ? parseInt(rawNk, 10) : 2;
    const initialVal = oldEl.getAttribute('data-default-val') ?? oldEl.value ?? '0';

    // Echte vsnuminput-Komponente aus /lib2/components/vsnuminput.js erzeugen
    const numEl = vsnuminput(id, initialVal, nk);
    numEl._vs_mounted = true;
    numEl.setAttribute('name', name);
    numEl.setAttribute('autocomplete', 'off');
    numEl.setAttribute('data-vs-num', '1');
    numEl.setAttribute('data-nk', String(nk));
    numEl.setAttribute('data-default-val', initialVal);
    numEl.setAttribute('inputmode', nk === 0 ? 'numeric' : 'decimal');

    const oc = oldEl.getAttribute('onclick');
    if (oc) numEl.setAttribute('onclick', oc);
    const och = oldEl.getAttribute('onchange');
    if (och) numEl.setAttribute('onchange', och);

    // Bei Enter direkt formatieren & neu berechnen
    numEl.addEventListener('keydown', (ev) => {
      if (ev.key === 'Enter') {
        ev.preventDefault();
        numEl.value = vsnumber.fz(numEl.value, nk);
        numEl.oldvalue = numEl.value;
        if (window.EuphorixCalc) window.EuphorixCalc.trigger();
      }
    });

    if (oldEl.parentNode) {
      oldEl.parentNode.replaceChild(numEl, oldEl);
    }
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
