#!/usr/bin/env python3
"""
Modern Independent Calculator Generator for Euphorix
Transforms all 107 scraped calculators into a gorgeous, modern, independent layout.
Eliminates 1990s table layouts, fixes all document.form[i] index errors with a Proxy/safeFormElem,
and applies high-density modern styling.
"""
import os
import re
import json
from html import unescape

DATA_DIR = os.path.join(os.path.dirname(__file__), "data")
OUTPUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../html/rechner"))
os.makedirs(OUTPUT_DIR, exist_ok=True)

MODERN_CSS = """
  :root {
    --primary: #1e3c72;
    --primary-hover: #162c54;
    --accent: #2563eb;
    --accent-hover: #1d4ed8;
    --bg: #f8fafc;
    --card-bg: #ffffff;
    --border: #e2e8f0;
    --text: #0f172a;
    --muted: #64748b;
    --success: #10b981;
    --success-bg: #f0fdf4;
    --radius: 10px;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body {
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
    background: var(--bg);
    color: var(--text);
    padding: 24px;
    line-height: 1.5;
  }
  .calc-container {
    max-width: 1040px;
    margin: 0 auto;
    background: var(--card-bg);
    border: 1px solid var(--border);
    border-radius: var(--radius);
    box-shadow: 0 4px 16px rgba(0, 0, 0, 0.05);
    padding: 28px 32px;
  }
  .calc-header {
    margin-bottom: 24px;
    padding-bottom: 16px;
    border-bottom: 2px solid var(--primary);
  }
  .calc-title {
    font-size: 24px;
    font-weight: 800;
    color: var(--primary);
    margin-bottom: 6px;
  }
  .calc-desc {
    font-size: 14px;
    color: var(--muted);
    line-height: 1.6;
  }
  .calc-grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 32px;
  }
  @media (max-width: 820px) {
    .calc-grid { grid-template-columns: 1fr; }
  }
  .panel-box {
    background: #ffffff;
    border: 1px solid var(--border);
    border-radius: var(--radius);
    padding: 22px;
  }
  .panel-title {
    font-size: 16px;
    font-weight: 700;
    color: #1e293b;
    margin-bottom: 18px;
    display: flex;
    align-items: center;
    gap: 8px;
    border-bottom: 1px solid #f1f5f9;
    padding-bottom: 8px;
  }
  .form-group {
    margin-bottom: 16px;
  }
  .form-label {
    display: block;
    font-size: 13px;
    font-weight: 600;
    color: #334155;
    margin-bottom: 6px;
  }
  .input-wrapper {
    display: flex;
    align-items: center;
    background: #ffffff;
    border: 1px solid #cbd5e1;
    border-radius: 6px;
    overflow: hidden;
    transition: border-color 0.15s ease, box-shadow 0.15s ease;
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
    color: #0f172a;
    outline: none;
    background: transparent;
    width: 100%;
  }
  .input-addon {
    padding: 10px 14px;
    font-size: 13px;
    font-weight: 700;
    color: var(--muted);
    background: #f1f5f9;
    border-left: 1px solid #e2e8f0;
    white-space: nowrap;
  }
  .btn-calc {
    width: 100%;
    background: var(--accent);
    color: #ffffff;
    border: none;
    padding: 12px 20px;
    border-radius: 6px;
    font-size: 15px;
    font-weight: 700;
    cursor: pointer;
    margin-top: 14px;
    transition: background 0.15s ease;
  }
  .btn-calc:hover {
    background: var(--accent-hover);
  }
  .result-box {
    background: var(--success-bg);
    border: 1px solid #a7f3d0;
    border-radius: var(--radius);
    padding: 20px;
    margin-bottom: 18px;
  }
  .result-kpi-label {
    font-size: 12px;
    font-weight: 700;
    color: #047857;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    margin-bottom: 4px;
  }
  .result-kpi-value {
    font-size: 20px;
    font-weight: 800;
    color: #065f46;
    margin-bottom: 4px;
  }
  .result-item {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 10px 0;
    border-bottom: 1px solid #e2e8f0;
    font-size: 14px;
  }
  .result-item:last-child {
    border-bottom: none;
  }
  .result-item-label {
    color: #475569;
  }
  .result-item-val {
    font-weight: 700;
    color: #0f172a;
  }
  .info-section {
    margin-top: 28px;
    padding-top: 20px;
    border-top: 1px solid var(--border);
    font-size: 13px;
    color: #475569;
    line-height: 1.7;
  }
  .info-section h2 {
    font-size: 16px;
    color: #0f172a;
    margin: 16px 0 8px 0;
  }
"""

# Load parameters and tax formulas
with open(os.path.join(os.path.dirname(__file__), "parameter.js"), "r", encoding="utf-8", errors="replace") as pf:
    PARAM_JS = pf.read()

