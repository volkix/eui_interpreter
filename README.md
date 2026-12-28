# Euphorix 1.2.1 – Next-Gen VM for OpenEuphoria

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![Java 25](https://img.shields.io/badge/Java-25%20(Loom%20%7C%20FFM)-orange.svg)](https://openjdk.org/)
[![Language: OpenEuphoria](https://img.shields.io/badge/Language-OpenEuphoria%20(Procedural)-indigo.svg)](https://openeuphoria.org)
[![AI: MCP & RAG & LLM](https://img.shields.io/badge/AI-MCP%20%7C%20RAG%20%7C%20LLM-blueviolet.svg)](#-enterprise-superpowers--ai)
[![ESP: On-the-Fly Templates](https://img.shields.io/badge/NEW-Euphorix%20Server%20Pages%20(JSP%2FPHP)-ff6b00.svg)](#-neu-euphorix-server-pages-stdespe--on-the-fly-template-engine)
[![LSP: 3.17 Protocol](https://img.shields.io/badge/LSP-3.17%20(NetBeans%20%26%20VS%20Code)-success.svg)](#4-ide-integration--language-server-protocol-lsp)
[![IP Protection: Bytecode & Runtime](https://img.shields.io/badge/IP%20Protection-AOT%20Bytecode%20%26%20Runtime-red.svg)](#5-ahead-of-time-bytecode--dedicated-micro-runtime-ip-protection)
[![Platform](https://img.shields.io/badge/Platform-Linux%2064--bit%20%7C%20Windows-green.svg)]()
[![Tests](https://img.shields.io/badge/Tests-100%25%20Passing-brightgreen.svg)]()

> **About the Language:** [OpenEuphoria](https://openeuphoria.org) is an elegant, purely **procedural programming language with a remarkably simple, intuitive syntax** and powerful dynamic *sequences* as its core data structure. Without the cognitive overhead and boilerplate of complex object-oriented hierarchies, programs remain readable, predictable, and exceptionally fast to write.
>
> **About Euphorix:** **Euphorix** is an independent, clean-room high-performance Virtual Machine written in Java 25. It natively interprets the OpenEuphoria 4.x language and standard libraries, while seamlessly incorporating modern enterprise superpowers: **Autonomous AI Agents (MCP Server & Client, Universal LLM, Vector RAG)**, **LSP 3.17 Language Server**, **Commercial IP-Protection (AOT Bytecode & Stripped Runtime)**, millions of **Java 25 Loom Virtual Threads**, lock-free **Go-style CSP Channels**, an integrated **High-Density Web-UI framework (VS-UI)**, and native **SQLite 3 & PostgreSQL** database drivers.

Available as both a lightweight executable wrapper (`euphorix` / `euphorix.jar` / `euphorix-httpd` with **JDK 25 Project Leyden AOT-Cache** for ~120 ms cold start) and a **completely self-contained 42 MB headless single-binary** (`euphorix-standalone`, zero Swing/X11 dependencies) requiring no pre-installed Java or external runtime.

---

## ⚡ Enterprise Superpowers & AI

Euphorix combines the simplicity of procedural programming with modern enterprise and AI capabilities:

| Superpower | Module / Tool | Key Capabilities |
|---|---|---|
| **🔥 Euphorix Server Pages (ESP)** | `std/esp.e` | On-the-Fly Template-Engine im **ESP-/PHP-Stil** (`<% ... %>`, `<%= ... %>`, `<%- ... %>`, `<?eu ... ?>`) mit **In-Process Bytecode-Cache (~4–25 ms)**: mischt Euphorix-Code direkt mit **HTML** oder **beliebigen Textformaten**. Inkl. `esp:redirect()`, `esp:set_cookie()`, `esp:set_status()`, `esp:set_content_type()` & **Multipart-Datei-Uploads**! |
| **🌐 Hybrid HTTP/HTTPS + ESP Webserver** | `euphorix-httpd`<br>`euphorix --serve` | Eigenständiger Produktions-Webserver (Java 25 Loom, Lighttpd-Ersatz): Static Files (`ETag`/`304`, `HEAD`, `Range`/`206`, `gzip`), On-the-Fly ESP mit Bytecode-Cache & binärsicheren Downloads, **HTTPS mit Zero-Downtime Zertifikat-Hot-Reload**, **ACME HTTP-01 (`/.well-known/acme-challenge/`)**, **Multi-Domain VHosts + SNI**, **Streaming-Reverse-Proxy**, **PBKDF2 Basic Auth**, **Rate-Limiting (429)**, **CIDR-IP-Filter**, **Prometheus `/metrics` & `/healthz`**, Graceful Shutdown, verschärfter Dateischutz (`.db`/`.sqlite`/`.sql`/`.log`/`.env`) & `httpd.json`! |
| **🧩 Kaskadierender VS-UI CRUD-Generator v2** | `euphorix --crud-gen` | Generiert aus einem beliebigen verschachtelten **JSON-Schema** (z. B. `Kunden → Rechnungen → Rechnungsposten`) eine sofort lauffähige **SQLite oder PostgreSQL / Embedded PostgreSQL 19 (`--db embedded-pgsql`) + ESP + VS-UI**-Webanwendung inkl. `vsui:grid`, `vsui:numinput` (DIN 5008), `vsui:modal`-Popups, **serverseitiger Pagination/Sortierung/Suche**, **1-Klick CSV/Excel/PDF-Export**, optionaler **PBKDF2-Session-Authentifizierung (`--auth`)**, Breadcrumbs, `ON DELETE CASCADE` und JSON REST APIs! |
| **🐘 Embedded PostgreSQL 19 & PL/pgSQL** | `std/pgsql.e` | Vollwertiges eingebettetes **PostgreSQL 19** mit permanentem Data-Directory (`pg:open_embedded`, `pg:embedded_start`, `pg:pool_open`), kompletter **PL/pgSQL**-Unterstützung (Trigger, `call_proc`, `call_func`, `call_table`, `notices`) & transaktionalen Migrationen! |
| **🛡️ Exceptions, Stacktraces, Profiler & `--test`** | `try / catch / finally`<br>`--profile` · `--test` | **NEU!** Strukturierte Fehlerbehandlung (`try/catch/finally/throw`, fängt auch VM-Laufzeitfehler), **vollständige Stacktraces mit Dateiname & Quellzeile**, **VM-Profiler (`--profile`)**, **paralleler Virtual-Thread Test-Runner (`--test --junit`)**, **ESP-CSRF-Schutz (`esp:csrf_token`)** und **native RFC 6455 WebSockets (`http:ws_*`)**! |
| **⚡ Project Leyden AOT-Cache** | `make aot` | **NEU!** JDK 25 AOT-Cache (JEP 514/515) verkürzt den Kaltstart um 50–62 % (~120 ms) – auch automatisch im 42-MB-Single-Binary (`euphorix-standalone`). |
| **📧 Mail, Logging, Env & Migrationen** | `std/mail.e`, `std/log.e`<br>`std/env.e`, `std/migrate.e` | **NEU!** Reiner JDK-SMTP-Client (STARTTLS/SMTPS/Anhänge), strukturiertes Text/JSON-Logging mit Rotation, `.env`-Loader, transaktionale SQLite/PostgreSQL-Schema-Migrationen & PostgreSQL Connection-Pooling (`pg:pool_*`). |
| **Model Context Protocol (MCP)** | `std/mcp.e`<br>`tools/pg_mcp_server.ex` | Voller **MCP Server & Client** über Stdio JSON-RPC inkl. abgesichertem **PostgreSQL Text-to-SQL MCP-Server** (`tools/pg_mcp_server.ex` mit Schema-/FK-/Index-Inspektion, automatischer `synonym_regeln`/`pg_trgm`/`pgvector`-Erkennung, `READ ONLY`-Transaktion, `--demo` & `--selftest`). |
| **Universal LLM Client** | `std/llm.e` | Direkte Inferenz & Embeddings für **Ollama** (lokal), OpenAI, Anthropic & DeepSeek mit automatischem Streaming und JSON-Output. |
| **Hybrid RAG & Vector Search** | `std/rag.e` | Ultraschnelle semantische Vektorsuche kombiniert mit SQLite FTS5 Volltextsuche für Retrieval-Augmented Generation im Speicher. |
| **Language Server Protocol (LSP 3.17)** | `euphorix --lsp` | Vollwertige IDE-Unterstützung für **Apache NetBeans** & **VS Code**: Live-Syntaxdiagnostik (**inkl. `.esp`-Templates**), Autovervollständigung mit Snippets, Hover-Dokumentation, Go-to-Definition, **Find References**, **Symbol Rename**, **Workspace Symbols** und Document Outline. |
| **Quellcode-Schutz (IP-Protection)** | `euphorix --compile`<br>`euphorix-rt` | **AOT-Bytecode-Kompilierung** (`.exb`), Executable Binding (`--bind`) und dedizierte Micro-Runtime (`runtime.jar` / `euphorix-rt` ohne Compiler): Auslieferung kommerzieller Software **ohne Quellcode-Weitergabe**! |
| **High-Density Web-UI (VS-UI)** | `std/vsui.e` | Zero-Build Hypermedia Suite (22 Komponenten, echtes `vsnuminput` mit DIN-5008-Zahlenformatierung, DataGrid, Modals, Tabs, Splitters, Light/Dark-Mode, HTML-Formular- & AJAX-Support) – keine Node/npm-Buildsteps! |
| **Vollbild-TUI im Browser (VS-TUI)** | `std/vstui.e` | Vollflächige (`100vw × 100vh`) Terminal-Benutzeroberfläche im Webbrowser mit Tastatur-/Mausbedienung (ohne F-Tasten-Konflikte), DIN-5008-NumInput, scrollbarem DataGrid, Unicode-Charts, Bildern & Kalender-Modal. |
| **Embedded JSON-Datenbank** | `std/jsondb.e` | Dateibasierte NoSQL-Dokumentendatenbank (reine JSON-Engine) mit Sekundärindizes ($O(\log N)$), Bereichsabfragen und deklarativer JSON-Schema-Suche. |
| **Finanz- & Steuer-Suite** | `finanz/finanz.e`<br>`finanz/engine.e` | 8 Clean-Room Finanzmodule (EStG 2025–2027, Gehalt, Kredit, Zins, Rente, Energie) plus Web-Portal mit 47 typisierten Rechnern (`website/rechner.html` & `demo/website_server.ex`). |

---

## 🔥 NEU: Euphorix Server Pages (`std/esp.e`) – On-the-Fly Template-Engine

Schluss mit mühsamer HTML-String-Konkatenation (`s &= "..."`) im Backend! Mit **`std/esp.e`** mischst du Euphorix-Code direkt in HTML – oder in beliebige Nicht-HTML-Textformate (E-Mails, Rechnungen, Konfigurationsdateien, Markdown) – genau wie bei **JSP** oder **PHP**. Jede `.esp`-Datei wird **erst beim Aufruf on-the-fly gerendert** (Änderungen wirken sofort nach `F5`, ohne Vorab-Build und ohne Server-Neustart).

* **JSP- & PHP-Syntax:** `<% code %>` / `<?eu code ?>`, `<%= esc %>` / `<?= esc ?>` (XSS-sicher), `<%- raw %>` / `<?- raw ?>` (Rohausgabe), `<%-- Kommentar --%>`, `<%@ include "..." %>`, `<%@ layout "..." %>`.
* **Zwei nahtlose Modi:** Ultraschnelle **In-Process-Engine** (Sub-Millisekunden, `if/elsif/else`, `for`/`foreach`/`while`, DIN 5008 `eur()`/`num()`/`pct()`, eigene Backend-Funktionen per `esp:register_func()`) **und** automatischer **Voll-Euphorix-ESP-Modus** (`<%@ page include="finanz/kredit.e" %>`, `<%! function ... %>` mit In-Process-Bytecode-Cache für 100 % Euphorix direkt in der `.esp`-Datei).
* **Live-Dateiserver in 3 Zeilen:** `esp:serve_dir(srv, "/", "demo/views")` liefert ein ganzes Verzeichnis `.esp`-Dateien inkl. Query-Parameter-Parsing und Path-Traversal-Schutz direkt über `std/http.e` aus.

```html
<!-- HTML-Beispiel (demo/views/index.esp) -->
<%@ layout "layouts/base.esp" %>
<% sequence kr = calc_kredit(darlehen, monate, zins_p, 1) %>
<h1>Monatsrate: <%= eur(kr[1]) %></h1>
<% if zins_p <= 4.5 then %><span class="ok">Günstiger Zins</span><% end if %>
```

```nginx
# Nicht-HTML-Beispiel (demo/views/nginx_vhost.esp) – Rohausgabe mit <%- ... %>
upstream <%- app_name %>_backend {
<% foreach node in upstreams do %>
    server <%- node.host %>:<%- node.port %> weight=<%- default(node.weight, 1) %>;
<% end foreach %>
}
```

```bash
# Live Web-Server starten (HTML In-Process & Voll-Euphorix ESP-Modus):
./euphorix demo/esp_demo.ex

# Nicht-HTML-Templating (Rechnungs-E-Mail, Nginx-Config, Markdown-Report):
./euphorix examples/esp_non_html_demo.ex
```

---

## 📖 Documentation & Tutorials

* 📚 **[tutorial/](tutorial/README.md)** & **[website/tutorial.html](website/tutorial.html)** – **Der empfohlene Einstieg!** **19 praxisnahe Kapitel (`00`–`18`)** von den Sprachgrundlagen bis zu Embedded PostgreSQL 19, WebSockets, ESP, KI/MCP, Produktions-Suite, CRUD-Generator & Deployment – alle 76 Module 100 % lauffähig per `./euphorix tutorial/alle_beispiele_ausfuehren.ex`.
* 🧪 **[examples/](examples/README.md)** – **Kompakte Einzel-Feature-Rezepte** (`01`–`20` + Kurzbeispiele) für gezielte Aufgabenstellungen (UTF-8, JSON-Schema, XML/XPath, Cron, RAG, Embedded PG, PG-MCP-Client).
* 🚀 **[demo/](demo/README.md)** – **Vollständige, startbare Muster-Anwendungen & Showcases** zum Ausprobieren im Browser (`vsui_demo.ex`, `vstui_demo.ex`, `ui5_demo.ex`, `esp_demo.ex`, `httpd/`, `crud_schema/`, `finanz_portal.ex`).
* 🔥 **[ESP_GUIDE.md](ESP_GUIDE.md)** & **[ESP_GUIDE.pdf](website/downloads/ESP_GUIDE.pdf)** – **Ausführliches ESP-Praxishandbuch & Kochbuch**: Die zwei ESP-Modi (~33.600 req/s Java-Fast-Path vs. Voll-Euphorix-Bytecode-Cache), alle Tags & Kontext-Variablen, **12 komplette Praxis-Beispiele** (Formulare, CSRF, Cookies/Sessions, SQLite, PG 19, JSON-APIs, PDF/Excel-Downloads, Uploads, E-Mails) & 30-Routinen-API-Referenz + lauffähiges [`examples/21_esp_praxis_kochbuch.ex`](examples/21_esp_praxis_kochbuch.ex).
* 📚 **[FUNKTIONSREFERENZ.md](FUNKTIONSREFERENZ.md)** – Vollständige Funktions- & Prozedur-Referenz: erklärt **jede nutzbare Standardfunktion (81 Built-ins)** sowie **alle 987 öffentlichen Prozeduren und Funktionen** aus allen **76 `eu_include/`-Modulen** (= **1.068 Einträge**) mit Praxisbeispiel.
* 🇩🇪 **[HANDBUCH.md](HANDBUCH.md)** & **[HANDBUCH.pdf](website/downloads/HANDBUCH.pdf)** – Vollständiges deutschsprachiges Handbuch (**23 Kapitel**: Sprache, ESP Server Pages, Hybrid HTTP/HTTPS-Server, VS-UI CRUD-Generator, Embedded PostgreSQL 19, JSON-DB, VS-TUI, Finanzsuite, KI/MCP/PG-MCP, CLI & Architektur).
* 🇬🇧 **[MANUAL.md](MANUAL.md)** & **[MANUAL.pdf](website/downloads/MANUAL.pdf)** – Comprehensive English User & Developer Manual (**23 chapters**, covering ESP, Hybrid HTTP/HTTPS Server, CRUD Generator v2, Embedded PostgreSQL 19, JSON-DB, VS-TUI, Finance Suite, AI/MCP, CLI & architecture).
* 🌐 **[website/](website/)** – Statische, produktionsfertige Präsentations- und Dokumentations-Webseite für Webserver (z. B. **lighttpd**), inklusive konfigurierbarem Impressum & DSGVO-Datenschutz (`make website`).

---

## 🚀 Key Highlights & Architecture

* **Procedural Programming & Clear Syntax**:
  * Purely procedural language specification based on [openeuphoria.org](https://openeuphoria.org).
  * First-class, dynamically sized, 1-based **Sequences** (`s[2..$-1]`) replace convoluted object boilerplate.
* **Clean-Room Register-Based VM**:
  * 65,536 virtual registers with Copy-on-Write (CoW) memory semantics.
  * Tagged values with 48-bit fast integers and 64-bit IEEE-754 floating point numbers.
* **High-Density Web-UI Framework (`std/vsui.e`) — The Fusion of HTMX & Vaadin**:
  * **Zero-Build, Pure Hypermedia (HTMX-Style)**: No React, Vue, Node.js, npm, Webpack, or external CDNs required. 100% self-contained local assets (`./html/`). The browser stays fast and lightweight.
  * **Backend-Centric Component Model (Vaadin-Style)**: Write your entire UI in clean, procedural OpenEuphoria. Event handlers (`routine_id`) run directly on the server next to your databases (SQLite, PostgreSQL, EDS) without writing manual REST endpoints, DTOs, or fetch glue code.
  * **Full 22-Component Enterprise Suite**: DataGrid with sticky headers, live fulltext filter, and automatic mobile card view (`vsgrid`), hierarchical Treeviews (`vstreeview`), Modals, Tabs, Splitters, Collapsibles, Floating Tooltips, and Right-Click Context Menus.
  * **Commercial Accounting Precision**: Localized number inputs (`vsnuminput.js` / `vsnumber.js`) with configurable decimal places (`nk`), German thousand separators (`50.000,00 €`), right-aligned monospace styling, and automatic blur-formatting.
  * **Pixel-Exact Absolute Layouts & Centering**: Built-in coordinate positioning (`setXYWH`, `opt_xywh(x, y, w, h)`) and automatic window/parent centering (`centerWinX`, `centerWinY` via `ldom.js`).
  * **Reactive Partial DOM Patches**: Smooth, flicker-free updates (`vsui:updates()`) pushing targeted changes (`patch`, `setValue`, `setXYWH`, `toast`) without full page reloads.
  * Enterprise alternative: SAP UI5 Web Components 2.29 (`std/ui5.e`).
* **Java 25 Loom Concurrency**:
  * **Virtual Threads**: Non-blocking concurrency across CPU cores via Java 25 (`thread:spawn`, `thread:async`, `thread:await`).
  * **Go-Style CSP Channels**: Thread-safe, lock-free message passing queues between parallel threads (`std/channel.e`).
* **Enterprise Database Engines**:
  * **SQLite 3.47**: Statically linked via JDBC (`std/sqlite.e`) with in-memory (`:memory:`) support, parameterized queries, and transactions.
  * **PostgreSQL 42.7**: High-performance enterprise database driver (`std/pgsql.e`).
  * **JSON-DB (SQLite-backed Document Store)**: ACID-compliant NoSQL JSON document database (`std/jsondb.e`) with WAL mode, `json_extract()` B-tree secondary indexes, and JSON Schema Draft 2020-12 enforcement.
* **Structured Data & Protocols**:
  * **UTF-8 Engine**: Native multibyte Unicode string casing, slicing, and codepoint analysis (`std/utf8.e`).
  * **JSON & JSONPath**: Fast JSON decoding, RFC 9535 JSONPath querying, and JSON Schema Draft 2020-12 validation (`std/json.e`, `std/json_schema.e`).
  * **XML**: DOM parser, W3C XPath 1.0 evaluations, and XSD schema validation (`std/xml.e`).
  * **HTTP Client & Microservice Server**: Built-in REST client and microservice HTTP server (`std/http.e`, `std/socket.e`, `std/net/url.e`).
* **Java Interoperability & Modular Architecture**:
  * Hardened JDK 25 interop (`std/java.e` with reflection caching, `java:free`, `java:last_error`, recursive `Sequence <-> List/Array/Map`).
  * Modular `eu.machine.*` VM architecture (`MachineModule` O(1) dispatch + `ServiceLoader` plugin extensibility).
  * 100 % headless runtime (no `java.desktop`/Swing/X11 overhead) – ideal for Linux servers, containers, and single-binary web deployments.

---

## 📦 Quick Start

### 1. Interactive REPL
```bash
# Launch interactive REPL
./euphorix
```

### 2. Run Scripts
```bash
# Linux (with Java 25 installed)
./euphorix my_script.ex
# or short:
./eux my_script.ex

# Linux (Standalone single-binary, zero dependencies)
./euphorix-standalone my_script.ex

# Windows
euphorix.cmd my_script.ex
```

### 3. Ahead-of-Time Bytecode, Project Leyden AOT-Cache & Standalone Webserver
```bash
# A. Ahead-of-Time compile to bytecode (.exb)
./euphorix --compile my_script.ex -o my_script.exb

# B. Execute with minimized runtime (NO compiler, NO source code; uses runtime.aot automatically)
./euphorix-rt my_script.exb

# C. Start standalone Hybrid HTTP/HTTPS + ESP Webserver (lighttpd-grade features via httpd.json)
./euphorix-httpd demo/httpd/httpd.json
# Generate PBKDF2 password hash for Basic Auth in httpd.json:
./euphorix-httpd --hash-password "geheim"

# D. Generate a full cascading CRUD web app from a JSON Schema (SQLite or Embedded PostgreSQL 19, optional --auth)
./euphorix --crud-gen demo/crud_schema/kunden_rechnungen.schema.json -o ./meine_crud_app
./euphorix --crud-gen demo/crud_schema/kunden_rechnungen.schema.json -o ./meine_pg_app --db embedded-pgsql --auth

# E. Profile performance hotspots or run tests in parallel with JUnit XML output
./euphorix --profile examples/sieve.ex
./euphorix --test tests/t_try_catch.e tests/t_websocket.e tests/t_pgsql_embedded.e --junit report.xml

# F. Self-contained ~42 MB headless single-binary (bundles mini-JRE, AOT training & web assets)
./tools/build_standalone.sh --app my_script.ex -o my_script-standalone
```

### 4. Run the Complete Tutorial Suite (19 Chapters: `00`–`18`)
```bash
./euphorix tutorial/alle_beispiele_ausfuehren.ex
```

### 5. Run the High-Density Web-UI Demo
```bash
./euphorix demo/vsui_demo.ex
# Open in browser: http://localhost:8089/
```

### 6. Build the Documentation Website & PDFs
```bash
make website
# Generates website/ ready to be copied to lighttpd:
# scp -r website/* user@server:/var/www/html/
```

### 7. IDE Support: Apache NetBeans & VS Code (Language Server Protocol)
```bash
# Configure Apache NetBeans with one command:
./tools/setup_netbeans_lsp.sh

# Or start the LSP server manually over stdio:
./euphorix --lsp
```

---

## 💡 Code Examples

### 1. High-Density Web-UI with Reactive Patches (`std/vsui.e`)
```euphoria
include std/vsui.e as vsui

integer app = vsui:app("ERP Cockpit", 8089)

function on_speichern(sequence ctx)
    sequence kdnr   = vsui:val(ctx, "txt_kdnr")
    sequence firma  = vsui:val(ctx, "txt_firma")
    atom umsatz     = vsui:val_num(ctx, "num_umsatz") -- Auto-parsed from German format "50.000,00"

    -- Reactive patch (Vaadin/HTMX style): updates UI without full page reload
    return vsui:updates({
        vsui:grid_set_data("grid_kunden", {{kdnr, firma, vsui:format_num_de(umsatz, 2) & " €", "Aktiv"}}),
        vsui:clear_form("form_kunden"),
        vsui:toast_show("Kunde erfolgreich angelegt!", vsui:TOAST_SUCCESS)
    })
end function

vsui:on_click(app, "btn_save", routine_id("on_speichern"))
vsui:run(app)
```

### 2. Concurrency: Loom Virtual Threads & CSP Channels
```euphoria
include std/thread.e as thread
include std/channel.e as chan

integer postfach = chan:new(10)

procedure worker(integer id)
    for i = 1 to 5 do
        chan:send(postfach, sprintf("Auftrag #%d von Worker %d", {i, id}))
    end for
end procedure

-- Spawn 50 lightweight virtual threads
for w = 1 to 50 do
    thread:spawn(routine_id("worker"), {w})
end for

-- Read messages from channel
for m = 1 to 250 do
    printf(1, "Empfangen: %s\n", {chan:read(postfach)})
end for
chan:close(postfach)
```

### 3. SQLite Database & RFC 9535 JSONPath
```euphoria
include std/sqlite.e as sqlite
include std/json.e as json

integer db = sqlite:open(":memory:")
sqlite:exec(db, "CREATE TABLE artikel (sku TEXT, titel TEXT, preis REAL, lager INT);")
sqlite:exec(db, "INSERT INTO artikel VALUES (?, ?, ?, ?);", {"SSD-2TB", "NVMe SSD", 129.90, 15})
sqlite:exec(db, "INSERT INTO artikel VALUES (?, ?, ?, ?);", {"RAM-32G", "DDR5 RAM", 89.50, 0})

sequence rows = sqlite:query_assoc(db, "SELECT * FROM artikel;")
object doc = json:decode(json:encode(rows))

-- JSONPath query: select titles of items in stock
sequence auf_lager = json:jsonpath(doc, "$[?(@.lager > 0)].titel")
printf(1, "Auf Lager: %s\n", {auf_lager[1]})
sqlite:close(db)
```

---

## 🛠️ Build & Verification

```bash
# 1. Build Fat-JAR (euphorix.jar), AOT caches (euphorix.aot / runtime.aot) and launchers
make java

# 2. Build completely self-contained headless single-binary with minimal JRE (42 MB)
make standalone

# 3. Run the complete automated test suite (100% passing)
make test

# 4. Generate documentation website, interactive tutorial & publication PDFs
make website
```

---

## 📁 Repository Structure

```
├── ESP_GUIDE.md                 # Ausführliches ESP-Praxishandbuch & Kochbuch (12 Beispiele, 30 Routinen)
├── FUNKTIONSREFERENZ.md         # Vollständige Funktions- & Prozedur-Referenz (76 Module, 1.068 Einträge)
├── HANDBUCH.md                  # Vollständiges deutsches Handbuch (23 Kapitel)
├── MANUAL.md                    # Comprehensive English Developer Manual (23 chapters)
├── README.md                    # Project overview & architectural guide
├── Makefile                     # Build, test, standalone & website automation
├── pom.xml                      # Maven build descriptor (Java 25, SQLite, PostgreSQL, Jackson)
├── euphorix (eui-java, eux)     # Linux executable launcher & aliases (with JDK 25 AOT-Cache)
├── euphorix-httpd               # Standalone Hybrid HTTP/HTTPS + ESP Webserver launcher
├── euphorix.cmd / .bat          # Windows batch launchers
├── euphorix.jar (eui.jar)       # Executable Fat-JAR (18 MB)
├── euphorix-standalone          # Self-extracting headless single-binary with minimal JRE (42 MB)
│
├── html/                        # Integrated static UI assets (CSS, JS, icons & 47 Clean-Room calculators)
├── eu_include/                  # Standard library include files (76 modules)
│   ├── std/
│   │   ├── esp.e                # Euphorix Server Pages (On-the-Fly JSP/PHP, Cookies, Redirects, Uploads)
│   │   ├── mail.e               # Pure-JDK SMTP/STARTTLS/SMTPS Mail Client with Attachments
│   │   ├── log.e / env.e        # Structured Text/JSON Logger (Rotation) & .env Config Loader
│   │   ├── migrate.e            # Transactional SQLite & PostgreSQL Schema Migrations
│   │   ├── vsui.e               # High-Density Web-UI framework (VS-UI)
│   │   ├── vstui.e              # Fullscreen Browser-TUI framework (100vw × 100vh)
│   │   ├── ui5.e                # SAP UI5 Web Components 2.29
│   │   ├── jsondb.e             # Embedded JSON Document Database with Indexing & Schema
│   │   ├── mcp.e / rag.e / llm.e# Autonomous AI Agents, MCP, Hybrid RAG & LLM Client
│   │   ├── thread.e             # Java 25 Loom Virtual Threads & Async/Await
│   │   ├── channel.e            # Communicating Sequential Processes (CSP Channels)
│   │   ├── sqlite.e             # Embedded SQLite 3 database engine
│   │   ├── pgsql.e              # Native PostgreSQL driver (incl. Connection Pooling)
│   │   ├── json.e / json_schema.e # JSON & RFC 9535 JSONPath, Draft 2020-12 Validator
│   │   ├── xml.e                # XML DOM, W3C XPath 1.0 & XSD Validator
│   │   ├── http.e / socket.e    # HTTP/HTTPS Client & Microservice Server (Fullchain TLS)
│   │   ├── sequence.e / map.e   # Sequences, Collections, Hash-Maps & Stacks
│   │   ├── text.e / regex.e     # String formatting & PCRE regular expressions
│   │   ├── datetime.e           # Date, time & calendar calculations
│   │   ├── java.e               # JDK 25 Reflection & Interop
│   │   └── ...                  # All 67 std/* include files
│   ├── finanz/                  # German Finance & Tax Suite (8 modules)
│   └── euphoria/                # Runtime version & platform metadata (info.e)
│
├── tutorial/                    # 19 runnable tutorial chapters (00–18, all 76 modules) + README.md
│   ├── 00_einstieg_sprache.ex   # Grundtypen, Slicing ($), CoW, Vektor-Arithmetik, switch, try/catch
│   ├── 01_datenstrukturen.ex    # Sequenzen, Slicing, Maps, Stacks, Sort, Search, Serialize
│   ├── 02_text_und_regex.ex     # Strings, Formatierung, Regex, UTF-8, Wildcards, Pretty
│   ├── 03_dateisystem_und_io.ex # Datei-IO, Filesystem-Checks, Pipes
│   ├── 04_mathematik_und_statistik.ex # Mathe, Potenzen, Statistik, Primzahlen, Scinot
│   ├── 05_datum_und_uhrzeit.ex  # Timestamps, ISO-Formatierung, Fristen, Differenzen
│   ├── 06_json_und_xml.ex       # JSON, JSONPath, Schema-Validierung, XML/XPath
│   ├── 07_datenbanken.ex        # SQLite, Embedded PostgreSQL 19 + PL/pgSQL & JSON-DB
│   ├── 08_netzwerk_und_web.ex   # URLs, HTTP-REST, WebSockets (RFC 6455), Sockets, Auth/JWT & SSE
│   ├── 09_nebenlaeufigkeit.ex   # Loom Virtual Threads, CSP Channels, Tasks & Cron-Scheduler
│   ├── 10_web_und_gui.ex        # ESP Server Pages (inkl. CSRF), VS-UI, VS-TUI & SAP UI5
│   ├── 11_system_und_cli.ex     # OS-Umgebung, ANSI-Konsole, CLI-Parser, Info & Error
│   ├── 12_interop_und_testing.ex# Java JDK 25, Crypto, Machine, Unittest, Exceptions & --profile/--test
│   ├── 13_office_und_reporting.ex # CSV, native Excel (.xlsx) & PDF 1.4 Geschäftsberichte
│   ├── 14_ki_mcp_rag_llm.ex     # MCP Server, PostgreSQL Text-to-SQL MCP, Hybrid-RAG & LLM-Client
│   ├── 15_finanzsuite.ex        # 47 deutsche Clean-Room Finanz- & Steuerrechner (finanz/*)
│   ├── 16_produktion_und_betrieb.ex # std/env.e, std/log.e, std/migrate.e & std/mail.e
│   ├── 17_webserver_und_crud_generator.ex # euphorix-httpd / --serve & CRUD-Generator v2 (--crud-gen)
│   ├── 18_deployment_cli_und_ide.ex # --compile, --bind, euphorix-rt, Standalone & LSP 3.17
│   └── alle_beispiele_ausfuehren.ex # Master test runner executing all 19 chapters
│
├── website/                     # Production-ready static website (lighttpd ready)
│   ├── index.html               # VS IT-Solutions portal homepage (Framework & 47 calculators)
│   ├── framework.html           # Euphorix Framework showcase, ESP code tabs & downloads
│   ├── rechner.html             # Interactive portal of 47 Clean-Room German finance & tax calculators
│   ├── tutorial.html            # Interactive library cookbook (19 chapters 00–18, 1:1 synced)
│   ├── referenz.html            # Complete interactive API reference (76 modules, 1,068 routines)
│   ├── impressum.html           # Centralized legal notice & GDPR privacy policy
│   ├── css/style.css            # Responsive, modern flat stylesheet
│   ├── js/main.js               # Search filter, code copy & tab controller
│   ├── downloads/               # Self-contained binaries, JAR, PDFs, manuals & tutorial code
│   └── lighttpd_sample.conf     # Server configuration template for lighttpd
│
├── website_config.json          # Central configuration for site metadata, downloads & legal info
├── tools/                       # Build tools, generators & PostgreSQL MCP server
│   ├── pg_mcp_server.ex         # Read-Only PostgreSQL Text-to-SQL MCP Server (--demo / --selftest)
│   ├── build_website.ex         # Native Euphoria website builder (`make website`)
│   ├── generate_tutorial.py     # Tutorial HTML generator (19 chapters 00–18)
│   ├── generate_referenz.py     # Auto-generator for FUNKTIONSREFERENZ.md (76 modules)
│   ├── generate_referenz_web_pdf.py # Generator for website/referenz.html & FUNKTIONSREFERENZ.pdf
│   ├── generate_pdf.py          # Headless Chrome PDF manual generator (HANDBUCH/MANUAL.pdf)
│   └── build_standalone.sh      # Minimal JRE bundler via jlink
│
├── java/src/main/java/eu/       # Java 25 Register VM implementation
├── demo/                        # Complete runnable showcase apps & web servers (+ demo/README.md)
├── examples/                    # Focused single-feature recipes 01–20 (+ examples/README.md)
└── tests/                       # Automated regression & unit test suite + tests/fixtures/ (100% passing)
```

---

## ⚖️ License

This project is licensed under the **GNU General Public License v3.0 (GPLv3)**.  
See the [LICENSE](LICENSE) file for the full license text.
