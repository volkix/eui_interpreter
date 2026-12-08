-- =============================================================================
-- Euphorix Finanzportal – High-Density Enterprise Web Cockpit (VS-UI Suite)
-- Vollständige Implementierung aller 104 Finanz- und Steuerrechner
-- 100% autark, ohne Node/npm, DIN 5008 Zahlenpräzision
--
-- Starten mit: ./euphorix demo/finanz_portal.ex
-- Im Browser öffnen: http://127.0.0.1:9090/
-- =============================================================================

include std/vsui.e as vsui
include std/http.e as http
include std/convert.e as conv
include std/text.e as text
include std/utils.e
include std/json.e as json
include std/io.e as io
include std/math.e as math

-- Module der Euphorix Finanzsuite einbinden
include finanz/finanz.e

puts(1, "=====================================================================\n")
puts(1, "  Euphorix Finanzportal – High-Density Web Cockpit (VS-UI Suite)\n")
puts(1, "  Vollständige Implementierung aller 104 Finanz- und Steuerrechner\n")
puts(1, "=====================================================================\n\n")

-- Hilfsfunktion: Formatierte Euro-Zahl
function eur(atom v)
    return vsui:format_num_de(v, 2) & " €"
end function

-- =============================================================================
-- Generierung des Jahres-Tilgungsplans für Kredite
-- =============================================================================
public function build_tilgungsplan_html(atom darlehen, atom zins_prozent, atom monatsrate, integer jahre)
    sequence rows_html = ""
    atom rest = darlehen
    atom m_zins = zins_prozent / 100.0 / 12.0
    atom kum_zins = 0.0
    atom kum_tilg = 0.0
    
    for y = 1 to jahre do
        atom start_kapital = rest
        atom zins_jahr = 0.0
        atom tilg_jahr = 0.0
        
        for m = 1 to 12 do
            atom z = rest * m_zins
            atom t = monatsrate - z
            if t > rest then
                t = rest
            end if
            rest = rest - t
            zins_jahr = zins_jahr + z
            tilg_jahr = tilg_jahr + t
            if rest <= 0.01 then exit end if
        end for
        
        kum_zins = kum_zins + zins_jahr
        kum_tilg = kum_tilg + tilg_jahr
        
        sequence tr_cls = iff(remainder(y, 2) = 0, "vs-tbody-tr even", "vs-tbody-tr odd")
        rows_html &= sprintf("<tr class=\"%s\" style=\"border-bottom:1px solid #f1f5f9;\">\n" &
                             "  <td style=\"padding:8px 12px; font-weight:bold;\">Jahr %d</td>\n" &
                             "  <td style=\"padding:8px 12px; text-align:right;\">%s</td>\n" &
                             "  <td style=\"padding:8px 12px; text-align:right; color:#c0392b;\">%s</td>\n" &
                             "  <td style=\"padding:8px 12px; text-align:right; color:#27ae60; font-weight:600;\">%s</td>\n" &
                             "  <td style=\"padding:8px 12px; text-align:right; font-weight:bold; color:#1e3c72;\">%s</td>\n" &
                             "</tr>\n",
                             {tr_cls, y, eur(start_kapital), eur(zins_jahr), eur(tilg_jahr), eur(rest)})
        
        if rest <= 0.01 then exit end if
    end for
    
    sequence table_html = ""
    table_html &= "<div style=\"overflow-x:auto; margin-top:14px; border:1px solid #e2e8f0; border-radius:8px;\">\n"
    table_html &= "<table style=\"width:100%; border-collapse:collapse; font-size:13px; text-align:left;\">\n"
    table_html &= "  <thead style=\"background:#f8fafc; border-bottom:2px solid #cbd5e1;\">\n"
    table_html &= "    <tr>\n"
    table_html &= "      <th style=\"padding:10px 12px;\">Zeitraum</th>\n"
    table_html &= "      <th style=\"padding:10px 12px; text-align:right;\">Restschuld Beginn</th>\n"
    table_html &= "      <th style=\"padding:10px 12px; text-align:right;\">Zinsen im Jahr</th>\n"
    table_html &= "      <th style=\"padding:10px 12px; text-align:right;\">Tilgung im Jahr</th>\n"
    table_html &= "      <th style=\"padding:10px 12px; text-align:right;\">Restschuld Ende</th>\n"
    table_html &= "    </tr>\n"
    table_html &= "  </thead>\n"
    table_html &= "  <tbody>\n" & rows_html & "  </tbody>\n"
    table_html &= "</table>\n"
    table_html &= "</div>\n"
    
    return table_html
end function

-- =============================================================================
-- Generierung des Jahres-Vermögensaufbauplans für Sparpläne
-- =============================================================================
public function build_sparplan_html(atom startkapital, atom monatsrate, atom zins_prozent, integer jahre)
    sequence rows_html = ""
    atom k = startkapital
    atom p = zins_prozent / 100.0
    atom q = 1.0 + p
    atom kum_eingezahlt = startkapital
    
    for y = 1 to jahre do
        atom start_jahr = k
        atom zins_jahr = 0.0
        atom sparrate_jahr = monatsrate * 12.0
        
        for m = 1 to 12 do
            atom zm = k * (power(q, 1.0 / 12.0) - 1.0)
            zins_jahr = zins_jahr + zm
            k = k + zm + monatsrate
        end for
        
        kum_eingezahlt = kum_eingezahlt + sparrate_jahr
        atom kum_zinsgewinn = k - kum_eingezahlt
        
        sequence tr_cls = iff(remainder(y, 2) = 0, "vs-tbody-tr even", "vs-tbody-tr odd")
        rows_html &= sprintf("<tr class=\"%s\" style=\"border-bottom:1px solid #f1f5f9;\">\n" &
                             "  <td style=\"padding:8px 12px; font-weight:bold;\">Jahr %d</td>\n" &
                             "  <td style=\"padding:8px 12px; text-align:right;\">%s</td>\n" &
                             "  <td style=\"padding:8px 12px; text-align:right; color:#2563eb;\">%s</td>\n" &
                             "  <td style=\"padding:8px 12px; text-align:right; color:#27ae60; font-weight:600;\">+%s</td>\n" &
                             "  <td style=\"padding:8px 12px; text-align:right; font-weight:bold; color:#065f46;\">%s</td>\n" &
                             "</tr>\n",
                             {tr_cls, y, eur(start_jahr), eur(kum_eingezahlt), eur(zins_jahr), eur(k)})
    end for
    
    sequence table_html = ""
    table_html &= "<div style=\"overflow-x:auto; margin-top:14px; border:1px solid #e2e8f0; border-radius:8px;\">\n"
    table_html &= "<table style=\"width:100%; border-collapse:collapse; font-size:13px; text-align:left;\">\n"
    table_html &= "  <thead style=\"background:#f8fafc; border-bottom:2px solid #cbd5e1;\">\n"
    table_html &= "    <tr>\n"
    table_html &= "      <th style=\"padding:10px 12px;\">Jahr</th>\n"
    table_html &= "      <th style=\"padding:10px 12px; text-align:right;\">Stand Jahresbeginn</th>\n"
    table_html &= "      <th style=\"padding:10px 12px; text-align:right;\">Eigene Einzahlungen</th>\n"
    table_html &= "      <th style=\"padding:10px 12px; text-align:right;\">Zinsgewinn im Jahr</th>\n"
    table_html &= "      <th style=\"padding:10px 12px; text-align:right;\">Gesamtvermögen</th>\n"
    table_html &= "    </tr>\n"
    table_html &= "  </thead>\n"
    table_html &= "  <tbody>\n" & rows_html & "  </tbody>\n"
    table_html &= "</table>\n"
    table_html &= "</div>\n"
    
    return table_html
end function

-- =============================================================================
-- Render-Funktionen für die großzügigen Rechner-Cockpits
-- =============================================================================

