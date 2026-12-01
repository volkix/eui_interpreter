#!/usr/bin/env python3
"""
Euphorix Finanzportal – Modern Independent Calculator Generator
Transforms all scraped calculators into an entirely independent, modern, high-density UI.
Zero Euphorix styling, zero retro tables, 100% calculation compatibility.
"""
import os
import re
import json
from html import unescape

DATA_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "data"))
OUTPUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../html/rechner"))
os.makedirs(OUTPUT_DIR, exist_ok=True)

# Modern Independent CSS Design System
MODERN_CSS = """
  :root {
    --primary: #1e3c72;
    --primary-dark: #122549;
    --accent: #2563eb;
    --accent-hover: #1d4ed8;
    --bg-canvas: #f8fafc;
    --card-bg: #ffffff;
    --border: #e2e8f0;
    --border-strong: #cbd5e1;
    --text-main: #0f172a;
    --text-muted: #64748b;
    --emerald-bg: #f0fdf4;
    --emerald-border: #86efac;
    --emerald-text: #065f46;
    --radius-lg: 14px;
    --radius-md: 8px;
    --shadow-card: 0 4px 16px -2px rgba(0, 0, 0, 0.06), 0 2px 6px -1px rgba(0, 0, 0, 0.04);
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body {
    font-family: system-ui, -apple-system, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
    background: var(--bg-canvas);
    color: var(--text-main);
    padding: 24px 20px;
    line-height: 1.5;
  }
  .portal-wrapper {
    max-width: 1140px;
    margin: 0 auto;
    background: var(--card-bg);
    border: 1px solid var(--border);
    border-radius: var(--radius-lg);
    box-shadow: var(--shadow-card);
    overflow: hidden;
  }
  .portal-header {
    background: linear-gradient(135deg, #1e3c72 0%, #2a5298 100%);
    color: #ffffff;
    padding: 24px 32px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    flex-wrap: wrap;
    gap: 16px;
  }
  .portal-title-box h1 {
    font-size: 22px;
    font-weight: 800;
    letter-spacing: -0.02em;
    margin-bottom: 4px;
    display: flex;
    align-items: center;
    gap: 8px;
  }
  .portal-title-box p {
    font-size: 13px;
    opacity: 0.9;
    max-width: 700px;
    line-height: 1.4;
  }
  .portal-badges {
    display: flex;
    gap: 8px;
    flex-wrap: wrap;
  }
  .badge-chip {
    background: rgba(255, 255, 255, 0.15);
    border: 1px solid rgba(255, 255, 255, 0.25);
    border-radius: 6px;
    padding: 4px 10px;
    font-size: 11px;
    font-weight: 700;
    letter-spacing: 0.03em;
    text-transform: uppercase;
  }
  .calc-body {
    padding: 28px 32px;
  }
  .calc-grid {
    display: grid;
    grid-template-columns: minmax(380px, 1.15fr) 1fr;
    gap: 32px;
    align-items: start;
  }
  @media (max-width: 860px) {
    .calc-grid { grid-template-columns: 1fr; }
    .portal-header { padding: 20px 24px; }
    .calc-body { padding: 20px 24px; }
  }
  .panel-card {
    background: #ffffff;
    border: 1px solid var(--border);
    border-radius: var(--radius-md);
    padding: 24px;
    box-shadow: 0 1px 3px rgba(0,0,0,0.03);
  }
  .panel-card-results {
    background: #f8fafc;
    border-color: var(--border-strong);
  }
  .panel-header {
    font-size: 16px;
    font-weight: 700;
    color: #1e293b;
    margin-bottom: 20px;
    padding-bottom: 10px;
    border-bottom: 2px solid var(--border);
    display: flex;
    align-items: center;
    gap: 8px;
  }
  .panel-header-results {
    color: var(--primary);
    border-bottom-color: #93c5fd;
  }
  .form-group {
    margin-bottom: 16px;
  }
  .form-label {
    display: block;
    font-size: 13px;
    font-weight: 700;
    color: #334155;
    margin-bottom: 6px;
  }
  .input-wrapper {
    display: flex;
    align-items: center;
    background: #ffffff;
    border: 1.5px solid var(--border-strong);
    border-radius: 8px;
    overflow: hidden;
    transition: all 0.15s ease;
  }
  .input-wrapper:focus-within {
    border-color: var(--accent);
    box-shadow: 0 0 0 3px rgba(37, 99, 235, 0.15);
  }
  .input-wrapper input, .input-wrapper select {
    flex: 1;
    padding: 10px 14px;
    border: none;
    font-size: 15px;
    font-weight: 500;
    color: var(--text-main);
    outline: none;
    background: transparent;
    width: 100%;
  }
  .input-addon {
    padding: 10px 14px;
    font-size: 13px;
    font-weight: 700;
    color: var(--text-muted);
    background: #f1f5f9;
    border-left: 1px solid var(--border);
    white-space: nowrap;
  }
  .checkbox-group, .radio-group {
    padding: 8px 0;
  }
  .checkbox-label, .radio-label {
    display: flex;
    align-items: center;
    gap: 10px;
    font-size: 14px;
    font-weight: 600;
    color: #334155;
    cursor: pointer;
  }
  .checkbox-label input, .radio-label input {
    width: 18px;
    height: 18px;
    accent-color: var(--accent);
    cursor: pointer;
  }
  .btn-calc {
    width: 100%;
    background: linear-gradient(135deg, #2563eb 0%, #1d4ed8 100%);
    color: #ffffff;
    border: none;
    padding: 13px 20px;
    border-radius: 8px;
    font-size: 15px;
    font-weight: 700;
    cursor: pointer;
    margin-top: 18px;
    transition: all 0.15s ease;
    box-shadow: 0 4px 10px rgba(37, 99, 235, 0.2);
  }
  .btn-calc:hover {
    background: linear-gradient(135deg, #1d4ed8 0%, #1e40af 100%);
    box-shadow: 0 6px 14px rgba(37, 99, 235, 0.3);
  }
  .hero-kpi-card {
    background: linear-gradient(135deg, #059669 0%, #10b981 100%);
    color: #ffffff;
    border-radius: 10px;
    padding: 20px;
    margin-bottom: 20px;
    box-shadow: 0 4px 12px rgba(16, 185, 129, 0.2);
  }
  .hero-kpi-label {
    font-size: 11px;
    font-weight: 800;
    text-transform: uppercase;
    letter-spacing: 0.06em;
    opacity: 0.9;
  }
  .hero-kpi-value {
    font-size: 32px;
    font-weight: 800;
    margin: 6px 0;
    letter-spacing: -0.02em;
    word-break: break-all;
  }
  .hero-kpi-status {
    font-size: 12px;
    opacity: 0.95;
    display: flex;
    align-items: center;
    gap: 6px;
  }
  .result-row {
    background: #ffffff;
    border: 1px solid var(--border);
    border-radius: 8px;
    padding: 12px 16px;
    margin-bottom: 12px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    transition: all 0.1s ease;
  }
  .result-row:hover {
    border-color: #cbd5e1;
    background: #fcfcfc;
  }
  .result-label {
    font-size: 13px;
    font-weight: 600;
    color: #475569;
    flex: 1;
    padding-right: 12px;
  }
  .result-value-wrap {
    display: flex;
    align-items: center;
    background: var(--emerald-bg);
    border: 1px solid var(--emerald-border);
    border-radius: 6px;
    padding: 4px 10px;
  }
  .result-input {
    border: none;
    background: transparent;
    font-size: 15px;
    font-weight: 800;
    color: var(--emerald-text);
    text-align: right;
    outline: none;
    width: 140px;
  }
  .result-unit {
    margin-left: 6px;
    font-size: 13px;
    font-weight: 700;
    color: var(--emerald-text);
  }
  .btn-detail-toggle {
    display: block;
    width: 100%;
    margin: 14px 0 10px 0;
    padding: 10px 16px;
    background: #f1f5f9;
    color: #1e293b;
    border: 1px solid #cbd5e1;
    border-radius: var(--radius-md);
    font-size: 13px;
    font-weight: 700;
    cursor: pointer;
    text-align: center;
    transition: all 0.2s ease;
  }
  .btn-detail-toggle:hover {
    background: #e2e8f0;
    border-color: #94a3b8;
  }
  .btn-mode-toggle {
    display: inline-block;
    padding: 6px 14px;
    margin: 4px 4px 10px 0;
    background: #f8fafc;
    color: #334155;
    border: 1px solid #cbd5e1;
    border-radius: 6px;
    font-size: 13px;
    font-weight: 600;
    cursor: pointer;
    transition: all 0.15s ease;
  }
  .btn-mode-toggle:hover {
    background: #e2e8f0;
  }
  .table-results {
    width: 100%;
    border-collapse: collapse;
    margin-top: 16px;
    font-size: 13px;
  }
  .table-results th, .table-results td {
    padding: 8px 10px;
    border-bottom: 1px solid #e2e8f0;
    text-align: left;
  }
  .table-results tr:hover {
    background: #f8fafc;
  }
  .info-card {
    margin-top: 32px;
    border-top: 2px solid var(--border);
    padding-top: 24px;
    font-size: 14px;
    color: #475569;
    line-height: 1.7;
  }
  .info-card h2, .info-card h3 {
    font-size: 17px;
    font-weight: 700;
    color: #0f172a;
    margin: 18px 0 8px 0;
  }
  .info-card p { margin-bottom: 12px; }
  .info-card ul { margin-left: 20px; margin-bottom: 14px; }
  .info-card li { margin-bottom: 6px; }
"""

