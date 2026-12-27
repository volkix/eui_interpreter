# Euphorix 1.2.1 (Java 25 VM for OpenEuphoria Syntax) – Developer Manual & API Reference

> 🇩🇪 **Deutsche Version verfügbar:** [HANDBUCH.md](file:///home/volkix/prj/intpret/HANDBUCH.md) | 📚 **API Function Reference:** [FUNKTIONSREFERENZ.md](file:///home/volkix/prj/intpret/FUNKTIONSREFERENZ.md) | 📄 **Overview:** [README.md](file:///home/volkix/prj/intpret/README.md) | ⚖️ **License:** [GNU GPLv3](file:///home/volkix/prj/intpret/LICENSE)

> [!IMPORTANT]
> **✨ New in Euphorix 1.2.1 (VM Performance, PostgreSQL MCP & CLI Reference):**
> * **20–30× Faster VM & Compiler (`sieve8k`: ~80–93 s → ~3–4 s):** Fixed Copy-on-Write refCount leaks in temporary call registers (`OP_BUILTIN`/`OP_CALL`), unlocked HotSpot C2 JIT for all builtins (`execBuiltin` split + `Find` fast path), enforced `without type_check`, inlined global scalar constants, and added flat `Sequence` cloning.
> * **PostgreSQL Text-to-SQL MCP Server (`tools/pg_mcp_server.ex`):** Hardened read-only MCP server with live schema, foreign-key, and index inspection, automatic detection of `synonym_regeln`/`pg_trgm`/`pgvector`, `READ ONLY` transaction guards, `--demo` (Embedded PG 19), and `--selftest`.
> * **Complete CLI Reference (Chapter 23):** All CLI flags, updated `--help` outputs, environment variables, and a clear comparison of `--compile` vs. `--bind` vs. `tools/build_standalone.sh --app`.
>
> **Highlights of the 1.2 Series:**
> * **Structured Exceptions & Stacktraces:** `try / catch / finally / throw` (catches both explicit throws and VM runtime errors) plus full **call stack traces** with filename, line number, and offending source line.
> * **VM Profiler & Parallel Test Runner:** `--profile` / `profile(1)` for per-routine hotspot reports, `trace(1)`, and `--test [--jobs N] [--junit report.xml]` powered by Java 25 Virtual Threads.
> * **Embedded PostgreSQL 19 & PL/pgSQL Helpers:** Full embedded PostgreSQL 19 with persistent data directory (`pg:open_embedded`, `pg:call_proc`, `pg:call_func`, `pg:call_table`, `pg:notices`).
> * **Native RFC 6455 WebSockets & ESP CSRF Protection:** Full-duplex WebSockets (`http:ws_accept`, `http:ws_connect`, `http:ws_send`, `http:ws_recv`) and HMAC-signed CSRF tokens (`esp:csrf_token`, `esp:verify_csrf`).
> * **`euphorix-httpd` Hardening & Observability:** ACME HTTP-01 (`/.well-known/acme-challenge/`), `/healthz`, Prometheus `/metrics`, graceful shutdown, and protection for `.db`/`.sqlite`/`.sql`/`.log`/`.env`.
> * **CRUD Generator v2 & LSP 3.17 v1.2:** `--db pgsql|embedded-pgsql`, `--auth` (PBKDF2 + JWT sessions), server-side pagination/sorting/search, 1-click CSV/XLSX/PDF export, plus LSP Find References, Rename, Workspace Symbols, and `.esp` inline diagnostics.

> [!NOTE]
> **OpenEuphoria Syntax Compatibility:** **Euphorix** is an independent, clean-room high-performance Virtual Machine written in Java 25 (100 % headless, zero Swing/X11 bloat). It natively interprets and executes the **OpenEuphoria 4.x syntax** and standard library, enhanced with modern Java 25 capabilities (Project Leyden AOT Cache, Virtual Threads, Go-style Channels, Async/Await Futures, **`try/catch/finally` & Stacktraces**, **Standalone Hybrid HTTP/HTTPS Web Server `euphorix-httpd`**, **Euphorix Server Pages `std/esp.e`**, **Cascading JSON-Schema CRUD Generator v2**, **Embedded PostgreSQL 19**, **RFC 6455 WebSockets**, High-Density Web-UI `std/vsui.e`, Browser-TUI `std/vstui.e`, Embedded JSON Document DB `std/jsondb.e`, SMTP Mail, Structured Logging, Migrations, JDBC for SQLite & PostgreSQL, UTF-8, and XML/JSON).

This manual is the complete documentation and technical reference for **Euphorix** (`./euphorix`, `./euphorix-httpd`, `./euphorix-standalone`, and `euphorix.jar`). Backward-compatible aliases such as `./eui-java` and `./eui-standalone` are maintained.

The runtime environment combines the clean, lightweight syntax of OpenEuphoria with modern Java platform capabilities (OpenJDK 25):
* **Virtual Threads (Project Loom)** & **Project Leyden AOT Cache (~120 ms cold start)** for scalable servers, asynchronous streaming pipelines, and background processes—completely **without fragile POSIX `fork()`**.
* **Standalone Hybrid HTTP/HTTPS + ESP Web Server (`euphorix-httpd` / `httpd.json`)**: High-speed static files (`ETag`/`304`, `Range`/`206`, `gzip`), on-the-fly ESP rendering, HTTPS with zero-downtime certificate hot-reload, multi-domain VHosts/SNI, streaming reverse proxy, PBKDF2 Basic Auth, rate limiting (429), and CIDR IP filtering.
* **Cascading JSON-Schema CRUD Generator (`euphorix --crud-gen`)**: Generates a complete SQLite+ESP web application with cascading master-detail forms, direct entry at every subschema level, breadcrumbs, and JSON REST APIs from any nested JSON Schema.
* **Seamless Java Interoperability (`std/java.e`)**: Runtime loading of external JAR files, instantiation of Java classes, static and instance method invocation, field access, and dynamic proxy listeners for callbacks.
* **Comprehensive UTF-8 Support**: Consistent handling of non-ASCII characters, German umlauts (`ä`, `ö`, `ü`, `ß`), and worldwide Unicode glyphs across lexer, compiler, bytecode VM, web UIs, and I/O.
* **Built-in Enterprise Modules (76 modules)**: JSON & RFC 9535 JSONPath, JSON-Schema (Draft 2020-12), XML DOM with W3C XPath 1.0 & XSD, SQLite 3 & PostgreSQL (JDBC + Connection Pooling), Schema Migrations (`std/migrate.e`), SMTP Mail (`std/mail.e`), Logging (`std/log.e`), `.env` Loader (`std/env.e`), HTTP/HTTPS client & server, and dual-stack IPv4/IPv6 sockets.
* **Standalone Single-Binary (`./euphorix-standalone`)**: Fully self-contained 42 MB headless single executable bundling a minimal 12-module Java 25 runtime (via `jlink`) with automatic local AOT caching—requiring **no installed Java** on target systems.

---

## Table of Contents

1. [Architecture, Installation, Build & Operations (Java 25 on Linux 64-Bit)](#1-architecture-installation-build--operations-java-25-on-linux-64-bit)
   - 1.1 [Project Structure & Fat-JAR Architecture](#11-project-structure--fat-jar-architecture)
   - 1.2 [Virtual Threads Architecture (Processes & Concurrency without `fork()`)](#12-virtual-threads-architecture-processes--concurrency-without-fork)
   - 1.3 [Native C Binding (.so) via JDK 25 FFM API](#13-native-c-binding-so-via-jdk-25-ffm-api)
   - 1.4 [Prerequisites & Maven Build](#14-prerequisites--maven-build)
   - 1.5 [Managing & Integrating Java Dependencies via `pom.xml`](#15-managing--integrating-java-dependencies-via-pomxml)
   - 1.6 [Self-Contained Single-Binary with Bundled Minimal JRE (`./euphorix-standalone`)](#16-self-contained-single-binary-with-bundled-minimal-jre-euphorix-standalone)
   - 1.7 [Ahead-of-Time Bytecode Compilation (`.exb`), Executable Binding & Dedicated Runtime (`runtime.jar` / `euphorix-rt`)](#17-ahead-of-time-bytecode-compilation-exb-executable-binding--dedicated-runtime-runtimejar--euphorix-rt)
   - 1.8 [Cross-Platform & Microsoft Windows Support (`euphorix.cmd` / `euphorix.bat`)](#18-cross-platform--microsoft-windows-support-euphorixcmd--euphorixbat)
   - 1.9 [Developer Workflow with Hot-Reload File Watcher (`--watch` / `-w`)](#19-developer-workflow-with-hot-reload-file-watcher---watch---w)
   - 1.10 [Linux Daemon Operations & Systemd Units (`tools/make_service.ex`)](#110-linux-daemon-operations--systemd-units-toolsmake_serviceex)
   - 1.11 [Reverse Proxy Operations (lighttpd, Nginx, Caddy)](#111-reverse-proxy-operations-lighttpd-nginx-caddy)
   - 1.12 [IDE Integration & Language Server Protocol (LSP) for Apache NetBeans & VS Code](#112-ide-integration--language-server-protocol-lsp-for-apache-netbeans--vs-code)
2. [Complete Language, Syntax & Standard Reference](#2-complete-language-syntax--standard-reference)
   - 2.1 [Data Types & Type System](#21-data-types--type-system)
   - 2.2 [Visibility, Namespaces & Includes](#22-visibility-namespaces--includes)
   - 2.3 [Operators, Indexing & Slicing](#23-operators-indexing--slicing)
   - 2.4 [Control Structures & Loops](#24-control-structures--loops)
   - 2.5 [Procedures, Functions & Callbacks](#25-procedures-functions--callbacks)
   - 2.6 [Conditional Compilation (`ifdef`)](#26-conditional-compilation-ifdef)
   - 2.7 [All Built-in Routines](#27-all-built-in-routines)
   - 2.8 [Complete Reference of All Include Files & Standard Modules (`std/*.e`, `finanz/*.e` & `euphoria/*.e`)](#28-complete-reference-of-all-include-files--standard-modules-stde-finanze--euphoriae)
     - 2.8.1 [Data Structures, Maps & Algorithms](#281-data-structures-maps--algorithms)
     - 2.8.2 [I/O, File System, Console & Operating System](#282-io-file-system-console--operating-system)
     - 2.8.3 [Text Processing, Unicode & Regex](#283-text-processing-unicode--regex)
     - 2.8.4 [Mathematics, Statistics & Random Numbers](#284-mathematics-statistics--random-numbers)
     - 2.8.5 [Date, Time & Calendar](#285-date-time--calendar)
     - 2.8.6 [Networking, Internet, DNS & URLs](#286-networking-internet-dns--urls)
     - 2.8.7 [Data Formats, XML, JSON & Databases](#287-data-formats-xml-json--databases)
     - 2.8.8 [Desktop GUI, Web Frontend, TUI & Template Frameworks](#288-desktop-gui--web-frontend-frameworks)
     - 2.8.9 [Java Interoperability & Machine Memory](#289-java-interoperability--machine-memory)
     - 2.8.10 [Modern Concurrency, Threads & Multitasking](#2810-modern-concurrency-threads--multitasking)
     - 2.8.11 [Error Handling, Testing & Utilities](#2811-error-handling-testing--utilities)
     - 2.8.12 [Enterprise Extensions & System Info](#2812-enterprise-extensions--system-info)
     - 2.8.13 [Artificial Intelligence, MCP, LLM & RAG](#2813-artificial-intelligence-mcp-llm--rag)
3. [Java Interoperability & JAR Integration (`std/java.e`)](#3-java-interoperability--jar-integration-stdjavae)
   - 3.1 [Loading External JAR Files (`java:load_jar`)](#31-loading-external-jar-files-javaload_jar)
   - 3.2 [Class Resolution & Object Instantiation](#32-class-resolution--object-instantiation)
   - 3.3 [Method Invocation (Static & Instance)](#33-method-invocation-static--instance)
   - 3.4 [Reading and Writing Fields](#34-reading-and-writing-fields)
   - 3.5 [Automatic Type Matching & Conversions](#35-automatic-type-matching--conversions)
   - 3.6 [Event Listeners & Callbacks (`java:create_listener`)](#36-event-listeners--callbacks-javacreate_listener)
   - 3.7 [Subprocess Streaming Pipes with Virtual Threads](#37-subprocess-streaming-pipes-with-virtual-threads)
4. [Standalone Hybrid HTTP/HTTPS + ESP Web Server (`euphorix-httpd`) & Project Leyden AOT Cache](#4-standalone-hybrid-httphttps--esp-web-server-euphorix-httpd--project-leyden-aot-cache)
   - 4.1 [Configuration via `httpd.json` & CLI Flags](#41-configuration-via-httpdjson--cli-flags)
   - 4.2 [HTTPS with Zero-Downtime Certificate Hot-Reload & Multi-Domain SNI](#42-https-with-zero-downtime-certificate-hot-reload--multi-domain-sni)
   - 4.3 [Streaming Reverse Proxy, PBKDF2 Basic Auth, Rate Limiting & CIDR IP ACLs](#43-streaming-reverse-proxy-pbkdf2-basic-auth-rate-limiting--cidr-ip-acls)
   - 4.4 [ESP Response Control (Cookies, Redirects, Status) & Multipart File Uploads](#44-esp-response-control-cookies-redirects-status--multipart-file-uploads)
   - 4.5 [JDK 25 Project Leyden AOT Cache (`make aot`)](#45-jdk-25-project-leyden-aot-cache-make-aot)
5. [UTF-8 String Processing (`std/utf8.e` & VM Engine)](#5-utf-8-string-processing-stdutf8e--vm-engine)
   - 5.1 [Comprehensive UTF-8 Integration in Java 25 Interpreter](#51-comprehensive-utf-8-integration-in-java-25-interpreter)
   - 5.2 [Exact Unicode Operations (`std/utf8.e`)](#52-exact-unicode-operations-stdutf8e)
6. [JSON & RFC 9535 JSONPath (`std/json.e`)](#6-json--rfc-9535-jsonpath-stdjsone)
   - 6.1 [JSON Parsing & Serialization (`std/json.e`)](#61-json-parsing--serialization-stdjsone)
   - 6.2 [RFC 9535 JSONPath Engine with Path Queries](#62-rfc-9535-jsonpath-engine-with-path-queries)
7. [JSON-Schema Draft 2020-12 (`std/json_schema.e`)](#7-json-schema-draft-2020-12-stdjson_schemae)
   - 7.1 [Declarative Schema Validation (Draft 2020-12)](#71-declarative-schema-validation-draft-2020-12)
8. [Document & Tabular Formats: XML, CSV, Excel & PDF (`std/xml.e`, `std/csv.e`, `std/excel.e`, `std/pdf_report.e`)](#8-document--tabular-formats-xml-csv-excel--pdf-stdxmle-stdcsve-stdexcele-stdpdf_reporte)
   - 8.1 [XML DOM, W3C XPath 1.0 & XSD Validation (`std/xml.e`)](#81-xml-dom-w3c-xpath-10--xsd-validation-stdxmle)
   - 8.2 [RFC 4180 High-Performance CSV Engine (`std/csv.e`)](#82-rfc-4180-high-performance-csv-engine-stdcsve)
   - 8.3 [Native Microsoft Excel OpenXML Engine (`std/excel.e`)](#83-native-microsoft-excel-openxml-engine-stdexcele)
   - 8.4 [Standard PDF 1.4 Business Report Generator (`std/pdf_report.e`)](#84-standard-pdf-14-business-report-generator-stdpdf_reporte)
9. [SQL Databases: SQLite 3 (`std/sqlite.e`) & PostgreSQL (`std/pgsql.e`)](#9-sql-databases-sqlite-3-stdsqlitee--postgresql-stdpgsqle)
   - 9.1 [Embedded SQLite 3 Database (`std/sqlite.e`)](#91-embedded-sqlite-3-database-stdsqlitee)
   - 9.2 [Enterprise PostgreSQL Database (`std/pgsql.e`)](#92-enterprise-postgresql-database-stdpgsqle)
10. [Web Servers, Microservices, Security & Realtime (`std/http.e`, `std/auth.e`, `std/session.e`, `std/sse.e`)](#10-web-servers-microservices-security--realtime-stdhttpe-stdauthe-stdsessione-stdssee)
   - 10.1 [HTTP & HTTPS Client (`std/http.e`)](#101-http--https-client-stdhttpe)
   - 10.2 [Embedded Web Server & REST Routing (`std/http.e`)](#102-embedded-web-server--rest-routing-stdhttpe)
   - 10.3 [Enterprise Security: PBKDF2 & JWT HS256 (`std/auth.e`)](#103-enterprise-security-pbkdf2--jwt-hs256-stdauthe)
   - 10.4 [HTTP Session & Cookie Management (`std/session.e`)](#104-http-session--cookie-management-stdsessione)
   - 10.5 [Realtime Server-Sent Events (SSE) Push (`std/sse.e`)](#105-realtime-server-sent-events-sse-push-stdssee)
11. [Dual-Stack Networking & Sockets (`std/socket.e` & `std/net/dns.e`)](#11-dual-stack-networking--sockets-stdsockete--stdnetdnse)
   - 11.1 [Dual-Stack IPv4 & IPv6 Sockets (`std/socket.e`)](#111-dual-stack-ipv4--ipv6-sockets-stdsockete)
   - 11.2 [DNS Name Resolution & URLs (`std/net/dns.e`, `std/net/url.e`)](#112-dns-name-resolution--urls-stdnetdnse-stdneturle)
12. [Demos, Examples & Execution](#12-demos-examples--execution)
   - 12.1 [Overview of Practical Demos](#121-overview-of-practical-demos)
   - 12.2 [Running Demonstration Programs](#122-running-demonstration-programs)
13. [Modern Concurrency: Virtual Threads, Async/Await & Channels (`std/thread.e`, `std/channel.e`, `std/task.e`, `std/cron.e`)](#13-modern-concurrency-virtual-threads-asyncawait--channels-stdthreade-stdchannele-stdtaske-stdcrone)
   - 13.1 [Approach 1: Classic Tasks with Virtual Threads (`task:create_thread`)](#131-approach-1-classic-tasks-with-virtual-threads-taskcreate_thread)
   - 13.2 [Approach 2: Channels / Go-Style Concurrency (`std/channel.e`)](#132-approach-2-channels--go-style-concurrency-stdchannele)
   - 13.3 [Approach 3: Async / Await Futures (`std/thread.e`)](#133-approach-3-async--await-futures-stdthreade)
   - 13.4 [Approach 4: Background Tasks & Cron Scheduler (`std/cron.e`)](#134-approach-4-background-tasks--cron-scheduler-stdcrone)
14. [Web Applications with SAP UI5 Web Components 2.29 (`std/ui5.e`)](#14-web-applications-with-sap-ui5-web-components-229-stdui5e)
   - 14.1 [Architecture & Fiori Horizon Design](#141-architecture--fiori-horizon-design)
   - 14.2 [Component Suite & Declaration](#142-component-suite--declaration)
   - 14.3 [Reactive Server Bridge & Live DOM Updates (`/__ui5_action`)](#143-reactive-server-bridge--live-dom-updates-__ui5_action)
   - 14.4 [Complete Application Example (`examples/07_sapui5_webcomponents_demo.ex`)](#144-complete-application-example-examples07_sapui5_webcomponents_demoex)
15. [Self-Contained High-Density Web-UI Suite (`std/vsui.e`)](#15-self-contained-high-density-web-ui-suite-stdvsuie)
   - 15.1 [Architecture & Philosophy: The Fusion of HTMX and Vaadin](#151-architecture--philosophy-the-fusion-of-htmx-and-vaadin)
   - 15.2 [The Complete 22-Component Suite (`html/lib2/components/`)](#152-the-complete-22-component-suite-htmllib2components)
   - 15.3 [Integrated Asset Server (`/lib2/*`, `/css/*`, `/img/*`)](#153-integrated-asset-server-lib2-css-img)
   - 15.4 [Reactive Event Bridge with `vsevent` & DOM Patches](#154-reactive-event-bridge-with-vsevent--dom-patches)
   - 15.5 [Pixel-Exact Positioning & Window Centering (`ldom.setXYWH`, `opt_xywh`)](#155-pixel-exact-positioning--window-centering-ldomsetxywh-opt_xywh)
   - 15.6 [Commercial Accounting Precision & German Number Formatting (`vsnumber.js`)](#156-commercial-accounting-precision--german-number-formatting-vsnumberjs)
   - 15.7 [Mobile Responsiveness & Touch Ergonomics (`vs-mobile.css`)](#157-mobile-responsiveness--touch-ergonomics-vs-mobilecss)
   - 15.8 [Form Validation & Error Tooltips (`vsui:field_error`)](#158-form-validation--error-tooltips-vsuifield_error)
   - 15.9 [Drag & Drop File Upload Dropzone (`vsui:upload`)](#159-drag--drop-file-upload-dropzone-vsuiupload)
   - 15.10 [Native Responsive SVG Charts (`vsui:chart`)](#1510-native-responsive-svg-charts-vsuichart)
   - 15.11 [Complete Application Examples & Demos (`demo/vsui_demo.ex`, `examples/08_vsui_cockpit_demo.ex`, `examples/11_vsui_charts_und_upload_demo.ex`)](#1511-complete-application-examples--demos-demovsui_demoex-examples08_vsui_cockpit_demoex-examples11_vsui_charts_und_upload_demoex)
16. [Artificial Intelligence: Autonomous Agents, Model Context Protocol (MCP), RAG & LLMs (`std/mcp.e`, `std/rag.e`, `std/llm.e`)](#16-artificial-intelligence-autonomous-agents-model-context-protocol-mcp-rag--llms-stdmcpe-stdrage-stdllme)
   - 16.1 [Architecture: The Interaction between LLM, MCP, and RAG](#161-architecture-the-interaction-between-llm-mcp-and-rag)
   - 16.2 [When LLM + MCP Suffice Alone (and When RAG Is Needed)](#162-when-llm--mcp-suffice-alone-and-when-rag-is-needed)
   - 16.3 [Model Context Protocol (MCP) – Server & Client (`std/mcp.e`)](#163-model-context-protocol-mcp--server--client-stdmcpe)
   - 16.4 [Universal LLM Client (`std/llm.e`)](#164-universal-llm-client-stdllme)
   - 16.5 [Retrieval-Augmented Generation with SQLite FTS5 & Vectors (`std/rag.e`)](#165-retrieval-augmented-generation-with-sqlite-fts5--vectors-stdrage)
   - 16.6 [Complete Autonomous AI Agent (`examples/15_autonomous_agent_mcp_rag_demo.ex`)](#166-complete-autonomous-ai-agent-examples15_autonomous_agent_mcp_rag_demoex)
17. [NEW: Euphorix Server Pages (`std/esp.e`) – On-the-Fly Template Engine (JSP/PHP-Style) for HTML & Non-HTML](#17-new-euphorix-server-pages-stdespe--on-the-fly-template-engine-jspphp-style-for-html--non-html)
   - 17.1 [Architecture & On-the-Fly Philosophy (Zero Pre-Build, Instant Hot-Reload)](#171-architecture--on-the-fly-philosophy-zero-pre-build-instant-hot-reload)
   - 17.2 [Complete Template Syntax (JSP `<% ... %>` & PHP `<?eu ... ?>`)](#172-complete-template-syntax-jsp----php-eu-)
   - 17.3 [Two Seamless Execution Modes: In-Process Engine & Full-Euphorix JSP Mode](#173-two-seamless-execution-modes-in-process-engine--full-euphorix-jsp-mode)
   - 17.4 [Master Layouts, Partials & Custom Backend Functions (`esp:register_func`)](#174-master-layouts-partials--custom-backend-functions-espregister_func)
   - 17.5 [Live HTTP Template Server (`esp:serve_dir`) & Security](#175-live-http-template-server-espserve_dir--security)
   - 17.6 [Non-HTML Templating: Plain-Text Emails, Invoices, Nginx Configs & Markdown Reports](#176-non-html-templating-plain-text-emails-invoices-nginx-configs--markdown-reports)
   - 17.7 [Complete Demos & Tests (`demo/esp_demo.ex`, `examples/esp_non_html_demo.ex`)](#177-complete-demos--tests-demoesp_demoex-examplesesp_non_html_demoex)
18. [Embedded JSON Document Database with Indexing & Schema Search (`std/jsondb.e`)](#18-embedded-json-document-database-with-indexing--schema-search-stdjsondbe)
   - 18.1 [Multi-Instance Collections, Secondary Indexes & Range Queries](#181-multi-instance-collections-secondary-indexes--range-queries)
   - 18.2 [Schema Enforcement & Declarative Search (`find_by_schema`)](#182-schema-enforcement--declarative-search-find_by_schema)
19. [Fullscreen TUI in the Web Browser (`std/vstui.e`)](#19-fullscreen-tui-in-the-web-browser-stdvstuie)
   - 19.1 [Architecture & Fullscreen Concept (`100vw × 100vh`, Zero F-Key Conflicts)](#191-architecture--fullscreen-concept-100vw--100vh-zero-f-key-conflicts)
   - 19.2 [Complete Widget Suite (`std/vstui.e`)](#192-complete-widget-suite-stdvstuie)
   - 19.3 [Practical Example: Interactive VS-TUI Cockpit with Live Patches](#193-practical-example-interactive-vs-tui-cockpit-with-live-patches)
   - 19.4 [Demos & Tests (`demo/vstui_demo.ex`, `tests/t_vstui.e`)](#194-demos--tests-examples12_vstui_demoex-testst_vstuie)
20. [Finance & Tax Suite (`eu_include/finanz/*.e`) & Finance Portal (`demo/finanz_portal.ex`)](#20-finance--tax-suite-eu_includefinanze--finance-portal-demofinanz_portalex)
   - 20.1 [The 6 Financial Modules at a Glance](#201-the-6-financial-modules-at-a-glance)
   - 20.2 [Web Finance Portal & 47 Clean-Room Calculators with DIN 5008 `vsnuminput`](#202-web-finance-portal--47-clean-room-calculators-with-din-5008-vsnuminput)
21. [Production Suite (`std/mail.e`, `std/log.e`, `std/env.e`, `std/migrate.e`, PgSQL Pool) & Cascading JSON-Schema CRUD Generator (`--crud-gen`)](#21-production-suite-stdmaile-stdloge-stdenve-stdmigratee-pgsql-pool--cascading-json-schema-crud-generator---crud-gen)
   - 21.1 [Pure-JDK SMTP Mail Client (`std/mail.e`)](#211-pure-jdk-smtp-mail-client-stdmaile)
   - 21.2 [Structured Logging (`std/log.e`) & `.env` Config Loader (`std/env.e`)](#212-structured-logging-stdloge--env-config-loader-stdenve)
   - 21.3 [Schema Migrations (`std/migrate.e`) & PostgreSQL Connection Pooling (`std/pgsql.e`)](#213-schema-migrations-stdmigratee--postgresql-connection-pooling-stdpgsqle)
   - 21.4 [Cascading JSON-Schema CRUD Generator with VS-UI & Native ESP-AJAX (`euphorix --crud-gen`)](#214-cascading-json-schema-crud-generator-with-vs-ui--native-esp-ajax-euphorix---crud-gen)
22. [✨ NEW (v1.2): Embedded PostgreSQL 19, Exceptions (`try/catch/finally`), Profiler, WebSockets & CRUD Generator v2](#22-embedded-postgresql-19-exceptions-trycatchfinally-profiler-websockets--crud-generator-v2)
   - 22.1 [Embedded PostgreSQL 19 & PL/pgSQL Helpers (`std/pgsql.e`)](#221-embedded-postgresql-19--plpgsql-helpers-stdpgsqle)
   - 22.2 [Structured Exception Handling (`try / catch / finally / throw`) & Full Stacktraces](#222-structured-exception-handling-try--catch--finally--throw--full-stacktraces)
   - 22.3 [VM Profiler (`--profile`), Tracer & Parallel Test Runner (`--test`)](#223-vm-profiler---profile-tracer--parallel-test-runner---test)
   - 22.4 [Native RFC 6455 WebSockets (`std/http.e`) & ESP CSRF Protection (`std/esp.e`)](#224-native-rfc-6455-websockets-stdhttpe--esp-csrf-protection-stdespe)
   - 22.5 [`euphorix-httpd` Hardening, ACME HTTP-01 & Observability](#225-euphorix-httpd-hardening-acme-http-01--observability)
   - 22.6 [LSP 3.17 v1.2 & CRUD Generator v2](#226-lsp-317-v12--crud-generator-v2)
23. [Complete Command-Line Reference (CLI Options & Environment Variables)](#23-complete-command-line-reference-cli-options--environment-variables)
   - 23.1 [Main CLI (`euphorix` / `eux` / `eui-java`)](#231-main-cli-euphorix--eux--eui-java)
   - 23.2 [Bytecode Runtime (`euphorix-rt` / `runtime.jar`)](#232-bytecode-runtime-euphorix-rt--runtimejar)
   - 23.3 [Web Server (`euphorix --serve` / `euphorix-httpd`)](#233-web-server-euphorix---serve--euphorix-httpd)
   - 23.4 [Parallel Test Runner (`euphorix --test`)](#234-parallel-test-runner-euphorix---test)
   - 23.5 [CRUD Generator (`euphorix --crud-gen`)](#235-crud-generator-euphorix---crud-gen)
   - 23.6 [Environment Variables & Launcher Scripts](#236-environment-variables--launcher-scripts)
   - 23.7 [User Guide: Querying PostgreSQL with AI (`tools/pg_mcp_server.ex`)](#237-user-guide-querying-postgresql-with-ai-toolspg_mcp_serverex)

> 📚 **Complete Function & Procedure Reference:** Every one of the **81 built-in standard routines** and all **987 public functions and procedures** across all **76 `eu_include/` modules** (= **1,068 entries**) — complete with explanation and practical code example — is documented in **[FUNKTIONSREFERENZ.md](file:///home/volkix/prj/intpret/FUNKTIONSREFERENZ.md)**.

---

## 1. Architecture, Installation, Build & Operations (Java 25 on Linux 64-Bit)

### 1.1 Project Structure & Fat-JAR Architecture

The interpreter builds as a **standalone Fat-JAR (`euphorix.jar`)**. When built with Maven, all dependencies (JDBC drivers, Jackson JSON, FlatLaf look-and-feel, embedded standard library) are shaded into a single archive:

```
prj/intpret/
├── euphorix (eui-java, eux) <- Shell launcher with optimized JVM parameters
├── euphorix.jar (eui.jar)   <- Standalone Java 25 Fat-JAR (19.4 MB shaded)
├── euphorix-standalone      <- Standalone 53 MB single executable (bundled minimal JRE)
├── euphorix.cmd / .bat      <- Windows command launchers
├── pom.xml                  <- Maven project descriptor for JDK 25 & Shade plugin
├── eu_include/              <- Standard library (std/*.e, euphoria/*.e)
│   ├── std/
│   │   ├── gui.e            <- Swing & AWT Desktop GUI API
│   │   ├── java.e           <- Java Interoperability, JAR Loader & Virtual Thread Pipes
│   │   ├── utf8.e           <- Unicode & UTF-8 string manipulation
│   │   ├── json.e           <- JSON & RFC 9535 JSONPath
│   │   ├── json_schema.e    <- JSON-Schema Draft 2020-12
│   │   ├── xml.e            <- XML DOM, XPath 1.0, XSD
│   │   ├── sqlite.e         <- SQLite 3 API
│   │   ├── pgsql.e          <- PostgreSQL API
│   │   ├── http.e           <- HTTP/HTTPS Client & Server
│   │   └── ...              <- sequence.e, math.e, regex.e, socket.e, etc.
├── java/src/main/java/eu/   <- Java 25 source code
│   ├── Main.java            <- CLI entry point, UTF-8 & AWT property initialization
│   ├── Lexer.java           <- Lexer with native UTF-8 multi-byte encoding
│   ├── Compiler.java        <- Single-pass bytecode compiler & constant folder
│   ├── Bytecode.java        <- 3-address register instruction set (OpCodes)
│   ├── VM.java              <- Slim register VM (~3,260 lines) with O(1) MachineModule dispatch & ServiceLoader
│   ├── Value.java           <- 48-bit Int, IEEE-754 Atom & Copy-on-Write Sequences
│   ├── JavaInterop.java     <- Hardened reflection bridge (caching, free, last_error, List/Map) & pipes
│   └── machine/             <- 13 modular subsystems (MachineModule interface):
│       ├── MachineModule.java   <- Plugin extension interface (ServiceLoader-extensible)
│       ├── FileSystemModule.java, RegexModule.java, SocketModule.java
│       ├── HttpModule.java, ConcurrencyModule.java, JavaInteropModule.java
│       ├── JsonModule.java, XmlModule.java, Utf8Module.java
│       └── SqliteModule.java, PgSqlModule.java, OfficeModule.java, CryptoModule.java
├── tools/
│   └── build_standalone.sh  <- jlink packaging tool for standalone executable
└── demo/
    └── gui_demo.ex          <- Interactive GTK+ Swing GUI demo application
```

#### The `./euphorix` Launcher Script
The launcher script (`./euphorix` with aliases `./eui-java` and `./eux`) provides optimized Linux 64-bit JVM parameters:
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

### 1.2 Virtual Threads Architecture (Processes & Concurrency without `fork()`)

In C programs, `fork()` clones the address space of the process, which is problematic and prone to deadlocks in multithreaded environments.

The Java 25 Edition utilizes **Virtual Threads (Project Loom)** exclusively:
1. **Subprocess Pipes (`pipe_open`, `pipe_read`, `pipe_write`, `pipe_close`)**:
   Subprocesses launch asynchronously via `java.lang.ProcessBuilder`. Dedicated virtual threads continuously read `stdout` and `stderr` into lock-free `LinkedBlockingQueue` buffers. This eliminates pipeline stalls and deadlocks without blocking the Euphoria interpreter thread.
2. **HTTP/HTTPS Servers**:
   Incoming connections to `http:server_create` dispatch across a virtual thread executor. Thousands of concurrent connections consume minimal operating system resources.
3. **Re-entrant Event Callbacks**:
   Swing and background threads safely invoke Euphoria callback routines via `VM.invokeRoutine()`.

---

### 1.3 Native C Binding (.so) via JDK 25 FFM API

Standard OpenEuphoria C-FFI routines (`open_dll`, `define_c_func`, `define_c_proc`, `c_func`, `c_proc`, `allocate`, `free`, `peek*`, `poke*`) interface with native Linux shared objects through the **JDK 25 Foreign Function & Memory (FFM) API**:
* Shared libraries (`.so`) load via `SymbolLookup.libraryLookup(Path, Arena)`.
* Function invocations execute through `Linker.nativeLinker().downcallHandle()` using native ABI descriptors (`ValueLayout.JAVA_INT`, `JAVA_LONG`, `ADDRESS`, `JAVA_DOUBLE`).
* Off-heap memory is allocated via `MemorySegment.allocateNative()`.

This enables direct calls into Linux system libraries (e.g. `libc.so.6`, `libm.so.6`, `libcrypto.so`) without any C compiler.

---

### 1.4 Prerequisites & Maven Build

* **Operating System**: Linux 64-Bit (`x86_64`)
* **Java SDK**: OpenJDK 25 (at `/home/volkix/prg/jdk25` or configured via `JAVA_HOME`)
* **Build Tool**: Apache Maven (`mvn`)

```bash
# Build the Fat-JAR (euphorix.jar)
JAVA_HOME=/home/volkix/prg/jdk25 mvn clean package -DskipTests

# Execute an OpenEuphoria script
./euphorix demo/gui_demo.ex

# Run unit test suites (Java 25 Runner)
./tools/run_all_tests ./euphorix tests/t_gui.e tests/t_java_interop.e tests/t_concurrency.ex
```

---

### 1.5 Managing & Integrating Java Dependencies via `pom.xml`

Managing dependencies through [`pom.xml`](file:///home/volkix/prj/intpret/pom.xml) makes millions of Java libraries instantly accessible in OpenEuphoria without classpath configuration.

#### How Fat-JAR Dependency Management Works:
1. **Central Declaration**: Libraries declared in `pom.xml` are downloaded automatically from Maven Central, along with all transitive dependencies.
2. **Automatic Shading**: The `maven-shade-plugin` unpacks all classes and bundles them directly into `euphorix.jar`.
3. **Immediate Euphoria Availability**: Every class becomes accessible in Euphoria using `java:new_object()` and `java:call_static()`.

#### Example: Adding a New Java Library (3 Steps)

To add libraries such as **JFreeChart** (data visualization), **Apache POI** (Excel/Office documents), or **ZXing** (barcodes):

1. **Add dependency to `pom.xml`**:
   ```xml
   <dependency>
       <groupId>org.jfree</groupId>
       <artifactId>jfreechart</artifactId>
       <version>1.5.4</version>
   </dependency>
   ```

2. **Repackage the Fat-JAR**:
   ```bash
   JAVA_HOME=/home/volkix/prg/jdk25 mvn package -DskipTests
   ```

3. **Use directly in Euphoria**:
   ```euphoria
   include std/java.e as java

   atom chart = java:call_static("org.jfree.chart.ChartFactory", "createBarChart", {
       "Revenue 2026", "Category", "EUR", dataset
   })
   ```

#### Pre-configured Enterprise Dependencies in `pom.xml`:
* **SQLite JDBC** (`org.xerial:sqlite-jdbc`): Native SQLite 3 driver with bundled C engine for Linux x86_64.
* **PostgreSQL JDBC** (`org.postgresql:postgresql`): Full PostgreSQL driver supporting SCRAM-SHA-256 and TLS.
* **Jackson Databind** (`com.fasterxml.jackson.core:jackson-databind`): Fast JSON and RFC 9535 JSONPath engine.
* **SLF4J-NOP** (`org.slf4j:slf4j-nop`): Silent logging backend for clean CLI output.

---

### 1.6 Self-Contained Single-Binary with Bundled Minimal JRE (`./euphorix-standalone`)

The entire interpreter, including a **stripped-down headless Java 25 runtime (without `java.desktop`/Swing)**, can be packaged into a **single, standalone 42 MB executable**:

```bash
# Build ./euphorix-standalone (42 MB xz-compressed, with automatic AOT cache training)
make standalone
# or directly:
./tools/build_standalone.sh ./euphorix-standalone
```

#### How the Standalone Executable Operates:
1. **`jlink` (Java Linker)** extracts only the 12 required headless modules (`java.base`, `java.sql`, `java.net.http`, `java.xml`, `jdk.httpserver`, etc.), omitting `java.desktop`/X11 completely.
2. The [`tools/build_standalone.sh`](file:///home/volkix/prj/intpret/tools/build_standalone.sh) script bundles the mini-JRE, `euphorix.jar`, and the 4 KB AOT training workload into an archive with an auto-extracting shell header.
3. **Execution**:
   - The file [`euphorix-standalone`](file:///home/volkix/prj/intpret/euphorix-standalone) (with alias `eui-standalone`) can be copied to any Linux 64-bit machine (e.g. to `/usr/local/bin/euphorix`).
   - **No Java runtime or JDK is required on the target machine!**
   - On initial launch, the runtime extracts to `~/.cache/euphorix/java25-runtime/<hash>/` and automatically creates a local **JDK 25 AOT cache**. Subsequent launches start in ~**130 ms**!
   - **Advantage over GraalVM**: Full support for runtime JAR loading (`java:load_jar`), virtual threads, reflection, and HotSpot JIT optimization without closed-world limitations.

### 1.7 Ahead-of-Time Bytecode Compilation (`.exb`), Executable Binding & Dedicated Runtime (`runtime.jar` / `euphorix-rt`)

For commercial organizations and enterprise deployments looking to **protect proprietary Euphoria source code (`.ex`, `.e`)** and eliminate startup latency, Euphorix provides a complete Ahead-of-Time (AOT) bytecode compiler and dedicated runtime ecosystem:

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                             DEVELOPMENT WORKFLOW                             │
├──────────────────────────────────────────────────────────────────────────────┤
│  Source Code (.ex) ──[ euphorix --compile ]──> Precompiled Bytecode (.exb)   │
│         │                                                      │             │
│         └──[ euphorix --bind ]──> Self-Executing Binary        │             │
│                                           │                    │             │
├───────────────────────────────────────────┼────────────────────┼─────────────┤
│                 PRODUCTION / CLIENT SITES ▼                    ▼             │
│                                     ┌─────────────┐     ┌──────────────────┐ │
│                                     │ myapp (ELF) │     │   runtime.jar    │ │
│                                     └─────────────┘     │  (euphorix-rt)   │ │
│                                                         └──────────────────┘ │
│                                                         NO Compiler          │
│                                                         NO Lexer / Parser    │
│                                                         NO Source Files      │
└──────────────────────────────────────────────────────────────────────────────┘
```

#### 1. Ahead-of-Time Bytecode Compilation (`-b` / `--compile`)
Compiles Euphoria source files into an optimized standalone binary bytecode archive (`.exb`), resolving and bundling all included standard modules:
```bash
# Compile app.ex to app.exb:
./euphorix --compile app.ex -o app.exb
# or shorthand:
./euphorix -b app.ex -o app.exb
```
* **Binary Format:** High-density GZIP-compressed binary format starting with magic identifier `EXB1` (`0x45584231`). Encodes register instructions, constant pools, routine signatures, and static type metadata.
* **Intellectual Property Protection:** Source code files (`.ex`, `.e`) are never distributed to client systems.

#### 2. Dedicated Bytecode Runtime (`runtime.jar` / `./euphorix-rt`)
In addition to the full compiler/interpreter fat-JAR (`euphorix.jar`), the build process (`make runtime` or `make java`) produces a stripped, minimal runtime JAR:
```bash
# Execute precompiled bytecode with minimal runtime:
java -jar runtime.jar app.exb [args...]

# Or directly using the CLI wrapper script:
./euphorix-rt app.exb [args...]
# or alias:
./runtime app.exb
```
* **Stripped of Compiler and Sources:** `runtime.jar` completely excludes `Compiler*.class`, `Lexer*.class`, `Token*.class`, `TokenType*.class`, and the entire `/eu_include/**` standard library source tree.
* **Security & Hardening:** End users and operators cannot modify or compile arbitrary code on target production servers.
* **Helpful Diagnostics:** If an uncompiled `.ex` file is mistakenly passed to the runtime, it aborts cleanly with instructions on how to compile it.

#### 3. Startup Performance Benchmarks (`--time` / `-t`)
Ahead-of-Time bytecode skips source lexing, AST construction, and include resolution entirely:
| Mode | Command | Startup / Load Time | VM Execution | Total Wall-Clock |
| :--- | :--- | :--- | :--- | :--- |
| **Interpreter (`.ex`)** | `./euphorix -t tutorial/10_web_und_gui.ex` | **285 – 419 ms** | ~280 ms | ~570 – 700 ms |
| **Bytecode (`.exb`)** | `java -jar runtime.jar -t tutorial/10_web_und_gui.exb` | **24 – 41 ms** | ~240 ms | **~270 – 290 ms** |
> 🚀 **Result:** Bytecode startup is **7x to 10x faster**, cutting total execution time in half.

#### 4. Self-Executing Bound Binaries (`--bind`)
Creates a standalone executable Linux binary with embedded bytecode payload:
```bash
./euphorix --bind my_service.ex -o my_service
chmod +x my_service
./my_service --port 8080
```

#### 5. Self-Contained Standalone Single-Binary (`tools/build_standalone.sh --app`)
The premier distribution model bundling the precompiled application with a minimal 60 MB Java 25 JRE:
```bash
./tools/build_standalone.sh --app my_service.ex -o my_service-standalone
```
* Requires **zero pre-installed Java** and **zero external dependencies**.
* Contains **no source code**—only the precompiled `app.exb`, `runtime.jar`, and static VS-UI assets (`html/`).

### 1.8 Cross-Platform & Microsoft Windows Support (`euphorix.cmd` / `euphorix.bat`)

Thanks to the pure Java 25 bytecode engine, `euphorix.jar` runs out of the box on **Microsoft Windows** (10, 11, Server) and **macOS** with zero code changes:

* **Dynamic OS Detection**: At compile time, flags such as `WINDOWS`, `WIN32` or `LINUX`, `UNIX` are resolved dynamically via `System.getProperty("os.name")`. The built-in `platform()` returns `2` (`WIN32`) on Windows.
* **Paths & Environment Variables**: `EUINC` automatically splits paths using `File.pathSeparator` (semicolon `;` on Windows, colon `:` on Linux), fully respecting Windows drive letters (`C:\...`).
* **Shell & Process Execution**: Shell commands (`system()`, `JavaInterop.pipeExec`) invoke `cmd.exe /c` automatically on Windows and `/bin/sh -c` on Unix.
* **Windows Launchers**: Convenient command-line wrappers [euphorix.cmd](file:///home/volkix/prj/intpret/euphorix.cmd) and [euphorix.bat](file:///home/volkix/prj/intpret/euphorix.bat) are provided in the root directory:
  ```cmd
  euphorix.cmd my_script.ex
  ```

### 1.9 Developer Workflow with Hot-Reload File Watcher (`--watch` / `-w`)

When building web APIs, services, or desktop UIs, manual application restarts after each code modification slow down productivity. Passing `--watch` (or short `-w`) directs Euphorix to monitor the script directory and all related files in real time:

```bash
# Start your script with live file watching
./euphorix --watch my_server.ex

# Or short form:
./euphorix -w my_server.ex
```

* **Under the Hood:** Powered by the JDK 25 `WatchService`, recursively capturing file change events (`ENTRY_CREATE`, `ENTRY_MODIFY`, `ENTRY_DELETE` on `.ex` and `.e` files).
* **Smart Debounce:** Rapid consecutive edits are debounced over a 200ms window to prevent race conditions during multi-file saves.
* **Instant Automatic Reload:** When a change is saved, the running process is gracefully recycled and replaced with the updated source code immediately.

### 1.10 Linux Daemon Operations & Systemd Units (`tools/make_service.ex`)

For production deployments under Linux, the integrated CLI generator `tools/make_service.ex` produces hardened systemd unit definitions:

```bash
# Usage:
./euphorix tools/make_service.ex <script.ex> [service-name] [description] [user]

# Example:
./euphorix tools/make_service.ex examples/05_rest_api_microservice.ex euphorix-api "Euphorix Microservice" volkix
```

The tool produces a production-grade systemd service unit (e.g. `euphorix-api.service`) with:
* **Automatic Recovery (`Restart=always`, `RestartSec=5`)**: Recovers automatically from transient errors or unexpected termination.
* **Dedicated User & Working Directory**: Runs unprivileged under the specified service account.
* **Journald Logging**: Standard and error output stream directly into `systemd-journald`.
* **Resource Optimization**: Configures `LimitNOFILE=65536` for high-throughput connection concurrency.

The generator also outputs the exact deployment commands:

```bash
sudo cp euphorix-api.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now euphorix-api
sudo journalctl -u euphorix-api -f
```

### 1.11 Reverse Proxy Operations (lighttpd, Nginx, Caddy)

For production deployments of web applications and interactive dashboards ([std/vsui.e](file:///home/volkix/prj/intpret/eu_include/std/vsui.e)), running the Euphorix service behind a lightweight reverse proxy is standard best practice.

> [!TIP]
> **100% Self-Contained:** When using the 52 MB single-binary (`tools/build_standalone.sh --app app.ex`), the embedded HTTP server, all 22 VS-UI web components, CSS, and JS files are **packaged directly inside the executable**. No separate directories or files need to be deployed to the host server!

#### lighttpd Configuration (`/etc/lighttpd/conf-available/99-euphorix.conf`)
```lighttpd
server.modules += ( "mod_proxy" )

$HTTP["host"] == "cockpit.my-company.com" {
    # Forward all dynamic requests and web assets to Euphorix:
    proxy.server = ( "" => (
        ( "host" => "127.0.0.1", "port" => 8089 )
    ))
    proxy.header = (
        "map-host-request" => ( "-" => "$0" )
    )
}
```

#### Nginx Configuration (`/etc/nginx/sites-available/euphorix.conf`)
```nginx
server {
    listen 80;
    server_name cockpit.my-company.com;

    location / {
        proxy_pass http://127.0.0.1:8089;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_buffering off; # Required for reactive VS-UI updates and Server-Sent Events (SSE)
    }
}
```

---

### 1.12 IDE Integration & Language Server Protocol (LSP) for Apache NetBeans & VS Code

To provide a first-class developer experience with error detection and code intelligence, Euphorix includes a complete **Language Server** complying with the **LSP 3.17 specification**:

```bash
./euphorix --lsp
```

The language server operates over standard I/O (JSON-RPC 2.0) and integrates seamlessly into Apache NetBeans and VS Code.

#### Supported Capabilities

1. **Real-Time Diagnostics (Syntax Checking):**
   * On every change, the compiler performs in-memory analysis and reports errors immediately with line, column, and diagnostic message.
   * Red squiggly lines appear in the editor and automatically clear upon fixing the issue.
2. **Code Completion (IntelliSense & Snippets):**
   * **Keywords & Snippets:** Typing `if`, `for`, `while`, `function`, `procedure`, `switch`, etc., provides template expansions.
   * **Built-in Functions:** Auto-completes core functions (`puts`, `printf`, `length`, `append`, etc.) with signatures.
   * **Module Namespaces:** Triggered by `:` (e.g. `vsui:`, `map:`, `json:`, `sequence:`, `io:`, `math:`, `sqlite:`, `http:`), listing all exported procedures/functions.
   * **Local Symbols:** Auto-completes routines and constants declared within the active file.
3. **Hover Documentation:**
   * Hovering over keywords or routines displays Markdown documentation with signatures and parameter explanations.
4. **Go-to-Definition (`F12` / `Ctrl + Click`):**
   * Navigates directly to routine or type declarations.
5. **Document Symbols & Outline:**
   * Displays the hierarchical structure of routines and types in the IDE outline panel.

---

#### Apache NetBeans Integration (NetBeans 12, 19, 25, 31+)

Apache NetBeans provides built-in support for generic Language Servers (`org-netbeans-modules-lsp-client.jar`).

##### Automated Setup (Recommended)

Run the included configuration script:

```bash
./tools/setup_netbeans_lsp.sh
```

This writes the LSP configuration directly into NetBeans preferences (`~/.netbeans/<version>/config/Preferences/org/netbeans/modules/lsp/client.properties`).

##### Manual Configuration via NetBeans UI

1. Open **Tools** -> **Options** -> **Editor** -> **Language Servers** tab.
2. Click **Add...** and enter:
   * **Name:** `Euphorix (OpenEuphoria)`
   * **File Extensions:** `ex, e, ew, eu`
   * **MIME-Type:** `text/x-euphoria`
   * **Server Command:** `/home/volkix/prj/intpret/euphorix --lsp`
3. Click **Apply** and **OK**.

Opening any `.ex` or `.e` file will automatically start the language server.

---

#### Visual Studio Code Integration

Extension files are provided in [editors/vscode/](file:///home/volkix/prj/intpret/editors/vscode/).

##### Option A: Install Extension Folder

Copy `editors/vscode` to your VS Code extensions folder:

```bash
# Linux / macOS:
cp -r editors/vscode ~/.vscode/extensions/euphorix-lsp

# Windows:
xcopy /E /I editors\vscode %USERPROFILE%\.vscode\extensions\euphorix-lsp
```

##### Option B: Generic LSP Client Extension

If using the **Generic LSP Client** extension in VS Code, add to `settings.json`:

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

## 2. Complete Language, Syntax & Standard Reference

### 2.1 Data Types & Type System

OpenEuphoria features a clean, hierarchical type system:

```
        object (any value: number or sequence)
       /      \
    atom      sequence (nested list: {1, "text", {2, 3}})
     |
  integer (48-bit signed integer)
```

- **`integer`**: 48-bit signed integers in range `[-140737488355328, +140737488355327]`.
- **`atom`**: Any numerical value—integer or 64-bit IEEE-754 floating-point (`double`).
- **`sequence`**: Ordered, **1-based** dynamic array (`{}`). Strings are sequences of byte values.

#### Multiline Strings & Raw Strings (Backticks & Triple-Quotes)
Euphorix supports three convenient string literal styles:
1. **Classic Strings (`"..."`)**: Standard single-line strings with escape sequences (`\n`, `\t`, `\"`, `\\`).
2. **Backtick Strings (`` `...` ``)**: Multiline raw strings. Double quotes (`"`) do **not** need escaping. Perfect for JSON, SQL, and HTML:
   ```euphoria
   sequence json_doc = `
   {
       "name": "Schulze Maschinenbau",
       "status": "Tier-A",
       "turnover": 142500.00
   }
   `
   ```
3. **Triple-Quote Strings (`"""..."""`)**: Multiline raw text blocks (familiar from Python/Kotlin). Line breaks and embedded quotes are preserved literally:
   ```euphoria
   sequence query = """
   SELECT kdnr, name, turnover
   FROM customers
   WHERE status = 'Tier-A'
   """
   ```
- **`object`**: Universal type capable of holding an `atom` or a `sequence`.

#### Variables, Constants & Enums
```euphoria
integer count = 42
atom price = 19.95
sequence name = "Euphoria"
constant VAT = 0.19, CURRENCY = "EUR"
enum STATUS_READY = 1, STATUS_ACTIVE, STATUS_DONE
```

#### Custom Types (`type ... end type`)
```euphoria
type percentage(object x)
    return integer(x) and x >= 0 and x <= 100
end type

percentage discount = 15   -- Validated dynamically upon assignment
```

---

### 2.2 Visibility, Namespaces & Includes

| Keyword | Visibility |
|---|---|
| *(none)* | File-local (`local`). |
| `export` | Accessible only to files that directly include this file. |
| `public` | Accessible to includers (and re-exported by public includes). |
| `global` | Visible program-wide across all files. |
| `override` | Selectively overrides a built-in or global routine. |

```euphoria
-- In mylib.e:
namespace mylib
public function double_val(atom x)
    return x * 2
end function

-- In main program:
include mylib.e as m
? m:double_val(21)   -- Output: 42
```

---

### 2.3 Operators, Indexing & Slicing

#### Indexing and Slicing (1-based)
* `s[1]`: First element
* `s[$]`: Last element (`$` represents `length(s)`)
* `s[$-1]`: Second to last element
* `s[2..4]`: Sub-sequence slice from index 2 to 4
* `s[2..$-1]`: Slice excluding first and last elements

#### Concatenation & Element-wise Operations
* `&`: Flattens and concatenates sequences (`"Hello " & "World"`).
* Arithmetic operators (`+`, `-`, `*`, `/`) apply element-wise across sequences:
  `{10, 20} * 2` yields `{20, 40}`.
* **Equality Testing**: The `=` operator performs element-wise comparisons. To test whether two sequences or strings are identical as a whole, use **`equal(a, b)`**!

---

### 2.4 Control Structures & Loops

```euphoria
-- If statement
if condition then
    action1()
elsif alt_condition then
    action2()
else
    action3()
end if

-- Switch statement
switch cmd do
    case "start", "run" then
        start_service()
        break
    case "stop" then
        stop_service()
        break
    case else
        unknown_cmd()
end switch

-- For loop
for i = 1 to 10 by 2 do
    ? i
end for

-- While loop
while is_running do
    process_next()
end while

-- Loop-until loop
loop do
    step()
    until is_done
```

---

### 2.5 Procedures, Functions & Callbacks

* **`procedure`**: Executes code without returning a value.
* **`function`**: Returns a value using `return <val>`.
* **Default Parameters**: Parameters can have default values (`function f(integer a, integer b = 10)`).
* **Multi-assignment (Destructuring)**:
  ```euphoria
  function coords()
      return {12.5, 48.2}
  end function
  atom x, y
  {x, y} = coords()
  ```
* **Routine IDs & Dynamic Invocation**:
  `integer rid = routine_id("my_function")`
  `object res = call_func(rid, {arg1, arg2})`

---

### 2.6 Conditional Compilation (`ifdef`)

```euphoria
ifdef LINUX then
    constant PATH_SEP = "/"
elsifdef WINDOWS then
    constant PATH_SEP = "\\"
end ifdef
```
Predefined symbols: `EU4`, `EU4_0`, `EU4_1`, `UNIX`, `LINUX`, `BITS64`, `LONG64`, `JAVA`, `JAVA25`, `CONSOLE`.

---

### 2.7 All Built-in Routines

#### Type Checking & Comparisons
* `integer(x)`: `1` if integer, else `0`.
* `atom(x)`: `1` if number (`integer` or `double`), else `0`.
* `sequence(x)`: `1` if sequence/string, else `0`.
* `object(x)`: `1` if initialized.
* `equal(a, b)`: Deep equality test (`1` or `0`).
* `compare(a, b)`: Lexicographical comparison (`-1`, `0`, `+1`).

#### Sequence & String Operations
* `length(s)`: Number of elements / bytes in `s`.
* `append(s, x)`: Appends `x` as a single element.
* `prepend(s, x)`: Prepends `x` as a single element.
* `repeat(item, count)`: Creates a sequence of `count` identical items.
* `find(needle, haystack, start=1)`: Finds element index in sequence (`0` if not found).
* `match(sub, haystack, start=1)`: Finds substring index in sequence (`0` if not found).
* `insert(s, item, index)` / `splice(s, items, index)`: Inserts element or slice.
* `remove(s, start, stop=start)`: Removes slice range.
* `replace(s, rep, start, stop=start)`: Replaces slice range with `rep`.

#### Console & File I/O
* `puts(fn, text)`: Writes string to file channel (`1` = STDOUT, `2` = STDERR).
* `printf(fn, fmt, values)`: Formatted output (`%d`, `%f`, `%s`, `%x`).
* `sprintf(fmt, values)`: Formatted string creation.
* `gets(fn)`: Reads line from file channel (or `-1` on EOF).
* `getc(fn)`: Reads single byte (or `-1` on EOF).
* `open(path, mode)`: Opens file (`"r"`, `"w"`, `"a"`, `"rb"`, `"wb"`).
* `close(fn)`: Closes file.
* `seek(fn, pos)` / `where(fn)`: Moves or queries file pointer position.

---

### 2.8 Complete Reference of All Include Files & Standard Modules (`std/*.e`, `finanz/*.e` & `euphoria/*.e`)

This section documents the core include files in the Euphorix standard library, their exact purpose, and their public procedures (`public procedure`) and functions (`public function`). For the auto-generated exhaustive reference of all 73 `eu_include/` modules and 1,038 routines (79 built-ins + 959 module routines) with practical code examples, see [FUNKTIONSREFERENZ.md](FUNKTIONSREFERENZ.md).

#### Category Overview:

* [2.8.1 Data Structures, Maps & Algorithms (10 Modules)](#281-data-structures-maps--algorithms)
* [2.8.2 I/O, File System, Console & Operating System (8 Modules)](#282-io-file-system-console--operating-system)
* [2.8.3 Text Processing, Unicode & Regex (7 Modules)](#283-text-processing-unicode--regex)
* [2.8.4 Mathematics, Statistics & Random Numbers (4 Modules)](#284-mathematics-statistics--random-numbers)
* [2.8.5 Date, Time & Calendar (1 Module)](#285-date-time--calendar)
* [2.8.6 Networking, Internet, DNS & URLs (5 Modules)](#286-networking-internet-dns--urls)
* [2.8.7 Data Formats, XML, JSON & Databases (5 Modules)](#287-data-formats-xml-json--databases)
* [2.8.8 Desktop GUI, Web Frontend, TUI & Template Frameworks (5 Modules, incl. `std/esp.e` & `std/vstui.e`)](#288-desktop-gui--web-frontend-frameworks)
* [2.8.9 Java Interoperability & Machine Memory (3 Modules)](#289-java-interoperability--machine-memory)
* [2.8.10 Modern Concurrency, Threads & Multitasking (3 Modules)](#2810-modern-concurrency-threads--multitasking)
* [2.8.11 Error Handling, Testing & Utilities (3 Modules)](#2811-error-handling-testing--utilities)
* [2.8.12 Enterprise Extensions & System Info (8 Modules)](#2812-enterprise-extensions--system-info)
* [2.8.13 Artificial Intelligence, MCP, LLM & RAG (3 Modules)](#2813-artificial-intelligence-mcp-llm--rag)

---

### 2.8.1 Data Structures, Maps & Algorithms

#### `std/sequence.e` (Namespace: `stdseq`)

* **Purpose:** Comprehensive sequence manipulation: multidimensional slicing, transformations, filtering, flattening, combining, and columnar operations.
* **Public Functions & Procedures (39):**
  * `public function binop_ok(object a, object b)`: Checks whether two objects can perform a sequence operation together.
  * `public function fetch(sequence source, sequence indexes)`: Retrieves an element nested arbitrarily deep into a sequence.
  * `public function store(sequence target, sequence indexes, object x)`: Stores something at a location nested arbitrarily deep into a sequence.
  * `public function valid_index(sequence st, object x)`: Checks whether an index exists on a sequence.
  * `public function rotate(sequence source, integer shift, integer start=1, integer stop=length(source))`: Rotates a slice of a sequence.
  * `public function columnize(sequence source, object cols = {}, object defval = 0)`: Converts a set of sub sequences into a set of "columns.".
  * `public function apply(sequence source, integer rid, object userdata = {})`: Applies a function to every element of a sequence returning a new sequence of the same size.
  * `public function mapping(object source_arg, sequence from_set, sequence to_set, integer one_level = 0)`: Changes each item from `source_arg` found in `from_set` into the corresponding item in `to_set`.
  * `public function reverse(object target, integer pFrom = 1, integer pTo = 0)`: Reverses the order of elements in a sequence.
  * `public function shuffle(object seq)`: Shuffles the elements of a sequence.
  * `public function series(object start, object increment, integer count = 2, integer op = '+')`: Returns a new sequence built as a series from a given object.
  * `public function repeat_pattern(object pattern, integer count)`: Returns a periodic sequence, given a pattern and a count.
  * `public function pad_head(object target, integer size, object ch=' ')`: Pads the beginning of a sequence with an object so as to meet a minimum length condition.
  * `public function pad_tail(object target, integer size, object ch=' ')`: Pads the end of a sequence with an object so as to meet a minimum length condition.
  * `public function add_item(object needle, sequence haystack, integer pOrder = 1)`: Adds an item to the sequence if its not already there. If it already exists in the list, the list is returned unchanged.
  * `public function remove_item(object needle, sequence haystack)`: Removes an item from the sequence.
  * `public function mid(sequence source, atom start, atom len)`: Returns a slice of a sequence, given by a starting point and a length.
  * `public function slice(sequence source, atom start = 1, atom stop = 0)`: Returns a portion of the supplied sequence.
  * `public function vslice(sequence source, atom colno, object error_control=0)`: Performs a vertical slice on a nested sequence.
  * `public function patch(sequence target, sequence source, integer start, object filler = ' ')`: Changes a sequence slice, possibly with padding.
  * `public function remove_all(object needle, sequence haystack)`: Removes all occurrences of some object from a sequence.
  * `public function retain_all(object needles, sequence haystack)`: Keeps all occurrences of a set of objects from a sequence and removes all others.
  * `public function filter(sequence source, object rid, object userdata = {}, object rangetype = "")`: Filters a sequence based on a user supplied comparator function.
  * `public function extract(sequence source, sequence indexes)`: Picks out from a sequence a set of elements according to the supplied set of indexes.
  * `public function project(sequence source, sequence coords)`: Creates a list of sequences based on selected elements from sequences in the source.
  * `public function split( sequence st, object delim=' ', integer no_empty = 0, integer limit=0)`: Splits a sequence on separator delimiters into a number of sub-sequences.
  * `public function split_any(sequence source, object delim=", \t|", integer limit=0, integer no_empty=0)`: Splits a sequence by any of the separators in the list of delimiters. If `limit` is `> 0` then limit the number of tokens that will be split to limit.
  * `public function join(sequence items, object delim=" ")`: Joins sequences together using a delimiter.
  * `public function breakup(sequence source, object size, integer style = BK_LEN)`: Breaks up a sequence into multiple sequences of a given length.
  * `public function flatten(sequence pSource, object pDelim={})`: Removes all nesting from a sequence, while retaining all its atoms.
  * `public function pivot(object data_p, object pivot_p = 0)`: Returns a sequence of three sub-sequences. The sub-sequences contain all the elements less than the supplied pivot value, equal to the pivot, and greater than the pivot.
  * `public function build_list( sequence source, object transformer, integer singleton = 1, object user_data = {})`: Implements "List Comprehension" or building a list based on the contents of another list.
  * `public function transform( sequence source_data, object transformer_rids)`: Transforms the input sequence by using one or more user-supplied transformers.
  * `public function transmute(sequence source_data, sequence current_items, sequence new_items, integer start=1, integer limit = length(source_data))`: Replaces all instances of any element from the `current_items` sequence that occur in the `source_data` sequence with the corresponding item from the `new_items` sequence.
  * `public function sim_index(sequence A, sequence B)`: Calculates the similarity between two sequences.
  * `public function remove_subseq( sequence source_list, object alt_value = SEQ_NOALT)`: Removes all sub-sequences from the supplied sequence, optionally replacing them with a supplied alternative value. One common use is to remove all strings from a mixed set of numbers and strings.
  * `public function remove_dups(sequence source_data, integer proc_option = RD_PRESORTED)`: Removes duplicate elements.
  * `public function combine(sequence source_data, integer proc_option = COMBINE_SORTED)`: Combines all the sub-sequences into a single, optionally sorted, list.
  * `public function minsize(object source_data, integer min_size = floor(length(source_data) * 1.5), object new_data = 0)`: Ensures that the supplied sequence is at least the supplied minimum length.

#### `std/map.e` (Namespace: `map`)

* **Purpose:** High-performance, thread-safe key-value hash maps backed directly by the Java VM `CollectionsModule` (`LinkedHashMap`) with O(1) lookup, deterministic insertion order, iterators, and persistence.
* **Public Functions & Procedures (26):**
  * `public function calc_hash(object key_p, integer max_hash_p)`: Calculates a Hashing value from the supplied data.
  * `public function threshold(integer new_value_p = 0)`: Deprecated.
  * `public function type_of(map the_map_p)`: Deprecated.
  * `public procedure rehash( map the_map_p, integer requested_size_p = 0 )`: Changes the width (that is the number of buckets) of a map.
  * `public function new( integer initial_size_p = DEFAULT_SIZE )`: Creates a new map data structure.
  * `public function new_extra(object the_map_p, integer initial_size_p = 8)`: Returns either the supplied map or a new map.
  * `public function compare(map map_1_p, map map_2_p, integer scope_p = 'd')`: Compares two maps to test equality.
  * `public function has( map the_map_p, object key )`: Checks whether map has a given key.
  * `public function get( map the_map_p, object key, object default = 0 )`: Retrieves the value associated to a key in a map.
  * `public function nested_get( map the_map_p, sequence the_keys_p, object default_value_p = 0)`: Returns the value given a nested key.
  * `public procedure put( map the_map_p, object key, object val, object op = PUT, object deprecated = 0 )`: Adds or updates an entry on a map.
  * `public procedure nested_put( map the_map_p, sequence the_keys_p, object the_value_p, integer operation_p = PUT, object deprecated_trigger_p = 0)`: Adds or updates an entry on a map.
  * `public procedure remove( map the_map_p, object key )`: Removes an entry with given key from a map.
  * `public procedure clear( map the_map_p )`: Removes all entries in a map.
  * `public function size( map the_map_p )`: Returns the number of entries in a map.
  * `public function statistics(map the_map_p)`: Retrieves characteristics of a map.
  * `public function keys( map the_map_p, integer sorted_result = 0 )`: Returns all keys in a map.
  * `public function values( map the_map, object keys=0, object default_values=0 )`: Returns values, without their keys, from a map.
  * `public function pairs( map the_map, integer sorted_result = 0 )`: Returns all key:value pairs in a map.
  * `public procedure optimize(map the_map_p, integer deprecated_max_p = 0, atom deprecated_grow_p = 0)`: Rehashes a map to increase performance. This procedure is deprecated in favor of `rehash`.
  * `public function load_map(object input_file_name)`: Loads a map from a file.
  * `public function save_map(map the_map_, object file_name_p, integer type_ = SM_TEXT)`: Saves a map to a file.
  * `public function copy(map source_map, object dest_map=0, integer put_operation = PUT)`: Duplicates a map.
  * `public function new_from_kvpairs(sequence kv_pairs)`: Converts a set of key:value pairs to a map.
  * `public function new_from_string(sequence kv_string)`: Converts a set of key:value pairs contained in a string to a map.
  * `public function for_each(map source_map, integer user_rid, object user_data = 0, integer in_sorted_order = 0, integer signal_boundary = 0)`: Calls a user-defined routine for each of the items in a map.

#### `std/stack.e` (Namespace: `stack`)

* **Purpose:** Thread-safe LIFO and FIFO stack/queue data structures backed directly by the Java VM `CollectionsModule` (O(1) circular deque with random access).
* **Public Functions & Procedures (14):**
  * `public function new(integer typ = FILO)`: Creates a new stack.
  * `public function is_empty(stack sk)`: Determines whether a stack is empty.
  * `public function size(stack sk)`: Returns how many elements a stack has.
  * `public function at(stack sk, integer idx = 1)`: Fetches a value from the stack without removing it from the stack.
  * `public procedure push(stack sk, object value)`: Adds something to a stack.
  * `public function top(stack sk)`: Retrieve the top element on a stack.
  * `public function last(stack sk)`: Retrieves the end element on a stack.
  * `public function pop(stack sk, integer idx = 1)`: Removes an object from a stack.
  * `public function peek_top(stack sk, integer idx = 1)`: Gets an object, relative to the top, from a stack.
  * `public function peek_end(stack sk, integer idx = 1)`: Gets an object, relative to the end, from a stack.
  * `public procedure swap(stack sk)`: Swaps the top two elements of a stack.
  * `public procedure dup(stack sk)`: Repeats the top element of a stack.
  * `public procedure set(stack sk, object val, integer idx = 1)`: Updates a value on the stack.
  * `public procedure clear(stack sk)`: Wipes out a stack.

#### `std/sort.e` (Namespace: `stdsort`)

* **Purpose:** Highly optimized sorting algorithms (merge sort, insertion sort) supporting ascending/descending order and custom comparison callback functions.
* **Public Functions & Procedures (5):**
  * `public function sort(sequence x, integer order = ASCENDING)`: Sorts the elements of a sequence into ascending order.
  * `public function custom_sort(integer custom_compare, sequence x, object data = {}, integer order = NORMAL_ORDER)`: Sorts the elements of a sequence according to a user-defined order.
  * `public function sort_columns(sequence x, sequence column_list)`: Sorts the rows in a sequence according to a user-defined column order.
  * `public function merge(sequence a, sequence b, integer compfunc = -1, object userdata = "")`: Merges two pre-sorted sequences into a single sequence.
  * `public function insertion_sort(sequence s, object e = "", integer compfunc = -1, object userdata = "")`: Sorts a sequence and optionally another object together.

#### `std/search.e` (Namespace: `search`)

* **Purpose:** Comprehensive sequence and string searching routines including find_all, match_all, prefix/suffix tests (begins, ends), binary search, and element replacement.
* **Public Functions & Procedures (18):**
  * `public function find_any(object needles, sequence haystack, integer start=1)`: Finds any element from a list inside a sequence. Returns the location of the first hit.
  * `public function match_any(sequence needles, sequence haystack, integer start=1)`: Determines if any element from `needles` is in `haystack`.
  * `public function find_each(sequence needles, sequence haystack, integer start=1)`: Finds all instances of any element from the needle sequence that occur in the haystack sequence. Returns a list of indexes.
  * `public function find_all(object needle, sequence haystack, integer start=1)`: Finds all occurrences of an object inside a sequence, starting at some specified point.
  * `public function find_all_but( object needle, sequence haystack, integer start = 1 )`: Finds all non-occurrences of an object inside a sequence, starting at some specified point.
  * `public function find_nested(object needle, sequence haystack, integer flags=0, integer rtn_id=types:NO_ROUTINE_ID)`: Finds any object (among a list) in a sequence of arbitrary shape at arbitrary nesting.
  * `public function rfind(object needle, sequence haystack, integer start=length(haystack))`: Finds a needle in a haystack in reverse order.
  * `public function find_replace(object needle, sequence haystack, object replacement, integer max=0)`: Finds a `needle` in the `haystack`, and replaces all or upto `max` occurrences with `replacement`.
  * `public function match_replace(object needle, sequence haystack, object replacement, integer max=0)`: Finds a "needle" in a "haystack", and replace any, or only the first few, occurrences with a replacement.
  * `public function binary_search(object needle, sequence haystack, integer start_point = 1, integer end_point = 0)`: Finds a "needle" in an ordered "haystack". Start and end point can be given for the search.
  * `public function match_all(sequence needle, sequence haystack, integer start=1)`: Matches all items of haystack in needle.
  * `public function rmatch(sequence needle, sequence haystack, integer start=length(haystack))`: Tries to match a needle against some slice of a haystack in reverse order.
  * `public function begins(object sub_text, sequence full_text)`: Tests whether a sequence is the head of another one.
  * `public function ends(object sub_text, sequence full_text)`: Tests whether a sequence ends another one.
  * `public function is_in_range(object item, sequence range_limits, sequence boundries = "[]")`: Tests to see if the `item` is in a range of values supplied by `range_limits`.
  * `public function is_in_list(object item, sequence list)`: Tests to see if the `item` is in a list of values supplied by `list`.
  * `public function lookup(object find_item, sequence source_list, sequence target_list, object def_value = 0)`: Returns the corresponding element from the target list if the supplied item is in the source list.
  * `public function vlookup(object find_item, sequence grid_data, integer source_col, integer target_col, object def_value = 0)`: Returns the corresponding element from the target column if the supplied item is in a source grid column.

#### `std/serialize.e` (Namespace: `serialize`)

* **Purpose:** Binary serialization and deserialization of arbitrary, deeply nested Euphoria objects for persistent storage or socket transmission.
* **Public Functions & Procedures (4):**
  * `public function deserialize(object sdata, integer pos = 1)`: Converts a serialized object in to a standard Euphoria object.
  * `public function serialize(object x)`: Converts a standard Euphoria object in to a serialized version of it.
  * `public function dump(sequence data, sequence filename)`: Saves a Euphoria object to disk in a binary format.
  * `public function load(sequence filename)`: Restores a Euphoria object that has been saved to disk by `dump`.

#### `std/hash.e` (Namespace: `stdhash`)

* **Purpose:** Definition of hashing algorithm types and enumeration constants utilized by the native built-in `hash(source, algo)` engine.
* **Notes & Key Constants:** Defines hash algorithms `HSIEH30`, `HSIEH32`, `ADLER32`, `FLETCHER32`, `MD5`, and `SHA256`. Executed via the built-in function `hash(object source, atom algo)`.

#### `std/types.e` (Namespace: `types`)

* **Purpose:** Extended data type validators, character set classifications (ASCII, alphabetic, punctuation, whitespace), and boolean definitions.
* **Public Functions & Procedures (4):**
  * `public function char_test(object test_data, sequence char_set)`: Determines whether one or more characters are in a given character set.
  * `public procedure set_default_charsets()`: Sets all the defined character sets to their default definitions. Example 1: <eucode> set_default_charsets() </eucode>.
  * `public function get_charsets()`: Gets the definition for each of the defined character sets.
  * `public procedure set_charsets(sequence charset_list)`: Sets the definition for one or more defined character sets.

#### `std/flags.e` (Namespace: `flags`)

* **Purpose:** Bitwise flag manipulation, bitmask analysis, and human-readable string representation of option bit flags.
* **Public Functions & Procedures (2):**
  * `public function which_bit( object theValue )`: Tests if the supplied value has only a single bit on in its representation.
  * `public function flags_to_string(object flag_bits, sequence flag_names, integer expand_flags = 0 )`: Returns a list of strings that represent the human-readable identities of the supplied flag or flags.

#### `std/primes.e` (Namespace: `primes`)

* **Purpose:** Prime number generation using the Sieve of Eratosthenes, primality testing, and next-prime calculation.
* **Public Functions & Procedures (3):**
  * `public function calc_primes(integer approx_limit, atom time_limit_p = 10)`: Returns all the prime numbers below a threshold, with a cap on computation time.
  * `public function next_prime(integer n, object fail_signal_p = -1, atom time_out_p = 1)`: Returns the next prime number on or after the supplied number.
  * `public function prime_list(integer top_prime_p = 0)`: Returns a list of prime numbers.

---

### 2.8.2 I/O, File System, Console & Operating System

#### `std/io.e` (Namespace: `io`)

* **Purpose:** Comprehensive file and stream I/O: full-file read/write (`read_file`, `write_file`), line-based reading, buffered binary integer I/O, and file locking.
* **Public Functions & Procedures (19):**
  * `public function get_bytes(integer fn, integer n)`: Reads the next bytes from a file.
  * `public function get_integer32(integer fh)`: Reads the next four bytes from a file and returns them as a single integer.
  * `public function get_integer16(integer fh)`: Reads the next two bytes from a file and returns them as a single integer.
  * `public procedure put_integer32(integer fh, atom val)`: Writes the supplied integer as four bytes to a file.
  * `public procedure put_integer16(integer fh, atom val)`: Writes the supplied integer as two bytes to a file.
  * `public function get_dstring(integer fh, integer delim = 0)`: Read a delimited byte string from an opened file.
  * `public function seek(file_number fn, file_position pos)`: Seek (move) to any byte position in a file.
  * `public function where(file_number fn)`: Retrieves the current file position for an opened file or device.
  * `public procedure flush(file_number fn)`: Forces writing any buffered data to an open file or device.
  * `public function lock_file(file_number fn, lock_type t, byte_range r={})`: Locks a file so access is restricted.
  * `public procedure unlock_file(file_number fn, byte_range r={})`: Unlock (a portion of) an open file.
  * `public function read_lines(object file)`: Reads the contents of a file as a sequence of lines.
  * `public function process_lines(object file, integer proc, object user_data = 0)`: Processes the contents of a file, one line at a time.
  * `public function write_lines(object file, sequence lines)`: Write a sequence of lines to a file.
  * `public function append_lines(sequence file, sequence lines)`: Appends a sequence of lines to a file.
  * `public function read_file(object file, integer as_text = BINARY_MODE)`: Reads the contents of a file as a single sequence of bytes.
  * `public function write_file(object file, sequence data, integer as_text = BINARY_MODE)`: Write a sequence of bytes to a file.
  * `public procedure writef(object fm, object data={}, object fn = 1, object data_not_string = 0)`: Writes formatted text to a file.
  * `public procedure writefln(object fm, object data={}, object fn = 1, object data_not_string = 0)`: Writes formatted text to a file, ensuring that a new line is also output.

#### `std/filesys.e` (Namespace: `filesys`)

* **Purpose:** Cross-platform file system operations: directory listings (`dir`), directory traversal (`walk_dir`), copy, move, rename, delete, and path parsing.
* **Public Functions & Procedures (37):**
  * `public function dir(sequence name)`: Returns directory information for the specified file or directory.
  * `public function current_dir()`: Return the name of the current working directory.
  * `public function chdir(sequence newdir)`: Sets a new value for the current directory.
  * `public function walk_dir(sequence path_name, object your_function, integer scan_subdirs = types:FALSE, object dir_source = types:NO_ROUTINE_ID)`: Generalized Directory Walker.
  * `public function create_directory(sequence name, integer mode=448, integer mkparent = 1)`: Creates a new directory.
  * `public function create_file(sequence name)`: Create a new file.
  * `public function delete_file(sequence name)`: Deletes a file.
  * `public function curdir(integer drive_id = 0)`: Returns the current directory, with a trailing SLASH.
  * `public function init_curdir()`: Returns the original current directory.
  * `public function clear_directory(sequence path, integer recurse = 1)`: Clears (deletes) a directory of all files, but retaining sub-directories.
  * `public function remove_directory(sequence dir_name, integer force=0)`: Removes a directory.
  * `public function pathinfo(sequence path, integer std_slash = 0)`: Parses a fully qualified pathname.
  * `public function dirname(sequence path, integer pcd = 0)`: Returns the directory name of a fully qualified filename.
  * `public function pathname(sequence path)`: Returns the directory name of a fully qualified filename.
  * `public function filename(sequence path)`: Returns the file name portion of a fully qualified filename.
  * `public function filebase(sequence path)`: Returns the base filename of path.
  * `public function fileext(sequence path)`: Returns the file extension of a fully qualified filename.
  * `public function driveid(sequence path)`: Returns the drive letter of the path on *Windows* platforms.
  * `public function defaultext( sequence path, sequence defext)`: Returns the supplied filepath with the supplied extension, if the filepath does not have an extension already.
  * `public function absolute_path(sequence filename)`: Determines if the supplied string is an absolute path or a relative path.
  * `public function canonical_path(sequence path_in, integer directory_given = 0, case_flagset_type case_flags = AS_IS)`: Returns the full path and file name of the supplied file name.
  * `public function abbreviate_path(sequence orig_path, sequence base_paths = {})`: Returns a path string to the supplied file which is shorter than the given path string.
  * `public function split_path(sequence fname)`: Split a filename into path segments.
  * `public function join_path(sequence path_elements)`: Join multiple path segments into a single path/filename.
  * `public function file_type(sequence filename)`: Gets the type of a file.
  * `public function file_exists(object name)`: Checks to see if a file exists.
  * `public function file_timestamp(sequence fname)`: Gets the timestamp of the file.
  * `public function copy_file(sequence src, sequence dest, integer overwrite = 0)`: Copies a file.
  * `public function move_file(sequence src, sequence dest, integer overwrite = 0)`: Moves a file to a new location or directory.
  * `public function rename_file(sequence old_name, sequence new_name, integer overwrite = 0)`: Renames a file or directory on the file system.
  * `public function file_length(sequence filename)`: Returns the size of a file.
  * `public function locate_file(sequence filename, sequence search_list = {}, sequence subdir = {})`: Locates a file by looking in a set of directories for it.
  * `public function disk_size(object disk_path)`: Returns some information about a disk drive.
  * `public function disk_metrics(object disk_path)`: Returns disk space metrics (total size, available space) for path.
  * `public function dir_size(sequence dir_path, integer count_all = 0)`: Returns the amount of space used by a directory.
  * `public function temp_file(sequence temp_location = "", sequence temp_prefix = "", sequence temp_extn = "_T_", integer reserve_temp = 0)`: Returns a file name that can be used as a temporary file.
  * `public function checksum(sequence filename, integer size = 4, integer usename = 0, integer return_text = 0)`: Returns a checksum value for the specified file.

#### `std/os.e` (Namespace: `os`)

* **Purpose:** Operating system interaction: environment variables (`setenv`, `getenv`), process ID query (`get_pid`), OS platform detection, and system execution.
* **Public Functions & Procedures (7):**
  * `public function instance()`: Returns `hInstance` on *Windows* and Process ID (pid) on *Unix*.
  * `public function get_pid()`: Returns the ID of the current Process (pid).
  * `public function uname()`: Retrieves the name of the host OS.
  * `public function is_win_nt()`: Reports whether the host system is a newer Windows version (NT/2K/XP/Vista).
  * `public function setenv(sequence name, sequence val, integer overwrite=1)`: Sets an environment variable.
  * `public function unsetenv(sequence env)`: Unsets an environment variable.
  * `public procedure sleep(atom t)`: Suspend thread execution for `t` seconds.

#### `std/cmdline.e` (Namespace: `cmdline`)

* **Purpose:** Declarative command-line argument and option parsing with automatic validation, default values, and help screen generation (`show_help`).
* **Public Functions & Procedures (4):**
  * `public procedure show_help(sequence opts, object add_help_rid=-1, sequence cmds = command_line(), object parse_options = {})`: Shows the help message for the given opts.
  * `public function cmd_parse(sequence opts, object parse_options = {}, sequence cmds = command_line())`: Parses command line options and optionally calls procedures based on these options.
  * `public function build_commandline(sequence cmds)`: Returns a text string based on the set of supplied strings.
  * `public function parse_commandline(sequence cmdline)`: Parses a command line string breaking it into a sequence of command line options.

#### `std/console.e` (Namespace: `console`)

* **Purpose:** Terminal and console control: screen dimensions, ANSI/console colors, cursor positioning, non-blocking key presses, and screen text buffering.
* **Public Functions & Procedures (20):**
  * `public function has_console()`: Determines if the process has a console (terminal) window.
  * `public function key_codes(object codes = 0)`: Gets and sets the keyboard codes used internally by Euphoria.
  * `public function set_keycodes( object kcfile )`: Changes the default codes returned by the keyboard.
  * `public procedure allow_break( types:boolean b)`: Sets the behavior of Control+C and Control+Break keys.
  * `public function check_break()`: Returns the number of Control+C and Control+Break key presses.
  * `public function wait_key()`: Waits for user to press a key, unless any is pending, and returns key code.
  * `public procedure any_key(sequence prompt="Press Any Key to continue...", integer con = 1)`: Displays a prompt to the user and waits for any key.
  * `public procedure maybe_any_key(sequence prompt="Press Any Key to continue...", integer con = 1)`: Displays a prompt to the user and waits for any key. *Only* if the user is running under a GUI environment.
  * `public function prompt_number(sequence prompt, sequence range={})`: Displays a prompts then waits for the user to enter a number, which is returned.
  * `public function prompt_string(sequence prompt)`: Prompts the user to enter a string of text.
  * `public function get_screen_char(positive_atom line, positive_atom column, integer fgbg = 0)`: Gets the value and attribute of the character at a given screen location.
  * `public procedure put_screen_char(positive_atom line, positive_atom column, sequence char_attr)`: Stores and displays a sequence of characters with attributes at a given location.
  * `public function attr_to_colors(integer attr_code)`: Converts an attribute code to its foreground and background color components.
  * `public function colors_to_attr(object fgbg, integer bg = 0)`: Converts a foreground and background color set to its attribute code format.
  * `public procedure display_text_image(text_point xy, sequence text)`: Displays a text image in any text mode.
  * `public function save_text_image(text_point top_left, text_point bottom_right)`: Copies a rectangular block of text out of screen memory.
  * `public function text_rows(positive_int rows)`: Sets the number of lines on a text-mode screen.
  * `public procedure cursor(integer style)`: Selects a style of cursor.
  * `public procedure free_console()`: Frees (deletes) any console window associated with your program.
  * `public procedure display( object data_in, object args = 1, integer finalnl = -918_273_645)`: Displays the supplied data on the console screen at the current cursor position.

#### `std/pipeio.e` (Namespace: `pipeio`)

* **Purpose:** Subprocess piping and stream redirection (STDIN, STDOUT, STDERR) powered by Java 25 Virtual Threads without POSIX `fork()`.
* **Public Functions & Procedures (7):**
  * `public function create()`: Creates pipes for inter-process communication. Provided for backwards compatibility with legacy OpenEuphoria syntax: `object p = exec(cmd, create())`.
  * `public function exec(sequence cmd, sequence pipe = {})`: Executes command with inter-process communication pipes.
  * `public function read(atom fd, integer bytes)`: Reads up to `bytes` from pipe handle `fd`.
  * `public function write(atom fd, sequence str)`: Writes `str` to pipe handle `fd`.
  * `public function close(atom fd)`: Closes handle `fd`.
  * `public procedure kill(process p, atom signal = 15)`: Closes pipes and terminates process `p`.
  * `public function error_no()`: Gets error no from last call to a pipe function.

#### `std/get.e` (Namespace: `stdget`)

* **Purpose:** Parsing of Euphoria literal representations, numbers, and structured expressions from strings or open file streams (`value`, `get`).
* **Public Functions & Procedures (3):**
  * `public function get(integer file, integer offset=0, integer answer=GET_SHORT_ANSWER)`: Reads from an open file a human-readable string of characters representing a Euphoria object. Converts the string into the numeric value of that object.
  * `public function value(sequence st, integer start_point=1, integer answer=GET_SHORT_ANSWER)`: Reads, from a string, a human-readable string of characters representing a Euphoria object. Converts the string into the numeric value of that object.
  * `public function defaulted_value(object st, object def, integer start_point=1)`: Calls the `value` function and returns the resulting value on success or the default default on failure.

#### `std/pretty.e` (Namespace: `pretty`)

* **Purpose:** Structured, indented, human-readable pretty-printing and formatting of arbitrary complex nested sequences.
* **Public Functions & Procedures (2):**
  * `public procedure pretty_print(integer fn, object x, sequence options = PRETTY_DEFAULT )`: Prints an object to a file or device using braces `{ , , , }`, indentation, and multiple lines to show the structure.
  * `public function pretty_sprint(object x, sequence options = PRETTY_DEFAULT )`: Formats an object using braces { , , , }, indentation, and multiple lines to show the structure.

---

### 2.8.3 Text Processing, Unicode & Regex

#### `std/text.e` (Namespace: `text`)

* **Purpose:** Extended string and text manipulation: whitespace trimming (`trim`), padding (`pad_head`, `pad_tail`), casing, and template formatting.
* **Public Functions & Procedures (15):**
  * `public function sprint(object x)`: Returns the representation of any Euphoria object as a string of characters.
  * `public function trim_head(sequence source, object what=" \t\r\n", integer ret_index = 0)`: Trims all items in the supplied set from the leftmost (start or head) of a sequence.
  * `public function trim_tail(sequence source, object what=" \t\r\n", integer ret_index = 0)`: Trims all items in the supplied set from the rightmost (end or tail) of a sequence.
  * `public function trim(sequence source, object what=" \t\r\n", integer ret_index = 0)`: Trims all items in the supplied set from both the left end (head/start) and right end (tail/end) of a sequence.
  * `public procedure set_encoding_properties(sequence en = "", sequence lc = "", sequence uc = "")`: Sets the table of lowercase and uppercase characters that is used by `lower` and `upper`.
  * `public function get_encoding_properties( )`: Gets the table of lowercase and uppercase characters that is used by `lower` and `upper`.
  * `public function lower(object x)`: Converts all characters of a string or character to lower case.
  * `public function upper(object x)`: Converts an atom or sequence to upper case.
  * `public function proper(sequence x)`: Converts a text sequence to capitalized words.
  * `public function keyvalues(sequence source, object pair_delim = ";,", object kv_delim = ":=", object quotes = "\"'`", object whitespace = " \t\n\r", integer haskeys = 1)`: Converts a string containing Key/Value pairs into a set of sequences, one per K/V pair.
  * `public function escape(sequence s, sequence what="\"")`: Escapes special characters in a string.
  * `public function quote( sequence text_in, object quote_pair = {"\"", "\""}, integer esc = -1, t_text sp = "" )`: Returns a quoted version of the first argument.
  * `public function dequote(sequence text_in, object quote_pairs = {{"\"", "\""}}, integer esc = -1)`: Removes 'quotation' text from the argument.
  * `public function format(sequence format_pattern, object arg_list = {})`: Formats string using pattern templates (alias for formatting output).
  * `public function wrap(sequence content, integer width = 78, sequence wrap_with = "\n", sequence wrap_at = " \t")`: Wraps text to a column width.

#### `std/utf8.e` (Namespace: `utf8`)

* **Purpose:** Native Java 25 UTF-8 Unicode engine: codepoint validation, Unicode string length, codepoint slicing, and encoding conversions.
* **Public Functions & Procedures (16):**
  * `public function valid(sequence s)`: Return `1` if `s` is a valid UTF-8 byte sequence, `0` otherwise.
  * `public function len(sequence s)`: Return the number of Unicode characters (codepoints) in UTF-8 string `s`.
  * `public function char_at(sequence s, integer idx)`: Return the `idx`-th Unicode character (1-based) as a UTF-8 string (e.g. `"ö"`).
  * `public function slice(sequence s, integer start_cp, integer end_cp)`: Extract a UTF-8 substring from character position `start_cp` to `end_cp` (1-based, inclusive). Never splits multi-byte UTF-8 characters.
  * `public function to_codepoints(sequence s)`: Decode a UTF-8 byte string into a sequence of Unicode codepoint integers (UTF-32), e.g. `"Größe"` -> `{71, 114, 246, 223, 101}`.
  * `public function from_codepoints(object cp_seq)`: Encode a sequence of Unicode codepoint integers (or a single codepoint atom) into a UTF-8 string.
  * `public function upper(sequence s)`: Convert a UTF-8 string to uppercase (supporting Unicode characters like `ä -> Ä`, `ö -> Ö`, `ü -> Ü`).
  * `public function lower(sequence s)`: Convert a UTF-8 string to lowercase (supporting Unicode characters like `Ä -> ä`, `Ö -> ö`, `Ü -> ü`).
  * `public function find(sequence needle, sequence haystack, integer start_cp = 1)`: Find the 1-based Unicode character (codepoint) position of `needle` inside `haystack`, starting at character `start_cp` (default `1`). Returns `0` if not found.
  * `public function byte_length(sequence s)`: Return the number of UTF-8 bytes in `s` (alias for `length(s)`).
  * `public function strip_bom(sequence s)`: Remove a leading UTF-8 BOM (`{239, 187, 191}`) from `s` if present.
  * `public function getc_utf8(integer fn)`: Read a single complete UTF-8 character (1 to 4 bytes) from open file handle `fn`. Returns the UTF-8 character as a string (e.g. `"€"` or `"ä"`), or `-1` at EOF.
  * `public function getc_codepoint(integer fn)`: Read a single complete Unicode codepoint integer (e.g. `8364` for `'€'`) from open file handle `fn`, or `-1` at EOF.
  * `public function read_file(sequence path, integer remove_bom = 1)`: Read an entire UTF-8 file into a string. Automatically removes a leading UTF-8 BOM when `remove_bom = 1` (the default). Returns `-1` if the file cannot be opened.
  * `public function read_lines(sequence path, integer remove_bom = 1)`: Read all lines from a UTF-8 file as a sequence of UTF-8 strings (without trailing ` r` or ` n`). Automatically removes a leading UTF-8 BOM on the first line when `remove_bom = 1` (default). Returns `-1` if the file cannot be opened.
  * `public function write_file(sequence path, sequence content, integer add_bom = 0)`: Write a UTF-8 string `content` to `path`. Optionally prepends a UTF-8 BOM when `add_bom = 1`. Returns `1` on success, `0` on failure.

#### `std/regex.e` (Namespace: `regex`)

* **Purpose:** Regular expression engine (Perl and Java compatible): pattern compilation, matching, search, replace, and substring tokenization.
* **Public Functions & Procedures (17):**
  * `public function option_spec_to_string(option_spec o)`: Converts an option spec to a string. This can be useful for debugging what options were passed in. Without it you have to convert a number to hex and lookup the constants in the source code.
  * `public function error_to_string(integer i)`: Converts an regex error to a string. This can be useful for debugging and even something rough to give to the user incase of a regex failure. It is preferable to a number.
  * `public function new(string pattern, option_spec options=DEFAULT)`: Returns an allocated regular expression.
  * `public function error_message(object re)`: Returns a text based error message.
  * `public function escape(string s)`: Escapes special regular expression characters that may be entered into a search string from user input.
  * `public function get_ovector_size(regex ex, integer maxsize=0)`: Returns the number of capturing subpatterns (the ovector size) for a regex.
  * `public function find(regex re, string haystack, integer from=1, option_spec options=DEFAULT, integer size = get_ovector_size(re, 30))`: Returns the first match of `re` in `haystack`. You can optionally start at the position `from`.
  * `public function find_all(regex re, string haystack, integer from=1, option_spec options=DEFAULT, integer size = get_ovector_size(re, 30))`: Returns all matches of `re` in `haystack` optionally starting at the sequence position `from`.
  * `public function has_match(regex re, string haystack, integer from=1, option_spec options=DEFAULT)`: Determines if `re` matches any portion of `haystack`.
  * `public function is_match(regex re, string haystack, integer from=1, option_spec options=DEFAULT)`: Determines if the entire `haystack` matches `re`.
  * `public function matches(regex re, string haystack, integer from=1, option_spec options=DEFAULT)`: Gets the matched text only.
  * `public function all_matches(regex re, string haystack, integer from=1, option_spec options=DEFAULT)`: Gets the text of all matches.
  * `public function split(regex re, string text, integer from=1, option_spec options=DEFAULT)`: Splits a string based on a regex as a delimiter.
  * `public function split_limit(regex re, string text, integer limit=0, integer from=1, option_spec options=DEFAULT)`: Splits string by regex pattern up to a maximum number of parts.
  * `public function find_replace(regex ex, string text, sequence replacement, integer from=1, option_spec options=DEFAULT)`: Replaces all matches of a regex with the replacement text.
  * `public function find_replace_limit(regex ex, string text, sequence replacement, integer limit, integer from=1, option_spec options=DEFAULT)`: Replaces up to `limit` matches of `ex` in `text` except when `limit` is 0. When `limit` is 0, this routine replaces all of the matches.
  * `public function find_replace_callback(regex ex, string text, integer rid, integer limit=0, integer from=1, option_spec options=DEFAULT)`: Finds and then replaces text that is processed by a call back function.

#### `std/wildcard.e` (Namespace: `wildcard`)

* **Purpose:** Simple wildcard pattern matching (`*` and `?`) for filenames, paths, and search filters.
* **Public Functions & Procedures (1):**
  * `public function is_match(sequence pattern, sequence string)`: Determines whether a string matches a pattern. The pattern may contain `*` and `?` wildcards.

#### `std/base64.e` (Namespace: `base64`)

* **Purpose:** RFC 4648 compliant Base64 encoding and decoding for binary data, text strings, and attachments with optional line wrapping.
* **Public Functions & Procedures (2):**
  * `public function encode(sequence in, integer wrap_column = 0)`: Encodes to base64.
  * `public function decode(sequence in)`: Decodes from base64.

#### `std/convert.e` (Namespace: `convert`)

* **Purpose:** Low-level data conversion: integers to bytes/bits, IEEE 754 float representation (32/64/80 bit), hexadecimal strings, and numeric formats.
* **Public Functions & Procedures (15):**
  * `public function int_to_bytes(atom x, integer size = 4 )`: Converts an atom that represents an integer to a sequence of 4 bytes.
  * `public function bytes_to_int(sequence s)`: Converts a sequence of at most 4 bytes into an atom.
  * `public function int_to_bits(atom x, integer nbits = 32)`: Extracts the lower bits from an integer.
  * `public function bits_to_int(sequence bits)`: Converts a sequence of bits to an atom that has no fractional part.
  * `public function atom_to_float64(atom a)`: Converts an atom to a sequence of 8 bytes in IEEE 64-bit format.
  * `public function atom_to_float80(atom a)`: **.
  * `public function float80_to_atom( sequence bytes )`: **.
  * `public function atom_to_float32(atom a)`: Converts an atom to a sequence of 4 bytes in IEEE 32-bit format.
  * `public function float64_to_atom(sequence_8 ieee64)`: Converts a sequence of 8 bytes in IEEE 64-bit format to an atom.
  * `public function float32_to_atom(sequence_4 ieee32)`: Converts a sequence of 4 bytes in IEEE 32-bit format to an atom.
  * `public function hex_text(sequence text)`: Converts a text representation of a hexadecimal number to an atom.
  * `public function set_decimal_mark(integer new_mark)`: Gets, and possibly sets, the decimal mark that `to_number` uses.
  * `public function to_number( sequence text_in, integer return_bad_pos = 0)`: Converts the text into a number.
  * `public function to_integer(object data_in, integer def_value = 0)`: Converts an object into a integer.
  * `public function to_string(object data_in, integer string_quote = 0, integer embed_string_quote = '"')`: Converts an object into a text string.

#### `std/scinot.e` (Namespace: `scinot`)

* **Purpose:** Scientific exponential notation: parsing and converting exponential strings (`1.23e-04`) into exact atoms and formatted representations.
* **Public Functions & Procedures (4):**
  * `public function bits_to_bytes( sequence bits )`: Takes a sequence of bits (all elements either 0 or 1) and converts it into a sequence of bytes.
  * `public function bytes_to_bits( sequence bytes )`: Converts a sequence of bytes (all elements integers between 0 and 255) and converts it into a sequence of bits.
  * `public function scientific_to_float( sequence s, floating_point fp = NATIVE )`: Takes a string reprepresentation of a number in scientific notation and the requested precision (DOUBLE or EXTENDED) and returns a sequence of bytes in the raw format of an IEEE 754 double or extended precision floating point number. This value can be passed to the euphoria library function, ``float64_to_atom`` or ``float80_to_atom``, respectively.
  * `public function scientific_to_atom( sequence s, floating_point fp = NATIVE )`: Takes a string reprepresentation of a number in scientific notation and returns an atom.

---

### 2.8.4 Mathematics, Statistics & Random Numbers

#### `std/math.e` (Namespace: `math`)

* **Purpose:** Comprehensive mathematical routines: trigonometry, hyperbolic functions, logarithms, roots, rounding, modulo, GCD, and LCM.
* **Public Functions & Procedures (38):**
  * `public function abs(object a)`: Returns the absolute value of numbers.
  * `public function sign(object a)`: Returns -1, 0 or 1 for each element according to it being negative, zero or positive.
  * `public function larger_of(object objA, object objB)`: Returns the larger of two objects.
  * `public function smaller_of(object objA, object objB)`: Returns the smaller of two objects.
  * `public function max(object a)`: Computes the maximum value among all the argument's elements.
  * `public function min(object a)`: Computes the minimum value among all the argument's elements.
  * `public function ensure_in_range(object item, sequence range_limits)`: Ensures that the `item` is in a range of values supplied by inclusive `range_limits`.
  * `public function ensure_in_list(object item, sequence list, integer default=1)`: Ensures that the `item` is in a list of values supplied by `list`.
  * `public function mod(object x, object y)`: Computes the remainder of the division of two objects using floored division.
  * `public function trunc(object x)`: Returns the integer portion of a number.
  * `public function frac(object x)`: Returns the fractional portion of a number.
  * `public function intdiv(object a, object b)`: Returns an integral division of two objects.
  * `public function ceil(object a)`: Computes the next integer equal or greater than the argument.
  * `public function round(object a, object precision=1)`: Returns the argument's elements rounded to some precision.
  * `public function arccos(trig_range x)`: Returns an angle given its cosine.
  * `public function arcsin(trig_range x)`: Returns an angle given its sine.
  * `public function atan2(atom y, atom x)`: Calculate the arctangent of a ratio.
  * `public function rad2deg (object x)`: Converts an angle measured in radians to an angle measured in degrees.
  * `public function deg2rad (object x)`: Converts an angle measured in degrees to an angle measured in radians.
  * `public function log10(object x1)`: Returns the base 10 logarithm of a number.
  * `public function exp(atom x)`: Computes some power of E.
  * `public function fib(integer i)`: Computes the nth Fibonacci Number.
  * `public function cosh(object a)`: Computes the hyperbolic cosine of an object.
  * `public function sinh(object a)`: Computes the hyperbolic sine of an object.
  * `public function tanh(object a)`: Computes the hyperbolic tangent of an object.
  * `public function arcsinh(object a)`: Computes the reverse hyperbolic sine of an object.
  * `public function arccosh(not_below_1 a)`: Computes the reverse hyperbolic cosine of an object.
  * `public function arctanh(abs_below_1 a)`: Computes the reverse hyperbolic tangent of an object.
  * `public function sum(object a)`: Computes the sum of all atoms in the argument, no matter how deeply nested.
  * `public function product(object a)`: Computes the product of all the atom in the argument, no matter how deeply nested.
  * `public function or_all (object a)`: Or's together all atoms in the argument, no matter how deeply nested.
  * `public function shift_bits(object source_number, integer shift_distance)`: Moves the bits in the input value by the specified distance.
  * `public function rotate_bits(object source_number, integer shift_distance)`: Rotates the bits in the input value by the specified distance.
  * `public function gcd(atom p, atom q)`: Returns the greater common divisor of two atoms.
  * `public function approx(object p, object q, atom epsilon = 0.005)`: Compares two (sets of) numbers based on approximate equality.
  * `public function powof2(object p)`: Tests for power of 2.
  * `public function is_even(integer test_integer)`: Tests if the supplied integer is a even or odd number.
  * `public function is_even_obj(object test_object)`: Tests if the supplied Euphoria object is even or odd.

#### `std/mathcons.e` (Namespace: `mathcons`)

* **Purpose:** Mathematical natural constants and limits for scientific calculations.
* **Notes & Key Constants:** Defines standard constants: `PI`, `HALFPI`, `QUARTPI`, `TWOPI`, `E`, `SQRT2`, `SQRT3`, `LN2`, `LN10`, `DEG_TO_RAD`, `RAD_TO_DEG`. Contains typed constants rather than routines.

#### `std/stats.e` (Namespace: `stats`)

* **Purpose:** Statistical analysis routines: mean, median, mode, variance, standard deviation, min/max metrics, and percentiles.
* **Public Functions & Procedures (20):**
  * `public function small(sequence data_set, integer ordinal_idx)`: Determines the k-th smallest value from the supplied set of numbers.
  * `public function largest(object data_set)`: Returns the largest of the data points that are atoms.
  * `public function smallest(object data_set)`: Returns the smallest of the data points.
  * `public function range(object data_set)`: Determines a number of *range* statistics for the data set.
  * `public function stdev(sequence data_set, object subseq_opt = ST_ALLNUM, integer population_type = ST_SAMPLE)`: Returns the standard deviation based on the population.
  * `public function avedev(sequence data_set, object subseq_opt = ST_ALLNUM, integer population_type = ST_SAMPLE)`: Returns the average of the absolute deviations of data points from their mean.
  * `public function sum(object data_set, object subseq_opt = ST_ALLNUM)`: Returns the sum of all the atoms in an object.
  * `public function count(object data_set, object subseq_opt = ST_ALLNUM)`: Returns the count of all the atoms in an object.
  * `public function average(object data_set, object subseq_opt = ST_ALLNUM)`: Returns the average (mean) of the data points.
  * `public function geomean(object data_set, object subseq_opt = ST_ALLNUM)`: Returns the geometric mean of the atoms in a sequence.
  * `public function harmean(sequence data_set, object subseq_opt = ST_ALLNUM)`: Returns the harmonic mean of the atoms in a sequence.
  * `public function movavg(object data_set, object period_delta)`: Returns the average (mean) of the data points for overlaping periods. This can be either a simple or weighted moving average.
  * `public function emovavg(object data_set, atom smoothing_factor)`: Returns the exponential moving average of a set of data points.
  * `public function median(object data_set, object subseq_opt = ST_ALLNUM)`: Returns the mid point of the data points.
  * `public function raw_frequency(object data_set, object subseq_opt = ST_ALLNUM)`: Returns the frequency of each unique item in the data set.
  * `public function mode(sequence data_set, object subseq_opt = ST_ALLNUM)`: Returns the most frequent point(s) of the data set.
  * `public function central_moment(sequence data_set, object datum, integer order_mag = 1, object subseq_opt = ST_ALLNUM)`: Returns the distance between a supplied value and the mean, to some supplied order of magnitude. This is used to get a measure of the *shape* of a data set.
  * `public function sum_central_moments(object data_set, integer order_mag = 1, object subseq_opt = ST_ALLNUM)`: Returns sum of the central moments of each item in a data set.
  * `public function skewness(object data_set, object subseq_opt = ST_ALLNUM)`: Returns a measure of the asymmetry of a data set. Usually the data_set is a probablity distribution but it can be anything. This value is used to assess how suitable the data set is in representing the required analysis. It can help detect if there are too many extreme values in the data set.
  * `public function kurtosis(object data_set, object subseq_opt = ST_ALLNUM)`: Returns a measure of the spread of values in a dataset when compared to a *normal* probability curve.

#### `std/rand.e` (Namespace: `random`)

* **Purpose:** Random number generators: pseudo-random numbers, cryptographically secure streams, range bounded randoms, and sequence shuffling.
* **Public Functions & Procedures (8):**
  * `public function rand_range(atom lo, atom hi)`: Returns a random integer from a specified inclusive integer range.
  * `public function rnd()`: Returns a random floating point number in the range 0 to 1.
  * `public function rnd_1()`: Returns a random floating point number in the range 0 to less than 1.
  * `public procedure set_rand(object seed)`: Resets the random number generator.
  * `public function get_rand()`: Retrieves the current values of the random generator's seeds.
  * `public function chance(atom my_limit, atom top_limit = 100)`: Simulates the probability of a desired outcome.
  * `public function roll(object desired, integer sides = 6)`: Simulates the probability of a dice throw.
  * `public function sample(sequence population, integer sample_size, integer sampling_method = 0)`: Selects a set of random samples from a population set.

---

### 2.8.5 Date, Time & Calendar

#### `std/datetime.e` (Namespace: `datetime`)

* **Purpose:** Comprehensive date and time handling: current timestamps (`now`), ISO 8601 formatting, date arithmetic (`add`, `subtract`), differences, and parsing.
* **Public Functions & Procedures (17):**
  * `public function from_date(sequence src)`: Converts a sequence formatted according to the built-in `date` function to a valid datetime sequence.
  * `public function now()`: Creates a new datetime value initialized with the current date and time.
  * `public function now_gmt()`: Create a new datetime value that falls into the Greenwich Mean Time (GMT) timezone.
  * `public function new(integer year=0, integer month=0, integer day=0, integer hour=0, integer minute=0, atom second=0)`: Creates a new datetime value.
  * `public function new_time(integer hour, integer minute, atom second)`: Creates a new datetime value with a date of zeros.
  * `public function weeks_day(datetime dt)`: Gets the day of week of the datetime `dt`.
  * `public function years_day(datetime dt)`: Gets the Julian day of year of the supplied date.
  * `public function is_leap_year(datetime dt)`: Determines if `dt` falls within leap year.
  * `public function days_in_month(datetime dt)`: Returns the number of days in the month of `dt`.
  * `public function days_in_year(datetime dt)`: Returns the number of days in the year of `dt`.
  * `public function to_unix(datetime dt)`: Converts a datetime value to the *Unix* numeric format (seconds since `EPOCH_1970`).
  * `public function from_unix(atom unix)`: Creates a datetime value from the *Unix* numeric format (seconds since EPOCH).
  * `public function format(datetime d, sequence pattern = "%Y-%m-%d %H:%M:%S")`: Formats the date according to the format pattern string.
  * `public function parse(sequence val, sequence fmt="%Y-%m-%d %H:%M:%S", integer yylower = -80)`: Parses a datetime string according to the given format.
  * `public function add(datetime dt, object qty, integer interval)`: Adds a number of *intervals* to a datetime.
  * `public function subtract(datetime dt, atom qty, integer interval)`: Subtracts a number of *intervals* to a base datetime.
  * `public function diff(datetime dt1, datetime dt2)`: Computes the difference, in seconds, between two dates.

---

### 2.8.6 Networking, Internet, DNS & URLs

#### `std/socket.e` (Namespace: `sockets`)

* **Purpose:** Dual-stack IPv4/IPv6 socket API: creating TCP/UDP server and client sockets, non-blocking I/O, event multiplexing (`select`), and timeout controls.
* **Public Functions & Procedures (18):**
  * `public function error_code()`: Gets the error code.
  * `public function create(integer family, integer sock_type, integer protocol)`: Creates a new socket.
  * `public function close(socket sock)`: Closes a socket.
  * `public function shutdown(socket sock, atom method=SD_BOTH)`: Partially or fully close a socket.
  * `public function select(object sockets_read, object sockets_write, object sockets_err, integer timeout=0, integer timeout_micro=0)`: Determines the read, write and error status of one or more sockets.
  * `public function send(socket sock, sequence data, atom flags=0)`: Sends TCP data to a socket connected remotely.
  * `public function receive(socket sock, atom flags=0)`: Receives data from a bound socket.
  * `public function get_option(socket sock, integer level, integer optname)`: Gets options for a socket.
  * `public function set_option(socket sock, integer level, integer optname, object val)`: Sets options for a socket.
  * `public function connect(socket sock, sequence address, integer port=-1)`: Establishes an outgoing connection to a remote computer. Only works with TCP sockets.
  * `public function bind(socket sock, sequence address, integer port=-1)`: Joins a socket to a specific local internet address and port so later calls only need to provide the socket.
  * `public function listen(socket sock, integer backlog)`: Starts monitoring a connection. Only works with TCP sockets.
  * `public function accept(socket sock)`: Produces a new socket for an incoming connection.
  * `public function send_to(socket sock, sequence data, sequence address, integer port=-1, atom flags=0)`: Sends a UDP packet to a given socket.
  * `public function receive_from(socket sock, atom flags=0)`: Receives a UDP packet from a given socket.
  * `public function service_by_name(sequence name, object protocol=0)`: Gets service information by name.
  * `public function service_by_port(integer port, object protocol=0)`: Gets service information by port number.
  * `public function info(integer Type)`: Gets constant definitions from the backend.

#### `std/http.e` (Namespace: `http`)

* **Purpose:** Modern HTTP/HTTPS client and multi-threaded server powered by Java Virtual Threads: REST methods (GET, POST, PUT, DELETE), TLS/SSL, headers, and routing.
* **Public Functions & Procedures (20):**
  * `public function request(sequence method, sequence url, sequence body = "", sequence headers = {}, integer timeout_ms = 10000, integer verify_ssl = 1)`: Execute a general HTTP/HTTPS request via Java HttpClient. Returns `{status_code, body_string, headers_list}`.
  * `public function get(sequence url, sequence headers = {}, integer verify_ssl = 1)`: Perform an HTTP/HTTPS GET request.
  * `public function post(sequence url, sequence body, sequence headers = {}, integer verify_ssl = 1)`: Perform an HTTP/HTTPS POST request.
  * `public function post_json(sequence url, sequence json_body, sequence headers = {}, integer verify_ssl = 1)`: Perform an HTTP/HTTPS POST request with `Content-Type: application/json`.
  * `public function put(sequence url, sequence body, sequence headers = {}, integer verify_ssl = 1)`: Perform an HTTP/HTTPS PUT request.
  * `public function delete_req(sequence url, sequence headers = {}, integer verify_ssl = 1)`: Perform an HTTP/HTTPS DELETE request.
  * `public function header_get(sequence headers, sequence name, sequence default_val = "")`: Case-insensitive lookup of a header value in a `{ {key, val}, ... }` header sequence.
  * `public function server_create(sequence host = "127.0.0.1", integer port = 8080)`: Create a plain HTTP server listening on `host:port`. Returns `server_id` (> 0) on success, or `< 0` on error.
  * `public function server_create_tls(sequence host, integer port, sequence cert_pem, sequence key_pem)`: Create an HTTPS (TLS) server listening on `host:port` using a PEM certificate and private key. Returns `server_id` (> 0) on success, or `< 0` on error.
  * `public procedure route(integer srv_id, sequence method, sequence path, integer handler_rid)`: Register a route handler function `function handler(sequence req)` for `(srv_id, method, path)`. Setting `method = "*"` matches any HTTP method. Setting `path = "*"` or `path = "/prefix/*"` supports wildcard and prefix routing.
  * `public procedure clear_routes(integer srv_id = 0)`: Remove all registered routes for `srv_id` (or all servers if `srv_id = 0`).
  * `public function response(integer status, sequence body, sequence content_type = "text/plain; charset=utf-8", sequence extra_headers = {})`: Construct a server response tuple `{status, body, content_type, extra_headers}`.
  * `public function response_json(integer status, sequence json_body, sequence extra_headers = {})`: Construct a JSON server response (`application/json; charset=utf-8`).
  * `public function response_html(integer status, sequence html_body, sequence extra_headers = {})`: Construct an HTML server response (`text/html; charset=utf-8`).
  * `public function accept_request(integer srv_id, integer timeout_ms = 5000)`: Wait up to `timeout_ms` for an incoming HTTP/HTTPS request on `srv_id`. Returns `0` on timeout, `< 0` on error, or `{conn_id, method, path, query, body, headers, client_ip}`.
  * `public function reply(integer conn_id, sequence resp)`: Send a response tuple `{status, body, content_type, extra_headers}` to `conn_id` and close the connection.
  * `public function handle_one(integer srv_id, integer timeout_ms = 5000)`: Accept and dispatch a single HTTP/HTTPS request using registered routes (`http:route`). Returns `1` if a request was processed, `0` on timeout, or `< 0` on error.
  * `public procedure serve_forever(integer srv_id)`: Blocking server loop that continuously accepts and dispatches requests on `srv_id`.
  * `public function server_background(integer srv_id, integer max_requests = 0)`: Start the HTTP/HTTPS server `srv_id` in a non-blocking background worker process. If `max_requests > 0`, the worker exits automatically after serving `max_requests`. Returns the worker PID (`> 0`) to the caller.
  * `public function server_close(integer srv_id, integer bg_pid = 0)`: Close an HTTP/HTTPS server socket and free its TLS context (if any). If `bg_pid > 0`, also terminates and reaps the background server worker process.

#### `std/net/dns.e` (Namespace: `dns`)

* **Purpose:** Domain Name System (DNS) resolution: forward and reverse lookups of hostnames and IP addresses (IPv4 and IPv6).
* **Public Functions & Procedures (2):**
  * `public function host_by_name(sequence name)`: Get the host information by name.
  * `public function host_by_addr(sequence address)`: Get the host information by address.

#### `std/net/url.e` (Namespace: `url`)

* **Purpose:** URL manipulation according to RFC 3986: parsing into scheme, host, port, path, query parameters, and URL percent encoding/decoding.
* **Public Functions & Procedures (4):**
  * `public function parse_querystring(object query_string)`: Parse a query string into a map.
  * `public function parse(sequence url, integer querystring_also=0)`: Parse a URL returning its various elements.
  * `public function encode(sequence what, sequence spacecode="+")`: Converts all non-alphanumeric characters in a string to their percent-sign hexadecimal representation, or plus sign for spaces.
  * `public function decode(sequence what)`: Convert all encoded entities to their decoded counter parts.

#### `std/net/common.e` (Namespace: `common`)

* **Purpose:** Common internet utilities: IP address validation, socket helper routines, and address string formatting.
* **Public Functions & Procedures (3):**
  * `public function is_inetaddr(sequence address)`: Checks if x is an IP address in the form (#.#.#.#[:#]).
  * `public function parse_ip_address(sequence address, integer port = -1)`: Converts a text "address:port" into {"address", port} format.
  * `public function parse_url(sequence url)`: Parse a common URL. Currently supported URLs are http(s), ftp(s), gopher(s) and mailto.

---

### 2.8.7 Data Formats, XML, JSON & Databases

#### `std/json.e` (Namespace: `json`)

* **Purpose:** High-performance JSON parser, builder, serializer, and RFC 9535 JSONPath engine powered by Jackson and Java 25.
* **Public Functions & Procedures (22):**
  * `public function null()`: Creates a typed JSON null node (`JSON_NULL`).
  * `public function bool(integer b)`: Creates a typed JSON boolean node (`JSON_TRUE` or `JSON_FALSE`).
  * `public function str(sequence s)`: Creates an explicit typed JSON string node.
  * `public function array(sequence items = {})`: Creates a typed JSON array from a sequence of elements.
  * `public function object_new(sequence pairs = {})`: Creates an empty or pre-populated JSON key-value object.
  * `public function type_of(object v)`: Determines the JSON node type (`JSON_OBJECT`, `JSON_ARRAY`, etc.).
  * `public function is_null(object v)`: Checks whether the object represents a JSON null value.
  * `public function is_bool(object v)`: Checks whether the object is a JSON boolean value.
  * `public function is_object(object v)`: Checks whether the object is a JSON key-value object.
  * `public function is_array(object v)`: Checks whether the object is a JSON array.
  * `public function unwrap(object v)`: Recursively unrolls internal JSON nodes into native Euphoria sequences and atoms.
  * `public function parse(sequence json_str)`: Parse a JSON string and return `{ok, doc_or_error}`.
  * `public function decode(sequence json_str)`: Parse a JSON string and return the parsed document directly (or `{0, err}` on error).
  * `public function stringify(object val, integer indent = 0)`: Serialize a JSON document or Euphoria value to a JSON string. Set `indent > 0` (e.g. `2`) for pretty-printed output.
  * `public function encode(object val, integer indent = 0)`: Serializes a Euphoria data structure into a valid JSON string with optional indentation.
  * `public function get_node(object doc, object path, object default_val = 0)`: Returns the raw internal JSON node at a path.
  * `public function get(object doc, object path, object default_val = 0)`: Navigate a JSON document using a key, an integer index, a path list (`{1, "name"}`), or a dot/bracket string path (e.g. `"user.address.city"` or `"items[1].price"`), automatically unwrapping primitive JSON strings, booleans, and numbers.
  * `public function has(object doc, sequence path)`: Checks whether a key exists in a JSON object.
  * `public function set(sequence obj_doc, sequence key, object val)`: Set or update a property `key` on a JSON object and return the updated object.
  * `public function keys(object obj_doc)`: Returns all keys of a JSON object as a sequence.
  * `public function size(object doc)`: Returns the number of elements in a JSON object or array.
  * `public function jsonpath(object doc_or_str, sequence expr)`: Executes a JSONPath query on the JSON document (alias for `json_path`).

#### `std/json_schema.e` (Namespace: `json_schema`)

* **Purpose:** JSON document validation against JSON Schema Draft 2020-12 specifications with precise violation reporting.
* **Public Functions & Procedures (3):**
  * `public function validate(object instance_or_str, object schema_or_str)`: Validate `instance` (parsed JSON node or JSON string) against `schema` (parsed JSON node or JSON string). Returns `{ is_valid (1 or 0), { {json_pointer_path, message}, ... } }`.
  * `public function is_valid(object instance_or_str, object schema_or_str)`: Return `1` if `instance_or_str` conforms to `schema_or_str`, or `0` otherwise.
  * `public function format_errors(sequence validation_res)`: Format all validation errors from `validate()` into human-readable `"<path>: <message>"` strings.

#### `std/xml.e` (Namespace: `xml`)

* **Purpose:** W3C-compliant XML DOM parser, element builder, W3C XPath 1.0 query evaluator, and XSD schema validator.
* **Public Functions & Procedures (20):**
  * `public function parse(sequence xml_str)`: Parses an XML string into a hierarchical W3C XML DOM tree.
  * `public function decode(sequence xml_str)`: Decodes XML string into DOM tree (alias for `parse`).
  * `public function element(sequence tag_name, sequence attrs = {}, sequence children = {}, sequence text_val = "")`: Programmatically creates a new XML element node with tag, attributes, and children.
  * `public function stringify(sequence node, integer indent = 0)`: Serializes DOM node tree into well-formed XML string with indentation.
  * `public function to_string(sequence node, integer indent = 0)`: Serializes an XML DOM tree into well-formed XML string (alias for `stringify`).
  * `public function is_element(object node)`: Checks if node is an XML element.
  * `public function tag(sequence node)`: Retrieves tag name of an XML element node.
  * `public function text(sequence node)`: Retrieves aggregated text content of an XML node.
  * `public function attrs(sequence node)`: Retrieves attributes of an XML element as a sequence of key-value pairs.
  * `public function children(sequence node)`: Retrieves child element nodes of an XML element.
  * `public function attr(sequence node, sequence name, sequence default_val = "")`: Retrieves value of a specific attribute from an XML node.
  * `public function set_attr(sequence node, sequence name, sequence val)`: Sets or updates an attribute on an XML element node.
  * `public function add_child(sequence node, sequence child)`: Appends a child node to an XML element.
  * `public function find_all(sequence node, sequence tag_or_path)`: Finds all direct child elements matching tag name.
  * `public function find_first(sequence node, sequence tag_or_path, object default_val = 0)`: Finds first child element matching tag name.
  * `public function xpath(object node_or_xml, sequence xpath_expr)`: Evaluates a W3C XPath 1.0 expression against the DOM tree.
  * `public function validate_xsd(object node_or_xml, sequence xsd_str)`: Validates XML document against an XSD schema file.
  * `public function is_valid_xsd(object node_or_xml, sequence xsd_str)`: Validates XML document against an XSD schema (1 = valid, 0 = invalid).
  * `public function validate_relaxng(object node_or_xml, sequence rng_str)`: Validates XML document against a RelaxNG schema.
  * `public function is_valid_relaxng(object node_or_xml, sequence rng_str)`: Validates XML document against a RelaxNG schema.

#### `std/sqlite.e` (Namespace: `sqlite`)

* **Purpose:** Embedded SQLite 3 database driver via JDBC: ACID transactions, parameterized prepared statements, query iterators, and DDL.
* **Public Functions & Procedures (15):**
  * `public function is_null(object val)`: Return `1` if `val` represents an SQL `NULL` value.
  * `public function open(sequence path = ":memory:")`: Open an SQLite database file (or `":memory:"` by default). Returns `db_id (> 0)` on success, or `-1` on error.
  * `public function close(integer db_id)`: Close an open SQLite database connection.
  * `public function exec(integer db_id, sequence sql, sequence params = {})`: Execute DDL/DML SQL statement(s) (`CREATE TABLE`, `INSERT`, `UPDATE`, `DELETE`) with optional `?` parameter bindings. Returns `1` on success, `0` on error.
  * `public function query_raw(integer db_id, sequence sql, sequence params = {})`: Execute a `SELECT` query and return `{ok, column_names, rows}`.
  * `public function query(integer db_id, sequence sql, sequence params = {})`: Execute a `SELECT` query and return the list of rows `{ {col1, col2, ...}, ... }`.
  * `public function query_one(integer db_id, sequence sql, sequence params = {}, object default_val = {})`: Execute a `SELECT` query and return the first row, or `default_val` if empty.
  * `public function query_value(integer db_id, sequence sql, sequence params = {}, object default_val = 0)`: Execute a `SELECT` query and return the single scalar value of the first column of the first row (e.g. `SELECT COUNT(*) FROM users`), or `default_val` if no row is returned.
  * `public function query_assoc(integer db_id, sequence sql, sequence params = {})`: Execute a `SELECT` query and return a list of JSON-compatible associative objects (`json:JSON_OBJECT`), allowing access via `json:get(row, "col_name")` or direct serialization via `json:stringify(rows)`.
  * `public function last_insert_id(integer db_id)`: Return the `ROWID` of the most recent successful `INSERT` on `db_id`.
  * `public function changes(integer db_id)`: Return the number of rows modified, inserted, or deleted by the most recent statement.
  * `public function errmsg(integer db_id = 0)`: Return the last SQLite error message string.
  * `public function begin(integer db_id)`: Transaction helpers: `begin(db)`, `commit(db)`, `rollback(db)`.
  * `public function commit(integer db_id)`: Commits the active transaction to the SQLite database file.
  * `public function rollback(integer db_id)`: Rolls back uncommitted changes in the active SQLite transaction.

#### `std/pgsql.e` (Namespace: `pgsql`)

* **Purpose:** Enterprise PostgreSQL database client via JDBC: connection pooling, prepared statements, transactions, and native data conversions.
* **Public Functions & Procedures (19):**
  * `public function is_available()`: Return `1` if PostgreSQL support is available in the runtime, `0` otherwise.
  * `public function is_null(object val)`: Return `1` if `val` represents an SQL `NULL` value.
  * `public function open(sequence conninfo = "")`: Connect to a PostgreSQL server using a connection string or URI (e.g. `"host=127.0.0.1 port=5432 dbname=mydb user=postgres password=secret"` or `"postgresql://user:pass@127.0.0.1:5432/mydb"`). Returns `db_id (> 0)` on success, or `0` on failure (check `pgsql:errmsg()`).
  * `public function connect(sequence conninfo = "")`: Alias for `pgsql:open(conninfo)`.
  * `public function close(integer db_id)`: Close an open PostgreSQL connection.
  * `public function exec(integer db_id, sequence sql, sequence params = {})`: Execute DDL/DML SQL statement(s) (`CREATE TABLE`, `INSERT`, `UPDATE`, `DELETE`) with optional `$1, $2` or `?` parameter bindings. Returns `1` on success, `0` on error.
  * `public function query_raw(integer db_id, sequence sql, sequence params = {})`: Execute a `SELECT` (or `INSERT ... RETURNING`) query and return `{ok, column_names, rows}`.
  * `public function query(integer db_id, sequence sql, sequence params = {})`: Execute a `SELECT` (or `RETURNING`) query and return the list of rows `{ {col1, col2, ...}, ... }`.
  * `public function query_one(integer db_id, sequence sql, sequence params = {}, object default_val = {})`: Execute a `SELECT` query and return the first row, or `default_val` if empty.
  * `public function query_value(integer db_id, sequence sql, sequence params = {}, object default_val = 0)`: Execute a `SELECT` query and return the single scalar value of the first column of the first row (e.g. `SELECT COUNT(*) FROM users` or `INSERT ... RETURNING id`), or `default_val` if no row is returned.
  * `public function query_assoc(integer db_id, sequence sql, sequence params = {})`: Execute a `SELECT` query and return a list of JSON-compatible associative objects (`json:JSON_OBJECT`), allowing access via `json:get(row, "col_name")` or direct serialization via `json:stringify(json:array(rows))`.
  * `public function changes(integer db_id)`: Return the number of rows affected (`INSERT`, `UPDATE`, `DELETE`) by the most recent statement.
  * `public function server_version(integer db_id)`: Return the PostgreSQL server version integer (e.g. `160004` for PostgreSQL 16.4).
  * `public function errmsg(integer db_id = 0)`: Return the last PostgreSQL error message string.
  * `public function escape_literal(integer db_id, sequence val)`: Safely escape a string literal (`'...'`) using `PQescapeLiteral`.
  * `public function escape_identifier(integer db_id, sequence ident)`: Safely escape an SQL identifier (`"..."`, e.g. table or column name) using `PQescapeIdentifier`.
  * `public function begin(integer db_id)`: Transaction helpers: `begin(db)`, `commit(db)`, `rollback(db)`.
  * `public function commit(integer db_id)`: Commits the current transaction on the PostgreSQL database connection.
  * `public function rollback(integer db_id)`: Rolls back the current transaction on the PostgreSQL database connection.

---

### 2.8.8 Desktop GUI & Web Frontend Frameworks

#### `std/gui.e` (Namespace: `gui`)

* **Purpose:** Native Java Swing & FlatLaf desktop GUI toolkit: GTK+/Nord/Dark themes, subpixel LCD antialiasing, controls, dialogs, and event listeners.
* **Public Functions & Procedures (36):**
  * `public procedure init_gui()`: Initializes the GUI subsystem, applying the native Linux Look and Feel (GTK/System).
  * `public procedure set_theme(sequence theme_name)`: Sets the UI theme / Look and Feel. Supported values for theme_name: # "gtk" : Native Linux GTK+ Look and Feel # "flatlaf" : Modern FlatLaf Light # "flatlaf-light" : Modern FlatLaf Light # "flatlaf-dark" : Modern FlatLaf Dark # "nimbus" : Modern Nimbus # "system" : Host System Look and Feel.
  * `public function window(sequence title = "Euphoria", integer width = 600, integer height = 400, integer on_close = CLOSE_ON_EXIT)`: Creates a top-level application window (JFrame).
  * `public procedure show(atom widget)`: Shows a window or component on screen.
  * `public procedure hide(atom widget)`: Hides a window or component.
  * `public procedure close_window(atom widget)`: Destroys and disposes a window and releases its graphics resources.
  * `public procedure pack(atom win)`: Resizes window to fit the preferred size and layout of its subcomponents.
  * `public function button(sequence text, integer on_click_rid = -1)`: Creates a button widget.
  * `public procedure on_click(atom widget, integer on_click_rid)`: Attaches an on-click action listener to a button or interactive component.
  * `public function text_label(sequence text = "", integer align = ALIGN_LEFT)`: Creates a text label widget.
  * `public function create_label(sequence text = "", integer align = ALIGN_LEFT)`: Creates a text label (JLabel) with specified text and alignment.
  * `public function text_field(sequence initial_text = "", integer columns = 20)`: Creates a single-line text input field.
  * `public function text_area(sequence initial_text = "", integer rows = 10, integer cols = 30)`: Creates a multi-line text area.
  * `public function scroll_pane(atom view_widget)`: Wraps a component in a scroll pane with horizontal and vertical scrollbars.
  * `public function check_box(sequence text, integer checked = 0, integer on_change_rid = -1)`: Creates a checkbox.
  * `public function radio_button(sequence text, integer selected = 0)`: Creates a radio button.
  * `public function combo_box(sequence items = {})`: Creates a dropdown selection combo box.
  * `public function panel(integer layout_type = FLOW_LAYOUT, integer rows = 0, integer cols = 0, integer hgap = 0, integer vgap = 0)`: Creates an empty panel container.
  * `public function progress_bar(integer min_val = 0, integer max_val = 100)`: Creates a progress bar.
  * `public function slider(integer min_val = 0, integer max_val = 100, integer init_val = 50)`: Creates a slider.
  * `public procedure add(atom container, atom child, object constraint = 0)`: Adds a child component into a container (window, panel).
  * `public procedure set_layout(atom container, integer layout_type, integer rows = 0, integer cols = 0, integer hgap = 0, integer vgap = 0)`: Sets the layout manager of a container.
  * `public procedure set_text(atom widget, sequence text)`: Sets the text of a widget (label, button, text field, text area).
  * `public function get_text(atom widget)`: Returns the text of a widget.
  * `public procedure set_value(atom widget, integer val)`: Sets the integer value of a widget (slider, progress bar).
  * `public function get_value(atom widget)`: Returns the integer value of a widget (slider, progress bar).
  * `public procedure set_padding(atom widget, integer top, integer left, integer bottom, integer right)`: Sets an empty border (padding) on a widget in pixels.
  * `public procedure set_font(atom widget, sequence name = "Ubuntu", integer size = 13, integer is_bold = 0)`: Sets the font of a widget.
  * `public procedure set_enabled(atom widget, integer enabled)`: Enables or disables a component.
  * `public function is_selected(atom widget)`: Returns whether a checkbox or radio button is selected.
  * `public procedure set_selected(atom widget, integer sel)`: Selects or deselects a checkbox or radio button.
  * `public procedure msgbox(sequence title, sequence message, integer msg_type = MSG_INFO)`: Displays a modal informational/error message dialog.
  * `public function input_box(sequence title, sequence message)`: Displays a modal text input dialog and returns the entered string (or "" on cancel).
  * `public function confirm_box(sequence title, sequence message)`: Displays a modal YES/NO confirmation dialog. Returns 1 for YES, 0 for NO/Cancel.
  * `public function file_dialog(sequence title = "Datei auswählen", integer is_save = 0, sequence cur_dir = "")`: Displays a native file selection dialog.
  * `public procedure wait_window(atom win)`: Blocks execution until the specified window is closed.

#### `std/ui5.e` (Namespace: `ui5`)

* **Purpose:** Enterprise web frontend framework based on SAP UI5 Web Components 2.29: Fiori Horizon theme, reactive DOM patches, and integrated HTTP server.
* **Public Functions & Procedures (65):**
  * `public function page(sequence title, object content, sequence options = {})`: Generates full HTML5 document with Fiori Horizon theme and reactive bridge.
  * `public function title(sequence text, sequence level = TITLE_H2, sequence options = {})`: Creates a heading element (`ui5-title`) from H1 to H6 level.
  * `public function ui_label(sequence text, sequence for_id = "", integer required = 0, sequence options = {})`: Creates a standard label element (`ui5-label`).
  * `public function form_label(sequence text, sequence for_id = "", integer required = 0, sequence options = {})`: Creates a form-oriented UI5 label (`ui5-label`) with required field support.
  * `public function link(sequence text, sequence href = "#", sequence design = LINK_DEFAULT, sequence options = {})`: Creates a hyperlink (`ui5-link`) with configurable design options.
  * `public function text_block(sequence text, sequence options = {})`: Creates a typographical text block or paragraph.
  * `public function shellbar(sequence primary_title, sequence secondary_title = "", sequence options = {})`: Creates an enterprise header bar (`ui5-shellbar`) with avatar and actions.
  * `public function breadcrumbs(sequence items, sequence options = {})`: Creates a breadcrumb navigation trail (`ui5-breadcrumbs`).
  * `public function bar(object start_content, object middle_content = {}, object end_content = {}, sequence design = BAR_HEADER, sequence options = {})`: Creates an action bar (`ui5-bar`) for header, subheader, or footer areas.
  * `public function card(sequence title, object content, sequence options = {})`: Creates a Fiori card (`ui5-card`) with header, status icon, and content.
  * `public function panel(sequence header_text, object content, integer collapsed = 0, sequence options = {})`: Creates a collapsible panel container (`ui5-panel`).
  * `public function tab_container(sequence tabs, sequence options = {})`: Creates a tab navigation container (`ui5-tabcontainer`).
  * `public function table(sequence columns, sequence rows, sequence options = {})`: Creates a responsive table (`ui5-table`) with column headers and rows.
  * `public function table_from_query(sequence headers, sequence query_rows, sequence options = {})`: Generates a complete Fiori table directly from an SQL query result.
  * `public function list(sequence items, sequence options = {})`: Creates an interactive list (`ui5-list`).
  * `public function tree(sequence items, sequence options = {})`: Creates a hierarchical tree structure (`ui5-tree`).
  * `public function button(sequence id, sequence text, sequence options = {})`: Creates a button (`ui5-button`) with design (Default, Emphasized, Positive, Negative).
  * `public function toggle_button(sequence id, sequence text, integer pressed = 0, sequence options = {})`: Creates a toggle button (`ui5-toggle-button`).
  * `public function menu_button(sequence id, sequence text, sequence options = {})`: Creates a menu button (`ui5-menu-button`).
  * `public function segmented_button(sequence id, sequence items, sequence options = {})`: Creates a segmented button group (`ui5-segmented-button`).
  * `public function input(sequence id, sequence value = "", sequence options = {})`: Creates a single-line input field (`ui5-input`).
  * `public function step_input(sequence id, atom value = 0, atom min_val = 0, atom max_val = 100, atom step_val = 1, sequence options = {})`: Creates a numeric step input (`ui5-step-input`) with plus/minus steppers.
  * `public function slider(sequence id, atom value = 0, atom min_val = 0, atom max_val = 100, atom step_val = 1, sequence options = {})`: Creates a numeric slider (`ui5-slider`).
  * `public function range_slider(sequence id, atom start_val = 20, atom end_val = 80, atom min_val = 0, atom max_val = 100, atom step_val = 1, sequence options = {})`: Creates a range slider (`ui5-range-slider`) with two thumbs.
  * `public function rating_indicator(sequence id, atom value = 3, integer max_val = 5, sequence options = {})`: Creates a star rating indicator (`ui5-rating-indicator`).
  * `public function textarea(sequence id, sequence value = "", sequence options = {})`: Creates a multi-line text area (`ui5-textarea`).
  * `public function checkbox(sequence id, sequence text, integer checked = 0, sequence options = {})`: Creates a checkbox (`ui5-checkbox`).
  * `public function radio_button(sequence id, sequence name, sequence text, sequence value = "", integer checked = 0, sequence options = {})`: Creates a radio button (`ui5-radio-button`).
  * `public function switch_btn(sequence id, sequence text_on = "Ein", sequence text_off = "Aus", integer checked = 0, sequence options = {})`: Creates a graphical toggle switch (`ui5-switch`).
  * `public function select(sequence id, sequence options_list, sequence options = {})`: Creates a drop-down select control (`ui5-select`).
  * `public function combobox(sequence id, sequence value = "", sequence items = {}, sequence options = {})`: Creates a filterable combo box (`ui5-combobox`).
  * `public function multi_combobox(sequence id, sequence items = {}, sequence options = {})`: Creates a multi-select combo box (`ui5-multi-combobox`) with token display.
  * `public function datepicker(sequence id, sequence value = "", sequence options = {})`: Creates a date picker (`ui5-datepicker`) with calendar popup.
  * `public function time_picker(sequence id, sequence value = "", sequence options = {})`: Creates a time picker (`ui5-time-picker`).
  * `public function datetime_picker(sequence id, sequence value = "", sequence options = {})`: Creates a combined date-time picker (`ui5-datetime-picker`).
  * `public function daterange_picker(sequence id, sequence value = "", sequence options = {})`: Creates a date range picker (`ui5-daterange-picker`).
  * `public function file_uploader(sequence id, sequence placeholder = "Datei auswählen...", sequence options = {})`: Creates a file upload button (`ui5-file-uploader`).
  * `public function color_picker(sequence id, sequence color = "#0070f2", sequence options = {})`: Creates a color picker (`ui5-color-picker`).
  * `public function dialog(sequence id, sequence header_text, object content, object footer_buttons = {}, sequence options = {})`: Creates a modal dialog (`ui5-dialog`).
  * `public function popover(sequence id, sequence header_text, object content, object footer_buttons = {}, sequence options = {})`: Creates a floating popover overlay (`ui5-popover`).
  * `public function toast(sequence id, sequence text = "", integer duration = 3000)`: Creates a toast notification element (`ui5-toast`).
  * `public function badge(sequence text, integer color_scheme = 1, sequence options = {})`: Creates a status badge (`ui5-badge`).
  * `public function tag(sequence text, integer color_scheme = 1, sequence options = {})`: Creates an interactive tag (`ui5-tag`).
  * `public function icon(sequence name, sequence options = {})`: Embeds an SAP icon (`ui5-icon`).
  * `public function avatar(sequence initials_or_src, sequence size = AVATAR_M, sequence shape = AVATAR_CIRCLE, sequence options = {})`: Creates an avatar or initials element (`ui5-avatar`).
  * `public function busy_indicator(integer active = 1, sequence size = BUSY_MEDIUM, sequence text = "", object content = {}, sequence options = {})`: Creates a loading spinner (`ui5-busy-indicator`).
  * `public function progress_indicator(integer value_pct, sequence display_value = "", sequence state = STATE_NONE, sequence options = {})`: Creates a progress bar (`ui5-progress-indicator`).
  * `public function message_strip(sequence text, sequence design = "Information", sequence options = {})`: Creates an alert banner (`ui5-message-strip`).
  * `public function timeline(sequence items, sequence options = {})`: Creates an activity timeline (`ui5-timeline`).
  * `public function illustrated_message(sequence name = "NoData", sequence title_text = "Keine Daten vorhanden", sequence subtitle_text = "", sequence options = {})`: Creates an empty state vector illustration (`ui5-illustrated-message`).
  * `public function patch(sequence id, sequence html)`: 5. Reactive Patch & Bridge Helpers.
  * `public function append_html(sequence id, sequence html)`: Creates a DOM patch instruction appending raw HTML to element `id`.
  * `public function set_val(sequence id, sequence value)`: Creates a patch instruction setting the `value` property of field `id`.
  * `public function set_value_state(sequence id, sequence state, sequence message = "")`: Sets the visual validation state (`None`, `Error`, `Warning`, `Success`, `Information`).
  * `public function toast_show(sequence id, sequence text = "")`: Triggers a toast notification popup (`ui5-toast`) on the client.
  * `public function open_dialog(sequence id)`: Opens a modal dialog window on the client UI.
  * `public function close_dialog(sequence id)`: Closes an active modal dialog window on the client UI.
  * `public function redirect(sequence url)`: Instructs the client browser to navigate to a new URL.
  * `public function updates(sequence patches_list)`: Packages a list of patch instructions into an event response structure.
  * `public function val(sequence ctx, sequence key, sequence default_val = "")`: Extracts the client-submitted form value for key `id` from the event context.
  * `public function app(sequence title, integer port = 8080, sequence theme = THEME_HORIZON, sequence version = DEFAULT_VERSION, sequence cdn = DEFAULT_CDN_BASE)`: Generates full SPA application container.
  * `public procedure page_route(integer app_id, sequence path, integer handler_rid)`: Associates a URL path with a page rendering routine.
  * `public procedure action(integer app_id, sequence action_name, integer handler_rid)`: Registers a handler routine for UI event interactions.
  * `public function init_server(integer app_id)`: Initializes the embedded HTTP server with port and page metadata.
  * `public procedure run(integer app_id)`: Starts the reactive SAP UI5 application on the configured port.

#### `std/vsui.e` (Namespace: `vsui`)

* **Purpose:** Self-contained high-density ERP web framework with local assets (`html/`): sticky-header DataGrid, vsevent bridge, reactive DOM patches, SVG charts, upload, and mobile responsiveness.
* **Public Functions & Procedures (47):**
  * `public function page(sequence title, object content, sequence options = {})`: Generates high-density HTML container with VS-UI CSS (`globalblauklein.css`, `vs.css`), `vs-mobile.css`, and ES6 modules.
  * `public function button(sequence id, sequence text, sequence options = {})`: Creates a high-density button (`.vs-button`) with event forwarding.
  * `public function input(sequence id, sequence value = "", sequence options = {})`: Creates a compact text input (`.vs-input`).
  * `public function numinput(sequence id, atom value = 0, sequence options = {})`: Creates a numeric input field (`type="number"`).
  * `public function dateinput(sequence id, sequence value = "", sequence options = {})`: Creates an HTML5 date input (`type="date"`).
  * `public function timeinput(sequence id, sequence value = "", sequence options = {})`: Creates an HTML5 time input (`type="time"`).
  * `public function check(sequence id, sequence label_text, integer checked = 0, sequence options = {})`: Creates a checkbox (`.vs-check`).
  * `public function textarea(sequence id, sequence value = "", integer rows = 4, sequence options = {})`: Creates a compact textarea (`.vs-input`).
  * `public function combo(sequence id, sequence options_list, sequence selected_val = "", sequence options = {})`: Creates a dropdown select box (`.vs-combo`).
  * `public function ui_label(sequence text, sequence for_id = "", sequence options = {})`: Creates a form label (`.vs-label`).
  * `public function group(sequence legend_text, object content, sequence options = {})`: Creates a fieldset grouping frame (`.vs-group`).
  * `public function panel(sequence id, sequence title, object content, sequence options = {})`: Creates a high-density panel container (`.vs-panel`).
  * `public function collapse(sequence id, sequence sections, integer open_first = 1, sequence options = {})`: Creates collapsible sections (`<details>` / `<summary>`).
  * `public function grid(sequence id, sequence columns, sequence rows, sequence options = {})`: Creates the high-density DataGrid with sticky header, live search, and automatic mobile card-view.
  * `public function tabs(sequence id, sequence tabs_list, sequence options = {})`: Creates tab navigation with dynamic panel switching and horizontal mobile swipe.
  * `public function modal(sequence id, sequence title, object content, object footer_buttons = {}, sequence options = {})`: Creates a modal dialog popup with dark backdrop (fullscreen on mobile).
  * `public function splitter(sequence id, object left_content, object right_content, integer split_pct = 50, sequence options = {})`: Creates a 2-column layout container with adjustable ratio (collapses to column on mobile).
  * `public function upload(sequence id, sequence target_url = "/api/upload", sequence options = {})`: Creates a modern drag-and-drop file upload dropzone with progress bar.
  * `public function chart(sequence id, sequence chart_type, sequence labels, sequence datasets, sequence options = {})`: Generates a responsive server-rendered vector SVG chart (`"bar"`, `"line"`, `"pie"`, `"doughnut"`).
  * `public function chart_set_data(sequence id, sequence chart_type, sequence labels, sequence datasets)`: Generates a live DOM patch instruction updating chart datasets smoothly without reload.
  * `public function field_error(sequence id, sequence error_msg)`: Highlights an input field in red and displays an explanatory error tooltip below it.
  * `public function field_clear_error(sequence id)`: Clears error styling and error tooltip from a form field.
  * `public function validate_required(sequence ctx, sequence field_id, sequence field_label = "")`: Verifies whether a mandatory input is filled in request context.
  * `public function validate_email(sequence email_str)`: Validates email format (`user@domain.tld`).
  * `public function validate_number(sequence num_str, atom min_val = -1e9, atom max_val = 1e9)`: Validates numeric input within min/max bounds.
  * `public function patch(sequence id, sequence html)`: Creates a DOM patch instruction replacing content of element.
  * `public function append_html(sequence id, sequence html)`: Creates a DOM patch instruction appending HTML to target element.
  * `public function set_val(sequence id, sequence value)`: Creates a patch instruction updating an input field value on the client (invoking `.setValue()`).
  * `public function grid_set_data(sequence id, sequence data)`: Updates grid or table data rows via JSON patch without page or HTML re-rendering.
  * `public function set_focus(sequence id)`: Sets keyboard focus to the target element.
  * `public function set_enabled(sequence id, integer is_enabled)`: Enables or disables an input or button element reactively.
  * `public function set_visible(sequence id, integer is_visible)`: Toggles element visibility (`display: none` vs `''`).
  * `public function set_css(sequence id, sequence prop, sequence val)`: Sets inline CSS property directly on target element.
  * `public function set_class(sequence id, sequence class_name, sequence action = "add")`: Adds, removes, or toggles a CSS class on an element.
  * `public function clear_form(sequence container_id = "")`: Clears all form fields within a container element.
  * `public function toast_show(sequence text, sequence toast_type = TOAST_INFO, integer duration = 3000)`: Displays a high-density toast message on the client.
  * `public function modal_open(sequence id)`: Opens a modal popup dialog.
  * `public function modal_close(sequence id)`: Closes an open modal popup dialog.
  * `public function redirect(sequence url)`: Instructs the browser to redirect to another URL.
  * `public function updates(sequence patches_list)`: Serializes patch instructions for the `vsevent` reactive bridge.
  * `public function val(sequence ctx, sequence key, sequence default_val = "")`: Extracts submitted form value from request context (invoking `.getValue()`).
  * `public function app(sequence title, integer port = DEFAULT_PORT, sequence static_dir = DEFAULT_STATIC_DIR)`: Creates a complete high-density ERP application layout.
  * `public procedure page_route(integer app_id, sequence path, integer handler_rid)`: Maps an HTTP route path to a page generator function.
  * `public procedure on_event(integer app_id, sequence event_name, integer handler_rid)`: Binds a custom event name to an event handler routine.
  * `public procedure on_click(integer app_id, sequence button_id, integer handler_rid)`: Binds a button click action to an event handler routine.
  * `public function init_server(integer app_id)`: Initializes the VS-UI server with asset root directory.
  * `public procedure run(integer app_id)`: Starts the high-density ERP web application server.

#### `std/esp.e` (Namespace: `esp`)

* **Purpose:** **Euphorix Server Pages (ESP)** – On-the-fly JSP/PHP-style template engine (`<% ... %>`, `<%= ... %>`, `<%- ... %>`, `<?eu ... ?>`) for HTML as well as arbitrary non-HTML text formats (emails, invoices, Nginx configs, Markdown). Features sub-millisecond in-process execution, automatic Full-Euphorix JSP mode, master layouts, partials, XSS auto-escaping, and a live HTTP template directory server (detailed in [Chapter 17](#17-new-euphorix-server-pages-stdespe--on-the-fly-template-engine-jspphp-style-for-html--non-html)).
* **Public Functions & Procedures (22):**
  * `public function render(sequence tpl, sequence ctx = {}, sequence base_dir = ".")`: Renders an ESP template string on-the-fly (automatically selecting in-process or Full-Euphorix JSP mode).
  * `public function render_file(sequence filepath, sequence ctx = {})`: Reads and renders an `.esp` file fresh on every request with instant hot-reload.
  * `public function exec(sequence tpl, sequence ctx = {}, sequence base_dir = ".")`: Executes a template explicitly in Full-Euphorix JSP mode (supporting `<%@ page include="..." %>` and `<%! ... %>`).
  * `public function exec_file(sequence filepath, sequence ctx = {})`: Executes an `.esp` file in Full-Euphorix JSP mode with automatic content-hash caching.
  * `public function transpile(sequence tpl, sequence base_dir = ".")`: Transpiles an ESP template into executable Euphorix source code.
  * `public function http_response(sequence filepath, sequence ctx = {}, integer status = 200)`: Renders an `.esp` file directly into a `std/http.e` HTML response (with dev-mode error rendering).
  * `public procedure serve_dir(integer srv_id, sequence url_prefix, sequence views_dir, integer ctx_builder_rid = -1)`: Mounts a directory of `.esp` templates onto a `std/http.e` server with query parsing and path-traversal protection.
  * `public procedure register_func(sequence name, integer rid)`: Registers a custom Euphorix backend function for direct invocation from in-process templates.
  * `public procedure set_cache_dir(sequence dir_path)`: Sets the cache directory for transpiled JSP templates (default: `.esp_cache`).
  * `public procedure set_euphorix_bin(sequence bin_path)`: Configures the Euphorix executable path used by Full-Euphorix JSP mode.
  * `public procedure set_dev_errors(integer enabled)`: Enables (`1`) or disables (`0`) detailed template error pages with file name and line numbers.
  * `public function get_last_error()`: Returns the last template error message (or `""` on success).
  * `public function escape_html(sequence s)`: Escapes HTML special characters (`&`, `<`, `>`, `"`, `'`) to prevent XSS.
  * `public function format_num_de(atom val, integer nk = 2)`: Formats numbers according to German DIN 5008 conventions (`.` thousands separator, `,` decimal comma).
  * `public function parse_num_de(object v, atom def_val = 0.0)`: Robustly parses German or English formatted number strings into an `atom`.
  * `public function ctx_get(sequence ctx, sequence key, object def_val = "")`: Retrieves a value by key from an ESP context association list (`{{key, val}, ...}`).
  * `public function ctx_has(sequence ctx, sequence key)`: Checks whether a key exists in an ESP context (`1` / `0`).
  * `public function ctx_set(sequence ctx, sequence key, object val)`: Sets or updates a key-value pair in an ESP context.
  * `public function url_decode(sequence s)`: Decodes URL-encoded strings (`%20`, `+`, UTF-8 sequences).
  * `public function parse_query(sequence query_str)`: Parses a URL query string (`a=1&b=2`) into an ESP context list.
  * `public function is_string(object x)`: Checks whether an Euphorix object is a flat character string.
  * `public function to_str(object x)`: Converts arbitrary Euphorix values (numbers, strings, sequences) into a display string.

#### `std/vstui.e` (Namespace: `vstui`)

* **Purpose:** **VS-TUI** – Modern full-viewport (`100vw × 100vh`) browser Terminal User Interface with mouse and standard keyboard navigation (intentionally avoiding browser-conflicting `F1–F12` keys), native form inputs with DIN 5008 number formatting, scrollable DataGrids, Unicode bar charts, embedded images, and isolated 2nd-layer modal overlays (detailed in [Chapter 19](#19-fullscreen-tui-in-the-web-browser-stdvstuie)).
* **Public Functions & Procedures (29):**
  * `public function create(integer width = 126, integer height = 36, sequence title = "Euphorix TUI Cockpit")`: Creates a new fullscreen TUI screen buffer with the given column and row dimensions.
  * `public function is_wide_cp(integer cp)`: Checks whether a Unicode codepoint (e.g., emoji or CJK glyph) occupies 2 columns in a monospace grid.
  * `public function str_display_width(sequence text)`: Computes the exact visual column width of a UTF-8 string accounting for double-width glyphs.
  * `public function set_cell(sequence tui, integer x, integer y, sequence ch, sequence fg = "", sequence bg = "", sequence action = "")`: Writes a single character cell with color and optional click action at `(x, y)` (1-based).
  * `public function print_at(sequence tui, integer x, integer y, sequence text, sequence fg = "", sequence bg = "", sequence action = "")`: Prints UTF-8 text starting at `(x, y)` with optional foreground/background color and click action.
  * `public function fill(sequence tui, integer x, integer y, integer w, integer h, sequence ch = " ", sequence fg = "", sequence bg = "")`: Fills a rectangular region in the TUI buffer with a character and colors.
  * `public function box(sequence tui, integer x, integer y, integer w, integer h, sequence title = "", sequence border_color = "", sequence bg_color = "")`: Draws a crisp Unicode box border (`┌─┐│└┘`) with optional title and fill color.
  * `public function format_num_de(object val, integer nk = 2, sequence currency_sym = "€")`: Formats numbers according to German DIN 5008 conventions (e.g., `14.250,50 €`).
  * `public function parse_num_de(sequence str)`: Robustly parses German currency/number strings back into an `atom`.
  * `public function draw_header(sequence tui, sequence app_title, sequence subtitle = "", sequence user_info = "admin@euphorix")`: Draws the top application header bar with subtitle and user info.
  * `public function draw_tabs(sequence tui, sequence tab_items, integer active_idx, integer x, integer y, integer w)`: Renders clickable module tabs (`{{label, action_id}, ...}`) with active highlight.
  * `public function draw_kpi_cards(sequence tui, sequence cards, integer x, integer y, integer total_w)`: Draws horizontal KPI stat cards with trend indicators (`↗`, `↘`).
  * `public function draw_table(sequence tui, sequence id, sequence headers, sequence rows, integer x, integer y, integer w, integer h, integer selected_idx = 1, integer scroll_top = 1)`: Renders an interactive fullscreen DataGrid with row selection, automatic viewport scrolling, row counter (`25/50`), and TUI scrollbar (`▲`, `█`, `░`, `▼`).
  * `public function draw_input(sequence tui, sequence id, sequence label_text, sequence val, integer x, integer y, integer field_w, sequence bg = "")`: Places a native text input control directly aligned to the TUI grid.
  * `public function draw_numinput(sequence tui, sequence id, sequence label_text, object val, integer nk = 2, sequence currency_sym = "€", integer x = 1, integer y = 1, integer field_w = 16, sequence bg = "")`: Places a commercial numeric input with DIN 5008 formatting and decimal precision.
  * `public function draw_dateinput(sequence tui, sequence id, sequence label_text, sequence val, integer x, integer y, integer field_w = 14, sequence bg = "")`: Places a date field with optional TUI calendar popup trigger.
  * `public function draw_timeinput(sequence tui, sequence id, sequence label_text, sequence val, integer x, integer y, integer field_w = 10, sequence bg = "")`: Places a time input field in the TUI form.
  * `public function draw_textarea(sequence tui, sequence id, sequence label_text, sequence lines, integer x, integer y, integer w, integer h, sequence bg = "")`: Places a framed multiline textarea control within TUI coordinates.
  * `public function draw_checkbox(sequence tui, sequence id, sequence label_text, integer is_checked, integer x, integer y, sequence bg = "")`: Draws a clickable checkbox (`[x]` / `[ ]`) with label.
  * `public function draw_combo(sequence tui, sequence id, sequence label_text, sequence current_val, integer x, integer y, integer w, sequence bg = "")`: Places a clickable dropdown/combobox control (`▼`).
  * `public function draw_button(sequence tui, sequence id, sequence label_text, integer x, integer y, sequence btn_style = "primary", integer w = 0, integer h = 1, sequence subtitle = "")`: Draws single-row (`h = 1`) or multi-row (`h = 3`) action buttons (`"primary"`, `"danger"`, `"accent"`, `"framed"`, `"muted"`, with optional shortcut subtitle).
  * `public function draw_barchart(sequence tui, sequence id, sequence title, sequence labels, sequence values, integer x, integer y, integer w, integer h)`: Draws a horizontal Unicode block bar chart (`█`) with automatic scaling.
  * `public function draw_image(sequence tui, sequence id, sequence src_url, integer x, integer y, integer w, integer h, sequence border_title = "", sequence object_fit = "contain")`: Embeds raster or vector graphics (JPEG, PNG, SVG, WebP) aligned pixel-accurately to TUI columns/rows.
  * `public function draw_modal(sequence tui, sequence id, sequence title, sequence lines, sequence buttons = {})`: Renders a floating modal dialog on an isolated 2nd screen layer (`vstui-modal-overlay`) without overwriting the underlying screen buffer.
  * `public function draw_toast(sequence tui, sequence text, sequence toast_type = "success")`: Displays a colored notification banner (`"success"`, `"warning"`, `"error"`, `"info"`).
  * `public function draw_calendar_modal(sequence tui, sequence target_field, integer year, integer month, integer selected_day = 0)`: Opens an interactive monthly calendar modal on the 2nd layer with month navigation plus *Today*, *Apply*, and *Cancel* buttons.
  * `public function draw_footer(sequence tui, sequence status_msg, sequence hint_text = "")`: Draws the full-width bottom status and shortcut hint bar.
  * `public function render_patch(sequence tui)`: Generates a compact, flicker-free HTML fragment (with no newline gaps) for reactive AJAX/fetch updates.
  * `public function render_page(sequence tui, sequence title = "Euphorix TUI Cockpit")`: Renders the complete self-contained `100vw × 100vh` HTML5/CSS/JS application page including keyboard, wheel-scroll, and form-data bridge (`collectFormData`).

---

### 2.8.9 Java Interoperability & Machine Memory

#### `std/java.e` (Namespace: `java`)

* **Purpose:** Java 25 interoperability bridge: dynamic JAR loading (`load_jar`, including custom Java/FFM library wrappers), class instantiation, cached static/instance method invocation, recursive `Sequence <-> List/Array/Map` conversion, explicit handle release (`free`), thread-local error diagnostics (`last_error`), and callback proxies.
* **Public Functions & Procedures (11):**
  * `public function load_jar(sequence jar_path)`: Loads a .jar archive into the runtime classpath dynamically.
  * `public function find_class(sequence class_name)`: Resolves a Java class by its fully-qualified name or simple name in java.lang.
  * `public function new_object(object class_or_name, sequence args = {})`: Instantiates a new Java object using the best matching constructor (cached).
  * `public function call_static(object class_or_name, sequence method_name, sequence args = {})`: Invokes a static method on a Java class.
  * `public function call_method(atom obj_handle, sequence method_name, sequence args = {})`: Invokes an instance method on a Java object handle.
  * `public function get_field(object target_or_class, sequence field_name)`: Retrieves the value of a public field from a class or object.
  * `public function set_field(object target_or_class, sequence field_name, object val)`: Sets the value of a public field on a class or object.
  * `public function to_string(atom obj_handle)`: Calls toString() on a Java object handle and returns the Euphoria string.
  * `public function create_listener(object interface_class_or_name, integer routine_id)`: Creates a dynamic proxy implementing a Java listener interface (e.g. ActionListener, WindowListener, Runnable) which routes method calls to a Euphoria routine.
  * `public function free(atom obj_handle)`: Releases a Java object handle from the VM registry so the JVM GC can reclaim the instance (prevents leaks in long-running servers and loops).
  * `public function last_error()`: Returns the last thread-local Java interop error message (with unwrapped exception cause) or `""` on success.

#### `std/machine.e` (Namespace: `machine`)

* **Purpose:** Streamlined 64-bit buffer memory helpers for the Java VM (`allocate`, `free`, string/pointer helpers; complements built-in `peek*`/`poke*`).
* **Public Functions & Procedures (11):**
  * `public function allocate(positive_int n, types:boolean cleanup = 0)`: Allocates a contiguous memory block in bytes.
  * `public function allocate_data(positive_int n, types:boolean cleanup = 0)`: Alias for `allocate`.
  * `public function allocate_string(sequence s, types:boolean cleanup = 0)`: Allocates a null-terminated string in memory.
  * `public function allocate_wstring(sequence s, types:boolean cleanup = 0)`: Allocates a null-terminated UTF-16 wide string in memory.
  * `public function allocate_pointer_array(sequence pointers, types:boolean cleanup = 0)`: Allocates a NULL-terminated 64-bit pointer array.
  * `public procedure free_pointer_array(atom pointers_array)`: Frees a NULL-terminated pointer array.
  * `public function allocate_string_pointer_array(object string_list, types:boolean cleanup = 0)`: Allocates a NULL-terminated array of strings in memory.
  * `public function peek_wstring(atom addr)`: Reads a null-terminated UTF-16 wide string from memory.
  * `public function poke_string(atom buffaddr, integer buffsize, sequence s)`: Stores a null-terminated string into a pre-allocated buffer.
  * `public function poke_wstring(atom buffaddr, integer buffsize, sequence s)`: Stores a null-terminated UTF-16 wide string into a pre-allocated buffer.
  * `public procedure free(object addr)`: Frees a previously allocated block (or sequence of blocks) of memory.

---

### 2.8.10 Modern Concurrency, Threads & Multitasking

#### `std/thread.e` (Namespace: `thread`)

* **Purpose:** High-scalability concurrency powered by Java 25 Virtual Threads: `spawn`, async/await futures (`async`, `await`, `await_all`), and sleep management.
* **Public Functions & Procedures (9):**
  * `public function spawn(integer routine_id, sequence args = {})`: Start an independent background task on a lightweight Java 25 Virtual Thread. Returns the unique thread ID (> 0).
  * `public function async(integer routine_id, sequence args = {})`: Run a function asynchronously in the background and return a Job / Future handle. The return value of the function can later be retrieved via `await`.
  * `public function await(atom job_id, atom timeout = -1)`: Wait for an asynchronous job to finish and return its result value. If `timeout` is negative (-1), waits indefinitely. If `timeout` is positive, returns "TIMEOUT" if not finished within that time.
  * `public function is_done(atom job_id)`: Check whether an asynchronous job has finished without blocking. Returns 1 if completed, 0 if still running.
  * `public function await_all(sequence job_ids, atom timeout = -1)`: Wait for a list of asynchronous jobs to complete and return a sequence of their results.
  * `public function join(atom thread_id, atom timeout = 0)`: Wait for an independent thread to terminate. Returns 1 if the thread has finished, 0 if timeout expired.
  * `public procedure sleep(atom seconds)`: Pause the current Virtual Thread non-blockingly for `seconds`. Other virtual threads continue running with zero performance degradation.
  * `public function current()`: Return the integer ID of the currently executing thread.
  * `public procedure cancel(atom job_or_thread_id)`: Cancel an active async job or interrupt a running virtual thread.

#### `std/channel.e` (Namespace: `channel`)

* **Purpose:** Go-style channels (CSP): thread-safe, blocking or non-blocking message queues for lock-free communication between concurrent threads.
* **Public Functions & Procedures (9):**
  * `public function new(integer capacity = 0)`: Create a new Channel. * `capacity = 0` creates an unbuffered rendezvous channel (synchronous handoff). * `capacity > 0` creates a buffered channel with the given queue size.
  * `public function send(atom ch, object val, atom timeout = -1)`: Send a value into the channel. Blocks until space is available or timeout expires.
  * `public function receive(atom ch, atom timeout = -1)`: Receive a message from the channel. Blocks until a message is available or timeout expires. Returns a 2-element sequence: `{status, value}` * `{1, val}`: Success * `{0, 0}`: Timeout * `{-1, 0}`: Channel is closed.
  * `public function read(atom ch, object default_val = 0, atom timeout = -1)`: Convenience wrapper: receives and returns the message value directly. Returns `default_val` if closed or timed out.
  * `public function try_send(atom ch, object val)`: Non-blocking send. Returns 1 if sent immediately, 0 if queue full, -1 if closed.
  * `public function try_receive(atom ch)`: Non-blocking receive. Returns `{status, value}` immediately.
  * `public procedure close(atom ch)`: Close a channel. Pending items can still be drained; subsequent sends will fail.
  * `public function size(atom ch)`: Return the current number of buffered items in the channel.
  * `public function is_closed(atom ch)`: Return 1 if the channel has been closed, 0 if open.

#### `std/task.e` (Namespace: `task`)

* **Purpose:** Classic cooperative multitasking: task creation, time slicing, scheduling priorities, and yielding controls.
* **Public Functions & Procedures (2):**
  * `public procedure task_delay(atom delaytime)`: Suspends a task for a short period, allowing other tasks to run in the meantime.
  * `public function create_thread(integer rid, sequence args = {})`: Start an independent Task running on a Java 25 Virtual Thread. Runs concurrently across CPU cores without blocking other tasks on I/O.

---

### 2.8.11 Error Handling, Testing & Utilities

#### `std/error.e` (Namespace: `error`)

* **Purpose:** Centralized error handling: controlled abnormal termination (`crash`), crash message log files, and custom crash callback hooks.
* **Public Functions & Procedures (5):**
  * `public procedure crash(sequence fmt, object data={})`: Crashes the running program and displays a formatted error message.
  * `public procedure crash_message(sequence msg)`: Specifies a final message to be displayed to your user, in the event that Euphoria has to shut down your program due to an error.
  * `public procedure crash_file(sequence file_path)`: Specifies a file path name in place of `"ex.err"` where you want any diagnostic information to be written.
  * `public procedure warning_file(object file_path)`: Specifies a file path where to output warnings.
  * `public procedure crash_routine(integer func)`: Specifies a function to be called when an error takes place at run time.

#### `std/unittest.e` (Namespace: `unittest`)

* **Purpose:** Built-in unit testing framework: test assertions (`test_equal`, `test_true`, `test_false`), failure reporting, and summary statistics.
* **Public Functions & Procedures (12):**
  * `public procedure set_test_verbosity(atom verbosity)`: Set the amount of information that is returned about passed and failed tests.
  * `public procedure set_wait_on_summary(integer to_wait)`: Requests the test report to pause before exiting.
  * `public procedure set_accumulate_summary(integer accumulate)`: Requests the test report to save run stats in `"unittest.dat"` before exiting.
  * `public function set_test_abort(integer abort_test)`: Sets the behavior on test failure, and return previous value.
  * `public procedure test_report()`: Outputs the test report.
  * `public procedure test_equal(sequence name, object expected, object outcome)`: Records whether a test passes by comparing two values.
  * `public procedure test_not_equal(sequence name, object a, object b)`: Records whether a test passes by comparing two values.
  * `public procedure test_true(sequence name, object outcome)`: Records whether a test passes.
  * `public procedure assert(object name, object outcome)`: Records whether a test passes. If it fails, the program also fails.
  * `public procedure test_false(sequence name, object outcome)`: Records whether a test passes by comparing two values.
  * `public procedure test_fail(sequence name)`: Records that a test failed.
  * `public procedure test_pass(sequence name)`: Records that a test passed.

#### `std/utils.e` (Namespace: `utils`)

* **Purpose:** General language utilities: inline if function (`iif`), conditional expressions, and multi-variable assignment (`assign`).
* **Public Functions & Procedures (3):**
  * `public function iif(atom test, object ifTrue, object ifFalse)`: Used to embed an 'if' test inside an expression. `iif` stands for inline if or immediate if.
  * `public function assign(integer i1, object val1, integer i2 = 0, object val2 = 0, integer i3 = 0, object val3 = 0, integer i4 = 0, object val4 = 0, integer i5 = 0, object val5 = 0, integer i6 = 0, object val6 = 0, integer i7 = 0, object val7 = 0, integer i8 = 0, object val8 = 0, integer i9 = 0, object val9 = 0, integer i10 = 0, object val10 = 0)`: Assigns multiple target variables in a single compact call.
  * `public function iff(atom test, object ifTrue, object ifFalse)`: @nodoc@.

---

### 2.8.12 Enterprise Extensions & System Info

#### `std/csv.e` (Namespace: `csv`)

* **Purpose:** RFC 4180 compliant CSV Engine: Parse and serialize tabular data with customizable delimiters (comma, semicolon, tab), automatic quote escaping (`""`), newline preservation, and UTF-8 encoding.
* **Public Functions & Procedures (5):**
  * `public function format_field(object val, integer delimiter = ',', integer quote_all = 0)`: Formats an individual value conforming to RFC 4180 with auto-quoting.
  * `public function to_csv(sequence headers, sequence rows, integer delimiter = ',', integer quote_all = 0)`: Converts headers and rows to a complete CSV string.
  * `public function parse(sequence csv_text, integer delimiter = ',')`: Parses CSV text into row and column sequences (`{ {col1, col2, ...}, ... }`).
  * `public function write_file(sequence filepath, sequence headers, sequence rows, integer delimiter = ',', integer quote_all = 0)`: Writes tabular data to a CSV file.
  * `public function read_file(sequence filepath, integer delimiter = ',', integer has_header = 1)`: Reads a CSV file and returns `{headers, rows}`.

#### `std/excel.e` (Namespace: `excel`)

* **Purpose:** Native Microsoft Excel (.xlsx) OpenXML Engine: Generates and reads modern `.xlsx` workbooks directly using Java 25 standard runtime zip & xml engine—zero external dependencies or POI needed.
* **Public Functions & Procedures (3):**
  * `public function write_file(sequence filepath, sequence headers, sequence rows, sequence sheet_name = "Tabelle1")`: Creates a valid `.xlsx` spreadsheet with styled headers and typed numbers.
  * `public function export_table(sequence filepath, sequence headers, sequence rows, sequence sheet_name = "Export")`: Convenient export helper for SQL queries and UI grids.
  * `public function read_file(sequence filepath)`: Reads an `.xlsx` workbook and extracts table rows and cells (`{1, rows}`).

#### `std/pdf_report.e` (Namespace: `pdf_report`)

* **Purpose:** Native Business PDF Engine: Generates standard PDF 1.4 reports, invoices, summaries, and data tables with corporate headers, metadata cards, zebra striping, and automatic multi-page layout.
* **Public Functions & Procedures (2):**
  * `public function create_report(sequence filepath, sequence title, sequence metadata, sequence headers, sequence rows, sequence options = {})`: Generates a professional multi-page PDF business report.
  * `public function export_table(sequence filepath, sequence title, sequence headers, sequence rows)`: Quick PDF export for tabular data.

#### `std/auth.e` (Namespace: `auth`)

* **Purpose:** Enterprise Security & Authentication Module: PBKDF2 password hashing (65,536 iterations with salt), constant-time verification, JSON Web Tokens (JWT HS256), and cryptographic random tokens.
* **Public Functions & Procedures (5):**
  * `public function hash_password(sequence password, sequence salt = "")`: Computes a PBKDF2-HMAC-SHA256 password hash.
  * `public function verify_password(sequence password, sequence hash_str)`: Verifies plaintext password against stored hash in constant time (protecting against timing attacks).
  * `public function random_token(integer byte_count = 32)`: Generates a cryptographically secure random token in hex format.
  * `public function create_jwt(sequence payload, sequence secret_key, integer expiry_secs = 3600)`: Creates a signed JWT with HS256 signature and expiration (`exp`).
  * `public function verify_jwt(sequence token, sequence secret_key)`: Cryptographically verifies JWT signature and expiration, returning `{1, payload_json}`.

#### `std/session.e` (Namespace: `session`)

* **Purpose:** HTTP Session Management for intranet and web applications: In-memory session store, automatic `Set-Cookie` header generation, and session lifetime tracking.
* **Public Functions & Procedures (7):**
  * `public function extract_sid(sequence cookie_header, sequence cookie_name = "EUI_SESSION")`: Extracts session ID from incoming `Cookie` header.
  * `public function start(sequence cookie_str = "", sequence cookie_name = "EUI_SESSION")`: Resumes existing or creates new session (`{sid, is_new}`).
  * `public procedure set(sequence sid, sequence key, object val)`: Stores a key-value attribute in the session.
  * `public function get(sequence sid, sequence key, object default_val = {})`: Retrieves an attribute value from the session.
  * `public function has(sequence sid, sequence key)`: Checks if a key exists in the session.
  * `public procedure destroy(sequence sid)`: Terminates and cleans up an active session.
  * `public function cookie_header(sequence sid, integer max_age = 86400, sequence cookie_name = "EUI_SESSION", sequence path = "/", integer http_only = 1)`: Generates `Set-Cookie` header string.

#### `std/cron.e` (Namespace: `cron`)

* **Purpose:** Built-in Task Scheduler: Executes recurring background tasks (interval timers or daily wall-clock schedules) on lightweight Java 25 Virtual Threads.
* **Public Functions & Procedures (6):**
  * `public function schedule_interval(sequence name, atom interval_seconds, integer routine_id, sequence args = {})`: Registers interval task.
  * `public function schedule_daily(sequence name, integer hour, integer minute, integer routine_id, sequence args = {})`: Registers daily task at HH:MM.
  * `public procedure start()`: Starts background scheduler thread.
  * `public procedure stop()`: Stops background scheduler.
  * `public function list_jobs()`: Returns list of registered jobs.
  * `public function trigger_now(sequence name)`: Manually triggers a scheduled job immediately.

#### `std/sse.e` (Namespace: `sse`)

* **Purpose:** Server-Sent Events (SSE) Streaming Engine: Formats W3C-compliant `text/event-stream` message frames for browser live-push without WebSocket complexity.
* **Public Functions & Procedures (2):**
  * `public function event(sequence event_name, sequence data, sequence id = "", integer retry_ms = 0)`: Formats an SSE message frame.
  * `public function headers()`: Returns standard HTTP headers for SSE streaming connection.

#### `euphoria/info.e` (Namespace: `info`)

* **Purpose:** Compiler and interpreter runtime metadata: VM version numbers, patch release, target platform name, and machine bit-width.
* **Public Functions & Procedures (17):**
  * `public function platform_name()`: Get the platform name.
  * `public function arch_bits()`: Get the native architecture word size.
  * `public function version()`: Get the version, as an integer, of the host Euphoria.
  * `public function version_major()`: Get the major version of the host Euphoria.
  * `public function version_minor()`: Get the minor version of the hosting Euphoria.
  * `public function version_patch()`: Get the patch version of the hosting Euphoria.
  * `public function version_node(integer full = 0, integer n = 12)`: Get the source code node id of the hosting Euphoria.
  * `public function version_revision()`: Get the source code revision of the hosting Euphoria.
  * `public function version_date(integer full = 0)`: Get the compilation date of the hosting Euphoria.
  * `public function version_type()`: Get the type version of the hosting Euphoria.
  * `public function version_string(integer full = 0)`: Get a normal version string.
  * `public function version_string_short()`: Get a short version string.
  * `public function version_string_long(integer full = 0)`: Get a long version string.
  * `public function euphoria_copyright()`: Get the copyright statement for Euphoria.
  * `public function pcre_copyright()`: Get the copyright statement for PCRE.
  * `public function all_copyrights()`: Get all copyrights associated with this version of Euphoria.
  * `public function start_time()`: Euphoria start time. This time represents the time Euphoria itself started. This time is recorded before any of the users code is opened, parsed or executed. It can provide accurate timing information as to how long it takes for your application to go from start time to usable time.

---

### 2.8.13 Artificial Intelligence, MCP, LLM & RAG

#### `std/mcp.e` (Namespace: `mcp`)

* **Purpose:** Model Context Protocol (MCP, specification 2024-11-05): Exposes Euphorix programs as MCP servers to modern AI assistants (Claude Desktop, Antigravity, Cursor) or controls external tools as an autonomous MCP client over `stdio` (subprocesses) or HTTP with Server-Sent Events (SSE).
* **Public Functions & Procedures (10):**
  * `public function server_create(sequence name, sequence version, sequence capabilities = {})`: Creates a new MCP server instance with name, version, and declared capabilities.
  * `public function server_register_tool(sequence srv, sequence name, sequence description, sequence parameters, integer routine_id)`: Registers an executable tool with JSON Schema parameters and handler callback.
  * `public procedure server_run_stdio(sequence srv)`: Runs the server in `stdio` mode (standard input/output) for integration with AI desktop clients and CLI agents.
  * `public procedure server_run_http(sequence srv, integer port = 8085)`: Runs the MCP server as a lightweight HTTP/SSE service on the specified port.
  * `public function client_stdio(sequence command_line)`: Spawns an MCP server subprocess over `stdio` and returns `{1, client}`.
  * `public function client_http(sequence base_url)`: Connects an MCP client to a remote MCP server via HTTP/SSE.
  * `public function client_init(sequence cli, sequence client_name = "Euphorix-Client", sequence client_version = "1.0.0")`: Performs protocol handshake (`initialize` and `notifications/initialized`).
  * `public function client_list_tools(sequence cli)`: Retrieves the list of available tools from the server (`{1, tools_list, updated_cli}`).
  * `public function client_call_tool(sequence cli, sequence name, sequence arguments = {})`: Executes a registered tool on the server and returns the text result (`{1, result_text, raw_json, updated_cli}`).
  * `public procedure client_close(sequence cli)`: Closes the connection to the MCP server and cleanly terminates subprocess streams.

#### `std/llm.e` (Namespace: `llm`)

* **Purpose:** Universal client for Large Language Models (LLMs) and semantic vector embeddings. Supports 100% offline operation (deterministic mock engine), local Ollama (`/api/chat`, `/api/embeddings`), OpenAI (`gpt-4o-mini`, `/chat/completions`), and Anthropic Claude (`/v1/messages`).
* **Public Functions & Procedures (5):**
  * `public function client(integer provider, sequence options = {})`: Initializes an LLM client for `PROVIDER_MOCK`, `PROVIDER_OLLAMA`, `PROVIDER_OPENAI`, or `PROVIDER_ANTHROPIC`.
  * `public function complete(sequence cli, sequence prompt, sequence options = {})`: Sends a prompt to the model and returns the generated text (`{1, text, raw}`).
  * `public function chat(sequence cli, sequence messages, sequence options = {})`: Conducts a multi-turn chat conversation (`{role, content}`) with customizable `temperature` and `max_tokens`.
  * `public function embed(sequence cli, sequence text_str, sequence options = {})`: Computes a normalized vector (64-dim TF-IDF feature vector in mock mode or high-dimensional dense embeddings via Ollama/OpenAI).
  * `public function cosine_similarity(sequence vec_a, sequence vec_b)`: Computes the cosine similarity between two vectors from 0.0 (orthogonal) to 1.0 (identical).

#### `std/rag.e` (Namespace: `rag`)

* **Purpose:** Retrieval-Augmented Generation (RAG) engine: Hybrid search over documents and enterprise handbooks using SQLite Full-Text Search (FTS5 / BM25) and Cosine vector similarity, augmenting LLM prompts with relevant context chunks and producing verifiable citations.
* **Public Functions & Procedures (10):**
  * `public function create_kb(sequence name, sequence llm_client, sequence db_path = ":memory:")`: Creates a new RAG knowledge base with SQLite FTS5 tables and vector storage.
  * `public procedure close_kb(sequence kb)`: Closes the knowledge base and releases all SQLite resources.
  * `public function chunk_text(sequence text_str, integer target_size = 500, integer overlap = 100)`: Chunks text intelligently across paragraph and sentence boundaries with configurable overlap.
  * `public function add_document(sequence kb, sequence doc_id, sequence title, sequence content, sequence metadata = {})`: Chunks a document, generates embeddings, and indexes it into SQLite FTS5.
  * `public function add_text(sequence kb, sequence doc_id, sequence title, sequence chunk_text, integer chunk_index, sequence metadata = {})`: Inserts a single pre-processed text chunk into the knowledge base.
  * `public function retrieve(sequence kb, sequence query, integer top_k = 3, sequence mode = "hybrid")`: Executes hybrid retrieval (BM25 + Cosine similarity via Reciprocal Rank Fusion) and returns top chunks.
  * `public function ask(sequence kb, sequence query, sequence options = {})`: Executes the full RAG pipeline (retrieval, prompt augmentation, LLM generation, and source attribution).
  * `public function answer(sequence rag_result)`: Extracts the generated text from an `ask()` result.
  * `public function sources(sequence rag_result)`: Extracts the list of cited sources with title, chunk index, and relevance score.
  * `public function format_sources(sequence rag_result)`: Formats citations into a clean, human-readable list.

---

## 3. Java Interoperability & JAR Integration (`std/java.e`)

The `std/java.e` module provides bidirectional access to the Java 25 ecosystem and external JAR files.

### 3.1 Loading External JAR Files (`java:load_jar`)

```euphoria
include std/java.e as java

integer ok = java:load_jar("lib/my_custom_library.jar")
if not ok then
    puts(2, "Error: Could not load JAR file!\n")
end if
```

---

### 3.2 Class Resolution & Object Instantiation

* **`java:find_class(sequence class_name) -> atom`**  
  Resolves class handle (`Class<?>`) by fully-qualified name:
  ```euphoria
  atom cls_calc = java:find_class("com.example.Calculator")
  ```
* **`java:new_object(object class_or_name, sequence args = {}) -> atom`**  
  Instantiates an object using reflection and constructor resolution:
  ```euphoria
  atom sb = java:new_object("java.lang.StringBuilder", {"Initial text: "})
  atom list = java:new_object("java.util.ArrayList", {})
  ```

---

### 3.3 Method Invocation (Static & Instance)

* **`java:call_method(atom handle, sequence method_name, sequence args = {}) -> object`**  
  Calls an instance method:
  ```euphoria
  java:call_method(sb, "append", {123})
  java:call_method(sb, "append", {" EUR"})
  sequence text = java:to_string(sb)   -- "Initial text: 123 EUR"
  ```
* **`java:call_static(object class_or_name, sequence method_name, sequence args = {}) -> object`**  
  Calls a static method:
  ```euphoria
  atom now = java:call_static("java.lang.System", "currentTimeMillis", {})
  atom root = java:call_static("java.lang.Math", "sqrt", {144.0})   -- 12.0
  atom max_val = java:call_static("java.lang.Math", "max", {10, 25}) -- 25
  ```

---

### 3.4 Reading and Writing Fields

* **`java:get_field(atom obj_or_class, sequence field_name) -> object`**
* **`java:set_field(atom obj_or_class, sequence field_name, object value)`**

```euphoria
atom max_int = java:get_field("java.lang.Integer", "MAX_VALUE")
atom pi = java:get_field("java.lang.Math", "PI")
```

---

### 3.5 Automatic Type Matching & Conversions

The interop bridge scores available overloads and translates types automatically:

| Euphoria Type | Java Types |
|---|---|
| `integer` | `int`, `Integer`, `long`, `Long`, `short`, `byte`, `boolean` (`!= 0`) |
| `atom` (Float) | `double`, `Double`, `float`, `Float` |
| `sequence` (String) | `java.lang.String`, `java.lang.CharSequence` (UTF-8) |
| `sequence` (Numbers) | `byte[]`, `int[]`, `long[]`, `double[]` |
| `sequence` (Lists/Objects) | `java.util.List<?>`, `java.util.Collection<?>`, `java.lang.String[]`, `java.lang.Object[]` (recursive) |
| `sequence` (Key/Value pairs) | `java.util.Map<String, Object>` |
| Handle (`atom > 0`) | Java instance reference |
| `0` | `null` |

*Reflection Caching:* Resolved methods and constructors are cached per `(Class, name, argShape)` in a `ConcurrentHashMap`, avoiding repeated `Class.getMethods()` scans across calls.

---

### 3.5a Handle Release (`java:free`) & Error Diagnostics (`java:last_error`)

Long-running servers and loops can explicitly release Java object handles and inspect unwrapped Java exceptions:

```euphoria
include std/java.e as java

atom sb = java:new_object("java.lang.StringBuilder", {"Hello"})
java:call_method(sb, "append", {" World"})
sequence s = java:to_string(sb)
java:free(sb)   -- remove handle from OBJECT_REGISTRY so GC can reclaim it

atom bad = java:call_static("java.lang.Integer", "parseInt", {"not-a-number"})
sequence err = java:last_error()   -- "NumberFormatException: For input string: \"not-a-number\""
```

---

### 3.6 Event Listeners & Callbacks (`java:create_listener`)

Using **`java:create_listener(sequence interface_name, integer routine_id)`**, the runtime creates a dynamic `java.lang.reflect.Proxy` directing Java events back to an OpenEuphoria routine:

```euphoria
procedure on_button_click(atom sender)
    puts(1, "Button clicked!\n")
end procedure

atom listener = java:create_listener("java.awt.event.ActionListener", routine_id("on_button_click"))
java:call_method(btn, "addActionListener", {listener})
```
*Identity preservation:* The `sender` parameter in callbacks matches the exact atom handle of the triggering widget (`sender = btn`).

---

### 3.7 Subprocess Streaming Pipes with Virtual Threads

Subprocesses execute asynchronously via virtual threads:

```euphoria
atom pipe = java:pipe_open("uname -a", java:PIPE_READ)
sequence line = java:pipe_read_line(pipe)
puts(1, "Kernel: " & line & "\n")
java:pipe_close(pipe)
```

---

## 4. Standalone Hybrid HTTP/HTTPS + ESP Web Server (`euphorix-httpd`) & Project Leyden AOT Cache

With Swing/`java.desktop` removed, Euphorix runs as a **100 % headless server, web, and CLI platform** with a built-in production web server (`eu.HttpdServer`).

### 4.1 Configuration via `httpd.json` & CLI Flags
```bash
# Generate sample configuration:
./euphorix-httpd --init-config httpd.json

# Run demo (HTTP :8080, HTTPS :8443 self-signed, on-the-fly ESP):
./euphorix-httpd demo/httpd/httpd.json

# Or via the 42 MB standalone binary (no Java required):
./euphorix-standalone --serve demo/httpd/httpd.json
```
Static assets stream directly in Java 25 Loom Virtual Threads with `ETag`/`304`, `HEAD`, byte `Range` (`206`), `gzip`, and strict path-traversal/dotfile protection. Dynamic `*.esp` pages execute concurrently via a pooled in-process VM bridge (supporting clean URLs and full Euphorix JSP mode).

### 4.2 HTTPS with Zero-Downtime Certificate Hot-Reload & Multi-Domain SNI
* Supports **PEM certificate chains (`fullchain.pem` + `privkey.pem`)**, **PKCS#12/JKS**, and **auto self-signed dev mode** (`--self-signed`).
* **Zero-Downtime Hot-Reload:** Monitors cert/key files (`tls.reload_interval_seconds`, default 10 s) and atomically swaps the active `X509ExtendedKeyManager` without restarting (ideal for Certbot/Let's Encrypt).
* **Multi-Domain Virtual Hosts & SNI (`vhosts`):** Routes by `Host` header to separate webroots and serves per-domain TLS certificates via SNI on port 443.
* **HTTP → HTTPS 301 Redirect (`--redirect-https`):** Automatic redirection plus HSTS header.

### 4.3 Streaming Reverse Proxy, PBKDF2 Basic Auth, Rate Limiting & CIDR IP ACLs
* **Streaming Reverse Proxy (`proxies`):** Longest-prefix forwarding with `strip_prefix`, `X-Forwarded-*`, live SSE/LLM streaming (`ofInputStream`), and `502`/`504` handling.
* **Basic Auth (`auth`):** Path-based protection with PBKDF2-HMAC-SHA256 (`./euphorix-httpd --hash-password "secret"`, compatible with `std/auth.e`); exposes `<%= auth_user %>` to ESP pages.
* **Rate Limiting (`rate_limit`):** Per-IP token bucket (`429 Too Many Requests` + `Retry-After`).
* **CIDR IP ACLs (`access`):** Global and per-path IPv4/IPv6 allow/deny subnets.
* **Rotating Access Logs (`access_log_file`):** Size-based log rotation for long-running `systemd` deployments.

### 4.4 ESP Response Control (Cookies, Redirects, Status) & Multipart File Uploads
Every `.esp` page (in-process and full JSP mode) can directly control HTTP responses via `esp:set_status`, `esp:set_content_type`, `esp:set_header`, `esp:set_cookie`, `esp:delete_cookie`, and `esp:redirect`. `multipart/form-data` uploads are exposed under `files` (`filename`, `content_type`, `size`, `temp_path`) and auto-cleaned after the request completes.

### 4.5 JDK 25 Project Leyden AOT Cache (`make aot`)
`make aot` (automatically part of `make java`) trains `euphorix.aot` and `runtime.aot` via `tools/aot_train.ex` (JEP 514/515), reducing cold start latency by **50–62 %** (~**120–130 ms**) across `euphorix`, `euphorix-rt`, `euphorix-httpd`, and `euphorix-standalone` (which creates a local AOT cache automatically upon first extraction). Disable on demand with `EUPHORIX_NO_AOT=1`.

---

## 5. UTF-8 String Processing (`std/utf8.e` & VM Engine)

### 5.1 Comprehensive UTF-8 Integration in Java 25 Interpreter
1. **Source String Literals**:
   Source files read as UTF-8. Non-ASCII characters (`c > 127`, e.g. `ä`, `ö`, `ü`, `ß`, `€`) encode as UTF-8 multi-byte sequences in the constant pool (`"ü"` $\rightarrow$ `{195, 188}`).
2. **Robust Decoding in `Value.toUtf8String()`**:
   When passed to Java (Swing, JDBC, HTTP, JSON), byte sequences decode losslessly. Malformed bytes fall back to ISO-8859-1, preventing replacement character corruption (`\uFFFD`).

### 5.2 Exact Unicode Operations (`std/utf8.e`)
* `utf8:len(s)`: Total Unicode codepoints.
* `utf8:slice(s, start_cp, end_cp)`: Slices by character position rather than byte index.
* `utf8:upper(s)` / `utf8:lower(s)`: Full Unicode case mapping.
* `utf8:to_codepoints(s)` / `utf8:from_codepoints(cps)`: Translates to and from 32-bit codepoint integers.

---

## 6. JSON & RFC 9535 JSONPath (`std/json.e`)

### 6.1 JSON Parsing & Serialization (`std/json.e`)
Powered by **Jackson Databind**:
* High-speed parsing and serialization (`json:parse`, `json:stringify`, `json:pretty`).
* Seamless interoperability with database query results (`sqlite:query_assoc`, `pgsql:query_assoc`).

### 6.2 RFC 9535 JSONPath Engine with Path Queries
* **RFC 9535 JSONPath**: Evaluates complex path expressions with filters:
  ```euphoria
  sequence r = json:path_query(doc, "$.store.book[?(@.price < 10)].title")
  ```

---

## 7. JSON-Schema Draft 2020-12 (`std/json_schema.e`)

### 7.1 Declarative Schema Validation (Draft 2020-12)
Validates structures against **Draft 2020-12**:
* `json_schema:validate(data, schema) -> sequence`: Returns `{valid, error_list}`.
* `json_schema:is_valid(data, schema) -> integer`: Boolean validation (`1` or `0`).

---

## 8. Document & Tabular Formats: XML, CSV, Excel & PDF (`std/xml.e`, `std/csv.e`, `std/excel.e`, `std/pdf_report.e`)

Euphorix includes robust built-in modules for creating, processing, and exchanging structured documents, spreadsheets, and business reports completely autonomously without external libraries.

### 8.1 XML DOM, W3C XPath 1.0 & XSD Validation (`std/xml.e`)

Powered by JDK XML modules (`javax.xml.parsers`, `javax.xml.xpath`, `javax.xml.validation`):
* **DOM**: `xml:parse(xml_str)`, `xml:stringify(node)`, `xml:element()`, `xml:tag()`, `xml:text()`, `xml:attr()`.
* **W3C XPath 1.0**: `xml:xpath(doc, "//catalog/book[@id='B1']/title")` or scalar aggregations `xml:xpath(doc, "sum(//price)")`.
* **XSD Schema Validation**: `xml:validate_xsd(doc, xsd_str)`.

### 8.2 RFC 4180 High-Performance CSV Engine (`std/csv.e`)

The `std/csv.e` module ensures strict compliance with RFC 4180 while maximizing I/O performance:

* `csv:write_file(sequence filepath, sequence headers, sequence rows, integer delimiter = ',', integer quote_all = 0)`: Writes tabular data to a CSV file.
* `csv:read_file(sequence filepath, integer delimiter = ',', integer has_header = 1)`: Reads a CSV file and returns `{headers, rows}`.
* `csv:to_csv(sequence headers, sequence rows, integer delimiter = ',', integer quote_all = 0)`: Converts in-memory sequences into a standard CSV string.
* `csv:parse(sequence csv_text, integer delimiter = ',')`: Parses CSV content into nested sequences of rows and fields.
* `csv:format_field(object val, integer delimiter = ',', integer quote_all = 0)`: Formats an individual field value with automatic quote escaping (`"` to `""`).

Supports configurable delimiters (comma `,`, semicolon `;`, tab `\t` for TSV, pipe `|`) and multi-line quoted values.

### 8.3 Native Microsoft Excel OpenXML Engine (`std/excel.e`)

The `std/excel.e` module implements a native OpenXML engine (OOXML / `.xlsx`) that writes and reads modern workbook files directly on the Java 25 VM runtime. No external software or third-party dependencies (such as Apache POI) are required. The generated spreadsheets open cleanly in Microsoft Excel (2007–2024 / 365), LibreOffice Calc, Apple Numbers, and Google Sheets.

* `excel:write_file(sequence filepath, sequence headers, sequence rows, sequence sheet_name = "Sheet1")`: Writes a complete, formatted `.xlsx` workbook.
  * Automatically distinguishes integers, floating-point numbers, and UTF-8 strings.
  * Automatically formats header rows with corporate blue styling (`#365F91`), white bold typography, and centered alignment.
  * Assembles the complete Open Packaging Convention (OPC) package (`[Content_Types].xml`, `_rels/.rels`, `xl/workbook.xml`, `xl/styles.xml`, `xl/worksheets/sheet1.xml`).
* `excel:read_file(sequence filepath)`: Reads an existing `.xlsx` file, extracts shared strings, and returns `{status, rows}` where each row contains cell values.
* `excel:export_table(filepath, headers, rows, sheet_name)`: Convenience function for database queries and reports.

```euphoria
include std/excel.e as excel

sequence headers = {"CustomerID", "Company", "City", "Revenue"}
sequence rows = {
    {1001, "Mueller Engineering", "Munich", 84500.50},
    {1002, "Schmidt IT Consulting", "Berlin", 42300.00}
}
excel:write_file("customers.xlsx", headers, rows, "CustomerList")
```

### 8.4 Standard PDF 1.4 Business Report Generator (`std/pdf_report.e`)

`std/pdf_report.e` generates publication-ready PDF business reports complying with the standard PDF 1.4 specification directly from Euphoria sequences:

* `pdf_report:create_report(filepath, title, metadata, headers, rows, options = {})`:
  * **Header Banner:** Polished color title bar displaying document title and generation timestamp.
  * **Metadata Card:** Key-value summary cards (e.g. Account, Period, Status).
  * **Data Table:** Dynamic column width calculation, dark headers, and alternating zebra striping.
  * **Number Formatting:** Right-aligned numerical columns for financial accuracy.
  * **Pagination:** Automatic footer with page numbering ("Page X of Y").
* `pdf_report:export_table(filepath, title, headers, rows)`: Quick tabular export without metadata cards.

A complete runnable example demonstrating CSV, Excel, and PDF reporting is available in [examples/09_excel_und_csv_demo.ex](file:///home/volkix/prj/intpret/examples/09_excel_und_csv_demo.ex).

---

## 9. SQL Databases: SQLite 3 (`std/sqlite.e`) & PostgreSQL (`std/pgsql.e`)

### 9.1 Embedded SQLite 3 Database (`std/sqlite.e`)
Embedded SQLite engine accessed via JDBC supporting file databases and `:memory:` mode.

### 9.2 Enterprise PostgreSQL Database (`std/pgsql.e`)
Enterprise-grade PostgreSQL connectivity with connection pooling, transactions, and SSL.

Both modules share an **identical unified API** via JDBC:

| Function | SQLite 3 (`std/sqlite.e`) | PostgreSQL (`std/pgsql.e`) |
|---|---|---|
| Connect | `sqlite:open("data.db")` | `pgsql:open("postgresql://user:pass@host:5432/db")` |
| Close | `sqlite:close(db)` | `pgsql:close(db)` |
| DDL/DML | `sqlite:exec(db, sql, params)` | `pgsql:exec(db, sql, params)` |
| SELECT (Rows) | `sqlite:query(db, sql, params)` | `pgsql:query(db, sql, params)` |
| SELECT (JSON Objects) | `sqlite:query_assoc(db, sql, params)` | `pgsql:query_assoc(db, sql, params)` |
| Scalar Value | `sqlite:query_value(db, sql, params)` | `pgsql:query_value(db, sql, params)` |
| Transactions | `sqlite:begin`, `commit`, `rollback` | `pgsql:begin`, `commit`, `rollback` |

---

## 10. Web Servers, Microservices, Security & Realtime (`std/http.e`, `std/auth.e`, `std/session.e`, `std/sse.e`)

Euphorix delivers a complete web service and microservice stack featuring an asynchronous client, embedded high-concurrency HTTP server, enterprise cryptographic tools, session management, and live event streaming.

### 10.1 HTTP & HTTPS Client (`std/http.e`)

Built on the modern Java 25 `HttpClient`:
* `http:get(url, headers = {})`, `http:post(url, body, headers = {})`, `http:post_json(url, json_data, headers = {})`, `http:put`, `http:delete_req`, `http:request`.
* Automatic TLS certificate validation, timeouts, custom headers, and transparent HTTP/2 multiplexing.

### 10.2 Embedded Web Server & REST Routing (`std/http.e`)

Lightweight, high-density HTTP server utilizing Java 25 Virtual Threads—each connection runs concurrently without thread pool exhaustion:
* `http:server_create(port)`: Creates a server instance on the specified port.
* `http:route(srv, method, path, handler_rid)`: Registers route handlers (`GET`, `POST`, `PUT`, `DELETE`, or `*`).
* `http:response_json(status, body)`: Convenience helper for sending formatted JSON responses.
* `http:server_background(srv)`: Runs the server asynchronously in the background.

### 10.3 Enterprise Security: PBKDF2 & JWT HS256 (`std/auth.e`)

For secure web APIs and account credentials, `std/auth.e` implements industry-standard cryptography:

* **Secure Password Hashing (PBKDF2)**:
  * 65,536 iterations of HMAC-SHA256 with a 16-byte random salt (`SecureRandom`).
  * `auth:hash_password(password)`: Generates formatted hashes (`pbkdf2:sha256:65536:<salt>:<hash>`).
  * `auth:verify_password(password, hash_str)`: Verifies passwords in constant time (`MessageDigest.isEqual`), mitigating side-channel timing attacks.
* **JSON Web Tokens (JWT)**:
  * RFC 7519 compliant tokens signed using HMAC-SHA256 (HS256).
  * `auth:create_jwt(payload_json, secret_key, expiry_secs = 3600)`: Issues signed JWT tokens with automatic `exp` expiration claim.
  * `auth:verify_jwt(token, secret_key)`: Validates cryptographic signature and token expiry. Returns `{1, payload_json}` or `{0, "error"}`.
* **Cryptographic Random Tokens**:
  * `auth:random_token(byte_count = 32)`: Generates high-entropy hexadecimal tokens for CSRF mitigation and API authentication keys.

```euphoria
include std/auth.e as auth

sequence token = auth:create_jwt(`{"user":"admin","role":"root"}`, "secret", 3600)
sequence res = auth:verify_jwt(token, "secret")
```

### 10.4 HTTP Session & Cookie Management (`std/session.e`)

The `std/session.e` module manages stateful server sessions with configurable TTL (Time-To-Live):

* `session:start(cookie_header, cookie_name = "EUI_SESSION")`: Recovers an existing session ID or initializes a new session (`{sid, is_new}`).
* `session:set(sid, key, val)` & `session:get(sid, key, default_val)`: Stores and retrieves arbitrary Euphoria values.
* `session:destroy(sid)`: Terminates the session and frees memory.
* `session:cookie_header(sid, max_age, cookie_name, path, http_only)`: Produces standardized `Set-Cookie` response headers enforced with `HttpOnly`, `SameSite=Lax`, and `Path=/`.

A complete code example is available in [examples/10_auth_jwt_und_session_demo.ex](file:///home/volkix/prj/intpret/examples/10_auth_jwt_und_session_demo.ex).

### 10.5 Realtime Server-Sent Events (SSE) Push (`std/sse.e`)

Server-Sent Events allow unidirectional streaming of telemetry, live updates, or real-time metrics directly to browser clients:

* `sse:event(event_name, data, id = "")`: Formats W3C-standard SSE messages (`event: ...\ndata: ...\nid: ...\n\n`).
* `sse:message(data)`: Plain data message frame.
* `sse:comment(text)`: Comment frame for keep-alive heartbeats to prevent proxy timeouts.
* `sse:headers()`: Streaming HTTP headers (`text/event-stream`, `no-cache`, `keep-alive`).

---

## 11. Dual-Stack Networking & Sockets (`std/socket.e` & `std/net/dns.e`)

### 11.1 Dual-Stack IPv4 & IPv6 Sockets (`std/socket.e`)
NIO socket channels supporting IPv4 and IPv6:
* `sockets:tcp_connect(host, port, timeout_ms)`
* `sockets:tcp_listen(port, bind_addr, backlog)`
* `sockets:tcp_accept(srv_sock, timeout_ms)`
* `sockets:send_all(sock, data)`
* `sockets:recv_line(sock)`

### 11.2 DNS Name Resolution & URLs (`std/net/dns.e`, `std/net/url.e`)
Host name resolution and RFC 3986 compliant URL parsing.

---

## 12. Demos, Examples & Execution

### 12.1 Overview of Practical Demos
Example applications reside in `demo/` and `examples/`:

### 12.2 Running Demonstration Programs

```bash
# 1. Run interactive Desktop GUI (Swing / FlatLaf)
./euphorix demo/gui_demo.ex

# 2. REST API Microservice with SQLite & Schema validation
./euphorix examples/05_rest_api_microservice.ex

# 3. Database integration tests (SQLite & PostgreSQL)
./euphorix examples/04_sqlite_datenbank.ex
./euphorix examples/06_postgresql_datenbank.ex

# 4. XML, XPath & XSD validation
./euphorix examples/03_xml_xpath_xsd.ex

# 5. SAP UI5 Web Components Cockpit
./euphorix examples/07_sapui5_webcomponents_demo.ex

# 6. Self-Contained Web-UI Suite (VS-UI) & DataGrid
./euphorix examples/08_vsui_cockpit_demo.ex
./euphorix demo/vsui_demo.ex

# 7. Excel (.xlsx), CSV & PDF Business Reporting
./euphorix examples/09_excel_und_csv_demo.ex

# 8. Enterprise Security: Auth, PBKDF2, JWT & HTTP Sessions
./euphorix examples/10_auth_jwt_und_session_demo.ex

# 9. VSUI: Form Validation, Drag & Drop Upload & SVG Charts
./euphorix examples/11_vsui_charts_und_upload_demo.ex

# 10. Background Task Scheduler (Cron) & Realtime SSE
./euphorix examples/20_cron_scheduler_demo.ex

# 11. Euphorix Server Pages (ESP) – On-the-Fly HTML & Non-HTML Templates (JSP/PHP-Style)
./euphorix demo/esp_demo.ex
./euphorix examples/esp_non_html_demo.ex

# 12. Fullscreen TUI Cockpit in the Browser (std/vstui.e on Port 8092)
./euphorix demo/vstui_demo.ex

# 13. Systemd Service Unit Generator for Linux Daemons
./euphorix tools/make_service.ex examples/05_rest_api_microservice.ex euphorix-api "REST API" volkix

# 14. Run full test suites (Java 25 Runner, incl. ESP & VS-TUI)
./tools/run_all_tests ./euphorix tests/t_gui.e tests/t_java_interop.e tests/t_concurrency.ex tests/t_esp.e tests/t_vstui.e
```

---

## 13. Modern Concurrency: Virtual Threads, Async/Await & Channels (`std/thread.e`, `std/channel.e`, `std/task.e`, `std/cron.e`)

Java 25 Virtual Threads (Project Loom) eliminate the historical single-core bottleneck of OpenEuphoria. Blocking network, database, or disk I/O operations will never freeze the application. Three unified approaches cover all use cases:

### 13.1 Approach 1: Classic Tasks with Virtual Threads (`task:create_thread`)

The `std/task.e` module maintains 100% backward compatibility with classic cooperative multitasking, while offering `create_thread` to run tasks on preemptive, multi-core Java 25 Virtual Threads:

```euphoria
include std/task.e
include std/thread.e

procedure worker(sequence name)
    for i = 1 to 5 do
        thread:sleep(0.1) -- Does NOT block the main program!
        printf(1, "Task %s: Step %d\n", {name, i})
    end for
end procedure

-- Spawn as independent Virtual Threads on multi-core CPU:
atom t1 = task:create_thread(routine_id("worker"), {"A"})
atom t2 = task:create_thread(routine_id("worker"), {"B"})
```

### 13.2 Approach 2: Channels / Go-Style Concurrency (`std/channel.e`)

Thread-safe message pipes (CSP - Communicating Sequential Processes) enable lock-free data transfer without deadlocks or race conditions:

```euphoria
include std/thread.e
include std/channel.e

atom ch = channel:new(10) -- Buffered channel with capacity 10

procedure producer(atom out_ch)
    for i = 1 to 5 do
        channel:send(out_ch, sprintf("Packet #%d", {i}))
    end for
    channel:close(out_ch)
end procedure

thread:spawn(routine_id("producer"), {ch})

-- Consumer drains channel until closed:
while 1 do
    sequence msg = channel:receive(ch)
    if msg[1] != channel:OK then exit end if
    printf(1, "Received: %s\n", {msg[2]})
end while
```

### 13.3 Approach 3: Async / Await Futures (`std/thread.e`)

The most developer-friendly concurrency pattern: launch asynchronous computations in the background and retrieve results synchronously when needed:

```euphoria
include std/thread.e

function compute_heavy_task(atom x)
    thread:sleep(0.05)
    return x * x
end function

-- Run concurrently in the background:
atom job1 = thread:async(routine_id("compute_heavy_task"), {7})
atom job2 = thread:async(routine_id("compute_heavy_task"), {12})

-- Main thread continues execution (e.g., rendering UI or handling events):
if not thread:is_done(job1) then
    puts(1, "Job 1 is still processing in background...\n")
end if

-- Wait for and retrieve results:
atom res1 = thread:await(job1)
atom res2 = thread:await(job2)

-- Or await multiple jobs in parallel:
-- sequence all_results = thread:await_all({job1, job2})
```

### 13.4 Approach 4: Background Tasks & Cron Scheduler (`std/cron.e`)

With `std/cron.e`, recurring background jobs run inside the Euphorix process without requiring external operating system crontabs or background scripts. Tasks run on isolated Java 25 Virtual Threads and will never stall web requests or the main thread:

* `cron:schedule_interval(sequence name, atom interval_seconds, integer routine_id, sequence args = {})`: Executes a Euphoria procedure repeatedly every N seconds.
* `cron:schedule_daily(sequence name, integer hour, integer minute, integer routine_id, sequence args = {})`: Schedules a task at a specific time daily (e.g. daily backup at 02:30).
* `cron:start()` & `cron:stop()`: Starts or stops the scheduler thread cleanly.

```euphoria
include std/cron.e as cron
include std/thread.e as thread

procedure cleanup_temp()
    puts(1, "Temporary files deleted.\n")
end procedure

-- Run every 60 seconds
integer job_id = cron:schedule_interval("cleanup", 60, routine_id("cleanup_temp"))
cron:start()
```

A complete runnable example is provided in [examples/20_cron_scheduler_demo.ex](file:///home/volkix/prj/intpret/examples/20_cron_scheduler_demo.ex).



---

## 14. Web Applications with SAP UI5 Web Components 2.29 (`std/ui5.e`)

The `std/ui5.e` module brings standardized **SAP UI5 Web Components (targeting v2.29)** directly to the Euphorix ecosystem:

### 14.1 Architecture & Fiori Horizon Design

* **Zero Node.js / Zero Build Step**: Developers write pure OpenEuphoria syntax. No `package.json`, no Webpack/Vite or Angular/React needed.
* **SAP Fiori Themes**: Full support for `THEME_HORIZON` (*Morning Horizon*), `THEME_HORIZON_DARK` (*Evening Horizon*), and `THEME_FIORI_3`.
* **Standard HTML5 Web Components**: Standard elements including `<ui5-shellbar>`, `<ui5-card>`, `<ui5-table>`, `<ui5-button>`, `<ui5-input>`, `<ui5-dialog>`, `<ui5-toast>`, `<ui5-badge>`, `<ui5-datepicker>`, `<ui5-switch>`, etc.
* **Offline Fallback**: Embedded CSS styling ensures clean typography and layout rendering even without an active internet connection.

### 14.2 Component Suite & Declaration

```euphoria
include std/ui5.e as ui5

-- ShellBar (header with avatar, search, notifications)
sequence sb = ui5:shellbar("Enterprise Cloud", "ERP Cockpit", {{"profile", "VS"}})

-- Fiori Card
sequence crd = ui5:card("Open Tasks", "<p>3 Urgent Activities</p>", {
    {"subtitle", "Status: Active"},
    {"icon", "order-status"}
})

-- Interactive Data Table
sequence tbl = ui5:table(
    {{"ID", "80px"}, {"Title", ""}, {"Status", "120px"}},
    {
        {"#1", "Server Maintenance", ui5:badge("Done", 8)},
        {"#2", "DB Backup", ui5:badge("Urgent", 2)}
    }
)

-- Form Inputs & Buttons
sequence inp = ui5:input("task_title", "", {{"placeholder", "New task..."}, {"icon", "edit"}})
sequence btn = ui5:button("btn_add", "Add Task", {{"design", ui5:DESIGN_EMPHASIZED}, {"icon", "add"}, {"action", "add_item"}})
```

### 14.3 Reactive Server Bridge & Live DOM Updates (`/__ui5_action`)

User clicks and form changes are automatically forwarded to server-side `routine_id` handlers. The server responds with targeted DOM patches without a page reload:

```euphoria
function on_add_item(sequence ctx)
    sequence title = ui5:val(ctx, "task_title")
    if length(title) = 0 then
        return ui5:updates({
            ui5:set_value_state("task_title", ui5:STATE_ERROR, "Title is required!"),
            ui5:toast_show("app_toast", "Validation error!")
        })
    end if

    -- Persist in SQLite / PostgreSQL...
    sqlite:exec(db, "INSERT INTO items (name) VALUES (?);", {title})

    -- Dispatch reactive DOM updates back to browser:
    return ui5:updates({
        ui5:patch("table_container", render_table()),
        ui5:set_val("task_title", ""),
        ui5:toast_show("app_toast", "Item saved successfully!")
    })
end function
```

### 14.4 Complete Application Example (`examples/07_sapui5_webcomponents_demo.ex`)

A complete runnable example of an Enterprise Cockpit with SQLite integration is located in [examples/07_sapui5_webcomponents_demo.ex](file:///home/volkix/prj/intpret/examples/07_sapui5_webcomponents_demo.ex). Run it directly via:
```bash
./euphorix examples/07_sapui5_webcomponents_demo.ex
```

---

## 15. Self-Contained High-Density Web-UI Suite (`std/vsui.e`)

As a lightweight, self-contained alternative to SAP UI5 Web Components, Euphorix integrates an enterprise-ready web framework directly inside the project repository under `html/`.

### 15.1 Architecture & Philosophy: The Fusion of HTMX and Vaadin

`std/vsui.e` provides an enterprise web development paradigm that unifies the best aspects of two modern, acclaimed architectures:

```
┌──────────────────────────────────────────────────────────────────┐
│                   BROWSER (Frontend / Client)                    │
│  - HTML5 DOM & Styling (vs.css, globalblauklein.css)             │
│  - Pure ES6 Modules: ldom.js, vsevent.js, vsnumber.js, ui.js     │
│  - Client-Bridge: gathers inputs, auto-formats numbers, blurs   │
└───────────────────────────▲───────────┬──────────────────────────┘
                            │           │
            JSON DOM-Patches│           │ POST /__vs_event
       (patch, setValue,    │           │ (button clicks, changes,
        setXYWH, toast...)  │           │  serialized form state)
                            │           │
┌───────────────────────────┴───────────▼──────────────────────────┐
│              EUPHORIX SERVER (Backend / OpenEuphoria)            │
│  - std/vsui.e (Self-contained HTTP server on std/http.e)         │
│  - Server-Side Component Rendering (SSR) in pure Euphoria        │
│  - Event Handlers (routine_id) execute business logic directly   │
│  - Direct in-memory access to SQLite, PostgreSQL, and EDS        │
└──────────────────────────────────────────────────────────────────┘
```

#### What It Shares with HTMX:
* **Hypermedia / Server-Driven UI**: The backend serves real HTML markup and maintains authority over state and business rules.
* **Zero SPA Build Overhead**: Eliminates Node.js, npm, Webpack, Vite, React, Vue, and bloated bundle files. The browser loads pure HTML5 and native ES6 modules.
* **Flicker-Free Partial DOM Updates**: Form submissions and button clicks do not trigger full page reloads (`F5`). Instead, targeted JSON patches (`vsui:updates`) surgically swap only affected DOM nodes (`vsui:patch`, `vsui:set_val`).

#### What It Shares with Vaadin:
* **Backend-Centric Component Model**: The entire user interface is constructed in the developer's core language (pure OpenEuphoria instead of Java): `vsui:button()`, `vsui:grid()`, `vsui:tabs()`, `vsui:splitter()`, `vsui:numinput()`.
* **Zero REST API / DTO Glue Code**: Developers no longer write manual REST endpoints, serializable DTOs, JSON parsing pipelines, and frontend fetch services just to connect a button to a database action. Events invoke backend handlers (`routine_id`) directly.
* **Direct Database Proximity**: Event handlers execute on the server right alongside transactional databases (SQLite, PostgreSQL, EDS) and CSP channels, executing updates atomically and updating the screen instantly.

#### The Euphorix Enterprise Edge:
1. **High-Density Business Ergonomics**: Unlike consumer frameworks (Tailwind, Bootstrap) with wide whitespace, [globalblauklein.css](file:///home/volkix/prj/intpret/html/css/globalblauklein.css) and [vs.css](file:///home/volkix/prj/intpret/html/css/vs.css) provide compact, monospace-friendly layouts tailored for high-density ERP, CRM, inventory, and accounting workstations.
2. **Commercial Accounting Precision**: Localized number formatting ([vsnumber.js](file:///home/volkix/prj/intpret/html/lib2/vsnumber.js) & `vsnuminput.js`) with configurable decimal places (`nk`), German thousand separators (`50.000,00 €`), right-aligned monospace styling, and automatic blur-formatting.
3. **Pixel-Exact Positioning**: Native coordinate positioning (`setXYWH`, `opt_xywh(x, y, w, h)`) and automatic window/parent centering (`centerWinX`, `centerWinY` via [ldom.js](file:///home/volkix/prj/intpret/html/lib2/ldom.js)).
4. **100% Self-Contained & Offline-Ready**: All assets reside locally in `html/`. No external CDNs, no telemetry, and zero internet connectivity required.

### 15.2 The Complete 22-Component Suite (`html/lib2/components/`)

`std/vsui.e` provides constructors for every single component in the `lib2` component library:

| Component | Euphorix Function | Description / Feature |
| :--- | :--- | :--- |
| **Button** | `vsui:button(id, text, opts)` | Native `.vs-button` with click-event forwarding & action dispatch |
| **Input** | `vsui:input(id, val, opts)` | Standard text input field `.vs-input` |
| **Number Input** | `vsui:numinput(id, val, nk, opts)` | Localized number input (`vs-number`) with `nk` decimal places and `vsnumber.js` formatting |
| **Date Input** | `vsui:dateinput(id, val, opts)` | HTML5 date selector `.vs-date` with centered text |
| **Time Input** | `vsui:timeinput(id, val, opts)` | HTML5 time selector `.vs-time` |
| **Checkbox** | `vsui:check(id, label, checked, opts)` | Checkbox with text label `.vs-check` |
| **Textarea** | `vsui:textarea(id, val, rows, opts)` | Multi-line text field `.vs-input` |
| **Dropdown** | `vsui:combo(id, items, selected, opts)` | Select dropdown `.vs-combo` |
| **Label** | `vsui:ui_label(text, for_id, opts)` | Field label `.vs-label` |
| **Fieldset** | `vsui:group(legend, content, opts)` | Grouping frame `.vs-group` with title |
| **Panel** | `vsui:panel(id, title, content, opts)` | Card/container `.vs-panel` with blue header |
| **Collapse** | `vsui:collapse(id, sections, open_first, opts)` | Collapsible sections (`<details>` / `<summary>`) |
| **DataGrid** | `vsui:grid(id, cols, rows, opts)` | Table component with **sticky header**, **client-side live search**, and **automatic mobile card-view** |
| **Tabs** | `vsui:tabs(id, tabs_list, opts)` | Tab navigation with dynamic switching and horizontal mobile swipe |
| **Modal** | `vsui:modal(id, title, content, footer, opts)` | Centered popup dialog with backdrop (fullscreen on mobile) |
| **Splitter** | `vsui:splitter(id, left, right, pct, opts)` | 2-column container with customizable split ratio |
| **Blocker** | `vsui:blocker(id, zindex, opts)` | Full-page overlay blocker element (`div.blocker`) with dynamic z-index |
| **Treeview** | `vsui:treeview(id, nodes, opts)` | Hierarchical tree structure (`ul.vs-treeview`) with collapsible branch nodes (`▼`) |
| **Context Menu** | `vsui:with_contextmenu(html, items)` | Custom right-click context menu with action triggers and dividers |
| **Tooltip** | `vsui:with_tooltip(html, text)` | Floating tooltip hovering centered above target elements |
| **File Upload** | `vsui:upload(id, target_url, opts)` | Drag & Drop dropzone with progress tracking and file selection |
| **SVG Charts** | `vsui:chart(id, type, lbls, data, opts)` | Server-rendered responsive vector graphics (`bar`, `line`, `pie`, `doughnut`) |

### 15.3 Integrated Asset Server (`/lib2/*`, `/css/*`, `/img/*`)

The integrated server in `std/vsui.e` automatically serves static assets directly from the repository's `html/` directory:
* `/css/globalblauklein.css`, `/css/vs.css`, and `/css/vs-mobile.css`
* `/lib2/ldom.js`, `/lib2/vsevent.js`, `/lib2/ui.js`, `/lib2/vsgrid.js`
* `/img/*` (logos, icons) and `/app/*`

### 15.4 Reactive Event Bridge with `vsevent` & DOM Patches

Frontend interactions (`button_click`, `changevalue`) collect form values and send them via POST to `/__vs_event`. The bridge intelligently invokes component-native `.getValue()` functions, guaranteeing properly typed numbers and standardized dates.

The Euphorix server returns a list of reactive DOM patches (`vsui:updates({...})`):

| Patch Function | Parameters | Browser Effect |
| :--- | :--- | :--- |
| `vsui:patch(id, html)` | `id, html` | Replaces `innerHTML` of target element |
| `vsui:append_html(id, html)` | `id, html` | Appends HTML to target element (`beforeend`) |
| `vsui:set_val(id, val)` | `id, val` | Sets input value and invokes `.setValue(val)` |
| `vsui:grid_set_data(id, data)` | `id, data` | **New:** Smoothly updates DataGrid rows via JSON without HTML rebuild |
| `vsui:set_focus(id)` | `id` | **New:** Sets keyboard focus directly into field |
| `vsui:set_enabled(id, bool)` | `id, 0/1` | **New:** Enables or disables inputs and buttons reactively |
| `vsui:set_visible(id, bool)` | `id, 0/1` | **New:** Toggles element visibility (`display: none` / `''`) |
| `vsui:set_css(id, prop, val)` | `id, prop, val` | **New:** Dynamic inline styling (e.g. red border on error) |
| `vsui:set_class(id, cls, act)` | `id, cls, act` | **New:** Adds, removes, or toggles CSS classes |
| `vsui:clear_form(container_id)`| `container_id` | **New:** Clears all form fields within target container |
| `vsui:toast_show(txt, type, ms)`| `txt, type, ms`| Displays floating toast notification |
| `vsui:modal_open(id)` / `close`| `id` | Opens or closes modal dialog popup |
| `vsui:redirect(url)` | `url` | Redirects browser to specified URL |

```euphoria
function on_save_customer(sequence ctx)
    sequence name = vsui:val(ctx, "txt_name")
    sequence cust_id = vsui:val(ctx, "txt_cust_id")

    -- Store in SQLite...
    sqlite:exec(db, "INSERT INTO customers (cust_id, name) VALUES (?, ?);", {cust_id, name})

    -- Query updated records
    sequence fresh_customers = sqlite:query_all(db, "SELECT cust_id, name FROM customers ORDER BY cust_id DESC;")

    return vsui:updates({
        vsui:grid_set_data("grid_customers", fresh_customers),
        vsui:clear_form("form_customer"),
        vsui:set_focus("txt_cust_id"),
        vsui:toast_show("Customer created successfully!", vsui:TOAST_SUCCESS)
    })
end function
```

### 15.5 Pixel-Exact Positioning & Window Centering (`ldom.setXYWH`, `opt_xywh`)

Unlike conventional web frameworks that force developers to write verbose custom CSS rules for desktop dialog placement, `std/vsui.e` integrates native pixel-exact coordinate positioning directly through the [ldom.js](file:///home/volkix/prj/intpret/html/lib2/ldom.js) coordinate system:

* **In Euphoria Component Declarations (`opt_xywh`)**:
  Every component constructor accepts `vsui:opt_xywh(x, y, w, h)`:
  ```euphoria
  -- Position a button at X=100, Y=250 with width 180px and height 36px:
  sequence btn = vsui:button("btn_save", "Speichern", {vsui:opt_xywh(100, 250, 180, 36)})

  -- Place a DataGrid into a fixed workspace viewport:
  sequence grid = vsui:grid("grd_kunden", cols, rows, {vsui:opt_xywh(20, 80, 900, 500)})
  ```
* **Dynamic Server-Side Reactive Patches**:
  * `vsui:set_xywh(id, x, y, w, h)`: Dynamically repositions and resizes any DOM element via `ldom: setXYWH`.
  * `vsui:center_win(id, axis = "both")`: Horizontally and/or vertically centers an element within the browser viewport (`centerWinX`, `centerWinY`).
  * `vsui:center_parent(id, axis = "both")`: Centers an element relative to its enclosing parent container (`centerX`, `centerY`).

### 15.6 Commercial Accounting Precision & German Number Formatting (`vsnumber.js`)

Standard HTML5 `<input type="number">` strictly enforces international dot-decimals and lacks thousand-separators, making it unsuitable for European ERP and accounting software. `std/vsui.e` bridges this gap with `lib2`'s dedicated [vsnumber.js](file:///home/volkix/prj/intpret/html/lib2/vsnumber.js) engine:

* **Configurable Decimal Places (`nk`)**: `vsui:numinput(id, value, nk, options)` sets exact decimal precision (`nk = 2` for EUR currency, `0` for integers, `4` for exchange rates).
* **Automatic Blur Formatting**: Users can type `1234,5` or `1234.5`; upon leaving the field (`blur`), the browser automatically formats it to `1.234,50` via `vsnumber.fz(val, nk)`.
* **High-Density Accounting Styling**: Formatted fields receive the class `.vs-number` from `globalblauklein.css`, ensuring right-aligned monospace numerals.
* **Bi-Directional Conversion in Euphoria**:
  * `vsui:format_num_de(val, nk)`: Formats numeric atoms into localized strings (e.g., `50000.5` -> `"50.000,50"`).
  * `vsui:parse_num_de(str)`: Robustly parses both German (`"1.234,56"`) and international (`"1234.56"`) strings into raw Euphoria atoms.
  * `vsui:val_num(ctx, id)`: Helper that retrieves and converts submitted form inputs into numeric atoms in a single call.

### 15.7 Mobile Responsiveness & Touch Ergonomics (`vs-mobile.css`)

Via the automatically included stylesheet `/css/vs-mobile.css`, the entire `vsui` UI suite seamlessly adapts to mobile viewports (`<= 768px`) without affecting the desktop experience:

* **iOS Safari Auto-Zoom Prevention**: All input fields (`.vs-input`, `.vs-combo`, `.vs-spreadsheet-search`) enforce `font-size: 16px;` on mobile devices, preventing iOS Safari from automatically zooming into the page on focus.
* **Fitts's Law Touch Targets**: Buttons and inputs provide a minimum height of 42px with generous touch padding for reliable thumb navigation.
* **DataGrid Mobile Card-View**: On screen widths `<= 768px`, CSS transforms the tabular `vsgrid` into a sleek list of individual record cards, displaying column names via `data-label` attributes.
* **Horizontal Tab Swiping**: `.vs-tabs` enables smooth momentum horizontal swiping without vertical stacking or breaking tabs.
* **Splitters & Modals**: `.vs-splitter-container` collapses to vertical layout, while modals adapt as full-screen views with fluid touch scrolling.

### 15.8 Form Validation & Error Tooltips (`vsui:field_error`)

For robust user input validation, `std/vsui.e` provides a direct reactive error-feedback bridge between server and browser. When server-side validation detects an error, the corresponding input field can be highlighted in red with an explanatory tooltip:

* `vsui:field_error(id, error_msg)`: Produces a reactive DOM patch that adds the `.vs-input-error` class to the input and displays an inline error tip `<div class="vs-field-error-tip">` below it.
* `vsui:field_clear_error(id)`: Removes the error styling and removes the tooltip.
* `vsui:validate_required(ctx, field_id, field_label)`: Helper function to verify non-empty inputs. Returns `{1, ""}` if valid, or `{0, "The field '...' is required."}` on validation failure.
* `vsui:validate_number(str, min, max)`: Verifies numeric syntax (supporting comma/dot notation) and checks range bounds.

```euphoria
function on_submit_form(sequence ctx)
    sequence email = vsui:val(ctx, "txt_email")
    if length(email) = 0 then
        return vsui:updates({
            vsui:field_error("txt_email", "Please provide a valid e-mail address."),
            vsui:set_focus("txt_email")
        })
    end if
    
    return vsui:updates({
        vsui:field_clear_error("txt_email"),
        vsui:toast_show("Input validated successfully!", vsui:TOAST_SUCCESS)
    })
end function
```

### 15.9 Drag & Drop File Upload Dropzone (`vsui:upload`)

With `vsui:upload`, developers can embed a ready-to-use file upload dropzone supporting drag-and-drop, native file browser selection, and visual progress tracking:

* `vsui:upload(id, target_url, options)`: Generates the dropzone markup `.vs-upload-dropzone` with an upload icon, instructional text, file preview area, and upload progress bar.
* **Options:**
  * `"prompt"`: Custom prompt text (e.g. `"Drag and drop Excel or CSV file here or click to browse"`).
  * `"accept"`: Accepted file types or extensions (e.g. `".xlsx,.csv,.pdf"`).

```euphoria
sequence upload_box = vsui:upload("my_dropzone", "/api/upload", {
    {"prompt", "Drop business reports (XLSX, CSV) here or browse"},
    {"accept", ".xlsx,.csv"}
})
```

### 15.10 Native Responsive SVG Charts (`vsui:chart`)

Euphorix includes a fully self-contained SVG chart engine. Charts are rendered directly on the server as lightweight, responsive vector graphics (`viewBox="0 0 600 300"`) without requiring any third-party JavaScript libraries (no Chart.js, D3, or Canvas needed):

* `vsui:chart(id, chart_type, labels, datasets, options)`: Generates an SVG chart (`"bar"`, `"line"`, `"pie"`, `"doughnut"`).
* `vsui:chart_set_data(id, chart_type, labels, datasets)`: Generates a live DOM patch to update an existing chart via SSE or event bus without reloading the web page.

### 15.11 Complete Application Examples & Demos (`demo/vsui_demo.ex`, `examples/08_vsui_cockpit_demo.ex`, `examples/11_vsui_charts_und_upload_demo.ex`)

Euphorix provides three tailored demo and test programs covering 100% of the components and features in Chapter 15:

1. **Interactive All-in-One Flagship Cockpit**: [demo/vsui_demo.ex](file:///home/volkix/prj/intpret/demo/vsui_demo.ex)
   * **100% Component Coverage**: Brings together all Chapter 15 components into a single interactive enterprise application on port 8089 (DataGrid with sticky header & search, splitter layout, tab navigation, input fields for text, dates, times, numbers, and textareas, server-side form validation with error tooltips, reactive live SVG charts updated via button, and drag & drop file upload).
   * **Launch and open in browser**:
     ```bash
     ./euphorix demo/vsui_demo.ex
     # Open in browser: http://127.0.0.1:8089/
     ```

2. **Automated End-to-End Test & Headless Verification**: [examples/08_vsui_cockpit_demo.ex](file:///home/volkix/prj/intpret/examples/08_vsui_cockpit_demo.ex)
   * Executes a headless test verifying HTTP GET on static CSS/JS assets, grid rendering, synthetic event dispatching to `/__vs_event`, reactive DOM patches, and SQLite database integrity:
     ```bash
     ./euphorix examples/08_vsui_cockpit_demo.ex
     ```

3. **Focused SVG Charts & Upload Dashboard**: [examples/11_vsui_charts_und_upload_demo.ex](file:///home/volkix/prj/intpret/examples/11_vsui_charts_und_upload_demo.ex)
   * Concise code example specifically showcasing server-rendered SVG bar and doughnut charts, drag & drop file upload, and email validation:
     ```bash
     ./euphorix examples/11_vsui_charts_und_upload_demo.ex --run
     # Open in browser: http://127.0.0.1:8092/
     ```

---

## 16. Artificial Intelligence: Autonomous Agents, Model Context Protocol (MCP), RAG & LLMs (`std/mcp.e`, `std/rag.e`, `std/llm.e`)

Euphorix 1.0 integrates native enterprise interfaces for modern artificial intelligence and autonomous agents. Through three coordinated modules, any Euphorix application can be exposed as an **MCP server** for AI assistants (such as Claude Desktop, Antigravity, or Cursor), operated as an **autonomous agent with its own MCP client**, or connected to enterprise knowledge bases using **RAG (Retrieval-Augmented Generation)**.

### 16.1 Architecture: The Interaction between LLM, MCP, and RAG

A modern AI agent is built upon three core pillars:

```
                        User Prompt / Task
                                │
                                ▼
         ┌──────────────────────────────────────────────┐
         │          LLM & AGENT ORCHESTRATOR            │
         │                 (std/llm.e)                  │
         │  • Intent Detection & Action Planning        │
         │  • Multi-Source Synthesis & Reporting        │
         └───────────────┬──────────────┬───────────────┘
                         │              │
        MCP Tool Calls   │              │  RAG Retrieval
        (Live Actions)   │              │  (Handbook / Knowledge)
                         ▼              ▼
         ┌──────────────────────┐ ┌──────────────────────┐
         │      MCP CLIENT      │ │      RAG ENGINE      │
         │     (std/mcp.e)      │ │     (std/rag.e)      │
         └──────────┬───────────┘ └──────────┬───────────┘
                    │ stdio / SSE            │ SQL MATCH
                    ▼                        ▼
         ┌──────────────────────┐ ┌──────────────────────┐
         │      MCP SERVER      │ │  SQLite FTS5 + BM25  │
         │     (std/mcp.e)      │ │   + Cosine Vectors   │
         └──────────┬───────────┘ └──────────────────────┘
                    │ SQL
                    ▼
         ┌──────────────────────┐
         │    LIVE DATABASE     │
         │ (Customers, Orders,  │
         │  Inventory, ERP)     │
         └──────────────────────┘
```

1. **LLM (`std/llm.e`) – The Brain:**
   Interprets user intentions, decides which external tools to invoke, and synthesizes live database facts with policy texts into an authoritative answer.
2. **MCP Server & Client (`std/mcp.e`) – The Hands:**
   Executes controlled read and write operations on live production systems (e.g., search customer, check inventory, insert order into SQLite).
3. **RAG Engine (`std/rag.e`) – The Long-Term Memory:**
   Searches unstructured documents (guidelines, warranty policies, manuals) via hybrid full-text (BM25) and vector similarity, providing verifiable citations.

---

### 16.2 When LLM + MCP Suffice Alone (and When RAG Is Needed)

In practice, there is often a misconception that every AI architecture requires a RAG pipeline. **For relational database, ERP, and CRM applications, LLM + MCP alone are entirely sufficient!**

| Criterion | LLM + MCP (Direct Tool Access) | RAG (Document Vector Search) |
| :--- | :--- | :--- |
| **Primary Data Source** | Structured relational data (tables, columns, IDs, foreign keys). | Unstructured text (PDFs, handbooks, contracts, emails, support tickets). |
| **Precision & Calculations** | **100% mathematically exact**: SQL queries calculate sums, averages, and counts directly on the database engine. | **Probabilistic**: The LLM must infer and count numbers from text chunks (risk of hallucination). |
| **Freshness** | **Real-Time (Zero-Latency)**: Every tool invocation reads the exact live state of the database. | **Delayed**: Documents must be chunked, embedded, and indexed in advance. |
| **Actions & Write Operations** | **Active & Executable**: Can create records (`INSERT`), update statuses (`UPDATE`), or send emails. | **Read-Only**: Strictly limited to passive information retrieval. |
| **Recommended Usage** | **90% of business ERP/CRM workflows**: Order status, customer lookup, inventory queries. | **Complement for unstructured texts**: Policy lookups, troubleshooting guides, contract terms. |

> [!TIP]
> **RAG as an MCP Tool:** You do not have to choose between the two. When you need to search document text, simply implement RAG as an additional MCP tool (`tool: search_handbook(topic)`). To the LLM, RAG is simply another specialized tool among many!

---

### 16.3 Model Context Protocol (MCP) – Server & Client (`std/mcp.e`)

The Model Context Protocol (MCP, official specification 2024-11-05) is the modern standard for connecting AI models safely to local databases and tools.

#### 16.3.1 Creating a Custom MCP Server for Databases & Tools

An Euphorix MCP server declares tools with JSON Schema parameters and registers handler routines:

```euphoria
include std/mcp.e as mcp
include std/sqlite.e as sqlite

-- 1. Create server instance
sequence srv = mcp:server_create("Euphorix-CRM-Server", "1.0.0")

-- 2. Define tool handler
function handle_customer_search(sequence args)
    sequence term = ""
    for i = 1 to length(args) do
        if equal(args[i][1], "search_term") then term = args[i][2] end if
    end for
    
    sequence sql = sprintf("SELECT kdnr, name, city, status FROM customers WHERE name LIKE '%%%s%%'", {term})
    sequence res = sqlite:query(db, sql)
    return {1, "Found customers: " & sprint(res), {}}
end function

-- 3. Register tool with schema
srv = mcp:server_register_tool(srv,
    "customer_search",
    "Searches the SQLite ERP customer database by name or city",
    {
        {"search_term", "string", "Company name or search keyword", 1}
    },
    routine_id("handle_customer_search")
)

-- 4. Run server in desired transport mode
-- For Claude Desktop / Subprocess (stdio):
mcp:server_run_stdio(srv)

-- For network & web access via HTTP/SSE:
-- mcp:server_run_http(srv, 8085)
```

#### 16.3.2 The MCP Client: Dynamically Listing and Calling Tools

An Euphorix application can act as an autonomous MCP client to drive any MCP server:

```euphoria
include std/mcp.e as mcp

-- 1. Launch MCP server subprocess over stdio
sequence res = mcp:client_stdio("./euphorix examples/12_mcp_server_demo.ex --stdio")
sequence client = res[2]

-- 2. Initialize handshake
sequence init = mcp:client_init(client, "Euphorix-Agent", "1.0.0")
client = init[3]

-- 3. Query available tools
sequence tools_res = mcp:client_list_tools(client)
client = tools_res[3]

-- 4. Invoke tool
sequence call_res = mcp:client_call_tool(client, "customer_search", {{"search_term", "Schulze"}})
client = call_res[4]
puts(1, "Server response:
" & call_res[2] & "
")

-- 5. Close client connection
mcp:client_close(client)
```

---

### 16.4 Universal LLM Client (`std/llm.e`)

The `std/llm.e` module provides a unified, provider-agnostic interface for chat completions and vector embeddings.

#### 16.4.1 Connecting to Local Ollama, OpenAI & Claude

```euphoria
include std/llm.e as llm

-- 1. 100% Offline Mode (Zero external daemons or internet required)
sequence cli_mock = llm:client(llm:PROVIDER_MOCK)

-- 2. Local Ollama (e.g., Llama 3, Mistral, Qwen)
sequence cli_ollama = llm:client(llm:PROVIDER_OLLAMA, {
    {"model", "llama3:latest"},
    {"base_url", "http://localhost:11434"}
})

-- 3. OpenAI Cloud API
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

#### 16.4.2 Generating Text & Multi-Turn Chat

```euphoria
-- Simple text completion
sequence reply = llm:complete(cli_ollama, "Summarize the key advantages of SQLite in 2 sentences.")
puts(1, reply[2] & "
")

-- Structured chat with roles
sequence messages = {
    {"system", "You are an enterprise ERP assistant."},
    {"user", "What payment terms apply to Tier-A customers?"}
}
sequence chat_res = llm:chat(cli_ollama, messages, {{"temperature", 0.3}})
puts(1, chat_res[2] & "
")
```

#### 16.4.3 Generating Vector Embeddings & Similarity Calculation

```euphoria
-- 64-dimensional normalized feature embedding vector
sequence v1 = llm:embed(cli_mock, "Customer pays invoice with cash discount")
sequence v2 = llm:embed(cli_mock, "Payment received with early payment discount deduction")

-- Cosine similarity (1.0 = identical, 0.0 = orthogonal)
atom sim = llm:cosine_similarity(v1, v2)
printf(1, "Semantic similarity: %.2f%%
", {sim * 100.0})
```

---

### 16.5 Retrieval-Augmented Generation with SQLite FTS5 & Vectors (`std/rag.e`)

The RAG engine couples SQLite Full-Text Search (FTS5 with BM25 ranking) and semantic vector embeddings into a **hybrid retrieval system**.

#### 16.5.1 Creating a Knowledge Base & Indexing Documents

```euphoria
include std/rag.e as rag
include std/llm.e as llm

-- Create knowledge base in file or in-memory
sequence kb = rag:create_kb("corporate_policies", llm_cli, ":memory:")

-- Index documents with automatic smart chunking (paragraph and sentence boundaries)
integer chunks = rag:add_document(kb, "DOC-01", "Sales Policy 2026", 
    "Customer Tier A: Receives 15% special discount. Payment term 30 days net or 3% discount within 10 days.

" &
    "Customer Tier B: Receives 5% discount above 25,000 € turnover. Payment term 14 days net.")
```

#### 16.5.2 Hybrid Retrieval & Grounded Answers (`rag:ask`)

```euphoria
-- Execute hybrid search and generate fact-grounded response with citations
sequence result = rag:ask(kb, "What discount rules apply to Tier-A customers?", {{"top_k", 2}})

-- Print generated response
puts(1, "Answer:
" & rag:answer(result) & "

")

-- Format source citations
puts(1, "Sources cited:
" & rag:format_sources(result) & "
")
```

---

### 16.6 Complete Autonomous AI Agent (`examples/15_autonomous_agent_mcp_rag_demo.ex`)

The demonstration program [examples/15_autonomous_agent_mcp_rag_demo.ex](file:///home/volkix/prj/intpret/examples/15_autonomous_agent_mcp_rag_demo.ex) combines all components into a battle-tested end-to-end workflow:

1. **Agent spawns MCP server** as a subprocess (`stdio`) and binds live ERP database tools.
2. **Agent indexes policy handbooks** into SQLite FTS5 via RAG.
3. **Task 1 (Read & Report):** Inspects customer *Schulze Maschinenbau* (reads active manufacturing order from SQLite via MCP and combines it with payment terms from RAG handbook into a consolidated briefing).
4. **Task 2 (Write & Rules):** Executes an MCP write action creating new customer *Quantum Logistics GmbH* in the SQLite database while concurrently looking up freight rules for Tier-B customers from the handbook.
5. **Clean Shutdown** of all subprocesses and database handles.

Run with:
```bash
# 100% Offline (deterministic Euphorix mock synthesis)
./euphorix examples/15_autonomous_agent_mcp_rag_demo.ex

# Using local Ollama
./euphorix examples/15_autonomous_agent_mcp_rag_demo.ex --ollama

# Using OpenAI Cloud API
./euphorix examples/15_autonomous_agent_mcp_rag_demo.ex --openai
```


---

## 17. NEW: Euphorix Server Pages (`std/esp.e`) – On-the-Fly Template Engine (JSP/PHP-Style) for HTML & Non-HTML

> [!IMPORTANT]
> **Major New Feature:** With **`std/esp.e` (Euphorix Server Pages)**, building HTML pages, business emails, reports, or infrastructure config files no longer requires tedious string concatenation (`s &= "..."`). Just like **Java Server Pages (JSP)** or **PHP**, you can freely mix Euphorix code directly into templates—rendered **100% on-the-fly upon each request**, with zero pre-build step and instant hot-reload!

### 17.1 Architecture & On-the-Fly Philosophy (Zero Pre-Build, Instant Hot-Reload)

`std/esp.e` is implemented **100% in pure Euphorix** with zero external dependencies:
* **On-the-Fly on Every Call:** `esp:render_file("views/index.esp", ctx)` reads the `.esp` file fresh on each call and renders it immediately. Edit a template, hit `F5` in your browser, and see changes instantly—no server restart required.
* **XSS-Safe by Default:** `<%= expr %>` (and `<?= expr ?>`) automatically HTML-escapes `&`, `<`, `>`, `"`, and `'`. For trusted raw HTML (e.g., `vsui:numinput(...)`, master layouts) and non-HTML text formats, use `<%- expr %>` (or `<?- expr ?>`).
* **Seamless Integration:** Works standalone (`esp:render` / `esp:render_file`), alongside `std/vsui.e`, and directly with the built-in `std/http.e` server (`esp:http_response`, `esp:serve_dir`).

---

### 17.2 Complete Template Syntax (JSP `<% ... %>` & PHP `<?eu ... ?>`)

| Tag (JSP Style) | Alternative (PHP Style) | Behavior |
| --- | --- | --- |
| `<%= expr %>` | `<?= expr ?>` | **HTML-escaped output** (XSS-safe; formats numbers & strings cleanly) |
| `<%- expr %>` | `<?- expr ?>` | **Raw unescaped output** (HTML widgets, layouts, emails, configs, Markdown) |
| `<% code %>` | `<?eu code ?>` | **Embedded Euphorix code** (`if/elsif/else/end if`, `for ... to ... do`, `foreach x in list do`, `while ... do`, local variables, `+=`, `&=`, `out(...)`) |
| `<%-- comment --%>` | — | **Template comment** (completely stripped from output) |
| `<%@ include "partials/kpi.esp" %>` | — | **Partial include** (recursively includes another `.esp` file on-the-fly) |
| `<%@ layout "layouts/base.esp" %>` | — | **Master layout** (renders current page into `body`, then wraps via `<%- body %>`) |
| `<%@ page include="finanz/kredit.e" %>` | — | **Full-Euphorix JSP directive** (enables arbitrary Euphorix `include`s inside the template) |
| `<%! function f(...) ... end function %>` | — | **Top-level declarations** (define full Euphorix helper functions/procedures inside `.esp`) |

**Built-in In-Process Template Functions:**
* **DIN 5008 & Numbers:** `eur(v)` (`1.234,56 €`), `num(v, nk)` (`1.234,56`), `pct(v, nk)` (`4,50 %`), `parse_num(s, def)`, `floor()`, `ceil()`, `round()`, `abs()`, `min()`, `max()`, `remainder()` / `mod`
* **Text & Formatting:** `sprintf(fmt, args)`, `upper()`, `lower()`, `trim()`, `escape_html()`, `replace()`, `join()`, `length()` / `len()`, `to_str()`
* **Logic & Data Access:** `iff(cond, a, b)`, `default(val, fallback)`, `equal()`, `empty()`, `has()`, `get()`, dot property access (`customer.name`), 1-based indexing (`items[1]`, `items[$]`, slices `s[1..3]`)
* **Loop Meta-Variables in `foreach item in list do`:** `item_index` (1-based), `item_count`, `item_first`, `item_last`
* **Date & Time:** `date_de()` (`03.12.2026`), `now()` (`03.12.2026 13:26:31`)

---

### 17.3 Two Seamless Execution Modes: In-Process Engine & Full-Euphorix JSP Mode

`std/esp.e` automatically selects the best execution mode:

1. **In-Process Engine (Default, Sub-Millisecond):**
   Templates using expressions, conditionals, loops, layouts, partials, and backend functions registered via `esp:register_func()` execute directly inside the running Euphorix process with sub-millisecond latency.
2. **Full-Euphorix JSP Mode (Auto-enabled for `<%@ page ... %>`, `<%! ... %>`, or `include`, or explicitly via `esp:exec_file()`):**
   Templates containing arbitrary full Euphorix code (custom `include`s, `function` declarations, `switch`, database calls) are transpiled on-the-fly (`esp:transpile()`) into executable Euphorix scripts cached in `.esp_cache/` by content hash—any template modification triggers automatic re-transpilation immediately.

```html
<%-- demo/views/kredit_jsp.esp (Full-Euphorix JSP Mode) --%>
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

### 17.4 Master Layouts, Partials & Custom Backend Functions (`esp:register_func`)

Register any Euphorix backend function once and call it directly inside in-process templates at sub-millisecond speed:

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

### 17.5 Live HTTP Template Server (`esp:serve_dir`) & Security

`esp:serve_dir()` turns `std/http.e` into a live JSP/PHP-style on-the-fly web server:

```euphoria
include std/http.e as http
include std/esp.e as esp

integer srv = http:server_create("127.0.0.1", 8095)
esp:serve_dir(srv, "/", "demo/views")
http:serve_forever(srv)
```

* Requests such as `http://127.0.0.1:8095/index.esp?summe=75000&zins=3,8&jahre=10` automatically decode URL query parameters and expose them both via `query` and as top-level template variables.
* **Built-in Path Traversal Protection:** Paths containing `..`, backslashes, or null bytes are rejected with `HTTP 403 Forbidden`.
* In development mode (`esp:set_dev_errors(1)`), template errors render a readable diagnostic page with filename and line number.

---

### 17.6 Non-HTML Templating: Plain-Text Emails, Invoices, Nginx Configs & Markdown Reports

`std/esp.e` is a **general-purpose text template engine**, not limited to HTML. For non-HTML outputs, simply use `<%- ... %>` (raw output without HTML escaping) so characters like `&`, `<`, `>`, `"`, or `$host` remain untouched:

#### Example A: Automated Plain-Text Invoice Email (`demo/views/rechnung_mail.esp`)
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

#### Example B: On-the-Fly Nginx VirtualHost Config (`demo/views/nginx_vhost.esp`)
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

#### Example C: Inline Markdown System Report
```euphoria
include std/esp.e as esp

sequence md_tpl = `# System Report: <%- system %> (<%- date_de() %>)

| Service | Status | Latency |
| --- | --- | ---: |
<% foreach svc in dienste do -%>
| <%- svc.name %> | <%- iff(svc.ok, "OK", "ERROR") %> | <%- num(svc.ms, 1) %> ms |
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

### 17.7 Complete Demos & Tests (`demo/esp_demo.ex`, `examples/esp_non_html_demo.ex`)

```bash
# 1. Live Web Server with HTML templates (In-Process & Full-Euphorix JSP Mode)
./euphorix demo/esp_demo.ex

# 2. Non-HTML templating (Invoice email, Nginx config, Markdown report)
./euphorix examples/esp_non_html_demo.ex

# 3. Complete unit test suite (23 tests)
./euphorix tests/t_esp.e
```

---

## 18. Embedded JSON Document Database with SQLite Backend, Indexing & Schema Search (`std/jsondb.e`)

`std/jsondb.e` layers directly on top of `std/sqlite.e` (SQLite 3 in WAL mode with native `json_extract()` B-tree expression indexes), `std/json.e`, and `std/json_schema.e`, delivering an ACID-compliant, thread-safe, file- or memory-backed (`":memory:"`) NoSQL document store with secondary B-tree indexing, transactions (`begin`/`commit`/`rollback`), and JSON Schema Draft 2020-12 filtering—requiring no external database server.

### 18.1 Multi-Instance Collections, Transactions, Secondary Indexes & Range Queries

* **Multi-Instance Handles & Thread Safety:** Open and operate multiple databases concurrently via `jsondb:create_db()` / `jsondb:open_db()`, safely usable from multi-threaded web servers.
* **ACID CRUD & Transactions:** `create_collection`, `insert`, `get`, `update` (validates schema atomically before mutating), `delete`, `count`, `find_all`, `list_collections`, plus `begin`, `commit`, `rollback`.
* **Native SQLite B-Tree Secondary Indexes ($O(\log N)$):** `jsondb:create_index(db, "customers", "address.city")` creates a native SQLite expression index on `json_extract(doc, '$.address.city')` for instant lookups (`find_by`) and numeric range scans (`find_range`).

### 18.2 Schema Enforcement & Declarative Search (`find_by_schema`)

Collections can enforce a JSON Schema on every `insert`/`update` via `set_collection_schema`, and `jsondb:find_by_schema(db, "customers", query_schema)` queries collections declaratively using JSON Schema rules.

### 18.3 Relational Modeling Analogous to SQLite (Foreign Keys, Indexes & JOINs)

By placing secondary B-tree indexes on foreign-key fields (such as `orders.customer_id`, `line_items.order_id`, `line_items.product_id`), `std/jsondb.e` supports full 1:N and M:N relational queries in $O(\log N)$—including multi-collection `INNER JOIN`, `LEFT JOIN`, `GROUP BY` aggregations, foreign-key validation, and `ON DELETE RESTRICT` / `ON DELETE CASCADE`—with zero external SQL engine.

Complete runnable demos:
* [examples/16_jsondb_schema_indexing_demo.ex](file:///home/volkix/prj/intpret/examples/16_jsondb_schema_indexing_demo.ex) – Schema enforcement, nested dot-path indexes & `find_by_schema`
* [examples/17_jsondb_relational_demo.ex](file:///home/volkix/prj/intpret/examples/17_jsondb_relational_demo.ex) – 5 linked ERP/shop collections with FK indexes, multi-collection JOINs, `LEFT JOIN` + `GROUP BY`, `RESTRICT`/`CASCADE`, live update index consistency, and persistence reload

---

## 19. Fullscreen TUI in the Web Browser (`std/vstui.e`)

Alongside Desktop Swing GUI (`std/gui.e`), SAP UI5 (`std/ui5.e`), High-Density Web-UI (`std/vsui.e`), and Euphorix Server Pages (`std/esp.e`), Euphorix ships with **`std/vstui.e`**, a self-contained, server-rendered **Fullscreen Terminal User Interface (VS-TUI)** engine for the web browser—zero external frontend frameworks and zero build steps.

### 19.1 Architecture & Fullscreen Concept (`100vw × 100vh`, Zero F-Key Conflicts)

**`std/vstui.e` (VS-TUI)** is a modern full-viewport (`100vw × 100vh`) character-cell cockpit engine without retro chrome, bringing the full enterprise feature set of `std/vsui.e` into a crisp dark terminal workspace:

* **Two-Layer Screen Buffer:** `vstui:create(126, 36, title)` maintains a 1-based character-cell grid (glyph, foreground/background color, click action) plus dedicated layers for native form controls, embedded graphics, and floating modal overlays (`vstui-modal-overlay`)—closing a modal leaves the underlying screen cells untouched.
* **Mouse + Standard Keyboard Navigation (No Browser Conflicts):** Full mouse interaction (tabs, grid rows, buttons, scrollbar arrows, mouse-wheel scrolling `wheel_up`/`wheel_down`) combined with arrow keys, `Tab`, `Enter`, `Esc`, and `/` for search. Function keys (`F1–F12`) are intentionally **not** intercepted so they never clash with browser shortcuts.
* **Unicode & Wide-Character Alignment:** `vstui:is_wide_cp()` and `vstui:str_display_width()` account for double-width emojis and CJK glyphs so borders (`┌─┐│└┘`), tables, and KPI cards align cleanly.
* **Modern Color Palette Constants:** `C_BG_PAGE` (`#0b0f19`), `C_BG_PANEL` (`#111827`), `C_BG_CARD` (`#1f2937`), `C_BG_INPUT` (`#030712`), `C_BORDER`, `C_BORDER_ACT`, `C_TEXT`, `C_MUTED`, `C_DIM`, `C_CYAN`, `C_GREEN`, `C_AMBER`, `C_RED`, `C_PURPLE`, `C_SEL_BG`, `C_SEL_FG`.

---

### 19.2 Complete Widget Suite (`std/vstui.e`)

| Category | Routines in `std/vstui.e` | Capabilities |
| --- | --- | --- |
| **Buffer & Geometry** | `create`, `set_cell`, `print_at`, `fill`, `box`, `is_wide_cp`, `str_display_width` | 1-based screen buffer (default `126×36`), titled Unicode boxes, wide-character width measurement |
| **Navigation & Dashboard** | `draw_header`, `draw_tabs`, `draw_kpi_cards`, `draw_footer` | App header bar, clickable module tabs, KPI stat cards with trend arrows (`↗`/`↘`), status footer |
| **Interactive DataGrid** | `draw_table` | Multi-column grid with row selection, automatic viewport scrolling, row counter (`25/50`), and TUI scrollbar (`▲█░▼`) |
| **Native Form Controls** | `draw_input`, `draw_numinput`, `draw_dateinput`, `draw_timeinput`, `draw_combo`, `draw_checkbox`, `draw_textarea` | Native browser inputs aligned to grid cells with automatic form serialization (`collectFormData`) |
| **DIN 5008 Numbers** | `format_num_de`, `parse_num_de` | German commercial currency formatting (`14.250,50 €`) and robust parsing matching `vsnuminput` |
| **Buttons, Charts & Images** | `draw_button`, `draw_barchart`, `draw_image` | 1-row and 3-row buttons (`primary`, `danger`, `accent`, `framed`, `muted`, optional `subtitle`), Unicode block bars (`█`), pixel-aligned images (`JPEG`/`PNG`/`SVG`) |
| **2nd-Layer Overlays & Toasts** | `draw_modal`, `draw_calendar_modal`, `draw_toast` | Floating confirmation dialogs and interactive monthly calendar picker (*Today*, *Apply*, *Cancel*) above the base screen |
| **Rendering & Live Patches** | `render_page`, `render_patch` | Full `100vw × 100vh` HTML5 page on initial load and flicker-free HTML patch fragments on every user event |

---

### 19.3 Practical Example: Interactive VS-TUI Cockpit with Live Patches

```euphoria
include std/vstui.e as tui
include std/http.e as http

sequence customers = {
    {"K-101", "Nordbau GmbH",  "Hamburg", tui:format_num_de(48250.00, 2, "€"), "Tier A"},
    {"K-102", "Alpenwerk AG",  "Munich",  tui:format_num_de(31900.50, 2, "€"), "Tier A"},
    {"K-103", "RheinLogistik", "Cologne", tui:format_num_de(19400.00, 2, "€"), "Tier B"}
}

function build_cockpit(integer active_tab, integer selected_row, sequence toast_msg)
    sequence scr = tui:create(126, 36, "Euphorix ERP – VS-TUI Cockpit")
    scr = tui:draw_header(scr, "EUPHORIX ERP COCKPIT", "Fullscreen TUI (100vw x 100vh)", "admin@euphorix")
    scr = tui:draw_tabs(scr, {{"Customers", "tab_1"}, {"Analytics", "tab_2"}}, active_tab, 2, 3, 122)

    sequence kpis = {
        {"Annual Revenue", tui:format_num_de(99550.50, 2, "€"), "+14.2 %", 1},
        {"Active Accounts", "3", "+1", 1},
        {"Open Invoices", "0,00 €", "OK", 1}
    }
    scr = tui:draw_kpi_cards(scr, kpis, 2, 5, 122)

    scr = tui:draw_table(scr, "grd_customers",
        {{"ID", 8}, {"Company", 18}, {"City", 11}, {"Revenue", 14}, {"Tier", 9}},
        customers, 2, 10, 68, 22, selected_row)

    scr = tui:box(scr, 72, 10, 52, 12, "Account Details", tui:C_BORDER, tui:C_BG_PANEL)
    scr = tui:draw_input(scr, "f_name", "Company:", customers[selected_row][2], 74, 12, 28, tui:C_BG_PANEL)
    scr = tui:draw_numinput(scr, "f_rev", "Revenue:", tui:parse_num_de(customers[selected_row][4]), 2, "€", 74, 14, 18, tui:C_BG_PANEL)
    scr = tui:draw_dateinput(scr, "f_date", "As of:", "2026-12-07", 74, 16, 14, tui:C_BG_PANEL)
    scr = tui:draw_button(scr, "btn_save", "Save",     74, 18, "primary", 18, 3, "[Enter]")
    scr = tui:draw_button(scr, "btn_cal",  "Calendar", 95, 18, "framed",  16, 3)

    scr = tui:draw_barchart(scr, "ch_rev", "Revenue by Account (EUR)",
        {"Nordbau", "Alpenwerk", "RheinLog"}, {48250, 31900, 19400}, 72, 23, 52, 9)

    if length(toast_msg) > 0 then
        scr = tui:draw_toast(scr, toast_msg, "success")
    end if
    scr = tui:draw_footer(scr, "Select rows with mouse click or arrow keys.", "Arrows · Tab · Enter · Esc · / Search")
    return scr
end function

-- Initial GET /:   sequence html  = tui:render_page(build_cockpit(1, 1, ""), "ERP VS-TUI")
-- Event POST:      sequence patch = tui:render_patch(build_cockpit(1, 2, "Account selected"))
```

---

### 19.4 Demos & Tests (`demo/vstui_demo.ex`, `tests/t_vstui.e`)

```bash
# 1. Start the full VS-TUI ERP Cockpit in the browser (http://localhost:8092)
#    Includes 4 tabs, 20 scrollable rows, DIN 5008 numinput, calendar modal, image & bar chart:
./euphorix demo/vstui_demo.ex

# 2. Run the complete unit test suite for std/vstui.e:
./euphorix tests/t_vstui.e
```

---

## 20. Finance & Tax Suite (`eu_include/finanz/*.e`) & Finance Portal (`demo/finanz_portal.ex`)

### 20.1 The 6 Financial Modules at a Glance

A single `include finanz/finanz.e` exposes 32 German financial, tax, and social-security calculation routines:

| Module | Functions |
| --- | --- |
| `finanz/kredit.e` | `format_waehrung`, `calc_kredit`, `calc_hypothek`, `calc_dispo`, `calc_umschuldung`, `calc_leasing` |
| `finanz/zins_anlage.e` | `calc_barwert`, `calc_inflation`, `calc_zinseszins`, `calc_sparen`, `calc_frugalist` |
| `finanz/steuern.e` | `calc_grundtarif` (§ 32a EStG 2025/2026/2027), `calc_soli`, `calc_einkommensteuer`, `calc_abfindung` (§ 34), `calc_firmenwagen`, `calc_grunderwerbsteuer`, `calc_gewerbesteuer` |
| `finanz/gehalt.e` | `calc_stundenlohn`, `calc_monatsgehalt`, `calc_teilzeit`, `calc_uebergangsbereich`, `calc_pendlerpauschale`, `calc_fahrradleasing` |
| `finanz/rente.e` | `calc_rente`, `calc_rentenabschlag`, `calc_rentensteuer_anteil`, `calc_buergergeld` |
| `finanz/wohnen_energie.e` | `calc_waermepumpe`, `calc_photovoltaik`, `calc_stromkosten`, `calc_mieten_kaufen` |

### 20.2 Web Finance Portal & 47 Clean-Room Calculators with DIN 5008 `vsnuminput`

* **CLI Demo:** `./euphorix examples/finanzrechner.ex`
* **Website & JSON API Server (`http://127.0.0.1:8080/`):** `./euphorix demo/website_server.ex`
* **VS-UI Cockpit Portal (`http://127.0.0.1:9090/`):** `./euphorix demo/finanz_portal.ex`
  * All **47 Clean-Room German Finance & Tax Calculators** in [website/rechner.html](file:///home/volkix/prj/intpret/website/rechner.html) render from declarative, strictly typed form definitions ([rechner-defs.js](file:///home/volkix/prj/intpret/website/rechner/rechner-defs.js), [rechner-app.js](file:///home/volkix/prj/intpret/website/rechner/rechner-app.js)) using genuine `vsnuminput` components from [vsnuminput.js](file:///home/volkix/prj/intpret/website/lib2/components/vsnuminput.js) with exact decimal precision (`nk`), DIN 5008 formatting, and a central knowledge base (`wissen.json`).
  * All calculations execute **100 % natively inside the Euphorix VM** ([eu_include/finanz/engine.e](file:///home/volkix/prj/intpret/eu_include/finanz/engine.e) via `POST /api/rechner/<id>`) with zero duplicate JavaScript math; for production behind `lighttpd`, a ready-to-use `/api/` reverse-proxy rule is included in [website/lighttpd_sample.conf](file:///home/volkix/prj/intpret/website/lighttpd_sample.conf).

---

## 21. Production Suite (`std/mail.e`, `std/log.e`, `std/env.e`, `std/migrate.e`, PgSQL Pool) & Cascading JSON-Schema CRUD Generator (`--crud-gen`)

### 21.1 Pure-JDK SMTP Mail Client (`std/mail.e`)
Supports plain SMTP, `STARTTLS` (587), implicit TLS/`SMTPS` (465), `AUTH PLAIN`/`AUTH LOGIN`, UTF-8 subjects, text/HTML multipart bodies, and Base64 file attachments—zero external dependencies.

### 21.2 Structured Logging (`std/log.e`) & `.env` Config Loader (`std/env.e`)
* **`std/env.e`**: Loads `.env` files (`env:load(".env")`), respects OS environment variables, and provides typed getters (`env:get`, `env:get_int`, `env:get_bool`, `env:require`).
* **`std/log.e`**: Supports `DEBUG`/`INFO`/`WARN`/`ERROR`/`OFF`, text & JSON formatting, structured fields, and automatic size-based log file rotation (`log:set_file`).

### 21.3 Schema Migrations (`std/migrate.e`) & PostgreSQL Connection Pooling (`std/pgsql.e`)
* **`std/migrate.e`**: Executes sorted `.sql` migrations transactionally against SQLite or PostgreSQL, tracking versions & checksums in `_schema_migrations`.
* **PostgreSQL Pool**: `pg:pool_open`, `pg:pool_acquire`, `pg:pool_release`, `pg:pool_close` for high-concurrency Loom servers.

### 21.4 Cascading JSON-Schema CRUD Generator with VS-UI & Native ESP-AJAX (`euphorix --crud-gen`)
Generates a complete, self-contained **SQLite + ESP + VS-UI + JSON REST API** web application from any arbitrarily nested JSON Schema (e.g. [demo/crud_schema/kunden_rechnungen.schema.json](file:///home/volkix/prj/intpret/demo/crud_schema/kunden_rechnungen.schema.json): `Kunden → Rechnungen → Rechnungsposten`):

```bash
./euphorix --crud-gen demo/crud_schema/kunden_rechnungen.schema.json -o ./my_crud_app
./euphorix-httpd ./my_crud_app/httpd.json
```

**Key Capabilities:**
* **Genuine VS-UI (`std/vsui.e` + copied `html/css/` & `html/lib2/`):** Uses `vsui:page`, `vsui:theme_toggle` (Light/Dark mode), `vsui:stat_card`, `vsui:panel`, `vsui:grid` (live search, column sorting, sticky headers, mobile cards), `vsui:numinput` (DIN 5008 number formatting), and `vsui:modal`.
* **Direct Entry at Every Level:** Every nested subschema becomes a first-class entity with its own list view, parent filter/dropdowns, and full multi-level breadcrumbs up to the root entity.
* **Spacious Modals & Zero-Dependency ESP-AJAX:** Detail entries (such as invoice line items) are created and edited in spacious 2-column `vsui:modal` dialogs, and every delete triggers a confirmation popup with cascade warnings—powered by native `fetch()` calls against `/api_<entity>` (`GET`, `POST`, `PUT`, `DELETE`) with live partial panel updates and `vsToast` notifications (zero HTMX/npm required).
* **SQLite Migrations & In-Process ESP Bytecode Cache:** Generates normalized `ON DELETE CASCADE` tables (`migrations/001_initial_schema.sql`) served at ~4–25 ms per request via `euphorix-httpd`.


---

## 22. Embedded PostgreSQL 19, Exceptions (`try/catch/finally`), Profiler, WebSockets & CRUD Generator v2

### 22.1 Embedded PostgreSQL 19 & PL/pgSQL Helpers (`std/pgsql.e`)
Use `pg:open_embedded(data_dir, port, db_name)` and `pg:embedded_start(...)` to run a full embedded **PostgreSQL 19** server (`vendor/pgsql/bin`) backed by a persistent data directory, complete with **PL/pgSQL** helpers (`pg:call_proc`, `pg:call_func`, `pg:call_table`, `pg:notices`) and connection pooling (`pg:pool_open`).

### 22.2 Structured Exception Handling (`try / catch / finally / throw`) & Full Stacktraces
Euphorix provides backward-compatible structured exception handling for both explicit `throw(value)` calls and VM runtime errors (division by zero, subscript out of bounds, type-check failures):

```euphoria
try
    atom q = 100 / 0
catch err
    puts(2, "Caught: " & err & "\n")
finally
    puts(1, "Cleanup always runs (even on return)\n")
end try
```

Uncaught errors automatically print a full **call stack trace** including routine names, file paths, line numbers, and the offending source line.

### 22.3 VM Profiler (`--profile`), Tracer & Parallel Test Runner (`--test`)
* **`./euphorix --profile script.ex`** (or `profile(1)` / `profile(0)` at runtime): Records per-routine call counts, self time, and total time, printing a sorted hotspot table on exit.
* **`trace(1)` / `warning("...")`**: Lightweight routine tracing and structured runtime warnings on `stderr`.
* **`./euphorix --test [paths...] [--jobs N] [--junit report.xml]`**: Discovers `t_*.e`/`t_*.ex`, runs tests concurrently via Java 25 Virtual Threads, and optionally emits JUnit XML for CI pipelines.

### 22.4 Native RFC 6455 WebSockets (`std/http.e`) & ESP CSRF Protection (`std/esp.e`)
* **WebSockets**: `http:ws_is_upgrade(req)`, `http:ws_accept(req)`, `http:ws_connect(url)`, `http:ws_send(ws, msg)`, `http:ws_send_binary(ws, bytes)`, `http:ws_ping(ws)`, `http:ws_recv(ws, timeout_ms)` (with automatic Ping/Pong & fragmentation), and `http:ws_close(ws)`.
* **ESP CSRF Protection**: `esp:csrf_token(secret, session_id, ttl)`, `esp:csrf_field(token)`, and `esp:verify_csrf(token, secret, session_id)` using HS256 cryptographic signatures.

### 22.5 `euphorix-httpd` Hardening, ACME HTTP-01 & Observability
* **Strict Sensitive File Blocking**: Additionally blocks `.db`, `.sqlite`, `.sqlite3`, `.sqlite-wal`, `.sqlite-shm`, `.sql`, `.log`, `.bak`, `.env`, `.swp` (HTTP 403).
* **TLS Hostname Verification Enabled by Default**: Outgoing HTTPS requests verify hostnames by default (opt-out per request via `verify_ssl=0` or `EUPHORIX_INSECURE_TLS=1`).
* **ACME HTTP-01 (`acme_challenge_dir` / `--acme-dir`)**: Safely serves `/.well-known/acme-challenge/<token>` over HTTP for Let's Encrypt renewals.
* **Observability & Graceful Shutdown**: Built-in `/healthz` (JSON) and `/metrics` (Prometheus exposition format), configurable `max_request_body_mb` (`--max-body-mb`), binary-safe ESP downloads (PDF/XLSX), and `graceful_shutdown_sec`.

### 22.6 LSP 3.17 v1.2 & CRUD Generator v2
* **LSP (`euphorix --lsp`)**: Adds `textDocument/references`, `textDocument/prepareRename`, `textDocument/rename`, `workspace/symbol`, and live diagnostics for **`.esp` templates** (`euphorix-esp`).
* **CRUD Generator v2 (`--crud-gen`)**: Supports `--db sqlite|pgsql|embedded-pgsql`, optional `--auth` (PBKDF2 login, signed HttpOnly session cookie, 401 API guard), server-side pagination & sorting (`?page=&limit=&sort=&dir=&q=`), and 1-click exports (`/export_<entity>?format=csv|xlsx|pdf`).

---

## 23. Complete Command-Line Reference (CLI Options & Environment Variables)

All CLI flags can also be inspected directly from the terminal via `--help` (`./euphorix --help`, `./euphorix --serve --help`, `./euphorix --test --help`, `./euphorix --crud-gen --help`, `./euphorix-rt --help`).

### 23.1 Main CLI (`euphorix` / `eux` / `eui-java`)

Usage: `euphorix [options] [file.ex|.exb [script-args...]]` *(running without a file launches the interactive REPL)*

| Option | Description |
|---|---|
| `-b`, `--compile` | Compiles a `.ex` source file into compact standalone bytecode (`.exb`) |
| `--bind` | Bundles bytecode + a small `#!/bin/sh` launcher stub into a directly executable file (`./app`) — **without** a Java JRE (requires `euphorix-rt`/`runtime.jar` + Java 25 on the target machine) |
| `--run-bound <bin>` | Executes a file created with `--bind` directly (invoked internally by the shell stub) |
| `-o <file>`, `-o=<file>` | Output filename for `--compile` or `--bind` |
| `-t`, `--time` | Measures lexer/compiler or load time separately from VM execution time |
| `--profile`, `-profile` | Enables the VM profiler (call counts, self time, and total time per routine) |
| `--test`, `-test [...]` | Runs tests in parallel via Virtual Threads (see [23.4](#234-parallel-test-runner-euphorix---test)) |
| `--disasm`, `-disasm` | Disassembles and prints compiled or loaded bytecode instructions |
| `--lsp`, `-lsp` | Starts the Language Server Protocol (LSP 3.17) server over `stdio` |
| `--serve`, `--httpd [...]` | Starts the hybrid HTTP/HTTPS + ESP web server (see [23.3](#233-web-server-euphorix---serve--euphorix-httpd)) |
| `--crud-gen`, `--generate-crud [...]` | Generates a cascading CRUD web app from a JSON schema (see [23.5](#235-crud-generator-euphorix---crud-gen)) |
| `-w`, `--watch` | Watches script and directory and restarts automatically on file changes |
| `-i <dir>`, `-I <dir>` *(also `=dir`)* | Appends a directory to the include search paths |
| `-D <TAG>`, `-d <TAG>` *(also `-DTAG` / `=TAG`)* | Defines a preprocessor symbol for `ifdef` |
| `-c <eu.cfg>`, `-c=<eu.cfg>` | Loads include paths (`-i`) and defines (`-D`) from a configuration file |
| `-e "code"` | Evaluates a Euphoria code snippet directly without a file |
| `-batch`, `--batch` | OpenEuphoria compatibility flag (batch mode) |
| `-v`, `--version` | Prints the Euphorix version string |
| `-h`, `--help` | Displays the main CLI help summary |

> **Clarification: `--compile` vs. `--bind` vs. `tools/build_standalone.sh --app`:**
> * **`--compile` (`.exb`, a few KB):** Compiled bytecode only (no source code). Run on the target system via `./euphorix-rt app.exb` (requires Java 25 + `runtime.jar`).
> * **`--bind` (a few KB):** Appends the same bytecode to a small `#!/bin/sh` launcher stub (marker `__EUPHORIX_BOUND_PAYLOAD__`). Directly invocable as `./app`, **but does NOT include Java or `runtime.jar`** — the stub looks up `euphorix-rt`, `runtime.jar`, or `euphorix` on the target host (in `PATH`, next to the binary, or in `~/.cache/euphorix/java25-runtime/`).
> * **`./tools/build_standalone.sh --app app.ex -o app-standalone` (~43 MB):** Bundles a `jlink`-trimmed **Java 25 JRE** + `runtime.jar` + bytecode (`app.exb`) into a **single self-contained Linux x64 binary** that runs with zero preinstalled Java.

### 23.2 Bytecode Runtime (`euphorix-rt` / `runtime.jar`)

The stripped bytecode runtime (without compiler/lexer) runs precompiled `.exb` files and bound executables (`euphorix-rt [options] file.exb [args...]`).

| Option | Description |
|---|---|
| `-t`, `--time` | Measures bytecode load time and VM execution time |
| `--disasm`, `-disasm` | Prints disassembled bytecode instructions |
| `--run-bound <bin>` | Executes a bound executable binary |
| `-batch`, `--batch` | OpenEuphoria compatibility flag |
| `-v`, `--version` | Prints the runtime version |
| `-h`, `--help` | Displays the runtime help message |

### 23.3 Web Server (`euphorix --serve` / `euphorix-httpd`)

Usage: `euphorix --serve [webroot|httpd.json] [options]` or `euphorix-httpd [webroot|httpd.json] [options]`. CLI flags override settings from `httpd.json`.

| Option | Description |
|---|---|
| `--config <file>` *(also `=`)* | Loads server configuration from `httpd.json` |
| `--init-config [file]` | Writes a starter `httpd.json` template and exits |
| `--hash-password <pw>` | Generates a PBKDF2 password hash for Basic Auth in `httpd.json` |
| `--root <dir>` *(also `=`)* | Webroot directory (default: `.`) |
| `--host <addr>` *(also `=`)* | Bind address (default: `127.0.0.1`) |
| `--port`, `--http-port <n>` *(also `=`)* | HTTP port (`0` = disabled, default: `8080`) |
| `--https-port <n>` *(also `=`)* | HTTPS port (default: `8443` once TLS is enabled) |
| `--cert <fullchain.pem>` *(also `=`)* | PEM certificate / chain (with zero-downtime hot reload) |
| `--key <privkey.pem>` *(also `=`)* | PEM private key (PKCS#8 RSA/EC/Ed25519 or PKCS#1 RSA) |
| `--keystore <file.p12>` *(also `=`)* | PKCS#12 or JKS keystore (with automatic hot reload) |
| `--keystore-password <pw>` *(also `=`)* | Password for the keystore |
| `--self-signed` | Automatically generates a local self-signed dev certificate for `localhost` |
| `--self-signed-dir <dir>` | Target directory for the generated self-signed certificate |
| `--self-signed-hosts <list>` | Additional hostnames/IPs (SANs) for the self-signed certificate |
| `--tls-reload-sec <n>` *(also `=`)* | Polling interval in seconds for TLS hot reload (default: `10`) |
| `--redirect-https` | Redirects HTTP to HTTPS with `301` and enables HSTS |
| `--acme-dir <dir>` | Directory for ACME HTTP-01 challenges (`/.well-known/acme-challenge/`) |
| `--no-esp` | Disables ESP execution (static files & reverse proxy only) |
| `--no-dev-errors` | Hides ESP error details in production |
| `--dir-listing` | Enables directory listings when no index file is present |
| `--max-body-mb <n>` | Maximum request body size in MB (default: `32`) |
| `--no-metrics` | Disables the Prometheus `/metrics` endpoint |
| `--log-file <file>` *(also `=`)* | Writes access logs to a rotating log file |
| `--quiet` | Suppresses access log output on `stdout` |
| `-i <dir>`, `-I <dir>` | Additional Euphoria include directory for ESP templates |
| `-h`, `--help` | Displays all web server CLI options |

### 23.4 Parallel Test Runner (`euphorix --test`)

Usage: `euphorix --test [options] [files_or_directories...]` *(default path: `tests/`, discovers `t_*.e` and `t_*.ex`)*

| Option | Description |
|---|---|
| `-j <N>`, `--jobs <N>` | Number of parallel Virtual Thread workers (default: CPU cores) |
| `--timeout <sec>` | Per-test timeout in seconds (default: `90`) |
| `--junit <file>` | Also writes test results in JUnit XML format for CI pipelines |
| `-v`, `--verbose` | Prints output for passing tests as well |
| `-h`, `--help` | Displays the test runner help message |

### 23.5 CRUD Generator (`euphorix --crud-gen`)

Usage: `euphorix --crud-gen <schema.json> [-o <output_dir>] [options]`

| Option | Description |
|---|---|
| `-o <dir>`, `--out <dir>` | Output directory for the generated web application |
| `--db <backend>` | Database backend: `sqlite` (default), `pgsql`, or `embedded-pgsql` |
| `--pg-url <conninfo>` | PostgreSQL connection string (for `--db pgsql`) |
| `--pg-port <port>` | Port for Embedded PostgreSQL (default: `54339`) |
| `--pg-db <name>` | Database name for Embedded PostgreSQL (default: `euphorix_crud`) |
| `--auth` | Enables PBKDF2 login, signed session cookies, and API authentication |
| `--admin-user <name>` | Default admin username with `--auth` (default: `admin`) |
| `--admin-pass <pass>` | Default admin password with `--auth` (default: `admin123`) |
| `--page-size <n>` | Rows per page in list views (default: `25`) |
| `-h`, `--help` | Displays the CRUD generator help message |

### 23.6 Environment Variables & Launcher Scripts

| Variable | Effect |
|---|---|
| `EUPHORIX_INC` / `EUINC` | Path-separator-delimited list of extra include search paths |
| `EUPHORIX_NO_AOT=1` | Disables the JDK 25 AOT cache (`euphorix.aot` / `runtime.aot`) in `./euphorix` and `./euphorix-rt` (useful e.g. for long C2-JIT compute benchmarks) |
| `EUPHORIX_INSECURE_TLS=1` | Disables TLS hostname verification for outgoing HTTPS requests in `std/http.e` (for local test certificates only) |

### 23.7 User Guide: Querying PostgreSQL with AI (`tools/pg_mcp_server.ex`)

Starting with v1.2.1, Euphorix ships **`tools/pg_mcp_server.ex`**, a hardened, ready-to-use read-only **Model Context Protocol (MCP)** server (stdio). It allows non-technical users to ask natural-language questions against any PostgreSQL database — e.g., *"Show me all invoices for customer Heinz Meier with an invoice total > 1000 euros"* or *"Find all notes related to marriage"*.

The server automatically inspects the live database schema (including column comments, **foreign keys**, and **indexes**) and executes the generated `SELECT` inside a strictly isolated read-only transaction.

#### Step 1: Try It in 10 Seconds Without Installing PostgreSQL

Euphorix includes a runnable **step-by-step example application** (`examples/19_pg_mcp_client_demo.ex`) that launches the bundled Embedded PostgreSQL 19 instance with realistic ERP sample data (`kunden`, `rechnungen`, `notizen`, `synonyme`):

```bash
# 1. Display all options
./euphorix tools/pg_mcp_server.ex help

# 2. Run automated self-test (schema, queries, synonyms, 8 security checks)
./euphorix tools/pg_mcp_server.ex --selftest

# 3. Run the complete 7-step interactive client walkthrough
./euphorix examples/19_pg_mcp_client_demo.ex
```

The example demonstrates the entire stdio MCP lifecycle live: handshake → tool discovery → live schema (`get_schema`) → sample rows (`get_table_sample`) → `EXPLAIN` plan check → formatted result table for *Heinz Meier > 1000 €* → synonym search (*"Heirat"* also finds *"Eheschliessung"*) → live blocking of `DELETE FROM rechnungen`.

**With a local offline LLM (Ollama, 100% air-gapped):**
```bash
./euphorix examples/19_pg_mcp_client_demo.ex --ollama "Show all open invoices"
./euphorix examples/19_pg_mcp_client_demo.ex --ollama --model llama3 "Which customers live in Stuttgart?"
```

#### Step 2: Prepare Your Own PostgreSQL Database Safely

Always create a **dedicated read-only database role** with `SELECT` privileges limited to approved tables or views:

```sql
CREATE ROLE mcp_readonly LOGIN PASSWORD 'STRONG_PASSWORD';
GRANT CONNECT ON DATABASE mydb TO mcp_readonly;
GRANT USAGE ON SCHEMA public TO mcp_readonly;
GRANT SELECT ON TABLE public.kunden, public.rechnungen, public.notizen TO mcp_readonly;
```

**Practical Tips for Better Results:**
* **Document domain meaning with `COMMENT ON`:** Comments such as `COMMENT ON COLUMN rechnungen.betrag_brutto IS 'Gross invoice total in EUR incl. VAT';` are automatically surfaced by `get_schema`.
* **Custom synonyms (optional):** If you provide a `synonyme (gruppe_id INT, begriff TEXT)` table and `synonym_regeln (target tsquery, substitute tsquery)` view, `pg_mcp_server.ex` detects them **automatically** and instructs the LLM to use `ts_rewrite(...)` (see `start_demo_db` in `tools/pg_mcp_server.ex`).
* **Typo tolerance & vectors (optional):** `CREATE EXTENSION pg_trgm;` and `pgvector` columns are also auto-detected and advertised in the schema report.

#### Step 3: Connect to Your AI Assistant (Antigravity / Claude Desktop / Cursor)

Register the server via **stdio transport** in **`~/.gemini/config/mcp_config.json`** (Antigravity) or **`claude_desktop_config.json`** (Claude Desktop):

**Instant Demo Mode (no PostgreSQL setup required):**
```json
{
  "mcpServers": {
    "euphorix-pg-demo": {
      "command": "/path/to/euphorix",
      "args": ["/path/to/tools/pg_mcp_server.ex", "--demo"]
    }
  }
}
```

**Production Mode (your PostgreSQL database):**
```json
{
  "mcpServers": {
    "my-database": {
      "command": "/path/to/euphorix",
      "args": ["/path/to/tools/pg_mcp_server.ex"],
      "env": {
        "PG_CONN": "postgresql://mcp_readonly:STRONG_PASSWORD@127.0.0.1:5432/mydb",
        "PG_SCHEMA": "public",
        "PG_TABLES": "kunden,rechnungen,notizen",
        "PG_MAX_ROWS": "200",
        "PG_TIMEOUT_MS": "5000"
      }
    }
  }
}
```
*(Omit `PG_TABLES` to expose all tables and views in `PG_SCHEMA`.)*

#### Step 4: Example Prompts in Chat

Once connected, simply ask natural-language questions:
* *"Show me all invoices for customer Heinz Meier with a gross amount above 1000 euros."*
* *"Which customers have open invoices, and what is the total per customer?"*
* *"Find all notes related to marriage."* (automatically expands synonyms)

#### Step 5: Options, Tools & Security Overview

| Option (CLI / Env) | Default | Description |
|---|---|---|
| `--conn` / `PG_CONN` | *(empty)* | PostgreSQL connection URI (`postgresql://user:pass@host:5432/db`) |
| `--schema` / `PG_SCHEMA` | `public` | Target PostgreSQL schema |
| `--tables` / `PG_TABLES` | *(all)* | Comma-separated whitelist of allowed tables/views |
| `--max-rows` / `PG_MAX_ROWS` | `200` | Hard row limit per query (max `2000`) |
| `--timeout-ms` / `PG_TIMEOUT_MS` | `5000` | Statement timeout in milliseconds (max `30000`) |
| `--demo` / `--selftest` / `help` | – | Embedded PG 19 demo mode, self-test, or usage help |

* **Exposed MCP Tools & Resources:** `get_schema` (plus resource `pg://schema`), `get_table_sample`, `explain_sql`, `query_readonly`, and prompt `ask_database`.
* **Defense-in-Depth Security:** SQL validator (single `SELECT`/`WITH` only, blocks DML/DDL/`;`/dollar-quoting/`pg_sleep`/`pg_read_file`), `SET LOCAL TRANSACTION READ ONLY`, `statement_timeout`, hard `LIMIT`, and guaranteed `ROLLBACK` after every query.
* **Privacy Note:** When connected to cloud AI clients (e.g., Claude, Antigravity), the schema and returned query rows are sent to the cloud model. For strictly confidential data, connect the exact same MCP server to a local Ollama model (as shown in `examples/19_pg_mcp_client_demo.ex --ollama`).
