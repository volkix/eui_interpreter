# Euphorix – Startbare Muster-Anwendungen & Showcases (`demo/`)

In diesem Ordner liegen **vollständige, interaktive Beispiel-Anwendungen und Webserver-Projekte** zum direkten Ausprobieren im Browser.

> **Abgrenzung zu den Nachbarordnern:**
> * **Lernen von 0 auf 100:** [**`tutorial/`**](../tutorial/README.md) (19 nicht-blockierende Kapitel `00`–`18`).
> * **Kompakte Einzel-Feature-Rezepte:** [**`examples/`**](../examples/README.md).

---

## Verfügbare Showcases

| Demo | Beschreibung | Startbefehl & URL |
|---|---|---|
| **Reactive ESP + VS-UI Master-Detail ERP** ([`vsui_esp/`](vsui_esp/)) | **NEU (Muster 2):** Kaskadierendes 3-stufiges ERP (`/` Kunden → `/rechnungen` → `/posten` mit Breadcrumbs & `lib/erp_db.e`) **plus** 1-Seiten-Vergleich (`/cockpit`) – jede Seite voll reaktiv via VS-UI-Patches ohne Reload | `./euphorix-httpd demo/vsui_esp/httpd.json`<br>→ `http://localhost:8093/` (`/cockpit`) |
| **VS-UI ERP-Cockpit** ([`vsui_demo.ex`](vsui_demo.ex)) | High-Density Web-UI mit allen 22 Komponenten (DataGrid, DIN-5008-NumInput, Modals, Tabs, Dark-Mode, Partial-Patches) | `./euphorix demo/vsui_demo.ex`<br>→ `http://localhost:8089/` |
| **VS-TUI Vollbild-Browser-TUI** ([`vstui_demo.ex`](vstui_demo.ex)) | 100vw × 100vh Terminal-Cockpit im Browser mit Tastatur-/Maussteuerung, DataGrid, Charts & Kalender-Modal | `./euphorix demo/vstui_demo.ex`<br>→ `http://localhost:8092/` |
| **SAP UI5 Fiori Demo** ([`ui5_demo.ex`](ui5_demo.ex)) | Enterprise-Oberfläche mit SAP UI5 Web Components 2.29 | `./euphorix demo/ui5_demo.ex`<br>→ `http://localhost:8090/` |
| **ESP Server Pages Live-Demo** ([`esp_demo.ex`](esp_demo.ex) + [`views/`](views/)) | On-the-Fly `.esp`-Templates (In-Process & Voll-Euphorix-JSP-Modus) mit Hot-Reload, Master-Layout & Kreditrechner | `./euphorix demo/esp_demo.ex`<br>→ `http://localhost:8091/` |
| **Hybrid-Webserver (`euphorix-httpd`)** ([`httpd/`](httpd/)) | Komplettes Multi-Page-Webprojekt mit `httpd.json`, ESP-Seiten, Navigation & Static Files | `./euphorix-httpd demo/httpd/httpd.json`<br>→ `http://localhost:8088/` |
| **CRUD-Generator v2 Schema** ([`crud_schema/`](crud_schema/)) | Verschachteltes ERP-Schema (`Kunden → Rechnungen → Rechnungsposten`) für `euphorix --crud-gen` | `./euphorix --crud-gen demo/crud_schema/kunden_rechnungen.schema.json -o demo/crud_app --auth`<br>`./euphorix-httpd demo/crud_app/httpd.json` |
| **Deutsches Finanz-Portal** ([`finanz_portal.ex`](finanz_portal.ex)) | Eigenständige Web-App für die 47 Clean-Room Finanz- & Steuerrechner | `./euphorix demo/finanz_portal.ex` |
| **Website-API-Backend** ([`website_server.ex`](website_server.ex)) | JSON-API-Server hinter `website/rechner.html` (47 Finanzrechner) | `./euphorix demo/website_server.ex` |
