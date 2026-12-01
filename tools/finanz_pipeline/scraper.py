#!/usr/bin/env python3
"""
Euphorix Calculator Scraper
Scrapes all financial calculator pages from euphorix.org
"""
import urllib.request
import re
import os
import sys
import time

BASE_URL = "https://euphorix.org/finanz/"
DATA_DIR = os.path.join(os.path.dirname(__file__), "data")
os.makedirs(DATA_DIR, exist_ok=True)

def fetch_url(url):
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "Mozilla/5.0 (Euphorix-Scraper/1.0)"}
    )
    with urllib.request.urlopen(req, timeout=15) as resp:
        content = resp.read()
        # euphorix.org pages are predominantly ISO-8859-1 / Windows-1252 or UTF-8
        for enc in ["utf-8", "iso-8859-1", "windows-1252"]:
            try:
                return content.decode(enc)
            except UnicodeDecodeError:
                continue
        return content.decode("utf-8", errors="replace")

def get_calculator_links():
    print("Abrufen der Sitemap von euphorix.org...")
    sitemap_html = fetch_url(BASE_URL + "sitemap.html")
    # Finde alle Links auf .html
    links = re.findall(r'href=["\']([a-zA-Z0-9_\-]+\.html)["\']', sitemap_html)
    # Filter irrelevante Systemseiten
    exclude = {"sitemap.html", "datenschutz.html", "impressum.html", "kontakt.html", 
               "unterstützung.html", "bewertung.html", "keine-finanzthemen.html", "index.html"}
    unique_links = sorted(list(set(links) - exclude))
    print(f"Gefundene Rechnerseiten: {len(unique_links)}")
    return unique_links

def scrape_all():
    links = get_calculator_links()
    success = 0
    failed = []

    for idx, link in enumerate(links, 1):
        target_path = os.path.join(DATA_DIR, link)
        if os.path.exists(target_path) and os.path.getsize(target_path) > 500:
            print(f"[{idx}/{len(links)}] Bereits vorhanden: {link}")
            success += 1
            continue

        url = BASE_URL + link
        print(f"[{idx}/{len(links)}] Lade {link}...")
        try:
            html = fetch_url(url)
            with open(target_path, "w", encoding="utf-8") as f:
                f.write(html)
            success += 1
            time.sleep(0.05)  # kurze Pause
        except Exception as e:
            print(f"Fehler bei {link}: {e}")
            failed.append(link)

    print(f"\nScraping abgeschlossen: {success} erfolgreich, {len(failed)} fehlgeschlagen.")
    if failed:
        print(f"Fehlgeschlagen: {failed}")

if __name__ == "__main__":
    scrape_all()