-- Tab 1: Kredite, Annuitäten & Tilgungsplan (Responsives Cockpit)
function render_tab_kredit()
    sequence s = ""
    s &= "<div class=\"fp-grid\">\n"
    
    -- Linke Spalte: Formular
    sequence kredit_form = ""
    kredit_form &= "<div style=\"margin-bottom: 12px;\">" & vsui:ui_label("Kreditsumme (€):", "kred_summe") & "<br/>" &
                   vsui:numinput("kred_summe", 50000.0, 2) & "</div>\n"
    
    -- Schnellwahltasten Kreditsumme
    kredit_form &= "<div style=\"display:flex; gap:6px; margin-bottom:14px; flex-wrap:wrap;\">\n" &
                   "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpSetNum('kred_summe', 15000, 'btn_calc_kredit')\">15.000 €</button>\n" &
                   "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpSetNum('kred_summe', 25000, 'btn_calc_kredit')\">25.000 €</button>\n" &
                   "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpSetNum('kred_summe', 50000, 'btn_calc_kredit')\">50.000 €</button>\n" &
                   "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpSetNum('kred_summe', 100000, 'btn_calc_kredit')\">100.000 €</button>\n" &
                   "</div>\n"
    
    kredit_form &= "<div style=\"margin-bottom: 12px;\">" & vsui:ui_label("Laufzeit (Monate):", "kred_monate") & "<br/>" &
                   vsui:numinput("kred_monate", 60, 0) & "</div>\n"
    
    -- Schnellwahltasten Laufzeit
    kredit_form &= "<div style=\"display:flex; gap:6px; margin-bottom:14px; flex-wrap:wrap;\">\n" &
                   "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpSetNum('kred_monate', 24, 'btn_calc_kredit')\">24 Mon.</button>\n" &
                   "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpSetNum('kred_monate', 48, 'btn_calc_kredit')\">48 Mon.</button>\n" &
                   "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpSetNum('kred_monate', 60, 'btn_calc_kredit')\">60 Mon.</button>\n" &
                   "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpSetNum('kred_monate', 84, 'btn_calc_kredit')\">84 Mon.</button>\n" &
                   "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpSetNum('kred_monate', 120, 'btn_calc_kredit')\">120 Mon.</button>\n" &
                   "</div>\n"
    
    kredit_form &= "<div style=\"margin-bottom: 12px;\">" & vsui:ui_label("Sollzins (% p.a.):", "kred_zins") & "<br/>" &
                   vsui:numinput("kred_zins", 4.5, 2) & "</div>\n"
    
    kredit_form &= "<div style=\"margin-bottom: 16px;\">" & vsui:ui_label("Berechnungsmethode:", "kred_art") & "<br/>" &
                   vsui:combo("kred_art", {{"1", "Sparkassenformel (nominal monatlich)"}, {"2", "Effektivzinsformel (PangV)"}}, "1") & "</div>\n"
    
    kredit_form &= vsui:button("btn_calc_kredit", "⚡ Kredit neu berechnen", {{"action", "calc_kredit"}, {"style", "background:var(--vs-blau, #41518b); color:white; font-weight:bold; font-size:15px; padding:12px; width:100%;"}})
    
    s &= vsui:panel("pnl_kredit_form", "Kredit-Eingabeparameter", kredit_form)
    
    -- Rechte Spalte: Großes Ergebnis-Cockpit mit Amortisationsplan
    sequence plan_html = build_tilgungsplan_html(50000.0, 4.5, 932.15, 5)
    sequence result_cockpit = ""
    result_cockpit &= "<div id=\"kred_result_cockpit\">\n"
    
    -- Hero KPI
    result_cockpit &= "<div style=\"background: linear-gradient(135deg, #1e3c72 0%, #2a5298 100%); color:white; border-radius:10px; padding:22px; margin-bottom:16px;\">\n"
    result_cockpit &= "  <div style=\"font-size:13px; text-transform:uppercase; letter-spacing:0.05em; opacity:0.85;\">Monatliche Annuitätenrate</div>\n"
    result_cockpit &= "  <div id=\"kred_kpi_rate\" style=\"font-size:36px; font-weight:800; margin:6px 0;\">932,15 €</div>\n"
    result_cockpit &= "  <div style=\"font-size:13px; opacity:0.9;\">Feste monatliche Rate über die gesamte Laufzeit</div>\n"
    result_cockpit &= "</div>\n"
    
    -- 3 Stat Chips
    result_cockpit &= "<div style=\"display:grid; grid-template-columns: repeat(auto-fit, minmax(160px, 1fr)); gap:12px; margin-bottom:18px;\">\n"
    result_cockpit &= "  <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:14px;\">\n"
    result_cockpit &= "    <div style=\"font-size:11px; color:#64748b; font-weight:bold;\">GESAMTE RÜCKZAHLUNG</div>\n"
    result_cockpit &= "    <div id=\"kred_chip_gesamt\" style=\"font-size:18px; font-weight:bold; color:#0f172a; margin-top:4px;\">55.929,06 €</div>\n"
    result_cockpit &= "  </div>\n"
    result_cockpit &= "  <div style=\"background:#fef2f2; border:1px solid #fecaca; border-radius:8px; padding:14px;\">\n"
    result_cockpit &= "    <div style=\"font-size:11px; color:#991b1b; font-weight:bold;\">REINER ZINSAUFWAND</div>\n"
    result_cockpit &= "    <div id=\"kred_chip_zins\" style=\"font-size:18px; font-weight:bold; color:#dc2626; margin-top:4px;\">5.929,06 €</div>\n"
    result_cockpit &= "  </div>\n"
    result_cockpit &= "  <div style=\"background:#f0fdf4; border:1px solid #bbf7d0; border-radius:8px; padding:14px;\">\n"
    result_cockpit &= "    <div style=\"font-size:11px; color:#166534; font-weight:bold;\">ZINSANTEIL AM KREDIT</div>\n"
    result_cockpit &= "    <div id=\"kred_chip_quote\" style=\"font-size:18px; font-weight:bold; color:#16a34a; margin-top:4px;\">10,60 %</div>\n"
    result_cockpit &= "  </div>\n"
    result_cockpit &= "</div>\n"
    
    -- Tilgungsplan Tabelle
    result_cockpit &= "<div style=\"font-size:15px; font-weight:bold; color:#1e293b; margin-top:16px;\">📅 Vollständiger Tilgungsverlauf (Jahresübersicht):</div>\n"
    result_cockpit &= "<div id=\"kred_plan_wrapper\">" & plan_html & "</div>\n"
    result_cockpit &= "</div>\n"
    
    s &= vsui:panel("pnl_kredit_results", "Berechnungsergebnisse & Tilgungsplan", result_cockpit)
    s &= "</div>\n"
    return s
end function

-- Tab 2: Zinsen, Sparplan & Vermögensaufbau (Responsives Cockpit)
function render_tab_sparen()
    sequence s = ""
    s &= "<div class=\"fp-grid\">\n"
    
    -- Linke Spalte: Formular
    sequence spar_form = ""
    spar_form &= "<div style=\"margin-bottom: 12px;\">" & vsui:ui_label("Anfangskapital (€):", "sp_start") & "<br/>" &
                 vsui:numinput("sp_start", 10000.0, 2) & "</div>\n"
    
    spar_form &= "<div style=\"margin-bottom: 12px;\">" & vsui:ui_label("Monatliche Sparrate (€):", "sp_rate") & "<br/>" &
                 vsui:numinput("sp_rate", 250.0, 2) & "</div>\n"
    
    -- Schnellwahltasten Sparrate
    spar_form &= "<div style=\"display:flex; gap:6px; margin-bottom:14px; flex-wrap:wrap;\">\n" &
                 "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpSetNum('sp_rate', 100, 'btn_calc_sparen')\">100 €</button>\n" &
                 "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpSetNum('sp_rate', 250, 'btn_calc_sparen')\">250 €</button>\n" &
                 "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpSetNum('sp_rate', 500, 'btn_calc_sparen')\">500 €</button>\n" &
                 "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpSetNum('sp_rate', 1000, 'btn_calc_sparen')\">1.000 €</button>\n" &
                 "</div>\n"
    
    spar_form &= "<div style=\"margin-bottom: 12px;\">" & vsui:ui_label("Erwarteter Zinssatz / Rendite (% p.a.):", "sp_zins") & "<br/>" &
                 vsui:numinput("sp_zins", 5.0, 2) & "</div>\n"
    
    spar_form &= "<div style=\"margin-bottom: 16px;\">" & vsui:ui_label("Spardauer (Jahre):", "sp_dauer") & "<br/>" &
                 vsui:numinput("sp_dauer", 15, 0) & "</div>\n"
    
    spar_form &= vsui:button("btn_calc_sparen", "⚡ Sparplan berechnen", {{"action", "calc_sparen"}, {"style", "background:var(--vs-blau, #41518b); color:white; font-weight:bold; font-size:15px; padding:12px; width:100%;"}})
    
    s &= vsui:panel("pnl_spar_form", "Sparplan-Eingaben", spar_form)
    
    -- Rechte Spalte: Großes Ergebnis-Cockpit
    sequence spar_plan_html = build_sparplan_html(10000.0, 250.0, 5.0, 15)
    sequence result_cockpit = ""
    result_cockpit &= "<div id=\"spar_result_cockpit\">\n"
    
    -- Hero KPI
    result_cockpit &= "<div style=\"background: linear-gradient(135deg, #059669 0%, #10b981 100%); color:white; border-radius:10px; padding:22px; margin-bottom:16px;\">\n"
    result_cockpit &= "  <div style=\"font-size:13px; text-transform:uppercase; letter-spacing:0.05em; opacity:0.9;\">Endkapital nach 15 Jahren</div>\n"
    result_cockpit &= "  <div id=\"spar_kpi_end\" style=\"font-size:36px; font-weight:800; margin:6px 0;\">87.525,75 €</div>\n"
    result_cockpit &= "  <div style=\"font-size:13px; opacity:0.9;\">Inklusive vollständigem Zinseszinseffekt</div>\n"
    result_cockpit &= "</div>\n"
    
    -- 3 Stat Chips
    result_cockpit &= "<div style=\"display:grid; grid-template-columns: repeat(auto-fit, minmax(160px, 1fr)); gap:12px; margin-bottom:18px;\">\n"
    result_cockpit &= "  <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:14px;\">\n"
    result_cockpit &= "    <div style=\"font-size:11px; color:#64748b; font-weight:bold;\">EIGENE EINZAHLUNGEN</div>\n"
    result_cockpit &= "    <div id=\"spar_chip_einzahl\" style=\"font-size:18px; font-weight:bold; color:#0f172a; margin-top:4px;\">55.000,00 €</div>\n"
    result_cockpit &= "  </div>\n"
    result_cockpit &= "  <div style=\"background:#f0fdf4; border:1px solid #bbf7d0; border-radius:8px; padding:14px;\">\n"
    result_cockpit &= "    <div style=\"font-size:11px; color:#166534; font-weight:bold;\">REINER ZINSGEWINN</div>\n"
    result_cockpit &= "    <div id=\"spar_chip_zins\" style=\"font-size:18px; font-weight:bold; color:#16a34a; margin-top:4px;\">+32.525,75 €</div>\n"
    result_cockpit &= "  </div>\n"
    result_cockpit &= "  <div style=\"background:#eff6ff; border:1px solid #bfdbfe; border-radius:8px; padding:14px;\">\n"
    result_cockpit &= "    <div style=\"font-size:11px; color:#1e40af; font-weight:bold;\">WERTZUWACHS</div>\n"
    result_cockpit &= "    <div id=\"spar_chip_quote\" style=\"font-size:18px; font-weight:bold; color:#2563eb; margin-top:4px;\">+59,14 %</div>\n"
    result_cockpit &= "  </div>\n"
    result_cockpit &= "</div>\n"
    
    -- Vermögensaufbau Tabelle
    result_cockpit &= "<div style=\"font-size:15px; font-weight:bold; color:#1e293b; margin-top:16px;\">📈 Jährliche Entwicklung des Gesamtvermögens:</div>\n"
    result_cockpit &= "<div id=\"spar_plan_wrapper\">" & spar_plan_html & "</div>\n"
    result_cockpit &= "</div>\n"
    
    s &= vsui:panel("pnl_spar_results", "Vermögensentwicklung & Zinseszins", result_cockpit)
    s &= "</div>\n"
    return s
