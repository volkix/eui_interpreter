# Euphorix 1.2.1 – Tutorial-Lernpfad (Kapitel 00 bis 18)

Dies ist der **zentrale Einstiegspunkt** für alle Anwender des Euphorix Frameworks.
Alle **19 Kapitel** sind vollständig lauffähig, nicht-blockierend und decken den Sprachkern, **alle 76 Module** der Standardbibliothek (`eu_include/`) sowie alle Enterprise- und CLI-Features von Euphorix 1.2.1 ab – **1:1 synchron** zur interaktiven Online-Version ([website/tutorial.html](../website/tutorial.html)).

> **Orientierung im Repository:**
> * **`tutorial/`** *(dieser Ordner)* – Strukturierter Lernpfad von 0 auf 100 (Kapitel `00`–`18`).
> * **`examples/`** – Kompakte Einzel-Feature-Rezepte (*„Wie löse ich genau Aufgabe X?“*).
> * **`demo/`** – Vollständige, interaktive Muster-Anwendungen & Webserver-Showcases zum Ausprobieren im Browser.

---

## Schnellstart: Alle 19 Kapitel auf einmal ausführen

```bash
./euphorix tutorial/alle_beispiele_ausfuehren.ex
```

Oder jedes Kapitel einzeln starten, z. B.:

```bash
./euphorix tutorial/00_einstieg_sprache.ex
./euphorix tutorial/07_datenbanken.ex
./euphorix tutorial/16_produktion_und_betrieb.ex
```

---

## Alle 19 Kapitel im Überblick

| # | Datei | Themen & behandelte Module |
|---|---|---|
| **00** | [`00_einstieg_sprache.ex`](00_einstieg_sprache.ex) | **Spracheinstieg:** Grundtypen (`integer`, `atom`, `sequence`, `object`), 1-basiertes Slicing (`$`), Copy-on-Write, Vektor-Arithmetik, `switch`, `ifdef` & `try / catch / finally / throw` |
| **01** | [`01_datenstrukturen.ex`](01_datenstrukturen.ex) | `std/sequence.e`, `std/map.e`, `std/stack.e`, `std/sort.e`, `std/search.e`, `std/serialize.e` |
| **02** | [`02_text_und_regex.ex`](02_text_und_regex.ex) | `std/text.e`, `std/regex.e`, `std/utf8.e`, `std/wildcard.e`, `std/pretty.e` |
| **03** | [`03_dateisystem_und_io.ex`](03_dateisystem_und_io.ex) | `std/io.e`, `std/filesys.e`, `std/pipeio.e` |
| **04** | [`04_mathematik_und_statistik.ex`](04_mathematik_und_statistik.ex) | `std/math.e`, `std/mathcons.e`, `std/rand.e`, `std/stats.e`, `std/primes.e`, `std/scinot.e` |
| **05** | [`05_datum_und_uhrzeit.ex`](05_datum_und_uhrzeit.ex) | `std/datetime.e` (ISO, DIN 5008, Fristen, Differenzen) |
| **06** | [`06_json_und_xml.ex`](06_json_und_xml.ex) | `std/json.e` (RFC 9535 JSONPath), `std/json_schema.e` (Draft 2020-12), `std/xml.e` (DOM, XPath 1.0, XSD) |
| **07** | [`07_datenbanken.ex`](07_datenbanken.ex) | `std/sqlite.e`, **`std/pgsql.e` (inkl. Embedded PostgreSQL 19 & PL/pgSQL)**, `std/jsondb.e` (WAL & Indizes) |
| **08** | [`08_netzwerk_und_web.ex`](08_netzwerk_und_web.ex) | `std/http.e` (**inkl. nativer RFC 6455 WebSockets `http:ws_*`**), `std/socket.e`, `std/net/*`, `std/auth.e` (PBKDF2/JWT), `std/session.e`, `std/sse.e` |
| **09** | [`09_nebenlaeufigkeit.ex`](09_nebenlaeufigkeit.ex) | `std/thread.e` (Java 25 Loom Virtual Threads), `std/channel.e` (CSP), `std/task.e`, `std/cron.e` |
| **10** | [`10_web_und_gui.ex`](10_web_und_gui.ex) | `std/esp.e` (**inkl. CSRF-Schutz**), `std/vsui.e`, `std/vstui.e`, `std/ui5.e` |
| **11** | [`11_system_und_cli.ex`](11_system_und_cli.ex) | `std/os.e`, `std/console.e`, `std/cmdline.e`, `std/get.e`, `std/error.e`, `euphoria/info.e` |
| **12** | [`12_interop_und_testing.ex`](12_interop_und_testing.ex) | `std/java.e` (JDK 25 Interop), `std/convert.e`, `std/base64.e`, `std/hash.e`, `std/types.e`, `std/flags.e`, `std/utils.e`, `std/machine.e`, `std/unittest.e`, **Exceptions, `--profile` & `--test --junit`** |
| **13** | [`13_office_und_reporting.ex`](13_office_und_reporting.ex) | `std/csv.e`, `std/excel.e` (`.xlsx`), `std/pdf_report.e` (PDF 1.4) |
| **14** | [`14_ki_mcp_rag_llm.ex`](14_ki_mcp_rag_llm.ex) | `std/llm.e`, `std/rag.e` (Hybrid FTS5 + Vektor), `std/mcp.e` & **PostgreSQL Text-to-SQL MCP-Server (`tools/pg_mcp_server.ex`)** |
| **15** | [`15_finanzsuite.ex`](15_finanzsuite.ex) | `finanz/finanz.e` & `finanz/engine.e` (47 deutsche Clean-Room Finanz- & Steuerrechner) |
| **16** | [`16_produktion_und_betrieb.ex`](16_produktion_und_betrieb.ex) | **Produktions-Suite:** `std/env.e` (`.env`), `std/log.e` (Text/JSON + Rotation), `std/migrate.e` (SQLite/PG Migrationen), `std/mail.e` (SMTP/STARTTLS/SMTPS) |
| **17** | [`17_webserver_und_crud_generator.ex`](17_webserver_und_crud_generator.ex) | **Webserver & Code-Gen:** `euphorix-httpd` / `--serve` (`httpd.json`) & **CRUD-Generator v2 (`--crud-gen`)** inkl. Live-Verifikation |
| **18** | [`18_deployment_cli_und_ide.ex`](18_deployment_cli_und_ide.ex) | **Deployment & IDE:** `--compile` (`.exb`), `--bind`, `euphorix-rt`, `build_standalone.sh --app` (~42 MB + AOT-Cache) & **LSP 3.17** (VS Code & NetBeans) |

---

## Empfohlene Lernpfade nach Rolle

* **Schnelleinstieg (15 Min):** `00` → `01` → `02` → `07`
* **Web- & ERP-Entwickler:** `00` → `07` → `08` → `10` → `16` → `17` *(dazu das ausführliche [**ESP-Praxishandbuch `ESP_GUIDE.md`**](../ESP_GUIDE.md) mit 12 kompletten Beispielen!)*
* **KI- & Datenbank-Integration:** `06` → `07` → `14` → danach [`examples/19_pg_mcp_client_demo.ex`](../examples/19_pg_mcp_client_demo.ex)
* **DevOps, Build & Auslieferung:** `12` → `16` → `17` → `18`
