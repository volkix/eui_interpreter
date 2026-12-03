#!/usr/bin/env python3
"""
Erzeugt aus den Daten von tools/generate_referenz.py:
  1. website/referenz.html                (interaktive, flache HTML-Referenz mit Live-Suche & Filter)
  2. website/downloads/FUNKTIONSREFERENZ.pdf (druckfertiges PDF via Headless Chrome)
"""

import html as html_lib
import os
import re
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(__file__))
import generate_referenz as gr

ROOT = gr.ROOT
WEB_REF_HTML = os.path.join(ROOT, "website", "referenz.html")
WEB_REF_PDF = os.path.join(ROOT, "website", "downloads", "FUNKTIONSREFERENZ.pdf")


def esc(s):
    return html_lib.escape(str(s or ""), quote=True)


def inline_md_to_html(s):
    t = esc(s)
    t = re.sub(r"`([^`]+)`", r"<code>\1</code>", t)
    t = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", t)
    t = re.sub(r"\*([^*]+)\*", r"<em>\1</em>", t)
    return t


def collect_all():
    all_files = sorted(
        os.path.relpath(p, gr.EU_INCLUDE).replace("\\", "/")
        for p in __import__("glob").glob(os.path.join(gr.EU_INCLUDE, "**", "*.e"), recursive=True)
    )
    cats = dict(gr.CATEGORIES)
    assigned = set()
    for flist in cats.values():
        assigned.update(flist)
    unassigned = [f for f in all_files if f not in assigned]
    if unassigned:
        cats["2.13 Weitere Include-Module"] = unassigned

    parsed = {}
    for f in all_files:
        parsed[f] = gr.parse_module(f)
    return all_files, cats, parsed