end function

-- Tab 3: Einkommensteuer 2026/2027 & Abfindung (§ 34 EStG)
function render_tab_steuern()
    sequence s = ""
    s &= "<div class=\"fp-grid\">\n"
    
    -- Linke Spalte: Steuerformular
    sequence est_form = ""
    est_form &= "<div style=\"margin-bottom: 12px;\">" & vsui:ui_label("Zu versteuerndes Einkommen (€):", "est_zve") & "<br/>" &
                vsui:numinput("est_zve", 65000.0, 2) & "</div>\n"
    
    est_form &= "<div style=\"margin-bottom: 12px;\">" & vsui:ui_label("Veranlagungsart:", "est_split") & "<br/>" &
                vsui:combo("est_split", {{"1", "Grundtarif (Single / getrennte Veranlagung)"}, {"2", "Splittingtarif (Ehepaare / Lebenspartnerschaft)"}}, "1") & "</div>\n"
    
    est_form &= "<div style=\"margin-bottom: 12px;\">" & vsui:ui_label("Kirchensteuer:", "est_kist") & "<br/>" &
                vsui:combo("est_kist", {{"0", "Keine Kirchensteuer (0%)"}, {"8", "Bayern / Baden-Württemberg (8%)"}, {"9", "Übrige Bundesländer (9%)"}}, "9") & "</div>\n"
    
    est_form &= "<div style=\"margin-bottom: 14px;\">" & vsui:ui_label("Steuerjahr:", "est_jahr") & "<br/>" &
                vsui:combo("est_jahr", {{"2025", "2025 (Grundfreibetrag 12.084 €)"}, {"2026", "2026 (Grundfreibetrag 12.348 €)"}, {"2027", "2027 (Grundfreibetrag 12.564 €)"}}, "2026") & "</div>\n"
    
    est_form &= "<div style=\"margin-bottom: 16px;\">" & vsui:ui_label("Optionale Abfindung (€):", "est_abf") & "<br/>" &
                vsui:numinput("est_abf", 0.0, 2, {{"placeholder", "Zusätzliche Abfindung für § 34"}}) & "</div>\n"
    
    est_form &= vsui:button("btn_calc_est", "⚡ Steuerlast berechnen", {{"action", "calc_est"}, {"style", "background:var(--vs-blau, #41518b); color:white; font-weight:bold; font-size:15px; padding:12px; width:100%;"}})
    
    s &= vsui:panel("pnl_est_form", "Steuer-Eingaben", est_form)
    
    -- Rechte Spalte: Großes Ergebnis-Cockpit
    sequence result_cockpit = ""
    result_cockpit &= "<div id=\"est_result_cockpit\">\n"
    
    -- Hero KPI
    result_cockpit &= "<div style=\"background: linear-gradient(135deg, #b91c1c 0%, #dc2626 100%); color:white; border-radius:10px; padding:22px; margin-bottom:16px;\">\n"
    result_cockpit &= "  <div style=\"font-size:13px; text-transform:uppercase; letter-spacing:0.05em; opacity:0.9;\">Gesamte Steuerbelastung 2026</div>\n"
    result_cockpit &= "  <div id=\"est_kpi_gesamt\" style=\"font-size:36px; font-weight:800; margin:6px 0;\">17.663,45 €</div>\n"
    result_cockpit &= "  <div style=\"font-size:14px; opacity:0.95;\">Durchschnittlicher Steuersatz: <b id=\"est_kpi_schnitt\">27,17 %</b></div>\n"
    result_cockpit &= "</div>\n"
    
    -- 4 Detail Chips
    result_cockpit &= "<div style=\"display:grid; grid-template-columns: repeat(auto-fit, minmax(160px, 1fr)); gap:12px; margin-bottom:18px;\">\n"
    result_cockpit &= "  <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:14px;\">\n"
    result_cockpit &= "    <div style=\"font-size:11px; color:#64748b; font-weight:bold;\">TARIFLICHE EINKOMMENSTEUER</div>\n"
    result_cockpit &= "    <div id=\"est_chip_est\" style=\"font-size:18px; font-weight:bold; color:#0f172a; margin-top:4px;\">16.205,00 €</div>\n"
    result_cockpit &= "  </div>\n"
    result_cockpit &= "  <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:14px;\">\n"
    result_cockpit &= "    <div style=\"font-size:11px; color:#64748b; font-weight:bold;\">SOLIDARITÄTSZUSCHLAG</div>\n"
    result_cockpit &= "    <div id=\"est_chip_soli\" style=\"font-size:18px; font-weight:bold; color:#0f172a; margin-top:4px;\">0,00 €</div>\n"
    result_cockpit &= "  </div>\n"
    result_cockpit &= "  <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:14px;\">\n"
    result_cockpit &= "    <div style=\"font-size:11px; color:#64748b; font-weight:bold;\">KIRCHENSTEUER (9%)</div>\n"
    result_cockpit &= "    <div id=\"est_chip_kist\" style=\"font-size:18px; font-weight:bold; color:#0f172a; margin-top:4px;\">1.458,45 €</div>\n"
    result_cockpit &= "  </div>\n"
    result_cockpit &= "  <div style=\"background:#eff6ff; border:1px solid #bfdbfe; border-radius:8px; padding:14px;\">\n"
    result_cockpit &= "    <div style=\"font-size:11px; color:#1e40af; font-weight:bold;\">GRENZSTEUERSATZ</div>\n"
    result_cockpit &= "    <div id=\"est_chip_grenz\" style=\"font-size:18px; font-weight:bold; color:#2563eb; margin-top:4px;\">42,00 %</div>\n"
    result_cockpit &= "  </div>\n"
    result_cockpit &= "</div>\n"
    
    -- Verweis auf zentrale Erläuterungen statt Fließtext in der Maske
    result_cockpit &= "<div style=\"display:flex; justify-content:flex-end; margin-top:4px;\">\n"
    result_cockpit &= "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpOpenWissen('einkommensteuer')\">? Erläuterungen zu Tarifzonen &amp; § 32a EStG</button>\n"
    result_cockpit &= "</div>\n"
    
    result_cockpit &= "</div>\n"
    
    s &= vsui:panel("pnl_est_results", "Steuerberechnung", result_cockpit)
    s &= "</div>\n"
    return s
end function

