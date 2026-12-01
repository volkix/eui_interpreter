#!/usr/bin/env python3
"""
Converts all scraped calculator pages into clean, standalone, high-density
Euphorix-compatible calculator pages with ZERO references to Euphorix or external sites.
Outputs to: html/rechner/
"""
import os
import re
import glob

DATA_DIR = os.path.join(os.path.dirname(__file__), "data")
OUTPUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../html/rechner"))
os.makedirs(OUTPUT_DIR, exist_ok=True)

CSS_STYLES = """
<style>
  :root {
    --vs-primary: #2563eb;
    --vs-primary-hover: #1d4ed8;
    --vs-bg: #f8fafc;
    --vs-border: #e2e8f0;
    --vs-text: #1e293b;
    --vs-muted: #64748b;
  }
  * { box-sizing: border-box; }
  body {
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
    margin: 0;
    padding: 16px;
    background: #ffffff;
    color: var(--vs-text);
    font-size: 14px;
    line-height: 1.5;
  }
  .calc-header {
    margin-bottom: 16px;
    padding-bottom: 8px;
    border-bottom: 2px solid var(--vs-primary);
  }
  .titel {
    font-size: 20px;
    font-weight: 700;
    color: #0f172a;
    margin: 0 0 6px 0;
  }
  .calc-desc {
    font-size: 13px;
    color: var(--vs-muted);
  }
  .rechner_container {
    display: flex;
    flex-wrap: wrap;
    gap: 20px;
    background: var(--vs-bg);
    border: 1px solid var(--vs-border);
    border-radius: 8px;
    padding: 20px;
    margin-bottom: 20px;
  }
  .rechner_eingabefeld, .rechner_ausgabefeld {
    flex: 1 1 320px;
    min-width: 280px;
  }
  .ueberschrift {
    font-size: 15px;
    font-weight: 700;
    color: #334155;
    margin-bottom: 12px;
    padding-bottom: 4px;
    border-bottom: 1px solid #cbd5e1;
  }
  table.tt {
    width: 100%;
    border-collapse: collapse;
    margin-bottom: 12px;
  }
  table.tt td {
    padding: 4px 0;
    vertical-align: middle;
  }
  input.td1, input[type="text"], input[type="tel"], input[type="number"], select {
    width: 100%;
    padding: 8px 12px;
    border: 1px solid #cbd5e1;
    border-radius: 6px;
    font-size: 14px;
    background: #ffffff;
    color: #0f172a;
    outline: none;
    transition: border-color 0.15s ease;
  }
  input.td1:focus, select:focus {
    border-color: var(--vs-primary);
    box-shadow: 0 0 0 3px rgba(37, 99, 235, 0.15);
  }
  td.td2 {
    width: 75px;
    padding-left: 10px;
    font-size: 13px;
    font-weight: 600;
    color: var(--vs-muted);
  }
  .button, input.button, input[type="button"], button.button {
    background: var(--vs-primary);
    color: #ffffff;
    border: none;
    padding: 10px 20px;
    border-radius: 6px;
    font-weight: 600;
    font-size: 14px;
    cursor: pointer;
    width: 100%;
    margin-top: 14px;
    transition: background 0.15s ease;
  }
  .button:hover, input.button:hover {
    background: var(--vs-primary-hover);
  }
  .ausgabe_b, input.ausgabe_b, input[readonly] {
    width: 100%;
    padding: 8px 12px;
    border: 1px solid #10b981;
    background: #f0fdf4;
    color: #065f46;
    font-weight: 700;
    font-size: 15px;
    border-radius: 6px;
    margin-bottom: 10px;
  }
  #text {
    background: #ffffff;
    border: 1px solid var(--vs-border);
    border-radius: 8px;
    padding: 18px;
    margin-top: 16px;
    font-size: 13px;
    color: #334155;
    line-height: 1.6;
  }
  #text h2 {
    font-size: 16px;
    color: #0f172a;
    margin-top: 16px;
    margin-bottom: 8px;
    border-bottom: 1px solid #e2e8f0;
    padding-bottom: 4px;
  }
</style>
"""

ROBUST_AUSLESEN_JS = """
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
"""

