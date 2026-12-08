-- =============================================================================
-- Euphorix Tutorial - Kapitel 10: Web-, TUI- & Desktop-Frontends + ESP
-- Behandelte Module: std/esp.e, std/vsui.e, std/vstui.e, std/ui5.e, std/gui.e
-- Ausführen mit: ./euphorix tutorial/10_web_und_gui.ex
-- =============================================================================

include std/esp.e as esp
include std/vsui.e as vsui
include std/vstui.e as tui
include std/ui5.e as ui5
include std/gui.e as gui

puts(1, "=====================================================================\n")
puts(1, "  KAPITEL 10: Web-, TUI-, Template- & Desktop-Frameworks\n")
puts(1, "=====================================================================\n\n")

-- -----------------------------------------------------------------------------
-- 1. std/vsui.e - High-Density Web-UI Suite (html/)
-- Autarkes, reaktives Webframework (HTMX & Vaadin Fusion) für ERP-Cockpits.
-- -----------------------------------------------------------------------------
puts(1, "--- 1. std/vsui.e (HTMX & Vaadin Fusion) ---\n")

-- Formular-Elemente generieren (mit opt_xywh Positionierung und kaufmännischem numinput)
sequence fld_kdnr   = vsui:input("txt_kdnr", "10042", "Kundennummer...")
sequence fld_umsatz = vsui:numinput("num_umsatz", 50000.0, 2, {vsui:opt_xywh(10, 50, 160, 28)})
sequence btn_save   = vsui:button("btn_save", "Speichern", "on_save", "width: 140px;")

printf(1, "Generiertes Input-HTML:    %s\n", {fld_kdnr})
printf(1, "Kaufm. NumInput-HTML:      %s\n", {fld_umsatz})
printf(1, "Generierter Button-HTML:   %s\n", {btn_save})

-- Kaufmännische Zahlenformatierung (DIN 5008)
printf(1, "Formatierte Zahl (2 NK):   %s €\n", {vsui:format_num_de(50000.0, 2)})

-- Dashboard KPI Stat-Card & Dark-Mode Theme-Toggle
sequence kpi_card = vsui:stat_card("kpi_umsatz", "Jahresumsatz", "142.500,00 €", "+12.4% ggü. Vorjahr", vsui:TREND_UP, "💶")
sequence btn_theme = vsui:theme_toggle("btn_theme_toggle")
printf(1, "KPI Stat-Card HTML:        %s\n", {kpi_card[1..45] & "..."})
printf(1, "Theme-Toggle Button:       %s\n", {btn_theme})

-- Dynamischer Client-Patch ohne Seiten-Reload (HTMX-Hypermedia-Prinzip)
sequence patch_antw = vsui:updates({
    vsui:set_val("txt_kdnr", "10043"),
    vsui:set_xywh("win_detail", 100, 150, 500, 400),
    vsui:toast_show("Kunde erfolgreich angelegt!", vsui:TOAST_SUCCESS)
})
printf(1, "Reaktiver JSON-Patch:      %s\n\n", {patch_antw[2]})


-- -----------------------------------------------------------------------------
-- 2. std/ui5.e - SAP UI5 Web Components 2.29
-- Moderne Enterprise-Webkomponenten mit Fiori-Design und voller Zugänglichkeit.
-- -----------------------------------------------------------------------------
puts(1, "--- 2. std/ui5.e ---\n")
sequence ui5_btn = ui5:button("btn_sap", "Im ERP buchen", "Emphasized")
sequence ui5_inp = ui5:input("inp_sap", "Material-Nummer eingeben")
printf(1, "UI5 Web Component Button: %s\n", {ui5_btn})
printf(1, "UI5 Web Component Input:  %s\n\n", {ui5_inp})


-- -----------------------------------------------------------------------------
-- 3. std/gui.e - Native Desktop-Benutzeroberflächen mit Java Swing / AWT
-- Fenster, Dialoge, Buttons und Tabellen für Desktop-Betriebssysteme.
-- -----------------------------------------------------------------------------
puts(1, "--- 3. std/gui.e ---\n")
puts(1, "Plattformunabhängige Desktop-UIs mit gui:window(), gui:button() und Events.\n")
puts(1, "Läuft nativ auf Linux (X11/Wayland), macOS und Windows ohne externe Treiber.\n\n")