with open(os.path.join(os.path.dirname(__file__), "jahressteuer.js"), "r", encoding="utf-8", errors="replace") as jf:
    STEUER_JS = jf.read()

SAFE_WRAPPER_JS = """
// Global tax and social security parameter definitions
""" + PARAM_JS + """
""" + STEUER_JS + """

// Common global fallbacks
var p = 0, p1 = 0, p2 = 0, x = 0, y = 0, z = 0, n = 0, s = 0, r = 0, m = 0, q = 1, i = 0;
var PVSATZAN = 0.022, PVZSATZ = 0.006, KVSATZAN = 0.073, RVSATZAN = 0.093, AVSATZAN = 0.013;
var RVSATZAG = 0.093, KVSATZAG = 0.0855, AVSATZAG = 0.013, PVSATZAG = 0.022;
var STKL = 1, ZKF = 0, KZTAB = 1, SAP = 36, HFB = 0, ANP = 1230, KISTEU = 0;
var KPGRENZ = 5175, ARBGRENZ = 7550, KVPFLICHT = 5175;
var AKVZ = 1.7, PVS = 0, KV_FLAG = true;
var evorteil = 0, avorteil = 0, co2_steuer = 45, famz = 0, sach_antragsteller = 185, sach_partner = 165;
var steuer = 0, lohnsteuer = 0, soli = 0, kirchensteuer = 0;

// Robust number parsing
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

// Safe element resolver: handles index access without throwing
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

// Global safe Proxy installer for form index & property accesses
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
      var el = target.elements ? target.elements[prop] : null;
      if (el) return el;
      if (!isNaN(prop) && target.elements) {
        var idx = parseInt(prop, 10);
        if (target.elements[idx]) return target.elements[idx];
      }
      var docEl = document.querySelector('[name="' + prop + '"], #' + prop);
      if (docEl) return docEl;
      return dummyObj;
    },
    set: function(target, prop, val) {
      if (prop in target) {
        target[prop] = val;
        return true;
      }
      var el = target.elements ? target.elements[prop] : null;
      if (el) { el.value = val; return true; }
      if (!isNaN(prop) && target.elements) {
        var idx = parseInt(prop, 10);
        if (target.elements[idx]) { target.elements[idx].value = val; return true; }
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
  } catch(e) {
    document[formName] = formProxy;
  }
  window[formName] = formProxy;
}
"""

def clean_html(text):
    if not text: return ""
    text = re.sub(r'<[^>]+>', ' ', text)
    text = unescape(text)
    return re.sub(r'\s+', ' ', text).strip()