def build_web_html(all_files, cats, parsed):
    total_builtins = sum(len(items) for _, items in gr.BUILTIN_SECTIONS)
    total_mod_routines = sum(len(parsed[f]["routines"]) for f in all_files)
    total_all = total_builtins + total_mod_routines

    # Sidebar & Filter tabs
    filter_tabs = [
        f'<button type="button" class="flat-filter-tab active" data-cat="ALL">Alle ({total_all})</button>',
        f'<button type="button" class="flat-filter-tab" data-cat="builtins">Built-ins ({total_builtins})</button>',
    ]
    sidebar_parts = [
        '<div class="ref-side-group" data-cat="builtins"><div class="ref-side-title">Built-ins</div>'
    ]
    for sec_title, items in gr.BUILTIN_SECTIONS:
        sid = gr.slugify(sec_title)
        short_lbl = re.sub(r"^\d+\.\d+\s*", "", sec_title)
        sidebar_parts.append(f'<a href="#{sid}" class="ref-side-link">{esc(short_lbl)} <span>{len(items)}</span></a>')
    sidebar_parts.append("</div>")

    for cat_title, flist in cats.items():
        cid = gr.slugify(cat_title)
        short_cat = re.sub(r"^\d+\.\d+\s*", "", cat_title)
        cat_cnt = sum(len(parsed[f]["routines"]) for f in flist if f in parsed)
        filter_tabs.append(
            f'<button type="button" class="flat-filter-tab" data-cat="{cid}">{esc(short_cat)} ({cat_cnt})</button>'
        )
        sidebar_parts.append(f'<div class="ref-side-group" data-cat="{cid}"><div class="ref-side-title">{esc(short_cat)}</div>')
        for f in flist:
            if f not in parsed:
                continue
            mid = "mod-" + gr.slugify(f)
            cnt = len(parsed[f]["routines"])
            sidebar_parts.append(f'<a href="#{mid}" class="ref-side-link"><code>{esc(f)}</code> <span>{cnt}</span></a>')
        sidebar_parts.append("</div>")

    # Main content cards
    body_parts = []

    # Part 1: Built-ins
    body_parts.append('<section class="ref-cat-section" data-cat="builtins">')
    body_parts.append('<div class="ref-cat-head"><h2>Teil 1: Fest eingebaute Standardfunktionen &amp; Prozeduren (Built-ins)</h2><p>In jedem Euphorix-Programm ohne <code>include</code> direkt verfügbar.</p></div>')
    for sec_title, items in gr.BUILTIN_SECTIONS:
        sid = gr.slugify(sec_title)
        body_parts.append(f'<div class="ref-mod-block" id="{sid}" data-cat="builtins">')
        body_parts.append(f'<div class="ref-mod-head"><h3>{esc(sec_title)}</h3><span class="meta-tag">{len(items)} Routinen</span></div>')
        for sig, desc, ex in items:
            kw = f"{sig} {desc} builtin standard".lower()
            body_parts.append(
                f'<article class="ref-card" data-search="{esc(kw)}">'
                f'<div class="ref-card-sig"><code>{esc(sig)}</code><span class="ref-badge">Built-in</span></div>'
                f'<p class="ref-card-desc">{inline_md_to_html(desc)}</p>'
                f'<pre class="ref-code"><code>{esc(ex)}</code></pre>'
                f'</article>'
            )
        body_parts.append("</div>")
    body_parts.append("</section>")

    # Part 2: Include modules
    for cat_title, flist in cats.items():
        cid = gr.slugify(cat_title)
        body_parts.append(f'<section class="ref-cat-section" data-cat="{cid}">')
        body_parts.append(f'<div class="ref-cat-head"><h2>{esc(cat_title)}</h2></div>')
        for f in flist:
            if f not in parsed:
                continue
            info = parsed[f]
            mid = "mod-" + gr.slugify(f)
            ns_tag = f'<span class="meta-tag meta-tag-primary">namespace {esc(info["ns"])}</span>' if info["ns"] else ""
            body_parts.append(f'<div class="ref-mod-block" id="{mid}" data-cat="{cid}">')
            body_parts.append(
                f'<div class="ref-mod-head">'
                f'<div><h3><code>{esc(f)}</code> <small style="font-weight:500;color:var(--text-muted);">– {esc(info["title"])}</small></h3>'
                + (f'<p class="ref-mod-desc">{inline_md_to_html(info["desc"])}</p>' if info["desc"] else "")
                + f'</div><div style="display:flex;gap:6px;flex-wrap:wrap;">{ns_tag}<span class="meta-tag">{len(info["routines"])} Routinen</span></div></div>'
            )
            if not info["routines"]:
                ex = f"include {f}"
                if f == "finanz/finanz.e":
                    ex = "include finanz/finanz.e\nsequence kr = calc_kredit(50000.0, 60, 4.5, 1)"
                elif f == "std/hash.e":
                    ex = 'include std/hash.e as h\natom crc = hash("Euphorix", h:ADLER32)'
                kw = f"{f} {info['title']} {info['desc']}".lower()
                body_parts.append(
                    f'<article class="ref-card" data-search="{esc(kw)}">'
                    f'<p class="ref-card-desc">Konstanten-/Typ- oder Sammelmodul (bindet Submodule bzw. Konstanten ein).</p>'
                    f'<pre class="ref-code"><code>{esc(ex)}</code></pre>'
                    f'</article>'
                )
            else:
                for r in info["routines"]:
                    kw = f"{f} {info['ns']} {r['name']} {r['sig']} {r['desc']}".lower()
                    b_cls = "ref-badge-proc" if r["kind"] == "procedure" else "ref-badge"
                    b_lbl = "procedure" if r["kind"] == "procedure" else "function"
                    body_parts.append(
                        f'<article class="ref-card" data-search="{esc(kw)}">'
                        f'<div class="ref-card-sig"><code>{esc(r["sig"])}</code><span class="{b_cls}">{b_lbl}</span></div>'
                        f'<p class="ref-card-desc">{inline_md_to_html(r["desc"])}</p>'
                        f'<pre class="ref-code"><code>{esc(r["example"])}</code></pre>'
                        f'</article>'
                    )
            body_parts.append("</div>")
        body_parts.append("</section>")

    page_html = f"""<!DOCTYPE html>
<html lang="de">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Funktions- &amp; Prozedur-Referenz (1.146 Routinen) – VS IT-Solutions</title>
  <meta name="description" content="Vollständige Euphorix API-Referenz: Alle {total_builtins} Built-in-Routinen und alle {total_mod_routines} öffentlichen Funktionen &amp; Prozeduren aus {len(all_files)} Include-Modulen mit Beispielen.">
  <link rel="stylesheet" href="css/style.css">
  <link rel="icon" href="data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100'><text y='.9em' font-size='90'>⚡</text></svg>">
  <style>
    .ref-layout {{ max-width: 1280px; margin: 0 auto; padding: 28px 24px 64px; display: grid; grid-template-columns: 260px minmax(0, 1fr); gap: 28px; align-items: start; }}
    .ref-sidebar {{ position: sticky; top: 72px; max-height: calc(100vh - 96px); overflow-y: auto; background: #fff; border: 1px solid var(--border-light); border-radius: var(--radius-md); padding: 14px; }}
    .ref-side-group {{ margin-bottom: 14px; }}
    .ref-side-title {{ font-size: 0.72rem; font-weight: 800; text-transform: uppercase; letter-spacing: 0.05em; color: var(--text-muted); padding: 4px 8px; margin-bottom: 4px; }}
    .ref-side-link {{ display: flex; justify-content: space-between; align-items: center; gap: 6px; padding: 5px 8px; border-radius: 4px; text-decoration: none; color: var(--text-body); font-size: 0.8rem; transition: background 0.12s, color 0.12s; }}
    .ref-side-link:hover {{ background: var(--primary-light); color: var(--primary); }}
    .ref-side-link code {{ font-family: var(--font-mono); font-size: 0.76rem; }}
    .ref-side-link span {{ font-size: 0.72rem; color: var(--text-muted); font-weight: 600; }}
    .ref-cat-section {{ margin-bottom: 36px; }}
    .ref-cat-head {{ margin-bottom: 16px; padding-bottom: 10px; border-bottom: 2px solid var(--border-light); }}
    .ref-cat-head h2 {{ font-size: 1.45rem; font-weight: 800; color: var(--text-main); }}
    .ref-cat-head p {{ color: var(--text-muted); font-size: 0.92rem; margin-top: 4px; }}
    .ref-mod-block {{ margin-bottom: 28px; scroll-margin-top: 76px; }}
    .ref-mod-head {{ display: flex; justify-content: space-between; align-items: flex-start; flex-wrap: wrap; gap: 10px; padding: 14px 18px; background: #fff; border: 1px solid var(--border-light); border-left: 3px solid var(--primary); border-radius: var(--radius-sm); margin-bottom: 12px; }}
    .ref-mod-head h3 {{ font-size: 1.05rem; font-weight: 700; color: var(--text-main); }}
    .ref-mod-desc {{ font-size: 0.85rem; color: var(--text-muted); margin-top: 4px; }}
    .ref-card {{ background: #fff; border: 1px solid var(--border-light); border-radius: var(--radius-sm); padding: 16px 18px; margin-bottom: 10px; }}
    .ref-card-sig {{ display: flex; justify-content: space-between; align-items: flex-start; gap: 12px; flex-wrap: wrap; margin-bottom: 8px; }}
    .ref-card-sig code {{ font-family: var(--font-mono); font-size: 0.88rem; font-weight: 700; color: var(--primary); word-break: break-word; }}
    .ref-badge {{ font-size: 0.7rem; font-weight: 700; text-transform: uppercase; letter-spacing: 0.04em; background: var(--primary-light); color: var(--primary); padding: 2px 8px; border-radius: 4px; flex-shrink: 0; }}
    .ref-badge-proc {{ font-size: 0.7rem; font-weight: 700; text-transform: uppercase; letter-spacing: 0.04em; background: var(--emerald-light); color: var(--emerald); padding: 2px 8px; border-radius: 4px; flex-shrink: 0; }}
    .ref-card-desc {{ font-size: 0.9rem; color: var(--text-body); margin-bottom: 10px; line-height: 1.55; }}
    .ref-card-desc code {{ font-family: var(--font-mono); font-size: 0.82rem; background: var(--bg-page); border: 1px solid var(--border-light); padding: 1px 4px; border-radius: 3px; }}
    .ref-code {{ background: #0f172a; color: #e2e8f0; border-radius: var(--radius-sm); padding: 12px 14px; overflow-x: auto; font-family: var(--font-mono); font-size: 0.82rem; line-height: 1.55; margin: 0; }}
    @media (max-width: 960px) {{
      .ref-layout {{ grid-template-columns: 1fr; }}
      .ref-sidebar {{ position: static; max-height: 260px; }}
    }}
  </style>
</head>
<body>

  <!-- Header-Grafik: vsitsolutions.jpg -->
  <header class="site-header">
    <div class="header-brand-bar">
      <a href="index.html" class="header-logo-link" aria-label="VS IT-Solutions Startseite">
        <img src="img/vsitsolutions.jpg" alt="Volker Schulte IT-Solutions" class="header-logo-img">
      </a>
      <div class="header-brand-meta">
        <span class="meta-tag meta-tag-primary">{total_all} Routinen</span>
        <span class="meta-tag">{total_builtins} Built-ins</span>
        <span class="meta-tag">{len(all_files)} Include-Module</span>
      </div>
    </div>
  </header>

  <!-- Flache Navigation -->
  <nav class="navbar">
    <div class="nav-container">
      <a href="index.html" class="brand">
        VS IT-Solutions
        <span class="brand-badge">Referenz</span>
      </a>
      <button class="mobile-toggle" aria-label="Menü öffnen">☰</button>
      <ul class="nav-links">
        <li><a href="index.html">Startseite</a></li>
        <li><a href="framework.html">Euphorix Framework</a></li>
        <li><a href="rechner.html">Finanzrechner (107)</a></li>
        <li><a href="tutorial.html">Tutorial &amp; Bibliotheken</a></li>
        <li><a href="referenz.html" class="active">Funktionsreferenz</a></li>
        <li><a href="impressum.html">Impressum</a></li>
        <li><a href="downloads/FUNKTIONSREFERENZ.pdf" class="nav-btn" download>PDF herunterladen</a></li>
      </ul>
    </div>
  </nav>

  <!-- Hero -->
  <section class="hero" style="padding: 36px 24px 32px;">
    <div class="hero-container">
      <span class="hero-kicker">Euphorix 1.0 · Vollständiges Nachschlagewerk</span>
      <h1 style="font-size: 2.1rem;">Funktions- &amp; Prozedur-Referenz ({total_all} Routinen)</h1>
      <p class="lead" style="margin-bottom: 20px;">
        Alle <strong>{total_builtins} fest eingebauten Standard-Routinen (Built-ins)</strong> sowie sämtliche <strong>{total_mod_routines} öffentlichen Prozeduren und Funktionen</strong> aus allen <strong>{len(all_files)} <code>eu_include/</code>-Modulen</strong> – jeweils mit Signatur, Erklärung und Praxisbeispiel.
      </p>
      <div class="hero-cta">
        <a href="downloads/FUNKTIONSREFERENZ.pdf" class="btn btn-primary" download>Als PDF herunterladen (FUNKTIONSREFERENZ.pdf)</a>
        <a href="downloads/FUNKTIONSREFERENZ.md" class="btn btn-secondary" download>Als Markdown (.md)</a>
        <a href="framework.html" class="btn btn-ghost">← Zurück zum Euphorix Framework</a>
      </div>
    </div>
  </section>

  <!-- Suche & flache Kategorie-Leiste -->
  <div style="background:#fff; border-bottom:1px solid var(--border-light); padding: 18px 24px 0;">
    <div style="max-width:1280px; margin:0 auto;">
      <div class="rechner-toolbar" style="margin-bottom:14px;">
        <input type="search" id="ref-search" class="rechner-search" placeholder="Funktion, Prozedur, Modul oder Stichwort suchen (z. B. esp:render, calc_kredit, numinput, sqlite, find_by, append) …" autocomplete="off">
        <span id="ref-count" class="meta-tag">{total_all} von {total_all} Einträgen</span>
      </div>
      <div id="ref-filter-bar" class="flat-filter-bar" style="margin-bottom:0; overflow-x:auto; flex-wrap:nowrap;">
        {''.join(filter_tabs)}
      </div>
    </div>
  </div>

  <!-- Sidebar + Content -->
  <div class="ref-layout">
    <aside class="ref-sidebar" id="ref-sidebar" aria-label="Modul-Navigation">
      {''.join(sidebar_parts)}
    </aside>
    <main id="ref-main">
      {''.join(body_parts)}
    </main>
  </div>

  <!-- Footer -->
  <footer>
    <div class="footer-container">
      <div>
        <p><strong>VS IT-Solutions</strong> – Volker Schulte · Euphorix Funktions- &amp; Prozedur-Referenz</p>
        <p style="font-size: 0.85rem; color: var(--text-muted); margin-top: 4px;">&copy; 2026 Volker Schulte, Hameln. Open Source unter der GPLv3.</p>
      </div>
      <ul class="footer-links">
        <li><a href="index.html">Startseite</a></li>
        <li><a href="framework.html">Euphorix Framework</a></li>
        <li><a href="rechner.html">Finanzrechner (107)</a></li>
        <li><a href="downloads/FUNKTIONSREFERENZ.pdf" download>PDF-Download</a></li>
        <li><a href="impressum.html">Impressum &amp; Datenschutz</a></li>
      </ul>
    </div>
  </footer>

  <script src="js/main.js"></script>
  <script>
    (function() {{
      var activeCat = 'ALL';
      var searchInput = document.getElementById('ref-search');
      var countEl = document.getElementById('ref-count');
      var filterBtns = document.querySelectorAll('#ref-filter-bar .flat-filter-tab');
      var sections = document.querySelectorAll('.ref-cat-section');
      var sideGroups = document.querySelectorAll('.ref-side-group');
      var allCards = document.querySelectorAll('.ref-card');
      var totalCards = allCards.length;
      var debounceTimer = null;

      function applyFilter() {{
        var q = (searchInput.value || '').toLowerCase().trim();
        var shown = 0;

        sections.forEach(function(sec) {{
          var cat = sec.getAttribute('data-cat');
          if (activeCat !== 'ALL' && cat !== activeCat) {{
            sec.style.display = 'none';
            return;
          }}
          var secVisible = 0;
          var mods = sec.querySelectorAll('.ref-mod-block');
          mods.forEach(function(mod) {{
            var modVisible = 0;
            var cards = mod.querySelectorAll('.ref-card');
            cards.forEach(function(card) {{
              var hay = card.getAttribute('data-search') || '';
              var ok = (!q || hay.indexOf(q) !== -1);
              card.style.display = ok ? '' : 'none';
              if (ok) {{ modVisible++; secVisible++; shown++; }}
            }});
            mod.style.display = modVisible > 0 ? '' : 'none';
          }});
          sec.style.display = secVisible > 0 ? '' : 'none';
        }});

        sideGroups.forEach(function(g) {{
          var cat = g.getAttribute('data-cat');
          g.style.display = (activeCat === 'ALL' || cat === activeCat) ? '' : 'none';
        }});

        countEl.textContent = shown + ' von ' + totalCards + ' Einträgen';
      }}

      filterBtns.forEach(function(btn) {{
        btn.addEventListener('click', function() {{
          filterBtns.forEach(function(b) {{ b.classList.remove('active'); }});
          btn.classList.add('active');
          activeCat = btn.getAttribute('data-cat');
          applyFilter();
        }});
      }});

      if (searchInput) {{
        searchInput.addEventListener('input', function() {{
          clearTimeout(debounceTimer);
          debounceTimer = setTimeout(applyFilter, 90);
        }});
      }}
    }})();
  </script>
</body>
</html>
"""
    with open(WEB_REF_HTML, "w", encoding="utf-8") as fh:
        fh.write(page_html)
    print(f"[OK] {WEB_REF_HTML} erzeugt ({len(page_html)//1024} KB)")