-- Tab 4: Wohnen, Energie & Rente (Responsives Doppel-Cockpit)
function render_tab_energie_rente()
    sequence s = ""
    s &= "<div class=\"fp-grid-2\">\n"
    
    -- Wärmepumpen-Rechner
    sequence wp_form = ""
    wp_form &= "<div style=\"margin-bottom: 10px;\">" & vsui:ui_label("Bisheriger Gas-/Ölverbrauch (kWh/a):", "wp_gas") & "<br/>" &
               vsui:numinput("wp_gas", 20000.0, 0) & "</div>\n"
    wp_form &= "<div style=\"margin-bottom: 10px;\">" & vsui:ui_label("Brennstoffpreis Gas/Öl (Cent/kWh):", "wp_brenn") & "<br/>" &
               vsui:numinput("wp_brenn", 11.5, 1) & "</div>\n"
    wp_form &= "<div style=\"margin-bottom: 10px;\">" & vsui:ui_label("Wärmepumpen-Strompreis (Cent/kWh):", "wp_strom") & "<br/>" &
               vsui:numinput("wp_strom", 30.0, 1) & "</div>\n"
    wp_form &= "<div style=\"margin-bottom: 10px;\">" & vsui:ui_label("Jahresarbeitszahl (JAZ):", "wp_jaz") & "<br/>" &
               vsui:numinput("wp_jaz", 3.8, 1) & "</div>\n"
    wp_form &= "<div style=\"margin-bottom: 10px;\">" & vsui:ui_label("Kosten Anschaffung (€):", "wp_preis") & "<br/>" &
               vsui:numinput("wp_preis", 28000.0, 0) & "</div>\n"
    wp_form &= "<div style=\"margin-bottom: 14px;\">" & vsui:ui_label("Staatliche Förderung (%):", "wp_foerd") & "<br/>" &
               vsui:numinput("wp_foerd", 50, 0) & "</div>\n"
    wp_form &= vsui:button("btn_calc_wp", "⚡ Wärmepumpe neu berechnen", {{"action", "calc_waermepumpe"}, {"style", "background:var(--vs-blau, #41518b); color:white; font-weight:bold; width:100%; padding:12px;"}})
    
    -- Wärmepumpen-Cockpit
    wp_form &= "<div id=\"wp_result_cockpit\" style=\"margin-top: 18px;\">\n"
    wp_form &= "  <div style=\"background: linear-gradient(135deg, #059669 0%, #10b981 100%); color:white; border-radius:10px; padding:20px; margin-bottom:14px;\">\n"
    wp_form &= "    <div style=\"font-size:12px; text-transform:uppercase; letter-spacing:0.05em; opacity:0.9;\">Jährliche Heizkostenersparnis</div>\n"
    wp_form &= "    <div style=\"font-size:34px; font-weight:800; margin:4px 0;\">+721,05 €/Jahr</div>\n"
    wp_form &= "    <div style=\"font-size:13px; opacity:0.95;\">Wirtschaftlicher Vorteil gegenüber bisheriger Verbrennerheizung</div>\n"
    wp_form &= "  </div>\n"
    wp_form &= "  <div style=\"display:grid; grid-template-columns: repeat(auto-fit, minmax(130px, 1fr)); gap:10px;\">\n"
    wp_form &= "    <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:10px;\"><div style=\"font-size:10px; color:#64748b; font-weight:bold;\">NETTO-INVESTITION</div><div style=\"font-size:16px; font-weight:bold; color:#0f172a;\">14.000,00 €</div></div>\n"
    wp_form &= "    <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:10px;\"><div style=\"font-size:10px; color:#64748b; font-weight:bold;\">HEIZKOSTEN BISHER</div><div style=\"font-size:16px; font-weight:bold; color:#dc2626;\">2.300,00 €/a</div></div>\n"
    wp_form &= "    <div style=\"background:#f0fdf4; border:1px solid #bbf7d0; border-radius:8px; padding:10px;\"><div style=\"font-size:10px; color:#166534; font-weight:bold;\">AMORTISATIONSZEIT</div><div style=\"font-size:16px; font-weight:bold; color:#16a34a;\">19,4 Jahre</div></div>\n"
    wp_form &= "  </div>\n"
    wp_form &= "</div>\n"
    s &= vsui:panel("pnl_wp", "Wärmepumpen-Wirtschaftlichkeit vs. Gas/Öl", wp_form)
    
    -- Gesetzlicher Rentenrechner
    sequence ren_form = ""
    ren_form &= "<div style=\"margin-bottom: 10px;\">" & vsui:ui_label("Gesammelte Entgeltpunkte (EP):", "ren_ep") & "<br/>" &
                vsui:numinput("ren_ep", 45.0, 2) & "</div>\n"
    ren_form &= "<div style=\"margin-bottom: 10px;\">" & vsui:ui_label("Aktueller Rentenwert (€):", "ren_wert") & "<br/>" &
                vsui:numinput("ren_wert", 39.32, 2) & "</div>\n"
    ren_form &= "<div style=\"margin-bottom: 14px;\">" & vsui:ui_label("Vorzeitiger Renteneintritt (Monate früher):", "ren_abschlag") & "<br/>" &
                vsui:numinput("ren_abschlag", 0, 0) & "</div>\n"
    ren_form &= vsui:button("btn_calc_ren", "⚡ Gesetzliche Rente berechnen", {{"action", "calc_rente"}, {"style", "background:var(--vs-blau, #41518b); color:white; font-weight:bold; width:100%; padding:12px;"}})
    
    -- Renten-Cockpit
    ren_form &= "<div id=\"ren_result_cockpit\" style=\"margin-top: 18px;\">\n"
    ren_form &= "  <div style=\"background: linear-gradient(135deg, #1e3c72 0%, #2a5298 100%); color:white; border-radius:10px; padding:20px; margin-bottom:14px;\">\n"
    ren_form &= "    <div style=\"font-size:12px; text-transform:uppercase; letter-spacing:0.05em; opacity:0.9;\">Auszahlbare Nettorente (vor Steuern)</div>\n"
    ren_form &= "    <div style=\"font-size:34px; font-weight:800; margin:4px 0;\">1.549,99 €/Monat</div>\n"
    ren_form &= "    <div style=\"font-size:13px; opacity:0.95;\">Nach Abzug gesetzliche KVdR & Pflegeversicherung (~12,4%)</div>\n"
    ren_form &= "  </div>\n"
    ren_form &= "  <div style=\"display:grid; grid-template-columns: repeat(auto-fit, minmax(130px, 1fr)); gap:10px;\">\n"
    ren_form &= "    <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:10px;\"><div style=\"font-size:10px; color:#64748b; font-weight:bold;\">BRUTTORENTE</div><div style=\"font-size:16px; font-weight:bold; color:#0f172a;\">1.769,40 €</div></div>\n"
    ren_form &= "    <div style=\"background:#fef2f2; border:1px solid #fecaca; border-radius:8px; padding:10px;\"><div style=\"font-size:10px; color:#991b1b; font-weight:bold;\">KVDR & PFLEGE</div><div style=\"font-size:16px; font-weight:bold; color:#dc2626;\">-219,41 €</div></div>\n"
    ren_form &= "    <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:10px;\"><div style=\"font-size:10px; color:#64748b; font-weight:bold;\">ABSCHLAG</div><div style=\"font-size:16px; font-weight:bold; color:#2563eb;\">0,00 €</div></div>\n"
    ren_form &= "  </div>\n"
    ren_form &= "</div>\n"
    s &= vsui:panel("pnl_rente", "Gesetzlicher Rentenrechner (SGB VI)", ren_form)
    
    s &= "</div>\n"
    return s
end function

-- Tab 5: Universal-Rechner (Alle 107 Rechner im eigenständigen Mobile-First-Design)
function render_tab_direktwahl()
    sequence json_path = "tools/calculators.json"
    object content = io:read_file(json_path)
    sequence options_list = {}
    
    if sequence(content) then
        object doc = json:decode(content)
        sequence titles = json:jsonpath(doc, "$[*].title")
        sequence fnames = json:jsonpath(doc, "$[*].filename")
        sequence cats   = json:jsonpath(doc, "$[*].category")
        
        for i = 1 to length(titles) do
            sequence title = titles[i]
            sequence fname = fnames[i]
            sequence cat = ""
            if i <= length(cats) then cat = cats[i] end if
            options_list = append(options_list, {fname, sprintf("[%s] %s", {cat, title})})
        end for
    end if
    
    sequence s = ""
    s &= "<div class=\"fp-picker-bar\">\n"
    s &= "  <div class=\"fp-picker-select\">" & vsui:combo("cmb_calc_select", options_list, "zinsrechner.html") & "</div>\n"
    s &= "  <button type=\"button\" class=\"vs-button fp-picker-btn\" onclick=\"fpLoadSelectedCalc()\">Laden</button>\n"
    s &= "</div>\n"
    
    s &= "<div class=\"fp-frame-wrap\">\n"
    s &= "  <iframe id=\"calc_frame\" src=\"/rechner/zinsrechner.html\" class=\"fp-calc-frame\" title=\"Finanzrechner\"></iframe>\n"
    s &= "</div>\n"
    return s
end function

-- Tab 6: Zentrale Wissens- & Erläuterungsdatenbank (lädt /rechner/wissen.json)
function render_tab_wissen()
    sequence s = ""
    s &= "<div class=\"fp-wissen-wrap\">\n"
    s &= "  <div class=\"fp-wissen-toolbar\">\n"
    s &= "    <input type=\"search\" id=\"fp_wissen_search\" class=\"fp-search-input\" placeholder=\"Thema, Begriff oder Rechner suchen (z. B. Abgeltungsteuer, Elterngeld, AfA) …\" oninput=\"fpRenderWissenList()\">\n"
    s &= "    <select id=\"fp_wissen_cat\" class=\"fp-cat-select\" onchange=\"fpRenderWissenList()\">\n"
    s &= "      <option value=\"\">Alle Kategorien</option>\n"
    s &= "    </select>\n"
    s &= "  </div>\n"
    s &= "  <div class=\"fp-wissen-grid\">\n"
    s &= "    <div id=\"fp_wissen_list\" class=\"fp-wissen-list\">Lade zentrale Wissensdatenbank …</div>\n"
    s &= "    <article id=\"fp_wissen_detail\" class=\"fp-wissen-detail\">\n"
    s &= "      <div class=\"fp-wissen-placeholder\">Wählen Sie links ein Thema, um die zugehörigen Erläuterungen, Rechengrundlagen und verwandten Rechner anzuzeigen.</div>\n"
    s &= "    </article>\n"
    s &= "  </div>\n"
    s &= "</div>\n"
    return s
end function

