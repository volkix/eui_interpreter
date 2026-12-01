#!/usr/bin/env python3
"""
Euphorix Calculator Extractor
Extracts form inputs, outputs, labels, descriptions, and JS calculation functions.
Generates tools/Euphorix/calculators.json
"""
import os
import re
import json
from html import unescape

DATA_DIR = os.path.join(os.path.dirname(__file__), "data")
OUTPUT_JSON = os.path.join(os.path.dirname(__file__), "calculators.json")

def clean_html(text):
    if not text:
        return ""
    # remove tags
    text = re.sub(r'<[^>]+>', ' ', text)
    text = unescape(text)
    text = re.sub(r'\s+', ' ', text).strip()
    return text

def parse_calculator_page(filename, content):
    calc = {
        "id": filename.replace(".html", ""),
        "filename": filename,
        "title": "",
        "description": "",
        "form_name": "",
        "inputs": [],
        "outputs": [],
        "scripts": [],
        "berechne_code": ""
    }

    # 1. Title
    m_h1 = re.search(r'<h1[^>]*>(.*?)</h1>', content, re.IGNORECASE | re.DOTALL)
    if m_h1:
        calc["title"] = clean_html(m_h1.group(1))
    else:
        m_title = re.search(r'<title>(.*?)</title>', content, re.IGNORECASE | re.DOTALL)
        if m_title:
            calc["title"] = clean_html(m_title.group(1))
    calc["title"] = calc["title"].replace("Euphorix Rechner", "").strip(" -:")

    # 2. Description
    m_desc = re.search(r'<meta\s+name=["\']description["\']\s+content=["\'](.*?)["\']', content, re.IGNORECASE)
    if m_desc:
        calc["description"] = clean_html(m_desc.group(1))
    else:
        m_kopf = re.search(r'<div\s+id=["\']kopftext["\']>(.*?)</div>', content, re.IGNORECASE | re.DOTALL)
        if m_kopf:
            calc["description"] = clean_html(m_kopf.group(1))

    # 3. Form Name
    m_form = re.search(r'<form\s+[^>]*name=["\'](.*?)["\']', content, re.IGNORECASE)
    if m_form:
        calc["form_name"] = m_form.group(1)

    # 4. Extract Javascript
    scripts = re.findall(r'<script\b[^>]*>(.*?)</script>', content, re.IGNORECASE | re.DOTALL)
    for s in scripts:
        # Ignore external script loaders (like header.js, datenschutz.js)
        if "function" in s or "var " in s:
            calc["scripts"].append(s.strip())
            if "function berechne" in s:
                calc["berechne_code"] += "\n" + s.strip()

    # 5. Extract Inputs & Outputs
    # Look for table rows or input divs
    input_pattern = re.compile(r'<input\s+([^>]*?)>', re.IGNORECASE)
    for m in input_pattern.finditer(content):
        attrs = m.group(1)
        name_m = re.search(r'name=["\'](.*?)["\']', attrs, re.IGNORECASE)
        val_m = re.search(r'value=["\'](.*?)["\']', attrs, re.IGNORECASE)
        type_m = re.search(r'type=["\'](.*?)["\']', attrs, re.IGNORECASE)
        readonly = "readonly" in attrs.lower()
        
        if not name_m:
            continue
        name = name_m.group(1)
        val = val_m.group(1) if val_m else ""
        itype = type_m.group(1).lower() if type_m else "text"

        if itype in ("button", "submit", "reset", "hidden"):
            continue

        # Determine context/label
        start_pos = max(0, m.start() - 200)
        prefix = content[start_pos:m.start()]
        # find closest preceding text
        prefix_clean = clean_html(prefix)
        parts = prefix_clean.split(".")
        label = parts[-1].strip() if parts else prefix_clean
        # check suffix (e.g. € or % or Jahre)
        suffix_pos = min(len(content), m.end() + 100)
        suffix = content[m.end():suffix_pos]
        unit_m = re.search(r'(&euro;|€|%|Monate?|Jahre?|Tage?|km|kWh|Std|Euro)', suffix, re.IGNORECASE)
        unit = unit_m.group(1).replace("&euro;", "€") if unit_m else ""

        field_obj = {
            "name": name,
            "type": itype,
            "default": val,
            "label": label[:50].strip(),
            "unit": unit
        }

        if readonly or "ausgabe" in attrs.lower() or "ergebnis" in name.lower():
            calc["outputs"].append(field_obj)
        else:
            calc["inputs"].append(field_obj)

    # Extract Selects
    select_pattern = re.compile(r'<select\s+([^>]*?)>(.*?)</select>', re.IGNORECASE | re.DOTALL)
    for m in select_pattern.finditer(content):
        attrs = m.group(1)
        options_html = m.group(2)
        name_m = re.search(r'name=["\'](.*?)["\']', attrs, re.IGNORECASE)
        if not name_m:
            continue
        name = name_m.group(1)
        options = []
        for opt in re.findall(r'<option\s*([^>]*)>(.*?)</option>', options_html, re.IGNORECASE):
            val_m = re.search(r'value=["\'](.*?)["\']', opt[0], re.IGNORECASE)
            opt_val = val_m.group(1) if val_m else clean_html(opt[1])
            opt_text = clean_html(opt[1])
            selected = "selected" in opt[0].lower()
            options.append({"value": opt_val, "text": opt_text, "selected": selected})
        
        calc["inputs"].append({
            "name": name,
            "type": "select",
            "options": options,
            "default": options[0]["value"] if options else "",
            "label": name,
            "unit": ""
        })

    return calc

def main():
    files = sorted([f for f in os.listdir(DATA_DIR) if f.endswith(".html")])
    print(f"Verarbeite {len(files)} Rechnerdateien...")
    calculators = []

    for f in files:
        filepath = os.path.join(DATA_DIR, f)
        with open(filepath, "r", encoding="utf-8", errors="replace") as fp:
            content = fp.read()
        calc = parse_calculator_page(f, content)
        if calc["title"] and (calc["inputs"] or calc["berechne_code"]):
            calculators.append(calc)

    print(f"Erfolgreich extrahiert: {len(calculators)} Rechner")
    with open(OUTPUT_JSON, "w", encoding="utf-8") as out:
        json.dump(calculators, out, indent=2, ensure_ascii=False)
    print(f"Gespeichert in: {OUTPUT_JSON}")

if __name__ == "__main__":
    main()