def build_pdf(all_files, cats, parsed):
    total_builtins = sum(len(items) for _, items in gr.BUILTIN_SECTIONS)
    total_mod_routines = sum(len(parsed[f]["routines"]) for f in all_files)
    total_all = total_builtins + total_mod_routines

    parts = [
        f"""<!DOCTYPE html>
<html lang="de"><head><meta charset="UTF-8">
<title>Euphorix 1.0 – Funktions- &amp; Prozedur-Referenz</title>
<style>
  @page {{ size: A4; margin: 16mm 14mm 16mm 14mm; }}
  body {{ font-family: system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif; color: #0f172a; font-size: 9pt; line-height: 1.45; margin: 0; }}
  .cover {{ padding: 28mm 8mm 18mm; border-bottom: 3px solid #0a5c84; margin-bottom: 10mm; page-break-after: always; }}
  .cover h1 {{ font-size: 24pt; color: #0a5c84; margin: 0 0 8mm; }}
  .cover p {{ font-size: 11pt; color: #334155; max-width: 160mm; }}
  .cover-meta {{ margin-top: 14mm; padding: 12px 16px; background: #f6f8fa; border: 1px solid #e2e8f0; border-left: 4px solid #0a5c84; font-size: 9.5pt; }}
  h2 {{ font-size: 14pt; color: #0a5c84; border-bottom: 1.5px solid #0a5c84; padding-bottom: 3px; margin: 14px 0 8px; page-break-after: avoid; }}
  h3 {{ font-size: 11pt; color: #0f172a; background: #f1f5f9; padding: 5px 8px; border-left: 3px solid #0a5c84; margin: 12px 0 6px; page-break-after: avoid; }}
  .item {{ border: 1px solid #e2e8f0; border-radius: 4px; padding: 7px 9px; margin-bottom: 6px; page-break-inside: avoid; }}
  .sig {{ font-family: 'JetBrains Mono', monospace; font-size: 8.5pt; font-weight: 700; color: #0a5c84; margin-bottom: 3px; }}
  .desc {{ font-size: 8.6pt; color: #334155; margin: 0 0 4px; }}
  .desc code {{ font-family: monospace; background: #f1f5f9; padding: 0 3px; border-radius: 2px; font-size: 8pt; }}
  pre {{ background: #f8fafc; border: 1px solid #e2e8f0; border-radius: 3px; padding: 5px 7px; font-family: 'JetBrains Mono', monospace; font-size: 7.6pt; line-height: 1.4; white-space: pre-wrap; word-break: break-word; margin: 0; color: #0f172a; }}
</style></head><body>
<div class="cover">
  <h1>Euphorix 1.0 – Funktions- &amp; Prozedur-Referenz</h1>
  <p>Vollständiges technisches Nachschlagewerk aller fest eingebauten Standardfunktionen (Built-ins) sowie sämtlicher öffentlicher Prozeduren und Funktionen aller {len(all_files)} <code>eu_include/</code>-Module – jeweils mit Signatur, Erklärung und Praxisbeispiel.</p>
  <div class="cover-meta">
    <strong>Umfang:</strong> {total_builtins} Built-ins + {total_mod_routines} Include-Routinen = <strong>{total_all} dokumentierte Einträge</strong><br>
    <strong>Herausgeber:</strong> VS IT-Solutions · Volker Schulte, Hameln<br>
    <strong>Lizenz:</strong> GNU General Public License v3 (GPLv3)
  </div>
</div>
<h2>Teil 1: Fest eingebaute Standardfunktionen &amp; Prozeduren (Built-ins)</h2>
"""
    ]

    for sec_title, items in gr.BUILTIN_SECTIONS:
        parts.append(f"<h3>{esc(sec_title)} ({len(items)})</h3>")
        for sig, desc, ex in items:
            parts.append(
                f'<div class="item"><div class="sig">{esc(sig)}</div>'
                f'<p class="desc">{inline_md_to_html(desc)}</p>'
                f'<pre>{esc(ex)}</pre></div>'
            )

    parts.append("<h2>Teil 2: Alle Include-Module (eu_include/)</h2>")
    for cat_title, flist in cats.items():
        parts.append(f"<h2>{esc(cat_title)}</h2>")
        for f in flist:
            if f not in parsed:
                continue
            info = parsed[f]
            ns_s = f" (namespace {info['ns']})" if info["ns"] else ""
            parts.append(f"<h3>{esc(f)}{esc(ns_s)} – {len(info['routines'])} Routinen</h3>")
            for r in info["routines"]:
                parts.append(
                    f'<div class="item"><div class="sig">{esc(r["sig"])}</div>'
                    f'<p class="desc">{inline_md_to_html(r["desc"])}</p>'
                    f'<pre>{esc(r["example"])}</pre></div>'
                )

    parts.append("</body></html>")

    with tempfile.NamedTemporaryFile("w", suffix=".html", encoding="utf-8", delete=False) as tf:
        tf.write("\n".join(parts))
        tmp_html = tf.name

    try:
        cmd = [
            "google-chrome", "--headless", "--disable-gpu", "--no-sandbox",
            f"--print-to-pdf={WEB_REF_PDF}",
            "--print-to-pdf-no-header",
            f"file://{tmp_html}",
        ]
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        size_kb = os.path.getsize(WEB_REF_PDF) // 1024
        print(f"[OK] {WEB_REF_PDF} erzeugt ({size_kb} KB)")
    finally:
        if os.path.exists(tmp_html):
            os.remove(tmp_html)


def main():
    all_files, cats, parsed = collect_all()
    build_web_html(all_files, cats, parsed)
    build_pdf(all_files, cats, parsed)


if __name__ == "__main__":
    main()