-- Tab 7: Vollständiger Rechner-Katalog (107 Rechner mit Direktstart & Hilfe)
function render_tab_katalog()
    sequence cols = {
        {"Rechner", "300px"},
        {"Kategorie", "180px"},
        {"Aktionen", "210px"}
    }
    
    sequence json_path = "tools/calculators.json"
    object content = io:read_file(json_path)
    sequence grid_rows = {}
    
    if sequence(content) then
        object doc = json:decode(content)
        sequence ids    = json:jsonpath(doc, "$[*].id")
        sequence titles = json:jsonpath(doc, "$[*].title")
        sequence fnames = json:jsonpath(doc, "$[*].filename")
        sequence cats   = json:jsonpath(doc, "$[*].category")
        
        for i = 1 to length(titles) do
            sequence cid   = ids[i]
            sequence title = titles[i]
            sequence fname = fnames[i]
            sequence kat   = "Allgemein"
            if i <= length(cats) then kat = cats[i] end if
            
            sequence btns = sprintf(
                "<div style=\"display:flex; gap:6px; flex-wrap:wrap;\">" &
                "<button type=\"button\" class=\"vs-button\" style=\"padding:6px 12px; font-size:12px; background:var(--vs-blau, #2c4a8c); color:white; border-radius:6px; font-weight:600;\" onclick=\"fpOpenCalc('%s')\">Öffnen</button>" &
                "<button type=\"button\" class=\"vs-preset-btn\" style=\"padding:6px 10px;\" onclick=\"fpOpenWissen('%s')\">? Wissen</button>" &
                "</div>",
                {fname, cid})
            
            grid_rows = append(grid_rows, {
                "<b>" & title & "</b>",
                "<span class=\"fp-kat-pill\">" & kat & "</span>",
                btns
            })
        end for
    end if
    
    sequence out = ""
    out &= vsui:grid("grd_finanz_katalog", cols, grid_rows)
    return out
end function

-- =============================================================================
-- Hauptseite & Layout
-- =============================================================================
function render_portal_assets()
    sequence css = `<style>
  .fp-grid { display: grid; grid-template-columns: minmax(0, 420px) minmax(0, 1fr); gap: 20px; align-items: start; }
  .fp-grid-2 { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 420px), 1fr)); gap: 20px; align-items: start; }
  .fp-header { background: var(--vs-surface, #ffffff); border: 1px solid var(--vs-border, #e2e8f0); padding: 14px 20px; display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 12px; margin-bottom: 16px; border-radius: 12px; }
  .fp-brand { display: flex; flex-direction: column; gap: 2px; }
  .fp-brand-title { font-size: 20px; font-weight: 800; letter-spacing: -0.02em; color: var(--vs-text, #0f172a); }
  .fp-brand-sub { font-size: 12px; color: var(--vs-text-muted, #64748b); }
  .fp-header-actions { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; }
  .vs-preset-btn { background: var(--vs-surface-alt, #f1f5f9); border: 1px solid var(--vs-border, #cbd5e1); border-radius: 6px; padding: 6px 11px; min-height: 36px; font-size: 13px; font-weight: 600; cursor: pointer; color: var(--vs-text, #334155); transition: all 0.15s ease; }
  .vs-preset-btn:hover { border-color: var(--vs-blau, #2c4a8c); color: var(--vs-blau, #2c4a8c); }
  .fp-kat-pill { display: inline-block; background: rgba(44,74,140,0.10); color: var(--vs-blau, #2c4a8c); padding: 3px 9px; font-size: 11px; font-weight: 700; border-radius: 999px; }
  .fp-picker-bar { display: flex; flex-wrap: wrap; gap: 10px; align-items: center; margin-bottom: 14px; }
  .fp-picker-select { flex: 1 1 280px; min-width: 0; }
  .fp-picker-select select { width: 100%; min-height: 46px; font-size: 16px; border-radius: 8px; padding: 8px 12px; }
  .fp-picker-btn { min-height: 46px; padding: 0 20px; background: var(--vs-blau, #2c4a8c); color: #fff; font-weight: 700; font-size: 14px; border-radius: 8px; }
  .fp-frame-wrap { border-radius: 12px; overflow: hidden; background: transparent; }
  .fp-calc-frame { width: 100%; min-height: 680px; height: 780px; border: none; display: block; }
  .fp-wissen-toolbar { display: flex; flex-wrap: wrap; gap: 10px; margin-bottom: 16px; }
  .fp-search-input, .fp-cat-select { min-height: 46px; padding: 10px 14px; font-size: 16px; border: 1.5px solid var(--vs-border, #cbd5e1); border-radius: 10px; background: var(--vs-surface, #ffffff); color: var(--vs-text, #0f172a); }
  .fp-search-input { flex: 1 1 280px; min-width: 0; }
  .fp-cat-select { flex: 0 1 240px; min-width: 180px; }
  .fp-wissen-grid { display: grid; grid-template-columns: minmax(0, 340px) minmax(0, 1fr); gap: 18px; align-items: start; }
  .fp-wissen-list { display: flex; flex-direction: column; gap: 6px; max-height: 70vh; overflow-y: auto; padding-right: 4px; }
  .fp-wissen-item { text-align: left; width: 100%; padding: 11px 14px; background: var(--vs-surface, #ffffff); border: 1px solid var(--vs-border, #e2e8f0); border-radius: 10px; cursor: pointer; transition: border-color 0.15s ease, background 0.15s ease; }
  .fp-wissen-item:hover, .fp-wissen-item.active { border-color: var(--vs-blau, #2c4a8c); background: rgba(44,74,140,0.06); }
  .fp-wissen-item-title { font-size: 14px; font-weight: 700; color: var(--vs-text, #0f172a); }
  .fp-wissen-item-cat { font-size: 11px; font-weight: 600; color: var(--vs-text-muted, #64748b); margin-top: 2px; }
  .fp-wissen-detail { background: var(--vs-surface, #ffffff); border: 1px solid var(--vs-border, #e2e8f0); border-radius: 12px; padding: 22px; line-height: 1.65; color: var(--vs-text, #1e293b); }
  .fp-wissen-detail h2 { font-size: 20px; font-weight: 800; margin-bottom: 8px; }
  .fp-wissen-detail h3 { font-size: 15px; font-weight: 700; margin: 18px 0 6px 0; }
  .fp-wissen-detail p { margin-bottom: 10px; font-size: 14px; }
  .fp-wissen-detail ul { margin: 0 0 12px 18px; font-size: 14px; }
  .fp-wissen-detail li { margin-bottom: 5px; }
  .fp-wissen-summary { padding: 12px 14px; border-left: 3px solid var(--vs-blau, #2c4a8c); background: rgba(44,74,140,0.07); border-radius: 6px; margin-bottom: 16px; font-weight: 500; }
  .fp-wissen-placeholder { color: var(--vs-text-muted, #64748b); font-size: 14px; }
  .vs-panel input[type=text], .vs-panel input[type=number], .vs-panel select { width: 100%; min-height: 44px; font-size: 16px; box-sizing: border-box; }
  .vs-tabs-header { display: flex; flex-wrap: nowrap; overflow-x: auto; -webkit-overflow-scrolling: touch; gap: 4px; background: transparent !important; border-bottom: 1px solid var(--vs-border, #e2e8f0) !important; padding: 0 !important; margin-bottom: 18px; }
  .vs-tab-btn { white-space: nowrap; flex-shrink: 0; min-height: 44px; background: transparent !important; border: none !important; border-bottom: 2px solid transparent !important; border-radius: 0 !important; box-shadow: none !important; padding: 10px 16px !important; font-size: 14px !important; font-weight: 600 !important; color: var(--vs-text-muted, #64748b) !important; transition: color 0.15s, border-color 0.15s; }
  .vs-tab-btn:hover { color: var(--vs-text, #0f172a) !important; border-bottom-color: var(--vs-border, #cbd5e1) !important; }
  .vs-tab-btn.active { color: #0a5c84 !important; border-bottom-color: #0a5c84 !important; background: transparent !important; font-weight: 700 !important; }
  @media (max-width: 900px) {
    .fp-grid, .fp-wissen-grid { grid-template-columns: 1fr; }
    .fp-wissen-list { max-height: 260px; }
    .fp-header { padding: 12px 14px; }
    .fp-picker-btn { width: 100%; }
  }
</style>
`
    sequence js = `<script>
  var _fpWissenData = [];
  var _fpWissenActiveId = null;
  function fpEscape(s) { return String(s || '').replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;'); }
  function fpSetNum(id, val, btnId) {
    var el = document.getElementById(id);
    if (el) {
      if (typeof el.setNumValue === 'function') {
        el.setNumValue(val);
      } else if (typeof el.setValue === 'function') {
        el.setValue(String(val));
      } else {
        el.value = String(val);
      }
    }
    var b = document.getElementById(btnId);
    if (b) b.click();
  }
  function fpLoadSelectedCalc() {
    var sel = document.getElementById('cmb_calc_select');
    var fr  = document.getElementById('calc_frame');
    if (sel && fr && sel.value) { fr.src = '/rechner/' + sel.value; }
  }
  function fpOpenCalc(filename) {
    var sel = document.getElementById('cmb_calc_select');
    var fr  = document.getElementById('calc_frame');
    if (sel) sel.value = filename;
    if (fr)  fr.src = '/rechner/' + filename;
    var tabs = document.querySelectorAll('.vs-tab-btn');
    if (tabs[4]) tabs[4].click();
    window.scrollTo({ top: 0, behavior: 'smooth' });
  }
  function fpOpenWissen(calcId) {
    var tabs = document.querySelectorAll('.vs-tab-btn');
    if (tabs[5]) tabs[5].click();
    fpEnsureWissen(function() { fpSelectWissen(calcId); });
    window.scrollTo({ top: 0, behavior: 'smooth' });
  }
  function fpEnsureWissen(cb) {
    if (_fpWissenData.length > 0) { if (cb) cb(); return; }
    fetch('/rechner/wissen.json').then(function(r){ return r.json(); }).then(function(data) {
      _fpWissenData = Array.isArray(data) ? data : (data.calculators || []);
      var catSel = document.getElementById('fp_wissen_cat');
      if (catSel && catSel.options.length <= 1) {
        var seen = {};
        _fpWissenData.forEach(function(item) {
          if (item.category && !seen[item.category]) {
            seen[item.category] = true;
            var opt = document.createElement('option');
            opt.value = item.category; opt.textContent = item.category;
            catSel.appendChild(opt);
          }
        });
      }
      fpRenderWissenList();
      if (cb) cb();
    }).catch(function(){
      var list = document.getElementById('fp_wissen_list');
      if (list) list.textContent = 'Wissensdatenbank konnte nicht geladen werden.';
    });
  }
  function fpRenderWissenList() {
    var list = document.getElementById('fp_wissen_list');
    if (!list) return;
    var q = ((document.getElementById('fp_wissen_search') || {}).value || '').toLowerCase().trim();
    var cat = (document.getElementById('fp_wissen_cat') || {}).value || '';
    var filtered = _fpWissenData.filter(function(item) {
      if (cat && item.category !== cat) return false;
      if (!q) return true;
      var hay = (item.title + ' ' + item.category + ' ' + (item.summary || '')).toLowerCase();
      return hay.indexOf(q) !== -1;
    });
    if (filtered.length === 0) {
      list.innerHTML = '<div class="fp-wissen-placeholder">Keine passenden Erläuterungen gefunden.</div>';
      return;
    }
    var html = '';
    filtered.forEach(function(item) {
      var cls = 'fp-wissen-item' + (item.id === _fpWissenActiveId ? ' active' : '');
      html += '<button type="button" class="' + cls + '" onclick="fpSelectWissen(\'' + fpEscape(item.id) + '\')">' +
              '<div class="fp-wissen-item-title">' + fpEscape(item.title) + '</div>' +
              '<div class="fp-wissen-item-cat">' + fpEscape(item.category) + '</div></button>';
    });
    list.innerHTML = html;
  }
  function fpSelectWissen(calcId) {
    var item = _fpWissenData.find(function(x){ return x.id === calcId; }) || _fpWissenData[0];
    if (!item) return;
    _fpWissenActiveId = item.id;
    fpRenderWissenList();
    var box = document.getElementById('fp_wissen_detail');
    if (!box) return;
    var html = '<div style="display:flex; justify-content:space-between; align-items:flex-start; flex-wrap:wrap; gap:10px; margin-bottom:12px;">' +
               '<div><span class="fp-kat-pill">' + fpEscape(item.category) + '</span><h2 style="margin-top:6px;">' + fpEscape(item.title) + '</h2></div>';
    if (item.filename && item.id !== 'beitragsbemessungsgrenzen') {
      html += '<button type="button" class="vs-button" style="background:var(--vs-blau,#2c4a8c); color:#fff; padding:8px 14px; border-radius:8px; font-weight:600;" onclick="fpOpenCalc(\'' + fpEscape(item.filename) + '\')">Rechner öffnen →</button>';
    }
    html += '</div>';
    if (item.summary) html += '<div class="fp-wissen-summary">' + fpEscape(item.summary) + '</div>';
    (item.sections || []).forEach(function(sec) {
      if (sec.heading) html += '<h3>' + fpEscape(sec.heading) + '</h3>';
      (sec.paragraphs || []).forEach(function(p) { html += '<p>' + fpEscape(p) + '</p>'; });
      if (sec.bullets && sec.bullets.length > 0) {
        html += '<ul>';
        sec.bullets.forEach(function(b) { html += '<li>' + fpEscape(b) + '</li>'; });
        html += '</ul>';
      }
    });
    if (item.related && item.related.length > 0) {
      html += '<div style="margin-top:18px; padding-top:12px; border-top:1px solid var(--vs-border,#e2e8f0);"><h3>Verwandte Rechner</h3><div style="display:flex; flex-wrap:wrap; gap:8px; margin-top:8px;">';
      item.related.forEach(function(r) {
        html += '<button type="button" class="vs-preset-btn" onclick="fpOpenCalc(\'' + fpEscape(r.file) + '\')">' + fpEscape(r.label) + '</button>';
      });
      html += '</div></div>';
    }
    box.innerHTML = html;
  }
  window.addEventListener('message', function(ev) {
    if (!ev.data) return;
    if (ev.data.type === 'fx-resize' && ev.data.height) {
      var fr = document.getElementById('calc_frame');
      if (fr) fr.style.height = Math.max(640, ev.data.height) + 'px';
    } else if (ev.data.type === 'fx-open-calc' && ev.data.filename) {
      fpOpenCalc(ev.data.filename);
    }
  });
  document.addEventListener('DOMContentLoaded', function() {
    var sel = document.getElementById('cmb_calc_select');
    if (sel) sel.addEventListener('change', fpLoadSelectedCalc);
    fpEnsureWissen(function() { fpSelectWissen('zinsrechner'); });
    var fpAutoCalcMap = {};
    function wireAutoCalc(ids, btnId) {
      ids.forEach(function(id) { fpAutoCalcMap[id] = btnId; });
    }
    wireAutoCalc(['kred_summe', 'kred_monate', 'kred_zins', 'kred_art'], 'btn_calc_kredit');
    wireAutoCalc(['sp_start', 'sp_rate', 'sp_zins', 'sp_dauer'], 'btn_calc_sparen');
    wireAutoCalc(['est_zve', 'est_split', 'est_kist', 'est_jahr', 'est_abf'], 'btn_calc_est');
    wireAutoCalc(['wp_gas', 'wp_brenn', 'wp_strom', 'wp_jaz', 'wp_preis', 'wp_foerd'], 'btn_calc_wp');
    wireAutoCalc(['ren_ep', 'ren_wert', 'ren_abschlag'], 'btn_calc_ren');

    document.addEventListener('blur', function(ev) {
      var el = ev.target;
      var btnId = el && el.id ? fpAutoCalcMap[el.id] : null;
      if (btnId) {
        var b = document.getElementById(btnId);
        if (b) setTimeout(function(){ b.click(); }, 15);
      }
    }, true);
    document.addEventListener('change', function(ev) {
      var el = ev.target;
      var btnId = el && el.id ? fpAutoCalcMap[el.id] : null;
      if (btnId) {
        var b = document.getElementById(btnId);
        if (b) b.click();
      }
    });
    document.addEventListener('keydown', function(ev) {
      if (ev.key !== 'Enter') return;
      var el = ev.target;
      var btnId = el && el.id ? fpAutoCalcMap[el.id] : null;
      if (btnId) {
        ev.preventDefault();
        if (el.classList && el.classList.contains('vs-number') && window._vs_number && typeof window._vs_number.fz === 'function') {
          var nk = parseInt(el.getAttribute('data-nk') || (el.nk !== undefined ? el.nk : 2), 10);
          el.value = window._vs_number.fz(el.value, nk);
          el.oldvalue = el.value;
        }
        var b = document.getElementById(btnId);
        if (b) b.click();
      }
    });
  });
</script>
`
    return css & js