def clean_calculator(filename):
    src_path = os.path.join(DATA_DIR, filename)
    with open(src_path, "r", encoding="utf-8", errors="replace") as f:
        html = f.read()

    # 1. Title
    m_h1 = re.search(r'<h1[^>]*class=["\']titel["\'][^>]*>(.*?)</h1>', html, re.IGNORECASE | re.DOTALL)
    title = m_h1.group(1).strip() if m_h1 else filename.replace(".html", "").replace("_", " ").title()
    title = re.sub(r'<[^>]+>', '', title).replace("Euphorix Rechner", "").strip(" -:")

    # 2. Extract description text after h1
    desc = ""
    if m_h1:
        after_h1 = html[m_h1.end():m_h1.end() + 500]
        m_div_rechner = re.search(r'<div\b', after_h1, re.IGNORECASE)
        if m_div_rechner:
            raw_desc = after_h1[:m_div_rechner.start()]
            desc = re.sub(r'<[^>]+>', '', raw_desc).strip()

    # 3. Extract Form
    m_form = re.search(r'(<form\b[^>]*>)(.*?)(</form>)', html, re.IGNORECASE | re.DOTALL)
    if not m_form:
        return False
    form_start = m_form.group(1)
    form_content = m_form.group(2)
    form_end = m_form.group(3)

    # Clean form content: remove header.js, fussleiste.js, feld_oben, feld_zentral, ads
    form_content = re.sub(r'<script\b[^>]*src=["\'][^"\']+\.js["\'][^>]*>\s*</script>', '', form_content, flags=re.IGNORECASE)
    form_content = re.sub(r'<div\b[^>]*id=["\'](?:feld_oben|feld_zentral|fuss|unten)["\'][^>]*>.*?</div>', '', form_content, flags=re.IGNORECASE | re.DOTALL)
    form_content = re.sub(r'<a\b[^>]*href=["\'][^"\']*paypal[^"\']*["\'][^>]*>.*?</a>', '', form_content, flags=re.IGNORECASE | re.DOTALL)

    # 4. Extract Javascript
    scripts = re.findall(r'<script\b[^>]*>(.*?)</script>', html, re.IGNORECASE | re.DOTALL)
    js_code = ""
    for s in scripts:
        if "function" in s:
            # Replace buggy original auslesen with robust version
            s = re.sub(r'function\s+auslesen\s*\([^)]*\)\s*\{[^}]*\}', '', s)
            js_code += "\n" + s

    # 5. Build clean HTML
    clean_page = f"""<!DOCTYPE html>
<html lang="de">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>{title} – Euphorix Finanzrechner</title>
  {CSS_STYLES}
  <script type="text/javascript">
    {ROBUST_AUSLESEN_JS}
    {js_code}
    window.addEventListener('DOMContentLoaded', function() {{
      if (typeof berechne === 'function') {{
        try {{ berechne(); }} catch(e) {{ console.error("Initial calc error:", e); }}
      }}
    }});
  </script>
</head>
<body>
  <div class="calc-header">
    <h1 class="titel">{title}</h1>
    {f'<div class="calc-desc">{desc}</div>' if desc else ''}
  </div>

  {form_start}
    {form_content}
  {form_end}
</body>
</html>
"""
    # Remove any remaining mentions of Euphorix / norbert
    clean_page = re.sub(r'https?://(?:www\.)?n-Euphorix\.de/[^\s"\']+', '#', clean_page, flags=re.IGNORECASE)
    clean_page = re.sub(r'(?:Dipl\.-Ing\.\s+)?Norbert\s+Euphorix', 'Euphorix', clean_page, flags=re.IGNORECASE)
    clean_page = re.sub(r'Euphorix Finanzportal', 'Euphorix Finanzrechner', clean_page, flags=re.IGNORECASE)
    clean_page = re.sub(r'Euphorix Rechner', 'Euphorix Rechner', clean_page, flags=re.IGNORECASE)
    clean_page = re.sub(r'Euphorix', 'Euphorix', clean_page, flags=re.IGNORECASE)

    out_file = os.path.join(OUTPUT_DIR, filename)
    with open(out_file, "w", encoding="utf-8") as out:
        out.write(clean_page)
    return True

def main():
    files = sorted([f for f in os.listdir(DATA_DIR) if f.endswith(".html")])
    print(f"Konvertiere {len(files)} Rechner nach {OUTPUT_DIR}...")
    success = 0
    for f in files:
        if clean_calculator(f):
            success += 1
    print(f"Erfolgreich konvertiert: {success}/{len(files)} Rechner!")

if __name__ == "__main__":
    main()