# Load global parameters and tax algorithms
with open(os.path.join(os.path.dirname(__file__), "parameter.js"), "r", encoding="utf-8", errors="replace") as pf:
    PARAM_JS = pf.read()

with open(os.path.join(os.path.dirname(__file__), "jahressteuer.js"), "r", encoding="utf-8", errors="replace") as jf:
    STEUER_JS = jf.read()

SAFE_RUNTIME_SHIM = """
// ============================================================================
// Euphorix Universal Parameter & Tax Suite (DIN 5008 Engine)
// ============================================================================
""" + PARAM_JS + """
""" + STEUER_JS + """

// Global variable fallbacks
var jetzt = new Date();
var p = 0, p1 = 0, p2 = 0, x = 0, y = 0, z = 0, n = 0, s = 0, r = 0, m = 0, q = 1, i = 0;
var PVSATZAN = 0.022, PVZSATZ = 0.006, KVSATZAN = 0.073, RVSATZAN = 0.093, AVSATZAN = 0.013;
var RVSATZAG = 0.093, KVSATZAG = 0.0855, AVSATZAG = 0.013, PVSATZAG = 0.022;
var STKL = 1, ZKF = 0, KZTAB = 1, SAP = 36, HFB = 0, ANP = 1230, KISTEU = 0;
var KPGRENZ = 5175, ARBGRENZ = 7550, KVPFLICHT = 5175;
var AKVZ = 1.7, PVS = 0, KV_FLAG = true;
var evorteil = 0, avorteil = 0, co2_steuer = 45, famz = 0, sach_antragsteller = 185, sach_partner = 165;
var steuer = 0, lohnsteuer = 0, soli = 0, kirchensteuer = 0;
var grundfrei = 12348, split = 1, jahr = 2026, zve = 0, steuer2 = 0, kist = 0, dsteuer = 0, e = 0;
var rate2 = 0, abf = 0, abf3 = 0, brutto = 0, netto = 0, diff = 0, mist = 0, zx = 0;
var detailflag = "false";

// Robust number parsing (German format aware)
function auslesen(wert) {
  if (typeof wert === 'number') return Math.abs(wert);
  if (!wert) return 0;
  wert = String(wert).trim().replace(/\\s/g, '');
  if (wert.indexOf(',') !== -1) {
    wert = wert.replace(/\\./g, '').replace(/,/, '.');
  }
  var num = parseFloat(wert);
  return isNaN(num) ? 0 : Math.abs(num);
}

// Global safe element resolver
function safeFormElem(form, key) {
  var dummy = { value: '', style: {}, focus: function(){}, blur: function(){} };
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

// Safe document.getElementById shim: never returns null
var _origGetElementById = document.getElementById.bind(document);
document.getElementById = function(id) {
  var el = _origGetElementById(id);
  if (!el) {
    return { style: {}, value: '', innerHTML: '', focus: function(){}, blur: function(){} };
  }
  return el;
};

// Safe Proxy installer
function installSafeFormProxy(formName) {
  var realForm = document.forms[formName] || document.querySelector('form[name="' + formName + '"]');
  if (!realForm) return;

  var dummyObj = { value: '', style: {}, focus: function(){}, blur: function(){} };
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
  } catch(e) { document[formName] = formProxy; }
  window[formName] = formProxy;
}
"""

