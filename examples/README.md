# Euphorix – Einzel-Feature-Beispiele (`examples/`)

In diesem Ordner findest du **kompakte, eigenständige Praxisbeispiele** für jeweils ein konkretes Feature oder Protokoll (*„Wie nutze ich genau Feature X?“*).

> **Abgrenzung zu den Nachbarordnern:**
> * Du willst Euphorix **systematisch von Grund auf lernen**? Starte in [**`tutorial/`**](../tutorial/README.md) (19 aufeinander aufbauende Kapitel `00`–`18`).
> * Du suchst **fertige, startbare Browser-Anwendungen & Webserver-Showcases**? Schau in [**`demo/`**](../demo/README.md).

---

## Nummerierte Feature-Rezepte (`01` bis `20`)

| Datei | Fokus / Demonstriertes Feature | Aufruf |
|---|---|---|
| [`01_utf8_textverarbeitung.ex`](01_utf8_textverarbeitung.ex) | UTF-8 Strings, Codepoints, Groß-/Kleinschreibung | `./euphorix examples/01_utf8_textverarbeitung.ex` |
| [`02_json_und_schema.ex`](02_json_und_schema.ex) | JSON, RFC 9535 JSONPath & JSON Schema Draft 2020-12 | `./euphorix examples/02_json_und_schema.ex` |
| [`03_xml_xpath_xsd.ex`](03_xml_xpath_xsd.ex) | XML DOM, W3C XPath 1.0 & XSD-Validierung | `./euphorix examples/03_xml_xpath_xsd.ex` |
| [`04_sqlite_datenbank.ex`](04_sqlite_datenbank.ex) | SQLite 3 Prepared Statements & Transaktionen | `./euphorix examples/04_sqlite_datenbank.ex` |
| [`05_rest_api_microservice.ex`](05_rest_api_microservice.ex) | JSON REST-API-Microservice mit `std/http.e` | `./euphorix examples/05_rest_api_microservice.ex` |
| [`06_postgresql_datenbank.ex`](06_postgresql_datenbank.ex) | PostgreSQL-Client-Anbindung & Queries | `./euphorix examples/06_postgresql_datenbank.ex` |
| [`07_sapui5_webcomponents_demo.ex`](07_sapui5_webcomponents_demo.ex) | SAP UI5 Web Components 2.29 Headless-Rendering | `./euphorix examples/07_sapui5_webcomponents_demo.ex` |
| [`08_vsui_cockpit_demo.ex`](08_vsui_cockpit_demo.ex) | VS-UI Cockpit-Automatisierung & Partial-Patches | `./euphorix examples/08_vsui_cockpit_demo.ex` |
| [`09_excel_und_csv_demo.ex`](09_excel_und_csv_demo.ex) | Excel (`.xlsx`) & RFC 4180 CSV Import/Export | `./euphorix examples/09_excel_und_csv_demo.ex` |
| [`10_auth_jwt_und_session_demo.ex`](10_auth_jwt_und_session_demo.ex) | PBKDF2-Passwort-Hashing, JWT (HS256) & Sessions | `./euphorix examples/10_auth_jwt_und_session_demo.ex` |
| [`11_vsui_charts_und_upload_demo.ex`](11_vsui_charts_und_upload_demo.ex) | VS-UI Diagramme & Multipart-Datei-Upload | `./euphorix examples/11_vsui_charts_und_upload_demo.ex` |
| [`12_mcp_server_demo.ex`](12_mcp_server_demo.ex) | Eigener MCP-Server (Stdio & HTTP/SSE) | `./euphorix examples/12_mcp_server_demo.ex --stdio` |
| [`13_mcp_client_demo.ex`](13_mcp_client_demo.ex) | MCP-Client über bidirektionale Stdio-Pipes | `./euphorix examples/13_mcp_client_demo.ex` |
| [`14_rag_llm_demo.ex`](14_rag_llm_demo.ex) | Hybride RAG-Pipeline (FTS5 + Vektoren, Offline/`--ollama`/`--openai`) | `./euphorix examples/14_rag_llm_demo.ex` |
| [`15_autonomous_agent_mcp_rag_demo.ex`](15_autonomous_agent_mcp_rag_demo.ex) | Autonomer KI-Agent (MCP + RAG + LLM) | `./euphorix examples/15_autonomous_agent_mcp_rag_demo.ex` |
| [`16_jsondb_schema_indexing_demo.ex`](16_jsondb_schema_indexing_demo.ex) | `std/jsondb.e` Indizes & JSON-Schema-Validierung | `./euphorix examples/16_jsondb_schema_indexing_demo.ex` |
| [`17_jsondb_relational_demo.ex`](17_jsondb_relational_demo.ex) | Relationales ERP-/Shop-Modell auf `std/jsondb.e` | `./euphorix examples/17_jsondb_relational_demo.ex` |
| [`18_embedded_postgresql_plpgsql.ex`](18_embedded_postgresql_plpgsql.ex) | Embedded PostgreSQL 19 mit Data-Dir, PL/pgSQL & Triggern | `./euphorix examples/18_embedded_postgresql_plpgsql.ex` |
| [`19_pg_mcp_client_demo.ex`](19_pg_mcp_client_demo.ex) | 7-Schritte-Walkthrough für den PostgreSQL Text-to-SQL MCP-Server | `./euphorix examples/19_pg_mcp_client_demo.ex` |
| [`20_cron_scheduler_demo.ex`](20_cron_scheduler_demo.ex) | Zeitgesteuerter Cron-Scheduler (`std/cron.e`) | `./euphorix examples/20_cron_scheduler_demo.ex` |
| [`21_esp_praxis_kochbuch.ex`](21_esp_praxis_kochbuch.ex) | **ESP-Praxis-Kochbuch** (Begleitcode zu [`ESP_GUIDE.md`](../ESP_GUIDE.md): Fast-Path, CSRF, `register_func`, Layouts, Voll-ESP+SQLite/JSON, Mails) | `./euphorix examples/21_esp_praxis_kochbuch.ex` |

---

## Kompakte Kurzbeispiele

| Datei | Beschreibung |
|---|---|
| [`hello.ex`](hello.ex) | 30-Sekunden-Überblick: Sequenz-Arithmetik, CoW & Slicing |
| [`sieve.ex`](sieve.ex) | Klassisches Sieb des Eratosthenes (CoW-Mutation) |
| [`oe4_features.ex`](oe4_features.ex) | OpenEuphoria 4.x Syntax (`include`, `ifdef`, `switch`, Namespaces) |
| [`http_demo.ex`](http_demo.ex) | Minimaler HTTP-Client & -Server |
| [`data_sqlite_demo.ex`](data_sqlite_demo.ex) | Kompakte Kombination aus JSON, XML, UTF-8 & SQLite |
| [`esp_non_html_demo.ex`](esp_non_html_demo.ex) | `std/esp.e` für Nicht-HTML-Formate (Rechnungs-Mail, Nginx-Config, Markdown) |
| [`finanzrechner.ex`](finanzrechner.ex) | Konsolen-Demo der deutschen Finanz- & Steuerrechner (`finanz/*`) |
