# Euphorix 1.2.1 (Java 25 VM für OpenEuphoria-Syntax) – Entwicklerhandbuch & API-Referenz

> 🇬🇧 **English version available:** [MANUAL.md](file:///home/volkix/prj/intpret/MANUAL.md) | 📚 **Funktionsreferenz:** [FUNKTIONSREFERENZ.md](file:///home/volkix/prj/intpret/FUNKTIONSREFERENZ.md) | 📄 **Übersicht:** [README.md](file:///home/volkix/prj/intpret/README.md) | ⚖️ **Lizenz:** [GNU GPLv3](file:///home/volkix/prj/intpret/LICENSE)

> [!IMPORTANT]
> **✨ Neu in Euphorix 1.2.1 (VM-Performance, PostgreSQL-MCP & CLI-Referenz):**
> * **20–30× schnellere VM & Compiler (`sieve8k`: ~80–93 s → ~3–4 s):** Behebung des Copy-on-Write-RefCount-Lecks in Temp-Registern (`OP_BUILTIN`/`OP_CALL`), HotSpot C2-JIT für alle Builtins (`execBuiltin`-Split + `Find`-Fast-Path), wirksames `without type_check`, Konstanten-Inlining & flaches `Sequence`-Klonen.
> * **PostgreSQL Text-to-SQL MCP-Server (`tools/pg_mcp_server.ex`):** Abgesicherter Read-Only MCP-Server mit Live-Schema-, Foreign-Key- & Index-Inspektion, automatischer `synonym_regeln`/`pg_trgm`/`pgvector`-Erkennung, `READ ONLY`-Transaktion, `--demo` (Embedded PG 19) & `--selftest`.
> * **Vollständige CLI-Referenz (Kapitel 23):** Alle Kommandozeilen-Optionen, `--help`-Ergänzungen, Umgebungsvariablen sowie klare Abgrenzung `--compile` vs. `--bind` vs. `tools/build_standalone.sh --app`.
>
> **Highlights der 1.2-Reihe:**
> * **Strukturierte Fehlerbehandlung & Stacktraces:** `try / catch / finally / throw` (fängt explizite Ausnahmen und VM-Laufzeitfehler ab) sowie vollständige **Call-Stack-Traces** mit Dateiname, Zeilennummer und Quellzeile.
> * **VM-Profiler & Paralleler Test-Runner:** `--profile` / `profile(1)` für Routine-Hotspot-Analysen, `trace(1)` sowie `--test [--jobs N] [--junit report.xml]` mit Java-25-Virtual-Threads.
> * **Embedded PostgreSQL 19 & PL/pgSQL-Helfer:** Vollwertiges eingebettetes PostgreSQL 19 mit permanentem Data-Directory (`pg:open_embedded`, `pg:call_proc`, `pg:call_func`, `pg:call_table`, `pg:notices`).
> * **Native RFC 6455 WebSockets & ESP CSRF-Schutz:** Vollduplex-WebSockets (`http:ws_accept`, `http:ws_connect`, `http:ws_send`, `http:ws_recv`) und HMAC-signierte CSRF-Tokens (`esp:csrf_token`, `esp:verify_csrf`).
> * **`euphorix-httpd` Hardening & Observability:** ACME HTTP-01 (`/.well-known/acme-challenge/`), `/healthz`, Prometheus `/metrics`, Graceful Shutdown und Dateischutz für `.db`/`.sqlite`/`.sql`/`.log`/`.env`.
> * **CRUD-Generator v2 & LSP 3.17 v1.2:** `--db pgsql|embedded-pgsql`, `--auth` (PBKDF2 + JWT-Sessions), serverseitige Pagination/Sortierung/Suche, 1-Klick CSV/XLSX/PDF-Export sowie LSP Find-References, Rename, Workspace-Symbols und `.esp`-Diagnostik.

> [!NOTE]
> **Hinweis zur OpenEuphoria-Syntax:** **Euphorix** ist eine eigenständige, von Grund auf neu entwickelte Hochleistungs-VM in Java 25 (100 % Headless ohne Swing-/X11-Ballast). Sie interpretiert die etablierte, intuitive **OpenEuphoria 4.x-Syntax** und Standardbibliothek in Reinform, erweitert diese jedoch um modernste Java-25-Fähigkeiten (Project Leyden AOT-Cache, Virtual Threads, Go-Style Channels, Async/Await Futures, **`try/catch/finally` & Stacktraces**, **eigenständigen Hybrid HTTP/HTTPS-Webserver `euphorix-httpd`**, **Euphorix Server Pages `std/esp.e`**, **kaskadierenden JSON-Schema CRUD-Generator v2**, **Embedded PostgreSQL 19**, **RFC 6455 WebSockets**, High-Density Web-UI `std/vsui.e`, Browser-TUI `std/vstui.e`, JSON-Dokumentendatenbank `std/jsondb.e`, SMTP-Mail, Logging, Migrationen, JDBC für SQLite & PostgreSQL, UTF-8 und JSON/XML).

Dieses Handbuch ist die vollständige Dokumentation und Referenz für **Euphorix** (`./euphorix`, `./euphorix-httpd`, `./euphorix-standalone` und `euphorix.jar`). Kompatibilitäts-Aliase wie `./eui-java` und `./eui-standalone` bleiben vollumfänglich erhalten.

Die Laufzeitumgebung kombiniert die schlanke, intuitive Syntax von OpenEuphoria mit den modernsten Fähigkeiten der Java-Plattform (OpenJDK 25):
* **Virtuelle Threads (Project Loom)** & **Project Leyden AOT-Cache (~120 ms Kaltstart)** für hochskalierbare Server, asynchrone Pipelines und Subprozesse – komplett **ohne fehleranfälliges POSIX `fork()`**.
* **Eigenständiger Hybrid HTTP/HTTPS + ESP Webserver (`euphorix-httpd` / `httpd.json`)**: Statische Dateien (`ETag`/`304`, `Range`/`206`, `gzip`), On-the-Fly ESP, HTTPS mit Zero-Downtime-Zertifikat-Hot-Reload, Multi-Domain VHosts/SNI, Streaming-Reverse-Proxy, PBKDF2 Basic Auth, Rate-Limiting (429) und CIDR-IP-Filter.
* **Kaskadierender JSON-Schema CRUD-Generator (`euphorix --crud-gen`)**: Erzeugt aus einem verschachtelten JSON-Schema (z. B. `Kunden → Rechnungen → Rechnungsposten`) eine sofort startbare SQLite+ESP-Webanwendung inkl. Detail-Formularen und Direkteinstieg für jedes Subschema.
* **Nahtlose Java-Interoperabilität (`std/java.e`)**: Laden externer JAR-Dateien zur Laufzeit, Instanziierung von Java-Klassen, Aufruf statischer und dynamischer Methoden, Feldzugriffe sowie dynamische Proxy-Listener für Callbacks.
* **Vollständige UTF-8-Unterstützung**: Konsistente Verarbeitung deutscher Umlaute (`ä`, `ö`, `ü`, `ß`) und weltweiter Unicode-Zeichen durchgehend in Lexer, Compiler, Bytecode-VM, Web-UIs und I/O.
* **Integrierte Enterprise-Module (76 Module)**: JSON & RFC 9535 JSONPath, JSON-Schema (Draft 2020-12), XML DOM mit W3C XPath 1.0 & XSD, SQLite 3 & PostgreSQL (JDBC + Connection-Pool), Schema-Migrationen (`std/migrate.e`), SMTP-Mail (`std/mail.e`), Logging (`std/log.e`), `.env`-Loader (`std/env.e`), HTTP/HTTPS Client & Server sowie Dual-Stack IPv4/IPv6 Sockets.

---

## Inhaltsverzeichnis

1. [Architektur, Installation, Build & Betrieb (Java 25 `euphorix.jar` auf Linux 64-Bit)](#1-architektur-installation-build--betrieb-java-25-euphorixjar-auf-linux-64-bit)
   - 1.1 [Projektstruktur & Fat-JAR Konzept](#11-projektstruktur--fat-jar-konzept)
   - 1.2 [Virtual Threads Architektur (Subprozesse & Nebenläufigkeit ohne `fork()`)](#12-virtual-threads-architektur-subprozesse--nebenläufigkeit-ohne-fork)
   - 1.3 [Native C-Einbindung (.so) via JDK 25 FFM API](#13-native-c-einbindung-so-via-jdk-25-ffm-api)
   - 1.4 [Voraussetzungen & Maven-Build](#14-voraussetzungen--maven-build)
   - 1.5 [Externe Java-Bibliotheken verwalten & einbinden via pom.xml](#15-externe-java-bibliotheken-verwalten--einbinden-via-pomxml)
   - 1.6 [Autarkes Single-Binary mit integrierter Minimal-JRE (`./euphorix-standalone`)](#16-autarkes-single-binary-mit-integrierter-minimal-jre-euphorix-standalone)
   - 1.7 [Ahead-of-Time Bytecode-Kompilierung (`.exb`), Standalone-Binding & Dedizierte Runtime (`runtime.jar` / `euphorix-rt`)](#17-ahead-of-time-bytecode-kompilierung-exb-standalone-binding--dedizierte-runtime-runtimejar--euphorix-rt)
   - 1.8 [Plattformunabhängigkeit & Windows-Unterstützung (`euphorix.cmd` / `euphorix.bat`)](#18-plattformunabhängigkeit--windows-unterstützung-euphorixcmd--euphorixbat)
   - 1.9 [Entwickler-Workflow mit Hot-Reload File-Watcher (`--watch` / `-w`)](#19-entwickler-workflow-mit-hot-reload-file-watcher---watch---w)
   - 1.10 [Linux-Dauerbetrieb & Systemd-Dienste (`tools/make_service.ex`)](#110-linux-dauerbetrieb--systemd-dienste-toolsmake_serviceex)
   - 1.11 [Reverse-Proxy-Betrieb (lighttpd, Nginx, Caddy)](#111-reverse-proxy-betrieb-lighttpd-nginx-caddy)
   - 1.12 [IDE-Integration & Language Server Protocol (LSP) für Apache NetBeans & VS Code](#112-ide-integration--language-server-protocol-lsp-für-apache-netbeans--vs-code)
2. [Vollständige Sprach-, Syntax- & Standard-Referenz](#2-vollständige-sprach--syntax---standard-referenz)
   - 2.1 [Datentypen & Typsystem](#21-datentypen--typsystem)
   - 2.2 [Sichtbarkeiten, Namespaces & Includes](#22-sichtbarkeiten-namespaces--includes)
   - 2.3 [Operatoren, Indizierung & Slicing](#23-operatoren-indizierung--slicing)
   - 2.4 [Kontrollstrukturen & Schleifen](#24-kontrollstrukturen--schleifen)
   - 2.5 [Prozeduren, Funktionen & Callbacks](#25-prozeduren-funktionen--callbacks)
   - 2.6 [Bedingte Kompilierung (`ifdef`)](#26-bedingte-kompilierung-ifdef)
   - 2.7 [Alle fest eingebauten Built-in Routinen](#27-alle-fest-eingebauten-built-in-routinen)
   - 2.8 [Vollständige Referenz aller Include-Dateien & Standardmodule (`std/*.e`, `finanz/*.e` & `euphoria/*.e`)](#28-vollständige-referenz-aller-include-dateien--standardmodule-stde-finanze--euphoriae)
     - 2.8.1 [Datenstrukturen, Maps & Algorithmen](#281-datenstrukturen-maps--algorithmen)
     - 2.8.2 [I/O, Dateisystem, Konsole & Betriebssystem](#282-io-dateisystem-konsole--betriebssystem)
     - 2.8.3 [Textverarbeitung, Unicode & Regex](#283-textverarbeitung-unicode--regex)
     - 2.8.4 [Mathematik, Statistik & Zufall](#284-mathematik-statistik--zufall)
     - 2.8.5 [Datum, Uhrzeit & Kalender](#285-datum-uhrzeit--kalender)
     - 2.8.6 [Netzwerk, Internet, DNS & URLs](#286-netzwerk-internet-dns--urls)
     - 2.8.7 [Datenformate, XML, JSON & Datenbanken](#287-datenformate-xml-json--datenbanken)
     - 2.8.8 [Desktop-GUI, Web-Frontend, TUI & Template Frameworks](#288-desktop-gui--web-frontend-frameworks)
     - 2.8.9 [Java-Interoperabilität & Maschinenspeicher](#289-java-interoperabilität--maschinenspeicher)
     - 2.8.10 [Moderne Nebenläufigkeit, Threads & Multitasking](#2810-moderne-nebenläufigkeit-threads--multitasking)
     - 2.8.11 [Fehlerbehandlung, Testing & Hilfsprogramme](#2811-fehlerbehandlung-testing--hilfsprogramme)
     - 2.8.12 [Enterprise-Erweiterungen & System-Info](#2812-enterprise-erweiterungen--system-info)
     - 2.8.13 [Künstliche Intelligenz, MCP, LLM & RAG](#2813-künstliche-intelligenz-mcp-llm--rag)
3. [Java-Interoperabilität & JAR-Integration (`std/java.e`)](#3-java-interoperabilität--jar-integration-stdjavae)
   - 3.1 [Laden externer JAR-Dateien (`java:load_jar`)](#31-laden-externer-jar-dateien-javaload_jar)
   - 3.2 [Klassenauflösung & Objekterzeugung](#32-klassenauflösung--objekterzeugung)
   - 3.3 [Methodenaufrufe (statisch & dynamisch)](#33-methodenaufrufe-statisch--dynamisch)
   - 3.4 [Lesen und Schreiben von Feldern](#34-lesen-und-schreiben-von-feldern)
   - 3.5 [Automatisches Typ-Matching & Konvertierungen](#35-automatisches-typ-matching--konvertierungen)
   - 3.6 [Ereignis-Listener & Callbacks (`java:create_listener`)](#36-ereignis-listener--callbacks-javacreate_listener)
   - 3.7 [Subprozess-Pipes mit Virtual Threads](#37-subprozess-pipes-mit-virtual-threads)
4. [Eigenständiger Hybrid HTTP/HTTPS + ESP Webserver (`euphorix-httpd`) & Project Leyden AOT-Cache](#4-eigenständiger-hybrid-httphttps--esp-webserver-euphorix-httpd--project-leyden-aot-cache)
   - 4.1 [Konfiguration via `httpd.json` & CLI-Flags](#41-konfiguration-via-httpdjson--cli-flags)
   - 4.2 [HTTPS mit Zero-Downtime Zertifikat-Hot-Reload & Multi-Domain SNI](#42-https-mit-zero-downtime-zertifikat-hot-reload--multi-domain-sni)
   - 4.3 [Streaming-Reverse-Proxy, PBKDF2 Basic Auth, Rate-Limiting & CIDR-IP-Filter](#43-streaming-reverse-proxy-pbkdf2-basic-auth-rate-limiting--cidr-ip-filter)
   - 4.4 [ESP-Response-Steuerung (Cookies, Redirects, Status) & Multipart-Datei-Uploads](#44-esp-response-steuerung-cookies-redirects-status--multipart-datei-uploads)
   - 4.5 [JDK 25 Project Leyden AOT-Cache (`make aot`)](#45-jdk-25-project-leyden-aot-cache-make-aot)
5. [UTF-8 String-Verarbeitung (`std/utf8.e` & VM-Engine)](#5-utf-8-string-verarbeitung-stdutf8e--vm-engine)
   - 5.1 [Vollständige UTF-8-Integration im Java 25 Interpreter](#51-vollständige-utf-8-integration-im-java-25-interpreter)
   - 5.2 [Zeichengenaue Unicode-Operationen (`std/utf8.e`)](#52-zeichengenaue-unicode-operationen-stdutf8e)
6. [JSON & RFC 9535 JSONPath (`std/json.e`)](#6-json--rfc-9535-jsonpath-stdjsone)
   - 6.1 [JSON-Parsing & Serialisierung (`std/json.e`)](#61-json-parsing--serialisierung-stdjsone)
   - 6.2 [RFC 9535 JSONPath Engine mit Pfadabfragen](#62-rfc-9535-jsonpath-engine-mit-pfadabfragen)
7. [JSON-Schema Draft 2020-12 (`std/json_schema.e`)](#7-json-schema-draft-2020-12-stdjson_schemae)
   - 7.1 [Deklarative Schema-Validierung nach Draft 2020-12](#71-deklarative-schema-validierung-nach-draft-2020-12)
8. [Dokumenten- & Tabellenformate: XML, CSV, Excel & PDF (`std/xml.e`, `std/csv.e`, `std/excel.e`, `std/pdf_report.e`)](#8-dokumenten--tabellenformate-xml-csv-excel--pdf-stdxmle-stdcsve-stdexcele-stdpdf_reporte)
   - 8.1 [XML DOM, W3C XPath 1.0 & XSD-Validierung (`std/xml.e`)](#81-xml-dom-w3c-xpath-10--xsd-validierung-stdxmle)
   - 8.2 [RFC 4180 High-Performance CSV-Engine (`std/csv.e`)](#82-rfc-4180-high-performance-csv-engine-stdcsve)
   - 8.3 [Native Microsoft Excel OpenXML-Engine (`std/excel.e`)](#83-native-microsoft-excel-openxml-engine-stdexcele)
   - 8.4 [Standard PDF 1.4 Business-Report Generator (`std/pdf_report.e`)](#84-standard-pdf-14-business-report-generator-stdpdf_reporte)
9. [SQL-Datenbanken: SQLite 3 (`std/sqlite.e`) & PostgreSQL (`std/pgsql.e`)](#9-sql-datenbanken-sqlite-3-stdsqlitee--postgresql-stdpgsqle)
   - 9.1 [Eingebettete SQLite 3 Datenbank (`std/sqlite.e`)](#91-eingebettete-sqlite-3-datenbank-stdsqlitee)
   - 9.2 [Enterprise PostgreSQL Datenbank (`std/pgsql.e`)](#92-enterprise-postgresql-datenbank-stdpgsqle)
10. [Web-Server, Microservices, Sicherheit & Realtime (`std/http.e`, `std/auth.e`, `std/session.e`, `std/sse.e`)](#10-web-server-microservices-sicherheit--realtime-stdhttpe-stdauthe-stdsessione-stdssee)
   - 10.1 [HTTP- & HTTPS-Client (`std/http.e`)](#101-http--https-client-stdhttpe)
   - 10.2 [Integrierter Web-Server & REST-Routing (`std/http.e`)](#102-integrierter-web-server--rest-routing-stdhttpe)
   - 10.3 [Enterprise-Sicherheit: PBKDF2 & JWT HS256 (`std/auth.e`)](#103-enterprise-sicherheit-pbkdf2--jwt-hs256-stdauthe)
   - 10.4 [HTTP Session- & Cookie-Management (`std/session.e`)](#104-http-session---cookie-management-stdsessione)
   - 10.5 [Realtime Server-Sent Events (SSE) Push (`std/sse.e`)](#105-realtime-server-sent-events-sse-push-stdssee)
11. [Dual-Stack Netzwerk & Sockets (`std/socket.e` & `std/net/dns.e`)](#11-dual-stack-netzwerk--sockets-stdsockete--stdnetdnse)
   - 11.1 [Dual-Stack IPv4 & IPv6 Sockets (`std/socket.e`)](#111-dual-stack-ipv4--ipv6-sockets-stdsockete)
   - 11.2 [DNS-Namensauflösung & URLs (`std/net/dns.e`, `std/net/url.e`)](#112-dns-namensauflösung--urls-stdnetdnse-stdneturle)
12. [Demos, Beispiele & Ausführung](#12-demos-beispiele--ausführung)
   - 12.1 [Praxisbeispiele & Demos im Überblick](#121-praxisbeispiele--demos-im-überblick)
   - 12.2 [Ausführen der Demonstrationsprogramme](#122-ausführen-der-demonstrationsprogramme)
13. [Moderne Nebenläufigkeit: Virtual Threads, Async/Await & Channels (`std/thread.e`, `std/channel.e`, `std/task.e`, `std/cron.e`)](#13-moderne-nebenläufigkeit-virtual-threads-asyncawait--channels-stdthreade-stdchannele-stdtaske-stdcrone)
   - 13.1 [Weg 1: Klassische Tasks mit Virtual Threads (`task:create_thread`)](#131-weg-1-klassische-tasks-mit-virtual-threads-taskcreate_thread)
   - 13.2 [Weg 2: Channels / Go-Style Concurrency (`std/channel.e`)](#132-weg-2-channels--go-style-concurrency-stdchannele)
   - 13.3 [Weg 3: Async / Await Futures (`std/thread.e`)](#133-weg-3-async--await-futures-stdthreade)
   - 13.4 [Weg 4: Hintergrundaufgaben & Task-Scheduler (`std/cron.e`)](#134-weg-4-hintergrundaufgaben--task-scheduler-stdcrone)
14. [Web-Anwendungen mit SAP UI5 Web Components 2.29 (`std/ui5.e`)](#14-web-anwendungen-mit-sap-ui5-web-components-229-stdui5e)
   - 14.1 [Architektur & Fiori Horizon Design](#141-architektur--fiori-horizon-design)
   - 14.2 [Komponenten-Übersicht & Web-Standards](#142-komponenten-übersicht--web-standards)
   - 14.3 [Reaktive Euphorix-Bridge & Live DOM-Updates](#143-reaktive-euphorix-bridge--live-dom-updates)
   - 14.4 [Vollständiges Anwendungsbeispiel (`examples/07_sapui5_webcomponents_demo.ex`)](#144-vollständiges-anwendungsbeispiel-examples07_sapui5_webcomponents_demoex)
15. [Autarke High-Density Web-UI Suite (`std/vsui.e`)](#15-autarke-high-density-web-ui-suite-stdvsuie)
   - 15.1 [Architektur & Philosophie: Die Symbiose aus HTMX und Vaadin](#151-architektur--philosophie-die-symbiose-aus-htmx-und-vaadin)
   - 15.2 [Vollständige 22-Komponenten-Suite (`html/lib2/components/`)](#152-vollständige-22-komponenten-suite-htmllib2components)
   - 15.3 [Integrierter Asset-Server (`/lib2/*`, `/css/*`, `/img/*`)](#153-integrierter-asset-server-lib2-css-img)
   - 15.4 [Reaktive Event-Bridge mit `vsevent` & DOM-Patches](#154-reaktive-event-bridge-mit-vsevent--dom-patches)
   - 15.5 [Pixelgenaue Positionierung & Fensterzentrierung (`ldom.setXYWH`, `opt_xywh`)](#155-pixelgenaue-positionierung--fensterzentrierung-ldomsetxywh-opt_xywh)
   - 15.6 [Kaufmännische Präzision & Deutsche Zahlenformatierung (`vsnumber.js`)](#156-kaufmännische-präzision--deutsche-zahlenformatierung-vsnumberjs)
   - 15.7 [Mobile Responsiveness & Touch-Ergonomie (`vs-mobile.css`)](#157-mobile-responsiveness--touch-ergonomie-vs-mobilecss)
   - 15.8 [Formularvalidierung & Fehlertooltips (`vsui:field_error`)](#158-formularvalidierung--fehlertooltips-vsuifield_error)
   - 15.9 [Drag & Drop Datei-Upload Dropzone (`vsui:upload`)](#159-drag--drop-datei-upload-dropzone-vsuiupload)
   - 15.10 [Native Responsive SVG-Charts (`vsui:chart`)](#1510-native-responsive-svg-charts-vsuichart)
   - 15.11 [Vollständige Anwendungsbeispiele & Demos (`demo/vsui_demo.ex`, `examples/08_vsui_cockpit_demo.ex`, `examples/11_vsui_charts_und_upload_demo.ex`)](#1511-vollständige-anwendungsbeispiele--demos-demovsui_demoex-examples08_vsui_cockpit_demoex-examples11_vsui_charts_und_upload_demoex)
16. [Künstliche Intelligenz: Autonome Agenten, Model Context Protocol (MCP), RAG & LLMs (`std/mcp.e`, `std/rag.e`, `std/llm.e`)](#16-künstliche-intelligenz-autonome-agenten-model-context-protocol-mcp-rag--llms-stdmcpe-stdrage-stdllme)
   - 16.1 [Architektur: Das Zusammenspiel von LLM, MCP und RAG](#161-architektur-das-zusammenspiel-von-llm-mcp-und-rag)
   - 16.2 [Wann LLM + MCP allein genügen (und wann RAG benötigt wird)](#162-wann-llm--mcp-allein-genügen-und-wann-rag-benötigt-wird)
   - 16.3 [Model Context Protocol (MCP) – Server & Client (`std/mcp.e`)](#163-model-context-protocol-mcp--server--client-stdmcpe)
   - 16.4 [Universeller LLM-Client (`std/llm.e`)](#164-universeller-llm-client-stdllme)
   - 16.5 [Retrieval-Augmented Generation mit SQLite FTS5 & Vektoren (`std/rag.e`)](#165-retrieval-augmented-generation-mit-sqlite-fts5--vektoren-stdrage)
   - 16.6 [Vollständiger Autonomer KI-Agent (`examples/15_autonomous_agent_mcp_rag_demo.ex`)](#166-vollständiger-autonomer-ki-agent-examples15_autonomous_agent_mcp_rag_demoex)
17. [NEU: Euphorix Server Pages (`std/esp.e`) – On-the-Fly Template-Engine (JSP/PHP-Stil) für HTML & Nicht-HTML](#17-neu-euphorix-server-pages-stdespe--on-the-fly-template-engine-jspphp-stil-für-html--nicht-html)
   - 17.1 [Architektur & On-the-Fly-Konzept (Kein Vorab-Build, sofortiges Hot-Reload)](#171-architektur--on-the-fly-konzept-kein-vorab-build-sofortiges-hot-reload)
   - 17.2 [Vollständige Template-Syntax (JSP `<% ... %>` & PHP `<?eu ... ?>`)](#172-vollständige-template-syntax-jsp----php-eu-)
   - 17.3 [Zwei nahtlose Modi: In-Process-Engine & Voll-Euphorix-JSP-Modus](#173-zwei-nahtlose-modi-in-process-engine--voll-euphorix-jsp-modus)
   - 17.4 [Master-Layouts, Partials & benutzerdefinierte Funktionen (`esp:register_func`)](#174-master-layouts-partials--benutzerdefinierte-funktionen-espregister_func)
   - 17.5 [Live HTTP-Dateiserver (`esp:serve_dir`) & Sicherheit](#175-live-http-dateiserver-espserve_dir--sicherheit)
   - 17.6 [Nicht-HTML-Templating: E-Mails, Rechnungen, Nginx-Configs & Markdown-Berichte](#176-nicht-html-templating-e-mails-rechnungen-nginx-configs--markdown-berichte)
   - 17.7 [Vollständige Demos & Tests (`demo/esp_demo.ex`, `examples/esp_non_html_demo.ex`)](#177-vollständige-demos--tests-demoesp_demoex-examplesesp_non_html_demoex)
18. [Eingebettete JSON-Dokumentendatenbank mit Indizierung & Schema-Suche (`std/jsondb.e`)](#18-eingebettete-json-dokumentendatenbank-mit-indizierung--schema-suche-stdjsondbe)
   - 18.1 [Multi-Instanz-Collections, Sekundärindizes & Bereichsabfragen](#181-multi-instanz-collections-sekundärindizes--bereichsabfragen)
   - 18.2 [Schema-Erzwingung & Deklarative Suche (`find_by_schema`)](#182-schema-erzwingung--deklarative-suche-find_by_schema)
19. [Vollbild-TUI im Webbrowser (`std/vstui.e`)](#19-vollbild-tui-im-webbrowser-stdvstuie)
   - 19.1 [Architektur & Vollbild-Konzept (`100vw × 100vh`, ohne F-Tasten-Konflikte)](#191-architektur--vollbild-konzept-100vw--100vh-ohne-f-tasten-konflikte)
   - 19.2 [Vollständige Komponenten-Suite (`std/vstui.e`)](#192-vollständige-komponenten-suite-stdvstuie)
   - 19.3 [Praxisbeispiel: Interaktives VS-TUI Cockpit mit Live-Patches](#193-praxisbeispiel-interaktives-vs-tui-cockpit-mit-live-patches)
   - 19.4 [Demos & Tests (`demo/vstui_demo.ex`, `tests/t_vstui.e`)](#194-demos--tests-examples12_vstui_demoex-testst_vstuie)
20. [Finanz- & Steuer-Suite (`eu_include/finanz/*.e`) & Finanzportal (`demo/finanz_portal.ex`)](#20-finanz---steuer-suite-eu_includefinanze--finanzportal-demofinanz_portalex)
   - 20.1 [Die 6 Finanzmodule im Überblick](#201-die-6-finanzmodule-im-überblick)
   - 20.2 [Web-Finanzportal & 47 Clean-Room-Rechner mit DIN-5008-`vsnuminput`](#202-web-finanzportal--47-clean-room-rechner-mit-din-5008-vsnuminput)
21. [Produktions-Suite (`std/mail.e`, `std/log.e`, `std/env.e`, `std/migrate.e`, PgSQL-Pool) & Kaskadierender JSON-Schema CRUD-Generator (`--crud-gen`)](#21-produktions-suite-stdmaile-stdloge-stdenve-stdmigratee-pgsql-pool--kaskadierender-json-schema-crud-generator---crud-gen)
   - 21.1 [E-Mail-Versand (`std/mail.e`)](#211-e-mail-versand-stdmaile)
   - 21.2 [Strukturiertes Logging (`std/log.e`) & `.env`-Konfiguration (`std/env.e`)](#212-strukturiertes-logging-stdloge--env-konfiguration-stdenve)
   - 21.3 [Schema-Migrationen (`std/migrate.e`) & PostgreSQL Connection-Pool (`std/pgsql.e`)](#213-schema-migrationen-stdmigratee--postgresql-connection-pool-stdpgsqle)
   - 21.4 [Kaskadierender JSON-Schema CRUD-Generator mit VS-UI & ESP-AJAX (`euphorix --crud-gen`)](#214-kaskadierender-json-schema-crud-generator-mit-vs-ui--esp-ajax-euphorix---crud-gen)
22. [✨ NEU (v1.2): Embedded PostgreSQL 19, Exceptions (`try/catch/finally`), Profiler, WebSockets & CRUD-Generator v2](#22-embedded-postgresql-19-exceptions-trycatchfinally-profiler-websockets--crud-generator-v2)
   - 22.1 [Embedded PostgreSQL 19 & PL/pgSQL-Helfer (`std/pgsql.e`)](#221-embedded-postgresql-19--plpgsql-helfer-stdpgsqle)
   - 22.2 [Strukturierte Fehlerbehandlung (`try / catch / finally / throw`) & Stacktraces](#222-strukturierte-fehlerbehandlung-try--catch--finally--throw--stacktraces)
   - 22.3 [VM-Profiler (`--profile`), Tracer & Paralleler Test-Runner (`--test`)](#223-vm-profiler---profile-tracer--paralleler-test-runner---test)
   - 22.4 [Native RFC 6455 WebSockets (`std/http.e`) & ESP CSRF-Schutz (`std/esp.e`)](#224-native-rfc-6455-websockets-stdhttpe--esp-csrf-schutz-stdespe)
   - 22.5 [`euphorix-httpd` Hardening, ACME HTTP-01 & Observability](#225-euphorix-httpd-hardening-acme-http-01--observability)
   - 22.6 [LSP 3.17 v1.2 & CRUD-Generator v2](#226-lsp-317-v12--crud-generator-v2)
23. [Vollständige Kommandozeilen-Referenz (CLI-Parameter & Umgebungsvariablen)](#23-vollständige-kommandozeilen-referenz-cli-parameter--umgebungsvariablen)
   - 23.1 [Haupt-CLI (`euphorix` / `eux` / `eui-java`)](#231-haupt-cli-euphorix--eux--eui-java)
   - 23.2 [Bytecode-Runtime (`euphorix-rt` / `runtime.jar`)](#232-bytecode-runtime-euphorix-rt--runtimejar)
   - 23.3 [Webserver (`euphorix --serve` / `euphorix-httpd`)](#233-webserver-euphorix---serve--euphorix-httpd)
   - 23.4 [Paralleler Test-Runner (`euphorix --test`)](#234-paralleler-test-runner-euphorix---test)
   - 23.5 [CRUD-Generator (`euphorix --crud-gen`)](#235-crud-generator-euphorix---crud-gen)
   - 23.6 [Umgebungsvariablen & Startskripte](#236-umgebungsvariablen--startskripte)
   - 23.7 [Anwenderhandbuch: PostgreSQL per KI abfragen (`tools/pg_mcp_server.ex`)](#237-anwenderhandbuch-postgresql-per-ki-abfragen-toolspg_mcp_serverex)

> 📚 **Vollständige Funktions- & Prozedur-Referenz:** Alle **81 eingebauten Standardroutinen (Built-ins)** sowie ausnahmslos alle **987 öffentlichen Funktionen und Prozeduren** aller **76 `eu_include/`-Module** (= **1.068 Einträge**) mit Erklärung und praxisnahem Codebeispiel finden sich im separaten Referenzwerk **[FUNKTIONSREFERENZ.md](file:///home/volkix/prj/intpret/FUNKTIONSREFERENZ.md)**.

---

## 1. Architektur, Installation, Build & Betrieb (Java 25 `euphorix.jar` auf Linux 64-Bit)

### 1.1 Projektstruktur & Fat-JAR Konzept

Der Interpreter ist als **autarkes Fat-JAR (`euphorix.jar`)** konzipiert. Beim Bauen mit Maven werden alle Abhängigkeiten (JDBC-Treiber, Jackson JSON, FlatLaf GUI, eingebettete Standardbibliothek) in ein einziges Archiv gebündelt:

```
prj/intpret/
├── euphorix (eui-java, eux) <- Ausführbares Shell-Startskript mit optimierten JVM-Flags
├── euphorix.jar (eui.jar)   <- Autarkes Java-25-Fat-JAR (19,4 MB inkl. aller Abhängigkeiten)
├── euphorix-standalone      <- Autarkes 53-MB-Single-Binary (inkl. minimaler JRE)
├── euphorix.cmd / .bat      <- Windows-Startskripte
├── pom.xml                  <- Maven Projektdatei für JDK 25 & Maven-Shade-Plugin
├── eu_include/              <- Standardbibliothek (std/*.e, euphoria/*.e)
│   ├── std/
│   │   ├── gui.e            <- Swing & AWT Desktop GUI API
│   │   ├── java.e           <- Java Interoperabilität, JAR-Loader & Virtual Thread Pipes
│   │   ├── utf8.e           <- Unicode & UTF-8 Textverarbeitung
│   │   ├── json.e           <- JSON & RFC 9535 JSONPath
│   │   ├── json_schema.e    <- JSON-Schema Draft 2020-12
│   │   ├── xml.e            <- XML DOM, XPath 1.0, XSD
│   │   ├── sqlite.e         <- SQLite 3 API
│   │   ├── pgsql.e          <- PostgreSQL API
│   │   ├── http.e           <- HTTP/HTTPS Client & Server
│   │   └── ...              <- sequence.e, math.e, regex.e, socket.e usw.
├── java/src/main/java/eu/   <- Java 25 Quellcode
│   ├── Main.java            <- CLI-Einstiegspunkt, UTF-8 & AWT-Property-Setup
│   ├── Lexer.java           <- Lexer mit nativer UTF-8-Multi-Byte-Unterstützung
│   ├── Compiler.java        <- Single-Pass Bytecode-Compiler & Constant Folder
│   ├── Bytecode.java        <- 3-Adress-Register-Instruktionssatz (OpCodes)
│   ├── VM.java              <- Schlanke Register-VM (~3.260 Z.) mit O(1) MachineModule-Dispatch & ServiceLoader
│   ├── Value.java           <- 48-Bit Int, IEEE-754 Atom & Copy-on-Write Sequenzen
│   ├── JavaInterop.java     <- Gehärtete Reflection-Bridge (Caching, free, last_error, List/Map) & Pipes
│   └── machine/             <- 13 modulare Subsysteme (MachineModule-Interface):
│       ├── MachineModule.java   <- Plugin-Schnittstelle (ServiceLoader-erweiterbar)
│       ├── FileSystemModule.java, RegexModule.java, SocketModule.java
│       ├── HttpModule.java, ConcurrencyModule.java, JavaInteropModule.java
│       ├── JsonModule.java, XmlModule.java, Utf8Module.java
│       └── SqliteModule.java, PgSqlModule.java, OfficeModule.java, CryptoModule.java
└── demo/
    └── gui_demo.ex          <- Interaktive GTK+ Swing-GUI Demonstration
```

#### Das Startskript `./euphorix`
Das Startskript (`./euphorix` bzw. Aliase `./eui-java`, `./eux`) sorgt für optimale Linux-64-Bit-JVM-Einstellungen:
```bash
#!/usr/bin/env bash
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JAR="$DIR/euphorix.jar"
exec /home/volkix/prg/jdk25/bin/java \
    --enable-native-access=ALL-UNNAMED \
    -Dfile.encoding=UTF-8 \
    -Dawt.useSystemAAFontSettings=lcd \
    -Dswing.aatext=true \
    -Dsun.java2d.renderer=sun.java2d.marlin.MarlinRenderingEngine \
    -Djdk.internal.httpclient.disableHostnameVerification=true \
    -jar "$JAR" "$@"
```

---

### 1.2 Virtual Threads Architektur (Subprozesse & Nebenläufigkeit ohne `fork()`)

In C-Programmen erzeugt `fork()` eine vollständige Kopie des Adressraums des Prozesses. Unter modernen Java-Laufzeitumgebungen ist `fork()` veraltet, birgt Deadlock-Risiken bei Multithreading und erzeugt unnötigen Overhead.

Die Java 25 Edition nutzt stattdessen **Virtuelle Threads (Project Loom)**:
1. **Subprozess-Pipes (`pipe_open`, `pipe_read`, `pipe_write`, `pipe_close`)**:
   Jeder externe Subprozess wird asynchron über `java.lang.ProcessBuilder` gestartet. Zwei leichtgewichtige Virtual Threads lesen kontinuierlich `stdout` und `stderr` in lock-freie `LinkedBlockingQueue`-Puffer ein. Es gibt keine Blockaden des Euphoria-Hauptthreads und keine Deadlocks bei vollen OS-Pipe-Puffern.
2. **HTTP- & HTTPS-Server**:
   Anfragen an `http:server_create` werden auf einem virtuellen Thread-Pool verarbeitet. Tausende gleichzeitige Verbindungen benötigen nur minimale Systemressourcen.
3. **Reentrante Callbacks**:
   Ereignisse aus GUI- und Hintergrund-Threads können über die Proxy-Engine sicher in den Euphoria-Interpreter zurückrufen (`VM.invokeRoutine`).

---

### 1.3 Native C-Einbindung (.so) via JDK 25 FFM API

Die klassischen OpenEuphoria C-FFI-Funktionen (`open_dll`, `define_c_func`, `define_c_proc`, `c_func`, `c_proc`, `allocate`, `free`, `peek*`, `poke*`) arbeiten über das moderne **JDK 25 Foreign Function & Memory (FFM) API**:
* Shared Libraries (`.so`) werden über `SymbolLookup.libraryLookup(Path, Arena)` geöffnet.
* Funktionsaufrufe werden über `Linker.nativeLinker().downcallHandle()` mit exakten nativen ABI-Typen (`ValueLayout.JAVA_INT`, `JAVA_LONG`, `ADDRESS`, `JAVA_DOUBLE`) durchgeführt.
* Speicherreservierung erfolgt über native `MemorySegment.allocateNative()`.

Damit können beliebige Linux-Systembibliotheken (z. B. `libc.so.6`, `libm.so.6`, `libcrypto.so`) ohne C-Compiler direkt aus Euphoria aufgerufen werden.

---

### 1.4 Voraussetzungen & Maven-Build

* **Betriebssystem**: Linux 64-Bit (`x86_64`)
* **Java SDK**: OpenJDK 25 (unter `/home/volkix/prg/jdk25` oder via `JAVA_HOME`)
* **Build-Tool**: Apache Maven (`mvn`)

```bash
# Bauen des Fat-JARs euphorix.jar
JAVA_HOME=/home/volkix/prg/jdk25 mvn clean package -DskipTests

# Ausführen eines Euphoria-Programms
./euphorix demo/gui_demo.ex

# Ausführen der Unit-Test-Suite (Java 25 Runner)
./tools/run_all_tests ./euphorix tests/t_gui.e tests/t_java_interop.e tests/t_concurrency.ex
```

---

### 1.5 Externe Java-Bibliotheken verwalten & einbinden via `pom.xml`

Das Verwalten von Abhängigkeiten über die zentrale [`pom.xml`](file:///home/volkix/prj/intpret/pom.xml) ist der eleganteste und stabilste Weg, das gesamte Java-Ökosystem in OpenEuphoria nutzbar zu machen.

#### Funktionsweise des Fat-JAR Dependency-Managements:
1. **Zentrale Definition**: Jede in `pom.xml` eingetragene `<dependency>` wird von Maven automatisch aus Maven Central heruntergeladen – inklusive aller transitiven Abhängigkeiten.
2. **Automatisches Bundling (Shading)**: Das `maven-shade-plugin` entpackt alle Klassen der Abhängigkeiten und verschmilzt sie direkt in die Datei `euphorix.jar`.
3. **Sofortige Verfügbarkeit in Euphoria**: Es müssen keine Classpaths, Umgebungsvariablen oder separate `.jar`-Dateien auf Zielsystemen verwaltet werden. Jede Klasse aus den Dependencies steht in OpenEuphoria sofort über `java:new_object()` und `java:call_static()` bereit.

#### Beispiel: Eine neue Java-Bibliothek hinzufügen (3 Schritte)

Wenn Sie beispielsweise Diagramme mit **JFreeChart**, PDF-Erzeugung mit **iText/OpenPDF** oder Barcodes mit **ZXing** in Euphoria nutzen möchten:

1. **In `pom.xml` eintragen**:
   ```xml
   <dependencies>
       <!-- Beispiel: JFreeChart für Datenvisualisierung -->
       <dependency>
           <groupId>org.jfree</groupId>
           <artifactId>jfreechart</artifactId>
           <version>1.5.4</version>
       </dependency>
   </dependencies>
   ```

2. **Fat-JAR neu paketieren**:
   ```bash
   JAVA_HOME=/home/volkix/prg/jdk25 mvn package -DskipTests
   ```

3. **Direkt in Euphoria verwenden**:
   ```euphoria
   include std/java.e as java

   -- Die Klassen der neuen Library sind sofort verfügbar:
   atom chart = java:call_static("org.jfree.chart.ChartFactory", "createBarChart", {
       "Umsatz 2026", "Kategorie", "EUR", dataset
   })
   ```

#### Aktuell in `pom.xml` vorkonfigurierte Enterprise-Dependencies:
* **SQLite JDBC** (`org.xerial:sqlite-jdbc`): Vollständige native SQLite-Unterstützung.
* **PostgreSQL JDBC** (`org.postgresql:postgresql`): Direkte PostgreSQL-Server-Verbindungen.
* **Jackson Databind** (`com.fasterxml.jackson.core:jackson-databind`): High-Speed JSON- und RFC 9535 JSONPath-Engine.
* **SLF4J-NOP** (`org.slf4j:slf4j-nop`): Lautloses Logging für saubere CLI-Ausgaben.

---

### 1.6 Autarkes Single-Binary mit integrierter Minimal-JRE (`./euphorix-standalone`)

Sie können den gesamten Interpreter inklusive einer **headless abgespeckten Java-25-Runtime (ohne `java.desktop`/Swing)** in eine **einzige, eigenständige 42-MB-Binärdatei** packen:

```bash
# Erzeugt ./euphorix-standalone (42 MB xz-komprimiert, inkl. AOT-Training)
make standalone
# oder direkt:
./tools/build_standalone.sh ./euphorix-standalone
```

#### Wie das Single-Binary funktioniert:
1. **`jlink` (Java Linker)** extrahiert exakt die 12 benötigten Headless-Module (`java.base`, `java.sql`, `java.net.http`, `java.xml`, `jdk.httpserver` etc.) ohne `java.desktop`/X11-Ballast.
2. Das Skript [`tools/build_standalone.sh`](file:///home/volkix/prj/intpret/tools/build_standalone.sh) verpackt die Mini-JRE, `euphorix.jar` und das 4-KB-AOT-Trainingsprogramm in ein komprimiertes Payload-Archiv.
3. **Ausführung**:
   - Die erzeugte Datei [`euphorix-standalone`](file:///home/volkix/prj/intpret/euphorix-standalone) (bzw. Alias `eui-standalone`) kann auf jeden beliebigen Linux-64-Bit-Rechner kopiert werden (z. B. nach `/usr/local/bin/euphorix`).
   - Auf der Zielmaschine **muss kein Java und kein JDK installiert sein**!
   - Beim allerersten Start entpackt sich das Bundle nach `~/.cache/euphorix/java25-runtime/<hash>/` und erstellt automatisch einen lokalen **JDK-25-AOT-Cache**. Alle nachfolgenden Aufrufe starten in ca. **130 ms**!
   - **Vorteil gegenüber GraalVM**: Volle Unterstützung für dynamisches Nachladen von JARs (`java:load_jar`), Virtual Threads, Reflection und HotSpot-JIT-Optimierung ohne Closed-World-Einschränkungen!

### 1.7 Ahead-of-Time Bytecode-Kompilierung (`.exb`), Standalone-Binding & Dedizierte Runtime (`runtime.jar` / `euphorix-rt`)

Für Unternehmen und Entwickler, die ihren **Euphoria-Quellcode (`.ex`, `.e`) schützen und nicht im Klartext weitergeben** möchten, oder maximale Startperformance benötigen, bietet Euphorix ein vollständiges Ahead-of-Time (AOT) Bytecode- und Runtime-Ökosystem:

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                            ENTWICKLUNGS-WORKFLOW                             │
├──────────────────────────────────────────────────────────────────────────────┤
│  Quellcode (.ex)  ──[ euphorix --compile ]──>  Kompakter Bytecode (.exb)     │
│        │                                                      │              │
│        └──[ euphorix --bind ]──>  Ausführbare Binärdatei      │              │
│                                           │                   │              │
├───────────────────────────────────────────┼───────────────────┼──────────────┤
│               PRODUKTION / KUNDENSYSTEME  ▼                   ▼              │
│                                     ┌─────────────┐     ┌──────────────────┐ │
│                                     │ myapp (ELF) │     │   runtime.jar    │ │
│                                     └─────────────┘     │  (euphorix-rt)   │ │
│                                                         └──────────────────┘ │
│                                                         OHNE Compiler        │
│                                                         OHNE Lexer           │
│                                                         OHNE Quellcode       │
└──────────────────────────────────────────────────────────────────────────────┘
```

#### 1. Ahead-of-Time Bytecode-Kompilierung (`-b` / `--compile`)
Kompiliert eine `.ex`-Quelldatei inklusive aller aufgelösten `include`-Bibliotheken in eine eigenständige, binäre Bytecode-Datei (`.exb`):
```bash
# Kompiliert app.ex zu app.exb:
./euphorix --compile app.ex -o app.exb
# oder kurz:
./euphorix -b app.ex -o app.exb
```
* **Dateiformat:** Binäres, komprimiertes GZIP-Format mit Magic Header `EXB1` (`0x45584231`). Enthält alle serialisierten Konstanten, Register-Instruktionen, Routinen-Signaturen und Metadaten.
* **Schutz des geistigen Eigentums:** Auf Kundensystemen wird keinerlei `.ex`- oder `.e`-Quellcode mehr benötigt.

#### 2. Die dedizierte Bytecode-Runtime (`runtime.jar` / `./euphorix-rt`)
Zusätzlich zum vollständigen Interpreter-JAR (`euphorix.jar`) erzeugt der Build-Prozess (`make runtime` bzw. `make java`) eine eigens minimierte Laufzeitumgebung:
```bash
# Ausführung einer .exb-Datei mit der schlanken Runtime:
java -jar runtime.jar app.exb [parameter...]

# Oder direkt über das CLI-Script:
./euphorix-rt app.exb [parameter...]
# bzw. symlink:
./runtime app.exb
```
* **Komplett Compiler- und Quellcode-frei:** `runtime.jar` schließt `Compiler*.class`, `Lexer*.class`, `Token*.class`, `TokenType*.class` und den gesamten Quellcode-Baum `/eu_include/**` vollständig aus.
* **Sicherheit:** Endanwender können auf dem Zielsystem keine unautorisierten Skripte kompilieren oder verändern.
* **Klare Fehlerdiagnose:** Wird versehentlich eine Quellcode-Datei (`.ex`) an die Runtime übergeben, weist sie diese mit einer klaren Meldung ab.

#### 3. Startup-Benchmark-Vergleich (`--time` / `-t`)
Die Vorkompilierung eliminiert das Einlesen von Quelltexten, Tokenizing, AST-Generierung und Include-Resolution vollständig:
| Modus | Befehl | Startup-Zeit (Load) | VM-Ausführung | Gesamtlaufzeit |
| :--- | :--- | :--- | :--- | :--- |
| **Interpreter (`.ex`)** | `./euphorix -t tutorial/10_web_und_gui.ex` | **285 – 419 ms** | ~280 ms | ~570 – 700 ms |
| **Bytecode (`.exb`)** | `java -jar runtime.jar -t tutorial/10_web_und_gui.exb` | **24 – 41 ms** | ~240 ms | **~270 – 290 ms** |
> 🚀 **Ergebnis:** Das Laden des Bytecodes ist **7x bis 10x schneller**; die Gesamtausführungszeit sinkt um über **50%**.

#### 4. Selbst-ausführende Binärdateien (`--bind`)
Erzeugt eine direkt ausführbare Linux-Binärdatei mit eingebettetem Bytecode-Payload:
```bash
./euphorix --bind mein_server.ex -o mein_server
chmod +x mein_server
./mein_server --port 8080
```
Die Binärdatei enthält einen schlanken POSIX-Boot-Stub, der automatisch nach `euphorix-rt`, `runtime.jar` oder `euphorix` im Pfad oder Cache sucht und den angehängten Bytecode direkt im Arbeitsspeicher ausführt.

#### 5. Autarkes Standalone-Bundle mit Mini-JRE (`tools/build_standalone.sh --app`)
Das "Königsmodell" für maximale Unabhängigkeit:
```bash
# Bündelt Anwendung, Mini-JRE (60 MB), runtime.jar und statische Web-Assets (html/):
./tools/build_standalone.sh --app mein_projekt.ex -o mein_projekt-standalone
```
* Das fertige Executable benötigt **weder Java noch eine installierte Runtime**.
* Es enthält **keinen Quellcode**, sondern nur den vorkompilierten Bytecode (`app.exb`), die `runtime.jar` und alle statischen VS-UI Webkomponenten.

### 1.8 Plattformunabhängigkeit & Windows-Unterstützung (`euphorix.cmd` / `euphorix.bat`)

Dank des reinen Java-25-Bytecode-Kerns läuft `euphorix.jar` ohne jegliche Modifikation direkt unter **Microsoft Windows** (10, 11, Server) und **macOS**:

* **Dynamische OS-Erkennung**: Beim Kompilieren werden Symbole wie `WINDOWS`, `WIN32` bzw. `LINUX`, `UNIX` dynamisch über `System.getProperty("os.name")` gesetzt. `platform()` liefert unter Windows automatisch `2` (`WIN32`).
* **Pfade & Umgebungsvariablen**: `EUINC` trennt Pfade plattformgerecht über `File.pathSeparator` (Semikolon `;` unter Windows, Doppelpunkt `:` unter Linux).
* **Shell & Subprozesse**: Shell-Aufrufe (`system()`, `JavaInterop.pipeExec`) verwenden unter Windows automatisch `cmd.exe /c` statt `/bin/sh -c`.
* **Windows-Starter**: Zur bequemen Ausführung liegen im Projektverzeichnis [euphorix.cmd](file:///home/volkix/prj/intpret/euphorix.cmd) und [euphorix.bat](file:///home/volkix/prj/intpret/euphorix.bat) bereit:
  ```cmd
  euphorix.cmd mein_skript.ex
  ```

### 1.9 Entwickler-Workflow mit Hot-Reload File-Watcher (`--watch` / `-w`)

Beim Entwickeln von Web-APIs, Servern oder Desktop-UIs entfällt das manuelle Neustarten nach jeder Codeänderung. Mit dem Parameter `--watch` (oder kurz `-w`) überwacht Euphorix das Skriptverzeichnis und alle Projektdateien kontinuierlich auf Änderungen:

```bash
# Startet den File-Watcher für Ihr Programm
./euphorix --watch mein_server.ex

# Kurzform:
./euphorix -w mein_server.ex
```

* **Funktionsweise:** Nutzt den Java 25 `WatchService`, um Dateisystem-Ereignisse (Erstellen, Ändern, Löschen von `.ex`- und `.e`-Dateien) im gesamten Verzeichnisbaum in Echtzeit zu erfassen.
* **Intelligentes Debouncing:** Schnelle aufeinanderfolgende Änderungen (z. B. beim Speichern mehrerer Dateien im Editor) werden mit einem 200ms Debounce-Intervall zusammengefasst, um Mehrfachstarts zu verhindern.
* **Automatischer Neustart:** Sobald eine Änderung erkannt wird, beendet Euphorix den laufenden Kindprozess geordnet und startet das Skript mit aktuellem Quellcode neu.

### 1.10 Linux-Dauerbetrieb & Systemd-Dienste (`tools/make_service.ex`)

Für den Produktivbetrieb unter Linux generiert das integrierte Werkzeug `tools/make_service.ex` vorkonfigurierte, gehärtete `systemd`-Service-Dateien:

```bash
# Verwendung:
./euphorix tools/make_service.ex <skript.ex> [service-name] [beschreibung] [benutzer]

# Beispiel:
./euphorix tools/make_service.ex examples/05_rest_api_microservice.ex euphorix-api "Euphorix Microservice" volkix
```

Das Tool generiert eine vollständige Service-Konfigurationsdatei (z. B. `euphorix-api.service`) mit folgenden Produkteigenschaften:
* **Automatischer Wiederanlauf (`Restart=always`, `RestartSec=5`)**: Bei unerwarteten Fehlern oder Serverneustarts wird der Dienst automatisch neu gestartet.
* **Dedizierter Benutzer & Arbeitsverzeichnis**: Läuft sicher unter dem angegebenen unprivilegierten Benutzerkonto.
* **Journald-Integration**: Standardausgabe und Fehlerausgaben werden direkt an `systemd-journald` weitergeleitet.
* **Ressourcengrenzen & Sicherheit**: Konfigurierte `LimitNOFILE=65536` für hochperformante Socket- und Datenbankverbindungen.

Das Skript gibt direkt die fertigen Einrichtungsbefehle aus:

```bash
sudo cp euphorix-api.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now euphorix-api
sudo journalctl -u euphorix-api -f
```

### 1.11 Reverse-Proxy-Betrieb (lighttpd, Nginx, Caddy)

Für den Produktiveinsatz von Webanwendungen und Dashboards ([std/vsui.e](file:///home/volkix/prj/intpret/eu_include/std/vsui.e)) empfiehlt sich der Betrieb des Euphorix-Dienstes hinter einem leichtgewichtigen Reverse-Proxy. 

> [!TIP]
> **Vollständig autark:** Bei Verwendung des 52 MB Single-Binaries (`tools/build_standalone.sh --app app.ex`) sind der integrierte Webserver, alle 22 VS-UI-Webkomponenten, CSS- und JS-Dateien **fest im Binary eingebettet**. Es müssen auf dem Server keine separaten Dateien oder Ordner abgelegt werden!

#### lighttpd Konfiguration (`/etc/lighttpd/conf-available/99-euphorix.conf`)
```lighttpd
server.modules += ( "mod_proxy" )

$HTTP["host"] == "cockpit.meine-firma.de" {
    # Dynamische Requests und alle Web-Assets an Euphorix weiterleiten:
    proxy.server = ( "" => (
        ( "host" => "127.0.0.1", "port" => 8089 )
    ))
    proxy.header = (
        "map-host-request" => ( "-" => "$0" )
    )
}
```

#### Nginx Konfiguration (`/etc/nginx/sites-available/euphorix.conf`)
```nginx
server {
    listen 80;
    server_name cockpit.meine-firma.de;

    location / {
        proxy_pass http://127.0.0.1:8089;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_buffering off; # Wichtig für reaktive VS-UI-Events und Server-Sent Events (SSE)
    }
}
```

---

### 1.12 IDE-Integration & Language Server Protocol (LSP) für Apache NetBeans & VS Code

Für komfortables, fehlerfreies Entwickeln mit OpenEuphoria in modernen Entwicklungsumgebungen (IDEs) bringt Euphorix einen vollwertigen **Language Server** gemäß der offiziellen **LSP 3.17-Spezifikation** mit:

```bash
./euphorix --lsp
```

Der Sprachserver kommuniziert über Standard-I/O (JSON-RPC 2.0) direkt mit Ihrer bevorzugten IDE.

#### Unterstützte Fähigkeiten (LSP Capabilities)

1. **Echtzeit-Diagnose (Diagnostics & Syntax-Checking):**
   * Bei jeder Code-Änderung im Editor führt der Compiler eine In-Memory-Synthese und lexikalische Validierung durch.
   * Syntaxfehler werden sofort mit exakter Zeilennummer, Spalte und deutscher Fehlermeldung rot im Editor unterstrichen.
   * Sobald der Fehler behoben ist, verschwinden die Warnhinweise automatisch.
2. **Intelligente Code-Vervollständigung (IntelliSense & Snippets):**
   * **Keywords & Snippets:** Tippen von `if`, `for`, `while`, `function`, `procedure`, `switch` etc. schlägt fertige Codegerüste mit Tabstopps vor.
   * **Eingebaute Standardfunktionen:** Alle Built-ins (`puts`, `printf`, `length`, `append`, `match`, etc.) mit Parameterhinweisen.
   * **Modul-Namespaces:** Durch Eingabe des Doppelpunkts (`vsui:`, `map:`, `json:`, `sequence:`, `io:`, `math:`, `sqlite:`, `http:`) werden direkt alle exportierten Modulroutinen samt Signaturen aufgelistet.
   * **Lokale Symbole:** Alle im Dokument definierten Funktionen, Prozeduren, Typen und Konstanten stehen sofort zur Autovervollständigung bereit.
3. **Hover-Dokumentation (Mauszeiger-Hilfe):**
   * Zeigen Sie mit der Maus auf Schlüsselwörter, Built-ins oder Standardroutinen (`vsui:numinput`, `map:put`, etc.), um formatierte Markdown-Kurzhilfen mit Parametern und Typbeschreibungen zu sehen.
4. **Gehe zu Definition (`F12` / `Strg + Klick`):**
   * Direkter Sprung an die Deklarationsstelle von Prozeduren, Funktionen und Typen im Code.
5. **Dokument-Gliederung (Outline / Document Symbols):**
   * Hierarchische Übersicht aller im aktuellen Quelltext deklarierten Prozeduren, Funktionen und Datentypen in der Symbolleiste der IDE.

---

#### Apache NetBeans Integration (NetBeans 12, 19, 25, 31+)

Apache NetBeans bringt native Unterstützung für generische Language Server (`org-netbeans-modules-lsp-client.jar`) mit.

##### Automatisches Setup (Empfohlen)

Führen Sie im Projektverzeichnis einfach das mitgelieferte Einrichtungsskript aus:

```bash
./tools/setup_netbeans_lsp.sh
```

Das Skript trägt den Euphorix-LSP-Server automatisch in Ihre NetBeans-Konfiguration ein (`~/.netbeans/<version>/config/Preferences/org/netbeans/modules/lsp/client.properties`).

##### Manuelle Konfiguration in der NetBeans-Benutzeroberfläche

Alternativ können Sie den Sprachserver direkt im NetBeans-Menü einrichten:
1. Öffnen Sie **Tools** -> **Options** -> **Editor** -> Reiter **Language Servers**.
2. Klicken Sie auf **Add...** und tragen Sie folgende Werte ein:
   * **Name:** `Euphorix (OpenEuphoria)`
   * **File Extensions:** `ex, e, ew, eu`
   * **MIME-Type:** `text/x-euphoria`
   * **Server Command:** `/home/volkix/prj/intpret/euphorix --lsp`
3. Bestätigen Sie mit **Apply** und **OK**.

Beim Öffnen einer beliebigen Euphoria-Datei (`.ex`, `.e`) startet NetBeans automatisch den Sprachserver im Hintergrund.

---

#### Visual Studio Code (VS Code) Integration

Für VS Code steht die Erweiterung im Verzeichnis [editors/vscode/](file:///home/volkix/prj/intpret/editors/vscode/) bereit.

##### Option A: Installation des VS Code Plugins

Kopieren Sie den Ordner direkt in das VS Code Erweiterungsverzeichnis:

```bash
# Unter Linux / macOS:
cp -r editors/vscode ~/.vscode/extensions/euphorix-lsp

# Unter Windows:
xcopy /E /I editors\vscode %USERPROFILE%\.vscode\extensions\euphorix-lsp
```

Nach einem Neustart von VS Code wird die Euphoria-Sprachunterstützung mitsamt TextMate-Syntax-Highlighting und LSP-Features automatisch aktiviert.

##### Option B: Über Generic LSP Client Extension

Falls Sie das Plugin **Generic LSP Client** (oder **glspc**) in VS Code installiert haben, ergänzen Sie einfach Ihre `settings.json`:

```json
{
  "generic-lsp.server": {
    "command": "/home/volkix/prj/intpret/euphorix",
    "args": ["--lsp"],
    "languages": ["euphoria"]
  }
}
```

---

## 2. Vollständige Sprach-, Syntax- & Standard-Referenz

### 2.1 Datentypen & Typsystem

OpenEuphoria besitzt ein klares, hierarchisches Typsystem aus vier Grundtypen:

```
        object (jeder Wert: Zahl oder Sequenz)
       /      \
    atom      sequence (Liste beliebiger Länge und Tiefe, z. B. {1, "Text", {2, 3}})
     |
  integer (48-Bit-Ganzzahl ohne Nachkommastellen)
```

- **`integer`**: 48-Bit-Ganzzahlen im Wertebereich von `-140737488355328` bis `+140737488355327`.
- **`atom`**: Jede Zahl – ganze Zahlen oder 64-Bit IEEE-754 Gleitkommazahlen (`double`).
- **`sequence`**: Beliebig schachtelbare, **1-basierte** Listen (`{}`). Strings sind Sequenzen von Zeichencodes (in UTF-8-Bytes).

#### Mehrzeilige Strings & Raw-Strings (Backticks & Triple-Quotes)
Euphorix unterstützt drei komfortable Arten von String-Literalen:
1. **Klassische Strings (`"..."`)**: Einzeilige Zeichenketten mit Escape-Sequenzen (`\n`, `\t`, `\"`, `\\`).
2. **Backtick-Strings (`` `...` ``)**: Mehrzeilige Raw-Strings. Doppelte Anführungszeichen (`"`) müssen **nicht** maskiert werden. Perfekt für JSON, SQL und HTML:
   ```euphoria
   sequence json_doc = `
   {
       "name": "Schulze Maschinenbau",
       "status": "A-Kunde",
       "umsatz": 142500.00
   }
   `
   ```
3. **Triple-Quote-Strings (`"""..."""`)**: Mehrzeilige Textblöcke (bekannt aus Python/Kotlin). Auch hier sind Zeilenumbrüche und Quotes frei verwendbar:
   ```euphoria
   sequence query = """
   SELECT kdnr, name, umsatz
   FROM kunden
   WHERE status = 'A-Kunde'
   """
   ```
- **`object`**: Universeller Typ, der sowohl `atom` als auch `sequence` aufnehmen kann.

#### Variablen, Konstanten & Aufzählungen
```euphoria
integer anzahl = 42
atom preis = 19.95
sequence name = "Euphoria"
constant MWST = 0.19, WAEHRUNG = "EUR"
enum STATUS_BEREIT = 1, STATUS_AKTIV, STATUS_FERTIG
```

#### Eigene Typen definieren (`type ... end type`)
```euphoria
type prozent(object x)
    return integer(x) and x >= 0 and x <= 100
end type

prozent rabatt = 15   -- Wird bei Zuweisung zur Laufzeit geprüft
```

---

### 2.2 Sichtbarkeiten, Namespaces & Includes

| Schlüsselwort | Bedeutung |
|---|---|
| *(ohne)* | Nur innerhalb der aktuellen Datei sichtbar (`local`). |
| `export` | Sichtbar für Dateien, die diese Datei direkt einbinden. |
| `public` | Sichtbar für Einbinder (und wird weitergereicht). |
| `global` | Im gesamten Programm global verfügbar. |
| `override` | Überschreibt gezielt eine eingebaute oder globale Routine. |

```euphoria
-- In bibliothek.e:
namespace bib
public function verdopple(atom x)
    return x * 2
end function

-- Im Hauptprogramm:
include bibliothek.e as b
? b:verdopple(21)   -- Ausgabe: 42
```

---

### 2.3 Operatoren, Indizierung & Slicing

#### Indizierung und Slicing (1-basiert)
* `s[1]`: Erstes Element
* `s[$]`: Letztes Element (`$` entspricht `length(s)`)
* `s[$-1]`: Vorletztes Element
* `s[2..4]`: Teilsequenz von Position 2 bis 4
* `s[2..$-1]`: Teilsequenz ohne erstes und letztes Element

#### Sequenz-Verkettung & Elementweise Operationen
* `&`: Hängt Sequenzen oder Elemente flach aneinander (`"Hallo " & "Welt"`).
* Alle Rechenoperatoren (`+`, `-`, `*`, `/`) arbeiten automatisch elementweise:
  `{10, 20} * 2` ergibt `{20, 40}`.
* **Gleichheitsprüfung**: Der Operator `=` vergleicht elementweise. Für den Vergleich zweier Sequenzen als Ganzes dient **`equal(a, b)`**!

---

### 2.4 Kontrollstrukturen & Schleifen

```euphoria
-- 1. Verzweigung
if bedingung then
    aktion1()
elsif andere_bedingung then
    aktion2()
else
    aktion3()
end if

-- 2. Switch-Anweisung
switch befehl do
    case "start", "run" then
        start()
        break
    case "stop" then
        stop()
        break
    case else
        unbekannt()
end switch

-- 3. Zählschleife
for i = 1 to 10 by 2 do
    ? i
end for

-- 4. Kopfgesteuerte Schleife
while laeuft do
    verarbeite()
end while

-- 5. Fußgesteuerte Schleife
loop do
    schritt()
    until fertig
```

---

### 2.5 Prozeduren, Funktionen & Callbacks

* **`procedure`**: Führt Aktionen aus, gibt keinen Wert zurück.
* **`function`**: Gibt immer einen Wert über `return <wert>` zurück.
* **Default-Parameter**: Parameter können Standardwerte haben (`function f(integer a, integer b = 10)`).
* **Mehrfachzuweisung**:
  ```euphoria
  function koordinaten()
      return {12.5, 48.2}
  end function
  atom x, y
  {x, y} = koordinaten()
  ```
* **Routinen-IDs & Callbacks**:
  `integer rid = routine_id("meine_funktion")`
  `object ergebnis = call_func(rid, {arg1, arg2})`

---

### 2.6 Bedingte Kompilierung (`ifdef`)

```euphoria
ifdef LINUX then
    constant OS_NAME = "Linux"
elsifdef WINDOWS then
    constant OS_NAME = "Windows"
end ifdef
```
Vordefinierte Symbole in Euphorix (`./euphorix`): `EU4`, `EU4_0`, `EU4_1`, `EU4_1_0`, `UNIX`, `LINUX`, `BITS64`, `LONG64`, `X86_64`, `EUI`, `EUPHORIX`, `JAVA`, `JAVA25`, `CONSOLE`.

---

### 2.7 Alle fest eingebauten Built-in Routinen

#### Typprüfungen & Vergleiche
* `integer(x)`: `1` wenn Ganzzahl, sonst `0`.
* `atom(x)`: `1` wenn Zahl (`integer` oder `double`), sonst `0`.
* `sequence(x)`: `1` wenn Liste/String, sonst `0`.
* `object(x)`: `1` wenn Variable initialisiert ist.
* `equal(a, b)`: Prüft beliebige Objekte auf Gleichheit (`1` oder `0`).
* `compare(a, b)`: Lexikographischer Vergleich (`-1`, `0`, `+1`).

#### Sequenz- & Stringoperationen
* `length(s)`: Anzahl der Elemente / Bytes in `s`.
* `append(s, x)`: Hängt `x` als Element an das Ende an.
* `prepend(s, x)`: Fügt `x` am Anfang ein.
* `repeat(item, count)`: Erzeugt Sequenz aus `count` Wiederholungen von `item`.
* `find(needle, haystack, start=1)`: Findet Element in Sequenz (gibt 1-basierten Index oder `0`).
* `match(sub, haystack, start=1)`: Sucht Teilsequenz in Sequenz (gibt Startposition oder `0`).
* `insert(s, item, index)` / `splice(s, items, index)`: Fügt Element oder Teilsequenz ein.
* `remove(s, start, stop=start)`: Entfernt Elemente im Bereich.
* `replace(s, rep, start, stop=start)`: Ersetzt Bereich durch `rep`.

#### Konsole & Datei-I/O
* `puts(fn, text)`: Textausgabe auf Datei/Kanal (`1` = STDOUT, `2` = STDERR).
* `printf(fn, fmt, values)`: Formatierte Ausgabe (`%d`, `%f`, `%s`, `%x`).
* `sprintf(fmt, values)`: Formatiert String ohne Ausgabe.
* `gets(fn)`: Liest Zeile aus Datei (oder `-1` bei EOF).
* `getc(fn)`: Liest einzelnes Byte (oder `-1` bei EOF).
* `open(path, mode)`: Öffnet Datei (`"r"`, `"w"`, `"a"`, `"rb"`, `"wb"`).
* `close(fn)`: Schließt Datei.
* `seek(fn, pos)` / `where(fn)`: Dateizeiger positionieren und abfragen.

#### Mathematik
* `floor(x)`, `remainder(a, b)`, `sqrt(x)`, `power(base, exp)`, `log(x)`, `sin(x)`, `cos(x)`, `tan(x)`, `arctan(x)`.

---

### 2.8 Vollständige Referenz aller Include-Dateien & Standardmodule (`std/*.e`, `finanz/*.e` & `euphoria/*.e`)

Dieser Abschnitt dokumentiert die wichtigsten Include-Dateien der Standardbibliothek von Euphorix, ihren Zweck sowie die enthaltenen öffentlichen Prozeduren (`public procedure`) und Funktionen (`public function`). Die automatisch aus allen 73 `eu_include/`-Modulen erzeugte Komplettreferenz mit 1.038 Routinen (79 Built-ins + 959 Modul-Routinen) und Codebeispielen befindet sich in [FUNKTIONSREFERENZ.md](FUNKTIONSREFERENZ.md).

#### Modul-Übersicht nach Kategorien:

* [2.8.1 Datenstrukturen, Maps & Algorithmen (10 Module)](#281-datenstrukturen-maps--algorithmen)
* [2.8.2 I/O, Dateisystem, Konsole & Betriebssystem (8 Module)](#282-io-dateisystem-konsole--betriebssystem)
* [2.8.3 Textverarbeitung, Unicode & Regex (7 Module)](#283-textverarbeitung-unicode--regex)
* [2.8.4 Mathematik, Statistik & Zufall (4 Module)](#284-mathematik-statistik--zufall)
* [2.8.5 Datum, Uhrzeit & Kalender (1 Modul)](#285-datum-uhrzeit--kalender)
* [2.8.6 Netzwerk, Internet, DNS & URLs (5 Module)](#286-netzwerk-internet-dns--urls)
* [2.8.7 Datenformate, XML, JSON & Datenbanken (5 Module)](#287-datenformate-xml-json--datenbanken)
* [2.8.8 Desktop-GUI, Web-Frontend, TUI & Template Frameworks (5 Module, inkl. `std/esp.e` & `std/vstui.e`)](#288-desktop-gui--web-frontend-frameworks)
* [2.8.9 Java-Interoperabilität & Maschinenspeicher (3 Module)](#289-java-interoperabilität--maschinenspeicher)
* [2.8.10 Moderne Nebenläufigkeit, Threads & Multitasking (3 Module)](#2810-moderne-nebenläufigkeit-threads--multitasking)
* [2.8.11 Fehlerbehandlung, Testing & Hilfsprogramme (3 Module)](#2811-fehlerbehandlung-testing--hilfsprogramme)
* [2.8.12 Enterprise-Erweiterungen & System-Info (8 Module)](#2812-enterprise-erweiterungen--system-info)
* [2.8.13 Künstliche Intelligenz, MCP, LLM & RAG (3 Module)](#2813-künstliche-intelligenz-mcp-llm--rag)

---

### 2.8.1 Datenstrukturen, Maps & Algorithmen

#### `std/sequence.e` (Namespace: `stdseq`)

* **Zweck:** Umfassende Manipulation von Sequenzen: mehrdimensionales Slicing, Transformationen, Filterung, Flattening, Kombinationen und Spaltenoperationen.
* **Öffentliche Funktionen & Prozeduren (39):**
  * `public function binop_ok(object a, object b)`: Prüft, ob zwei Operanden gemeinsam für eine elementweise binäre Sequenzoperation zulässig sind.
  * `public function fetch(sequence source, sequence indexes)`: Liest ein beliebig tief in einer verschachtelten Sequenz liegendes Element anhand eines Indexpfads aus.
  * `public function store(sequence target, sequence indexes, object x)`: Schreibt einen Wert an eine beliebig tief verschachtelte Position in einer Sequenz.
  * `public function valid_index(sequence st, object x)`: Prüft, ob der angegebene Index innerhalb der gültigen Grenzen der Sequenz liegt.
  * `public function rotate(sequence source, integer shift, integer start=1, integer stop=length(source))`: Rotiert einen Teilbereich oder alle Elemente einer Sequenz zyklisch um eine Anzahl an Positionen.
  * `public function columnize(sequence source, object cols = {}, object defval = 0)`: Wandelt eine Liste von Zeilensequenzen in eine Liste von Spaltenvektoren um.
  * `public function apply(sequence source, integer rid, object userdata = {})`: Wendet eine benutzerdefinierte Callback-Funktion elementweise auf eine Sequenz an.
  * `public function mapping(object source_arg, sequence from_set, sequence to_set, integer one_level = 0)`: Ersetzt Elemente einer Sequenz basierend auf zwei Abbildungstabellen (`from_set` -> `to_set`).
  * `public function reverse(object target, integer pFrom = 1, integer pTo = 0)`: Kehrt die Reihenfolge der Elemente in einer Sequenz oder einem Teilbereich um.
  * `public function shuffle(object seq)`: Mischt die Elemente einer Sequenz in zufälliger Reihenfolge (Fisher-Yates-Algorithmus).
  * `public function series(object start, object increment, integer count = 2, integer op = '+')`: Erzeugt eine arithmetische oder geometrische Zahlenreihe als Sequenz.
  * `public function repeat_pattern(object pattern, integer count)`: Erzeugt eine periodisch wiederkehrende Sequenz aus einem Muster und einer Wiederholungsanzahl.
  * `public function pad_head(object target, integer size, object ch=' ')`: Füllt den Anfang einer Sequenz mit einem Füllelement auf eine Mindestlänge auf.
  * `public function pad_tail(object target, integer size, object ch=' ')`: Füllt das Ende einer Sequenz mit einem Füllelement auf eine Mindestlänge auf.
  * `public function add_item(object needle, sequence haystack, integer pOrder = 1)`: Fügt ein Element hinzu, falls es noch nicht in der Sequenz enthalten ist.
  * `public function remove_item(object needle, sequence haystack)`: Entfernt das erste Vorkommen eines bestimmten Elements aus der Sequenz.
  * `public function mid(sequence source, atom start, atom len)`: Liefert einen Teilbereich einer Sequenz, definiert durch Startindex und Länge.
  * `public function slice(sequence source, atom start = 1, atom stop = 0)`: Schneidet einen Teilbereich einer Sequenz von Start- bis Endposition aus.
  * `public function vslice(sequence source, atom colno, object error_control=0)`: Führt einen vertikalen Spaltenschnitt über eine verschachtelte 2D-Tabelle/Matrix durch.
  * `public function patch(sequence target, sequence source, integer start, object filler = ' ')`: Überschreibt einen Teilbereich einer Sequenz mit neuen Elementen (mit optionalem Auffüllen).
  * `public function remove_all(object needle, sequence haystack)`: Entfernt alle Vorkommen eines bestimmten Elements aus einer Sequenz.
  * `public function retain_all(object needles, sequence haystack)`: Behält nur die in der Menge angegebenen Elemente und entfernt alle übrigen.
  * `public function filter(sequence source, object rid, object userdata = {}, object rangetype = "")`: Filtert eine Sequenz anhand einer benutzerdefinierten Prädikatsfunktion.
  * `public function extract(sequence source, sequence indexes)`: Extrahiert eine Teilmenge von Elementen anhand einer Sequenz von Ziel-Indizes.
  * `public function project(sequence source, sequence coords)`: Projiziert ausgewählte Spalteneinträge aus Untersequenzen in eine neue Liste.
  * `public function split( sequence st, object delim=' ', integer no_empty = 0, integer limit=0)`: Zerlegt eine Sequenz an einem Trennzeichen in eine Liste von Teilsequenzen.
  * `public function split_any(sequence source, object delim=", \t|", integer limit=0, integer no_empty=0)`: Zerlegt eine Sequenz an beliebigen aus einer Menge von Trennzeichen.
  * `public function join(sequence items, object delim=" ")`: Verbindet eine Liste von Sequenzen mit einem Trennzeichen zu einer Gesamtsequenz.
  * `public function breakup(sequence source, object size, integer style = BK_LEN)`: Unterteilt eine Sequenz in Blöcke einer festen Maximallänge.
  * `public function flatten(sequence pSource, object pDelim={})`: Hebt alle Verschachtelungsebenen auf und liefert eine flache 1D-Sequenz aller Atome.
  * `public function pivot(object data_p, object pivot_p = 0)`: Teilt eine Sequenz anhand eines Pivot-Wertes in drei Teilsequenzen (kleiner, gleich, größer).
  * `public function build_list( sequence source, object transformer, integer singleton = 1, object user_data = {})`: List-Comprehension: Baut eine neue Liste basierend auf Transformationen einer Quelldatei auf.
  * `public function transform( sequence source_data, object transformer_rids)`: Transformiert eine Sequenz elementweise unter Berücksichtigung des aktuellen Index.
  * `public function transmute(sequence source_data, sequence current_items, sequence new_items, integer start=1, integer limit = length(source_data))`: Führt komplexe strukturelle Transformationen auf verschachtelten Daten durch.
  * `public function sim_index(sequence A, sequence B)`: Berechnet den Ähnlichkeitsindex zwischen zwei Sequenzen.
  * `public function remove_subseq( sequence source_list, object alt_value = SEQ_NOALT)`: Entfernt eine bestimmte Teilsequenz aus einer größeren Sequenz.
  * `public function remove_dups(sequence source_data, integer proc_option = RD_PRESORTED)`: Entfernt alle doppelten Elemente und behält nur eindeutige Werte bei.
  * `public function combine(sequence source_data, integer proc_option = COMBINE_SORTED)`: Kombiniert zwei Sequenzen elementweise unter Anwendung einer binären Operation.
  * `public function minsize(object source_data, integer min_size = floor(length(source_data) * 1.5), object new_data = 0)`: Stellt sicher, dass eine Sequenz mindestens die vorgegebene Mindestlänge besitzt.

#### `std/map.e` (Namespace: `map`)

* **Zweck:** Hochperformante, thread-sichere Schlüssel-Wert-Speicher (Hash-Maps), nativ in der Java-VM über `CollectionsModule` (`LinkedHashMap`) implementiert – mit O(1)-Zugriff, deterministischer Einfügereihenfolge, Iteratoren und Serialisierung.
* **Öffentliche Funktionen & Prozeduren (26):**
  * `public function calc_hash(object key_p, integer max_hash_p)`: Berechnet den Hash-Index für einen Schlüssel basierend auf der Map-Größe.
  * `public function threshold(integer new_value_p = 0)`: Setzt oder liest den Füllgrad-Schwellenwert für das automatische Rehashing der Map.
  * `public function type_of(map the_map_p)`: Ermittelt den internen Speichertyp der Map.
  * `public procedure rehash( map the_map_p, integer requested_size_p = 0 )`: Reorganisiert und vergrößert die interne Hash-Tabelle der Map.
  * `public function new( integer initial_size_p = DEFAULT_SIZE )`: Erstellt eine neue leere Hash-Map mit optionaler Anfangskapazität.
  * `public function new_extra(object the_map_p, integer initial_size_p = 8)`: Erstellt eine Hash-Map mit benutzerdefinierten Schwellenwerten und Wachstumsfaktor.
  * `public function compare(map map_1_p, map map_2_p, integer scope_p = 'd')`: Vergleicht zwei Hash-Maps auf identische Schlüssel und Werte.
  * `public function has( map the_map_p, object key )`: Prüft, ob der angegebene Schlüssel in der Map existiert (1 = ja, 0 = nein).
  * `public function get( map the_map_p, object key, object default = 0 )`: Liest den Wert zu einem Schlüssel aus der Map (oder liefert den angegebenen Standardwert).
  * `public function nested_get( map the_map_p, sequence the_keys_p, object default_value_p = 0)`: Liest einen Wert aus hierarchisch verschachtelten Maps entlang eines Schlüsselpfads.
  * `public procedure put( map the_map_p, object key, object val, object op = PUT, object deprecated = 0 )`: Fügt ein Schlüssel-Wert-Paar in die Map ein oder aktualisiert den bestehenden Eintrag.
  * `public procedure nested_put( map the_map_p, sequence the_keys_p, object the_value_p, integer operation_p = PUT, object deprecated_trigger_p = 0)`: Schreibt einen Wert in hierarchisch verschachtelte Maps entlang eines Schlüsselpfads.
  * `public procedure remove( map the_map_p, object key )`: Entfernt einen Schlüssel und seinen zugehörigen Wert aus der Map.
  * `public procedure clear( map the_map_p )`: Leert die Hash-Map und entfernt alle gespeicherten Schlüssel-Wert-Paare.
  * `public function size( map the_map_p )`: Liefert die Anzahl der in der Map gespeicherten Schlüssel-Wert-Paare.
  * `public function statistics(map the_map_p)`: Liefert Leistungskennzahlen (Kollisionen, Belegung, Füllgrad) der Hash-Map.
  * `public function keys( map the_map_p, integer sorted_result = 0 )`: Gibt alle Schlüssel der Map als geordnete oder ungeordnete Sequenz zurück.
  * `public function values( map the_map, object keys=0, object default_values=0 )`: Gibt alle in der Map gespeicherten Werte als Sequenz zurück.
  * `public function pairs( map the_map, integer sorted_result = 0 )`: Gibt alle Einträge als Sequenz von 2-Element-Sequenzen `{key, value}` zurück.
  * `public procedure optimize(map the_map_p, integer deprecated_max_p = 0, atom deprecated_grow_p = 0)`: Optimiert die interne Eimer-Verteilung der Hash-Map.
  * `public function load_map(object input_file_name)`: Lädt eine serialisierte Map aus einer Datei (Alias für `load`).
  * `public function save_map(map the_map_, object file_name_p, integer type_ = SM_TEXT)`: Speichert eine Map in eine Datei (Alias für `save`).
  * `public function copy(map source_map, object dest_map=0, integer put_operation = PUT)`: Erstellt eine flache oder tiefe Kopie der angegebenen Hash-Map.
  * `public function new_from_kvpairs(sequence kv_pairs)`: Erstellt eine Map direkt aus einer Liste von `{key, val}` Paaren.
  * `public function new_from_string(sequence kv_string)`: Erstellt eine Map aus einem String mit Schlüssel-Wert-Zeilen.
  * `public function for_each(map source_map, integer user_rid, object user_data = 0, integer in_sorted_order = 0, integer signal_boundary = 0)`: Führt eine Callback-Routine für jedes Schlüssel-Wert-Paar der Map aus.

#### `std/stack.e` (Namespace: `stack`)

* **Zweck:** Thread-sichere LIFO- und FIFO-Stack-/Queue-Datenstrukturen, nativ in der Java-VM über `CollectionsModule` (O(1) Ring-Deque mit wahlfreiem Zugriff) implementiert.
* **Öffentliche Funktionen & Prozeduren (14):**
  * `public function new(integer typ = FILO)`: Erstellt einen neuen Stack (LIFO oder FIFO) mit optionaler Kapazität.
  * `public function is_empty(stack sk)`: Prüft, ob der Stack leer ist (1 = leer, 0 = enthält Elemente).
  * `public function size(stack sk)`: Gibt die aktuelle Anzahl der auf dem Stack gespeicherten Elemente zurück.
  * `public function at(stack sk, integer idx = 1)`: Liest das Element an der angegebenen Stack-Position ohne es zu entfernen.
  * `public procedure push(stack sk, object value)`: Legt ein neues Element oben auf den Stack.
  * `public function top(stack sk)`: Liest das oberste Element des Stacks ohne es zu entfernen.
  * `public function last(stack sk)`: Liest das unterste Element des Stacks ohne es zu entfernen.
  * `public function pop(stack sk, integer idx = 1)`: Entfernt das oberste Element vom Stack und gibt es zurück.
  * `public function peek_top(stack sk, integer idx = 1)`: Liest das oberste Element des Stacks sicher ab.
  * `public function peek_end(stack sk, integer idx = 1)`: Liest das unterste Element des Stacks sicher ab.
  * `public procedure swap(stack sk)`: Vertauscht die beiden obersten Elemente des Stacks.
  * `public procedure dup(stack sk)`: Dupliziert das oberste Element des Stacks.
  * `public procedure set(stack sk, object val, integer idx = 1)`: Überschreibt das Element an einer bestimmten Position auf dem Stack.
  * `public procedure clear(stack sk)`: Entleert den gesamten Inhalt des Stacks.

#### `std/sort.e` (Namespace: `stdsort`)

* **Zweck:** Hochoptimierte Sortieralgorithmen (Merge Sort, Quicksort, Insertion Sort) mit aufsteigender/absteigender Ordnung und benutzerdefinierten Vergleichsroutinen.
* **Öffentliche Funktionen & Prozeduren (5):**
  * `public function sort(sequence x, integer order = ASCENDING)`: Sortiert die Elemente einer Sequenz in aufsteigender Reihenfolge.
  * `public function custom_sort(integer custom_compare, sequence x, object data = {}, integer order = NORMAL_ORDER)`: Sortiert eine Sequenz anhand einer benutzerdefinierten Vergleichsfunktion (Routine-ID).
  * `public function sort_columns(sequence x, sequence column_list)`: Sortiert eine mehrdimensionale 2D-Tabelle nach einer Liste vorgegebener Spaltenindizes.
  * `public function merge(sequence a, sequence b, integer compfunc = -1, object userdata = "")`: Führt zwei bereits sortierte Sequenzen zu einer gemeinsamen sortierten Sequenz zusammen.
  * `public function insertion_sort(sequence s, object e = "", integer compfunc = -1, object userdata = "")`: Sortiert kleinere Sequenzen effizient mittels Insertion-Sort.

#### `std/search.e` (Namespace: `search`)

* **Zweck:** Umfassende Such- und Abgleichsfunktionen in Sequenzen und Strings (find_all, match_all, begins, ends, binary_search, Ersetzungen).
* **Öffentliche Funktionen & Prozeduren (18):**
  * `public function find_any(object needles, sequence haystack, integer start=1)`: Findet das erste Vorkommen eines beliebigen Elements aus einer Menge in der Sequenz.
  * `public function match_any(sequence needles, sequence haystack, integer start=1)`: Sucht nach dem ersten Vorkommen beliebiger Teilsequenzen in der Zielsequenz.
  * `public function find_each(sequence needles, sequence haystack, integer start=1)`: Findet alle Indizes eines Elements in der Sequenz und liefert sie als Liste.
  * `public function find_all(object needle, sequence haystack, integer start=1)`: Liefert alle 1-basierten Indizes, an denen ein gesuchtes Element in der Sequenz auftritt.
  * `public function find_all_but( object needle, sequence haystack, integer start = 1 )`: Liefert alle Indizes von Elementen, die *nicht* mit dem Suchwert übereinstimmen.
  * `public function find_nested(object needle, sequence haystack, integer flags=0, integer rtn_id=types:NO_ROUTINE_ID)`: Sucht rekursiv nach einem Element in verschachtelten Sequenzen und liefert den Indexpfad.
  * `public function rfind(object needle, sequence haystack, integer start=length(haystack))`: Sucht rückwärts vom Ende der Sequenz nach einem Element.
  * `public function find_replace(object needle, sequence haystack, object replacement, integer max=0)`: Ersetzt Vorkommen eines Elements in einer Sequenz durch einen neuen Wert.
  * `public function match_replace(object needle, sequence haystack, object replacement, integer max=0)`: Ersetzt alle Vorkommen einer Teilsequenz in einem String/Sequenz durch eine Ersatzsequenz.
  * `public function binary_search(object needle, sequence haystack, integer start_point = 1, integer end_point = 0)`: Führt eine schnelle binäre Suche O(log n) auf einer vorsortierten Sequenz durch.
  * `public function match_all(sequence needle, sequence haystack, integer start=1)`: Findet alle Startpositionen einer Teilsequenz in einer Zielsequenz.
  * `public function rmatch(sequence needle, sequence haystack, integer start=length(haystack))`: Sucht rückwärts vom Ende der Sequenz nach einer Teilsequenz.
  * `public function begins(object sub_text, sequence full_text)`: Prüft, ob eine Sequenz oder ein String mit einer bestimmten Teilsequenz beginnt (Präfix).
  * `public function ends(object sub_text, sequence full_text)`: Prüft, ob eine Sequenz oder ein String mit einer bestimmten Teilsequenz endet (Suffix).
  * `public function is_in_range(object item, sequence range_limits, sequence boundries = "[]")`: Prüft, ob ein Wert innerhalb eines geschlossenen Intervalls `[min, max]` liegt.
  * `public function is_in_list(object item, sequence list)`: Prüft, ob ein Element in einer vorgegebenen Elementliste enthalten ist.
  * `public function lookup(object find_item, sequence source_list, sequence target_list, object def_value = 0)`: Sucht einen Schlüssel in einer 2-Spalten-Tabelle und liefert den zugehörigen Wert (Lookup).
  * `public function vlookup(object find_item, sequence grid_data, integer source_col, integer target_col, object def_value = 0)`: Führt einen vertikalen Tabellenabgleich (VLOOKUP) über mehrere Spalten durch.

#### `std/serialize.e` (Namespace: `serialize`)

* **Zweck:** Binäre Serialisierung und Deserialisierung beliebiger, komplex verschachtelter Euphoria-Objektstrukturen zur persistenten Speicherung oder Socket-Übertragung.
* **Öffentliche Funktionen & Prozeduren (4):**
  * `public function deserialize(object sdata, integer pos = 1)`: Rekonstruiert ein Euphoria-Objekt aus einem zuvor serialisierten Byte-Stream.
  * `public function serialize(object x)`: Serialisiert ein beliebiges Euphoria-Objekt in einen kompakten Byte-Stream.
  * `public function dump(sequence data, sequence filename)`: Serialisiert ein Euphoria-Objekt direkt in einen offenen Dateikanal.
  * `public function load(sequence filename)`: Liest und deserialisiert ein Euphoria-Objekt direkt aus einer Datei.

#### `std/hash.e` (Namespace: `stdhash`)

* **Zweck:** Definition von Hash-Algorithmen und Enumerationskonstanten für die fest eingebaute Hashing-Engine `hash(source, algo)`.
* **Hinweis & Wichtige Konstanten:** Definiert die Hash-Algorithmen `HSIEH30`, `HSIEH32`, `ADLER32`, `FLETCHER32`, `MD5` und `SHA256`. Die Ausführung erfolgt über die fest integrierte Built-in Funktion `hash(object source, atom algo)`.

#### `std/types.e` (Namespace: `types`)

* **Zweck:** Erweiterte Datentypprüfungen, Zeichensatz-Validierungen (ASCII, alphanumerisch, Interpunktion, Whitespace) und boolesche Typen.
* **Öffentliche Funktionen & Prozeduren (4):**
  * `public function char_test(object test_data, sequence char_set)`: Prüft ein Zeichen oder eine Zeichenkette gegen einen Zeichensatz (z. B. ASCII, Alpha).
  * `public procedure set_default_charsets()`: Setzt die Standard-Zeichensatzdefinitionen auf die Werkseinstellungen zurück.
  * `public function get_charsets()`: Liefert die aktuell konfigurierten Zeichensatztabellen.
  * `public procedure set_charsets(sequence charset_list)`: Konfiguriert benutzerdefinierte Zeichensätze für Typüberprüfungen.

#### `std/flags.e` (Namespace: `flags`)

* **Zweck:** Bitweise Flag-Manipulation, Bitmasken-Auswertung und lesbare Textkonvertierung von Optionsflags.
* **Öffentliche Funktionen & Prozeduren (2):**
  * `public function which_bit( object theValue )`: Ermittelt die 1-basierte Bitposition eines einzelnen gesetzten Bits in einer Ganzzahl.
  * `public function flags_to_string(object flag_bits, sequence flag_names, integer expand_flags = 0 )`: Konvertiert eine Bitmaske anhand einer Tabelle in eine lesbare Liste von Flagnamen.

#### `std/primes.e` (Namespace: `primes`)

* **Zweck:** Primzahlgenerierung nach dem Sieb des Eratosthenes, Primzahlprüfungen und Ermittlung der nächsten Primzahl.
* **Öffentliche Funktionen & Prozeduren (3):**
  * `public function calc_primes(integer approx_limit, atom time_limit_p = 10)`: Berechnet alle Primzahlen bis zu einer Obergrenze mittels Sieb des Eratosthenes.
  * `public function next_prime(integer n, object fail_signal_p = -1, atom time_out_p = 1)`: Ermittelt die nächstgrößere Primzahl nach einem vorgegebenen Startwert.
  * `public function prime_list(integer top_prime_p = 0)`: Gibt eine vorberechnete Liste bekannter Primzahlen zurück.

---

### 2.8.2 I/O, Dateisystem, Konsole & Betriebssystem

#### `std/io.e` (Namespace: `io`)

* **Zweck:** Erweiterte Datei- und Kanal-E/A: vollständiges Lesen/Schreiben von Dateien (`read_file`, `write_file`), zeilenweises Einlesen, Binärpuffer und Dateisperren.
* **Öffentliche Funktionen & Prozeduren (19):**
  * `public function get_bytes(integer fn, integer n)`: Liest eine exakte Anzahl von Bytes aus einem offenen Dateikanal.
  * `public function get_integer32(integer fh)`: Liest eine 32-Bit-Ganzzahl im Binärformat aus einer Datei.
  * `public function get_integer16(integer fh)`: Liest eine 16-Bit-Ganzzahl im Binärformat aus einer Datei.
  * `public procedure put_integer32(integer fh, atom val)`: Schreibt eine 32-Bit-Ganzzahl binär in eine Datei.
  * `public procedure put_integer16(integer fh, atom val)`: Schreibt eine 16-Bit-Ganzzahl binär in eine Datei.
  * `public function get_dstring(integer fh, integer delim = 0)`: Liest einen längengepräfixen dynamischen String aus einer Binärdatei.
  * `public function seek(file_number fn, file_position pos)`: Setzt den Dateizeiger auf eine Byte-Position in der Datei.
  * `public function where(file_number fn)`: Liefert die aktuelle Byte-Position des Dateizeigers.
  * `public procedure flush(file_number fn)`: Leert die E/A-Puffer des Dateikanals und erzwingt das Schreiben auf die Festplatte.
  * `public function lock_file(file_number fn, lock_type t, byte_range r={})`: Setzt eine Lese- oder Schreibsperre (Lock) auf einen Bereich einer Datei.
  * `public procedure unlock_file(file_number fn, byte_range r={})`: Gibt eine zuvor gesetzte Dateisperre wieder frei.
  * `public function read_lines(object file)`: Liest eine Textdatei zeilenweise in eine Sequenz von Strings ein.
  * `public function process_lines(object file, integer proc, object user_data = 0)`: Verarbeitet alle Zeilen einer Datei sequentiell über eine Callback-Routine.
  * `public function write_lines(object file, sequence lines)`: Schreibt eine Sequenz von Textzeilen in eine Datei (mit Zeilenumbrüchen).
  * `public function append_lines(sequence file, sequence lines)`: Hängt eine Sequenz von Zeilen an das Ende einer bestehenden Textdatei an.
  * `public function read_file(object file, integer as_text = BINARY_MODE)`: Liest den gesamten Inhalt einer Datei als Sequenz in den Speicher.
  * `public function write_file(object file, sequence data, integer as_text = BINARY_MODE)`: Schreibt eine Sequenz von Daten vollständig in eine Datei (überschreibt bestehende Inhalte).
  * `public procedure writef(object fm, object data={}, object fn = 1, object data_not_string = 0)`: Gibt formatierte Textdaten auf einem Kanal aus (modernes `printf`).
  * `public procedure writefln(object fm, object data={}, object fn = 1, object data_not_string = 0)`: Gibt formatierte Textdaten mit anschließendem Zeilenumbruch aus.

#### `std/filesys.e` (Namespace: `filesys`)

* **Zweck:** Plattformunabhängige Dateisystemoperationen: Verzeichnisse auslesen (`dir`), rekursive Traversierung (`walk_dir`), Erstellen, Kopieren, Verschieben und Pfadanalyse.
* **Öffentliche Funktionen & Prozeduren (37):**
  * `public function dir(sequence name)`: Liest Datei- und Verzeichnisinformationen (Name, Attribute, Größe, Datum) für einen Pfad aus.
  * `public function current_dir()`: Gibt den absoluten Pfad des aktuellen Arbeitsverzeichnisses zurück.
  * `public function chdir(sequence newdir)`: Wechselt das aktuelle Arbeitsverzeichnis auf den angegebenen Pfad.
  * `public function walk_dir(sequence path_name, object your_function, integer scan_subdirs = types:FALSE, object dir_source = types:NO_ROUTINE_ID)`: Traversiert ein Verzeichnis rekursiv und führt für jeden Treffer eine Callback-Routine aus.
  * `public function create_directory(sequence name, integer mode=448, integer mkparent = 1)`: Erstellt ein neues Verzeichnis im Dateisystem (optional inklusive Elternverzeichnisse).
  * `public function create_file(sequence name)`: Erstellt eine neue leere Datei auf dem Dateisystem.
  * `public function delete_file(sequence name)`: Löscht eine Datei vom Dateisystem.
  * `public function curdir(integer drive_id = 0)`: Liefert das aktuelle Arbeitsverzeichnis (Alias für `current_dir`).
  * `public function init_curdir()`: Initialisiert und synchronisiert den Verzeichniscache des Dateisystems.
  * `public function clear_directory(sequence path, integer recurse = 1)`: Löscht alle Dateien und Unterverzeichnisse innerhalb eines Verzeichnisses.
  * `public function remove_directory(sequence dir_name, integer force=0)`: Entfernt ein leeres oder rekursives Verzeichnis vom Dateisystem.
  * `public function pathinfo(sequence path, integer std_slash = 0)`: Zerlegt einen Dateipfad in Verzeichnis, Dateinamen, Basisnamen und Dateiendung.
  * `public function dirname(sequence path, integer pcd = 0)`: Gibt den Verzeichnisteil eines vollständigen Pfades zurück.
  * `public function pathname(sequence path)`: Ermittelt den bereinigten Verzeichnispfad ohne Dateinamen.
  * `public function filename(sequence path)`: Extrahiert den Dateinamen inklusive Endung aus einem Pfad.
  * `public function filebase(sequence path)`: Extrahiert den Basisnamen einer Datei (ohne Pfad und ohne Dateiendung).
  * `public function fileext(sequence path)`: Gibt die Dateiendung (Extension) eines Dateinamens zurück.
  * `public function driveid(sequence path)`: Extrahiert den Laufwerksbuchstaben unter Windows oder ein leeres Präfix unter Linux.
  * `public function defaultext( sequence path, sequence defext)`: Hängt eine Standard-Dateiendung an, falls der Pfad noch keine besitzt.
  * `public function absolute_path(sequence filename)`: Löst einen relativen Pfad zu einem vollständigen absoluten Dateipfad auf.
  * `public function canonical_path(sequence path_in, integer directory_given = 0, case_flagset_type case_flags = AS_IS)`: Löst alle symbolischen Links und relativen Segmente (`.` und `..`) zu einem kanonischen Pfad auf.
  * `public function abbreviate_path(sequence orig_path, sequence base_paths = {})`: Kürzt einen absoluten Pfad relativ zum aktuellen Verzeichnis ab.
  * `public function split_path(sequence fname)`: Zerlegt einen Dateipfad in seine einzelnen Verzeichniskomponenten.
  * `public function join_path(sequence path_elements)`: Verbindet mehrere Verzeichnissegmente mit dem plattformspezifischen Trennzeichen (`/` oder `\`).
  * `public function file_type(sequence filename)`: Ermittelt den Typ eines Eintrags (reguläre Datei, Verzeichnis, Socket, Pipe).
  * `public function file_exists(object name)`: Prüft, ob eine Datei oder ein Verzeichnis auf dem Dateisystem existiert (1 = ja, 0 = nein).
  * `public function file_timestamp(sequence fname)`: Liefert das letzte Änderungsdatum einer Datei als datetime-Sequenz.
  * `public function copy_file(sequence src, sequence dest, integer overwrite = 0)`: Kopiert eine Datei von einer Quelle zu einem Zielpfad.
  * `public function move_file(sequence src, sequence dest, integer overwrite = 0)`: Verschiebt eine Datei an einen neuen Speicherort.
  * `public function rename_file(sequence old_name, sequence new_name, integer overwrite = 0)`: Benennt eine Datei oder ein Verzeichnis um.
  * `public function file_length(sequence filename)`: Ermittelt die Größe einer Datei in Bytes anhand ihres Pfadnamens.
  * `public function locate_file(sequence filename, sequence search_list = {}, sequence subdir = {})`: Sucht nach einer Datei entlang einer Liste von Suchpfaden.
  * `public function disk_size(object disk_path)`: Gibt die Gesamtgröße des Datenträgers für den angegebenen Pfad zurück.
  * `public function disk_metrics(object disk_path)`: Liefert Speicherplatzstatistiken (Gesamtkapazität und verfügbarer Speicher) für ein Dateisystem.
  * `public function dir_size(sequence dir_path, integer count_all = 0)`: Berechnet die rekursive Gesamtgröße aller Dateien in einem Verzeichnis.
  * `public function temp_file(sequence temp_location = "", sequence temp_prefix = "", sequence temp_extn = "_T_", integer reserve_temp = 0)`: Erstellt einen eindeutigen temporären Dateinamen im System-Temp-Verzeichnis.
  * `public function checksum(sequence filename, integer size = 4, integer usename = 0, integer return_text = 0)`: Berechnet eine Prüfsumme über den gesamten Dateiinhalt.

#### `std/os.e` (Namespace: `os`)

* **Zweck:** Betriebssystem-Interaktion: Umgebungsvariablen (`setenv`, `getenv`), Prozess-ID (`get_pid`), Plattformerkennung und Befehlsausführung.
* **Öffentliche Funktionen & Prozeduren (7):**
  * `public function instance()`: Prüft, ob bereits eine andere Instanz des Programms auf dem System aktiv ist.
  * `public function get_pid()`: Gibt die Prozess-ID (PID) des aktuellen Euphorix-Prozesses zurück.
  * `public function uname()`: Ermittelt Betriebssysteminformationen (Systemname, Release, Architektur).
  * `public function is_win_nt()`: Prüft, ob das Betriebssystem eine moderne Windows-NT-Plattform ist.
  * `public function setenv(sequence name, sequence val, integer overwrite=1)`: Setzt oder aktualisiert eine Umgebungsvariable im Prozesskontext.
  * `public function unsetenv(sequence env)`: Löscht eine Umgebungsvariable aus dem Prozesskontext.
  * `public procedure sleep(atom t)`: Pausiert die Ausführung des aktuellen Threads für eine angegebene Anzahl an Sekunden.

#### `std/cmdline.e` (Namespace: `cmdline`)

* **Zweck:** Deklaratives Parsing von Befehlszeilenparametern und Schaltern mit automatischer Validierung und formatierter Hilfe-Ausgabe (`show_help`).
* **Öffentliche Funktionen & Prozeduren (4):**
  * `public procedure show_help(sequence opts, object add_help_rid=-1, sequence cmds = command_line(), object parse_options = {})`: Gibt eine formatierte Befehlszeilen-Hilfeseite basierend auf den Optionen aus.
  * `public function cmd_parse(sequence opts, object parse_options = {}, sequence cmds = command_line())`: Parst die Argumente der Kommandozeile anhand einer deklarativen Optionsdefinition.
  * `public function build_commandline(sequence cmds)`: Erstellt einen korrekt quotierten Befehlszeilenstring aus einer Liste von Argumenten.
  * `public function parse_commandline(sequence cmdline)`: Zerlegt einen Befehlszeilenstring unter Berücksichtigung von Anführungszeichen in Argumente.

#### `std/console.e` (Namespace: `console`)

* **Zweck:** Terminal- und Konsolensteuerung: Bildschirmdimensionen, ANSI/Konsolenfarben, Cursorpositionierung, nicht-blockierende Tastenabfrage und Bildschirmpuffer.
* **Öffentliche Funktionen & Prozeduren (20):**
  * `public function has_console()`: Prüft, ob der Prozess mit einem Konsolenfenster/Terminal verknüpft ist.
  * `public function key_codes(object codes = 0)`: Ermittelt oder setzt die intern von Euphoria verwendeten Tastaturcodes.
  * `public function set_keycodes( object kcfile )`: Ändert die standardmäßig von der Tastatur zurückgegebenen Tastencodes.
  * `public procedure allow_break( types:boolean b)`: Aktiviert oder unterbindet den Programmabbruch durch Strg+C / Strg+Untbr.
  * `public function check_break()`: Gibt die Anzahl der seit dem letzten Aufruf gedrückten Strg+C-Tasten zurück.
  * `public function wait_key()`: Wartet blockierend auf den Tastendruck des Benutzers und liefert den Tastencode.
  * `public procedure any_key(sequence prompt="Press Any Key to continue...", integer con = 1)`: Gibt einen Aufforderungstext aus und wartet auf einen beliebigen Tastendruck.
  * `public procedure maybe_any_key(sequence prompt="Press Any Key to continue...", integer con = 1)`: Wartet auf einen Tastendruck, jedoch nur wenn das Programm in einem eigenen Konsolenfenster läuft.
  * `public function prompt_number(sequence prompt, sequence range={})`: Fragt den Benutzer nach einer Zahleneingabe innerhalb eines optionalen Bereichs.
  * `public function prompt_string(sequence prompt)`: Fordert den Benutzer zur Eingabe einer Textzeile auf.
  * `public function get_screen_char(positive_atom line, positive_atom column, integer fgbg = 0)`: Liest das Zeichen und Farbattribut an einer bestimmten Bildschirmkoordinate.
  * `public procedure put_screen_char(positive_atom line, positive_atom column, sequence char_attr)`: Gibt eine Zeichensequenz mit Farbattributen an einer Bildschirmposition aus.
  * `public function attr_to_colors(integer attr_code)`: Zerlegt einen Farbattribut-Code in Vordergrund- und Hintergrundfarbe.
  * `public function colors_to_attr(object fgbg, integer bg = 0)`: Kombiniert Vordergrund- und Hintergrundfarbe zu einem Attribut-Byte.
  * `public procedure display_text_image(text_point xy, sequence text)`: Zeigt eine zweidimensionale Matrix aus Text und Attributen auf dem Bildschirm an.
  * `public function save_text_image(text_point top_left, text_point bottom_right)`: Kopiert einen rechteckigen Textbereich des Bildschirmspeichers in eine Sequenz.
  * `public function text_rows(positive_int rows)`: Setzt die Anzahl der Textzeilen auf dem Konsolenbildschirm.
  * `public procedure cursor(integer style)`: Konfiguriert das Erscheinungsbild des Textcursors (kein Cursor, Unterstrich, Block).
  * `public procedure free_console()`: Gibt das mit dem Programm verknüpfte Terminal- oder Konsolenfenster frei.
  * `public procedure display( object data_in, object args = 1, integer finalnl = -918_273_645)`: Gibt strukturierte Daten formatiert an der aktuellen Cursorposition auf der Konsole aus.

#### `std/pipeio.e` (Namespace: `pipeio`)

* **Zweck:** Subprozess-Pipes und Stream-Umleitungen (STDIN, STDOUT, STDERR) mit Java 25 Virtual Threads ohne POSIX `fork()`.
* **Öffentliche Funktionen & Prozeduren (7):**
  * `public function create()`: Erstellt eine neue Pipe zur Interprozesskommunikation.
  * `public function exec(sequence cmd, sequence pipe = {})`: Startet einen Subprozess mit verbundenen STDIN-, STDOUT- und STDERR-Pipes.
  * `public function read(atom fd, integer bytes)`: Liest Daten aus einer Pipe ohne Blockieren.
  * `public function write(atom fd, sequence str)`: Schreibt Daten in eine Pipe.
  * `public function close(atom fd)`: Schließt einen Pipe-Kanal.
  * `public procedure kill(process p, atom signal = 15)`: Sendet ein Abbruchsignal an einen über Pipes verwalteten Prozess.
  * `public function error_no()`: Liefert den letzten Betriebssystem-Fehlercode einer Pipe-Operation.

#### `std/get.e` (Namespace: `stdget`)

* **Zweck:** Parsen von Euphoria-Objektliteralen, Zahlen und Datenstrukturen aus Strings oder Dateikanälen (`value`, `get`).
* **Öffentliche Funktionen & Prozeduren (3):**
  * `public function get(integer file, integer offset=0, integer answer=GET_SHORT_ANSWER)`: Liest ein wohlgeformtes Euphoria-Objektliteral aus einer Datei.
  * `public function value(sequence st, integer start_point=1, integer answer=GET_SHORT_ANSWER)`: Parst eine Textdarstellung eines Euphoria-Objekts aus einem String.
  * `public function defaulted_value(object st, object def, integer start_point=1)`: Parst ein Objekt aus einem String und liefert bei Syntaxfehlern einen Vorgabewert.

#### `std/pretty.e` (Namespace: `pretty`)

* **Zweck:** Strukturierte, hierarchisch eingerückte Textausgabe und String-Formatierung beliebig komplex verschachtelter Sequenzen.
* **Öffentliche Funktionen & Prozeduren (2):**
  * `public procedure pretty_print(integer fn, object x, sequence options = PRETTY_DEFAULT )`: Gibt eine Sequenz hierarchisch formatiert mit Einrückungen auf einem Kanal aus.
  * `public function pretty_sprint(object x, sequence options = PRETTY_DEFAULT )`: Formatiert eine Sequenz hierarchisch in einen lesbaren String.

---

### 2.8.3 Textverarbeitung, Unicode & Regex

#### `std/text.e` (Namespace: `text`)

* **Zweck:** Erweiterte String- und Textmanipulation: Whitespace-Trimming (`trim`), Auffüllen (`pad_head`, `pad_tail`), Groß-/Kleinschreibung und Formatierung.
* **Öffentliche Funktionen & Prozeduren (15):**
  * `public function sprint(object x)`: Formatiert beliebige Euphoria-Objekte in ihre String-Darstellung.
  * `public function trim_head(sequence source, object what=" \t\r\n", integer ret_index = 0)`: Entfernt führende Whitespace-Zeichen am Anfang eines Strings.
  * `public function trim_tail(sequence source, object what=" \t\r\n", integer ret_index = 0)`: Entfernt nachfolgende Whitespace-Zeichen am Ende eines Strings.
  * `public function trim(sequence source, object what=" \t\r\n", integer ret_index = 0)`: Entfernt führende und nachfolgende Leerzeichen/Tabs/Zeilenumbrüche aus einem String.
  * `public procedure set_encoding_properties(sequence en = "", sequence lc = "", sequence uc = "")`: Konfiguriert die Zeichenkodierungsattribute für String-Operationen.
  * `public function get_encoding_properties( )`: Liest die aktuellen Zeichenkodierungseinstellungen aus.
  * `public function lower(object x)`: Wandelt alle Großbuchstaben in einem String in Kleinbuchstaben um.
  * `public function upper(object x)`: Wandelt alle Kleinbuchstaben in einem String in Großbuchstaben um.
  * `public function proper(sequence x)`: Formatiert Text in Groß-/Kleinschreibung nach Titelschriftart (Capitalize).
  * `public function keyvalues(sequence source, object pair_delim = ";,", object kv_delim = ":=", object quotes = "\"'`", object whitespace = " \t\n\r", integer haskeys = 1)`: Zerlegt eine Sequenz von `key=value`-Zeilen in eine Liste von Wertepaaren.
  * `public function escape(sequence s, sequence what="\"")`: Maskiert Steuerzeichen in einem String für Literale.
  * `public function quote( sequence text_in, object quote_pair = {"\"", "\""}, integer esc = -1, t_text sp = "" )`: Setzt einen String in Anführungszeichen und maskiert Sonderzeichen.
  * `public function dequote(sequence text_in, object quote_pairs = {{"\"", "\""}}, integer esc = -1)`: Entfernt umschließende Anführungszeichen und demaskiert Escape-Sequenzen.
  * `public function format(sequence format_pattern, object arg_list = {})`: Formatiert Werte anhand von Platzhalter-Vorlagen (Template-String).
  * `public function wrap(sequence content, integer width = 78, sequence wrap_with = "\n", sequence wrap_at = " \t")`: Führt einen automatischen Zeilenumbruch (Word Wrap) für Fließtext durch.

#### `std/utf8.e` (Namespace: `utf8`)

* **Zweck:** Native Java 25 UTF-8 Unicode-Engine: Codepoint-Validierung, Unicode-Zeichenkettenlänge, zeichenweises Slicing und Zeichensatzkonvertierungen.
* **Öffentliche Funktionen & Prozeduren (16):**
  * `public function valid(sequence s)`: Prüft, ob eine Sequenz von Bytes eine valide UTF-8 kodierte Zeichenfolge darstellt.
  * `public function len(sequence s)`: Gibt die tatsächliche Anzahl der Unicode-Codepoints (Zeichen) in einem UTF-8-String zurück.
  * `public function char_at(sequence s, integer idx)`: Liefert den Unicode-Codepoint am 1-basierten Zeichenindex.
  * `public function slice(sequence s, integer start_cp, integer end_cp)`: Schneidet einen Teilbereich eines UTF-8-Strings basierend auf Codepoint-Grenzen aus.
  * `public function to_codepoints(sequence s)`: Konvertiert einen UTF-8 Byte-String in eine Sequenz von 32-Bit Unicode-Codepoints.
  * `public function from_codepoints(object cp_seq)`: Erzeugt einen validen UTF-8 kodierten Byte-String aus einer Liste von Unicode-Codepoints.
  * `public function upper(sequence s)`: Wandelt UTF-8 Strings unter voller Beachtung internationaler Unicode-Regeln in Großbuchstaben um.
  * `public function lower(sequence s)`: Wandelt UTF-8 Strings unter voller Beachtung internationaler Unicode-Regeln in Kleinbuchstaben um.
  * `public function find(sequence needle, sequence haystack, integer start_cp = 1)`: Findet das erste Vorkommen eines Zeichens in einem UTF-8 String.
  * `public function byte_length(sequence s)`: Gibt die Rohgröße eines UTF-8 Strings in Bytes zurück.
  * `public function strip_bom(sequence s)`: Entfernt das UTF-8 Byte Order Mark (BOM), falls am Anfang vorhanden.
  * `public function getc_utf8(integer fn)`: Liest das nächste vollständige UTF-8-Zeichen als String aus einer Datei.
  * `public function getc_codepoint(integer fn)`: Liest das nächste Unicode-Zeichen als 32-Bit-Ganzzahl aus einer Datei.
  * `public function read_file(sequence path, integer remove_bom = 1)`: Liest eine UTF-8 Textdatei vollständig unter automatischer BOM-Bereinigung.
  * `public function read_lines(sequence path, integer remove_bom = 1)`: Liest eine UTF-8 Textdatei zeilenweise als Unicode-Strings ein.
  * `public function write_file(sequence path, sequence content, integer add_bom = 0)`: Schreibt eine Unicode-Zeichenkette als valides UTF-8 in eine Datei.

#### `std/regex.e` (Namespace: `regex`)

* **Zweck:** Reguläre Ausdrücke (Perl- und Java-kompatibel): Kompilierung, Pattern-Matching, Suchen, Ersetzen und Token-Splitting.
* **Öffentliche Funktionen & Prozeduren (17):**
  * `public function option_spec_to_string(option_spec o)`: Formatiert Regex-Kompilierungsoptionen als lesbaren String.
  * `public function error_to_string(integer i)`: Übersetzt einen internen Regex-Fehlercode in eine verständliche Fehlermeldung.
  * `public function new(string pattern, option_spec options=DEFAULT)`: Kompiliert einen regulären Ausdruck mit optionalen Flags (z. B. Case-Insensitive).
  * `public function error_message(object re)`: Liefert die textuelle Beschreibung des letzten Regex-Kompilierungsfehlers.
  * `public function escape(string s)`: Maskiert alle regulären Metazeichen in einem Suchstring für Literalsuchen.
  * `public function get_ovector_size(regex ex, integer maxsize=0)`: Gibt die interne Puffergröße für Treffergruppen zurück.
  * `public function find(regex re, string haystack, integer from=1, option_spec options=DEFAULT, integer size = get_ovector_size(re, 30))`: Findet das erste Vorkommen eines Regex-Musters in einer Zeichenkette.
  * `public function find_all(regex re, string haystack, integer from=1, option_spec options=DEFAULT, integer size = get_ovector_size(re, 30))`: Findet alle nicht-überlappenden Treffer eines Musters in einem String.
  * `public function has_match(regex re, string haystack, integer from=1, option_spec options=DEFAULT)`: Prüft schnell, ob ein regulärer Ausdruck im Zieltext mindestens einen Treffer erzielt.
  * `public function is_match(regex re, string haystack, integer from=1, option_spec options=DEFAULT)`: Prüft, ob der reguläre Ausdruck den gesamten Zieltext exakt matcht.
  * `public function matches(regex re, string haystack, integer from=1, option_spec options=DEFAULT)`: Extrahiert alle Capture-Gruppen des ersten Treffers als Sequenz.
  * `public function all_matches(regex re, string haystack, integer from=1, option_spec options=DEFAULT)`: Extrahiert alle Capture-Gruppen aller Treffer im Zielstring.
  * `public function split(regex re, string text, integer from=1, option_spec options=DEFAULT)`: Zerlegt einen String an Treffern des regulären Ausdrucks in Teilstrings.
  * `public function split_limit(regex re, string text, integer limit=0, integer from=1, option_spec options=DEFAULT)`: Zerlegt einen String anhand eines Musters bis zu einer maximalen Anzahl an Teilstrings.
  * `public function find_replace(regex ex, string text, sequence replacement, integer from=1, option_spec options=DEFAULT)`: Ersetzt alle Vorkommen eines Musters durch einen Ersatzstring.
  * `public function find_replace_limit(regex ex, string text, sequence replacement, integer limit, integer from=1, option_spec options=DEFAULT)`: Ersetzt maximal N Vorkommen eines Regex-Musters.
  * `public function find_replace_callback(regex ex, string text, integer rid, integer limit=0, integer from=1, option_spec options=DEFAULT)`: Ersetzt Treffer dynamisch durch den Rückgabewert einer benutzerdefinierten Callback-Funktion.

#### `std/wildcard.e` (Namespace: `wildcard`)

* **Zweck:** Einfacher Wildcard-Musterabgleich (`*` und `?`) für Dateinamen, Pfade und Filterstrings.
* **Öffentliche Funktionen & Prozeduren (1):**
  * `public function is_match(sequence pattern, sequence string)`: Prüft, ob eine Zeichenkette einem Wildcard-Muster mit `*` und `?` entspricht.

#### `std/base64.e` (Namespace: `base64`)

* **Zweck:** RFC 4648-konforme Base64-Kodierung und -Dekodierung für Binärdaten, Strings und Dokumente mit optionalem Zeilenumbruch.
* **Öffentliche Funktionen & Prozeduren (2):**
  * `public function encode(sequence in, integer wrap_column = 0)`: Kodiert eine Sequenz von Bytes in einen RFC 4648 Base64-String (optional mit Zeilenumbruch).
  * `public function decode(sequence in)`: Dekodiert einen Base64-String zurück in die ursprünglichen Binärdaten oder Text.

#### `std/convert.e` (Namespace: `convert`)

* **Zweck:** Konvertierung zwischen Datentypen: Integers zu Bytes/Bits, IEEE 754 Floats (32/64/80 Bit), Hexadezimalstrings und Zahlenformate.
* **Öffentliche Funktionen & Prozeduren (15):**
  * `public function int_to_bytes(atom x, integer size = 4 )`: Zerlegt eine Ganzzahl in eine Sequenz von 4 oder 8 Bytes (Little-Endian).
  * `public function bytes_to_int(sequence s)`: Setzt eine Byte-Sequenz zu einer vorzeichenbehafteten Ganzzahl zusammen.
  * `public function int_to_bits(atom x, integer nbits = 32)`: Wandelt eine Ganzzahl in eine Sequenz binärer Bits (0 und 1) um.
  * `public function bits_to_int(sequence bits)`: Wandelt eine Bitsequenz zurück in eine Ganzzahl.
  * `public function atom_to_float64(atom a)`: Konvertiert eine Zahl in eine 8-Byte IEEE 754 Double-Precision Sequenz.
  * `public function atom_to_float80(atom a)`: Konvertiert eine Zahl in eine 10-Byte Extended-Precision Sequenz.
  * `public function float80_to_atom( sequence bytes )`: Liest ein Atom aus einer 10-Byte Fließkommadarstellung.
  * `public function atom_to_float32(atom a)`: Konvertiert eine Zahl in eine 4-Byte IEEE 754 Single-Precision Sequenz.
  * `public function float64_to_atom(sequence_8 ieee64)`: Liest ein Atom aus einer 8-Byte IEEE 754 Sequenz.
  * `public function float32_to_atom(sequence_4 ieee32)`: Liest ein Atom aus einer 4-Byte IEEE 754 Sequenz.
  * `public function hex_text(sequence text)`: Konvertiert eine Zahl in eine formatierte Hexadezimal-Zeichenkette.
  * `public function set_decimal_mark(integer new_mark)`: Konfiguriert das Dezimaltrennzeichen (Punkt oder Komma).
  * `public function to_number( sequence text_in, integer return_bad_pos = 0)`: Parst einen String in ein Atom oder Integer.
  * `public function to_integer(object data_in, integer def_value = 0)`: Konvertiert ein Objekt sicher in einen Integer-Wert.
  * `public function to_string(object data_in, integer string_quote = 0, integer embed_string_quote = '"')`: Wandelt beliebige Datenstrukturen in eine formatierte Stringdarstellung um.

#### `std/scinot.e` (Namespace: `scinot`)

* **Zweck:** Wissenschaftliche Fließkommanotation: Konvertierung von Exponentialstrings (`1.23e-04`) in Atome und umgekehrt.
* **Öffentliche Funktionen & Prozeduren (4):**
  * `public function bits_to_bytes( sequence bits )`: Konvertiert eine Bit-Sequenz in Byte-Werte.
  * `public function bytes_to_bits( sequence bytes )`: Zerlegt Bytes in einzelne Bits.
  * `public function scientific_to_float( sequence s, floating_point fp = NATIVE )`: Parst einen wissenschaftlich notierten String in eine IEEE-Float-Sequenz.
  * `public function scientific_to_atom( sequence s, floating_point fp = NATIVE )`: Konvertiert einen Exponentialstring (`1.23e-4`) in ein numerisches Atom.

---

### 2.8.4 Mathematik, Statistik & Zufall

#### `std/math.e` (Namespace: `math`)

* **Zweck:** Umfassende mathematische Funktionen: Trigonometrie, Hyperbelfunktionen, Logarithmen, Wurzeln, Rundungen, Modulo, GCD und LCM.
* **Öffentliche Funktionen & Prozeduren (38):**
  * `public function abs(object a)`: Berechnet den absoluten Betrag (Betragswert) einer Zahl oder Sequenz.
  * `public function sign(object a)`: Liefert das Vorzeichen einer Zahl (-1 bei negativ, 0 bei null, +1 bei positiv).
  * `public function larger_of(object objA, object objB)`: Liefert den größeren von zwei Werten.
  * `public function smaller_of(object objA, object objB)`: Liefert den kleineren von zwei Werten.
  * `public function max(object a)`: Ermittelt den Maximalwert aus allen Elementen einer Sequenz.
  * `public function min(object a)`: Ermittelt den Minimalwert aus allen Elementen einer Sequenz.
  * `public function ensure_in_range(object item, sequence range_limits)`: Begrenzt einen Wert auf das geschlossene Intervall `[min, max]` (Clamp).
  * `public function ensure_in_list(object item, sequence list, integer default=1)`: Stellt sicher, dass ein Wert in einer erlaubten Liste vorkommt.
  * `public function mod(object x, object y)`: Berechnet den Divisionsrest nach mathematischer Definition (Modulo).
  * `public function trunc(object x)`: Schneidet die Nachkommastellen einer Zahl ab (Rundung Richtung Null).
  * `public function frac(object x)`: Liefert den Nachkommateil einer Fließkommazahl.
  * `public function intdiv(object a, object b)`: Führt eine ganzzahlige Division (Integer-Division) durch.
  * `public function ceil(object a)`: Rundet eine Zahl auf die nächsthöhere Ganzzahl auf.
  * `public function round(object a, object precision=1)`: Rundet eine Fließkommazahl kaufmännisch auf die angegebene Anzahl an Dezimalstellen.
  * `public function arccos(trig_range x)`: Alias für `acos` – berechnet den Arkuskosinus.
  * `public function arcsin(trig_range x)`: Alias für `asin` – berechnet den Arkussinus.
  * `public function atan2(atom y, atom x)`: Berechnet den vier-quadranten Arkustangens von y und x.
  * `public function rad2deg (object x)`: Rechnet Bogenmaß (Radiant) in Gradmaße um.
  * `public function deg2rad (object x)`: Rechnet Gradmaße in Bogenmaß (Radiant) um.
  * `public function log10(object x1)`: Berechnet den dekadischen Logarithmus (Basis 10).
  * `public function exp(atom x)`: Berechnet die Exponentialfunktion e^x.
  * `public function fib(integer i)`: Berechnet die n-te Fibonacci-Zahl.
  * `public function cosh(object a)`: Berechnet den Kosinus Hyperbolicus.
  * `public function sinh(object a)`: Berechnet den Sinus Hyperbolicus.
  * `public function tanh(object a)`: Berechnet den Tangens Hyperbolicus.
  * `public function arcsinh(object a)`: Alias für `asinh` – berechnet den Areal-Sinus Hyperbolicus.
  * `public function arccosh(not_below_1 a)`: Alias für `acosh` – berechnet den Areal-Kosinus Hyperbolicus.
  * `public function arctanh(abs_below_1 a)`: Alias für `atanh` – berechnet den Areal-Tangens Hyperbolicus.
  * `public function sum(object a)`: Berechnet die Summe aller Elemente in einer Sequenz.
  * `public function product(object a)`: Berechnet das Produkt aller Elemente in einer Sequenz.
  * `public function or_all (object a)`: Führt eine bitweise ODER-Verknüpfung über alle Elemente einer Sequenz aus.
  * `public function shift_bits(object source_number, integer shift_distance)`: Verschiebt die Bits einer Zahl um eine Anzahl an Positionen nach links oder rechts.
  * `public function rotate_bits(object source_number, integer shift_distance)`: Rotiert die Bits einer Zahl zyklisch.
  * `public function gcd(atom p, atom q)`: Berechnet den größten gemeinsamen Teiler (ggT) zweier Zahlen.
  * `public function approx(object p, object q, atom epsilon = 0.005)`: Prüft zwei Zahlen auf approximative Gleichheit innerhalb einer Toleranz epsilon.
  * `public function powof2(object p)`: Prüft, ob eine Ganzzahl eine Zweierpotenz (2^k) ist.
  * `public function is_even(integer test_integer)`: Prüft, ob eine Ganzzahl gerade ist (1 = ja, 0 = ungerade).
  * `public function is_even_obj(object test_object)`: Prüft für alle Elemente eines Objekts/Sequenz, ob sie gerade Ganzzahlen sind.

#### `std/mathcons.e` (Namespace: `mathcons`)

* **Zweck:** Mathematische Naturkonstanten und Grenzen für wissenschaftliche Berechnungen.
* **Hinweis & Wichtige Konstanten:** Definiert Standardkonstanten: `PI`, `HALFPI`, `QUARTPI`, `TWOPI`, `E`, `SQRT2`, `SQRT3`, `LN2`, `LN10`, `DEG_TO_RAD`, `RAD_TO_DEG`. Enthält keine Routinen, sondern ausschließlich typisierte Konstanten.

#### `std/stats.e` (Namespace: `stats`)

* **Zweck:** Statistische Auswertungsroutinen: Mittelwert, Median, Modus, Varianz, Standardabweichung, Minimum/Maximum und Perzentile.
* **Öffentliche Funktionen & Prozeduren (20):**
  * `public function small(sequence data_set, integer ordinal_idx)`: Ermittelt das k-t-kleinste Element einer Zahlenfolge.
  * `public function largest(object data_set)`: Ermittelt die k größten Werte einer Sequenz.
  * `public function smallest(object data_set)`: Ermittelt die k kleinsten Werte einer Sequenz.
  * `public function range(object data_set)`: Berechnet die Spannweite (Differenz zwischen Maximum und Minimum).
  * `public function stdev(sequence data_set, object subseq_opt = ST_ALLNUM, integer population_type = ST_SAMPLE)`: Berechnet die Stichproben-Standardabweichung einer Messreihe.
  * `public function avedev(sequence data_set, object subseq_opt = ST_ALLNUM, integer population_type = ST_SAMPLE)`: Berechnet die mittlere absolute Abweichung vom Mittelwert.
  * `public function sum(object data_set, object subseq_opt = ST_ALLNUM)`: Berechnet die Summe aller Elemente einer statistischen Reihe.
  * `public function count(object data_set, object subseq_opt = ST_ALLNUM)`: Zählt die Anzahl gültiger numerischer Werte in einer Sequenz.
  * `public function average(object data_set, object subseq_opt = ST_ALLNUM)`: Berechnet das arithmetische Mittel aller Zahlen.
  * `public function geomean(object data_set, object subseq_opt = ST_ALLNUM)`: Berechnet das geometrische Mittel einer Stichprobe.
  * `public function harmean(sequence data_set, object subseq_opt = ST_ALLNUM)`: Berechnet das harmonische Mittel einer Stichprobe.
  * `public function movavg(object data_set, object period_delta)`: Berechnet den gleitenden Durchschnitt über ein Zeitfenster.
  * `public function emovavg(object data_set, atom smoothing_factor)`: Berechnet den exponentiell geglätteten gleitenden Durchschnitt.
  * `public function median(object data_set, object subseq_opt = ST_ALLNUM)`: Ermittelt den Median (Zentralwert) einer sortierten Datenreihe.
  * `public function raw_frequency(object data_set, object subseq_opt = ST_ALLNUM)`: Erstellt eine Häufigkeitstabelle der in der Sequenz vorkommenden Werte.
  * `public function mode(sequence data_set, object subseq_opt = ST_ALLNUM)`: Ermittelt den Modalwert (häufigsten Wert) einer Datenreihe.
  * `public function central_moment(sequence data_set, object datum, integer order_mag = 1, object subseq_opt = ST_ALLNUM)`: Berechnet das k-te zentrale Moment einer Verteilung.
  * `public function sum_central_moments(object data_set, integer order_mag = 1, object subseq_opt = ST_ALLNUM)`: Berechnet die Summe zentraler Momente.
  * `public function skewness(object data_set, object subseq_opt = ST_ALLNUM)`: Berechnet die Schiefe einer statistischen Verteilung.
  * `public function kurtosis(object data_set, object subseq_opt = ST_ALLNUM)`: Berechnet die Wölbung (Kurtosis) einer Verteilung.

#### `std/rand.e` (Namespace: `random`)

* **Zweck:** Zufallszahlengeneratoren: Pseudozufall, kryptographisch sichere Zufallsfolgen, Bereichsauswahl und Array-Permutationen.
* **Öffentliche Funktionen & Prozeduren (8):**
  * `public function rand_range(atom lo, atom hi)`: Erzeugt eine gleichverteilte Zufalls-Ganzzahl im geschlossenen Bereich `[min, max]`.
  * `public function rnd()`: Erzeugt eine gleichverteilte Zufallszahl als Atom zwischen 0.0 und 1.0.
  * `public function rnd_1()`: Erzeugt eine Zufalls-Gleitkommazahl.
  * `public procedure set_rand(object seed)`: Initialisiert den Zufallszahlengenerator mit einem festen Seed-Wert.
  * `public function get_rand()`: Liest den aktuellen internen Seed-Zustand des Zufallsgenerators aus.
  * `public function chance(atom my_limit, atom top_limit = 100)`: Liefert mit der Wahrscheinlichkeit `p` den Wert 1, andernfalls 0.
  * `public function roll(object desired, integer sides = 6)`: Simuliert das Werfen mehrerer Würfel (z. B. `3d6`).
  * `public function sample(sequence population, integer sample_size, integer sampling_method = 0)`: Zieht eine zufällige Stichprobe von Elementen aus einer Sequenz.

---

### 2.8.5 Datum, Uhrzeit & Kalender

#### `std/datetime.e` (Namespace: `datetime`)

* **Zweck:** Umfassendes Datums- und Zeitmodul: Zeitstempel (`now`), ISO 8601-Formatierung, Datumsarithmetik (`add`, `subtract`), Differenzen und Zeitzonen.
* **Öffentliche Funktionen & Prozeduren (17):**
  * `public function from_date(sequence src)`: Konvertiert eine von der Built-in-Funktion `date()` zurückgegebene Sequenz in ein datetime-Objekt.
  * `public function now()`: Erzeugt ein neues datetime-Objekt, initialisiert mit aktuellem lokalem Datum und Uhrzeit.
  * `public function now_gmt()`: Erzeugt ein neues datetime-Objekt in koordinierter Weltzeit (GMT/UTC).
  * `public function new(integer year=0, integer month=0, integer day=0, integer hour=0, integer minute=0, atom second=0)`: Erstellt ein neues datetime-Objekt aus den angegebenen Jahres-, Monats-, Tages- und Zeitwerten.
  * `public function new_time(integer hour, integer minute, atom second)`: Erstellt ein Zeitobjekt mit den angegebenen Stunden, Minuten und Sekunden.
  * `public function weeks_day(datetime dt)`: Liefert den Wochentag (1 = Sonntag bis 7 = Samstag) für das gegebene Datum.
  * `public function years_day(datetime dt)`: Liefert den Tag des Jahres (1 bis 366).
  * `public function is_leap_year(datetime dt)`: Prüft, ob das Jahr des Datums ein Schaltjahr ist (1 = ja, 0 = nein).
  * `public function days_in_month(datetime dt)`: Gibt die Anzahl der Tage des Monats unter Berücksichtigung von Schaltjahren zurück.
  * `public function days_in_year(datetime dt)`: Gibt die Gesamtanzahl der Tage im Jahr (365 oder 366) zurück.
  * `public function to_unix(datetime dt)`: Konvertiert ein datetime-Objekt in einen Unix-Timestamp (Sekunden seit 1970).
  * `public function from_unix(atom unix)`: Konvertiert einen Unix-Timestamp in ein reguläres datetime-Objekt.
  * `public function format(datetime d, sequence pattern = "%Y-%m-%d %H:%M:%S")`: Formatiert ein Datum gemäß dem angegebenen Formatmuster (z. B. `%Y-%m-%d %H:%M:%S`).
  * `public function parse(sequence val, sequence fmt="%Y-%m-%d %H:%M:%S", integer yylower = -80)`: Parst einen formatierten Datumsstring anhand einer Mustervorlage in ein datetime-Objekt.
  * `public function add(datetime dt, object qty, integer interval)`: Addiert eine Zeitspanne (Tage, Stunden, Minuten, Sekunden) zu einem Datum hinzu.
  * `public function subtract(datetime dt, atom qty, integer interval)`: Subtrahiert eine Zeitspanne von einem Datum.
  * `public function diff(datetime dt1, datetime dt2)`: Berechnet die Zeitdifferenz zwischen zwei Zeitpunkten in Sekunden.

---

### 2.8.6 Netzwerk, Internet, DNS & URLs

#### `std/socket.e` (Namespace: `sockets`)

* **Zweck:** Dual-Stack IPv4/IPv6 Socket-API: Erstellung von TCP/UDP Server- und Client-Sockets, non-blocking I/O, Multiplexing (`select`) und Timeouts.
* **Öffentliche Funktionen & Prozeduren (18):**
  * `public function error_code()`: Liefert den letzten socket-spezifischen Fehlercode.
  * `public function create(integer family, integer sock_type, integer protocol)`: Erstellt einen neuen Socket (AF_INET/AF_INET6, SOCK_STREAM/SOCK_DGRAM).
  * `public function close(socket sock)`: Schließt einen offenen Socket.
  * `public function shutdown(socket sock, atom method=SD_BOTH)`: Beendet selektiv das Senden, Empfangen oder beides auf einem Socket.
  * `public function select(object sockets_read, object sockets_write, object sockets_err, integer timeout=0, integer timeout_micro=0)`: Überwacht mehrere Sockets auf Lese-, Schreib- oder Fehlerbereitschaft mit Timeout.
  * `public function send(socket sock, sequence data, atom flags=0)`: Sendet Daten über eine bestehende Stream-Socketverbindung.
  * `public function receive(socket sock, atom flags=0)`: Liest Daten aus einem verbundenen Socket mit Timeout.
  * `public function get_option(socket sock, integer level, integer optname)`: Liest Socket-Optionen (z. B. SO_REUSEADDR, SO_TIMEOUT) aus.
  * `public function set_option(socket sock, integer level, integer optname, object val)`: Konfiguriert Socket-Optionen am Socket-Handle.
  * `public function connect(socket sock, sequence address, integer port=-1)`: Stellt eine ausgehende Verbindung zu einem Host und Port her.
  * `public function bind(socket sock, sequence address, integer port=-1)`: Bindet einen Server-Socket an eine lokale IP-Adresse und einen Port.
  * `public function listen(socket sock, integer backlog)`: Versetzt einen Socket in den passiven Abhörmodus für eingehende Clientverbindungen.
  * `public function accept(socket sock)`: Nimmt eine eingehende Client-Verbindung an und liefert den Client-Socket zurück.
  * `public function send_to(socket sock, sequence data, sequence address, integer port=-1, atom flags=0)`: Sendet ein UDP-Datagramm an eine angegebene Zieladresse und Port.
  * `public function receive_from(socket sock, atom flags=0)`: Empfängt ein UDP-Datagramm inklusive Absenderadresse.
  * `public function service_by_name(sequence name, object protocol=0)`: Ermittelt die Portnummer zu einem Dienstnamen (z. B. `http` -> 80).
  * `public function service_by_port(integer port, object protocol=0)`: Ermittelt den Dienstnamen zu einer Portnummer.
  * `public function info(integer Type)`: Liefert Status- und Verbindungsinformationen zu einem Socket.

#### `std/http.e` (Namespace: `http`)

* **Zweck:** Hochmoderner HTTP/HTTPS Client & Server mit Virtual Threads: REST-Anfragen (GET, POST, PUT, DELETE), SSL/TLS, Header, Query-Params und Multithreading.
* **Öffentliche Funktionen & Prozeduren (20):**
  * `public function request(sequence method, sequence url, sequence body = "", sequence headers = {}, integer timeout_ms = 10000, integer verify_ssl = 1)`: Führt einen allgemeinen HTTP-Request mit frei wählbarer Methode, Headern und Body aus.
  * `public function get(sequence url, sequence headers = {}, integer verify_ssl = 1)`: Sendet einen HTTP-GET Request an eine URL und liefert Statuscode, Header und Body zurück.
  * `public function post(sequence url, sequence body, sequence headers = {}, integer verify_ssl = 1)`: Sendet einen HTTP-POST Request mit Request-Body an eine URL.
  * `public function post_json(sequence url, sequence json_body, sequence headers = {}, integer verify_ssl = 1)`: Sendet ein JSON-Objekt mit passendem `Content-Type: application/json` Header per POST.
  * `public function put(sequence url, sequence body, sequence headers = {}, integer verify_ssl = 1)`: Führt einen HTTP-PUT Request zur Ressourcenaktualisierung aus.
  * `public function delete_req(sequence url, sequence headers = {}, integer verify_ssl = 1)`: Führt einen HTTP-DELETE Request zum Löschen einer Ressource aus.
  * `public function header_get(sequence headers, sequence name, sequence default_val = "")`: Liest den Wert eines bestimmten Headers aus einer Response-Header-Sequenz.
  * `public function server_create(sequence host = "127.0.0.1", integer port = 8080)`: Erstellt einen neuen HTTP-Server auf einem angegebenen TCP-Port.
  * `public function server_create_tls(sequence host, integer port, sequence cert_pem, sequence key_pem)`: Erstellt einen verschlüsselten HTTPS-Server mit SSL/TLS Zertifikaten.
  * `public procedure route(integer srv_id, sequence method, sequence path, integer handler_rid)`: Registriert eine URL-Route und Methode mit einer zugehörigen Handler-Funktion.
  * `public procedure clear_routes(integer srv_id = 0)`: Entfernt alle registrierten Routen vom HTTP-Server.
  * `public function response(integer status, sequence body, sequence content_type = "text/plain; charset=utf-8", sequence extra_headers = {})`: Erzeugt eine standardisierte HTTP-Antwort mit Statuscode, Content-Type und Body.
  * `public function response_json(integer status, sequence json_body, sequence extra_headers = {})`: Erzeugt eine HTTP-Antwort mit serialisiertem JSON-Inhalt und korrektem MIME-Type.
  * `public function response_html(integer status, sequence html_body, sequence extra_headers = {})`: Erzeugt eine HTML-Antwort mit `text/html; charset=utf-8` Header.
  * `public function accept_request(integer srv_id, integer timeout_ms = 5000)`: Nimmt eine eingehende HTTP-Anfrage auf dem Server-Socket entgegen.
  * `public function reply(integer conn_id, sequence resp)`: Sendet eine HTTP-Antwort zurück an den anfragenden Client.
  * `public function handle_one(integer srv_id, integer timeout_ms = 5000)`: Bearbeitet eine einzelne Client-Anfrage auf einem Worker-Thread.
  * `public procedure serve_forever(integer srv_id)`: Startet die Hauptschleife des HTTP-Servers und bedient Anfragen blockierend.
  * `public function server_background(integer srv_id, integer max_requests = 0)`: Startet den HTTP-Server als asynchronen Virtual-Thread-Hintergrunddienst.
  * `public function server_close(integer srv_id, integer bg_pid = 0)`: Fährt den HTTP-Server kontrolliert herunter und schließt den Port.

#### `std/net/dns.e` (Namespace: `dns`)

* **Zweck:** DNS-Namensauflösung: Vorwärts- und Rückwärtsauflösung von Hostnamen und IP-Adressen (IPv4 und IPv6).
* **Öffentliche Funktionen & Prozeduren (2):**
  * `public function host_by_name(sequence name)`: Löst einen Hostnamen (Domain) in seine zugehörigen IPv4/IPv6-Adressen auf.
  * `public function host_by_addr(sequence address)`: Führt einen Reverse-DNS-Lookup durch, um den Hostnamen zu einer IP zu ermitteln.

#### `std/net/url.e` (Namespace: `url`)

* **Zweck:** URL-Verarbeitung nach RFC 3986: Zerlegung in Schema, Host, Port, Pfad, Query-Parameter und URL-Encoding/-Decoding.
* **Öffentliche Funktionen & Prozeduren (4):**
  * `public function parse_querystring(object query_string)`: Parst einen URL-Query-String (`a=1&b=2`) in eine Key-Value-Map/Sequenz.
  * `public function parse(sequence url, integer querystring_also=0)`: Zerlegt eine URL nach RFC 3986 in Protokoll, Benutzer, Host, Port, Pfad und Query.
  * `public function encode(sequence what, sequence spacecode="+")`: Enkodiert Sonderzeichen in einer URL gemäß URL-Percent-Encoding.
  * `public function decode(sequence what)`: Dekodiert URL-Percent-Sequenzen (`%20` -> Leerzeichen) zurück in Klartext.

#### `std/net/common.e` (Namespace: `common`)

* **Zweck:** Gemeinsame Netzwerk-Hilfsfunktionen: Validierung von IP-Adressen, Socket-Hilfskonstanten und Adressformate.
* **Öffentliche Funktionen & Prozeduren (3):**
  * `public function is_inetaddr(sequence address)`: Prüft, ob ein String eine wohlgeformte IPv4- oder IPv6-Adresse ist.
  * `public function parse_ip_address(sequence address, integer port = -1)`: Zerlegt eine textuelle IP-Adresse in ihre numerischen Komponenten.
  * `public function parse_url(sequence url)`: Allgemeines Parsing und Validierung von Netzwerk-Adressen.

---

### 2.8.7 Datenformate, XML, JSON & Datenbanken

#### `std/json.e` (Namespace: `json`)

* **Zweck:** Hochgeschwindigkeits-JSON-Parser, Builder und RFC 9535 JSONPath-Engine auf Basis von Jackson und Java 25.
* **Öffentliche Funktionen & Prozeduren (22):**
  * `public function null()`: Erzeugt einen typisierten JSON-Null-Wert (`JSON_NULL`).
  * `public function bool(integer b)`: Erzeugt einen typisierten JSON-Boolean-Wert (`JSON_TRUE` oder `JSON_FALSE`).
  * `public function str(sequence s)`: Erzeugt einen expliziten typisierten JSON-String.
  * `public function array(sequence items = {})`: Erzeugt ein typisiertes JSON-Array aus einer Sequenz von Elementen.
  * `public function object_new(sequence pairs = {})`: Erzeugt ein neues JSON-Objekt aus Schlüssel-Wert-Paaren.
  * `public function type_of(object v)`: Ermittelt den JSON-Knotentyp eines Objekts (`JSON_OBJECT`, `JSON_ARRAY`, etc.).
  * `public function is_null(object v)`: Prüft, ob ein Objekt ein JSON-Null-Wert ist.
  * `public function is_bool(object v)`: Prüft, ob ein Objekt ein JSON-Boolean ist.
  * `public function is_object(object v)`: Prüft, ob ein Objekt ein JSON-Objekt (Map) ist.
  * `public function is_array(object v)`: Prüft, ob ein Objekt ein JSON-Array ist.
  * `public function unwrap(object v)`: Konvertiert ein internes JSON-Knotenobjekt rekursiv in native Euphoria-Datenstrukturen.
  * `public function parse(sequence json_str)`: Parst einen JSON-String in ein natives Euphoria-Objekt (Maps und Sequenzen).
  * `public function decode(sequence json_str)`: Dekodiert einen JSON-String (Alias für `parse`).
  * `public function stringify(object val, integer indent = 0)`: Serialisiert ein Euphoria-Objekt in einen kompakten oder eingerückten JSON-String.
  * `public function encode(object val, integer indent = 0)`: Serialisiert ein Euphoria-Objekt in einen JSON-String (Alias für `stringify`).
  * `public function get_node(object doc, object path, object default_val = 0)`: Liefert das rohe interne JSON-Knotenobjekt an einem Pfad.
  * `public function get(object doc, object path, object default_val = 0)`: Liest einen verschachtelten Wert über einen Schlüssel- oder Indexpfad aus dem JSON-Dokument.
  * `public function has(object doc, sequence path)`: Prüft, ob ein Schlüssel in einem JSON-Objekt existiert.
  * `public function set(sequence obj_doc, sequence key, object val)`: Setzt oder aktualisiert einen Wert in einem JSON-Objekt entlang eines Pfades.
  * `public function keys(object obj_doc)`: Liefert alle Schlüssel eines JSON-Objekts als Sequenz.
  * `public function size(object doc)`: Liefert die Anzahl der Einträge in einem JSON-Objekt oder -Array.
  * `public function jsonpath(object doc_or_str, sequence expr)`: Führt eine JSONPath-Abfrage auf dem Dokument aus (Alias für `json_path`).

#### `std/json_schema.e` (Namespace: `json_schema`)

* **Zweck:** Schema-Validierung von JSON-Dokumenten nach der Spezifikation JSON Schema Draft 2020-12 mit detaillierten Fehlerberichten.
* **Öffentliche Funktionen & Prozeduren (3):**
  * `public function validate(object instance_or_str, object schema_or_str)`: Validiert ein JSON-Dokument gegen ein JSON-Schema (Draft 2020-12).
  * `public function is_valid(object instance_or_str, object schema_or_str)`: Prüft, ob ein JSON-Dokument ein Schema erfüllt (1 = gültig, 0 = ungültig).
  * `public function format_errors(sequence validation_res)`: Formatiert alle Schema-Validierungsfehler als lesbare Fehlerliste.

#### `std/xml.e` (Namespace: `xml`)

* **Zweck:** W3C-konformer XML DOM-Parser, programmatischer Element-Builder, W3C XPath 1.0 Abfrage-Engine und XSD-Schema-Validierung.
* **Öffentliche Funktionen & Prozeduren (20):**
  * `public function parse(sequence xml_str)`: Parst einen XML-String in einen hierarchischen W3C XML-DOM-Knotenbaum.
  * `public function decode(sequence xml_str)`: Dekodiert einen XML-String in einen DOM-Baum (Alias für `parse`).
  * `public function element(sequence tag_name, sequence attrs = {}, sequence children = {}, sequence text_val = "")`: Erstellt programmatisch einen neuen XML-Elementknoten mit Tag, Attributen und Kindern.
  * `public function stringify(sequence node, integer indent = 0)`: Serialisiert einen DOM-Knotenbaum in wohlgeformten XML-Text (mit Einrückung).
  * `public function to_string(sequence node, integer indent = 0)`: Konvertiert einen DOM-Knoten in einen XML-String (Alias für `stringify`).
  * `public function is_element(object node)`: Prüft, ob ein Knoten ein XML-Element darstellt.
  * `public function tag(sequence node)`: Gibt den Elementnamen (Tag-Namen) eines XML-Knotens zurück.
  * `public function text(sequence node)`: Liest den aggregierten Textinhalt eines XML-Elements aus.
  * `public function attrs(sequence node)`: Liefert alle Attribute eines XML-Knotens als Sequenz von Key-Value-Paaren.
  * `public function children(sequence node)`: Gibt die Liste aller Kindknoten eines XML-Elements zurück.
  * `public function attr(sequence node, sequence name, sequence default_val = "")`: Liest den Wert eines bestimmten Attributs eines XML-Knotens aus.
  * `public function set_attr(sequence node, sequence name, sequence val)`: Setzt oder aktualisiert ein Attribut an einem XML-Elementknoten.
  * `public function add_child(sequence node, sequence child)`: Fügt einen Kindknoten an das Ende der Kindknotenliste eines XML-Elements an.
  * `public function find_all(sequence node, sequence tag_or_path)`: Findet alle direkten Kindelemente mit dem angegebenen Tag-Namen.
  * `public function find_first(sequence node, sequence tag_or_path, object default_val = 0)`: Findet das erste Kindelement mit dem angegebenen Tag-Namen.
  * `public function xpath(object node_or_xml, sequence xpath_expr)`: Wertet einen W3C XPath 1.0 Ausdruck auf dem DOM-Dokument aus und liefert Treffer.
  * `public function validate_xsd(object node_or_xml, sequence xsd_str)`: Validiert ein XML-Dokument gegen eine XSD-Schemadatei und liefert Fehlerdetails.
  * `public function is_valid_xsd(object node_or_xml, sequence xsd_str)`: Prüft, ob ein XML-Dokument valide bezüglich eines XSD-Schemas ist (1 = ja, 0 = nein).
  * `public function validate_relaxng(object node_or_xml, sequence rng_str)`: Validiert ein XML-Dokument gegen ein RelaxNG-Schema.
  * `public function is_valid_relaxng(object node_or_xml, sequence rng_str)`: Prüft, ob ein XML-Dokument gegen ein RelaxNG-Schema valide ist.

#### `std/sqlite.e` (Namespace: `sqlite`)

* **Zweck:** Integrierter SQLite 3 Datenbank-Treiber via JDBC: ACID-Transaktionen, parametrisierte Prepared Statements, Tabellen-Queries und DDL.
* **Öffentliche Funktionen & Prozeduren (15):**
  * `public function is_null(object val)`: Prüft, ob ein von SQLite zurückgegebener Feldwert ein SQL-NULL darstellt.
  * `public function open(sequence path = ":memory:")`: Öffnet eine SQLite 3 Datenbankdatei (oder `:memory:` für eine RAM-Datenbank).
  * `public function close(integer db_id)`: Schließt die SQLite-Datenbankverbindung und gibt alle Ressourcen frei.
  * `public function exec(integer db_id, sequence sql, sequence params = {})`: Führt ein parametrisiertes SQL-Kommando (INSERT, UPDATE, DELETE, DDL) aus.
  * `public function query_raw(integer db_id, sequence sql, sequence params = {})`: Führt eine SQL-Abfrage aus und liefert Spaltennamen und Rohdaten als Sequenz.
  * `public function query(integer db_id, sequence sql, sequence params = {})`: Führt eine SELECT-Abfrage mit Parametern aus und liefert alle Zeilen als Liste.
  * `public function query_one(integer db_id, sequence sql, sequence params = {}, object default_val = {})`: Liefert die erste Ergebniszeile einer SQL-Abfrage als Sequenz.
  * `public function query_value(integer db_id, sequence sql, sequence params = {}, object default_val = 0)`: Liefert den einzelnen Skalarwert der ersten Spalte der ersten Zeile.
  * `public function query_assoc(integer db_id, sequence sql, sequence params = {})`: Liefert Abfrageergebnisse als Sequenz von Key-Value-Maps (Spaltenname -> Wert).
  * `public function last_insert_id(integer db_id)`: Gibt die automatisch generierte Zeilen-ID (`ROWID`) des letzten INSERT-Befehls zurück.
  * `public function changes(integer db_id)`: Gibt die Anzahl der durch das letzte SQL-Statement betroffenen Zeilen zurück.
  * `public function errmsg(integer db_id = 0)`: Liefert die letzte Fehlermeldung der SQLite-Engine.
  * `public function begin(integer db_id)`: Startet eine neue Transaktion (`BEGIN TRANSACTION`).
  * `public function commit(integer db_id)`: Bestätigt die laufende Transaktion in der SQLite-Datenbank (`COMMIT`).
  * `public function rollback(integer db_id)`: Setzt die laufende Transaktion in der SQLite-Datenbank zurück (`ROLLBACK`).

#### `std/pgsql.e` (Namespace: `pgsql`)

* **Zweck:** Enterprise PostgreSQL Datenbank-Client via JDBC: Connection-Pooling, Prepared Statements, Transaktionsverwaltung und Datentypkonvertierung.
* **Öffentliche Funktionen & Prozeduren (19):**
  * `public function is_available()`: Prüft, ob der PostgreSQL-JDBC-Treiber im Classpath verfügbar ist.
  * `public function is_null(object val)`: Prüft, ob ein Spaltenwert SQL-NULL darstellt.
  * `public function open(sequence conninfo = "")`: Stellt eine JDBC-Verbindung zu einem PostgreSQL-Server her.
  * `public function connect(sequence conninfo = "")`: Verbindet zu einer PostgreSQL-Datenbank mit Verbindungsparametern.
  * `public function close(integer db_id)`: Schließt die PostgreSQL-Verbindung und gibt JDBC-Ressourcen frei.
  * `public function exec(integer db_id, sequence sql, sequence params = {})`: Führt ein parametrisiertes SQL-Kommando auf der PostgreSQL-Datenbank aus.
  * `public function query_raw(integer db_id, sequence sql, sequence params = {})`: Führt eine Rohdatenabfrage auf PostgreSQL aus.
  * `public function query(integer db_id, sequence sql, sequence params = {})`: Führt eine parametrisierte SELECT-Abfrage aus und liefert alle Zeilen als Sequenz.
  * `public function query_one(integer db_id, sequence sql, sequence params = {}, object default_val = {})`: Liefert die erste Zeile eines Abfrageergebnisses.
  * `public function query_value(integer db_id, sequence sql, sequence params = {}, object default_val = 0)`: Liefert den ersten Skalarwert der ersten Zeile.
  * `public function query_assoc(integer db_id, sequence sql, sequence params = {})`: Führt eine Abfrage aus und liefert Zeilen als Maps mit Spaltennamen als Schlüssel.
  * `public function changes(integer db_id)`: Liefert die Anzahl der geänderten Zeilen des letzten Kommandos.
  * `public function server_version(integer db_id)`: Liest die Versionszeichenkette des PostgreSQL-Datenbankservers aus.
  * `public function errmsg(integer db_id = 0)`: Gibt die letzte Fehlermeldung des PostgreSQL-Treibers zurück.
  * `public function escape_literal(integer db_id, sequence val)`: Maskiert ein String-Literal für die sichere SQL-Einbettung.
  * `public function escape_identifier(integer db_id, sequence ident)`: Maskiert einen SQL-Bezeichner (Tabellen-/Spaltenname).
  * `public function begin(integer db_id)`: Startet eine Transaktion auf der PostgreSQL-Verbindung.
  * `public function commit(integer db_id)`: Bestätigt die Transaktion auf der PostgreSQL-Verbindung (`COMMIT`).
  * `public function rollback(integer db_id)`: Verwirft die Transaktion auf der PostgreSQL-Verbindung (`ROLLBACK`).

---

### 2.8.8 Desktop-GUI & Web-Frontend Frameworks

#### `std/gui.e` (Namespace: `gui`)

* **Zweck:** Native Java Swing & FlatLaf Desktop-GUI Bibliothek: GTK+/Nord/Dark Themes, Subpixel-LCD Antialiasing, Widgets, Dialoge und Event-Listener.
* **Öffentliche Funktionen & Prozeduren (36):**
  * `public procedure init_gui()`: Initialisiert das Swing-Subsystem und setzt Optionen für Grafikbeschleunigung.
  * `public procedure set_theme(sequence theme_name)`: Wählt das globale Erscheinungsbild (`THEME_GTK`, `THEME_FLAT_LIGHT`, `THEME_FLAT_DARK`, `THEME_NORD`, `THEME_SOLARIZED`).
  * `public function window(sequence title = "Euphoria", integer width = 600, integer height = 400, integer on_close = CLOSE_ON_EXIT)`: Erstellt ein neues Hauptfenster (JFrame) mit Titel und optionaler Größe.
  * `public procedure show(atom widget)`: Macht ein Fenster oder Widget auf dem Bildschirm sichtbar.
  * `public procedure hide(atom widget)`: Blendet ein Fenster oder Widget aus.
  * `public procedure close_window(atom widget)`: Schließt und zerstört ein Fenster und gibt dessen Ressourcen frei.
  * `public procedure pack(atom win)`: Passt die Fenstergröße automatisch an die bevorzugte Größe der enthaltenen Widgets an.
  * `public function button(sequence text, integer on_click_rid = -1)`: Erstellt einen Druckknopf (JButton) mit Text und optionalem Klick-Handler.
  * `public procedure on_click(atom widget, integer on_click_rid)`: Verknüpft eine Routine-ID als Klick-Ereignis-Handler mit einem Button oder Widget.
  * `public function text_label(sequence text = "", integer align = ALIGN_LEFT)`: Erstellt ein Text-Anzeigelabel (JLabel).
  * `public function create_label(sequence text = "", integer align = ALIGN_LEFT)`: Erstellt ein Textlabel (JLabel) mit anpassbarem Text und Ausrichtung.
  * `public function text_field(sequence initial_text = "", integer columns = 20)`: Erstellt ein einzeiliges Texteingabefeld (JTextField).
  * `public function text_area(sequence initial_text = "", integer rows = 10, integer cols = 30)`: Erstellt ein mehrzeiliges Textbearbeitungsfeld (JTextArea).
  * `public function scroll_pane(atom view_widget)`: Umschließt ein Widget mit Bildlaufleisten (JScrollPane).
  * `public function check_box(sequence text, integer checked = 0, integer on_change_rid = -1)`: Erstellt eine Kontrollbox (JCheckBox) mit Label.
  * `public function radio_button(sequence text, integer selected = 0)`: Erstellt einen Optionsschalter (JRadioButton).
  * `public function combo_box(sequence items = {})`: Erstellt eine Auswahlliste (JComboBox / Dropdown).
  * `public function panel(integer layout_type = FLOW_LAYOUT, integer rows = 0, integer cols = 0, integer hgap = 0, integer vgap = 0)`: Erstellt einen Container-Bereich (JPanel) für Layouts.
  * `public function progress_bar(integer min_val = 0, integer max_val = 100)`: Erstellt einen Fortschrittsbalken (JProgressBar).
  * `public function slider(integer min_val = 0, integer max_val = 100, integer init_val = 50)`: Erstellt einen stufenlosen Schieberegler (JSlider).
  * `public procedure add(atom container, atom child, object constraint = 0)`: Fügt ein Unter-Widget zu einem Eltern-Container oder Fenster hinzu.
  * `public procedure set_layout(atom container, integer layout_type, integer rows = 0, integer cols = 0, integer hgap = 0, integer vgap = 0)`: Setzt den Layout-Manager eines Containers (Flow, Border, Grid, Box).
  * `public procedure set_text(atom widget, sequence text)`: Setzt den Textinhalt eines Eingabefeldes, Buttons oder Labels.
  * `public function get_text(atom widget)`: Liest den Textinhalt eines Eingabefeldes oder Labels aus.
  * `public procedure set_value(atom widget, integer val)`: Setzt den numerischen Wert eines Reglers oder Fortschrittsbalkens.
  * `public function get_value(atom widget)`: Liest den numerischen Wert eines Schiebereglers aus.
  * `public procedure set_padding(atom widget, integer top, integer left, integer bottom, integer right)`: Setzt Innenabstände (Padding/Insets) für ein Widget.
  * `public procedure set_font(atom widget, sequence name = "Ubuntu", integer size = 13, integer is_bold = 0)`: Konfiguriert Schriftart, Schriftschnitt und Schriftgröße eines Widgets.
  * `public procedure set_enabled(atom widget, integer enabled)`: Aktiviert oder deaktiviert die Benutzerinteraktion für ein Widget.
  * `public function is_selected(atom widget)`: Prüft, ob eine Checkbox oder ein Radiobutton aktiviert ist.
  * `public procedure set_selected(atom widget, integer sel)`: Aktiviert oder deaktiviert eine Checkbox programmgesteuert.
  * `public procedure msgbox(sequence title, sequence message, integer msg_type = MSG_INFO)`: Zeigt einen standardisierten modalen Hinweisdialog an.
  * `public function input_box(sequence title, sequence message)`: Öffnet einen Dialog zur schnellen Texteingabe durch den Benutzer.
  * `public function confirm_box(sequence title, sequence message)`: Öffnet einen Bestätigungsdialog mit Ja/Nein-Auswahl.
  * `public function file_dialog(sequence title = "Datei auswählen", integer is_save = 0, sequence cur_dir = "")`: Öffnet den nativen Datei-Auswahldialog zum Öffnen oder Speichern von Dateien.
  * `public procedure wait_window(atom win)`: Hält den aufrufenden Thread an, bis das angegebene Fenster geschlossen wird.

#### `std/ui5.e` (Namespace: `ui5`)

* **Zweck:** Enterprise Web-Frontend Framework auf Basis von SAP UI5 Web Components 2.29: Fiori Horizon Design, reaktive DOM-Patches und integrierter Webserver.
* **Öffentliche Funktionen & Prozeduren (65):**
  * `public function page(sequence title, object content, sequence options = {})`: Erstellt eine vollständige HTML5-Seite mit Fiori Horizon Theme, ShellBar und reaktiver Event-Bridge.
  * `public function title(sequence text, sequence level = TITLE_H2, sequence options = {})`: Erstellt ein Titel-Element (`ui5-title`) mit Überschriften-Ebene H1 bis H6.
  * `public function ui_label(sequence text, sequence for_id = "", integer required = 0, sequence options = {})`: Erstellt ein Standard-Beschriftungsfeld (`ui5-label`).
  * `public function form_label(sequence text, sequence for_id = "", integer required = 0, sequence options = {})`: Erstellt ein Formular-Label (`ui5-label`) mit Pflichtfeld-Sternchen (`required`).
  * `public function link(sequence text, sequence href = "#", sequence design = LINK_DEFAULT, sequence options = {})`: Erstellt einen Hyperlink (`ui5-link`) mit Design-Optionen (Default, Subtle, Emphasized).
  * `public function text_block(sequence text, sequence options = {})`: Erstellt einen typografischen Textblock oder Absatz.
  * `public function shellbar(sequence primary_title, sequence secondary_title = "", sequence options = {})`: Erstellt eine Enterprise-Kopfzeile (`ui5-shellbar`) mit Logo, Profil-Avatar und Menüaktionen.
  * `public function breadcrumbs(sequence items, sequence options = {})`: Erstellt einen Brotkrümel-Navigationspfad (`ui5-breadcrumbs`).
  * `public function bar(object start_content, object middle_content = {}, object end_content = {}, sequence design = BAR_HEADER, sequence options = {})`: Erstellt eine Aktionsleiste (`ui5-bar`) für Kopf- oder Fußzeilen (Header, Subheader, Footer).
  * `public function card(sequence title, object content, sequence options = {})`: Erstellt eine Fiori-Karte (`ui5-card`) mit Kopfzeile, Status-Icon und Inhaltsbereich.
  * `public function panel(sequence header_text, object content, integer collapsed = 0, sequence options = {})`: Erstellt einen einklappbaren Container (`ui5-panel`) mit Überschrift.
  * `public function tab_container(sequence tabs, sequence options = {})`: Erstellt eine Reiter-Navigation (`ui5-tabcontainer`) mit Reitern und Inhaltsseiten.
  * `public function table(sequence columns, sequence rows, sequence options = {})`: Erstellt eine responsive Datentabelle (`ui5-table`) mit Spaltenüberschriften und Zeilen.
  * `public function table_from_query(sequence headers, sequence query_rows, sequence options = {})`: Generiert eine fertige Fiori-Tabelle direkt aus einem SQL-Abfrageergebnis.
  * `public function list(sequence items, sequence options = {})`: Erstellt eine Auswahlliste (`ui5-list`) mit Listeneinträgen (`ui5-li`).
  * `public function tree(sequence items, sequence options = {})`: Erstellt eine hierarchische Baumstruktur (`ui5-tree`) für Verzeichnisse oder Taxonomien.
  * `public function button(sequence id, sequence text, sequence options = {})`: Erstellt einen Button (`ui5-button`) mit Design (Default, Emphasized, Positive, Negative, Attention).
  * `public function toggle_button(sequence id, sequence text, integer pressed = 0, sequence options = {})`: Erstellt einen Umschalt-Button (`ui5-toggle-button`), der gedrückt bleiben kann.
  * `public function menu_button(sequence id, sequence text, sequence options = {})`: Erstellt einen Button mit anhängendem Dropdown-Menü (`ui5-menu-button`).
  * `public function segmented_button(sequence id, sequence items, sequence options = {})`: Erstellt eine Gruppe zusammenhängender Segment-Schaltflächen (`ui5-segmented-button`).
  * `public function input(sequence id, sequence value = "", sequence options = {})`: Erstellt ein einzeiliges Text-Eingabefeld (`ui5-input`) mit Platzhalter und Typ (Text, Email, Tel, Number).
  * `public function step_input(sequence id, atom value = 0, atom min_val = 0, atom max_val = 100, atom step_val = 1, sequence options = {})`: Erstellt ein numerisches Schritt-Eingabefeld (`ui5-step-input`) mit Plus-/Minus-Tasten.
  * `public function slider(sequence id, atom value = 0, atom min_val = 0, atom max_val = 100, atom step_val = 1, sequence options = {})`: Erstellt einen Schieberegler (`ui5-slider`) für Zahlenwerte.
  * `public function range_slider(sequence id, atom start_val = 20, atom end_val = 80, atom min_val = 0, atom max_val = 100, atom step_val = 1, sequence options = {})`: Erstellt einen Bereichs-Schieberegler (`ui5-range-slider`) mit zwei Ziehpunkten.
  * `public function rating_indicator(sequence id, atom value = 3, integer max_val = 5, sequence options = {})`: Erstellt eine Sterne-Bewertungskomponente (`ui5-rating-indicator`).
  * `public function textarea(sequence id, sequence value = "", sequence options = {})`: Erstellt ein mehrzeiliges Texteingabefeld (`ui5-textarea`).
  * `public function checkbox(sequence id, sequence text, integer checked = 0, sequence options = {})`: Erstellt eine Kontrollbox (`ui5-checkbox`) mit Status und Label.
  * `public function radio_button(sequence id, sequence name, sequence text, sequence value = "", integer checked = 0, sequence options = {})`: Erstellt einen Optionsschalter (`ui5-radio-button`) innerhalb einer benannten Gruppe.
  * `public function switch_btn(sequence id, sequence text_on = "Ein", sequence text_off = "Aus", integer checked = 0, sequence options = {})`: Erstellt einen grafischen Kippschalter (`ui5-switch`) mit Ein/Aus-Zustand.
  * `public function select(sequence id, sequence options_list, sequence options = {})`: Erstellt eine Auswahlliste (`ui5-select`) mit Optionen.
  * `public function combobox(sequence id, sequence value = "", sequence items = {}, sequence options = {})`: Erstellt eine filterbare Auswahlliste (`ui5-combobox`).
  * `public function multi_combobox(sequence id, sequence items = {}, sequence options = {})`: Erstellt ein Mehrfachauswahlfeld (`ui5-multi-combobox`) mit Token-Anzeige.
  * `public function datepicker(sequence id, sequence value = "", sequence options = {})`: Erstellt ein Datumsauswahlfeld (`ui5-datepicker`) mit Kalender-Popup.
  * `public function time_picker(sequence id, sequence value = "", sequence options = {})`: Erstellt ein Zeitauswahlfeld (`ui5-time-picker`) für Stunden und Minuten.
  * `public function datetime_picker(sequence id, sequence value = "", sequence options = {})`: Erstellt ein kombiniertes Datums- und Zeitauswahlfeld (`ui5-datetime-picker`).
  * `public function daterange_picker(sequence id, sequence value = "", sequence options = {})`: Erstellt ein Zeitraum-Auswahlfeld (`ui5-daterange-picker`) für Start- und Enddatum.
  * `public function file_uploader(sequence id, sequence placeholder = "Datei auswählen...", sequence options = {})`: Erstellt eine Datei-Upload-Schaltfläche (`ui5-file-uploader`).
  * `public function color_picker(sequence id, sequence color = "#0070f2", sequence options = {})`: Erstellt eine grafische Farbpalette (`ui5-color-picker`).
  * `public function dialog(sequence id, sequence header_text, object content, object footer_buttons = {}, sequence options = {})`: Erstellt einen modalen Fiori-Dialog (`ui5-dialog`) mit Kopfzeile und Fußzeile.
  * `public function popover(sequence id, sequence header_text, object content, object footer_buttons = {}, sequence options = {})`: Erstellt ein schwebendes Info-Overlay (`ui5-popover`) an einem Bezugselement.
  * `public function toast(sequence id, sequence text = "", integer duration = 3000)`: Erstellt eine temporäre Toast-Benachrichtigungskomponente (`ui5-toast`).
  * `public function badge(sequence text, integer color_scheme = 1, sequence options = {})`: Erstellt eine farbige Statusplakette (`ui5-badge`) mit Zahl oder Text.
  * `public function tag(sequence text, integer color_scheme = 1, sequence options = {})`: Erstellt ein interaktives Tag-Label (`ui5-tag`).
  * `public function icon(sequence name, sequence options = {})`: Bindet ein SAP-Icon (`ui5-icon`) aus der Fiori-Icon-Sammlung ein.
  * `public function avatar(sequence initials_or_src, sequence size = AVATAR_M, sequence shape = AVATAR_CIRCLE, sequence options = {})`: Erstellt ein Benutzerprofilbild oder Initien-Avatar (`ui5-avatar`).
  * `public function busy_indicator(integer active = 1, sequence size = BUSY_MEDIUM, sequence text = "", object content = {}, sequence options = {})`: Erstellt eine Lade- und Aktivitätsanzeige (`ui5-busy-indicator`).
  * `public function progress_indicator(integer value_pct, sequence display_value = "", sequence state = STATE_NONE, sequence options = {})`: Erstellt einen prozentualen Fortschrittsbalken (`ui5-progress-indicator`).
  * `public function message_strip(sequence text, sequence design = "Information", sequence options = {})`: Erstellt eine farbige Hinweisbox (`ui5-message-strip`) für Erfolge, Warnungen oder Fehler.
  * `public function timeline(sequence items, sequence options = {})`: Erstellt eine chronologische Zeitleiste (`ui5-timeline`) für Aktivitäten und Historien.
  * `public function illustrated_message(sequence name = "NoData", sequence title_text = "Keine Daten vorhanden", sequence subtitle_text = "", sequence options = {})`: Erstellt eine leere Statusseite mit Vektorgrafik und Erläuterung (`ui5-illustrated-message`).
  * `public function patch(sequence id, sequence html)`: Erzeugt eine DOM-Patch-Anweisung zur gezielten Inhaltsaktualisierung von Element `id`.
  * `public function append_html(sequence id, sequence html)`: Erzeugt eine DOM-Patch-Anweisung zum Anhängen von HTML an Element `id`.
  * `public function set_val(sequence id, sequence value)`: Erzeugt eine Patch-Anweisung zum Setzen der `value`-Eigenschaft von Feld `id`.
  * `public function set_value_state(sequence id, sequence state, sequence message = "")`: Setzt den visuellen Validierungsstatus (`None`, `Error`, `Warning`, `Success`, `Information`).
  * `public function toast_show(sequence id, sequence text = "")`: Blendet eine Benachrichtigungsmeldung (`ui5-toast`) mit konfigurierbarer Dauer ein.
  * `public function open_dialog(sequence id)`: Öffnet einen modalen UI5-Dialog über dessen ID.
  * `public function close_dialog(sequence id)`: Schließt einen geöffneten modalen UI5-Dialog.
  * `public function redirect(sequence url)`: Sendet einen Client-Redirect-Befehl zur Navigation an eine andere URL.
  * `public function updates(sequence patches_list)`: Bündelt eine Sequenz von Patch-Anweisungen als strukturierte Event-Antwort.
  * `public function val(sequence ctx, sequence key, sequence default_val = "")`: Liest den vom Client übermittelten Formularwert des Parameters `id` aus dem Kontext aus.
  * `public function app(sequence title, integer port = 8080, sequence theme = THEME_HORIZON, sequence version = DEFAULT_VERSION, sequence cdn = DEFAULT_CDN_BASE)`: Erzeugt das vollständige Anwendungsgerüst für eine Single-Page-Application (SPA).
  * `public procedure page_route(integer app_id, sequence path, integer handler_rid)`: Registriert eine URL-Route (`path`) mit einer zuständigen Render-Funktion.
  * `public procedure action(integer app_id, sequence action_name, integer handler_rid)`: Registriert einen Event-Handler für UI-Interaktionen (`button_click`, `change`, etc.).
  * `public function init_server(integer app_id)`: Initialisiert den integrierten HTTP-Server mit Port, Seitentitel und Head-Optionen.
  * `public procedure run(integer app_id)`: Startet die reaktive UI5-Webanwendung auf dem konfigurierten Port.

#### `std/vsui.e` (Namespace: `vsui`)

* **Zweck:** Autarkes High-Density ERP Web-Framework mit lokalen Assets (`html/`): Sticky-Header DataGrid, vsevent-Bridge, reaktive DOM-Patches, SVG-Charts, Upload und mobile Responsiveness.
* **Öffentliche Funktionen & Prozeduren (47):**
  * `public function page(sequence title, object content, sequence options = {})`: Erstellt das vollständige HTML-Grundgerüst mit VS-UI CSS (`globalblauklein.css`, `vs.css`), `vs-mobile.css` und ES6-Modulen.
  * `public function button(sequence id, sequence text, sequence options = {})`: Erstellt einen High-Density Button (`.vs-button`) mit Klick-Event-Weiterleitung.
  * `public function input(sequence id, sequence value = "", sequence options = {})`: Erstellt ein kompaktes Eingabefeld (`.vs-input`).
  * `public function numinput(sequence id, atom value = 0, sequence options = {})`: Erstellt ein numerisches Eingabefeld mit Schrittweite und Min/Max.
  * `public function dateinput(sequence id, sequence value = "", sequence options = {})`: Erstellt ein HTML5-Datumsfeld (`type="date"`).
  * `public function timeinput(sequence id, sequence value = "", sequence options = {})`: Erstellt ein HTML5-Zeitfeld (`type="time"`).
  * `public function check(sequence id, sequence label_text, integer checked = 0, sequence options = {})`: Erstellt eine Checkbox mit Beschriftung (`.vs-check`).
  * `public function textarea(sequence id, sequence value = "", integer rows = 4, sequence options = {})`: Erstellt ein mehrzeiliges kompaktes Textfeld (`.vs-input`).
  * `public function combo(sequence id, sequence options_list, sequence selected_val = "", sequence options = {})`: Erstellt ein Dropdown-Auswahlfeld (`.vs-combo`).
  * `public function ui_label(sequence text, sequence for_id = "", sequence options = {})`: Erstellt ein Formular-Label (`.vs-label`).
  * `public function group(sequence legend_text, object content, sequence options = {})`: Erstellt eine Fieldset-Gruppe (`.vs-group`) mit blauem Rahmen und Titel.
  * `public function panel(sequence id, sequence title, object content, sequence options = {})`: Erstellt einen High-Density Container (`.vs-panel`) mit Header und Body.
  * `public function collapse(sequence id, sequence sections, integer open_first = 1, sequence options = {})`: Erstellt klappbare Abschnitte (`<details>` / `<summary>`).
  * `public function grid(sequence id, sequence columns, sequence rows, sequence options = {})`: Erstellt die High-Density Tabelle `vsgrid` mit Sticky-Header, Client-Live-Suche und automatischem Mobile-Card-View.
  * `public function tabs(sequence id, sequence tabs_list, sequence options = {})`: Erstellt eine Reiter-Navigation mit dynamischer Inhaltsumschaltung und horizontalem Mobile-Swipe.
  * `public function modal(sequence id, sequence title, object content, object footer_buttons = {}, sequence options = {})`: Erstellt ein modales Dialogfenster mit Abdunklungs-Overlay (mobil Vollbild).
  * `public function splitter(sequence id, object left_content, object right_content, integer split_pct = 50, sequence options = {})`: Erstellt ein 2-Spalten-Layout mit anpassbarer Breitenaufteilung (mobil vertikal gestapelt).
  * `public function upload(sequence id, sequence target_url = "/api/upload", sequence options = {})`: Erstellt eine moderne Drag & Drop Datei-Upload Dropzone mit Ladebalken.
  * `public function chart(sequence id, sequence chart_type, sequence labels, sequence datasets, sequence options = {})`: Erzeugt ein responsives Server-gerendertes SVG-Vektordiagramm (`"bar"`, `"line"`, `"pie"`, `"doughnut"`).
  * `public function chart_set_data(sequence id, sequence chart_type, sequence labels, sequence datasets)`: Erzeugt eine Live-Patch-Anweisung zur dynamischen Diagrammaktualisierung ohne Reload.
  * `public function field_error(sequence id, sequence error_msg)`: Markiert ein Formularfeld rot und blendet einen Fehlertooltip darunter ein.
  * `public function field_clear_error(sequence id)`: Entfernt Fehlermarkierung und Tooltip von einem Formularfeld.
  * `public function validate_required(sequence ctx, sequence field_id, sequence field_label = "")`: Prüft, ob ein Pflichtfeld im Request-Kontext ausgefüllt ist.
  * `public function validate_email(sequence email_str)`: Prüft ein Feld auf gültiges E-Mail-Format (`user@domain.tld`).
  * `public function validate_number(sequence num_str, atom min_val = -1e9, atom max_val = 1e9)`: Validiert numerische Formulareingaben innerhalb von Min/Max-Grenzen.
  * `public function patch(sequence id, sequence html)`: Erzeugt eine DOM-Patch-Anweisung für ein Element über seine ID.
  * `public function append_html(sequence id, sequence html)`: Erzeugt eine DOM-Patch-Anweisung zum Anhängen von HTML an ein Target-Element.
  * `public function set_val(sequence id, sequence value)`: Erzeugt eine Patch-Anweisung zum Aktualisieren eines Formularwerts im Frontend (nutzt `setValue()` des Elements).
  * `public function grid_set_data(sequence id, sequence data)`: Aktualisiert die Datenzeilen eines Grids oder einer Tabelle per JSON-Patch ohne HTML-Neuaufbau.
  * `public function set_focus(sequence id)`: Setzt den Tastatur-Fokus auf das angegebene Formularfeld.
  * `public function set_enabled(sequence id, integer is_enabled)`: Aktiviert oder sperrt ein Eingabefeld bzw. einen Button reaktiv.
  * `public function set_visible(sequence id, integer is_visible)`: Blendet ein DOM-Element reaktiv ein oder aus (`display: none` vs. `''`).
  * `public function set_css(sequence id, sequence prop, sequence val)`: Setzt eine CSS-Style-Eigenschaft direkt an einem DOM-Element.
  * `public function set_class(sequence id, sequence class_name, sequence action = "add")`: Fügt eine CSS-Klasse hinzu, entfernt sie oder schaltet sie um ("add", "remove", "toggle").
  * `public function clear_form(sequence container_id = "")`: Leert alle Formularfelder (Inputs, Checks, Combos, Textareas) eines Containers.
  * `public function toast_show(sequence text, sequence toast_type = TOAST_INFO, integer duration = 3000)`: Zeigt eine schwebende Erfolgs- oder Fehlermeldung im High-Density Theme an.
  * `public function modal_open(sequence id)`: Öffnet ein modales Dialogfenster.
  * `public function modal_close(sequence id)`: Schließt das aktive modale Fenster.
  * `public function redirect(sequence url)`: Leitet den Webbrowser auf eine neue URL um.
  * `public function updates(sequence patches_list)`: Serialisiert eine Liste von DOM-Patch-Anweisungen für die `vsevent`-Bridge.
  * `public function val(sequence ctx, sequence key, sequence default_val = "")`: Extrahiert den gesendeten Formularwert eines Feldes aus dem Anfragekontext (nutzt `getValue()`).
  * `public function app(sequence title, integer port = DEFAULT_PORT, sequence static_dir = DEFAULT_STATIC_DIR)`: Erstellt ein vollständiges ERP-Portal mit Navigation und Hauptbereich.
  * `public procedure page_route(integer app_id, sequence path, integer handler_rid)`: Verknüpft einen relativen URL-Pfad mit einer Seiten-Generatorfunktion.
  * `public procedure on_event(integer app_id, sequence event_name, integer handler_rid)`: Registriert einen Event-Handler für ein benutzerdefiniertes Client-Ereignis.
  * `public procedure on_click(integer app_id, sequence button_id, integer handler_rid)`: Registriert einen Klick-Handler für einen Button anhand seiner ID.
  * `public function init_server(integer app_id)`: Initialisiert den VS-UI Webserver mit lokalem Asset-Pfad und Titelleiste.
  * `public procedure run(integer app_id)`: Startet den autarken High-Density ERP-Webserver.

#### `std/esp.e` (Namespace: `esp`)

* **Zweck:** **Euphorix Server Pages (ESP)** – On-the-Fly Template-Engine im JSP-/PHP-Stil (`<% ... %>`, `<%= ... %>`, `<%- ... %>`, `<?eu ... ?>`) für HTML sowie beliebige Nicht-HTML-Textformate (E-Mails, Rechnungen, Nginx-Configs, Markdown). Unterstützt ultraschnelle In-Process-Ausführung, automatischen Voll-Euphorix-JSP-Modus, Master-Layouts, Partials, XSS-Escaping und direkten Live-HTTP-Dateiserver (ausführlich dokumentiert in [Kapitel 17](#17-neu-euphorix-server-pages-stdespe--on-the-fly-template-engine-jspphp-stil-für-html--nicht-html)).
* **Öffentliche Funktionen & Prozeduren (22):**
  * `public function render(sequence tpl, sequence ctx = {}, sequence base_dir = ".")`: Rendert einen ESP-Template-String on-the-fly (wählt automatisch zwischen In-Process- und Voll-Euphorix-JSP-Modus).
  * `public function render_file(sequence filepath, sequence ctx = {})`: Liest eine `.esp`-Datei bei jedem Aufruf frisch ein und rendert sie on-the-fly mit sofortigem Hot-Reload.
  * `public function exec(sequence tpl, sequence ctx = {}, sequence base_dir = ".")`: Führt ein Template explizit im Voll-Euphorix-JSP-Modus (inkl. `<%@ page include="..." %>` und `<%! ... %>`) aus.
  * `public function exec_file(sequence filepath, sequence ctx = {})`: Führt eine `.esp`-Datei im Voll-Euphorix-JSP-Modus mit automatischem Inhalts-Hash-Caching aus.
  * `public function transpile(sequence tpl, sequence base_dir = ".")`: Transpiliert ein ESP-Template in ausführbaren Euphorix-Quellcode.
  * `public function http_response(sequence filepath, sequence ctx = {}, integer status = 200)`: Rendert eine `.esp`-Datei direkt als fertige `std/http.e`-HTML-Antwort (inkl. Fehlerseite im Dev-Modus).
  * `public procedure serve_dir(integer srv_id, sequence url_prefix, sequence views_dir, integer ctx_builder_rid = -1)`: Registriert ein komplettes `.esp`-Verzeichnis als Live-Dateiserver an einem `std/http.e`-Server (inkl. Query-Parsing & Path-Traversal-Schutz).
  * `public procedure register_func(sequence name, integer rid)`: Registriert eine benutzerdefinierte Euphorix-Backend-Funktion für den direkten Aufruf im In-Process-Template.
  * `public procedure set_cache_dir(sequence dir_path)`: Konfiguriert das Cache-Verzeichnis für transpilierte JSP-Templates (Standard: `.esp_cache`).
  * `public procedure set_euphorix_bin(sequence bin_path)`: Legt den Pfad zur Euphorix-Binary für den Voll-Euphorix-JSP-Modus fest.
  * `public procedure set_dev_errors(integer enabled)`: Aktiviert (`1`) oder deaktiviert (`0`) detaillierte Template-Fehlermeldungen mit Dateiname und Zeilennummer.
  * `public function get_last_error()`: Liefert die letzte aufgetretene Template-Fehlermeldung (oder `""` bei Erfolg).
  * `public function escape_html(sequence s)`: Maskiert HTML-Sonderzeichen (`&`, `<`, `>`, `"`, `'`) zum Schutz vor XSS.
  * `public function format_num_de(atom val, integer nk = 2)`: Formatiert Zahlen kaufmännisch nach DIN 5008 mit Punkt als Tausender- und Komma als Dezimaltrennzeichen.
  * `public function parse_num_de(object v, atom def_val = 0.0)`: Parst deutsche oder englische Zahlenstrings robust in ein `atom`.
  * `public function ctx_get(sequence ctx, sequence key, object def_val = "")`: Liest einen Wert anhand des Schlüssels aus einer ESP-Kontext-Map (`{{key, val}, ...}`).
  * `public function ctx_has(sequence ctx, sequence key)`: Prüft, ob ein Schlüssel im ESP-Kontext vorhanden ist (`1` / `0`).
  * `public function ctx_set(sequence ctx, sequence key, object val)`: Setzt oder aktualisiert ein Schlüssel-Wert-Paar im ESP-Kontext.
  * `public function url_decode(sequence s)`: Dekodiert URL-kodierte Strings (`%20`, `+`, UTF-8-Sequenzen).
  * `public function parse_query(sequence query_str)`: Parst einen URL-Query-String (`a=1&b=2`) in eine ESP-Kontext-Liste.
  * `public function is_string(object x)`: Prüft, ob ein Euphorix-Objekt ein flacher Zeichenketten-String ist.
  * `public function to_str(object x)`: Konvertiert beliebige Euphorix-Werte (Zahlen, Strings, Sequenzen) in eine darstellbare Zeichenkette.

#### `std/vstui.e` (Namespace: `vstui`)

* **Zweck:** **VS-TUI** – Moderne, vollflächige (`100vw × 100vh`) Terminal-Benutzeroberfläche im Webbrowser mit Maus- und Standard-Tastatursteuerung (bewusst ohne browser-konfliktbehaftete `F1–F12`-Tasten), nativen Eingabefeldern inkl. DIN-5008-Zahlenformatierung, DataGrid mit Viewport-Scrolling, Unicode-Balkendiagrammen, eingebetteten Bildern und 2.-Ebene-Modal-Overlays (ausführlich dokumentiert in [Kapitel 19](#19-vollbild-tui-im-webbrowser-stdvstuie)).
* **Öffentliche Funktionen & Prozeduren (29):**
  * `public function create(integer width = 126, integer height = 36, sequence title = "Euphorix TUI Cockpit")`: Erzeugt einen neuen Vollbild-TUI-Screenpuffer mit angegebener Spalten- und Zeilenanzahl.
  * `public function is_wide_cp(integer cp)`: Prüft, ob ein Unicode-Codepoint (z. B. Emoji oder CJK-Zeichen) im Monospace-Raster 2 Spalten breit ist.
  * `public function str_display_width(sequence text)`: Berechnet die exakte visuelle Spaltenbreite eines UTF-8-Strings unter Berücksichtigung doppelbreiter Zeichen.
  * `public function set_cell(sequence tui, integer x, integer y, sequence ch, sequence fg = "", sequence bg = "", sequence action = "")`: Setzt ein einzelnes Zeichen mit Farbe und optionaler Klick-Aktion an Koordinate `(x, y)` (1-basiert).
  * `public function print_at(sequence tui, integer x, integer y, sequence text, sequence fg = "", sequence bg = "", sequence action = "")`: Schreibt UTF-8-Text ab Position `(x, y)` mit optionaler Vorder-/Hintergrundfarbe und Klick-Aktion.
  * `public function fill(sequence tui, integer x, integer y, integer w, integer h, sequence ch = " ", sequence fg = "", sequence bg = "")`: Füllt einen rechteckigen Bereich im TUI-Puffer mit Zeichen und Farben.
  * `public function box(sequence tui, integer x, integer y, integer w, integer h, sequence title = "", sequence border_color = "", sequence bg_color = "")`: Zeichnet einen feinen Unicode-Kastenrahmen (`┌─┐│└┘`) mit optionalem Titel und Hintergrundfüllung.
  * `public function format_num_de(object val, integer nk = 2, sequence currency_sym = "€")`: Formatiert numerische Werte nach DIN 5008 (z. B. `14.250,50 €`).
  * `public function parse_num_de(sequence str)`: Parst deutsche Währungs- und Zahlenstrings robust zurück in ein `atom`.
  * `public function draw_header(sequence tui, sequence app_title, sequence subtitle = "", sequence user_info = "admin@euphorix")`: Zeichnet die oberste Anwendungs-Titelleiste mit Untertitel und Benutzerinfo.
  * `public function draw_tabs(sequence tui, sequence tab_items, integer active_idx, integer x, integer y, integer w)`: Rendert klickbare Modul-Reiter (`{{label, action_id}, ...}`) mit hervorgehobenem aktivem Tab.
  * `public function draw_kpi_cards(sequence tui, sequence cards, integer x, integer y, integer total_w)`: Zeichnet nebeneinander angeordnete KPI-Kennzahlenkarten mit Trend-Indikatoren (`↗`, `↘`).
  * `public function draw_table(sequence tui, sequence id, sequence headers, sequence rows, integer x, integer y, integer w, integer h, integer selected_idx = 1, integer scroll_top = 1)`: Rendert ein interaktives Vollbild-DataGrid mit Zeilenauswahl, automatischem Viewport-Scrolling, Zeilenzähler (`25/50`) und TUI-Scrollbar (`▲`, `█`, `░`, `▼`).
  * `public function draw_input(sequence tui, sequence id, sequence label_text, sequence val, integer x, integer y, integer field_w, sequence bg = "")`: Platziert ein natives Texteingabefeld direkt im TUI-Raster.
  * `public function draw_numinput(sequence tui, sequence id, sequence label_text, object val, integer nk = 2, sequence currency_sym = "€", integer x = 1, integer y = 1, integer field_w = 16, sequence bg = "")`: Platziert ein kaufmännisches Zahlenfeld mit DIN-5008-Formatierung und Nachkommastellen-Steuerung.
  * `public function draw_dateinput(sequence tui, sequence id, sequence label_text, sequence val, integer x, integer y, integer field_w = 14, sequence bg = "")`: Platziert ein Datumsfeld mit optionalem TUI-Kalender-Trigger.
  * `public function draw_timeinput(sequence tui, sequence id, sequence label_text, sequence val, integer x, integer y, integer field_w = 10, sequence bg = "")`: Platziert ein Uhrzeit-Eingabefeld im TUI-Formular.
  * `public function draw_textarea(sequence tui, sequence id, sequence label_text, sequence lines, integer x, integer y, integer w, integer h, sequence bg = "")`: Platziert ein mehrzeiliges Textfeld mit Rahmen innerhalb der TUI-Koordinaten.
  * `public function draw_checkbox(sequence tui, sequence id, sequence label_text, integer is_checked, integer x, integer y, sequence bg = "")`: Zeichnet eine klickbare Checkbox (`[x]` / `[ ]`) mit Beschriftung.
  * `public function draw_combo(sequence tui, sequence id, sequence label_text, sequence current_val, integer x, integer y, integer w, sequence bg = "")`: Platziert ein klickbares Auswahl-/Dropdown-Feld (`▼`).
  * `public function draw_button(sequence tui, sequence id, sequence label_text, integer x, integer y, sequence btn_style = "primary", integer w = 0, integer h = 1, sequence subtitle = "")`: Zeichnet einzeilige (`h = 1`) oder mehrzeilige (`h = 3`) Aktions-Buttons in Stilen wie `"primary"`, `"danger"`, `"accent"`, `"framed"` oder `"muted"` (inkl. optionalem Shortcut-Untertitel).
  * `public function draw_barchart(sequence tui, sequence id, sequence title, sequence labels, sequence values, integer x, integer y, integer w, integer h)`: Zeichnet ein horizontales Unicode-Balkendiagramm (`█`) mit automatischer Skalierung.
  * `public function draw_image(sequence tui, sequence id, sequence src_url, integer x, integer y, integer w, integer h, sequence border_title = "", sequence object_fit = "contain")`: Bettet Raster- oder Vektorgrafiken (JPEG, PNG, SVG, WebP) pixelgenau in TUI-Spalten/Zeilen ein.
  * `public function draw_modal(sequence tui, sequence id, sequence title, sequence lines, sequence buttons = {})`: Legt einen schwebenden Modal-Dialog als isolierte 2. Screenebene (`vstui-modal-overlay`) über die bestehende Oberfläche, ohne den Basis-Screen zu überschreiben.
  * `public function draw_toast(sequence tui, sequence text, sequence toast_type = "success")`: Blendet eine farbige Status-/Benachrichtigungsleiste (`"success"`, `"warning"`, `"error"`, `"info"`) ein.
  * `public function draw_calendar_modal(sequence tui, sequence target_field, integer year, integer month, integer selected_day = 0)`: Öffnet ein vollständiges, interaktives Monatskalender-Modal in der 2. Screenebene mit Monatswechsel sowie den Aktionen *Heute*, *Übernehmen* und *Abbrechen*.
  * `public function draw_footer(sequence tui, sequence status_msg, sequence hint_text = "")`: Zeichnet die untere Status- und Hinweiszeile über die volle Bildschirmbreite.
  * `public function render_patch(sequence tui)`: Erzeugt ein kompaktes, flackerfreies HTML-Fragment (ohne Zeilenumbruch-Lücken) für reaktive AJAX/Fetch-Updates im laufenden Cockpit.
  * `public function render_page(sequence tui, sequence title = "Euphorix TUI Cockpit")`: Rendert die vollständige, autarke `100vw × 100vh` HTML5/CSS/JS-Seite inkl. Tastatur-, Mausrad- und Formular-Event-Bridge (`collectFormData`).

---

### 2.8.9 Java-Interoperabilität & Maschinenspeicher

#### `std/java.e` (Namespace: `java`)

* **Zweck:** Java 25 Interoperabilitäts-Bridge: Dynamisches Laden externer JARs (`load_jar`, auch für eigene native/FFM-Bibliotheks-Wrapper), Instanziierung von Klassen, Methodenaufrufe mit Reflection-Caching, rekursive `Sequence <-> List/Array/Map`-Konvertierung, Handle-Freigabe (`free`), Fehlerdiagnose (`last_error`) und Callback-Proxies.
* **Öffentliche Funktionen & Prozeduren (11):**
  * `public function load_jar(sequence jar_path)`: Lädt eine externe JAR-Datei zur Laufzeit dynamisch in den Classpath der VM.
  * `public function find_class(sequence class_name)`: Sucht eine Java-Klasse über ihren vollqualifizierten Klassennamen.
  * `public function new_object(object class_or_name, sequence args = {})`: Instanziiert eine Java-Klasse über den am besten passenden Konstruktor (gecacht).
  * `public function call_static(object class_or_name, sequence method_name, sequence args = {})`: Ruft eine statische Klassenmethode einer Java-Klasse direkt auf.
  * `public function call_method(atom obj_handle, sequence method_name, sequence args = {})`: Ruft eine dynamische Instanzmethode auf einem Java-Objekt auf.
  * `public function get_field(object target_or_class, sequence field_name)`: Liest den Wert eines öffentlichen Instanzfeldes eines Java-Objekts.
  * `public function set_field(object target_or_class, sequence field_name, object val)`: Setzt den Wert eines öffentlichen Instanzfeldes eines Java-Objekts.
  * `public function to_string(atom obj_handle)`: Ruft die Java `toString()`-Methode auf einem Java-Objekt auf.
  * `public function create_listener(object interface_class_or_name, integer routine_id)`: Erstellt einen dynamischen Java-Proxy-Listener, der Aufrufe an eine Euphoria Routine-ID weiterleitet.
  * `public function free(atom obj_handle)`: Gibt ein Java-Objekt-Handle aus der VM-Registry frei, damit der JVM-GC die Instanz aufräumen kann (verhindert Memory-Leaks in Servern und Schleifen).
  * `public function last_error()`: Liefert die letzte auf dem aktuellen Thread aufgetretene Java-Interop-Fehlermeldung (inkl. entpackter Exception-Ursache) oder `""` bei Erfolg.

#### `std/machine.e` (Namespace: `machine`)

* **Zweck:** Schlanke 64-Bit-Speicherpuffer-Verwaltung für die Java-VM (`allocate`, `free`, String-/Pointer-Helfer; ergänzt die Built-ins `peek*`/`poke*`).
* **Öffentliche Funktionen & Prozeduren (11):**
  * `public function allocate(positive_int n, types:boolean cleanup = 0)`: Reserviert einen zusammenhängenden Speicherblock in Bytes.
  * `public function allocate_data(positive_int n, types:boolean cleanup = 0)`: Alias für `allocate`.
  * `public function allocate_string(sequence s, types:boolean cleanup = 0)`: Reserviert Speicher für eine nullterminierte Zeichenkette.
  * `public function allocate_wstring(sequence s, types:boolean cleanup = 0)`: Reserviert Speicher für einen nullterminierten UTF-16 Wide-String.
  * `public function allocate_pointer_array(sequence pointers, types:boolean cleanup = 0)`: Reserviert ein nullterminiertes 64-Bit-Zeiger-Array.
  * `public procedure free_pointer_array(atom pointers_array)`: Gibt ein zuvor reserviertes Zeiger-Array frei.
  * `public function allocate_string_pointer_array(object string_list, types:boolean cleanup = 0)`: Erstellt ein Array nullterminierter Strings im Speicher.
  * `public function peek_wstring(atom addr)`: Liest einen nullterminierten 2-Byte-Wide-String aus dem Speicher.
  * `public function poke_string(atom buffaddr, integer buffsize, sequence s)`: Schreibt einen String nullterminiert in einen vorallokierten Puffer.
  * `public function poke_wstring(atom buffaddr, integer buffsize, sequence s)`: Schreibt einen UTF-16 Wide-String in einen vorallokierten Puffer.
  * `public procedure free(object addr)`: Gibt zuvor reservierten Speicher (einzeln oder als Sequenz) sicher frei.

---

### 2.8.10 Moderne Nebenläufigkeit, Threads & Multitasking

#### `std/thread.e` (Namespace: `thread`)

* **Zweck:** Hochskalierbare Nebenläufigkeit mit Java 25 Virtual Threads (Project Loom): `spawn`, Async/Await Futures (`async`, `await`, `await_all`) und Thread-Schlaf.
* **Öffentliche Funktionen & Prozeduren (9):**
  * `public function spawn(integer routine_id, sequence args = {})`: Startet eine unabhängige Prozedur asynchron auf einem leichtgewichtigen Java 25 Virtual Thread.
  * `public function async(integer routine_id, sequence args = {})`: Startet eine Funktion asynchron im Hintergrund und liefert ein Job-/Future-Handle zurück.
  * `public function await(atom job_id, atom timeout = -1)`: Wartet blockierend auf die Fertigstellung eines Jobs und liefert dessen Rückgabewert.
  * `public function is_done(atom job_id)`: Prüft ohne Blockieren, ob ein asynchroner Hintergrund-Job bereits abgeschlossen ist.
  * `public function await_all(sequence job_ids, atom timeout = -1)`: Wartet auf eine Liste mehrerer Jobs und sammelt alle Ergebnisse parallel ein.
  * `public function join(atom thread_id, atom timeout = 0)`: Wartet auf das Beenden eines mit `spawn` gestarteten Virtual Threads.
  * `public procedure sleep(atom seconds)`: Pausiert den aktuellen Virtual Thread für eine Dauer in Sekunden ohne Systemressourcen zu blockieren.
  * `public function current()`: Gibt eine eindeutige Thread-ID des aktuell ausführenden Virtual Threads zurück.
  * `public procedure cancel(atom job_or_thread_id)`: Bricht einen laufenden asynchronen Hintergrund-Job kontrolliert ab.

#### `std/channel.e` (Namespace: `channel`)

* **Zweck:** Go-Style Channels (CSP): Thread-sichere, blockierende oder nicht-blockierende Nachrichtenkanäle zur lock-freien Datenübergabe zwischen Threads.
* **Öffentliche Funktionen & Prozeduren (9):**
  * `public function new(integer capacity = 0)`: Erstellt einen neuen CSP-Kanal mit optionaler Pufferkapazität (0 = ungebuffert/rendezvous).
  * `public function send(atom ch, object val, atom timeout = -1)`: Sendet ein Datenpaket in den Kanal (blockiert bei vollem Kanal bis zum Abholen).
  * `public function receive(atom ch, atom timeout = -1)`: Liest ein Datenpaket aus dem Kanal (blockiert bei leerem Kanal bis neue Daten eintreffen).
  * `public function read(atom ch, object default_val = 0, atom timeout = -1)`: Liest Daten aus dem Kanal oder liefert einen Standardwert bei Timeout/Schließung.
  * `public function try_send(atom ch, object val)`: Versucht sofort ein Paket zu senden ohne zu blockieren (1 = Erfolg, 0 = voll).
  * `public function try_receive(atom ch)`: Versucht sofort ein Datenpaket zu lesen ohne den Thread zu blockieren.
  * `public procedure close(atom ch)`: Schließt den Kanal und signalisiert allen Empfängern das Ende der Datenübertragung.
  * `public function size(atom ch)`: Liefert die Anzahl der aktuell ungesehenen Datenpakete im Kanalpuffer.
  * `public function is_closed(atom ch)`: Prüft, ob der Kanal geschlossen wurde (1 = geschlossen, 0 = offen).

#### `std/task.e` (Namespace: `task`)

* **Zweck:** Klassisches kooperatives Multitasking: Task-Erstellung, Zeitschlitz-Vergabe, Priorisierung und Scheduler-Yielding.
* **Öffentliche Funktionen & Prozeduren (2):**
  * `public procedure task_delay(atom delaytime)`: Verzögert die Ausführung eines kooperativen Tasks um eine Mindestzeit.
  * `public function create_thread(integer rid, sequence args = {})`: Erstellt einen kooperativen Multitasking-Thread innerhalb des Euphoria-Schedulers.

---

### 2.8.11 Fehlerbehandlung, Testing & Hilfsprogramme

#### `std/error.e` (Namespace: `error`)

* **Zweck:** Zentrale Fehler- und Ausnahmebehandlung: Programmatischer Absturz (`crash`), konfigurierbare Crash-Dateien und benutzerdefinierte Crash-Handler.
* **Öffentliche Funktionen & Prozeduren (5):**
  * `public procedure crash(sequence fmt, object data={})`: Beendet das Programm sofort mit einer benutzerdefinierten Fehlermeldung und Stack-Trace.
  * `public procedure crash_message(sequence msg)`: Konfiguriert eine zusätzliche informative Meldung, die im Fall eines Absturzes ausgegeben wird.
  * `public procedure crash_file(sequence file_path)`: Bestimmt den Dateipfad, in den der Absturzbericht (`ex.err`) geschrieben wird.
  * `public procedure warning_file(object file_path)`: Bestimmt die Zieldatei für Compiler- und Laufzeitwarnungen.
  * `public procedure crash_routine(integer func)`: Registriert eine Aufräumroutine, die vor dem Programmende bei einem Absturz aufgerufen wird.

#### `std/unittest.e` (Namespace: `unittest`)

* **Zweck:** Integriertes Test-Framework: Test-Assertions (`test_equal`, `test_true`, `test_false`), Testsuiten-Reporting und Zusammenfassungen.
* **Öffentliche Funktionen & Prozeduren (12):**
  * `public procedure set_test_verbosity(atom verbosity)`: Setzt den Detaillierungsgrad der Testausgaben auf der Konsole.
  * `public procedure set_wait_on_summary(integer to_wait)`: Steuert, ob nach Testabschluss auf einen Tastendruck gewartet werden soll.
  * `public procedure set_accumulate_summary(integer accumulate)`: Sammelt Testergebnisse über mehrere Testsuiten hinweg.
  * `public function set_test_abort(integer abort_test)`: Konfiguriert, ob die Testsuite beim ersten aufgetretenen Fehler sofort abbricht.
  * `public procedure test_report()`: Gibt die zusammenfassende Statistik (Erfolgreich, Fehlgeschlagen) aller Tests aus.
  * `public procedure test_equal(sequence name, object expected, object outcome)`: Prüft, ob der tatsächliche Wert exakt mit dem erwarteten Wert übereinstimmt.
  * `public procedure test_not_equal(sequence name, object a, object b)`: Prüft, ob zwei Werte ungleich sind.
  * `public procedure test_true(sequence name, object outcome)`: Prüft, ob ein Ausdruck wahr (ungleich 0) ist.
  * `public procedure assert(object name, object outcome)`: Prüft eine Bedingung und wirft einen Testfehler bei Nichterfüllung.
  * `public procedure test_false(sequence name, object outcome)`: Prüft, ob ein Ausdruck falsch (gleich 0) ist.
  * `public procedure test_fail(sequence name)`: Erfasst manuell einen fehlgeschlagenen Testfall mit Meldung.
  * `public procedure test_pass(sequence name)`: Erfasst manuell einen erfolgreich bestandenen Testfall.

#### `std/utils.e` (Namespace: `utils`)

* **Zweck:** Allgemeine Sprachhilfen: Inline-If-Funktion (`iif`), bedingte Ausdrücke und Multi-Zuweisung (`assign`).
* **Öffentliche Funktionen & Prozeduren (3):**
  * `public function iif(atom test, object ifTrue, object ifFalse)`: Inline-If (Ternärer Operator): Liefert `ifTrue` wenn `test` wahr ist, sonst `ifFalse`.
  * `public function assign(integer i1, object val1, integer i2 = 0, object val2 = 0, integer i3 = 0, object val3 = 0, integer i4 = 0, object val4 = 0, integer i5 = 0, object val5 = 0, integer i6 = 0, object val6 = 0, integer i7 = 0, object val7 = 0, integer i8 = 0, object val8 = 0, integer i9 = 0, object val9 = 0, integer i10 = 0, object val10 = 0)`: Weist mehreren Zielvariablen in einem kompakten Aufruf simultan Werte zu.
  * `public function iff(atom test, object ifTrue, object ifFalse)`: Bedingte Funktionsauswertung (Alias für `iif`).

---

### 2.8.12 Enterprise-Erweiterungen & System-Info

#### `std/csv.e` (Namespace: `csv`)

* **Zweck:** RFC 4180-konforme CSV-Engine: Parsing und Serialisierung von Tabellendaten mit Trennzeichen-Konfiguration (Komma, Semikolon, Tabulator), Maskierung von Quotes (`""`), Zeilenumbrüchen und UTF-8-Encoding.
* **Öffentliche Funktionen & Prozeduren (5):**
  * `public function format_field(object val, integer delimiter = ',', integer quote_all = 0)`: Formatiert einen einzelnen Wert nach RFC 4180 mit automatischer Anführungszeichen-Maskierung.
  * `public function to_csv(sequence headers, sequence rows, integer delimiter = ',', integer quote_all = 0)`: Konvertiert Header- und Datenzeilen in einen vollständigen CSV-String.
  * `public function parse(sequence csv_text, integer delimiter = ',')`: Zerlegt einen CSV-Text in Zeilen und Spalten (`{ {col1, col2, ...}, ... }`).
  * `public function write_file(sequence filepath, sequence headers, sequence rows, integer delimiter = ',', integer quote_all = 0)`: Schreibt tabellarische Daten direkt in eine CSV-Datei.
  * `public function read_file(sequence filepath, integer delimiter = ',', integer has_header = 1)`: Liest eine CSV-Datei ein und liefert `{headers, rows}`.

#### `std/excel.e` (Namespace: `excel`)

* **Zweck:** Native Microsoft Excel (.xlsx) OpenXML-Engine: Erzeugt und liest moderne `.xlsx`-Arbeitsmappen direkt über die Java 25 Runtime – ohne externe Abhängigkeiten oder Apache POI. Kompatibel mit Excel, LibreOffice Calc und Google Sheets.
* **Öffentliche Funktionen & Prozeduren (3):**
  * `public function write_file(sequence filepath, sequence headers, sequence rows, sequence sheet_name = "Tabelle1")`: Erzeugt eine vollwertige `.xlsx`-Datei mit formatierten Kopfzeilen, Zahlenspalten und Datumsfeldern.
  * `public function export_table(sequence filepath, sequence headers, sequence rows, sequence sheet_name = "Export")`: Komfortable Export-Funktion für Datenbankabfragen und UI-Tabellen.
  * `public function read_file(sequence filepath)`: Liest eine `.xlsx`-Datei ein und extrahiert Tabellenzeilen und Zellwerte (`{1, rows}` bei Erfolg).

#### `std/pdf_report.e` (Namespace: `pdf_report`)

* **Zweck:** Native Business-PDF-Engine: Generiert Standard-PDF-1.4-Geschäftsberichte, Monatsstatistiken, Rechnungen und Tabellenauszüge mit Firmenbannern, Metadatenkarten, Zebrastreifen und automatischer Mehrseiten-Paginierung.
* **Öffentliche Funktionen & Prozeduren (2):**
  * `public function create_report(sequence filepath, sequence title, sequence metadata, sequence headers, sequence rows, sequence options = {})`: Erstellt einen formatierten PDF-Geschäftsbericht mit Titelbanner, Metadaten, Tabellenlayout und Seitennummerierung ("Seite X von Y").
  * `public function export_table(sequence filepath, sequence title, sequence headers, sequence rows)`: Schneller Export einer Datentabelle als PDF-Dokument.

#### `std/auth.e` (Namespace: `auth`)

* **Zweck:** Enterprise-Sicherheits- & Authentifizierungs-Modul: PBKDF2-Passwort-Hashing mit 65.536 Iterationen und Salt, Timing-sichere Hash-Validierung, JSON Web Tokens (JWT HS256) und kryptografische Zufallstoken.
* **Öffentliche Funktionen & Prozeduren (5):**
  * `public function hash_password(sequence password, sequence salt = "")`: Erzeugt einen sicheren PBKDF2-HMAC-SHA256-Passworthash mit individuellem Salt.
  * `public function verify_password(sequence password, sequence hash_str)`: Prüft ein Klartext-Passwort gegen einen PBKDF2-Hash in konstanter Zeit (Schutz vor Timing-Angriffen).
  * `public function random_token(integer byte_count = 32)`: Generiert einen kryptografisch sicheren Zufallstoken in Hexadezimaldarstellung.
  * `public function create_jwt(sequence payload, sequence secret_key, integer expiry_secs = 3600)`: Erstellt ein signiertes JSON Web Token (JWT) mit HMAC-SHA256 und Ablaufzeit (`exp`).
  * `public function verify_jwt(sequence token, sequence secret_key)`: Validiert die Signatur und Ablaufzeit eines JWT-Tokens und liefert die Payload zurück (`{1, payload_json}`).

#### `std/session.e` (Namespace: `session`)

* **Zweck:** HTTP-Session-Management für Intranet- und Webanwendungen: Server-seitige Attribut-Verwaltung, automatische Cookie-Header-Erstellung (`Set-Cookie`) und Session-Lebenszeitüberwachung.
* **Öffentliche Funktionen & Prozeduren (7):**
  * `public function extract_sid(sequence cookie_header, sequence cookie_name = "EUI_SESSION")`: Liest die Session-ID aus einem HTTP-`Cookie`-Header aus.
  * `public function start(sequence cookie_str = "", sequence cookie_name = "EUI_SESSION")`: Startet eine neue Session oder setzt eine bestehende fort (`{sid, is_new}`).
  * `public procedure set(sequence sid, sequence key, object val)`: Speichert ein Schlüssel-Wert-Attribut in der Session.
  * `public function get(sequence sid, sequence key, object default_val = {})`: Liest ein Attribut aus der Session aus.
  * `public function has(sequence sid, sequence key)`: Prüft, ob ein Attribut in der Session existiert (1 = ja, 0 = nein).
  * `public procedure destroy(sequence sid)`: Beendet und löscht eine aktive Session.
  * `public function cookie_header(sequence sid, integer max_age = 86400, sequence cookie_name = "EUI_SESSION", sequence path = "/", integer http_only = 1)`: Erzeugt den HTTP-`Set-Cookie`-Header mit `HttpOnly`, `Path` und `SameSite=Lax`.

#### `std/cron.e` (Namespace: `cron`)

* **Zweck:** Integrierter Task-Scheduler: Führt wiederkehrende Hintergrundaufgaben (Intervall-Timer oder tägliche Uhrzeiten wie 02:00 Uhr) auf leichtgewichtigen Java 25 Virtual Threads aus.
* **Öffentliche Funktionen & Prozeduren (6):**
  * `public function schedule_interval(sequence name, atom interval_seconds, integer routine_id, sequence args = {})`: Registriert eine Aufgabe, die alle N Sekunden ausgeführt wird.
  * `public function schedule_daily(sequence name, integer hour, integer minute, integer routine_id, sequence args = {})`: Registriert eine tägliche Aufgabe zu einer festen Uhrzeit (HH:MM).
  * `public procedure start()`: Startet den Hintergrund-Scheduler-Thread.
  * `public procedure stop()`: Hält den Hintergrund-Scheduler an.
  * `public function list_jobs()`: Gibt eine Liste aller registrierten Jobs zurück.
  * `public function trigger_now(sequence name)`: Führt einen registrierten Job sofort einmalig aus.

#### `std/sse.e` (Namespace: `sse`)

* **Zweck:** Server-Sent Events (SSE) Streaming-Engine: Erzeugt W3C-konforme `text/event-stream`-Nachrichten für Push-Benachrichtigungen an Web-Browser ohne WebSocket-Overhead.
* **Öffentliche Funktionen & Prozeduren (2):**
  * `public function event(sequence event_name, sequence data, sequence id = "", integer retry_ms = 0)`: Formatiert eine SSE-Nachricht mit Event-Name, Datenblock (auch mehrzeilig) und optionaler ID.
  * `public function headers()`: Liefert die Standard-HTTP-Header für eine persistente SSE-Streamingverbindung.

#### `euphoria/info.e` (Namespace: `info`)

* **Zweck:** Compiler- und Interpreter-Laufzeitinformationen: VM-Versionsnummer, Build-Nummer, Plattformbezeichnung und Wortbreite.
* **Öffentliche Funktionen & Prozeduren (17):**
  * `public function platform_name()`: Gibt den Namen der aktuellen Plattform (z. B. 'Linux', 'Windows') zurück.
  * `public function arch_bits()`: Liefert die Bitbreite der virtuellen Maschine (64 unter Linux 64-Bit).
  * `public function version()`: Gibt die Versionsnummer der Euphorix-Laufzeitumgebung als Sequenz zurück.
  * `public function version_major()`: Liefert die Hauptversionsnummer (z. B. 1 oder 4).
  * `public function version_minor()`: Liefert die Nebenversionsnummer (z. B. 0 oder 1).
  * `public function version_patch()`: Liefert die Patch-Level-Nummer.
  * `public function version_node(integer full = 0, integer n = 12)`: Liefert die Build-Knoten-Information.
  * `public function version_revision()`: Gibt den Git-Commit-Hash oder Revisionsstring des Builds zurück.
  * `public function version_date(integer full = 0)`: Gibt das Build-Datum der VM zurück.
  * `public function version_type()`: Liefert den Releasetyp ('release', 'beta', 'development').
  * `public function version_string(integer full = 0)`: Liefert die formatierte Versionszeichenkette.
  * `public function version_string_short()`: Gibt die Kurzform der Versionsnummer zurück.
  * `public function version_string_long(integer full = 0)`: Liefert die ausführliche Versionsangabe inklusive Build- und JVM-Infos.
  * `public function euphoria_copyright()`: Gibt die Copyright-Information von OpenEuphoria zurück.
  * `public function pcre_copyright()`: Gibt die Copyright-Information der Regex-Bibliothek zurück.
  * `public function all_copyrights()`: Gibt eine formatierte Zusammenfassung aller Lizenzen und Urheberrechte zurück.
  * `public function start_time()`: Gibt den Systemzeitstempel des Programmstarts zurück.

---

### 2.8.13 Künstliche Intelligenz, MCP, LLM & RAG

#### `std/mcp.e` (Namespace: `mcp`)

* **Zweck:** Model Context Protocol (MCP, Spezifikation 2024-11-05): Verbindet Euphorix-Programme als MCP-Server mit modernen KI-Assistenten (Claude Desktop, Antigravity, Cursor) oder steuert externe Werkzeuge als autonomer MCP-Client über `stdio` (Subprozesse) oder HTTP mit Server-Sent Events (SSE).
* **Öffentliche Funktionen & Prozeduren (10):**
  * `public function server_create(sequence name, sequence version, sequence capabilities = {})`: Erstellt eine neue MCP-Server-Instanz mit Namen, Version und deklarierten Fähigkeiten.
  * `public function server_register_tool(sequence srv, sequence name, sequence description, sequence parameters, integer routine_id)`: Registriert ein ausführbares Werkzeug inklusive Parameter-JSON-Schema und ausführender Handler-Routine.
  * `public procedure server_run_stdio(sequence srv)`: Startet den Server im `stdio`-Modus (Standard Input/Output) für die Einbindung in KI-Desktop-Clients und CLI-Agenten.
  * `public procedure server_run_http(sequence srv, integer port = 8085)`: Startet den MCP-Server als leichtgewichtigen HTTP/SSE-Dienst auf dem angegebenen Port.
  * `public function client_stdio(sequence command_line)`: Startet einen MCP-Server als Subprozess über `stdio` und liefert das Client-Handle `{1, client}`.
  * `public function client_http(sequence base_url)`: Verbindet einen MCP-Client über HTTP/SSE mit einem entfernten MCP-Server.
  * `public function client_init(sequence cli, sequence client_name = "Euphorix-Client", sequence client_version = "1.0.0")`: Führt den Protokoll-Handshake (`initialize` und `notifications/initialized`) mit dem Server durch.
  * `public function client_list_tools(sequence cli)`: Ruft die Liste aller vom Server bereitgestellten Werkzeuge ab (`{1, tools_list, updated_cli}`).
  * `public function client_call_tool(sequence cli, sequence name, sequence arguments = {})`: Führt ein registriertes Werkzeug auf dem Server aus und liefert das textuelle Ergebnis (`{1, result_text, raw_json, updated_cli}`).
  * `public procedure client_close(sequence cli)`: Beendet die Verbindung zum MCP-Server und schließt alle Subprozess-Streams sauber.

#### `std/llm.e` (Namespace: `llm`)

* **Zweck:** Universeller Client für Large Language Models (LLMs) und semantische Vektoreinbettungen. Unterstützt 100% Offline-Betrieb (deterministische Mock-Engine), lokales Ollama (`/api/chat`, `/api/embeddings`), OpenAI (`gpt-4o-mini`, `/chat/completions`) und Anthropic Claude (`/v1/messages`).
* **Öffentliche Funktionen & Prozeduren (5):**
  * `public function client(integer provider, sequence options = {})`: Initialisiert einen LLM-Client für `PROVIDER_MOCK`, `PROVIDER_OLLAMA`, `PROVIDER_OPENAI` oder `PROVIDER_ANTHROPIC`.
  * `public function complete(sequence cli, sequence prompt, sequence options = {})`: Sendet einen Text-Prompt an das Sprachmodell und liefert die generierte Antwort (`{1, text, raw}`).
  * `public function chat(sequence cli, sequence messages, sequence options = {})`: Führt eine mehrstufige Chat-Konversation (`{role, content}`) mit konfigurierbarer `temperature` und `max_tokens` aus.
  * `public function embed(sequence cli, sequence text_str, sequence options = {})`: Berechnet einen normalisierten Vektor (64-dim TF-IDF Feature-Vektor im Mock-Modus oder hochdimensionale dichte Embeddings via Ollama/OpenAI).
  * `public function cosine_similarity(sequence vec_a, sequence vec_b)`: Berechnet die Kosinus-Ähnlichkeit zwischen zwei Vektoren im Bereich von 0.0 (orthogonal/unähnlich) bis 1.0 (identisch).

#### `std/rag.e` (Namespace: `rag`)

* **Zweck:** Retrieval-Augmented Generation (RAG) Engine: Durchsucht Dokumente und Fachhandbücher hybrid über SQLite Full-Text Search (FTS5 / BM25) und Cosine-Vektorähnlichkeit, augmentiert LLM-Prompts mit relevanten Kontextblöcken und generiert quellenbelegte Antworten.
* **Öffentliche Funktionen & Prozeduren (10):**
  * `public function create_kb(sequence name, sequence llm_client, sequence db_path = ":memory:")`: Erstellt eine neue RAG-Wissensdatenbank mit SQLite FTS5-Tabellen und Vektorspeicher.
  * `public procedure close_kb(sequence kb)`: Schließt die Wissensdatenbank und gibt alle SQLite-Ressourcen frei.
  * `public function chunk_text(sequence text_str, integer target_size = 500, integer overlap = 100)`: Zerlegt Fließtexte intelligent entlang von Absatz- und Satzgrenzen in überlappende Abschnitte.
  * `public function add_document(sequence kb, sequence doc_id, sequence title, sequence content, sequence metadata = {})`: Zerlegt ein Dokument automatisch in Abschnitte, generiert Embeddings und indiziert es in SQLite FTS5.
  * `public function add_text(sequence kb, sequence doc_id, sequence title, sequence chunk_text, integer chunk_index, sequence metadata = {})`: Fügt einen einzelnen vorverarbeiteten Textabschnitt in die Wissensbasis ein.
  * `public function retrieve(sequence kb, sequence query, integer top_k = 3, sequence mode = "hybrid")`: Führt eine hybride Recherche (BM25 + Cosine Similarity via Reciprocal Rank Fusion) durch und liefert die relevantesten Abschnitte.
  * `public function ask(sequence kb, sequence query, sequence options = {})`: Führt die komplette RAG-Pipeline aus (Retrieval, Prompt-Augmentation, LLM-Generierung und Quellenzuordnung).
  * `public function answer(sequence rag_result)`: Extrahiert den reinen Antworttext aus einem `ask()`-Ergebnis.
  * `public function sources(sequence rag_result)`: Extrahiert die Liste aller zitierten Quellen mit Titel, Abschnittsnummer und Relevanzbewertung.
  * `public function format_sources(sequence rag_result)`: Formatiert die Quellennachweise in eine übersichtliche, lesbare Zitierleiste.

---

## 3. Java-Interoperabilität & JAR-Integration (`std/java.e`)

Das Modul `std/java.e` ermöglicht den vollständigen, bidirektionalen Zugriff auf das Java 25-Ökosystem und beliebige externe JAR-Archive direkt aus OpenEuphoria.

### 3.1 Laden externer JAR-Dateien (`java:load_jar`)

Sie können beliebige `.jar`-Bibliotheken zur Laufzeit dynamisch in den Classpath laden:

```euphoria
include std/java.e as java

integer ok = java:load_jar("lib/meine_bibliothek.jar")
if not ok then
    puts(2, "Fehler: JAR konnte nicht geladen werden!\n")
end if
```

---

### 3.2 Klassenauflösung & Objekterzeugung

* **`java:find_class(sequence class_name) -> atom`**  
  Ermittelt das Klassen-Handle (`Class<?>`) anhand des vollqualifizierten Namens:
  ```euphoria
  atom cls_calc = java:find_class("com.beispiel.Calculator")
  ```
* **`java:new_object(object class_or_name, sequence args = {}) -> atom`**  
  Ruft den passenden Konstruktor auf und instanziiert das Java-Objekt. Gibt ein numerisches Handle (`> 0`) zurück:
  ```euphoria
  atom sb = java:new_object("java.lang.StringBuilder", {"Startwert: "})
  atom list = java:new_object("java.util.ArrayList", {})
  ```

---

### 3.3 Methodenaufrufe (statisch & dynamisch)

* **`java:call_method(atom handle, sequence method_name, sequence args = {}) -> object`**  
  Ruft eine Instanzmethode auf:
  ```euphoria
  java:call_method(sb, "append", {123})
  java:call_method(sb, "append", {" EUR"})
  sequence text = java:to_string(sb)   -- "Startwert: 123 EUR"
  ```
* **`java:call_static(object class_or_name, sequence method_name, sequence args = {}) -> object`**  
  Ruft eine statische Klassenmethode auf:
  ```euphoria
  atom zeit = java:call_static("java.lang.System", "currentTimeMillis", {})
  atom wurzel = java:call_static("java.lang.Math", "sqrt", {144.0})   -- 12.0
  atom maxi = java:call_static("java.lang.Math", "max", {10, 25})    -- 25
  ```

---

### 3.4 Lesen und Schreiben von Feldern

* **`java:get_field(atom obj_or_class, sequence field_name) -> object`**  
  Liest den Wert eines Feldes (Instanz- oder statisches Feld):
  ```euphoria
  atom max_int = java:get_field("java.lang.Integer", "MAX_VALUE")
  atom pi = java:get_field("java.lang.Math", "PI")
  ```
* **`java:set_field(atom obj_or_class, sequence field_name, object value)`**  
  Schreibt einen neuen Wert in ein zugängliches Feld:
  ```euphoria
  java:set_field(mein_obj, "konfiguration", "Produktion")
  ```

---

### 3.5 Automatisches Typ-Matching & Konvertierungen

Der Interop-Layer konvertiert Datentypen bidirektional und wählt automatisch die am besten passende Java-Methode anhand eines Scoring-Verfahrens aus:

| Euphoria-Typ | Java-Typen (automatische Konvertierung) |
|---|---|
| `integer` | `int`, `Integer`, `long`, `Long`, `short`, `byte`, `boolean` (`!= 0`) |
| `atom` (Float) | `double`, `Double`, `float`, `Float` |
| `sequence` (String) | `java.lang.String`, `java.lang.CharSequence` (UTF-8) |
| `sequence` (Zahlen) | `byte[]`, `int[]`, `long[]`, `double[]` |
| `sequence` (Listen/Objekte) | `java.util.List<?>`, `java.util.Collection<?>`, `java.lang.String[]`, `java.lang.Object[]` (rekursiv) |
| `sequence` (Key/Value-Paare) | `java.util.Map<String, Object>` |
| Java-Handle (`atom > 0`) | Referenz auf registrierte Java-Instanz |
| `0` | `null` |

*Reflection-Caching:* Aufgelöste Methoden und Konstruktoren werden pro `(Klasse, Name, Signatur)` in einem `ConcurrentHashMap`-Cache abgelegt, sodass wiederholte Aufrufe ohne erneuten `Class.getMethods()`-Scan laufen.

---

### 3.5a Handle-Freigabe (`java:free`) & Fehlerdiagnose (`java:last_error`)

Für langlebige Server und Schleifen können nicht mehr benötigte Java-Handles explizit freigegeben und Java-Exceptions gezielt ausgewertet werden:

```euphoria
include std/java.e as java

atom sb = java:new_object("java.lang.StringBuilder", {"Hallo"})
java:call_method(sb, "append", {" Welt"})
sequence s = java:to_string(sb)
java:free(sb)   -- Handle aus OBJECT_REGISTRY entfernen (GC kann Objekt freigeben)

-- Fehlerdiagnose nach fehlgeschlagenem Java-Aufruf
atom bad = java:call_static("java.lang.Integer", "parseInt", {"keine-zahl"})
sequence err = java:last_error()   -- "NumberFormatException: For input string: \"keine-zahl\""
```

---

### 3.6 Ereignis-Listener & Callbacks (`java:create_listener`)

Über **`java:create_listener(sequence interface_name, integer routine_id)`** erzeugt die Laufzeitumgebung einen dynamischen `java.lang.reflect.Proxy`. Wenn Swing oder ein Java-Framework eine Event-Methode aufruft, wird der Aufruf automatisch an die entsprechende Euphoria-Routine weitergeleitet:

```euphoria
procedure on_button_click(atom sender)
    puts(1, "Button wurde geklickt!\n")
end procedure

atom listener = java:create_listener("java.awt.event.ActionListener", routine_id("on_button_click"))
java:call_method(btn, "addActionListener", {listener})
```
*Die Handles bleiben identisch:* Ruft ein Callback auf `sender` auf, entspricht der Wert exakt dem Handle, das bei der Erzeugung des Widgets vergeben wurde (`sender = btn`).

---

### 3.7 Subprozess-Pipes mit Virtual Threads

Für das Ausführen externer Linux-Befehle mit voller Streaming-Kontrolle stehen Virtual-Thread-Pipes bereit:

```euphoria
atom pipe = java:pipe_open("uname -a", java:PIPE_READ)
sequence zeile = java:pipe_read_line(pipe)
puts(1, "System: " & zeile & "\n")
java:pipe_close(pipe)
```

---

## 4. Eigenständiger Hybrid HTTP/HTTPS + ESP Webserver (`euphorix-httpd`) & Project Leyden AOT-Cache

Seit dem Verzicht auf Swing/`java.desktop` ist Euphorix eine **100 % Headless Server-, Web- und CLI-Plattform** mit eingebautem Produktions-Webserver (`eu.HttpdServer`).

### 4.1 Konfiguration via `httpd.json` & CLI-Flags
```bash
# Beispiel-Konfiguration erzeugen:
./euphorix-httpd --init-config httpd.json

# Demo starten (HTTP :8080, HTTPS :8443 Self-Signed, On-the-Fly ESP):
./euphorix-httpd demo/httpd/httpd.json

# Oder direkt mit dem 42-MB-Single-Binary (ohne Java-Installation):
./euphorix-standalone --serve demo/httpd/httpd.json
```
Statische Dateien (HTML, CSS, JS, Bilder, PDFs, Fonts) werden ohne VM-Umweg direkt durch Java-25-Loom Virtual Threads mit `ETag`/`304`, `HEAD`, Byte-`Range` (`206`), `gzip` und striktem Path-Traversal-/Dotfile-Schutz ausgeliefert. Dynamische `*.esp`-Seiten laufen parallel über einen gepoolten In-Process-VM-Bridge-Pool (inkl. Clean URLs wie `/rechner` → `rechner.esp` und Voll-Euphorix-JSP-Modus).

### 4.2 HTTPS mit Zero-Downtime Zertifikat-Hot-Reload & Multi-Domain SNI
* **PEM-Zertifikatsketten (`fullchain.pem` + `privkey.pem`)**, **PKCS#12/JKS** und **Auto-Self-Signed Dev-Modus** (`--self-signed`).
* **Zero-Downtime Hot-Reload:** Überwacht Dateiänderungen an Zertifikat/Key (`tls.reload_interval_seconds`, Standard 10 s) und tauscht den aktiven `X509ExtendedKeyManager` im laufenden Betrieb ohne Neustart aus (ideal für Certbot/Let's Encrypt).
* **Multi-Domain Virtual Hosts & SNI (`vhosts`):** Host-Header-Routing auf eigene Webroots sowie eigene TLS-Zertifikate pro Domain per SNI auf Port 443.
* **HTTP → HTTPS 301 Redirect (`--redirect-https`):** Automatische Umleitung inkl. HSTS-Header.

### 4.3 Streaming-Reverse-Proxy, PBKDF2 Basic Auth, Rate-Limiting & CIDR-IP-Filter
* **Streaming-Reverse-Proxy (`proxies`):** Longest-Prefix-Forwarding inkl. `strip_prefix`, `X-Forwarded-*`, SSE-/LLM-Live-Streaming (`ofInputStream`) und `502`/`504`-Fehlerbehandlung.
* **Basic Auth (`auth`):** Pfadbasierte Authentifizierung mit PBKDF2-HMAC-SHA256 (`./euphorix-httpd --hash-password "geheim"`, kompatibel zu `std/auth.e`); der angemeldete Benutzer steht in ESP als `<%= auth_user %>` bereit.
* **Rate-Limiting (`rate_limit`):** Pro-IP Token-Bucket (`429 Too Many Requests` + `Retry-After`).
* **CIDR-IP-Filter (`access`):** Global und pro Pfad (`allow`/`deny` mit IPv4/IPv6-Subnetzmasken).
* **Rotierende Access-Logs (`access_log_file`):** Größenbasierte Rotation für `systemd`-Dauerbetrieb.

### 4.4 ESP-Response-Steuerung (Cookies, Redirects, Status) & Multipart-Datei-Uploads
Jede `.esp`-Seite (In-Process und Voll-Euphorix-JSP-Modus) kann HTTP-Antworten direkt steuern:
* `esp:set_status(code)`, `esp:set_content_type(ctype)`, `esp:set_header(k, v)`
* `esp:set_cookie(name, val, max_age, path, http_only, secure, same_site)`, `esp:delete_cookie(name)`
* `esp:redirect(url, status)` (z. B. Post/Redirect/Get nach Formular-Speicherung)
* **Multipart-Datei-Uploads (`multipart/form-data`):** Hochgeladene Dateien stehen im ESP-Kontext unter `files` (`filename`, `content_type`, `size`, `temp_path`) bereit und werden nach Request-Ende automatisch bereinigt.

### 4.5 JDK 25 Project Leyden AOT-Cache (`make aot`)
`make aot` (automatisch Teil von `make java`) trainiert per `tools/aot_train.ex` die AOT-Caches `euphorix.aot` und `runtime.aot` (JEP 514/515). Die Launcher `euphorix`, `euphorix-rt`, `euphorix-httpd` sowie `euphorix-standalone` (erzeugt beim ersten Entpacken automatisch einen lokalen Cache) verkürzen damit die Kaltstartzeit um **50–62 %** (ca. **120–130 ms**). Deaktivierbar via `EUPHORIX_NO_AOT=1`.

---

## 5. UTF-8 String-Verarbeitung (`std/utf8.e` & VM-Engine)

### 5.1 Vollständige UTF-8-Integration im Java 25 Interpreter
1. **String-Literale im Quellcode**:
   Der Lexer liest Quellcodedateien im UTF-8-Format ein. Zeichen `> 127` (z. B. `ä`, `ö`, `ü`, `ß`, `€`) werden als echte UTF-8-Multi-Byte-Sequenzen in die Bytecode-Konstantentabelle eingetragen (`"ü"` $\rightarrow$ `{195, 188}`).
2. **Robuste Konvertierung in `Value.toUtf8String()`**:
   Beim Übertragen an Java (Swing-GUI, JDBC, HTTP, JSON) decodiert die VM die Bytesequenzen verlustfrei. Sollten unvollständige Einzelbytes vorliegen, greift ein automatischer Fallback auf ISO-8859-1, sodass niemals fehlerhafte Zeichen (`\uFFFD`) im GUI oder in der Ausgabe entstehen.

### 5.2 Zeichengenaue Unicode-Operationen (`std/utf8.e`)
* `utf8:len(s)`: Anzahl der tatsächlichen Unicode-Zeichen (Codepoints).
* `utf8:slice(s, start_cp, end_cp)`: Schneidet nach Zeichenposition statt Byte-Index.
* `utf8:upper(s)` / `utf8:lower(s)`: Echte Unicode-Groß-/Kleinschreibung für alle Alphabete und Umlaute.
* `utf8:to_codepoints(s)` / `utf8:from_codepoints(cps)`: Umwandlung in 32-Bit-Unicode-Zahlen (z. B. `'€'` $\rightarrow$ `8364`).

---

## 6. JSON & RFC 9535 JSONPath (`std/json.e`)

### 6.1 JSON-Parsing & Serialisierung (`std/json.e`)
Das Modul `std/json.e` nutzt intern **Jackson Databind**:
* Schnelles Parsen und Pretty-Printing (`json:parse`, `json:stringify`, `json:pretty`).
* Direkte Kompatibilität mit Datenbank-Ergebnissen (`sqlite:query_assoc`, `pgsql:query_assoc`).

### 6.2 RFC 9535 JSONPath Engine mit Pfadabfragen
* **RFC 9535 JSONPath**: Direkte Auswertung komplexer Pfadausdrücke mit Filtern:
  ```euphoria
  sequence r = json:path_query(doc, "$.store.book[?(@.price < 10)].title")
  ```

---

## 7. JSON-Schema Draft 2020-12 (`std/json_schema.e`)

### 7.1 Deklarative Schema-Validierung nach Draft 2020-12
Validiert JSON-Datenstrukturen gegen den aktuellen Standard **Draft 2020-12**:
* `json_schema:validate(data, schema) -> sequence`: Gibt `{valid, error_list}` zurück.
* `json_schema:is_valid(data, schema) -> integer`: Schnelle boolesche Prüfung (`1` oder `0`).

---

## 8. Dokumenten- & Tabellenformate: XML, CSV, Excel & PDF (`std/xml.e`, `std/csv.e`, `std/excel.e`, `std/pdf_report.e`)

Euphorix bietet umfassende Standardmodule für die Erstellung, Verarbeitung und den Austausch strukturierter Dokumente, Geschäftsberichte und Tabellenkalkulationen, vollständig autark und ohne externe Fremdbibliotheken.

### 8.1 XML DOM, W3C XPath 1.0 & XSD-Validierung (`std/xml.e`)

Basiert auf den JDK-eigenen XML-Engines (`javax.xml.parsers`, `javax.xml.xpath`, `javax.xml.validation`):
* **DOM**: `xml:parse(xml_str)`, `xml:stringify(node)`, `xml:element()`, `xml:tag()`, `xml:text()`, `xml:attr()`.
* **W3C XPath 1.0**: `xml:xpath(doc, "//katalog/buch[@id='B1']/titel")` oder Skalarfunktionen `xml:xpath(doc, "sum(//preis)")`.
* **XSD Schema-Validierung**: `xml:validate_xsd(doc, xsd_str)`.

### 8.2 RFC 4180 High-Performance CSV-Engine (`std/csv.e`)

Das Modul `std/csv.e` garantiert strikte Konformität mit dem RFC 4180 Standard bei maximaler Verarbeitungsgeschwindigkeit:

* `csv:write_file(sequence filepath, sequence headers, sequence rows, integer delimiter = ',', integer quote_all = 0)`: Schreibt tabellarische Daten in eine CSV-Datei.
* `csv:read_file(sequence filepath, integer delimiter = ',', integer has_header = 1)`: Liest eine CSV-Datei ein und trennt Header von Datenzeilen (`{headers, rows}`).
* `csv:to_csv(sequence headers, sequence rows, integer delimiter = ',', integer quote_all = 0)`: Konvertiert Daten in einen CSV-formatierten String im Speicher.
* `csv:parse(sequence csv_text, integer delimiter = ',')`: Zerlegt einen CSV-String in Zeilen und Spalten.
* `csv:format_field(object val, integer delimiter = ',', integer quote_all = 0)`: Formatiert einen einzelnen Zellwert mit automatischer Anführungszeichen-Maskierung (`"` wird zu `""`).

Unterstützt konfigurierbare Trennzeichen (Komma `,`, Semikolon `;`, Tabulator `\t` für TSV, Pipe `|`) sowie mehrzeilige Textfelder mit eingebetteten Zeilenumbrüchen (`CRLF`).

### 8.3 Native Microsoft Excel OpenXML-Engine (`std/excel.e`)

Das Modul `std/excel.e` implementiert eine native OpenXML-Engine (OOXML / `.xlsx`), die Arbeitsmappen direkt über die Java 25 VM erzeugt und einliest. Es ist keine Installation von Microsoft Office oder Apache POI erforderlich. Die generierten Dateien öffnen fehlerfrei in Microsoft Excel (2007–2024 / 365), LibreOffice Calc, Google Sheets und Apple Numbers.

* `excel:write_file(sequence filepath, sequence headers, sequence rows, sequence sheet_name = "Tabelle1")`: Erzeugt eine echte formatierte Excel-Arbeitsmappe.
  * Erkennt automatisch Ganzzahlen, Fließkommazahlen und Text.
  * Formatiert Kopfzeilen automatisch mit blauem Füllhintergrund (`#365F91`), weißem Fettdruck und Zentrierung.
  * Erstellt die vollständige OpenXML-Containerstruktur (`[Content_Types].xml`, `_rels/.rels`, `xl/workbook.xml`, `xl/styles.xml`, `xl/worksheets/sheet1.xml`).
* `excel:read_file(sequence filepath)`: Liest eine vorhandene `.xlsx`-Datei ein, löst Shared Strings auf und liefert `{status, rows}` zurück.
* `excel:export_table(filepath, headers, rows, sheet_name)`: Komfortable Export-Funktion für Datenbankabfragen.

```euphoria
include std/excel.e as excel

sequence headers = {"KundenNr", "Name", "Ort", "Umsatz"}
sequence rows = {
    {1001, "Müller Maschinenbau", "München", 84500.50},
    {1002, "Schmidt IT", "Berlin", 42300.00}
}
excel:write_file("kunden.xlsx", headers, rows, "Kundenliste")
```

### 8.4 Standard PDF 1.4 Business-Report Generator (`std/pdf_report.e`)

`std/pdf_report.e` erzeugt professionelle, druckreife PDF-Geschäftsberichte im Standard-Format PDF 1.4 direkt aus Euphorix-Datenstrukturen heraus:

* `pdf_report:create_report(filepath, title, metadata, headers, rows, options = {})`:
  * **Kopfbereich:** Hochwertiges farbiges Banner mit Dokumententitel und Erstellungsdatum.
  * **Metadaten:** Übersichtliche Schlüssel-Wert-Karten (z. B. Mandant, Berichtszeitraum, Kostenstelle).
  * **Datentabelle:** Automatische Spaltenbreiten, dunkle Kopfzeile, elegante Zebrastreifen-Schattierung für optimale Lesbarkeit.
  * **Zahlenformatierung:** Numerische Werte werden automatisch rechtsbündig ausgerichtet.
  * **Paginierung:** Fußzeile mit automatischer Seitennummerierung ("Seite X von Y").
* `pdf_report:export_table(filepath, title, headers, rows)`: Schneller tabellarischer PDF-Export ohne Metadatenkasten.

Das vollständige Anwendungsbeispiel zum Zusammenspiel von CSV, Excel und PDF-Reporting befindet sich in [examples/09_excel_und_csv_demo.ex](file:///home/volkix/prj/intpret/examples/09_excel_und_csv_demo.ex).

---

## 9. SQL-Datenbanken: SQLite 3 (`std/sqlite.e`) & PostgreSQL (`std/pgsql.e`)

### 9.1 Eingebettete SQLite 3 Datenbank (`std/sqlite.e`)
Die SQLite-Engine ist autark über JDBC eingebunden und unterstützt dateibasierte Datenbanken sowie `:memory:`-Instanzen.

### 9.2 Enterprise PostgreSQL Datenbank (`std/pgsql.e`)
Der PostgreSQL-Treiber bietet hochskalierbaren Enterprise-Zugriff inklusive Connection Pooling und SSL.

Beide Module bieten eine **identische, einheitliche API** über JDBC:

| Funktion | SQLite 3 (`std/sqlite.e`) | PostgreSQL (`std/pgsql.e`) |
|---|---|---|
| Verbinden | `sqlite:open("daten.db")` | `pgsql:open("postgresql://user:pass@host:5432/db")` |
| Schließen | `sqlite:close(db)` | `pgsql:close(db)` |
| DDL/DML | `sqlite:exec(db, sql, params)` | `pgsql:exec(db, sql, params)` |
| SELECT (Zeilen) | `sqlite:query(db, sql, params)` | `pgsql:query(db, sql, params)` |
| SELECT (JSON-Objekte) | `sqlite:query_assoc(db, sql, params)` | `pgsql:query_assoc(db, sql, params)` |
| Einzelwert | `sqlite:query_value(db, sql, params)` | `pgsql:query_value(db, sql, params)` |
| Transaktionen | `sqlite:begin`, `commit`, `rollback` | `pgsql:begin`, `commit`, `rollback` |

---

## 10. Web-Server, Microservices, Sicherheit & Realtime (`std/http.e`, `std/auth.e`, `std/session.e`, `std/sse.e`)

Euphorix bietet einen kompletten Web- und Microservice-Stack mit asynchronem Client, integriertem HTTP-Server, kryptografischer Sicherheit, Session-Handling und Live-Event-Streaming.

### 10.1 HTTP- & HTTPS-Client (`std/http.e`)

Basiert auf dem modernen Java 25 `HttpClient`:
* `http:get(url, headers = {})`, `http:post(url, body, headers = {})`, `http:post_json(url, json_data, headers = {})`, `http:put`, `http:delete_req`, `http:request`.
* Automatische TLS/SSL-Zertifikatsvalidierung, Timeouts, benutzerdefinierte Header und transparente HTTP/2-Aushandlung.

### 10.2 Integrierter Web-Server & REST-Routing (`std/http.e`)

Leichtgewichtiger, integrierter HTTP-Server basierend auf Java 25 Virtual Threads – jede eingehende Verbindung wird nebenläufig ohne Thread-Erschöpfung verarbeitet:
* `http:server_create(port)`: Erzeugt eine Server-Instanz auf dem gewünschten Port.
* `http:route(srv, method, path, handler_rid)`: Registriert Endpunkte (`GET`, `POST`, `PUT`, `DELETE` oder `*`).
* `http:response_json(status, body)`: Hilfsfunktion zum Senden formatierter JSON-Antworten.
* `http:server_background(srv)`: Führt den Server asynchron im Hintergrund aus.

### 10.3 Enterprise-Sicherheit: PBKDF2 & JWT HS256 (`std/auth.e`)

Für geschützte Web-APIs und Benutzerkonten integriert `std/auth.e` moderne kryptografische Standards:

* **Sicheres Passwort-Hashing (PBKDF2)**:
  * 65.536 Iterationen mit HMAC-SHA256 und 16 Byte kryptografischem Zufalls-Salt (`SecureRandom`).
  * `auth:hash_password(password)`: Erzeugt formatierte Hashes (`pbkdf2:sha256:65536:<salt>:<hash>`).
  * `auth:verify_password(password, hash_str)`: Verifiziert Passwörter in konstanter Zeit (`MessageDigest.isEqual`), immun gegen Seitenkanal-Timing-Angriffe.
* **JSON Web Tokens (JWT)**:
  * RFC 7519 konforme Tokens mit Signaturalgorithmus HMAC-SHA256 (HS256).
  * `auth:create_jwt(payload_json, secret_key, expiry_secs = 3600)`: Erzeugt signierten JWT-Token mit automatischem Ablauf-Claim `exp`.
  * `auth:verify_jwt(token, secret_key)`: Validiert Signatur und Ablaufzeit. Liefert `{1, payload_json}` oder `{0, "Fehler"}`.
* **Kryptografische Zufallstoken**:
  * `auth:random_token(byte_count = 32)`: Erzeugt hoch-entropische Hex-Token für CSRF-Schutz und API-Keys.

```euphoria
include std/auth.e as auth

sequence token = auth:create_jwt(`{"user":"admin","role":"root"}`, "geheim", 3600)
sequence res = auth:verify_jwt(token, "geheim")
```

### 10.4 HTTP Session- & Cookie-Management (`std/session.e`)

Das Modul `std/session.e` verwaltet serverseitige Benutzersitzungen mit konfigurierbarer Lebensdauer (TTL):

* `session:start(cookie_header, cookie_name = "EUI_SESSION")`: Liest eine bestehende Sitzungs-ID aus dem Cookie oder erzeugt eine neue (`{sid, is_new}`).
* `session:set(sid, key, val)` & `session:get(sid, key, default_val)`: Speichert und liest beliebige Euphorix-Datenstrukturen.
* `session:destroy(sid)`: Beendet die Sitzung und gibt Ressourcen frei.
* `session:cookie_header(sid, max_age, cookie_name, path, http_only)`: Erzeugt standardisierte `Set-Cookie`-Header mit gesetztem `HttpOnly`, `SameSite=Lax` und `Path=/`.

Ein vollständiges Code-Beispiel für Auth, JWT und Sessions ist in [examples/10_auth_jwt_und_session_demo.ex](file:///home/volkix/prj/intpret/examples/10_auth_jwt_und_session_demo.ex) verfügbar.

### 10.5 Realtime Server-Sent Events (SSE) Push (`std/sse.e`)

Server-Sent Events ermöglichen das unidirektionale Streamen von Live-Daten, Status-Updates und Telemetrie an Browser ohne Polling:

* `sse:event(event_name, data, id = "")`: Formatiert W3C-Standard-SSE-Nachrichten (`event: ...\ndata: ...\nid: ...\n\n`).
* `sse:message(data)`: Einfache Daten-Nachricht.
* `sse:comment(text)`: Kommentar-Frame als Keep-Alive-Heartbeat gegen Timeouts.
* `sse:headers()`: Korrekte HTTP-Streaming-Header (`text/event-stream`, `no-cache`, `keep-alive`).

---

## 11. Dual-Stack Netzwerk & Sockets (`std/socket.e` & `std/net/dns.e`)

### 11.1 Dual-Stack IPv4 & IPv6 Sockets (`std/socket.e`)
NIO-Socketkanäle für performante IPv4- und IPv6-Netzwerkverbindungen:
* `sockets:tcp_connect(host, port, timeout_ms)`
* `sockets:tcp_listen(port, bind_addr, backlog)`
* `sockets:tcp_accept(srv_sock, timeout_ms)`
* `sockets:send_all(sock, data)`
* `sockets:recv_line(sock)`

### 11.2 DNS-Namensauflösung & URLs (`std/net/dns.e`, `std/net/url.e`)
Auflösung von Hostnamen in IP-Adressen und Parsing von URLs nach RFC 3986.

---

## 12. Demos, Beispiele & Ausführung

### 12.1 Praxisbeispiele & Demos im Überblick
Alle Beispielprogramme befinden sich in `demo/` und `examples/` und können direkt ausgeführt werden.

### 12.2 Ausführen der Demonstrationsprogramme

```bash
# 1. Interaktive Desktop-GUI starten (Swing / FlatLaf)
./euphorix demo/gui_demo.ex

# 2. REST-API Microservice mit SQLite & Schema-Validierung
./euphorix examples/05_rest_api_microservice.ex

# 3. Datenbank-Integrationstests (SQLite & PostgreSQL)
./euphorix examples/04_sqlite_datenbank.ex
./euphorix examples/06_postgresql_datenbank.ex

# 4. XML, XPath & XSD Validierung
./euphorix examples/03_xml_xpath_xsd.ex

# 5. SAP UI5 Web Components Cockpit
./euphorix examples/07_sapui5_webcomponents_demo.ex

# 6. Autarke Web-UI Suite (VS-UI) & DataGrid
./euphorix examples/08_vsui_cockpit_demo.ex
./euphorix demo/vsui_demo.ex

# 7. Excel (.xlsx), CSV & PDF Business-Reporting
./euphorix examples/09_excel_und_csv_demo.ex

# 8. Enterprise-Sicherheit: Auth, PBKDF2, JWT & HTTP-Sessions
./euphorix examples/10_auth_jwt_und_session_demo.ex

# 9. VSUI: Formularvalidierung, Drag & Drop Upload & SVG-Charts
./euphorix examples/11_vsui_charts_und_upload_demo.ex

# 10. Background Task Scheduler (Cron) & Realtime SSE
./euphorix examples/20_cron_scheduler_demo.ex

# 11. Euphorix Server Pages (ESP) – On-the-Fly HTML & Nicht-HTML Templates (JSP/PHP-Stil)
./euphorix demo/esp_demo.ex
./euphorix examples/esp_non_html_demo.ex

# 12. Vollbild-TUI Cockpit im Browser (std/vstui.e auf Port 8092)
./euphorix demo/vstui_demo.ex

# 13. Systemd Service Unit Generator für Linux-Dienste
./euphorix tools/make_service.ex examples/05_rest_api_microservice.ex euphorix-api "REST API" volkix

# 14. Alle Testsuiten ausführen (Java 25 Runner, inkl. ESP & VS-TUI)
./tools/run_all_tests ./euphorix tests/t_gui.e tests/t_java_interop.e tests/t_concurrency.ex tests/t_esp.e tests/t_vstui.e
```

---

## 13. Moderne Nebenläufigkeit: Virtual Threads, Async/Await & Channels (`std/thread.e`, `std/channel.e`, `std/task.e`, `std/cron.e`)

Durch die Umstellung auf Java 25 Virtual Threads (Project Loom) überwindet OpenEuphoria die historische Beschränkung auf Single-Core-Multitasking. Blockierende Netzwerk-, Datenbank- oder Datei-Operationen blockieren nie wieder das Gesamtsystem. Drei eng integrierte Wege decken alle Anwendungsfälle ab:

### 13.1 Weg 1: Klassische Tasks mit Virtual Threads (`task:create_thread`)

Das Modul `std/task.e` behält 100 % Abwärtskompatibilität zum bisherigen kooperativen Scheduler, bietet aber mit `create_thread` den direkten Sprung auf Java 25 Virtual Threads:

```euphoria
include std/task.e
include std/thread.e

procedure worker(sequence name)
    for i = 1 to 5 do
        thread:sleep(0.1) -- Blockiert NICHT das Hauptprogramm!
        printf(1, "Task %s: Schritt %d\n", {name, i})
    end for
end procedure

-- Startet als preemptiver Virtual Thread auf separaten CPU-Kernen:
atom t1 = task:create_thread(routine_id("worker"), {"A"})
atom t2 = task:create_thread(routine_id("worker"), {"B"})
```

### 13.2 Weg 2: Channels / Go-Style Concurrency (`std/channel.e`)

Thread-sichere Röhren (CSP - Communicating Sequential Processes) ermöglichen synchronisationsfreie Datenübertragung ohne Locks oder Race Conditions:

```euphoria
include std/thread.e
include std/channel.e

atom ch = channel:new(10) -- Pufferkapazität 10

procedure producer(atom out_ch)
    for i = 1 to 5 do
        channel:send(out_ch, sprintf("Paket #%d", {i}))
    end for
    channel:close(out_ch)
end procedure

thread:spawn(routine_id("producer"), {ch})

-- Verbraucher liest bis Channel geschlossen ist:
while 1 do
    sequence msg = channel:receive(ch)
    if msg[1] != channel:OK then exit end if
    printf(1, "Empfangen: %s\n", {msg[2]})
end while
```

### 13.3 Weg 3: Async / Await Futures (`std/thread.e`)

Das ergonomischste Muster für Entwickler: Asynchrone Jobs starten und Ergebnisse synchron abholen, wenn sie benötigt werden:

```euphoria
include std/thread.e

function compute_pi_chunk(atom terms)
    atom sum = 0
    -- Aufwändige mathematische Berechnung...
    return sum
end function

-- Parallel im Hintergrund starten:
atom job1 = thread:async(routine_id("compute_pi_chunk"), {1000000})
atom job2 = thread:async(routine_id("compute_pi_chunk"), {2000000})

-- Hauptprogramm macht derweil andere Dinge (z.B. GUI-Events verarbeiten)
if not thread:is_done(job1) then
    puts(1, "Job 1 rechnet noch...\n")
end if

-- Auf Ergebnisse warten:
atom res1 = thread:await(job1)
atom res2 = thread:await(job2)

-- Oder mehrere Jobs auf einmal abholen:
-- sequence alle_ergebnisse = thread:await_all({job1, job2})
```

### 13.4 Weg 4: Hintergrundaufgaben & Task-Scheduler (`std/cron.e`)

Mit `std/cron.e` können zeitgesteuerte Hintergrundaufgaben direkt im Euphorix-Prozess ausgeführt werden, ohne externe Cronjobs oder Hilfsskripte zu benötigen. Aufgaben laufen in separaten Java 25 Virtual Threads und blockieren weder die Programmausführung noch laufende Web-Anfragen:

* `cron:schedule_interval(sequence name, atom interval_seconds, integer routine_id, sequence args = {})`: Führt eine Euphorix-Prozedur alle N Sekunden periodisch aus.
* `cron:schedule_daily(sequence name, integer hour, integer minute, integer routine_id, sequence args = {})`: Führt eine Aufgabe täglich zu einer festen Uhrzeit aus (z. B. täglicher Datenabgleich um 02:30 Uhr).
* `cron:start()` & `cron:stop()`: Startet bzw. stoppt den Scheduler-Hintergrunddienst geordnet.

```euphoria
include std/cron.e as cron
include std/thread.e as thread

procedure aufraeumen()
    puts(1, "Temporäre Dateien gelöscht.\n")
end procedure

-- Alle 60 Sekunden ausführen
integer job_id = cron:schedule_interval("cleanup", 60, routine_id("aufraeumen"))
cron:start()
```

Ein vollständiges Anwendungsbeispiel befindet sich in [examples/20_cron_scheduler_demo.ex](file:///home/volkix/prj/intpret/examples/20_cron_scheduler_demo.ex).

---

## 14. Web-Anwendungen mit SAP UI5 Web Components 2.29 (`std/ui5.e`)

Das Modul `std/ui5.e` bringt die standardisierten **SAP UI5 Web Components (targeting v2.29)** direkt in das Euphorix-Ökosystem:

### 14.1 Architektur & Fiori Horizon Design

* **Zero Node.js / Zero Build-Step**: Entwickler schreiben reine OpenEuphoria-Syntax. Keine `package.json`, kein Webpack/Vite oder Angular/React nötig.
* **SAP Fiori Themes**: Vollständige Unterstützung für `THEME_HORIZON` (*Morning Horizon*), `THEME_HORIZON_DARK` (*Evening Horizon*) und `THEME_FIORI_3`.
* **Standard HTML5 Web Components**: Standard-Elemente wie `<ui5-shellbar>`, `<ui5-card>`, `<ui5-table>`, `<ui5-button>`, `<ui5-input>`, `<ui5-dialog>`, `<ui5-toast>`, `<ui5-badge>`, `<ui5-datepicker>`, `<ui5-switch>` usw.
* **Offline-Fallback**: Eingebettete CSS-Stile stellen sicher, dass das Fiori-Layout auch ohne aktive Internetverbindung mit sauberer Typografie und Farben dargestellt wird.

### 14.2 Komponenten-Übersicht & Deklaration

```euphoria
include std/ui5.e as ui5

-- ShellBar (Kopfzeile mit Avatar, Suche, Benachrichtigungen)
sequence sb = ui5:shellbar("Meine Firma", "Enterprise ERP", {{"profile", "VS"}})

-- Fiori Card
sequence crd = ui5:card("Offene Tickets", "<p>3 Dringende Aufgaben</p>", {
    {"subtitle", "Status: Aktiv"},
    {"icon", "order-status"}
})

-- Interaktive Tabelle
sequence tbl = ui5:table(
    {{"ID", "80px"}, {"Titel", ""}, {"Status", "120px"}},
    {
        {"#1", "Server-Wartung", ui5:badge("Erledigt", 8)},
        {"#2", "DB Backup", ui5:badge("Dringend", 2)}
    }
)

-- Eingabeelemente
sequence inp = ui5:input("task_title", "", {{"placeholder", "Aufgabe..."}, {"icon", "edit"}})
sequence btn = ui5:button("btn_add", "Hinzufügen", {{"design", ui5:DESIGN_EMPHASIZED}, {"icon", "add"}, {"action", "add_item"}})
```

### 14.3 Reaktive Euphorix-Bridge & Live DOM-Updates

Klicks und Formulareingaben werden vom integrierten Bridge-Skript automatisch an serverseitige `routine_id`-Handler übergeben. Die Antwort aktualisiert gezielt den DOM ohne Seiten-Reload:

```euphoria
function on_add_item(sequence ctx)
    sequence title = ui5:val(ctx, "task_title")
    if length(title) = 0 then
        return ui5:updates({
            ui5:set_value_state("task_title", ui5:STATE_ERROR, "Titel erforderlich!"),
            ui5:toast_show("app_toast", "Fehler!")
        })
    end if

    -- In SQLite / PostgreSQL speichern
    sqlite:exec(db, "INSERT INTO items (name) VALUES (?);", {title})

    -- Reaktive Updates zurück an den Browser
    return ui5:updates({
        ui5:patch("table_container", render_table()),
        ui5:set_val("task_title", ""),
        ui5:toast_show("app_toast", "Gespeichert!")
    })
end function
```

### 14.4 Vollständiges Anwendungsbeispiel (`examples/07_sapui5_webcomponents_demo.ex`)

Das vollständige, lauffähige Anwendungsbeispiel eines Fiori Horizon Enterprise Cockpits mit SQLite-Anbindung befindet sich in [examples/07_sapui5_webcomponents_demo.ex](file:///home/volkix/prj/intpret/examples/07_sapui5_webcomponents_demo.ex). Es kann direkt über `./euphorix examples/07_sapui5_webcomponents_demo.ex` ausgeführt werden.

---

## 15. Autarke High-Density Web-UI Suite (`std/vsui.e`)

Als leichtgewichtige, autarke Alternative zu monolithischen Frontend-Frameworks integriert Euphorix mit `std/vsui.e` ein vollwertiges Enterprise-Webframework. Es verbindet zwei der produktivsten Architekturmodelle der Web-Entwicklung zu einer homogenen Einheit: die **hypermedia-getriebene Einfachheit von HTMX** und das **serverseitige, typisierte Komponentenmodell von Vaadin**.

### 15.1 Architektur & Philosophie: Die Symbiose aus HTMX und Vaadin

Moderne Enterprise-Webanwendungen leiden häufig unter immenser Build-Komplexität (Node.js, Webpack/Vite, npm-Abhängigkeiten) und redundanten REST/DTO-Abstraktionsschichten. `std/vsui.e` eliminiert diesen Overhead vollständig, indem es die Stärken zweier bewährter Ansätze vereint:

```
┌──────────────────────────────────────────────────────────────────┐
│              BROWSER / CLIENT (Zero-Build ES6 UI)                │
│  - Reine native ES6-Module (html/lib2/) & CSS (html/css/)        │
│  - High-Density Enterprise Styling (globalblauklein.css)         │
│  - Lokale Komponenten (vsgrid, vsnuminput, vstreeview, etc.)     │
└──────────────────┬───────────────────────────▲───────────────────┘
                   │                           │
                   │ POST /__vs_event          │ Reactive Patches (JSON)
                   │ (Button-Klicks, Change,   │ (patch, setValue,
                   │  Formular-Werte)          │  setXYWH, toast...)
                   │                           │
┌──────────────────▼───────────────────────────┴───────────────────┐
│              EUPHORIX SERVER (Backend / OpenEuphoria)            │
│  - std/vsui.e (Autarker HTTP-Server auf Basis von std/http.e)    │
│  - Serverseitiges Komponenten-Rendering (SSR) in reinem Euphoria │
│  - Event-Handler (routine_id) führen Geschäftslogik direkt aus   │
│  - Direkter In-Memory-Zugriff auf SQLite, PostgreSQL und EDS     │
└──────────────────────────────────────────────────────────────────┘
```

#### Was es mit HTMX teilt:
* **Hypermedia / Server-Driven UI**: Der Server liefert fertiges HTML und behält die Hoheit über Geschäftslogik, Validierung und Statusübergänge.
* **Kein SPA-Build-Overhead**: Völliger Verzicht auf Node.js, npm, Webpack, Vite, React oder Vue sowie riesige `node_modules`-Verzeichnisse. Der Browser lädt sauberes HTML5 und native ES6-Module.
* **Flackerfreie Partial DOM-Updates**: Nutzeraktionen lösen keine Full-Page-Reloads (`F5`) aus. Stattdessen sendet der Server zielgerichtete JSON-Patches (`vsui:updates`), die gezielt betroffene DOM-Knoten im Browser austauschen oder manipulieren (`vsui:patch`, `vsui:set_val`).

#### Was es mit Vaadin teilt:
* **Backend-Zentriertes Komponentenmodell**: Die gesamte Benutzeroberfläche wird deklarativ in der Hauptprogrammiersprache (reines OpenEuphoria statt Java) deklariert: `vsui:button()`, `vsui:grid()`, `vsui:tabs()`, `vsui:splitter()`, `vsui:numinput()`.
* **Kein REST-API / DTO Glue-Code**: Entwickler müssen keine manuellen REST-Endpunkte, DTO-Serialisierer, Validierungs-Pipelines und Frontend-Fetch-Aufrufe schreiben, nur um einen Button mit einer Datenbankaktion zu verknüpfen. Events rufen direkt Backend-Handler (`routine_id`) auf.
* **Direkte Datenbank- & Thread-Nähe**: Event-Handler laufen direkt auf dem Server unmittelbar neben transaktionalen Datenbanken (SQLite, PostgreSQL, EDS) und Java 25 Loom Virtual Threads. Datenänderungen werden atomar ausgeführt und die UI sofort aktualisiert.

#### Der Euphorix-Enterprise-Vorteil:
1. **Kompakte High-Density Arbeitsplatz-Ergonomie**: Im Gegensatz zu Consumer-Frameworks mit weitläufigen Weißräumen bieten [globalblauklein.css](file:///home/volkix/prj/intpret/html/css/globalblauklein.css) und [vs.css](file:///home/volkix/prj/intpret/html/css/vs.css) kompakte, monospace-optimierte Layouts für datenintensive ERP-, CRM-, Lager- und Dispositionssysteme.
2. **Kaufmännische Präzision**: Lokalisierte Zahlenformatierung ([vsnumber.js](file:///home/volkix/prj/intpret/html/lib2/vsnumber.js) & `vsnuminput.js`) mit konfigurierbaren Nachkommastellen (`nk`), deutscher DIN 5008 Formatierung (`50.000,00 €`), rechtsbündigen Monospace-Ziffern und automatischer Blur-Formatierung.
3. **Pixelgenaue Positionierung**: Desktop-artige Koordinatenplatzierung (`setXYWH`, `opt_xywh(x, y, w, h)`) und automatische Fenster- bzw. Parent-Zentrierung (`centerWinX`, `centerWinY` via [ldom.js](file:///home/volkix/prj/intpret/html/lib2/ldom.js)).
4. **100% Autark & Offline-fähig**: Sämtliche Assets liegen lokal im Verzeichnis `html/`. Keine externen CDNs, keine Telemetrie, kein Internetzugriff erforderlich.

### 15.2 Vollständige 22-Komponenten-Suite (`html/lib2/components/`)

`std/vsui.e` bietet Euphorix-Konstruktoren für ausnahmslos alle Komponenten der `lib2`-Bibliothek:

| Komponente | Euphorix-Funktion | Beschreibung / Feature |
| :--- | :--- | :--- |
| **Button** | `vsui:button(id, text, opts)` | Nativer `.vs-button` mit Klick-Event-Weiterleitung & Aktions-Dispatch |
| **Input** | `vsui:input(id, val, opts)` | Standard-Texteingabefeld `.vs-input` |
| **Zahlenfeld** | `vsui:numinput(id, val, nk, opts)` | Kaufmännisches Zahlenfeld (`vs-number`) mit `nk` Nachkommastellen und `vsnumber.js`-Formatierung |
| **Datumsfeld** | `vsui:dateinput(id, val, opts)` | HTML5 Datumsselektor `.vs-date` mit zentrierter Ausrichtung |
| **Zeitfeld** | `vsui:timeinput(id, val, opts)` | HTML5 Zeitauswahl `.vs-time` |
| **Checkbox** | `vsui:check(id, label, checked, opts)` | Checkbox mit Textbeschriftung `.vs-check` |
| **Textarea** | `vsui:textarea(id, val, rows, opts)` | Mehrzeiliges Texteingabefeld `.vs-input` |
| **Dropdown** | `vsui:combo(id, items, selected, opts)` | Dropdown-Auswahlbox `.vs-combo` |
| **Label** | `vsui:ui_label(text, for_id, opts)` | Feldbeschriftung `.vs-label` |
| **Fieldset** | `vsui:group(legend, content, opts)` | Gruppierungsrahmen `.vs-group` mit Titellegende |
| **Panel** | `vsui:panel(id, title, content, opts)` | Karte/Container `.vs-panel` mit blauem Header |
| **Collapse** | `vsui:collapse(id, sections, open_first, opts)` | Klappbare Abschnitte (`<details>` / `<summary>`) |
| **DataGrid** | `vsui:grid(id, cols, rows, opts)` | Tabellenkomponente mit **Sticky-Header**, **Client-Live-Suche** und automatischem **Mobile-Card-View** |
| **Tabs** | `vsui:tabs(id, tabs_list, opts)` | Reiter-Navigation mit dynamischer Umschaltung und horizontalem Mobile-Swipe |
| **Modal** | `vsui:modal(id, title, content, footer, opts)` | Zentrierter Popup-Dialog mit Abdunklungs-Overlay (mobil Vollbild) |
| **Splitter** | `vsui:splitter(id, left, right, pct, opts)` | 2-Spalten-Container mit anpassbarer Breitenaufteilung |
| **Blocker** | `vsui:blocker(id, zindex, opts)` | Vollflächiger UI-Overlay-Sperrbildschirm (`div.blocker`) mit dynamischem Z-Index |
| **Treeview** | `vsui:treeview(id, nodes, opts)` | Hierarchische Baumstruktur (`ul.vs-treeview`) mit aufklappbaren Knoten (`▼`) |
| **Kontextmenü** | `vsui:with_contextmenu(html, items)` | Rechtsklick-Kontextmenü mit Aktions-Triggern und Trennlinien |
| **Tooltip** | `vsui:with_tooltip(html, text)` | Schwebender Hinweistext mittig über dem Zielelement |
| **Datei-Upload** | `vsui:upload(id, target_url, opts)` | Drag & Drop Dropzone mit Fortschrittsanzeige und Dateidialog |
| **SVG-Charts** | `vsui:chart(id, type, lbls, data, opts)` | Server-gerenderte responsive Vektordiagramme (`bar`, `line`, `pie`, `doughnut`) |

### 15.3 Integrierter Asset-Server (`/lib2/*`, `/css/*`, `/img/*`)

Der integrierte Server in `std/vsui.e` bedient Anfragen für statische Dateien automatisch direkt aus dem lokalen `html/`-Verzeichnis des Projekts:
* `/css/globalblauklein.css`, `/css/vs.css` und `/css/vs-mobile.css`
* `/lib2/ldom.js`, `/lib2/vsevent.js`, `/lib2/ui.js`, `/lib2/vsgrid.js`, `/lib2/vsnumber.js`
* `/lib2/components/*` (sämtliche 22 Modulkomponenten)
* `/img/*` (Logos, Icons) und `/app/*`

Die MIME-Types werden anhand der Dateiendung automatisch ermittelt (`application/javascript`, `text/css`, `image/png`, `font/woff2`, etc.).

### 15.4 Reaktive Event-Bridge mit `vsevent` & DOM-Patches

Das Frontend sammelt bei Nutzerinteraktionen (`button_click`, `changevalue`) alle Formularwerte ein und sendet sie per POST an `/__vs_event`. Dabei nutzt die Bridge intelligent die komponentenspezifische Methode `.getValue()`, wodurch formatierte Zahlen oder standardisierte Datumsangaben fehlerfrei typisiert übertragen werden.

Der Euphorix-Server antwortet mit einer Liste reaktiver Patches (`vsui:updates({...})`):

| Patch-Funktion | Parameter | Wirkung im Browser |
| :--- | :--- | :--- |
| `vsui:patch(id, html)` | `id, html` | Ersetzt den `innerHTML` des Zielelements |
| `vsui:append_html(id, html)` | `id, html` | Hängt HTML am Ende des Elements an (`beforeend`) |
| `vsui:set_val(id, val)` | `id, val` | Setzt den Wert und ruft `.setValue(val)` auf |
| `vsui:grid_set_data(id, data)` | `id, data` | **Neu:** Aktualisiert DataGrid-Zeilen direkt per JSON ohne HTML-Neuaufbau |
| `vsui:set_focus(id)` | `id` | **Neu:** Setzt den Tastaturfokus direkt in das Zielfeld |
| `vsui:set_enabled(id, bool)` | `id, 0/1` | **Neu:** Aktiviert oder sperrt Eingabefelder und Buttons |
| `vsui:set_visible(id, bool)` | `id, 0/1` | **Neu:** Blendet Elemente ein oder aus (`display: none` / `''`) |
| `vsui:set_css(id, prop, val)` | `id, prop, val` | **Neu:** Dynamisches Inline-Styling (z. B. rote Rahmen bei Validierung) |
| `vsui:set_class(id, cls, act)` | `id, cls, act` | **Neu:** Fügt CSS-Klassen hinzu, entfernt sie oder schaltet sie um |
| `vsui:clear_form(container_id)`| `container_id` | **Neu:** Leert alle Formularfelder innerhalb des Containers |
| `vsui:toast_show(txt, type, ms)`| `txt, type, ms`| Blendet eine schwebende Erfolgs- oder Fehlermeldung ein |
| `vsui:modal_open(id)` / `close`| `id` | Öffnet oder schließt ein modales Dialogfenster |
| `vsui:redirect(url)` | `url` | Leitet den Browser auf eine neue URL weiter |

```euphoria
function on_save_kunde(sequence ctx)
    sequence name = vsui:val(ctx, "txt_name")
    sequence kdnr = vsui:val(ctx, "txt_kdnr")
    atom     umsatz = vsui:val_num(ctx, "num_umsatz")
    
    -- In SQLite speichern...
    sqlite:exec(db, "INSERT INTO kunden (kdnr, name, umsatz) VALUES (?, ?, ?);", {kdnr, name, umsatz})
    
    -- Frische Kundenzeilen holen
    sequence frische_kunden = sqlite:query_all(db, "SELECT kdnr, name, umsatz FROM kunden ORDER BY kdnr DESC;")
    
    return vsui:updates({
        vsui:grid_set_data("grid_kunden", frische_kunden),
        vsui:clear_form("form_kunde"),
        vsui:set_focus("txt_kdnr"),
        vsui:toast_show("Kunde erfolgreich angelegt!", vsui:TOAST_SUCCESS)
    })
end function
```

### 15.5 Pixelgenaue Positionierung & Fensterzentrierung (`ldom.setXYWH`, `opt_xywh`)

Im Unterschied zu herkömmlichen Web-Frameworks, die Entwickler bei Desktop-ähnlichen Dialogen zu komplexen CSS-Regeln zwingen, integriert `std/vsui.e` eine direkte pixelgenaue Koordinatensteuerung über das [ldom.js](file:///home/volkix/prj/intpret/html/lib2/ldom.js)-Koordinatensystem:

* **In Euphoria-Komponenten-Deklarationen (`opt_xywh`)**:
  Jeder Komponenten-Konstruktor akzeptiert `vsui:opt_xywh(x, y, w, h)`:
  ```euphoria
  -- Button bei X=100, Y=250 mit Breite 180px und Höhe 36px positionieren:
  sequence btn = vsui:button("btn_save", "Speichern", {vsui:opt_xywh(100, 250, 180, 36)})

  -- DataGrid in einem festen Workspace-Bereich platzieren:
  sequence grid = vsui:grid("grd_kunden", cols, rows, {vsui:opt_xywh(20, 80, 900, 500)})
  ```
* **Dynamische serverseitige Patches**:
  * `vsui:set_xywh(id, x, y, w, h)`: Positioniert und skaliert beliebige DOM-Elemente zur Laufzeit via `ldom: setXYWH`.
  * `vsui:center_win(id, axis = "both")`: Zentriert ein Element horizontal und/oder vertikal im Browserfenster (`centerWinX`, `centerWinY`).
  * `vsui:center_parent(id, axis = "both")`: Zentriert ein Element relativ zu seinem übergeordneten Parent-Container (`centerX`, `centerY`).

### 15.6 Kaufmännische Präzision & Deutsche Zahlenformatierung (`vsnumber.js`)

Das Standard-HTML5 `<input type="number">` erzwingt den internationalen Punkt als Dezimaltrennzeichen und unterstützt keine Tausendertrennpunkte – für deutsche ERP- und Finanzsoftware unbrauchbar. `std/vsui.e` löst dieses Problem über die integrierte [vsnumber.js](file:///home/volkix/prj/intpret/html/lib2/vsnumber.js)-Engine:

* **Konfigurierbare Nachkommastellen (`nk`)**: `vsui:numinput(id, value, nk, options)` setzt die gewünschte Genauigkeit (`nk = 2` für Euro-Beträge, `0` für Ganzzahlen, `4` für Umrechnungskurse).
* **Automatische Blur-Formatierung**: Benutzer können `1234,5` oder `1234.5` eintippen; beim Verlassen des Feldes (`blur`) formatiert der Browser den Wert automatisch zu `1.234,50` via `vsnumber.fz(val, nk)`.
* **Kaufmännisches High-Density Styling**: Formatierte Felder erhalten die CSS-Klasse `.vs-number` aus `globalblauklein.css`, wodurch Zahlen rechtsbündig in einer lesefreundlichen Monospace-Schrift dargestellt werden.
* **Bidirektionale Konvertierung in Euphoria**:
  * `vsui:format_num_de(val, nk)`: Formatiert numerische Atoms in lokalisierte Strings (z. B. `50000.5` -> `"50.000,50"`).
  * `vsui:parse_num_de(str)`: Parst sowohl deutsche (`"1.234,56"`) als auch internationale (`"1234.56"`) Formatstrings robust in rohe Euphoria-Atoms.
  * `vsui:val_num(ctx, id)`: Komfortfunktion, die übertragene Formularwerte direkt als Zahl ausliest und typisiert zurückgibt.

### 15.7 Mobile Responsiveness & Touch-Ergonomie (`vs-mobile.css`)

Über das automatisch eingebundene Stylesheet `/css/vs-mobile.css` passt sich die gesamte `vsui`-Suite nahtlos an Smartphones und Tablets (Breakpoints `<= 768px`) an, ohne die Desktop-Bedienung zu verändern:

* **Eingabe-Zoom-Stopp (iOS Safari)**: Alle Formularfelder (`.vs-input`, `.vs-combo`, `.vs-spreadsheet-search`) erhalten auf Mobilgeräten `font-size: 16px;`, wodurch das störende automatische Hineinzoomen auf iPhones unterbunden wird.
* **Touch-Ziele nach Fitts's Law**: Buttons und Eingabefelder bieten eine Mindesthöhe von 42px mit vergrößerten Klickflächen für Daumenbedienung.
* **DataGrid Card-View**: Auf Bildschirmen `<= 768px` transformiert CSS das tabellarische `vsgrid` automatisch in eine strukturierte Kartenansicht (Card-View). Die Spaltentitel werden über das Attribut `data-label` vor jedem Feld angezeigt.
* **Horizontales Wischen für Tabs**: `.vs-tabs` unterstützen flüssiges horizontales Swipen mit Touch-Momentum, ohne die Kopfleiste vertikal umzubrechen.
* **Splitter & Modale**: `.vs-splitter-container` stapelt Seitenbereiche vertikal untereinander, und Modaldialoge passen sich als Vollbild-Dialoge mit flüssigem Scrollbereich an.

### 15.8 Formularvalidierung & Fehlertooltips (`vsui:field_error`)

Für robuste Formulareingaben bietet `std/vsui.e` eine direkte reaktive Fehler-Feedback-Bridge zwischen Server und Browser. Wenn eine serverseitige Validierung fehlschlägt, kann das entsprechende Eingabefeld rot markiert und mit einem erklärenden Tooltip versehen werden:

* `vsui:field_error(id, error_msg)`: Erzeugt einen reaktiven DOM-Patch, der dem Eingabeelement die Klasse `.vs-input-error` zuweist und direkt darunter einen Fehlerhinweis `<div class="vs-field-error-tip">` einblendet.
* `vsui:field_clear_error(id)`: Entfernt die Fehlermarkierung und den Tooltip wieder.
* `vsui:validate_required(ctx, field_id, field_label)`: Hilfsfunktion zur schnellen Pflichtfeldprüfung. Gibt `{1, ""}` zurück, wenn das Feld ausgefüllt ist, oder `{0, "Das Feld '...' darf nicht leer sein."}`.

```euphoria
function on_submit_form(sequence ctx)
    sequence email = vsui:val(ctx, "txt_email")
    if length(email) = 0 then
        return vsui:updates({
            vsui:field_error("txt_email", "Bitte geben Sie eine gültige E-Mail-Adresse an."),
            vsui:set_focus("txt_email")
        })
    end if
    
    return vsui:updates({
        vsui:field_clear_error("txt_email"),
        vsui:toast_show("Eingaben erfolgreich validiert!", vsui:TOAST_SUCCESS)
    })
end function
```

### 15.9 Drag & Drop Datei-Upload Dropzone (`vsui:upload`)

Mit `vsui:upload` steht eine einsatzbereite Datei-Upload-Komponente zur Verfügung, die Drag-and-Drop, Dateidialog-Auswahl und Fortschrittsanzeige nativ unterstützt:

* `vsui:upload(id, target_url, options)`: Erzeugt das Dropzone-Markup `.vs-upload-dropzone` mit Upload-Icon, Hinweistext und Ladebalken.
* **Optionen:**
  * `"prompt"`: Benutzerdefinierter Beschriftungstext (z. B. `"Excel- oder CSV-Datei hier ablegen"`).
  * `"accept"`: Erlaubte MIME-Typen oder Dateiendungen (z. B. `".xlsx,.csv,.pdf"`).

```euphoria
sequence upload_box = vsui:upload("my_dropzone", "/api/upload", {
    {"prompt", "Geschäftsbericht (XLSX, CSV) hier ablegen oder durchsuchen"},
    {"accept", ".xlsx,.csv"}
})
```

### 15.10 Native Responsive SVG-Charts (`vsui:chart`)

Euphorix enthält eine vollständig autarke SVG-Diagramm-Engine. Charts werden direkt auf dem Server als leichtgewichtiges, responsives SVG (`viewBox="0 0 600 300"`) gerendert – ganz ohne externe JavaScript-Bibliotheken (kein Chart.js, D3 oder Canvas):

* `vsui:chart(id, chart_type, labels, datasets, options)`: Erzeugt ein SVG-Diagramm.
  * `chart_type`: `"bar"` (Balkendiagramm), `"line"` (Liniendiagramm), `"pie"` (Tortendiagramm) oder `"doughnut"` (Donut-Diagramm).
  * `labels`: Sequenz von Beschriftungs-Strings, z. B. `{"Jan", "Feb", "Mär", "Apr"}`.
  * `datasets`: Sequenz von Datenserien im Format `{ {name, {val1, val2, ...}}, ... }`.
  * `options`: Zusätzliche Optionen wie `{"title", "Monatsumsatz 2026"}`.
* `vsui:chart_set_data(id, chart_type, labels, datasets)`: Erzeugt einen Live-Patch, um ein bestehendes Diagramm per SSE oder Event-Bridge ohne Seiten-Reload in Echtzeit zu aktualisieren.

### 15.11 Vollständige Anwendungsbeispiele & Demos (`demo/vsui_demo.ex`, `examples/08_vsui_cockpit_demo.ex`, `examples/11_vsui_charts_und_upload_demo.ex`)

Euphorix bietet drei abgestimmte Demonstrations- und Testprogramme, die 100% aller Komponenten und Funktionen aus Kapitel 15 abdecken:

1. **Interaktives All-in-One Flaggschiff-Cockpit**: [demo/vsui_demo.ex](file:///home/volkix/prj/intpret/demo/vsui_demo.ex)
   * **100% Komponentenabdeckung**: Führt sämtliche Komponenten aus Kapitel 15 in einer interaktiven Web-Anwendung auf Port 8089 zusammen (DataGrid mit Sticky-Header & Suche, Splitter-Details, Tab-Navigation, Formularfelder für Text, Datum, Uhrzeit, Zahlen und Notizen, serverseitige Pflichtfeld- und E-Mail-Validierung mit Fehlertooltips, interaktive responsive SVG-Diagramme mit Live-Update per Button sowie Drag & Drop Datei-Upload).
   * **Starten & im Browser öffnen**:
     ```bash
     ./euphorix demo/vsui_demo.ex
     # Im Browser öffnen: http://127.0.0.1:8089/
     ```

2. **Automatisierter End-to-End Test & Headless-Prüfung**: [examples/08_vsui_cockpit_demo.ex](file:///home/volkix/prj/intpret/examples/08_vsui_cockpit_demo.ex)
   * Führt einen vollautomatischen Integrations- und Funktionstest durch: Startet den Hintergrundserver, lädt statische CSS- und JS-Assets per HTTP GET herunter, validiert die HTML- und DataGrid-Generierung, sendet synthetische Klick-Events an `/__vs_event`, prüft reaktive DOM-Patches und verifiziert Datenbankoperationen in SQLite:
     ```bash
     ./euphorix examples/08_vsui_cockpit_demo.ex
     ```

3. **Fokussiertes Dashboard für SVG-Charts & Upload**: [examples/11_vsui_charts_und_upload_demo.ex](file:///home/volkix/prj/intpret/examples/11_vsui_charts_und_upload_demo.ex)
   * Kompaktes Codebeispiel für den gezielten Einsatz von server-gerenderten SVG-Balken- und Doughnut-Diagrammen, Drag & Drop Upload und E-Mail-Validierung:
     ```bash
     ./euphorix examples/11_vsui_charts_und_upload_demo.ex --run
     # Im Browser öffnen: http://127.0.0.1:8092/
     ```

---

## 16. Künstliche Intelligenz: Autonome Agenten, Model Context Protocol (MCP), RAG & LLMs (`std/mcp.e`, `std/rag.e`, `std/llm.e`)

Euphorix 1.0 integriert native Enterprise-Schnittstellen für moderne künstliche Intelligenz und autonome Agenten. Über drei aufeinander abgestimmte Module lässt sich jede Euphorix-Anwendung wahlweise als **MCP-Server** für KI-Assistenten (wie Claude Desktop, Antigravity oder Cursor) bereitstellen, als **autonomer Agent mit eigenem MCP-Client** betreiben oder mit **RAG (Retrieval-Augmented Generation)** an unternehmenseigene Wissensbestände anbinden.

### 16.1 Architektur: Das Zusammenspiel von LLM, MCP und RAG

Ein moderner KI-Agent stützt sich auf drei zentrale Säulen:

```
                      Benutzeranfrage / Task
                                │
                                ▼
         ┌──────────────────────────────────────────────┐
         │          LLM & AGENTEN-ORCHESTRATOR          │
         │                 (std/llm.e)                  │
         │  • Intent-Erkennung & Aktionsplanung         │
         │  • Multi-Source Synthese & Bericht           │
         └───────────────┬──────────────┬───────────────┘
                         │              │
       MCP-Tool Aufrufe  │              │  RAG-Recherche
       (Live-Aktionen)   │              │  (Handbuch/Wissen)
                         ▼              ▼
         ┌──────────────────────┐ ┌──────────────────────┐
         │      MCP-CLIENT      │ │      RAG-ENGINE      │
         │     (std/mcp.e)      │ │     (std/rag.e)      │
         └──────────┬───────────┘ └──────────┬───────────┘
                    │ stdio / SSE            │ SQL MATCH
                    ▼                        ▼
         ┌──────────────────────┐ ┌──────────────────────┐
         │      MCP-SERVER      │ │  SQLite FTS5 + BM25  │
         │     (std/mcp.e)      │ │   + Cosine-Vektoren  │
         └──────────┬───────────┘ └──────────────────────┘
                    │ SQL
                    ▼
         ┌──────────────────────┐
         │    LIVE-DATENBANK    │
         │ (Kunden, Aufträge,   │
         │  Lager, ERP-Status)  │
         └──────────────────────┘
```

1. **LLM (`std/llm.e`) – Das Gehirn:**
   Interpretiert Benutzeranfragen, entscheidet über den Aufruf externer Werkzeuge und führt am Ende strukturierte Daten und Regeltexte zu einer fundierten Antwort zusammen.
2. **MCP-Server & Client (`std/mcp.e`) – Die Hände:**
   Führt kontrollierte Lese- und Schreibaktionen in Live-Systemen aus (z. B. Kunde suchen, Lagerbestand prüfen, Auftrag in SQLite anlegen).
3. **RAG-Engine (`std/rag.e`) – Das Langzeitgedächtnis:**
   Durchsucht unstrukturierte Dokumente (Richtlinien, Verträge, Handbücher) per Volltext- (BM25) und Vektorsuche und liefert belegbare Textabschnitte mit Quellenangaben.

---

### 16.2 Wann LLM + MCP allein genügen (und wann RAG benötigt wird)

In der Praxis besteht oft der Irrglaube, dass jedes KI-System zwingend eine RAG-Pipeline benötigt. **Für klassische Datenbank-, ERP- und CRM-Anwendungen reichen LLM + MCP vollkommen aus!**

| Kriterium | LLM + MCP (Direkter Werkzeug-Zugriff) | RAG (Dokumenten-Vektorsuche) |
| :--- | :--- | :--- |
| **Primärer Datenbestand** | Strukturierte relationale Daten (Tabellen, Spalten, IDs, Status, Fremdschlüssel). | Unstrukturierte Fließtexte (PDFs, Handbücher, AGBs, E-Mails, Support-Tickets). |
| **Präzision & Berechnungen** | **100% mathematisch exakt**: SQL-Queries berechnen Summen, Durchschnitte und Zählungen direkt auf der Datenbank. | **Probabilistisch**: Das LLM muss Zahlen aus Textabschnitten extrahieren und schätzen (Halluzinationsgefahr). |
| **Aktualität** | **Echtzeit (Zero-Latency)**: Jedes Tool liest den sekundengenauen Live-Stand der Datenbank. | **Verzögert**: Dokumente müssen vorab gechunkt, vektorisiert und in Indexen gespeichert werden. |
| **Aktionen & Write-Operationen** | **Schreibend & Ausführend**: Kann Datensätze anlegen (`INSERT`), ändern (`UPDATE`) oder E-Mails versenden. | **Rein lesend**: Dient ausschließlich der passiven Informationsbeschaffung. |
| **Empfohlener Einsatz** | **90% aller betrieblichen ERP/CRM-Workflows**: Auftragsstatus, Kundenhistorie, Bestandsabfragen. | **Ergänzung für unstrukturierte Texte**: Richtlinien nachschlagen, Fehlerdiagnose nach Handbuch. |

> [!TIP]
> **RAG als MCP-Werkzeug:** Sie müssen sich nicht zwischen beiden Ansätzen entscheiden. Wenn Sie Dokumente durchsuchen wollen, implementieren Sie RAG einfach als ein weiteres MCP-Tool (`tool: handbuch_suchen(thema)`). Für das LLM ist RAG dann lediglich ein spezialisiertes Werkzeug unter vielen!

---

### 16.3 Model Context Protocol (MCP) – Server & Client (`std/mcp.e`)

Das Model Context Protocol (MCP, offizielle Spezifikation 2024-11-05) ist der moderne Standard, um KI-Modelle sicher mit lokalen Datenquellen und Programmen zu verbinden.

#### 16.3.1 Einen eigenen MCP-Server für Datenbanken & Werkzeuge erstellen

Ein Euphorix-MCP-Server deklariert Werkzeuge mit JSON-Schema-Parametern und registriert Handler-Routinen:

```euphoria
include std/mcp.e as mcp
include std/sqlite.e as sqlite

-- 1. Server-Instanz anlegen
sequence srv = mcp:server_create("Euphorix-CRM-Server", "1.0.0")

-- 2. Werkzeug-Handler definieren
function handle_kunden_suche(sequence args)
    sequence term = ""
    for i = 1 to length(args) do
        if equal(args[i][1], "suchbegriff") then term = args[i][2] end if
    end for
    
    -- SQLite-Query ausführen
    sequence sql = sprintf("SELECT kdnr, name, ort, status FROM kunden WHERE name LIKE '%%%s%%'", {term})
    sequence res = sqlite:query(db, sql)
    -- Formatierte Antwort an den Agenten zurückgeben
    return {1, "Gefundene Kunden: " & sprint(res), {}}
end function

-- 3. Werkzeug mit Parametern registrieren
srv = mcp:server_register_tool(srv,
    "kunden_suchen",
    "Durchsucht den Kundenstamm im SQLite-ERP nach Namen oder Ort",
    {
        {"suchbegriff", "string", "Firmenname oder Suchbegriff", 1}
    },
    routine_id("handle_kunden_suche")
)

-- 4. Server im gewünschten Modus starten
-- Für Claude Desktop / Subprozesse (stdio):
mcp:server_run_stdio(srv)

-- Für Web- und Netzwerk-Zugriff via HTTP/SSE:
-- mcp:server_run_http(srv, 8085)
```

#### 16.3.2 Der MCP-Client: Werkzeuge dynamisch auflisten und ausführen

Ein Euphorix-Programm kann als autonomer MCP-Client beliebige MCP-Server steuern:

```euphoria
include std/mcp.e as mcp

-- 1. MCP-Server per stdio als Subprozess starten
sequence res = mcp:client_stdio("./euphorix examples/12_mcp_server_demo.ex --stdio")
sequence client = res[2]

-- 2. Handshake initialisieren
sequence init = mcp:client_init(client, "Euphorix-Agent", "1.0.0")
client = init[3]

-- 3. Verfügbare Werkzeuge abfragen
sequence tools_res = mcp:client_list_tools(client)
client = tools_res[3]

-- 4. Werkzeug gezielt ausführen
sequence call_res = mcp:client_call_tool(client, "kunden_suchen", {{"suchbegriff", "Schulze"}})
client = call_res[4]
puts(1, "Antwort vom Server:
" & call_res[2] & "
")

-- 5. Verbindung schließen
mcp:client_close(client)
```

---

### 16.4 Universeller LLM-Client (`std/llm.e`)

Das Modul `std/llm.e` bietet eine einheitliche, anbieterunabhängige Schnittstelle für Chat-Completions und Vektor-Embeddings.

#### 16.4.1 Anbindung von lokalem Ollama, OpenAI & Claude

```euphoria
include std/llm.e as llm

-- 1. 100% Offline-Betrieb (Keine externen Daemons oder Internetverbindung nötig)
sequence cli_mock = llm:client(llm:PROVIDER_MOCK)

-- 2. Lokales Ollama (z. B. Llama 3, Mistral, Qwen)
sequence cli_ollama = llm:client(llm:PROVIDER_OLLAMA, {
    {"model", "llama3:latest"},
    {"base_url", "http://localhost:11434"}
})

-- 3. OpenAI Cloud-API
sequence cli_openai = llm:client(llm:PROVIDER_OPENAI, {
    {"model", "gpt-4o-mini"},
    {"api_key", "sk-..."}
})

-- 4. Anthropic Claude API
sequence cli_claude = llm:client(llm:PROVIDER_ANTHROPIC, {
    {"model", "claude-3-5-sonnet-20241022"},
    {"api_key", "sk-ant-..."}
})
```

#### 16.4.2 Text-Generierung & Chat

```euphoria
-- Einfache Text-Vervollständigung
sequence reply = llm:complete(cli_ollama, "Fasse die Vorteile von SQLite in 2 Sätzen zusammen.")
puts(1, reply[2] & "
")

-- Strukturierter Chat mit Rollen (System, User, Assistant)
sequence messages = {
    {"system", "Du bist ein präziser ERP-Berater."},
    {"user", "Welche Zahlungskonditionen gelten für A-Kunden?"}
}
sequence chat_res = llm:chat(cli_ollama, messages, {{"temperature", 0.3}})
puts(1, chat_res[2] & "
")
```

#### 16.4.3 Generierung von Vektor-Embeddings & Ähnlichkeitsberechnung

```euphoria
-- 64-dimensionaler normalisierter Einbettungsvektor
sequence v1 = llm:embed(cli_mock, "Kunde bezahlt Rechnung mit Skonto")
sequence v2 = llm:embed(cli_mock, "Zahlungseingang mit Skontoabzug verbucht")

-- Kosinus-Ähnlichkeit (1.0 = identisch, 0.0 = orthogonal)
atom sim = llm:cosine_similarity(v1, v2)
printf(1, "Semantische Ähnlichkeit: %.2f%%
", {sim * 100.0})
```

---

### 16.5 Retrieval-Augmented Generation mit SQLite FTS5 & Vektoren (`std/rag.e`)

Die RAG-Engine verbindet SQLite Full-Text Search (FTS5 mit BM25-Ranking) und semantische Vektor-Embeddings zu einem **hybriden Retrieval-System**.

#### 16.5.1 Smart Document Chunking mit Überlappung

```euphoria
include std/rag.e as rag
include std/llm.e as llm

-- Wissensdatenbank in Datei oder In-Memory anlegen
sequence kb = rag:create_kb("unternehmens_wissen", llm_cli, ":memory:")

-- Dokumente mit automatischem Smart-Chunking (Absatz- & Satzgrenzen) indizieren
integer chunks = rag:add_document(kb, "DOC-01", "Vertriebshandbuch 2026", 
    "Kundenkategorie A: Erhalten 15% Sonderrabatt. Zahlungsziel 30 Tage netto oder 3% Skonto binnen 10 Tagen.

" &
    "Kundenkategorie B: Erhalten 5% Rabatt ab 25.000 € Umsatz. Zahlungsziel 14 Tage netto.")
```

#### 16.5.2 Hybrides Retrieval & Quellenbasierte Antworten (`rag:ask`)

```euphoria
-- Hybride Suche ausführen und fundierte Antwort mit Zitaten generieren
sequence result = rag:ask(kb, "Welche Skonto-Regeln gelten für A-Kunden?", {{"top_k", 2}})

-- Generierte Antwort ausgeben
puts(1, "Antwort:
" & rag:answer(result) & "

")

-- Quellennachweise formatieren
puts(1, "Verwendete Quellen:
" & rag:format_sources(result) & "
")
```

---

### 16.6 Vollständiger Autonomer KI-Agent (`examples/15_autonomous_agent_mcp_rag_demo.ex`)

Das Demonstrationsprogramm [examples/15_autonomous_agent_mcp_rag_demo.ex](file:///home/volkix/prj/intpret/examples/15_autonomous_agent_mcp_rag_demo.ex) führt alle Komponenten zu einem vollständigen, praxiserprobten End-to-End-Workflow zusammen:

1. **Agent startet MCP-Server** als Subprozess (`stdio`) und bindet Live-ERP-Werkzeuge an.
2. **Agent indiziert Handbücher** in SQLite FTS5 via RAG.
3. **Aufgabe 1 (Lesen & Berichten):** Prüft den Kunden *Schulze Maschinenbau* (liest Live-Fertigungsauftrag über MCP aus SQLite und kombiniert ihn mit Zahlungszielen aus dem RAG-Handbuch zu einem vollständigen Bericht).
4. **Aufgabe 2 (Schreiben & Regeln):** Legt per MCP-Schreibaktion den Neukunden *Quantum Logistics GmbH* in der SQLite-Datenbank an und ermittelt gleichzeitig die passenden B-Kunden-Frachtbedingungen aus dem Handbuch.
5. **Sauberes Herunterfahren** aller Subprozesse und Datenbankhandles.

Ausführen mit:
```bash
# 100% Offline (deterministische Euphorix-Synthese)
./euphorix examples/15_autonomous_agent_mcp_rag_demo.ex

# Mit lokalem Ollama
./euphorix examples/15_autonomous_agent_mcp_rag_demo.ex --ollama

# Mit OpenAI Cloud API
./euphorix examples/15_autonomous_agent_mcp_rag_demo.ex --openai
```


---

## 17. NEU: Euphorix Server Pages (`std/esp.e`) – On-the-Fly Template-Engine (JSP/PHP-Stil) für HTML & Nicht-HTML

> [!IMPORTANT]
> **Wichtige Neuerung:** Mit **`std/esp.e` (Euphorix Server Pages)** entfällt das mühsame Zusammenbauen von HTML-Seiten, E-Mails, Berichten oder Konfigurationsdateien über String-Konkatenation (`s &= "..."`). Wie in **Java Server Pages (JSP)** oder **PHP** lassen sich Euphorix-Code und Zieltext direkt in `.esp`-Dateien mischen – vollständig **on-the-fly beim Aufruf gerendert**, ohne Vorab-Build und mit sofortigem Hot-Reload!

### 17.1 Architektur & On-the-Fly-Konzept (Kein Vorab-Build, sofortiges Hot-Reload)

> **📘 Ausführliches Spezial-Handbuch:** Alle Details, die zwei Ausführungs-Modi im Vergleich, **12 komplette Copy-&-Paste-Beispiele** (Formulare, PRG-Redirects, CSRF, Cookies/Sessions, SQLite, Embedded PG 19, JSON-APIs, PDF-/Excel-Downloads, Multipart-Uploads, Nicht-HTML-Mails) sowie die vollständige 30-Routinen-API-Referenz findest du im eigenen [**ESP_GUIDE.md**](ESP_GUIDE.md) ([ESP_GUIDE.pdf](website/downloads/ESP_GUIDE.pdf)) und im direkt ausführbaren Kochbuch [`examples/21_esp_praxis_kochbuch.ex`](examples/21_esp_praxis_kochbuch.ex)!

`std/esp.e` benötigt weder externe Tools noch einen Build-Schritt und kombiniert Euphorix-Komfort mit nativer Java-Geschwindigkeit:
* **On-the-Fly bei jedem Aufruf:** `esp:render_file("views/index.esp", ctx)` liest die Template-Datei beim Aufruf frisch ein und rendert sie sofort. Ändert man eine `.esp`-Datei im Editor und lädt im Browser neu (`F5`), sind die Änderungen unmittelbar sichtbar – ohne Server-Neustart.
* **XSS-Sicherheit ab Werk:** `<%= expr %>` (bzw. `<?= expr ?>`) maskiert automatisch `&`, `<`, `>`, `"` und `'` (nativ in Java beschleunigt). Für bewusstes Roh-HTML (z. B. `vsui:numinput(...)`, Layouts) sowie für Nicht-HTML-Formate steht `<%- expr %>` (bzw. `<?- expr ?>`) bereit.
* **Nahtlose Integration:** Funktioniert eigenständig (`esp:render` / `esp:render_file`), mit `std/vsui.e`, über `std/http.e` (`esp:http_response`, `esp:serve_dir`) sowie hochperformant im Hybrid-Webserver `euphorix-httpd`.

---

### 17.2 Vollständige Template-Syntax (JSP `<% ... %>` & PHP `<?eu ... ?>`)

| Tag (JSP-Stil) | Alternative (PHP-Stil) | Funktion |
| --- | --- | --- |
| `<%= ausdruck %>` | `<?= ausdruck ?>` | **HTML-escapte Ausgabe** (XSS-sicher, formatiert Zahlen & Strings automatisch) |
| `<%- ausdruck %>` | `<?- ausdruck ?>` | **Rohe Ausgabe** ohne Escaping (HTML-Widgets, Layouts, E-Mails, Configs, Markdown) |
| `<% code %>` | `<?eu code ?>` | **Euphorix-Code direkt im Template** (`if/elsif/else/end if`, `for ... to ... do`, `foreach x in liste do`, `while ... do`, Variablen, `+=`, `&=`, `out(...)`) |
| `<%-- Kommentar --%>` | — | **Template-Kommentar** (wird vollständig entfernt, erscheint nicht in der Ausgabe) |
| `<%@ include "partials/kpi.esp" %>` | — | **Partial-Include** (bindet weitere `.esp`-Dateien rekursiv on-the-fly ein) |
| `<%@ layout "layouts/base.esp" %>` | — | **Master-Layout** (rendert die Seite in `body` und bettet sie via `<%- body %>` ins Layout ein) |
| `<%@ page include="finanz/kredit.e" %>` | — | **Voll-Euphorix-Direktive** (aktiviert automatischen JSP-Transpiler mit beliebigen `include`-Modulen) |
| `<%! function f(...) ... end function %>` | — | **Top-Level-Deklarationen** (eigene Euphorix-Funktionen/Prozeduren direkt in der `.esp`-Datei) |

**Eingebaute Hilfsfunktionen in der In-Process-Engine:**
* **DIN 5008 & Zahlen:** `eur(v)` (`1.234,56 €`), `num(v, nk)` (`1.234,56`), `pct(v, nk)` (`4,50 %`), `parse_num(s, def)`, `floor()`, `ceil()`, `round()`, `abs()`, `min()`, `max()`, `remainder()` / `mod`
* **Text & Formatierung:** `sprintf(fmt, args)`, `upper()`, `lower()`, `trim()`, `escape_html()`, `replace()`, `join()`, `length()` / `len()`, `to_str()`
* **Logik & Zugriff:** `iff(cond, a, b)`, `default(val, fallback)`, `equal()`, `empty()`, `has()`, `get()`, Punkt-Zugriff (`kunde.name`), 1-basierte Indizierung (`liste[1]`, `liste[$]`, Slicing `s[1..3]`)
* **Schleifen-Metavariablen bei `foreach item in liste do`:** `item_index` (1-basiert), `item_count`, `item_first`, `item_last`
* **Datum & Uhrzeit:** `date_de()` (`03.12.2026`), `now()` (`03.12.2026 13:26:31`)

---

### 17.3 Zwei nahtlose Modi: In-Process-Engine & Voll-Euphorix-JSP-Modus

`std/esp.e` wählt automatisch den optimalen Ausführungsmodus:

1. **In-Process-Engine & nativer Java-Fast-Path (~33.600 req/s / 0,31 ms):**
   Für klassische Templates mit Bedingungen, Schleifen, Ausdrücken, `foreach`-Metavariablen und DIN-5008-Helfern greift automatisch der thread-sichere **Java-Fast-Path (`EspFastRenderer.java`)** mit AST-Cache (komplett ohne VM-Overhead!). Sobald Layouts, Partials oder per `esp:register_func()` registrierte Backend-Funktionen genutzt werden, übernimmt nahtlos der In-Process-Interpreter von `std/esp.e`.
2. **Voll-Euphorix-JSP-Modus (automatisch bei `<%@ page ... %>`, `<%! ... %>` oder `include`, oder explizit per `esp:exec_file()`, ~2.300+ req/s inkl. SQLite):**
   Enthält eine `.esp`-Datei beliebigen vollständigen Euphorix-Code (z. B. `include finanz/kredit.e`, `include std/sqlite.e`, eigene `function`-Definitionen oder `switch`), kompiliert `euphorix-httpd` die Seite einmalig in Bytecode (`CompiledEspPage` + `vmPool`, mit automatischem Hot-Reload bei Dateiänderung) – bzw. nutzt im Skriptbetrieb den Inhalts-Hash-Cache `.esp_cache/`.

```html
<%-- demo/views/kredit_jsp.esp (Voll-Euphorix-JSP-Modus) --%>
<%@ layout "layouts/base.esp" %>
<%@ page include="finanz/kredit.e" %>
<%!
  function bewerte_rate(atom rate, atom darlehen)
      atom prozent = (rate * 12 / darlehen) * 100
      if prozent < 15 then return "Entspannte Belastung"
      elsif prozent < 25 then return "Ausgewogene Belastung"
      else return "Hohe Tilgungsrate"
      end if
  end function
%>
<%
  atom darlehen = esp_num("summe", 80000.0)
  atom zins     = esp_num("zins", 3.9)
  integer mon   = floor(esp_num("monate", 120))
  sequence kr   = calc_kredit(darlehen, mon, zins, 1)
%>
<div class="card">
  <h1>Darlehen: <%= esp_eur(darlehen) %></h1>
  <p>Monatsrate: <strong><%= esp_eur(kr[1]) %></strong> – <%= bewerte_rate(kr[1], darlehen) %></p>
</div>
```

---

### 17.4 Master-Layouts, Partials & benutzerdefinierte Funktionen (`esp:register_func`)

Eigene Euphorix-Backend-Funktionen lassen sich einmalig registrieren und dann mit Sub-Millisekunden-Performance direkt in allen In-Process-Templates aufrufen:

```euphoria
include std/esp.e as esp
include finanz/kredit.e

function tpl_calc_kredit(sequence args)
    return calc_kredit(
        esp:parse_num_de(args[1], 50000.0),
        floor(esp:parse_num_de(args[2], 60.0)),
        esp:parse_num_de(args[3], 4.5),
        1
    )
end function

esp:register_func("calc_kredit", routine_id("tpl_calc_kredit"))

sequence html = esp:render_file("demo/views/index.esp", {
    {"summe", "50000"},
    {"zins",  "4,5"},
    {"jahre", "5"}
})
```

---

### 17.5 Live HTTP-Dateiserver (`esp:serve_dir`) & Sicherheit

Mit `esp:serve_dir()` verwandelt sich der eingebaute HTTP-Server (`std/http.e`) in einen vollwertigen JSP-/PHP-ähnlichen On-the-Fly-Applikationsserver:

```euphoria
include std/http.e as http
include std/esp.e as esp

integer srv = http:server_create("127.0.0.1", 8095)
esp:serve_dir(srv, "/", "demo/views")
http:serve_forever(srv)
```

* Aufrufe wie `http://127.0.0.1:8095/index.esp?summe=75000&zins=3,8&jahre=10` parsen automatisch alle URL-Query-Parameter (inkl. URL-Decoding) und stellen sie als `query`-Map sowie direkt als Top-Level-Variablen bereit.
* Eingebauter **Path-Traversal-Schutz**: Pfade mit `..`, Backslashes oder Null-Bytes werden strikt mit `HTTP 403 Forbidden` abgewiesen.
* Im Entwicklungsmodus (`esp:set_dev_errors(1)`) erscheinen Template-Fehler übersichtlich mit Dateiname und Zeilennummer im Browser.

---

### 17.6 Nicht-HTML-Templating: E-Mails, Rechnungen, Nginx-Configs & Markdown-Berichte

`std/esp.e` ist eine **universelle Text-Template-Engine** und nicht auf HTML beschränkt. Für beliebige Nicht-HTML-Formate wird einfach `<%- ... %>` (Rohausgabe ohne HTML-Escaping) verwendet – so bleiben Sonderzeichen wie `&`, `<`, `>`, `"` oder `$host` unverändert:

#### Beispiel A: Automatisierte Plain-Text-Rechnungs-E-Mail (`demo/views/rechnung_mail.esp`)
```text
Betreff: Rechnung Nr. <%- rechnung_nr %> – <%- firma %>
Datum:   <%- date_de() %>

Sehr geehrte(r) <%- kunde.anrede %> <%- kunde.name %>,

<%
  atom netto_summe = 0
  foreach pos in positionen do
    atom zeile = pos.menge * pos.einzelpreis
    netto_summe += zeile
%>
<%- sprintf("%3d.  %-34s %5d   %14s %14s", {pos_index, pos.titel, pos.menge, eur(pos.einzelpreis), eur(zeile)}) %>
<% end foreach %>
Nettobetrag: <%- eur(netto_summe) %> | Brutto (19 %): <%- eur(netto_summe * 1.19) %>
```

#### Beispiel B: Dynamische Nginx-Konfiguration on-the-fly (`demo/views/nginx_vhost.esp`)
```nginx
upstream <%- app_name %>_backend {
<% foreach node in upstreams do %>
    server <%- node.host %>:<%- node.port %> weight=<%- default(node.weight, 1) %>;
<% end foreach %>
}

server {
<% if enable_tls then %>
    listen 443 ssl http2;
    server_name <%- domain %> www.<%- domain %>;
<% else %>
    listen 80;
    server_name <%- domain %>;
<% end if %>
    location / { proxy_pass http://<%- app_name %>_backend; }
}
```

#### Beispiel C: Inline-Markdown-Systembericht (direkt aus String)
```euphoria
include std/esp.e as esp

sequence md_tpl = `# Systembericht: <%- system %> (<%- date_de() %>)

| Dienst | Status | Antwortzeit |
| --- | --- | ---: |
<% foreach svc in dienste do -%>
| <%- svc.name %> | <%- iff(svc.ok, "OK", "FEHLER") %> | <%- num(svc.ms, 1) %> ms |
<% end foreach -%>
`
puts(1, esp:render(md_tpl, {
    {"system", "Euphorix Cluster EU-1"},
    {"dienste", {
        {{"name", "HTTP / ESP Engine"}, {"ok", 1}, {"ms", 1.4}},
        {{"name", "SQLite FTS5 RAG"},   {"ok", 1}, {"ms", 4.8}}
    }}
}))
```

---

### 17.7 Vollständige Demos & Tests (`demo/esp_demo.ex`, `examples/esp_non_html_demo.ex`)

```bash
# 1. Live Web-Server mit HTML-Templates (In-Process & Voll-Euphorix JSP-Modus)
./euphorix demo/esp_demo.ex

# 2. Nicht-HTML-Templating (Rechnungs-E-Mail, Nginx-Config, Markdown-Report)
./euphorix examples/esp_non_html_demo.ex

# 3. Vollständige Unit-Testsuite (23 Tests)
./euphorix tests/t_esp.e
```

---

## 18. Eingebettete JSON-Dokumentendatenbank mit SQLite-Backend, Indizierung & Schema-Suche (`std/jsondb.e`)

`std/jsondb.e` baut direkt auf `std/sqlite.e` (SQLite 3 im WAL-Modus mit nativen `json_extract()`-B-Tree-Ausdrucksindizes), `std/json.e` und `std/json_schema.e` auf und bietet eine ACID-konforme, thread-sichere, datei- oder speicherbasierte (`":memory:"`) NoSQL-Dokumentendatenbank mit Sekundärindizes, Transaktionen (`begin`/`commit`/`rollback`) und JSON-Schema-Validierung – komplett ohne externen Datenbankserver.

### 18.1 Multi-Instanz-Collections, Transaktionen, Sekundärindizes & Bereichsabfragen

* **Multi-Instanz-Handles & Thread-Sicherheit:** Beliebig viele Datenbanken können parallel über `jsondb:create_db()` / `jsondb:open_db()` geöffnet und sicher in Webservern mit Virtual Threads genutzt werden.
* **ACID-CRUD & Transaktionen:** `create_collection`, `insert`, `get`, `update` (prüft Schema atomar vor dem Schreiben), `delete`, `count`, `find_all`, `list_collections` sowie `begin`, `commit`, `rollback`.
* **Native SQLite-B-Tree-Sekundärindizes mit $O(\log N)$-Suche:** `jsondb:create_index(db, "kunden", "adresse.stadt")` legt einen nativen SQLite-Expression-Index auf `json_extract(doc, '$.adresse.stadt')` an – für blitzschnelle Abfragen über `find_by()` und numerische Bereichsabfragen über `find_range()`.

### 18.2 Schema-Erzwingung & Deklarative Suche (`find_by_schema`)

Collections können optional mit einem JSON-Schema (Draft 2020-12) abgesichert werden (`set_collection_schema`), sodass ungültige Dokumente bereits beim `insert`/`update` abgelehnt werden. Darüber hinaus filtert `jsondb:find_by_schema(db, "kunden", such_schema)` ganze Collections rein deklarativ nach Struktur- und Wertebedingungen.

```euphoria
include std/jsondb.e as jdb

sequence res = jdb:create_db("kunden.jdb")
sequence db = res[2]
jdb:create_collection(db, "kunden")
jdb:create_index(db, "kunden", "stadt")
jdb:create_index(db, "kunden", "umsatz")

jdb:insert(db, "kunden", `{"name":"Nordbau GmbH","stadt":"Hamburg","umsatz":48000}`, "K-01")
sequence treffer = jdb:find_by(db, "kunden", "stadt", "Hamburg")
sequence top_kunden = jdb:find_range(db, "kunden", "umsatz", 20000, 100000)
jdb:close_db(db)
```

### 18.3 Relationales Modell analog SQLite (Foreign Keys, Indizes & JOINs)

Durch Sekundärindizes auf Fremdschlüssel-Feldern (z. B. `bestellungen.kunde_id`, `positionen.bestellung_id`, `positionen.produkt_id`) unterstützt `std/jsondb.e` vollständige 1:N- und M:N-Beziehungen in $O(\log N)$ inklusive `INNER JOIN`, `LEFT JOIN`, `GROUP BY`-Aggregationen, Foreign-Key-Prüfung sowie `ON DELETE RESTRICT` und `ON DELETE CASCADE` – ganz ohne externe SQL-Engine.

Vollständige Demo-Programme:
* [examples/16_jsondb_schema_indexing_demo.ex](file:///home/volkix/prj/intpret/examples/16_jsondb_schema_indexing_demo.ex) – Schema-Enforcement, verschachtelte Pfad-Indizes & `find_by_schema`
* [examples/17_jsondb_relational_demo.ex](file:///home/volkix/prj/intpret/examples/17_jsondb_relational_demo.ex) – 5 verknüpfte ERP-/Shop-Collections mit FK-Indizes, Multi-Collection-JOINs, `LEFT JOIN` + `GROUP BY`, `RESTRICT`/`CASCADE`, Live-Update-Indexkonsistenz und Persistenz-Reload

---

## 19. Vollbild-TUI im Webbrowser (`std/vstui.e`)

Neben der klassischen Desktop-GUI (`std/gui.e`), SAP UI5 (`std/ui5.e`), der High-Density Web-UI (`std/vsui.e`) und Euphorix Server Pages (`std/esp.e`) liefert Euphorix mit **`std/vstui.e`** eine autarke, serverseitig gerenderte **Vollbild-Terminal-Benutzeroberfläche (VS-TUI)** für den Webbrowser mit – komplett ohne externes Frontend-Framework und ohne Build-Schritt.

### 19.1 Architektur & Vollbild-Konzept (`100vw × 100vh`, ohne F-Tasten-Konflikte)

**`std/vstui.e` (VS-TUI)** ist eine moderne Vollbild-Zeichenzellen-Engine, die den gesamten Browser-Viewport (`100vw × 100vh`) ohne Retro-Ränder ausfüllt und den funktionalen Umfang von `std/vsui.e` in ein hochdichtes Dark-Terminal-Cockpit überträgt:

* **Zwei-Ebenen-Screenpuffer:** Ein Screen (`vstui:create(126, 36, titel)`) speichert ein 1-basiertes Zellenraster aus Zeichen, Vorder-/Hintergrundfarbe und Klick-Aktion sowie separate Ebenen für native Eingabefelder, eingebettete Bilder und schwebende Modal-Overlays (`vstui-modal-overlay`) – beim Schließen eines Modals bleibt der Basis-Screen unverändert intakt.
* **Maus + Standard-Tastatur ohne Browser-Konflikte:** Vollständig per Maus (Klicks auf Tabs, Zeilen, Buttons, Scrollbar-Pfeile, Mausrad-Scrolling `wheel_up`/`wheel_down`) sowie über Pfeiltasten, `Tab`, `Enter`, `Esc` und `/` (Suche) bedienbar. Funktionstasten (`F1–F12`) werden bewusst **nicht** abgefangen, damit sie nie mit Browser-Shortcuts kollidieren.
* **Unicode- & Wide-Character-Engine:** `vstui:is_wide_cp()` und `vstui:str_display_width()` berücksichtigen doppelbreite Emojis und CJK-Zeichen exakt, sodass Rahmen (`┌─┐│└┘`), Tabellen und KPI-Karten stets bündig abschließen.
* **Moderne Farbpalette (Konstanten):** `C_BG_PAGE` (`#0b0f19`), `C_BG_PANEL` (`#111827`), `C_BG_CARD` (`#1f2937`), `C_BG_INPUT` (`#030712`), `C_BORDER`, `C_BORDER_ACT`, `C_TEXT`, `C_MUTED`, `C_DIM`, `C_CYAN`, `C_GREEN`, `C_AMBER`, `C_RED`, `C_PURPLE`, `C_SEL_BG`, `C_SEL_FG`.

---

### 19.2 Vollständige Komponenten-Suite (`std/vstui.e`)

| Kategorie | Funktionen in `std/vstui.e` | Beschreibung |
| --- | --- | --- |
| **Puffer & Zeichenraster** | `create`, `set_cell`, `print_at`, `fill`, `box`, `is_wide_cp`, `str_display_width` | 1-basierter Screenpuffer (Standard `126×36`), Kastenrahmen mit Titel, Unicode-Breitenberechnung |
| **Navigation & Dashboard** | `draw_header`, `draw_tabs`, `draw_kpi_cards`, `draw_footer` | Titelleiste, klickbare Modul-Tabs, KPI-Stat-Cards mit Trend (`↗`/`↘`), Fuß-/Statuszeile |
| **Interaktives DataGrid** | `draw_table` | Spaltentabelle mit Zeilenauswahl, automatischem Viewport-Scrolling, Zeilenzähler (`25/50`) & TUI-Scrollbar (`▲█░▼`) |
| **Native Formularfelder** | `draw_input`, `draw_numinput`, `draw_dateinput`, `draw_timeinput`, `draw_combo`, `draw_checkbox`, `draw_textarea` | Direkt im Terminal-Raster positionierte Browser-Inputs inkl. automatischer Formular-Erfassung (`collectFormData`) |
| **DIN-5008-Zahlenlogik** | `format_num_de`, `parse_num_de` | Deutsche kaufmännische Formatierung (`14.250,50 €`) und robustes Zurückparsen wie in `vsnuminput` |
| **Buttons, Charts & Bilder** | `draw_button`, `draw_barchart`, `draw_image` | 1- & 3-zeilige Buttons (`primary`, `danger`, `accent`, `framed`, `muted`, inkl. `subtitle`), Unicode-Balken (`█`), pixelgenaue Bilder (`JPEG`/`PNG`/`SVG`) |
| **2.-Ebene-Overlays & Toasts** | `draw_modal`, `draw_calendar_modal`, `draw_toast` | Schwebende Dialoge & interaktiver Popup-Monatskalender (*Heute*, *Übernehmen*, *Abbrechen*) über dem Basis-Screen |
| **Auslieferung & Live-Patch** | `render_page`, `render_patch` | Vollständige `100vw × 100vh`-HTML-Seite beim Erstaufruf und flackerfreies HTML-Delta bei jeder Benutzeraktion |

---

### 19.3 Praxisbeispiel: Interaktives VS-TUI Cockpit mit Live-Patches

Das folgende Beispiel baut ein vollständiges VS-TUI-Cockpit mit Kopfleiste, Tabs, KPI-Karten, scrollbarer Tabelle, kaufmännischem Zahlenfeld (`draw_numinput`), 3-zeiligem Aktions-Button, Unicode-Balkendiagramm und reaktivem HTTP-Endpunkt:

```euphoria
include std/vstui.e as tui
include std/http.e as http

sequence kunden = {
    {"K-101", "Nordbau GmbH",  "Hamburg", tui:format_num_de(48250.00, 2, "€"), "A-Kunde"},
    {"K-102", "Alpenwerk AG",  "München", tui:format_num_de(31900.50, 2, "€"), "A-Kunde"},
    {"K-103", "RheinLogistik", "Köln",    tui:format_num_de(19400.00, 2, "€"), "B-Kunde"}
}

function build_cockpit(integer active_tab, integer selected_row, sequence toast_msg)
    sequence scr = tui:create(126, 36, "Euphorix ERP – VS-TUI Cockpit")
    scr = tui:draw_header(scr, "EUPHORIX ERP COCKPIT", "Vollbild-TUI (100vw x 100vh)", "admin@euphorix")
    scr = tui:draw_tabs(scr, {{"Kundenstamm", "tab_1"}, {"Kennzahlen", "tab_2"}}, active_tab, 2, 3, 122)

    sequence kpis = {
        {"Jahresumsatz", tui:format_num_de(99550.50, 2, "€"), "+14,2 %", 1},
        {"Aktive Kunden", "3", "+1", 1},
        {"Offene Posten", "0,00 €", "OK", 1}
    }
    scr = tui:draw_kpi_cards(scr, kpis, 2, 5, 122)

    -- Links: Scrollbares DataGrid | Rechts: Detailformular mit DIN-5008-NumInput & Diagramm
    scr = tui:draw_table(scr, "grd_kunden",
        {{"ID", 8}, {"Kunde", 18}, {"Ort", 11}, {"Umsatz", 14}, {"Status", 9}},
        kunden, 2, 10, 68, 22, selected_row)

    scr = tui:box(scr, 72, 10, 52, 12, "Kundendetails", tui:C_BORDER, tui:C_BG_PANEL)
    scr = tui:draw_input(scr, "f_name", "Firma:", kunden[selected_row][2], 74, 12, 28, tui:C_BG_PANEL)
    scr = tui:draw_numinput(scr, "f_umsatz", "Umsatz:", tui:parse_num_de(kunden[selected_row][4]), 2, "€", 74, 14, 18, tui:C_BG_PANEL)
    scr = tui:draw_dateinput(scr, "f_datum", "Stichtag:", "2026-12-07", 74, 16, 14, tui:C_BG_PANEL)
    scr = tui:draw_button(scr, "btn_save", "Speichern", 74, 18, "primary", 18, 3, "[Enter]")
    scr = tui:draw_button(scr, "btn_cal",  "Kalender",  95, 18, "framed",  16, 3)

    scr = tui:draw_barchart(scr, "ch_umsatz", "Umsatz nach Kunde (EUR)",
        {"Nordbau", "Alpenwerk", "RheinLog"}, {48250, 31900, 19400}, 72, 23, 52, 9)

    if length(toast_msg) > 0 then
        scr = tui:draw_toast(scr, toast_msg, "success")
    end if
    scr = tui:draw_footer(scr, "Zeile per Mausklick oder Pfeiltasten wählen.", "Pfeile · Tab · Enter · Esc · / Suche")
    return scr
end function

-- Erstaufruf: vollständige Vollbild-HTML-Seite ausliefern
-- sequence html  = tui:render_page(build_cockpit(1, 1, ""), "ERP VS-TUI")
-- Folgeaktionen (AJAX): nur kompakten Screen-Patch zurückgeben
-- sequence patch = tui:render_patch(build_cockpit(1, 2, "Kunde ausgewählt"))
```

---

### 19.4 Demos & Tests (`demo/vstui_demo.ex`, `tests/t_vstui.e`)

```bash
# 1. Vollständiges VS-TUI ERP-Cockpit im Browser starten (http://localhost:8092)
#    Inkl. 4 Tabs, 20 scrollbaren Kunden, DIN-5008-NumInput, Kalender-Modal, Bild & Balkendiagramm:
./euphorix demo/vstui_demo.ex

# 2. Vollständige Unit-Testsuite für std/vstui.e ausführen:
./euphorix tests/t_vstui.e
```

---

## 20. Finanz- & Steuer-Suite (`eu_include/finanz/*.e`) & Finanzportal (`demo/finanz_portal.ex`)

### 20.1 Die 6 Finanzmodule im Überblick

Mit einem einzigen `include finanz/finanz.e` stehen 32 geprüfte deutsche Finanz-, Steuer- und Versicherungsfunktionen direkt in Euphorix bereit:

| Modul | Funktionen |
| --- | --- |
| `finanz/kredit.e` | `format_waehrung`, `calc_kredit`, `calc_hypothek`, `calc_dispo`, `calc_umschuldung`, `calc_leasing` |
| `finanz/zins_anlage.e` | `calc_barwert`, `calc_inflation`, `calc_zinseszins`, `calc_sparen`, `calc_frugalist` |
| `finanz/steuern.e` | `calc_grundtarif` (§ 32a EStG 2025/2026/2027), `calc_soli`, `calc_einkommensteuer`, `calc_abfindung` (§ 34 Fünftelregelung), `calc_firmenwagen`, `calc_grunderwerbsteuer`, `calc_gewerbesteuer` |
| `finanz/gehalt.e` | `calc_stundenlohn`, `calc_monatsgehalt`, `calc_teilzeit`, `calc_uebergangsbereich`, `calc_pendlerpauschale`, `calc_fahrradleasing` |
| `finanz/rente.e` | `calc_rente`, `calc_rentenabschlag`, `calc_rentensteuer_anteil`, `calc_buergergeld` |
| `finanz/wohnen_energie.e` | `calc_waermepumpe`, `calc_photovoltaik`, `calc_stromkosten`, `calc_mieten_kaufen` |

### 20.2 Web-Finanzportal & 47 Clean-Room-Rechner mit DIN-5008-`vsnuminput`

* **Kommandozeilen-Demo:** `./euphorix examples/finanzrechner.ex`
* **Website- & JSON-API-Server (`http://127.0.0.1:8080/`):** `./euphorix demo/website_server.ex`
* **VS-UI-Cockpit-Portal (`http://127.0.0.1:9090/`):** `./euphorix demo/finanz_portal.ex`
  * Alle **47 Clean-Room Finanz- & Steuerrechner** unter [website/rechner.html](file:///home/volkix/prj/intpret/website/rechner.html) nutzen einheitliche, explizit typisierte Eingabemasken ([rechner-defs.js](file:///home/volkix/prj/intpret/website/rechner/rechner-defs.js), [rechner-app.js](file:///home/volkix/prj/intpret/website/rechner/rechner-app.js)) mit echten `vsnuminput`-Komponenten aus [vsnuminput.js](file:///home/volkix/prj/intpret/website/lib2/components/vsnuminput.js), präziser Nachkommastellen-Steuerung (`nk`), DIN-5008-Formatierung und zentraler Wissensdatenbank (`wissen.json`).
  * Alle Berechnungen erfolgen **100 % nativ in der Euphorix VM** ([eu_include/finanz/engine.e](file:///home/volkix/prj/intpret/eu_include/finanz/engine.e) über `POST /api/rechner/<id>`) ohne doppelte JavaScript-Rechenlogik; für den Produktivbetrieb hinter `lighttpd` ist der `/api/`-Reverse-Proxy bereits in [website/lighttpd_sample.conf](file:///home/volkix/prj/intpret/website/lighttpd_sample.conf) vorkonfiguriert.

---

## 21. Produktions-Suite (`std/mail.e`, `std/log.e`, `std/env.e`, `std/migrate.e`, PgSQL-Pool) & Kaskadierender JSON-Schema CRUD-Generator (`--crud-gen`)

### 21.1 E-Mail-Versand (`std/mail.e`)
Reiner JDK-25-SMTP-Client ohne externe JARs – unterstützt Plain SMTP, `STARTTLS` (Port 587), implizites TLS/`SMTPS` (Port 465), `AUTH PLAIN`/`AUTH LOGIN`, UTF-8-Betreff, Text/HTML-Multipart sowie Base64-Dateianhänge:
```euphoria
include std/mail.e as mail

sequence cfg = mail:config("smtp.example.de", 587, "info@example.de", "geheim", "starttls", "Euphorix <info@example.de>")
sequence res = mail:send(cfg, "kunde@example.de", "Ihre Rechnung äöü", "Anbei Ihre PDF-Rechnung.", {
    {"html", "<h1>Ihre Rechnung</h1><p>Vielen Dank!</p>"},
    {"attachments", {"rechnung.pdf"}}
})
```

### 21.2 Strukturiertes Logging (`std/log.e`) & `.env`-Konfiguration (`std/env.e`)
* **`std/env.e`**: Lädt `.env`-Dateien (`env:load(".env")`), respektiert echte OS-Umgebungsvariablen und bietet typisierte Getter (`env:get`, `env:get_int`, `env:get_bool`, `env:require`).
* **`std/log.e`**: Log-Level (`DEBUG`, `INFO`, `WARN`, `ERROR`, `OFF`), Text- und JSON-Format (`log:set_format("json")`), strukturierte Key-Value-Felder und automatische größenbasierte Log-Rotation (`log:set_file("logs/app.log", 10485760, 5)`).

### 21.3 Schema-Migrationen (`std/migrate.e`) & PostgreSQL Connection-Pool (`std/pgsql.e`)
* **`std/migrate.e`**: Führt sortierte `.sql`-Dateien (`001_init.sql`, `002_add_col.sql`) transaktional für SQLite (`"sqlite"`) oder PostgreSQL (`"pgsql"`) aus und protokolliert Version & Prüfsumme in `_schema_migrations` (`migrate:up`, `migrate:status`, `migrate:pending`, `migrate:apply_list`).
* **PostgreSQL Connection-Pool**: `pg:pool_open(conn_str, max_size)`, `pg:pool_acquire(pool_id)`, `pg:pool_release(pool_id, db_id)`, `pg:pool_close(pool_id)` für hochparallelisierte Loom-Server.

### 21.4 Kaskadierender JSON-Schema CRUD-Generator mit VS-UI & ESP-AJAX (`euphorix --crud-gen`)
Generiert aus einem einzelnen, beliebig tief verschachtelten **JSON-Schema** (z. B. [demo/crud_schema/kunden_rechnungen.schema.json](file:///home/volkix/prj/intpret/demo/crud_schema/kunden_rechnungen.schema.json) mit `Kunden → Rechnungen → Rechnungsposten`) eine sofort lauffähige **SQLite + ESP + VS-UI**-Webanwendung inkl. nativem ESP-AJAX (ohne HTMX/npm):

```bash
# 1. Komplette VS-UI CRUD-App aus JSON-Schema erzeugen:
./euphorix --crud-gen demo/crud_schema/kunden_rechnungen.schema.json -o ./meine_crud_app

# 2. Direkt mit dem eingebauten Hybrid-Webserver starten (In-Process ESP-Bytecode-Cache):
./euphorix-httpd ./meine_crud_app/httpd.json
```

**Besonderheiten des Generators:**
* **Echte VS-UI Oberfläche (`std/vsui.e` + `html/css/` + `html/lib2/`):** Kopiert alle VS-UI-Assets direkt in das Zielprojekt und baut jede Ansicht mit `vsui:page`, `vsui:theme_toggle` (Light/Dark-Mode), `vsui:stat_card`, `vsui:panel`, `vsui:grid` (Live-Suche, Spaltensortierung, Sticky Header, Mobile-Cards), `vsui:numinput` (DIN 5008) und `vsui:modal`.
* **Vollständige Kaskadierung:** Jedes verschachtelte `array`-/`object`-Subschema wird automatisch in eine relationale SQLite-Tabelle mit Fremdschlüssel (`ON DELETE CASCADE`) und Index zerlegt (`migrations/001_initial_schema.sql`).
* **Direkteinstieg auf jeder Ebene:** Sowohl Hauptentität (`/kunden`) als auch jedes Subschema (`/rechnungen`, `/rechnungsposten`) besitzen eine eigene Listenansicht mit Suche, Eltern-Filter und Eltern-Dropdown beim Neuanlegen.
* **Geräumige VS-UI Popups & natives ESP-AJAX:** Detail-Einträge (z. B. Rechnungsposten) werden über ein großzügiges 2-spaltiges `vsui:modal`-Popup angelegt und bearbeitet; jede Lösch-Aktion zeigt eine **Lösch-Bestätigung** inkl. Kaskaden-Warnung. Speichern, Ändern und Löschen laufen flackerfrei per `fetch()` gegen die generierte JSON-REST-API (`/api_<entity>` mit `GET`, `POST`, `PUT`, `DELETE`) plus gezieltem Panel-Refresh und `vsToast`-Feedback.
* **Multi-Level-Breadcrumbs:** Jedes Formular (`kunden_form.esp`, `rechnungen_form.esp`, `rechnungsposten_form.esp`) zeigt den vollständigen Pfad nach oben (`Dashboard › Kunden › Muster GmbH › Rechnungen › RE-2026-001`).


---

## 22. Embedded PostgreSQL 19, Exceptions (`try/catch/finally`), Profiler, WebSockets & CRUD-Generator v2

### 22.1 Embedded PostgreSQL 19 & PL/pgSQL-Helfer (`std/pgsql.e`)
Mit `pg:open_embedded(data_dir, port, db_name)` und `pg:embedded_start(...)` startet Euphorix ein vollwertiges, eingebettetes **PostgreSQL 19** (`vendor/pgsql/bin`) mit permanentem Data-Directory – inklusive vollständiger **PL/pgSQL**-Unterstützung (`pg:call_proc`, `pg:call_func`, `pg:call_table`, `pg:notices`, Trigger, Transaktionen) und Connection-Pooling (`pg:pool_open`).

### 22.2 Strukturierte Fehlerbehandlung (`try / catch / finally / throw`) & Stacktraces
Euphorix unterstützt abwärtskompatible strukturierte Ausnahmebehandlung – sowohl für explizite `throw(wert)`-Ausnahmen (Strings, Zahlen, Sequenzen) als auch für VM-Laufzeitfehler (z. B. Division durch 0, Index-Grenzen, Typfehler):

```euphoria
try
    atom q = 100 / 0
catch err
    puts(2, "Abgefangen: " & err & "\n")
finally
    puts(1, "Aufräumblock läuft immer (auch bei return)\n")
end try
```

Unbehandelte Fehler geben automatisch einen vollständigen **Call-Stack-Trace** mit Routine, Dateiname, Zeilennummer und fehlerhafter Quellzeile aus.

### 22.3 VM-Profiler (`--profile`), Tracer & Paralleler Test-Runner (`--test`)
* **`./euphorix --profile skript.ex`** (oder zur Laufzeit `profile(1)` / `profile(0)`): Misst Aufrufanzahl, Eigenzeit (`Self ms`) und Gesamtzeit (`Total ms`) jeder Routine und gibt eine sortierte Hotspot-Tabelle aus.
* **`trace(1)` / `warning("...")`**: Leichtgewichtiges Routine-Tracing und strukturierte Laufzeitwarnungen auf `stderr`.
* **`./euphorix --test [pfade...] [--jobs N] [--junit report.xml]`**: Entdeckt `t_*.e`/`t_*.ex`, führt Tests parallel per Java-25-Virtual-Threads aus und schreibt optional JUnit-XML für CI-Pipelines.

### 22.4 Native RFC 6455 WebSockets (`std/http.e`) & ESP CSRF-Schutz (`std/esp.e`)
* **WebSockets**: `http:ws_is_upgrade(req)`, `http:ws_accept(req)`, `http:ws_connect(url)`, `http:ws_send(ws, msg)`, `http:ws_send_binary(ws, bytes)`, `http:ws_ping(ws)`, `http:ws_recv(ws, timeout_ms)` (inkl. automatischem Ping/Pong & Fragmentierung) und `http:ws_close(ws)`.
* **ESP CSRF-Schutz**: `esp:csrf_token(secret, session_id, ttl)`, `esp:csrf_field(token)` und `esp:verify_csrf(token, secret, session_id)` mit kryptographischer HS256-Signatur.

### 22.5 `euphorix-httpd` Hardening, ACME HTTP-01 & Observability
* **Verschärfter Dateischutz**: Blockiert zusätzlich `.db`, `.sqlite`, `.sqlite3`, `.sqlite-wal`, `.sqlite-shm`, `.sql`, `.log`, `.bak`, `.env`, `.swp` (HTTP 403).
* **Standardmäßig aktive TLS-Hostname-Prüfung**: Ausgehende HTTPS-Requests verifizieren Hostnamen standardmäßig (per Request abschaltbar via `verify_ssl=0` oder `EUPHORIX_INSECURE_TLS=1`).
* **ACME HTTP-01 (`acme_challenge_dir` / `--acme-dir`)**: Liefert `/.well-known/acme-challenge/<token>` sicher über HTTP für Let's-Encrypt-Erneuerungen aus.
* **Observability & Graceful Shutdown**: Eingebaute Endpoints `/healthz` (JSON) und `/metrics` (Prometheus-Format), konfigurierbares `max_request_body_mb` (`--max-body-mb`), binärsichere ESP-Downloads (PDF/XLSX) und `graceful_shutdown_sec`.

### 22.6 LSP 3.17 v1.2 & CRUD-Generator v2
* **LSP (`euphorix --lsp`)**: Neu mit `textDocument/references`, `textDocument/prepareRename`, `textDocument/rename`, `workspace/symbol` und Live-Diagnostics für **`.esp`-Templates** (`euphorix-esp`).
* **CRUD-Generator v2 (`--crud-gen`)**: Unterstützt `--db sqlite|pgsql|embedded-pgsql`, optionales `--auth` (PBKDF2-Login, signiertes HttpOnly-Session-Cookie, 401-API-Schutz), serverseitige Pagination & Sortierung (`?page=&limit=&sort=&dir=&q=`) sowie 1-Klick-Export (`/export_<entity>?format=csv|xlsx|pdf`).

---

## 23. Vollständige Kommandozeilen-Referenz (CLI-Parameter & Umgebungsvariablen)

Alle Kommandozeilen-Optionen sind zusätzlich jederzeit direkt im Terminal über `--help` abrufbar (`./euphorix --help`, `./euphorix --serve --help`, `./euphorix --test --help`, `./euphorix --crud-gen --help`, `./euphorix-rt --help`).

### 23.1 Haupt-CLI (`euphorix` / `eux` / `eui-java`)

Aufruf: `euphorix [Optionen] [datei.ex|.exb [Skript-Argumente...]]` *(ohne Datei startet die interaktive REPL)*

| Parameter | Beschreibung |
|---|---|
| `-b`, `--compile` | Kompiliert eine `.ex`-Quelldatei in kompakten Standalone-Bytecode (`.exb`) |
| `--bind` | Bündelt Bytecode + kleinen `#!/bin/sh`-Launcher-Stub in eine direkt ausführbare Datei (`./app`) – **ohne** Java-JRE (benötigt `euphorix-rt`/`runtime.jar` + Java 25 auf dem Zielsystem) |
| `--run-bound <bin>` | Führt eine mit `--bind` erzeugte Datei direkt aus (wird intern vom Shell-Stub aufgerufen) |
| `-o <datei>`, `-o=<datei>` | Ausgabedateiname für `--compile` oder `--bind` |
| `-t`, `--time` | Misst Lexer/Compiler- bzw. Ladezeit getrennt von der VM-Ausführungszeit |
| `--profile`, `-profile` | Aktiviert den VM-Profiler (Aufrufzahlen, Eigen- und Gesamtzeit je Routine) |
| `--test`, `-test [...]` | Startet den parallelen Virtual-Thread-Test-Runner (siehe [23.4](#234-paralleler-test-runner-euphorix---test)) |
| `--disasm`, `-disasm` | Gibt den erzeugten bzw. geladenen Bytecode disassembliert im Klartext aus |
| `--lsp`, `-lsp` | Startet den Language Server Protocol (LSP 3.17) Dienst über `stdio` |
| `--serve`, `--httpd [...]` | Startet den Hybrid HTTP/HTTPS- & ESP-Webserver (siehe [23.3](#233-webserver-euphorix---serve--euphorix-httpd)) |
| `--crud-gen`, `--generate-crud [...]` | Generiert eine CRUD-Webanwendung aus einem JSON-Schema (siehe [23.5](#235-crud-generator-euphorix---crud-gen)) |
| `-w`, `--watch` | Beobachtet Skript & Verzeichnis und startet bei Dateiänderungen automatisch neu |
| `-i <dir>`, `-I <dir>` *(auch `=dir`)* | Fügt ein zusätzliches Verzeichnis zu den Include-Suchpfaden hinzu |
| `-D <TAG>`, `-d <TAG>` *(auch `-DTAG` / `=TAG`)* | Definiert ein `ifdef`-Präprozessor-Symbol |
| `-c <eu.cfg>`, `-c=<eu.cfg>` | Lädt Include-Pfade (`-i`) und Defines (`-D`) aus einer Konfigurationsdatei |
| `-e "code"` | Führt einen Euphoria-Code-Schnipsel direkt ohne Datei aus |
| `-batch`, `--batch` | OpenEuphoria-Kompatibilitätsflag (Batch-Modus) |
| `-v`, `--version` | Zeigt die Euphorix-Versionskennung an |
| `-h`, `--help` | Zeigt die Kurzübersicht aller Haupt-CLI-Optionen an |

> **Abgrenzung `--compile` vs. `--bind` vs. `tools/build_standalone.sh --app`:**
> * **`--compile` (`.exb`, wenige KB):** Nur der kompilierte Bytecode (ohne Quellcode). Start auf dem Zielsystem via `./euphorix-rt app.exb` (benötigt Java 25 + `runtime.jar`).
> * **`--bind` (wenige KB):** Hängt denselben Bytecode an ein kleines `#!/bin/sh`-Startskript (Marker `__EUPHORIX_BOUND_PAYLOAD__`). Dadurch direkt als `./app` aufrufbar, **enthält aber weder Java noch `runtime.jar`** – der Stub sucht auf dem Zielrechner nach `euphorix-rt`, `runtime.jar` oder `euphorix` (im `PATH`, im selben Ordner oder unter `~/.cache/euphorix/java25-runtime/`).
> * **`./tools/build_standalone.sh --app app.ex -o app-standalone` (~43 MB):** Bündelt eine per `jlink` abgespeckte **Java-25-JRE** + `runtime.jar` + Bytecode (`app.exb`) in **eine einzige autarke Linux-64-Bit-Binärdatei**, die ganz ohne vorinstalliertes Java läuft.

### 23.2 Bytecode-Runtime (`euphorix-rt` / `runtime.jar`)

Die reine Laufzeitumgebung ohne Compiler/Lexer führt vorkompilierte `.exb`-Dateien und gebundene Executables aus (`euphorix-rt [Optionen] datei.exb [args...]`).

| Parameter | Beschreibung |
|---|---|
| `-t`, `--time` | Misst Bytecode-Ladezeit und VM-Ausführungszeit |
| `--disasm`, `-disasm` | Gibt den geladenen Bytecode disassembliert aus |
| `--run-bound <bin>` | Führt ein gebundenes Binär-Executable aus |
| `-batch`, `--batch` | OpenEuphoria-Kompatibilitätsflag |
| `-v`, `--version` | Zeigt die Version der Runtime an |
| `-h`, `--help` | Zeigt die Hilfe der Runtime an |

### 23.3 Webserver (`euphorix --serve` / `euphorix-httpd`)

Aufruf: `euphorix --serve [webroot|httpd.json] [Optionen]` oder `euphorix-httpd [webroot|httpd.json] [Optionen]`. CLI-Flags überschreiben Werte aus `httpd.json`.

| Parameter | Beschreibung |
|---|---|
| `--config <datei>` *(auch `=`)* | Lädt die Server-Konfiguration aus einer `httpd.json` |
| `--init-config [datei]` | Erzeugt eine fertige Beispiel-`httpd.json` und beendet sich |
| `--hash-password <pw>` | Erzeugt einen PBKDF2-Passwort-Hash für Basic Auth in `httpd.json` |
| `--root <dir>` *(auch `=`)* | Webroot-Verzeichnis (Standard: `.`) |
| `--host <addr>` *(auch `=`)* | Bind-Adresse (Standard: `127.0.0.1`) |
| `--port`, `--http-port <n>` *(auch `=`)* | HTTP-Port (`0` = deaktiviert, Standard: `8080`) |
| `--https-port <n>` *(auch `=`)* | HTTPS-Port (Standard: `8443` sobald TLS konfiguriert ist) |
| `--cert <fullchain.pem>` *(auch `=`)* | PEM-Zertifikat / Chain (mit automatischem Zero-Downtime Hot-Reload) |
| `--key <privkey.pem>` *(auch `=`)* | PEM Private Key (PKCS#8 RSA/EC/Ed25519 oder PKCS#1 RSA) |
| `--keystore <file.p12>` *(auch `=`)* | PKCS#12- oder JKS-Keystore (mit automatischem Hot-Reload) |
| `--keystore-password <pw>` *(auch `=`)* | Passwort für den Keystore |
| `--self-signed` | Erzeugt automatisch ein lokales Dev-TLS-Zertifikat für `localhost` |
| `--self-signed-dir <dir>` | Zielverzeichnis für das erzeugte Self-Signed-Zertifikat |
| `--self-signed-hosts <list>` | Zusätzliche Hostnamen/IPs (SAN) für das Self-Signed-Zertifikat |
| `--tls-reload-sec <n>` *(auch `=`)* | Prüfintervall in Sekunden für TLS-Hot-Reload (Standard: `10`) |
| `--redirect-https` | Leitet HTTP per `301` auf HTTPS um und setzt HSTS |
| `--acme-dir <dir>` | Verzeichnis für ACME HTTP-01 Challenges (`/.well-known/acme-challenge/`) |
| `--no-esp` | Deaktiviert ESP-Ausführung (reiner Static- & Reverse-Proxy-Betrieb) |
| `--no-dev-errors` | Verbirgt ESP-Fehlerdetails im Produktivbetrieb |
| `--dir-listing` | Aktiviert Verzeichnisauflistung, wenn keine Indexdatei vorhanden ist |
| `--max-body-mb <n>` | Maximale Request-Body-Größe in MB (Standard: `32`) |
| `--no-metrics` | Deaktiviert den Prometheus-Endpoint `/metrics` |
| `--log-file <datei>` *(auch `=`)* | Schreibt das Access-Log in eine rotierende Logdatei |
| `--quiet` | Deaktiviert Access-Log-Ausgaben auf `stdout` |
| `-i <dir>`, `-I <dir>` | Zusätzlicher Euphoria Include-Pfad für ESP-Skripte |
| `-h`, `--help` | Zeigt alle Webserver-Optionen an |

### 23.4 Paralleler Test-Runner (`euphorix --test`)

Aufruf: `euphorix --test [Optionen] [dateien_oder_verzeichnisse...]` *(Standard-Suchpfad: `tests/`, erkennt `t_*.e` und `t_*.ex`)*

| Parameter | Beschreibung |
|---|---|
| `-j <N>`, `--jobs <N>` | Anzahl paralleler Virtual-Thread-Worker (Standard: CPU-Kerne) |
| `--timeout <sek>` | Timeout pro Testdatei in Sekunden (Standard: `90`) |
| `--junit <datei>` | Schreibt die Testergebnisse zusätzlich als JUnit-XML für CI-Pipelines |
| `-v`, `--verbose` | Zeigt Ausgaben auch für bestandene Tests an |
| `-h`, `--help` | Zeigt die Hilfe des Test-Runners an |

### 23.5 CRUD-Generator (`euphorix --crud-gen`)

Aufruf: `euphorix --crud-gen <schema.json> [-o <ausgabe_verzeichnis>] [Optionen]`

| Parameter | Beschreibung |
|---|---|
| `-o <dir>`, `--out <dir>` | Ausgabeverzeichnis der generierten Webanwendung |
| `--db <backend>` | Datenbank-Backend: `sqlite` (Standard), `pgsql` oder `embedded-pgsql` |
| `--pg-url <conninfo>` | PostgreSQL-Verbindungsstring (für `--db pgsql`) |
| `--pg-port <port>` | Port für Embedded PostgreSQL (Standard: `54339`) |
| `--pg-db <name>` | Datenbankname für Embedded PostgreSQL (Standard: `euphorix_crud`) |
| `--auth` | Aktiviert PBKDF2-Login, signierte Session-Cookies & API-Authentifizierung |
| `--admin-user <name>` | Standard-Admin-Benutzername bei `--auth` (Standard: `admin`) |
| `--admin-pass <pass>` | Standard-Admin-Passwort bei `--auth` (Standard: `admin123`) |
| `--page-size <n>` | Einträge pro Seite in Listenansichten (Standard: `25`) |
| `-h`, `--help` | Zeigt die Hilfe des CRUD-Generators an |

### 23.6 Umgebungsvariablen & Startskripte

| Variable | Wirkung |
|---|---|
| `EUPHORIX_INC` / `EUINC` | Doppelpunkt-/Semikolon-getrennte Liste zusätzlicher Include-Suchpfade |
| `EUPHORIX_NO_AOT=1` | Deaktiviert den JDK-25-AOT-Cache (`euphorix.aot` / `runtime.aot`) in den Startskripten `./euphorix` und `./euphorix-rt` (nützlich z. B. für lange C2-JIT-Benchmarks) |
| `EUPHORIX_INSECURE_TLS=1` | Deaktiviert die TLS-Hostname-Prüfung für ausgehende HTTPS-Verbindungen in `std/http.e` (nur für lokale Testzertifikate verwenden) |

### 23.7 Anwenderhandbuch: PostgreSQL per KI abfragen (`tools/pg_mcp_server.ex`)

Mit **`tools/pg_mcp_server.ex`** liefert Euphorix ab v1.2.1 einen sofort einsatzbereiten, mehrfach abgesicherten Read-Only **Model Context Protocol (MCP)**-Server (Stdio). Damit können Anwender Fragen in normaler Sprache an eine beliebige PostgreSQL-Datenbank stellen – z. B. *„Zeig mir alle Rechnungen zu Kunde Heinz Meier mit einer Rechnungssumme > 1000 Euro“* oder *„Finde alle Notizen zum Thema Heirat“*.

Der Server übermittelt dem KI-Assistenten automatisch die exakte Tabellenstruktur (inkl. Spaltenkommentaren, **Foreign Keys** und **Indizes**) und führt das generierte `SELECT` streng geschützt im Nur-Lese-Modus aus.

#### Schritt 1: In 10 Sekunden ohne eigene Datenbank ausprobieren

Euphorix bringt eine sofort lauffähige **Schritt-für-Schritt-Beispielanwendung** (`examples/19_pg_mcp_client_demo.ex`) mit, die automatisch das eingebettete PostgreSQL 19 mit ERP-Demodaten (`kunden`, `rechnungen`, `notizen`, `synonyme`) startet:

```bash
# 1. Kurzübersicht aller Optionen anzeigen
./euphorix tools/pg_mcp_server.ex help

# 2. Automatisierter Selbsttest (Schema, Abfragen, Synonyme, 8 Sicherheitstests)
./euphorix tools/pg_mcp_server.ex --selftest

# 3. Vollständige Schritt-für-Schritt-Beispielanwendung ausführen (7 Schritte live)
./euphorix examples/19_pg_mcp_client_demo.ex
```

Die Beispielanwendung zeigt live über Stdio-MCP: Handshake → Werkzeugliste → Live-Schema (`get_schema`) → Beispieldaten (`get_table_sample`) → `EXPLAIN`-Prüfung → Tabellen-Ergebnis für *Heinz Meier > 1000 €* → Synonym-Suche (*„Heirat“* findet auch *„Eheschliessung“*) → Live-Blockade von `DELETE FROM rechnungen`.

**Mit eigenem lokalen Offline-LLM (Ollama, 100 % ohne Cloud):**
```bash
./euphorix examples/19_pg_mcp_client_demo.ex --ollama "Zeig mir alle offenen Rechnungen"
./euphorix examples/19_pg_mcp_client_demo.ex --ollama --model llama3 "Welche Kunden wohnen in Stuttgart?"
```

#### Schritt 2: Eigene PostgreSQL-Datenbank sicher vorbereiten

Lege für den KI-Zugriff in PostgreSQL immer einen **dedizierten Nur-Lese-Benutzer** an, der ausschließlich `SELECT` auf freigegebene Tabellen/Views besitzt:

```sql
CREATE ROLE mcp_readonly LOGIN PASSWORD 'SICHERES_PASSWORT';
GRANT CONNECT ON DATABASE meinedb TO mcp_readonly;
GRANT USAGE ON SCHEMA public TO mcp_readonly;
GRANT SELECT ON TABLE public.kunden, public.rechnungen, public.notizen TO mcp_readonly;
```

**Praxis-Tipps für noch bessere Treffer:**
* **Fachbegriffe per `COMMENT ON` erklären:** Kommentare wie `COMMENT ON COLUMN rechnungen.betrag_brutto IS 'Rechnungssumme in EUR inkl. MwSt';` werden von `get_schema` automatisch an die KI weitergegeben.
* **Eigene Synonyme (optional):** Legst du eine Tabelle `synonyme (gruppe_id INT, begriff TEXT)` und die View `synonym_regeln (target tsquery, substitute tsquery)` an, erkennt `pg_mcp_server.ex` diese **automatisch** und weist die KI auf `ts_rewrite(...)` hin (komplettes Beispiel in `tools/pg_mcp_server.ex` unter `start_demo_db`).
* **Tippfehler-Toleranz & Vektoren (optional):** Auch `CREATE EXTENSION pg_trgm;` und `pgvector`-Spalten werden automatisch erkannt und im Schema-Report ausgewiesen.

#### Schritt 3: In deinen KI-Assistenten einbinden (Antigravity / Claude Desktop / Cursor)

Trage den Server per **Stdio-Transport** in die MCP-Konfiguration ein – z. B. in **`~/.gemini/config/mcp_config.json`** (Antigravity) oder **`claude_desktop_config.json`** (Claude Desktop):

**Zum Ausprobieren (Demo-DB ohne PostgreSQL-Installation):**
```json
{
  "mcpServers": {
    "euphorix-pg-demo": {
      "command": "/pfad/zu/euphorix",
      "args": ["/pfad/zu/tools/pg_mcp_server.ex", "--demo"]
    }
  }
}
```

**Für deine echte PostgreSQL-Datenbank:**
```json
{
  "mcpServers": {
    "meine-datenbank": {
      "command": "/pfad/zu/euphorix",
      "args": ["/pfad/zu/tools/pg_mcp_server.ex"],
      "env": {
        "PG_CONN": "postgresql://mcp_readonly:SICHERES_PASSWORT@127.0.0.1:5432/meinedb",
        "PG_SCHEMA": "public",
        "PG_TABLES": "kunden,rechnungen,notizen",
        "PG_MAX_ROWS": "200",
        "PG_TIMEOUT_MS": "5000"
      }
    }
  }
}
```
*(Ohne `PG_TABLES` werden alle Tabellen und Views im angegebenen Schema sichtbar.)*

#### Schritt 4: Beispiel-Fragen im Chat

Nach dem Neustart des KI-Assistenten kannst du direkt natürlichsprachige Fragen stellen:
* *„Zeig mir alle Rechnungen zu Kunde Heinz Meier mit einer Rechnungssumme über 1000 Euro.“*
* *„Welche Kunden haben offene Rechnungen und wie hoch ist der Gesamtbetrag pro Kunde?“*
* *„Finde alle Notizen zum Thema Heirat.“* (bezieht automatisch Synonyme wie *Eheschließung* / *Eheschliessung* / *Hochzeit* ein)

#### Schritt 5: Übersicht der Werkzeuge, Optionen & Sicherheit

| Option (CLI / Env) | Standard | Beschreibung |
|---|---|---|
| `--conn` / `PG_CONN` | *(leer)* | PostgreSQL Connection-URI (`postgresql://user:pass@host:5432/db`) |
| `--schema` / `PG_SCHEMA` | `public` | Abzufragendes PostgreSQL-Schema |
| `--tables` / `PG_TABLES` | *(alle)* | Kommaliste freigegebener Tabellen/Views (Whitelist) |
| `--max-rows` / `PG_MAX_ROWS` | `200` | Harte Zeilenobergrenze pro Abfrage (max. `2000`) |
| `--timeout-ms` / `PG_TIMEOUT_MS` | `5000` | Abfrage-Timeout in Millisekunden (max. `30000`) |
| `--demo` / `--selftest` / `help` | – | Demo-Modus (Embedded PG 19), Selbsttest oder Hilfe |

* **Bereitgestellte MCP-Tools & Resources:** `get_schema` (und Resource `pg://schema`), `get_table_sample`, `explain_sql`, `query_readonly` sowie Prompt `ask_database`.
* **Mehrstufige Sicherheit:** SQL-Validator (nur einzelnes `SELECT`/`WITH`, blockt DML/DDL/`;`/Dollar-Quoting/`pg_sleep`/`pg_read_file`), `SET LOCAL TRANSACTION READ ONLY`, `statement_timeout`, hartes `LIMIT` und garantierter `ROLLBACK` nach jeder Abfrage.
* **Datenschutz-Hinweis:** Bei Cloud-KI-Clients (z. B. Claude, Antigravity) werden das gelesene Schema und die zurückgelieferten Ergebniszeilen an das Cloud-Modell gesendet. Für streng vertrauliche Daten nutze denselben MCP-Server komplett offline mit einem lokalen Ollama-Modell (z. B. wie in `examples/19_pg_mcp_client_demo.ex --ollama`).