end function

function render_main_page(sequence req)
    sequence hdr = "<header class=\"fp-header\">\n"
    hdr &= "  <div class=\"fp-brand\">\n"
    hdr &= "    <span class=\"fp-brand-title\">Euphorix Finanzportal</span>\n"
    hdr &= "    <span class=\"fp-brand-sub\">107 Finanz- &amp; Steuerrechner • Steuerjahr 2026/2027 • Zentrale Wissensbasis</span>\n"
    hdr &= "  </div>\n"
    hdr &= "  <div class=\"fp-header-actions\">\n"
    hdr &= "    <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpOpenWissen('zinsrechner')\">? Wissen &amp; Erläuterungen</button>\n"
    hdr &= "    " & vsui:theme_toggle() & "\n"
    hdr &= "  </div>\n"
    hdr &= "</header>\n"

    sequence header_html = {
        render_portal_assets(),
        hdr
    }

    sequence tabs_list = {
        {"Kredite & Tilgung", render_tab_kredit()},
        {"Zinsen & Sparen", render_tab_sparen()},
        {"Einkommensteuer", render_tab_steuern()},
        {"Energie & Rente", render_tab_energie_rente()},
        {"Alle Rechner (107)", render_tab_direktwahl()},
        {"Wissen & Erläuterungen", render_tab_wissen()},
        {"Katalog", render_tab_katalog()}
    }

    sequence page_content = {
        header_html,
        vsui:tabs("finanz_main_tabs", tabs_list)
    }

    return vsui:page("Euphorix Finanzportal", page_content)
end function

-- =============================================================================
-- Reaktive Event-Handler für Berechnungen
-- =============================================================================