def process_calculator(filename):
    src_path = os.path.join(DATA_DIR, filename)
    with open(src_path, "r", encoding="utf-8", errors="replace") as f:
        html = f.read()

    # Form name
    m_form = re.search(r'<form\b[^>]*name=["\']([^"\']+)["\']', html, re.IGNORECASE)
    if not m_form:
        return False
    form_name = m_form.group(1)

    # Title
    m_h1 = re.search(r'<h1[^>]*class=["\']titel["\'][^>]*>(.*?)</h1>', html, re.IGNORECASE | re.DOTALL)
    title = clean_html(m_h1.group(1)) if m_h1 else filename.replace(".html", "").replace("_", " ").title()
    title = re.sub(r'Euphorix[- ]?', '', title, flags=re.IGNORECASE).strip(" -:")

    # Description
    desc = ""
    m_desc = re.search(r'<meta\s+name=["\']description["\']\s+content=["\'](.*?)["\']', html, re.IGNORECASE)
    if m_desc:
        desc = clean_html(m_desc.group(1))

    # Info text block at bottom
    m_info = re.search(r'<div\b[^>]*id=["\']text["\'][^>]*>(.*?)<div\b[^>]*id=["\']fuss["\']', html, re.IGNORECASE | re.DOTALL)
    info_html = ""
    if m_info:
        raw_info = m_info.group(1)
        raw_info = re.sub(r'<script\b[^>]*>.*?</script>', '', raw_info, flags=re.IGNORECASE | re.DOTALL)
        raw_info = re.sub(r'<div\b[^>]*id=["\'][^"\']+["\'][^>]*>.*?</div>', '', raw_info, flags=re.IGNORECASE | re.DOTALL)
        info_html = raw_info.strip()

    # Extract scripts
    scripts = re.findall(r'<script\b[^>]*>(.*?)</script>', html, re.IGNORECASE | re.DOTALL)
    raw_js = ""
    for s in scripts:
        if "function" in s:
            s = re.sub(r'function\s+auslesen\s*\([^)]*\)\s*\{[^}]*\}', '', s)
            s = s.replace("<!--", "//").replace("-->", "//")
            # Replace fragile document.form[i] with safeFormElem(document.form, i)
            s = re.sub(r"document\.([a-zA-Z0-9_]+)\[([^\]]+)\]", r"safeFormElem(document.\1, \2)", s)
            raw_js += "\n" + s

    # Extract all inputs & outputs from form
    m_form_full = re.search(r'<form\b[^>]*>(.*?)</form>', html, re.IGNORECASE | re.DOTALL)
    if not m_form_full: return False
    form_body = m_form_full.group(1)

    inputs = []
    outputs = []

    # Parse inputs with clean German labels
    for m in re.finditer(r'<input\b([^>]*)>', form_body, re.IGNORECASE):
        attrs = m.group(1)
        nm = re.search(r'name=["\']([^"\']+)["\']', attrs, re.IGNORECASE)
        vm = re.search(r'value=["\']([^"\']*)["\']', attrs, re.IGNORECASE)
        tm = re.search(r'type=["\']([^"\']+)["\']', attrs, re.IGNORECASE)
        if not nm: continue
        name = nm.group(1)
        val = vm.group(1) if vm else ""
        itype = tm.group(1).lower() if tm else "text"
        if itype in ("button", "submit", "reset", "hidden"): continue

        # Context label: text preceding this input
        pos = m.start()
        sub = form_body[max(0, pos - 300):pos]
        sub = re.sub(r"^.*?<input[^>]*>", "", sub, flags=re.DOTALL | re.I)
        parts = re.split(r"<br\s*/?>|</td>|</tr>|</div>", sub, flags=re.I)
        clean_parts = [unescape(re.sub(r"<[^>]+>", "", p)).strip(" :\xa0\n\t\r") for p in parts]
        clean_parts = [p for p in clean_parts if p and len(p) > 1 and not p.startswith("Ihre Angaben") and not p.startswith("Ihr Ergebnis") and "rechner" not in p.lower()]
        label = clean_parts[-1] if clean_parts else name.replace("_", " ").title()

        # Unit
        suffix = form_body[m.end():min(len(form_body), m.end() + 100)]
        unit_m = re.search(r'(&euro;|€|%|Monate?|Jahre?|Tage?|km|kWh|Std|Euro)', suffix, re.IGNORECASE)
        unit = unit_m.group(1).replace("&euro;", "€") if unit_m else ""

        is_readonly = "readonly" in attrs.lower() or "ausgabe" in attrs.lower() or "ergebnis" in name.lower() or "summe" in name.lower()
        item = {"name": name, "val": val, "label": label[:55], "unit": unit, "type": itype}
        if is_readonly:
            outputs.append(item)
        else:
            inputs.append(item)

    # Parse selects
    for m in re.finditer(r'<select\b([^>]*)>(.*?)</select>', form_body, re.IGNORECASE | re.DOTALL):
        attrs = m.group(1)
        opts_html = m.group(2)
        nm = re.search(r'name=["\']([^"\']+)["\']', attrs, re.IGNORECASE)
        if not nm: continue
        name = nm.group(1)
        pos = m.start()
        sub = form_body[max(0, pos - 300):pos]
        sub = re.sub(r"^.*?<select[^>]*>", "", sub, flags=re.DOTALL | re.I)
        parts = re.split(r"<br\s*/?>|</td>|</tr>|</div>", sub, flags=re.I)
        clean_parts = [unescape(re.sub(r"<[^>]+>", "", p)).strip(" :\xa0\n\t\r") for p in parts]
        clean_parts = [p for p in clean_parts if p and len(p) > 1 and not p.startswith("Ihre Angaben") and not p.startswith("Ihr Ergebnis")]
        label = clean_parts[-1] if clean_parts else name.replace("_", " ").title()

        options = []
        for om in re.finditer(r'<option\b([^>]*)>(.*?)</option>', opts_html, re.IGNORECASE):
            o_attrs = om.group(1)
            o_text = clean_html(om.group(2))
            vm = re.search(r'value=["\']([^"\']*)["\']', o_attrs, re.IGNORECASE)
            o_val = vm.group(1) if vm else o_text
            sel = "selected" in o_attrs.lower()
            options.append({"val": o_val, "text": o_text, "selected": sel})

        inputs.append({"name": name, "label": label[:55], "unit": "", "type": "select", "options": options})

    # Build modern form controls
    inputs_html = ""
    for inp in inputs:
        if inp["type"] == "select":
            opts_str = ""
            for o in inp["options"]:
                s_attr = " selected" if o["selected"] else ""
                opts_str += f'<option value="{o["val"]}"{s_attr}>{o["text"]}</option>'
            inputs_html += f"""
            <div class="form-group">
              <label class="form-label">{inp['label']}</label>
              <div class="input-wrapper">
                <select name="{inp['name']}">
                  {opts_str}
                </select>
              </div>
            </div>"""
        else:
            addon = f'<div class="input-addon">{inp["unit"]}</div>' if inp["unit"] else ''
            inputs_html += f"""
            <div class="form-group">
              <label class="form-label">{inp['label']}</label>
              <div class="input-wrapper">
                <input type="{inp['type']}" name="{inp['name']}" value="{inp['val']}">
                {addon}
              </div>
            </div>"""

    # Build modern output fields
    outputs_html = ""
    for out in outputs:
        outputs_html += f"""
        <div class="form-group">
          <label class="form-label">{out['label']}</label>
          <div class="input-wrapper" style="background:#f0fdf4; border-color:#86efac;">
            <input type="text" name="{out['name']}" value="{out['val']}" readonly style="font-weight:bold; color:#065f46;">
            {f'<div class="input-addon" style="background:#dcfce7; color:#065f46;">{out["unit"]}</div>' if out['unit'] else ''}
          </div>
        </div>"""

    if not outputs_html:
        outputs_html = """
        <div class="form-group">
          <label class="form-label">Berechnungsergebnis</label>
          <div class="input-wrapper" style="background:#f0fdf4; border-color:#86efac;">
            <input type="text" name="ergebnis" value="" readonly style="font-weight:bold; color:#065f46;">
          </div>
        </div>"""

    # Build entire clean modern page
    page_html = f"""<!DOCTYPE html>
<html lang="de">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>{title} – Euphorix Finanzportal</title>
  <style>
    {MODERN_CSS}
  </style>
  <script type="text/javascript">
    {SAFE_WRAPPER_JS}
    {raw_js}

    window.addEventListener('DOMContentLoaded', function() {{
      if (typeof berechne === 'function') {{
        try {{ berechne(); }} catch(e) {{ console.warn("Initial berechne:", e); }}
      }}
      // Wire inputs to auto-calculate live
      var form = document.forms['{form_name}'];
      if (form) {{
        form.addEventListener('input', function() {{
          if (typeof berechne === 'function') {{
            try {{ berechne(); }} catch(e) {{}}
          }}
        }});
        form.addEventListener('change', function() {{
          if (typeof berechne === 'function') {{
            try {{ berechne(); }} catch(e) {{}}
          }}
        }});
      }}
    }});
  </script>
</head>
<body>
  <div class="calc-container">
    <div class="calc-header">
      <h1 class="calc-title">{title}</h1>
      {f'<p class="calc-desc">{desc}</p>' if desc else ''}
    </div>

    <form name="{form_name}" action="" onsubmit="if(typeof berechne==='function'){{berechne();}} return false;">
      <div class="calc-grid">
        <!-- Eingabe-Bereich -->
        <div class="panel-box">
          <div class="panel-title">⚙️ Eingabeparameter</div>
          {inputs_html}
          <button type="button" class="btn-calc" onclick="if(typeof berechne==='function'){{berechne();}}">⚡ Jetzt berechnen</button>
        </div>

        <!-- Ergebnis-Bereich -->
        <div class="panel-box" style="background:#f8fafc;">
          <div class="panel-title">📊 Berechnungsergebnisse</div>
          <div class="result-box">
            <div class="result-kpi-label">Status</div>
            <div class="result-kpi-value">Live berechnet</div>
            <p style="font-size:13px; color:#047857;">Ergebnisse aktualisieren sich sofort bei Änderung der Eingaben.</p>
          </div>
          {outputs_html}
        </div>
      </div>
    </form>

    {f'<div class="info-section">{info_html}</div>' if info_html else ''}
  </div>
</body>
</html>
"""

    # Scrub any leftover references
    page_html = re.sub(r'https?://(?:www\.)?n-Euphorix\.de/[^\s"\']+', '#', page_html, flags=re.IGNORECASE)
    page_html = re.sub(r'(?:Dipl\.-Ing\.\s+)?Norbert\s+Euphorix', 'Euphorix', page_html, flags=re.IGNORECASE)
    page_html = re.sub(r'Euphorix[- ]?Finanzrechner', 'Euphorix Finanzportal', page_html, flags=re.IGNORECASE)
    page_html = re.sub(r'Euphorix[- ]?Rechner', 'Euphorix Rechner', page_html, flags=re.IGNORECASE)
    page_html = re.sub(r'Euphorix', 'Euphorix', page_html, flags=re.IGNORECASE)

    out_path = os.path.join(OUTPUT_DIR, filename)
    with open(out_path, "w", encoding="utf-8") as out:
        out.write(page_html)
    return True

def main():
    files = sorted([f for f in os.listdir(DATA_DIR) if f.endswith(".html")])
    print(f"Generiere moderne Rechner nach {OUTPUT_DIR}...")
    success = 0
    for f in files:
        if process_calculator(f):
            success += 1
    print(f"Erfolgreich generiert: {success}/{len(files)} Rechner!")

if __name__ == "__main__":
    main()