-- -----------------------------------------------------------------------------
-- 4. std/esp.e - Euphorix Server Pages (On-the-Fly Template-Engine, JSP/PHP)
-- Mischt Euphorix-Code direkt mit HTML oder beliebigen Nicht-HTML-Textformaten.
-- -----------------------------------------------------------------------------
puts(1, "--- 4. std/esp.e (Euphorix Server Pages – On-the-Fly Templates) ---\n")
sequence html_tpl = "<h1>Hallo <%= name %>!</h1>\n" &
    "<% if betrag >= 1000 then %><p>Premium-Betrag: <%= eur(betrag) %></p><% end if %>"
sequence rendered_html = esp:render(html_tpl, {
    {"name", "Volker <Admin>"},
    {"betrag", 2450.50}
})
printf(1, "HTML-Ausgabe (XSS-sicher):\n%s\n", {rendered_html})

sequence cfg_tpl = "upstream <%- app %> {\n" &
    "<% foreach n in nodes do %>    server <%- n.host %>:<%- n.port %>;\n<% end foreach %>}"
sequence rendered_cfg = esp:render(cfg_tpl, {
    {"app", "euphorix_api"},
    {"nodes", {
        {{"host", "127.0.0.1"}, {"port", 9090}},
        {{"host", "127.0.0.1"}, {"port", 9091}}
    }}
})
printf(1, "Nicht-HTML-Config (Rohausgabe mit <%%- ... %%>):\n%s\n\n", {rendered_cfg})


-- -----------------------------------------------------------------------------
-- 5. std/vstui.e - Modernes Vollbild-TUI Cockpit (100vw x 100vh) im Browser
-- Zeichenzellen-Engine mit Maus/Tastatur, DIN-5008-NumInput, Charts & Modals.
-- -----------------------------------------------------------------------------
puts(1, "--- 5. std/vstui.e (Vollbild-TUI Cockpit im Browser) ---\n")
sequence scr = tui:create(100, 24, "Euphorix TUI Demo")
scr = tui:draw_header(scr, "EUPHORIX ERP", "Vollbild-TUI", "admin@euphorix")
scr = tui:draw_numinput(scr, "f_umsatz", "Umsatz:", 14250.50, 2, "€", 4, 5, 16)
scr = tui:draw_barchart(scr, "ch_q", "Quartale", {"Q1", "Q2"}, {1200, 2800}, 4, 8, 44, 7)
scr = tui:draw_button(scr, "btn_ok", "Speichern", 4, 17, "primary", 18, 3, "[Enter]")
sequence tui_patch = tui:render_patch(scr)
printf(1, "TUI-Raster:        %d x %d Zellen\n", {scr[1], scr[2]})
printf(1, "DIN-5008 Betrag:   %s (geparst: %.2f)\n", {tui:format_num_de(14250.50, 2, "€"), tui:parse_num_de("14.250,50 €")})
printf(1, "Live-Patch Größe:  %d Bytes (inkl. native Inputs & Unicode-Chart)\n\n", {length(tui_patch)})


-- -----------------------------------------------------------------------------
-- 6. Deployment & Standalone: AOT-Bytecode (.exb) & Single-Binary (53 MB)
-- -----------------------------------------------------------------------------
puts(1, "--- 6. Deployment & Standalone-Bundling ---\n")
puts(1, "Bytecode-Kompilierung: ./euphorix --compile app.ex -o app.exb (10x schnellerer Start)\n")
puts(1, "Reine Runtime:         java -jar runtime.jar app.exb (ohne Compiler/Quellcode)\n")
puts(1, "53 MB Single-Binary:   ./tools/build_standalone.sh --app app.ex (Zero-Dependency)\n")
puts(1, "Enthält Webserver, ESP, VS-TUI & alle 22 VS-UI-Assets – ideal hinter lighttpd/Nginx.\n")