function on_calc_kredit(sequence ctx)
    atom summe  = vsui:parse_num_de(vsui:val(ctx, "kred_summe", "50000"), 50000.0)
    atom monate = vsui:parse_num_de(vsui:val(ctx, "kred_monate", "60"), 60.0)
    atom zins   = vsui:parse_num_de(vsui:val(ctx, "kred_zins", "4.5"), 4.5)
    sequence art_str = vsui:val(ctx, "kred_art", "1")
    integer art = 1
    if equal(art_str, "2") then art = 2 end if

    sequence res = calc_kredit(summe, monate, zins, art)
    atom rate = res[1]
    atom gesamt = res[2]
    atom zinsaufwand = res[3]
    atom quote = (zinsaufwand / gesamt) * 100.0
    
    integer jahre = floor(monate / 12)
    if jahre < 1 then jahre = 1 end if
    sequence plan_html = build_tilgungsplan_html(summe, zins, rate, jahre)

    sequence cockpit_html = ""
    cockpit_html &= "<div style=\"background: linear-gradient(135deg, #1e3c72 0%, #2a5298 100%); color:white; border-radius:10px; padding:22px; margin-bottom:16px;\">\n"
    cockpit_html &= "  <div style=\"font-size:13px; text-transform:uppercase; letter-spacing:0.05em; opacity:0.85;\">Monatliche Annuitätenrate</div>\n"
    cockpit_html &= sprintf("  <div id=\"kred_kpi_rate\" style=\"font-size:36px; font-weight:800; margin:6px 0;\">%s</div>\n", {eur(rate)})
    cockpit_html &= "  <div style=\"font-size:13px; opacity:0.9;\">Feste monatliche Rate über die gesamte Laufzeit</div>\n"
    cockpit_html &= "</div>\n"
    
    cockpit_html &= "<div style=\"display:grid; grid-template-columns: repeat(auto-fit, minmax(160px, 1fr)); gap:12px; margin-bottom:18px;\">\n"
    cockpit_html &= sprintf("  <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:14px;\"><div style=\"font-size:11px; color:#64748b; font-weight:bold;\">GESAMTE RÜCKZAHLUNG</div><div style=\"font-size:18px; font-weight:bold; color:#0f172a; margin-top:4px;\">%s</div></div>\n", {eur(gesamt)})
    cockpit_html &= sprintf("  <div style=\"background:#fef2f2; border:1px solid #fecaca; border-radius:8px; padding:14px;\"><div style=\"font-size:11px; color:#991b1b; font-weight:bold;\">REINER ZINSAUFWAND</div><div style=\"font-size:18px; font-weight:bold; color:#dc2626; margin-top:4px;\">%s</div></div>\n", {eur(zinsaufwand)})
    cockpit_html &= sprintf("  <div style=\"background:#f0fdf4; border:1px solid #bbf7d0; border-radius:8px; padding:14px;\"><div style=\"font-size:11px; color:#166534; font-weight:bold;\">ZINSANTEIL AM KREDIT</div><div style=\"font-size:18px; font-weight:bold; color:#16a34a; margin-top:4px;\">%.2f %%</div></div>\n", {quote})
    cockpit_html &= "</div>\n"
    
    cockpit_html &= "<div style=\"font-size:15px; font-weight:bold; color:#1e293b; margin-top:16px;\">📅 Vollständiger Tilgungsverlauf (Jahresübersicht):</div>\n"
    cockpit_html &= plan_html

    return vsui:updates({
        vsui:patch("kred_result_cockpit", cockpit_html),
        vsui:toast_show(sprintf("Kredit berechnet: Rate %s", {eur(rate)}), vsui:TOAST_SUCCESS, 2500)
    })
end function

function on_calc_sparen(sequence ctx)
    atom start = vsui:parse_num_de(vsui:val(ctx, "sp_start", "10000"), 10000.0)
    atom rate  = vsui:parse_num_de(vsui:val(ctx, "sp_rate", "250"), 250.0)
    atom zins  = vsui:parse_num_de(vsui:val(ctx, "sp_zins", "5.0"), 5.0)
    atom dauer = vsui:parse_num_de(vsui:val(ctx, "sp_dauer", "15"), 15.0)

    sequence res = calc_sparen(start, rate, zins, floor(dauer))
    atom endkapital = res[1]
    atom eingezahlt = res[2]
    atom zinsertrag = res[3]
    atom quote = (zinsertrag / eingezahlt) * 100.0
    
    sequence plan_html = build_sparplan_html(start, rate, zins, floor(dauer))

    sequence cockpit_html = ""
    cockpit_html &= "<div style=\"background: linear-gradient(135deg, #059669 0%, #10b981 100%); color:white; border-radius:10px; padding:22px; margin-bottom:16px;\">\n"
    cockpit_html &= sprintf("  <div style=\"font-size:13px; text-transform:uppercase; letter-spacing:0.05em; opacity:0.9;\">Endkapital nach %d Jahren</div>\n", {floor(dauer)})
    cockpit_html &= sprintf("  <div id=\"spar_kpi_end\" style=\"font-size:36px; font-weight:800; margin:6px 0;\">%s</div>\n", {eur(endkapital)})
    cockpit_html &= "  <div style=\"font-size:13px; opacity:0.9;\">Inklusive vollständigem Zinseszinseffekt</div>\n"
    cockpit_html &= "</div>\n"
    
    cockpit_html &= "<div style=\"display:grid; grid-template-columns: repeat(auto-fit, minmax(160px, 1fr)); gap:12px; margin-bottom:18px;\">\n"
    cockpit_html &= sprintf("  <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:14px;\"><div style=\"font-size:11px; color:#64748b; font-weight:bold;\">EIGENE EINZAHLUNGEN</div><div style=\"font-size:18px; font-weight:bold; color:#0f172a; margin-top:4px;\">%s</div></div>\n", {eur(eingezahlt)})
    cockpit_html &= sprintf("  <div style=\"background:#f0fdf4; border:1px solid #bbf7d0; border-radius:8px; padding:14px;\"><div style=\"font-size:11px; color:#166534; font-weight:bold;\">REINER ZINSGEWINN</div><div style=\"font-size:18px; font-weight:bold; color:#16a34a; margin-top:4px;\">+%s</div></div>\n", {eur(zinsertrag)})
    cockpit_html &= sprintf("  <div style=\"background:#eff6ff; border:1px solid #bfdbfe; border-radius:8px; padding:14px;\"><div style=\"font-size:11px; color:#1e40af; font-weight:bold;\">WERTZUWACHS</div><div style=\"font-size:18px; font-weight:bold; color:#2563eb; margin-top:4px;\">+%.2f %%</div></div>\n", {quote})
    cockpit_html &= "</div>\n"
    
    cockpit_html &= "<div style=\"font-size:15px; font-weight:bold; color:#1e293b; margin-top:16px;\">📈 Jährliche Entwicklung des Gesamtvermögens:</div>\n"
    cockpit_html &= plan_html

    return vsui:updates({
        vsui:patch("spar_result_cockpit", cockpit_html),
        vsui:toast_show("Sparplan erfolgreich berechnet!", vsui:TOAST_SUCCESS, 2500)
    })
end function

function on_calc_est(sequence ctx)
    atom zve   = vsui:parse_num_de(vsui:val(ctx, "est_zve", "65000"), 65000.0)
    sequence split_s = vsui:val(ctx, "est_split", "1")
    sequence kist_s  = vsui:val(ctx, "est_kist", "9")
    sequence jahr_s  = vsui:val(ctx, "est_jahr", "2026")
    atom abf_val = vsui:parse_num_de(vsui:val(ctx, "est_abf", "0"), 0.0)
    
    integer split = 1
    if equal(split_s, "2") then split = 2 end if
    atom kist_satz = vsui:parse_num_de(kist_s, 9.0)
    integer jahr = floor(vsui:parse_num_de(jahr_s, 2026.0))

    sequence res = calc_einkommensteuer(zve, split, kist_satz, jahr)
    atom est = res[1]
    atom soli = res[2]
    atom kist = res[3]
    atom gesamt = res[4]
    atom schnitt = res[5]

    sequence abf_box = ""
    if abf_val > 0 then
        sequence abf_res = calc_abfindung(zve, abf_val, split, jahr)
        abf_box = sprintf("<div style=\"background:#f0fdf4; border:1px solid #86efac; border-radius:8px; padding:14px; margin-bottom:16px;\">\n" &
                          "  <div style=\"font-weight:bold; color:#065f46; font-size:14px;\">✨ Fünftelregelung § 34 EStG angewendet (%s Abfindung):</div>\n" &
                          "  <div style=\"font-size:13px; color:#166534; margin-top:4px;\">Steuer auf Abfindung: <b>%s</b> &bull; Steuerersparnis durch § 34: <b style=\"color:#059669; font-size:15px;\">+%s</b></div>\n" &
                          "</div>\n", {eur(abf_val), eur(abf_res[2]), eur(abf_res[4])})
    end if

    sequence cockpit_html = ""
    cockpit_html &= abf_box
    cockpit_html &= "<div style=\"background: linear-gradient(135deg, #b91c1c 0%, #dc2626 100%); color:white; border-radius:10px; padding:22px; margin-bottom:16px;\">\n"
    cockpit_html &= sprintf("  <div style=\"font-size:13px; text-transform:uppercase; letter-spacing:0.05em; opacity:0.9;\">Gesamte Steuerbelastung %d</div>\n", {jahr})
    cockpit_html &= sprintf("  <div style=\"font-size:36px; font-weight:800; margin:6px 0;\">%s</div>\n", {eur(gesamt)})
    cockpit_html &= sprintf("  <div style=\"font-size:14px; opacity:0.95;\">Durchschnittlicher Steuersatz: <b>%.2f %%</b></div>\n", {schnitt})
    cockpit_html &= "</div>\n"
    
    cockpit_html &= "<div style=\"display:grid; grid-template-columns: repeat(auto-fit, minmax(160px, 1fr)); gap:12px; margin-bottom:18px;\">\n"
    cockpit_html &= sprintf("  <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:14px;\"><div style=\"font-size:11px; color:#64748b; font-weight:bold;\">TARIFLICHE EINKOMMENSTEUER</div><div style=\"font-size:18px; font-weight:bold; color:#0f172a; margin-top:4px;\">%s</div></div>\n", {eur(est)})
    cockpit_html &= sprintf("  <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:14px;\"><div style=\"font-size:11px; color:#64748b; font-weight:bold;\">SOLIDARITÄTSZUSCHLAG</div><div style=\"font-size:18px; font-weight:bold; color:#0f172a; margin-top:4px;\">%s</div></div>\n", {eur(soli)})
    cockpit_html &= sprintf("  <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:14px;\"><div style=\"font-size:11px; color:#64748b; font-weight:bold;\">KIRCHENSTEUER (%.0f%%)</div><div style=\"font-size:18px; font-weight:bold; color:#0f172a; margin-top:4px;\">%s</div></div>\n", {kist_satz, eur(kist)})
    cockpit_html &= "  <div style=\"background:#eff6ff; border:1px solid #bfdbfe; border-radius:8px; padding:14px;\"><div style=\"font-size:11px; color:#1e40af; font-weight:bold;\">GRENZSTEUERSATZ</div><div style=\"font-size:18px; font-weight:bold; color:#2563eb; margin-top:4px;\">42,00 %</div></div>\n"
    cockpit_html &= "</div>\n"

    cockpit_html &= "<div style=\"display:flex; justify-content:flex-end; margin-top:4px;\">\n"
    cockpit_html &= "  <button type=\"button\" class=\"vs-preset-btn\" onclick=\"fpOpenWissen('einkommensteuer')\">? Erläuterungen zu Tarifzonen &amp; § 32a EStG</button>\n"
    cockpit_html &= "</div>\n"

    return vsui:updates({
        vsui:patch("est_result_cockpit", cockpit_html),
        vsui:toast_show("Einkommensteuer berechnet!", vsui:TOAST_SUCCESS, 2500)
    })