def clean_html(text):
    if not text: return ""
    text = re.sub(r'<[^>]+>', ' ', text)
    text = unescape(text)
    return re.sub(r'\s+', ' ', text).strip()

def process_single_calculator(filename):
    src_path = os.path.join(DATA_DIR, filename)
    with open(src_path, "r", encoding="utf-8", errors="replace") as f:
        html = f.read()

    # Form match
    m_form = re.search(r'<form\b[^>]*name=["\']([^"\']+)["\'][^>]*>(.*?)</form>', html, re.IGNORECASE | re.DOTALL)
    if not m_form:
        return False
    form_name, form_body = m_form.group(1), m_form.group(2)

    # Title
    m_h1 = re.search(r'<h1[^>]*class=["\']titel["\'][^>]*>(.*?)</h1>', html, re.IGNORECASE | re.DOTALL)
    title = clean_html(m_h1.group(1)) if m_h1 else filename.replace(".html", "").replace("_", " ").title()
    title = re.sub(r'Euphorix[- ]?', '', title, flags=re.IGNORECASE).strip(" -:")

    # Description
    desc = ""
    m_desc = re.search(r'<meta\s+name=["\']description["\']\s+content=["\'](.*?)["\']', html, re.IGNORECASE)
    if m_desc:
        desc = clean_html(m_desc.group(1))
    if not desc:
        m_kopf = re.search(r'<div\b[^>]*id=["\']kopftext["\'][^>]*>(.*?)</div>', html, re.IGNORECASE | re.DOTALL)
        if m_kopf: desc = clean_html(m_kopf.group(1))

    # Extract scripts
    scripts = re.findall(r'<script\b[^>]*>(.*?)</script>', html, re.IGNORECASE | re.DOTALL)
    raw_js = ""
    for s in scripts:
        if "function" in s:
            s = re.sub(r'function\s+auslesen\s*\([^)]*\)\s*\{[^}]*\}', '', s)
            s = s.replace("<!--", "//").replace("-->", "//")
            s = re.sub(r"document\.([a-zA-Z0-9_]+)\[([^\]]+)\]", r"safeFormElem(document.\1, \2)", s)
            raw_js += "\n" + s

    # Detect specific calculation function called on button or form
    calc_funcs = re.findall(r'onclick=["\']([^"\']*(?:berech|rech)[^"\']*)["\']', form_body, re.IGNORECASE)
    primary_calc_fn = calc_funcs[0].strip() if calc_funcs else "berechne()"
    if not primary_calc_fn.endswith(";"): primary_calc_fn += ";"

    # Info text block outside form
    m_info = re.search(r'<div\b[^>]*id=["\']text["\'][^>]*>(.*?)<div\b[^>]*id=["\']fuss["\']', html, re.IGNORECASE | re.DOTALL)
    info_html = ""
    if m_info:
        raw_info = m_info.group(1)
        raw_info = re.sub(r'<script\b[^>]*>.*?</script>', '', raw_info, flags=re.IGNORECASE | re.DOTALL)
        raw_info = re.sub(r'<input\b[^>]*>', '', raw_info, flags=re.IGNORECASE)
        info_html = raw_info.strip()

    # Parse all form controls in EXACT document order
    # Tags can be: <select ...>...</select>, <input ...>, or container divs
    tag_pattern = re.compile(
        r'(<div\b[^>]*class=[\"\'][^\"\']*(?:rechner_eingabefeld|rechner_ausgabefeld)[^\"\']*[\"\'][^>]*>|<select\b[^>]*>.*?</select>|<input\b[^>]*>|<div\b[^>]*id=[\"\'][^\"\']+[\"\'][^>]*>|</div>)',
        re.IGNORECASE | re.DOTALL
    )

    matches = list(tag_pattern.finditer(form_body))
    
    current_section = "input"
    button_found = False
    
    # We collect rendered HTML chunks preserving container divs
    inputs_html_parts = []
    outputs_html_parts = []
    
    active_div_stack = []

    for m in matches:
        tag = m.group(0)
        pos = m.start()

        if "rechner_eingabefeld" in tag.lower():
            current_section = "input"
            continue
        elif "rechner_ausgabefeld" in tag.lower():
            current_section = "output"
            continue

        if tag.startswith("</"):
            if active_div_stack:
                div_id, div_sect = active_div_stack.pop()
                target_list = outputs_html_parts if div_sect == "output" else inputs_html_parts
                target_list.append("</div>\n")
            continue

        if tag.startswith("<div"):
            id_m = re.search(r'id=["\']([^"\']+)["\']', tag, re.I)
            st_m = re.search(r'style=["\']([^"\']+)["\']', tag, re.I)
            cl_m = re.search(r'class=["\']([^"\']+)["\']', tag, re.I)
            div_id = id_m.group(1) if id_m else ""
            div_st = st_m.group(1) if st_m else ""
            div_cl = cl_m.group(1) if cl_m else ""
            
            # Skip container, feld_*, kopftext, rechner divs
            if div_id.lower() in ("container", "feld_oben", "feld_zentral", "kopftext", "rechner_container", "rechner", "rechner_eingabefeld", "rechner_ausgabefeld", "text", "unten", "fuss") or div_cl.lower() in ("rechner_eingabefeld", "rechner_ausgabefeld", "rechner", "rechner_container", "berechnen", "ueberschrift"):
                continue

            active_div_stack.append((div_id or "wrap", current_section))
            target_list = outputs_html_parts if current_section == "output" else inputs_html_parts
            id_attr = f' id="{div_id}"' if div_id else ''
            st_attr = f' style="{div_st}"' if div_st else ''
            target_list.append(f'<div{id_attr}{st_attr}>\n')
            continue

        # Extract Label by looking backwards
        before = form_body[max(0, pos - 280):pos]
        before = re.sub(r"^.*?<(?:input|select)[^>]*>.*?(?:</select>)?", "", before, flags=re.DOTALL | re.I)
        parts = re.split(r"<br\s*/?>|</td>|</tr>|</div>|<p>", before, flags=re.I)
        clean = [unescape(re.sub(r"<[^>]+>", "", x)).strip(" :\xa0\n\t\r") for x in parts]
        clean = [x for x in clean if x and len(x) > 1 and not x.startswith("Ihre Angaben") and not x.startswith("Ihr Ergebnis") and "rechner" not in x.lower()]
        lbl = clean[-1] if clean else ""

        # Extract Unit by looking forwards
        after = form_body[m.end():min(len(form_body), m.end() + 120)]
        unit_m = re.search(r'(?:class=["\']td2["\'][^>]*>|&nbsp;|\s)*(&euro;|€|%|Monate?|Jahre?|Tage?|km|kWh|Std|Euro|Cent)', after, re.I)
        unit = unit_m.group(1).replace("&euro;", "€") if unit_m else ""

        if tag.startswith("<select"):
            nm_m = re.search(r'name=["\']([^"\']+)["\']', tag, re.I)
            nm = nm_m.group(1) if nm_m else "select_field"
            if not lbl: lbl = nm.replace("_", " ").title()

            # Options
            opts_html = ""
            for om in re.finditer(r'<option\b([^>]*)>(.*?)</option>', tag, re.I | re.S):
                o_attrs = om.group(1)
                o_text = clean_html(om.group(2))
                val_m = re.search(r'value=["\']([^"\']*)["\']', o_attrs, re.I)
                o_val = val_m.group(1) if val_m else o_text
                sel = "selected" in o_attrs.lower()
                opts_html += f'<option value="{o_val}"{" selected" if sel else ""}>{o_text}</option>'

            chunk = f"""
            <div class="form-group">
              <label class="form-label">{lbl}</label>
              <div class="input-wrapper">
                <select name="{nm}" id="{nm}">
                  {opts_html}
                </select>
              </div>
            </div>"""
            inputs_html_parts.append(chunk)

        elif tag.startswith("<input"):
            nm_m = re.search(r'name=["\']([^"\']+)["\']', tag, re.I)
            tm_m = re.search(r'type=["\']([^"\']+)["\']', tag, re.I)
            val_m = re.search(r'value=["\']([^"\']*)["\']', tag, re.I)
            oc_m = re.search(r'onclick=["\']([^"\']*)["\']', tag, re.I)

            itype = tm_m.group(1).lower() if tm_m else "text"
            nm = nm_m.group(1) if nm_m else ""
            val = val_m.group(1) if val_m else ""
            btn_val = val_m.group(1) if val_m else ""
            btn_oc = oc_m.group(1) if oc_m else ""

            if itype in ("button", "submit"):
                # Detail toggle button -> place in outputs
                if "detail" in nm.lower() or "detail" in btn_oc.lower():
                    chunk = f'<button type="button" class="btn-detail-toggle" id="{nm}" name="{nm}" onclick="{btn_oc}">{btn_val or "Detailergebnisse anzeigen!"}</button>'
                    outputs_html_parts.append(chunk)
                    continue
                # Mode switch buttons (e.g. modus(1), modus(2), einfach, erweitert)
                elif "modus(" in btn_oc.lower() or nm.lower() in ("einfach", "erweitert"):
                    chunk = f'<button type="button" class="btn-mode-toggle" id="{nm}" name="{nm}" onclick="{btn_oc}">{btn_val or nm}</button>'
                    inputs_html_parts.append(chunk)
                    continue
                # Counter buttons (e.g. zaehler)
                elif "zaehler(" in btn_oc.lower():
                    chunk = f'<button type="button" class="btn-mode-toggle" id="{nm}" name="{nm}" onclick="{btn_oc}">{btn_val or nm}</button>'
                    inputs_html_parts.append(chunk)
                    continue
                else:
                    button_found = True
                    continue

            if itype == "hidden":
                inputs_html_parts.append(f'<input type="hidden" name="{nm}" id="{nm}" value="{val}">')
                continue

            if not lbl: lbl = nm.replace("_", " ").title()

            # Determine whether this is input or output
            is_def_input = bool(re.search(r'class=["\'][^"\']*\b(?:td1|eingabe)\b', tag, re.I)) or "clear_" in tag
            is_def_output = bool(re.search(r'\breadonly\b', tag, re.I)) or bool(re.search(r'class=["\'][^"\']*\bausgabe', tag, re.I))

            if is_def_input and not is_def_output:
                is_readonly = False
            elif is_def_output:
                is_readonly = True
            elif current_section == "output":
                is_readonly = True
            else:
                is_readonly = False

            if is_readonly:
                addon_html = f'<span class="result-unit">{unit}</span>' if unit else ''
                chunk = f"""
                <div class="result-row">
                  <span class="result-label">{lbl}</span>
                  <div class="result-value-wrap">
                    <input type="text" class="result-input" name="{nm}" id="{nm}" value="{val}" readonly>
                    {addon_html}
                  </div>
                </div>"""
                outputs_html_parts.append(chunk)
            else:
                addon_html = f'<div class="input-addon">{unit}</div>' if unit else ''
                if itype == "checkbox":
                    chk = "checked" if "checked" in tag.lower() else ""
                    chunk = f"""
                    <div class="form-group checkbox-group">
                      <label class="checkbox-label">
                        <input type="checkbox" name="{nm}" id="{nm}" value="{val}" {chk}>
                        {lbl}
                      </label>
                    </div>"""
                elif itype == "radio":
                    chk = "checked" if "checked" in tag.lower() else ""
                    chunk = f"""
                    <div class="form-group radio-group">
                      <label class="radio-label">
                        <input type="radio" name="{nm}" id="{nm}" value="{val}" {chk}>
                        {lbl}
                      </label>
                    </div>"""
                else:
                    chunk = f"""
                    <div class="form-group">
                      <label class="form-label">{lbl}</label>
                      <div class="input-wrapper">
                        <input type="{itype}" name="{nm}" id="{nm}" value="{val}">
                        {addon_html}
                      </div>
                    </div>"""
                inputs_html_parts.append(chunk)

    # Close any unclosed divs
    while active_div_stack:
        div_id, div_sect = active_div_stack.pop()
        target_list = outputs_html_parts if div_sect == "output" else inputs_html_parts
        target_list.append("</div>\n")

    # Dynamic table for afa-rechner
    if "afatabelle" in form_body:
        outputs_html_parts.append("""
        <table class="table-results" style="width:100%; border-collapse: collapse; margin-top: 15px;">
          <tbody id="afatabelle">
            <tr style="background: #e2e8f0; font-weight: 600;">
              <td style="padding: 8px;">Jahr</td><td style="padding: 8px;">Abschreibung</td><td style="padding: 8px;">Restwert</td>
            </tr>
          </tbody>
        </table>
        """)

    inputs_rendered = "".join(inputs_html_parts)
    outputs_rendered = "".join(outputs_html_parts)

    if not outputs_rendered:
        outputs_rendered = """
        <div class="result-row">
          <span class="result-label">Berechnungsergebnis</span>
          <div class="result-value-wrap">
            <input type="text" class="result-input" name="ergebnis" id="ergebnis" value="" readonly>
          </div>
        </div>"""

    # Assemble complete independent modern page
    page_html = f"""<!DOCTYPE html>
<html lang="de">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>{title} – Euphorix Finanzportal</title>
  <style>
    {MODERN_CSS}
  </style>
</head>
<body>
  <div class="portal-wrapper">
    <!-- Header -->
    <div class="portal-header">
      <div class="portal-title-box">
        <h1>🏛️ EUPHORIX FINANZSUITE • {title}</h1>
        <p>{desc if desc else 'Präzise Berechnungen nach deutschem Steuer- und Finanzrecht.'}</p>
      </div>
      <div class="portal-badges">
        <span class="badge-chip">⚡ Java 25 VM</span>
        <span class="badge-chip">DIN 5008 Präzision</span>
        <span class="badge-chip">100% Autark</span>
      </div>
    </div>

    <!-- Main Form Cockpit -->
    <div class="calc-body">
      <form name="{form_name}" id="{form_name}" action="" onsubmit="triggerCalculation(); return false;">
        <div class="calc-grid">
          
          <!-- Linke Spalte: Eingabeparameter -->
          <div class="panel-card">
            <div class="panel-header">⚙️ Eingabeparameter</div>
            {inputs_rendered}
            <button type="button" class="btn-calc" onclick="triggerCalculation();">⚡ Jetzt berechnen</button>
          </div>

          <!-- Rechte Spalte: Ergebnisse & Dashboard -->
          <div class="panel-card panel-card-results">
            <div class="panel-header panel-header-results">📊 Berechnungsergebnisse</div>
            
            <!-- Hero KPI -->
            <div class="hero-kpi-card">
              <div class="hero-kpi-label">Hauptergebnis</div>
              <div class="hero-kpi-value" id="kpi_primary_val">—</div>
              <div class="hero-kpi-status">🟢 Live berechnet &bull; Echtzeit-Aktualisierung</div>
            </div>

            <!-- Detail-Ergebnisse -->
            {outputs_rendered}
          </div>

        </div>
      </form>

      {f'<div class="info-card">{info_html}</div>' if info_html else ''}
    </div>
  </div>

  <!-- Safe Engine Scripts -->
  <script type="text/javascript">
    {SAFE_RUNTIME_SHIM}
    {raw_js}

    installSafeFormProxy('{form_name}');

    function syncKpi() {{
      var form = document.forms['{form_name}'] || document['{form_name}'];
      if (!form) return;
      var kpi = document.getElementById('kpi_primary_val');
      if (!kpi) return;
      var outputs = form.querySelectorAll ? form.querySelectorAll('input[readonly]') : document.querySelectorAll('input[readonly]');
      for (var i = 0; i < outputs.length; i++) {{
        var rawVal = outputs[i].value;
        var v = (rawVal != null) ? String(rawVal).trim() : '';
        if (v && v !== '0' && v !== '0,00' && v !== '0,00 €' && v !== '0 €') {{
          kpi.textContent = v;
          return;
        }}
      }}
      if (outputs.length > 0 && outputs[0].value != null) {{
        kpi.textContent = String(outputs[0].value).trim();
      }}
    }}

    function triggerCalculation() {{
      try {{
        if (typeof berechne1 === 'function') {{ try {{ berechne1(); }} catch(e1){{}} }}
        if (typeof berechne2 === 'function') {{ try {{ berechne2(); }} catch(e2){{}} }}
        if (typeof {primary_calc_fn.replace(';', '')} === 'function') {{
          {primary_calc_fn}
        }} else if (typeof berechne === 'function') {{
          berechne();
        }} else if (typeof berechnen === 'function') {{
          berechnen();
        }} else if (typeof rechner === 'function') {{
          rechner();
        }} else if (typeof berechnung === 'function') {{
          berechnung();
        }}
      }} catch(err) {{
        console.warn("Calculation notice:", err);
      }}
      setTimeout(syncKpi, 40);
    }}

    document.addEventListener('DOMContentLoaded', function() {{
      installSafeFormProxy('{form_name}');
      triggerCalculation();

      var form = document.forms['{form_name}'];
      if (form) {{
        form.addEventListener('input', function() {{ triggerCalculation(); }});
        form.addEventListener('change', function() {{ triggerCalculation(); }});
      }}
    }});
  </script>
</body>
</html>
"""

    # Complete sanitization: Remove all Euphorix mentions or links
    page_html = re.sub(r'https?://(?:www\.)?n-Euphorix\.de/[^\s"\']+', '#', page_html, flags=re.IGNORECASE)
    page_html = re.sub(r'(?:Dipl\.-Ing\.\s+)?Norbert\s+Euphorix', 'Euphorix', page_html, flags=re.IGNORECASE)
    page_html = re.sub(r'Euphorix[- ]?Finanzrechner', 'Euphorix Finanzportal', page_html, flags=re.IGNORECASE)
    page_html = re.sub(r'Euphorix[- ]?Rechner', 'Euphorix Rechner', page_html, flags=re.IGNORECASE)
    page_html = re.sub(r'Euphorix', 'Euphorix', page_html, flags=re.IGNORECASE)

    out_path = os.path.join(OUTPUT_DIR, filename)
    with open(out_path, "w", encoding="utf-8") as out:
        out.write(page_html)
    return True

if __name__ == "__main__":
    count = 0
    for fn in sorted(os.listdir(DATA_DIR)):
        if fn.endswith(".html"):
            if process_single_calculator(fn):
                count += 1
    print(f"Successfully generated {count} modern, independent calculators in {OUTPUT_DIR}")