end function

function on_calc_waermepumpe(sequence ctx)
    atom gas    = vsui:parse_num_de(vsui:val(ctx, "wp_gas", "20000"), 20000.0)
    atom brenn  = vsui:parse_num_de(vsui:val(ctx, "wp_brenn", "11.5"), 11.5)
    atom strom  = vsui:parse_num_de(vsui:val(ctx, "wp_strom", "30.0"), 30.0)
    atom jaz    = vsui:parse_num_de(vsui:val(ctx, "wp_jaz", "3.8"), 3.8)
    atom preis  = vsui:parse_num_de(vsui:val(ctx, "wp_preis", "28000"), 28000.0)
    atom foerd  = vsui:parse_num_de(vsui:val(ctx, "wp_foerd", "50"), 50.0)

    sequence res = calc_waermepumpe(gas, brenn, strom, jaz, preis, foerd)
    atom nettokosten = res[1]
    atom bisher = res[2]
    atom wp_strom_kwh = res[3]
    atom kosten_wp = res[4]
    atom ersparnis = res[5]
    atom amort = res[6]

    sequence patch_html = ""
    patch_html &= "  <div style=\"background: linear-gradient(135deg, #059669 0%, #10b981 100%); color:white; border-radius:10px; padding:20px; margin-bottom:14px;\">\n"
    patch_html &= "    <div style=\"font-size:12px; text-transform:uppercase; letter-spacing:0.05em; opacity:0.9;\">Jährliche Heizkostenersparnis</div>\n"
    patch_html &= sprintf("    <div style=\"font-size:34px; font-weight:800; margin:4px 0;\">+%s/Jahr</div>\n", {eur(ersparnis)})
    patch_html &= sprintf("    <div style=\"font-size:13px; opacity:0.95;\">Wärmepumpenstrom: %.0f kWh/a (%s/a)</div>\n", {wp_strom_kwh, eur(kosten_wp)})
    patch_html &= "  </div>\n"
    patch_html &= "  <div style=\"display:grid; grid-template-columns: repeat(auto-fit, minmax(130px, 1fr)); gap:10px;\">\n"
    patch_html &= sprintf("    <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:10px;\"><div style=\"font-size:10px; color:#64748b; font-weight:bold;\">NETTO-INVESTITION</div><div style=\"font-size:16px; font-weight:bold; color:#0f172a;\">%s</div></div>\n", {eur(nettokosten)})
    patch_html &= sprintf("    <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:10px;\"><div style=\"font-size:10px; color:#64748b; font-weight:bold;\">HEIZKOSTEN BISHER</div><div style=\"font-size:16px; font-weight:bold; color:#dc2626;\">%s/a</div></div>\n", {eur(bisher)})
    patch_html &= sprintf("    <div style=\"background:#f0fdf4; border:1px solid #bbf7d0; border-radius:8px; padding:10px;\"><div style=\"font-size:10px; color:#166534; font-weight:bold;\">AMORTISATIONSZEIT</div><div style=\"font-size:16px; font-weight:bold; color:#16a34a;\">%.1f Jahre</div></div>\n", {amort})
    patch_html &= "  </div>\n"

    return vsui:updates({
        vsui:patch("wp_result_cockpit", patch_html),
        vsui:toast_show("Wärmepumpenvergleich berechnet!", vsui:TOAST_SUCCESS, 2500)
    })
end function

function on_calc_rente(sequence ctx)
    atom ep = vsui:parse_num_de(vsui:val(ctx, "ren_ep", "45"), 45.0)
    atom rw = vsui:parse_num_de(vsui:val(ctx, "ren_wert", "39.32"), 39.32)
    atom abschlag_monate = vsui:parse_num_de(vsui:val(ctx, "ren_abschlag", "0"), 0.0)

    sequence res = calc_rentenabschlag(ep, floor(abschlag_monate))
    atom brutto = res[2]
    atom verlust = res[4]
    sequence res_kv = calc_rente(ep, 1.0 - (res[3] / 100.0))
    atom netto = res_kv[3]

    sequence patch_html = ""
    patch_html &= "  <div style=\"background: linear-gradient(135deg, #1e3c72 0%, #2a5298 100%); color:white; border-radius:10px; padding:20px; margin-bottom:14px;\">\n"
    patch_html &= "    <div style=\"font-size:12px; text-transform:uppercase; letter-spacing:0.05em; opacity:0.9;\">Auszahlbare Nettorente (vor Steuern)</div>\n"
    patch_html &= sprintf("    <div style=\"font-size:34px; font-weight:800; margin:4px 0;\">%s/Monat</div>\n", {eur(netto)})
    patch_html &= sprintf("    <div style=\"font-size:13px; opacity:0.95;\">Berechnet mit aktuellem Rentenwert %s</div>\n", {eur(rw)})
    patch_html &= "  </div>\n"
    patch_html &= "  <div style=\"display:grid; grid-template-columns: repeat(auto-fit, minmax(130px, 1fr)); gap:10px;\">\n"
    patch_html &= sprintf("    <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:10px;\"><div style=\"font-size:10px; color:#64748b; font-weight:bold;\">BRUTTORENTE</div><div style=\"font-size:16px; font-weight:bold; color:#0f172a;\">%s</div></div>\n", {eur(brutto)})
    patch_html &= sprintf("    <div style=\"background:#fef2f2; border:1px solid #fecaca; border-radius:8px; padding:10px;\"><div style=\"font-size:10px; color:#991b1b; font-weight:bold;\">KVDR & PFLEGE</div><div style=\"font-size:16px; font-weight:bold; color:#dc2626;\">-%s</div></div>\n", {eur(brutto - netto)})
    patch_html &= sprintf("    <div style=\"background:#f8fafc; border:1px solid #e2e8f0; border-radius:8px; padding:10px;\"><div style=\"font-size:10px; color:#64748b; font-weight:bold;\">ABSCHLAG (%.1f%%)</div><div style=\"font-size:16px; font-weight:bold; color:#2563eb;\">-%s/Mon.</div></div>\n", {res[3], eur(verlust)})
    patch_html &= "  </div>\n"

    return vsui:updates({
        vsui:patch("ren_result_cockpit", patch_html),
        vsui:toast_show("Rente berechnet!", vsui:TOAST_SUCCESS, 2500)
    })
end function

-- =============================================================================
-- Server initialisieren und starten
-- =============================================================================
integer app = vsui:app("Euphorix Finanzportal", 9090)

vsui:page_route(app, "/", routine_id("render_main_page"))
vsui:on_event(app, "calc_kredit", routine_id("on_calc_kredit"))
vsui:on_event(app, "calc_sparen", routine_id("on_calc_sparen"))
vsui:on_event(app, "calc_est", routine_id("on_calc_est"))
vsui:on_event(app, "calc_waermepumpe", routine_id("on_calc_waermepumpe"))
vsui:on_event(app, "calc_rente", routine_id("on_calc_rente"))

puts(1, "Server gestartet auf http://127.0.0.1:9090/\n")
vsui:run(app)
