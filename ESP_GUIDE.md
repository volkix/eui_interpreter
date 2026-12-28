# Euphorix Server Pages (`std/esp.e`) – Das ausführliche Praxis-Handbuch & Kochbuch

> **Version:** Euphorix 1.2.1 · **Modul:** `eu_include/std/esp.e` · **Webserver:** `euphorix-httpd` / `euphorix --serve`  
> **Direkt lauffähige Begleit-Beispiele:** [`examples/21_esp_praxis_kochbuch.ex`](examples/21_esp_praxis_kochbuch.ex) · [`demo/esp_demo.ex`](demo/esp_demo.ex) · [`demo/httpd/`](demo/httpd/) · [`examples/esp_non_html_demo.ex`](examples/esp_non_html_demo.ex)

---

## Inhaltsverzeichnis

1. [Warum ESP? Architektur & die zwei Ausführungs-Modi](#1-warum-esp-architektur--die-zwei-ausführungs-modi)
2. [Vollständige Syntax- & Helfer-Referenz](#2-vollständige-syntax---helfer-referenz)
3. [Kontext-Variablen & HTTP-Lifecycle unter `euphorix-httpd`](#3-kontext-variablen--http-lifecycle-unter-euphorix-httpd)
4. [12 komplette Praxis-Beispiele (Copy & Paste)](#4-12-komplette-praxis-beispiele-copy--paste)
   - [Beispiel 1: Hallo Welt, XSS-Schutz & Whitespace-Trimming](#beispiel-1-hallo-welt-xss-schutz--whitespace-trimming)
   - [Beispiel 2: Bedingungen, Schleifen, `foreach`-Metavariablen & DIN 5008](#beispiel-2-bedingungen-schleifen-foreach-metavariablen--din-5008)
   - [Beispiel 3: Master-Layout (`<%@ layout %>`) & Partials (`<%@ include %>`)](#beispiel-3-master-layout--partials)
   - [Beispiel 4: GET-/POST-Formular mit Validierung & PRG-Redirect](#beispiel-4-get-post-formular-mit-validierung--prg-redirect)
   - [Beispiel 5: CSRF-Schutz für Formulare (`csrf_token` / `verify_csrf`)](#beispiel-5-csrf-schutz-für-formulare)
   - [Beispiel 6: Login, HttpOnly-Cookies & Server-Sessions](#beispiel-6-login-httponly-cookies--server-sessions)
   - [Beispiel 7: SQLite-3-Fachseite (Suche, Liste & Anlegen) im Voll-ESP-Modus](#beispiel-7-sqlite-3-fachseite-suche-liste--anlegen)
   - [Beispiel 8: Embedded PostgreSQL 19 & PL/pgSQL direkt aus `.esp`](#beispiel-8-embedded-postgresql-19--plpgsql-direkt-aus-esp)
   - [Beispiel 9: JSON-REST-API-Endpunkt als `.esp` (Statuscodes & Header)](#beispiel-9-json-rest-api-endpunkt-als-esp)
   - [Beispiel 10: Live-Downloads (PDF-Rechnung & Excel `.xlsx`) aus `.esp`](#beispiel-10-live-downloads-pdf-rechnung--excel-xlsx-aus-esp)
   - [Beispiel 11: Multipart-Datei-Upload in `.esp`](#beispiel-11-multipart-datei-upload-in-esp)
   - [Beispiel 12: Nicht-HTML-Templating (Rechnungs-E-Mail + SMTP, Nginx-Config, Markdown)](#beispiel-12-nicht-html-templating-e-mail-nginx-config-markdown)
   - [Beispiel 13: Reaktives 3-stufiges Master-Detail mit VS-UI + ESP (Muster 2 auf `euphorix-httpd`)](#beispiel-13-reaktives-3-stufiges-master-detail-mit-vs-ui--esp-muster-2)
5. [Eigene Backend-Funktionen (`esp:register_func`), `esp:serve_dir` & Fehlerseiten](#5-eigene-backend-funktionen-espregister_func-espserve_dir--fehlerseiten)
6. [Produktionsbetrieb mit `euphorix-httpd`, Sicherheit & Performance](#6-produktionsbetrieb-mit-euphorix-httpd-sicherheit--performance)
7. [Vollständige API-Referenz aller 30 öffentlichen `std/esp.e`-Routinen](#7-vollständige-api-referenz-aller-30-öffentlichen-stdespe-routinen)

---

## 1. Warum ESP? Architektur & die zwei Ausführungs-Modi

Mit **Euphorix Server Pages (`std/esp.e`)** schreibst du dynamische Webseiten, REST-Endpunkte, E-Mails, Rechnungen und Konfigurationsdateien **ohne Build-Step, ohne Node/npm und ohne String-Konkatenations-Salat** (`html &= "..."`). Änderungen an einer `.esp`-Datei wirken sofort nach `F5` im Browser (**Hot-Reload**).

### Die zwei automatischen Ausführungs-Modi

Du musst den Modus **niemals manuell umschalten** – `std/esp.e` und `euphorix-httpd` erkennen anhand des Inhalts deiner `.esp`-Datei automatisch den jeweils schnellsten passenden Pfad:

| Eigenschaft | Modus 1: Standard- / In-Process-ESP | Modus 2: Voll-Euphorix-ESP (JSP-Modus) |
|---|---|---|
| **Wann automatisch aktiv?** | Kein `<%@ page ... %>`, kein `<%! ... %>`, kein `include`/`function`/`procedure`/`switch` | Sobald `<%@ page include="..." %>`, `<%! ... %>` oder `include`/`function`/`procedure`/`switch` vorkommt |
| **Technik unter der Haube** | **Nativer Java-Fast-Path (`EspFastRenderer.java`)** mit AST-Cache (ohne VM-Overhead!); bei Layouts/Includes/`register_func` automatischer Fallback auf `std/esp.e` | Einmaliges Transpilieren & Kompilieren in Euphorix-Bytecode (`CompiledEspPage` + `vmPool` in `euphorix-httpd`, automatischer Hot-Reload bei Dateiänderung) |
| **Sprachumfang** | `<%= %>`, `<%- %>`, `if/elsif/else`, `for`, `foreach` (`_index`/`_first`/`_last`), `while`, Variablen, Dot-Access, alle eingebauten Helfer (`eur`, `num`, `pct`, `now`, ...) | **100 % der kompletten Euphorix-Sprache + alle 76 Standardmodule** (`sqlite`, `pgsql`, `json`, `pdf_report`, `excel`, `auth`, `mail`, `finanz/*`, `try/catch`, ...) |
| **Durchsatz *(gemessen, 16 Threads)*** | **~33.600 req/s** *(p50: **0,31 ms**, ~229 MB RSS)* | **~2.300+ req/s** *(selbst inkl. `sqlite:open` + `query` + `close` je Request!)* |
| **Ideal für** | Ansichten, Dashboards, Landingpages, E-Mails, Configs, Markdown | Datenbank-Seiten, CRUD-Masken, JSON-APIs, Exporte (PDF/XLSX), Login & Sessions |

### Schnellstart in 10 Sekunden

```bash
# 1. Komplettes ESP-Kochbuch direkt auf der Konsole testen:
./euphorix examples/21_esp_praxis_kochbuch.ex

# 2. Beliebiges Verzeichnis mit .esp-Dateien sofort als Webserver starten:
./euphorix --serve demo/httpd/www --port 8080

# 3. Oder mit Produktions-Konfiguration (HTTPS, VHosts, Basic Auth, Proxy):
./euphorix-httpd demo/httpd/httpd.json
```

---

## 2. Vollständige Syntax- & Helfer-Referenz

### 2.1 Alle Template-Tags (JSP-Stil & PHP-Stil)

| JSP-Stil | PHP-Stil | Wirkung |
|---|---|---|
| `<%= ausdruck %>` | `<?= ausdruck ?>` | **HTML-escapte Ausgabe** (`&`, `<`, `>`, `"`, `'` werden sicher maskiert → XSS-Schutz!) |
| `<%- ausdruck %>` | `<?- ausdruck ?>` | **Rohe Ausgabe** ohne Escaping (für bewusstes HTML, `vsui:*`-Widgets, `<%- body %>` im Layout, E-Mails, Configs, JSON) |
| `<% code %>` | `<?eu code ?>` | **Code-Block** (`if/elsif/else/end if`, `for`, `foreach`, `while`, Zuweisungen, im Voll-Modus beliebiger Euphorix-Code) |
| `<% code -%>` | `<?eu code -?>` | **Whitespace-Trimming:** schluckt den direkt folgenden Zeilenumbruch (`\r\n` oder `\n`) – ideal für saubere Text-/Config-/Markdown-Ausgaben |
| `<%-- kommentar --%>` | — | **Serverseitiger Kommentar** (erscheint niemals im ausgelieferten HTML/Text) |
| `<%@ include "pfad.esp" %>` | — | **Partial-Include** (bindet eine andere `.esp`-Datei rekursiv relativ zur aktuellen Datei ein) |
| `<%@ layout "layouts/base.esp" %>` | — | **Master-Layout** (rendert die Seite in die Variable `body` und bettet sie in das Layout ein) |
| `<%@ page include="std/sqlite.e as sqlite" %>` | — | **Modul-Import** (aktiviert automatisch den Voll-Euphorix-Modus; beliebig viele `<%@ page include="..." %>`-Zeilen erlaubt) |
| `<%! function f(...) ... end function %>` | — | **Top-Level-Deklarationen** (eigene Funktionen, Prozeduren, Konstanten außerhalb der Render-Routine – aktiviert Voll-Euphorix-Modus) |

### 2.2 Eingebaute Helfer im In-Process-ESP-Modus

* **Kaufmännisch / DIN 5008:**
  * `eur(wert)` → `"1.234,56 €"`
  * `num(wert, nk)` → `"1.234,56"` (Standard `nk = 2`)
  * `pct(wert, nk)` → `"4,50 %"`
  * `parse_num(str, default)` → robustes Parsen deutscher (`"1.250,50"`) & englischer (`"1250.50"`) Zahlen
* **Mathematik:** `floor(x)`, `ceil(x)`, `round(x, nk)`, `abs(x)`, `min(a, b)`, `max(a, b)`, `int(x)`
* **Text:** `upper(s)`, `lower(s)`, `trim(s)`, `escape_html(s)` / `esc(s)`, `len(x)` / `length(x)`, `str(x)`, `sprintf(fmt, args)`, `replace(s, alt, neu)`, `join(liste, sep)`
* **Prüfungen & Fallbacks:** `empty(x)` (`1` bei leerem String/Liste), `default(x, fallback)`, `iff(cond, a, b)`, `has(map, key)`, `get(map, key, def)`
* **Datum & Zeit:** `date_de()` (`"28.12.2026"`), `now()` (`"28.12.2026 01:55:10"`)
* **Schleifen-Metavariablen bei `<% foreach pos in liste do %>`:**
  * `pos_index` (1-basierter Zähler: `1, 2, 3, ...`)
  * `pos_count` (Gesamtanzahl der Elemente)
  * `pos_first` (`1` im ersten Durchlauf, sonst `0`)
  * `pos_last` (`1` im letzten Durchlauf, sonst `0`)

### 2.3 Hilfsfunktionen im Voll-Euphorix-ESP-Modus

Im Voll-Euphorix-Modus stehen innerhalb von `<% ... %>`, `<%= ... %>` und `<%- ... %>` automatisch folgende Hilfsfunktionen sowie der gesamte `esp:`-Namespace bereit:

* `esp_get(key, def_val = "")` – liest beliebigen Kontextwert (Query-, POST-Parameter, Header, Cookie, Kontext-Variable)
* `esp_num(key, def_val = 0.0)` – liest und parst einen numerischen Parameter fehlertolerant (DIN 5008 + US)
* `esp_eur(val)` / `esp_fmt(val, nk = 2)` – DIN-5008-Formatierung (`1.234,56 €` bzw. `1.234,56`)
* `esp:escape_html(s)` / `esp:to_str(x)` – HTML-Escaping (XSS-Schutz, nativ in Java) & String-Konvertierung
* `esp:set_status(code)`, `esp:set_content_type(ctype)`, `esp:set_header(name, val)`, `esp:set_cookie(...)`, `esp:delete_cookie(...)`, `esp:redirect(url, status = 302)`
* `esp:csrf_token(...)`, `esp:csrf_field(...)`, `esp:verify_csrf(...)`

---

## 3. Kontext-Variablen & HTTP-Lifecycle unter `euphorix-httpd`

Wenn eine `.esp`-Datei über `euphorix-httpd` oder `euphorix --serve` aufgerufen wird, befüllt der Server den Kontext automatisch mit allen HTTP-Informationen:

| Variable | Typ / Beispiel | Beschreibung |
|---|---|---|
| `method` | `"GET"` / `"POST"` / `"PUT"` / `"DELETE"` | HTTP-Anfragemethode |
| `path` | `"/kunden/detail"` | Angefragter URL-Pfad (ohne Query-String) |
| `query_raw` | `"suche=Meier&seite=2"` | Roher Query-String |
| `scheme` | `"http"` oder `"https"` | Protokoll |
| `is_https` | `0` oder `1` | `1` bei TLS/HTTPS-Anfrage |
| `host` | `"localhost:8080"` | `Host`-Header der Anfrage |
| `client_ip` | `"127.0.0.1"` | IP-Adresse des Clients |
| `auth_user` | `"admin"` oder `""` | Authentifizierter Benutzer bei PBKDF2-Basic-Auth |
| `body` | `"{\"name\":\"Test\"}"` | Roher Request-Body (ideal für JSON-POST-APIs & VS-UI-Events; im `<%@ layout %>` enthält `body` das gerenderte Seiten-HTML) |
| `<param>` | z. B. `suche`, `name`, `betrag` | Alle URL-Query- und Formular-POST-Felder stehen direkt als Top-Level-Variablen bereit |
| `query` / `form` | `{{key, val}, ...}` | Alle Query- bzw. POST-Formularparameter als Key-Value-Liste |
| `cookies` | `{{name, val}, ...}` | Alle vom Browser gesendeten Cookies (`esp:ctx_get(cookies, "sid", "")`) |
| `headers` | `{{name, val}, ...}` | Eingehende HTTP-Header (kleingeschriebene Namen, z. B. `"x-vsui-event"`) |
| `files` | `{{field, filename, content_type, size, temp_path}, ...}` | Hochgeladene Dateien bei `multipart/form-data` (temporäre Dateien werden nach Request-Ende automatisch aufgeräumt, falls nicht wegkopiert/verschoben) |

---

## 4. 12 komplette Praxis-Beispiele (Copy & Paste)

### Beispiel 1: Hallo Welt, XSS-Schutz & Whitespace-Trimming

```html
<%-- hallo.esp (läuft im Java-Fast-Path mit ~33.600 req/s!) --%>
<!DOCTYPE html>
<html lang="de">
<head><meta charset="UTF-8"><title>Hallo ESP</title></head>
<body>
  <h1>Hallo <%= default(name, "Welt") %>!</h1>

  <%-- XSS-Schutz: <script>-Tags werden mit <%= ... %> automatisch entschärft! --%>
  <p>Sicher ausgegeben: <%= kommentar %></p>

  <%-- Rohausgabe nur für vertrauenswürdiges HTML mit <%- ... %>: --%>
  <div class="badge"><%- badge_html %></div>

  <p><small>Gerendert am <%= now() %> über <%= upper(scheme) %></small></p>
</body>
</html>
```

Aufruf direkt aus Euphorix:
```euphoria
include std/esp.e as esp

sequence html = esp:render_file("hallo.esp", {
    {"name", "Volker"},
    {"kommentar", "<script>alert('XSS')</script> & sauber!"},
    {"badge_html", "<strong>Aktiv</strong>"},
    {"scheme", "https"}
})
-- Ergebnis für kommentar: &lt;script&gt;alert(&#39;XSS&#39;)&lt;/script&gt; &amp; sauber!
```

---

### Beispiel 2: Bedingungen, Schleifen, `foreach`-Metavariablen & DIN 5008

```html
<%-- warenkorb.esp --%>
<% atom netto = 0 %>
<table>
  <thead>
    <tr><th>#</th><th>Artikel</th><th>Menge</th><th>Einzelpreis</th><th>Gesamt</th></tr>
  </thead>
  <tbody>
  <% foreach p in positionen do -%>
    <% atom zeile = p.menge * p.preis; netto += zeile %>
    <tr class="<%= iff(p_first, "erste-zeile", "") %>">
      <td><%= p_index %> / <%= p_count %></td>
      <td><%= p.titel %></td>
      <td><%= p.menge %></td>
      <td><%= eur(p.preis) %></td>
      <td><strong><%= eur(zeile) %></strong></td>
    </tr>
  <% end foreach -%>
  </tbody>
</table>

<% if netto >= 100.0 then %>
  <p class="ok">Versandkostenfrei! Netto: <%= eur(netto) %> | Brutto (19 %): <%= eur(netto * 1.19) %></p>
<% else %>
  <p>Noch <%= eur(100.0 - netto) %> bis zum kostenlosen Versand.</p>
<% end if %>
```

---

### Beispiel 3: Master-Layout (`<%@ layout %>`) & Partials (`<%@ include %>`)

**`www/layouts/base.esp`** (Master-Layout):
```html
<!DOCTYPE html>
<html lang="de">
<head>
  <meta charset="UTF-8">
  <title><%= default(page_title, "Euphorix App") %></title>
  <link rel="stylesheet" href="/style.css">
</head>
<body>
  <%@ include "../partials/_nav.esp" %>
  <main class="container">
    <%- body %>
  </main>
  <footer>&copy; 2026 Euphorix ERP · Stand: <%= date_de() %></footer>
</body>
</html>
```

**`www/partials/_nav.esp`** (Dateien mit führendem `_` blockt `euphorix-httpd` automatisch vor direktem Browser-Zugriff mit `403 Forbidden`!):
```html
<nav class="topbar">
  <a href="/">Start</a>
  <a href="/kunden">Kunden</a>
  <a href="/rechnungen">Rechnungen</a>
</nav>
```

**`www/dashboard.esp`** (Inhaltsseite):
```html
<%@ layout "layouts/base.esp" %>
<% sequence page_title = "Dashboard" %>
<h1>Willkommen im Cockpit</h1>
<p>Offene Rechnungen: <strong><%= offene_anzahl %></strong> (<%= eur(offene_summe) %>)</p>
```

---

### Beispiel 4: GET-/POST-Formular mit Validierung & PRG-Redirect

Das **PRG-Muster (Post → Redirect → Get)** verhindert doppelte Formular-Übermittlungen beim Neuladen mit `F5`:

```html
<%@ page include="std/text.e as text" %>
<%
sequence fehler = ""
sequence firma  = text:trim(esp_get("firma", ""))
atom     budget = esp_num("budget", 0.0)

if equal(esp_get("method", "GET"), "POST") then
    if length(firma) < 2 then
        fehler = "Bitte geben Sie mindestens 2 Zeichen für den Firmennamen ein."
    elsif budget <= 0 then
        fehler = "Das Budget muss größer als 0,00 € sein."
    else
        -- Hier speichern (z. B. in SQLite/PostgreSQL), dann sauber weiterleiten:
        esp:redirect("/danke?firma=" & firma, 303)
    end if
end if
%>
<!DOCTYPE html>
<html lang="de">
<body>
  <h1>Neues Projekt anlegen</h1>
  <% if length(fehler) > 0 then %>
    <div class="alert-error"><%= fehler %></div>
  <% end if %>

  <form method="POST" action="/projekt_neu">
    <label>Firma: <input name="firma" value="<%= firma %>" required></label><br>
    <label>Budget (€): <input name="budget" value="<%= esp_fmt(budget, 2) %>"></label><br>
    <button type="submit">Speichern</button>
  </form>
</body>
</html>
```

---

### Beispiel 5: CSRF-Schutz für Formulare (`csrf_token` / `verify_csrf`)

Seit Euphorix 1.2 schützt `std/esp.e` jedes Formular mit zeitlich begrenzten **HMAC-SHA256-CSRF-Tokens** (ohne externe Bibliothek):

```html
<%@ page include="std/env.e as env" %>
<%
sequence secret = env:get("APP_SECRET", "lokaler-dev-schluessel-bitte-aendern")
sequence sid    = esp:ctx_get(esp_get("cookies", {}), "EUI_SESSION", "anon")
sequence msg    = ""

if equal(esp_get("method", "GET"), "POST") then
    sequence sent_tok = esp_get("_csrf", "")
    if not esp:verify_csrf(sent_tok, secret, sid) then
        esp:set_status(403)
        msg = "Ungültiges oder abgelaufenes Sicherheits-Token (CSRF)!"
    else
        msg = "Überweisung sicher freigegeben!"
    end if
end if

sequence tok = esp:csrf_token(secret, sid, 3600) -- 1 Stunde gültig
%>
<form method="POST">
  <%- esp:csrf_field(tok) %>
  <input name="empfaenger" placeholder="IBAN">
  <button type="submit">Freigeben</button>
</form>
<% if length(msg) > 0 then %><p><strong><%= msg %></strong></p><% end if %>
```

---

### Beispiel 6: Login, HttpOnly-Cookies & Server-Sessions

```html
<%@ page include="std/auth.e as auth" %>
<%@ page include="std/session.e as sess" %>
<%
-- Beispiel-Hash (in Produktion aus DB laden!)
constant ADMIN_HASH = auth:hash_password("Geheim!2026")

sequence fehler = ""
sequence user   = esp_get("user", "")
sequence pass   = esp_get("pass", "")

if equal(esp_get("method", "GET"), "POST") then
    if equal(user, "admin") and auth:verify_password(pass, ADMIN_HASH) then
        sequence sr  = sess:start("")
        sequence sid = sr[1]
        sess:set(sid, "user", "admin")
        sess:set(sid, "rolle", "Administrator")

        -- HttpOnly + SameSite=Lax Cookie setzen (8 Stunden gültig)
        esp:set_cookie("EUI_SESSION", sid, 28800, "/", 1, 0, "Lax")
        esp:redirect("/intern", 303)
    else
        esp:set_status(401)
        fehler = "Benutzername oder Passwort falsch."
    end if
end if
%>
<form method="POST" action="/login">
  <h1>Anmeldung</h1>
  <% if length(fehler) > 0 then %><p class="err"><%= fehler %></p><% end if %>
  <input name="user" value="<%= user %>" placeholder="Benutzer">
  <input name="pass" type="password" placeholder="Passwort">
  <button type="submit">Einloggen</button>
</form>
```

Logout in **`www/logout.esp`** (5 Zeilen):
```html
<%@ page include="std/session.e as sess" %>
<%
sequence sid = esp:ctx_get(esp_get("cookies", {}), "EUI_SESSION", "")
if length(sid) > 0 then sess:destroy(sid) end if
esp:delete_cookie("EUI_SESSION", "/")
esp:redirect("/login", 302)
%>
```

---

### Beispiel 7: SQLite-3-Fachseite (Suche, Liste & Anlegen)

```html
<%@ page include="std/sqlite.e as sqlite" %>
<%@ page include="std/text.e as text" %>
<%
integer db = sqlite:open("data/erp.db")
sqlite:exec(db, "PRAGMA journal_mode=WAL;")
sqlite:exec(db, "CREATE TABLE IF NOT EXISTS kunden (id INTEGER PRIMARY KEY AUTOINCREMENT, firma TEXT NOT NULL, stadt TEXT, umsatz REAL DEFAULT 0);")

-- Neuen Kunden via POST anlegen
if equal(esp_get("method", "GET"), "POST") then
    sequence firma = text:trim(esp_get("firma", ""))
    sequence stadt = text:trim(esp_get("stadt", ""))
    atom umsatz    = esp_num("umsatz", 0.0)
    if length(firma) > 0 then
        sqlite:exec(db, "INSERT INTO kunden (firma, stadt, umsatz) VALUES (?, ?, ?);", {firma, stadt, umsatz})
        sqlite:close(db)
        esp:redirect("/kunden", 303)
    end if
end if

-- Suche (parametrisiert -> 100% SQL-Injection-sicher!)
sequence q = text:trim(esp_get("q", ""))
sequence rows
if length(q) > 0 then
    rows = sqlite:query(db, "SELECT id, firma, stadt, umsatz FROM kunden WHERE firma LIKE ? ORDER BY umsatz DESC;", {"%" & q & "%"})
else
    rows = sqlite:query(db, "SELECT id, firma, stadt, umsatz FROM kunden ORDER BY umsatz DESC LIMIT 50;")
end if
sqlite:close(db)
%>
<!DOCTYPE html>
<html lang="de">
<body>
  <h1>Kundenverzeichnis (<%= length(rows) %>)</h1>

  <form method="GET">
    <input name="q" value="<%= q %>" placeholder="Firma suchen...">
    <button type="submit">Filtern</button>
  </form>

  <table>
    <tr><th>ID</th><th>Firma</th><th>Stadt</th><th>Umsatz</th></tr>
    <% for i = 1 to length(rows) do %>
      <tr>
        <td><%= rows[i][1] %></td>
        <td><%= rows[i][2] %></td>
        <td><%= rows[i][3] %></td>
        <td><%= esp_eur(rows[i][4]) %></td>
      </tr>
    <% end for %>
  </table>

  <h2>Neuer Kunde</h2>
  <form method="POST">
    <input name="firma" placeholder="Firma" required>
    <input name="stadt" placeholder="Stadt">
    <input name="umsatz" placeholder="Umsatz (z. B. 12.500,00)">
    <button type="submit">Anlegen</button>
  </form>
</body>
</html>
```

---

### Beispiel 8: Embedded PostgreSQL 19 & PL/pgSQL direkt aus `.esp`

```html
<%@ page include="std/pgsql.e as pg" %>
<%
-- Verbindung zu laufendem PostgreSQL oder Embedded PostgreSQL 19
integer db = pg:open("host=127.0.0.1 port=54329 dbname=erp user=postgres")
sequence rows = {}
atom gesamt_skonto = 0.0
if db > 0 then
    rows = pg:query(db, "SELECT id, kunde, betrag FROM rechnungen WHERE betrag > $1 ORDER BY betrag DESC;", {esp_num("min", 1000.0)})
    gesamt_skonto = pg:call_func(db, "berechne_skonto", {2500.0, 3.0})
    pg:close(db)
end if
%>
<h1>Rechnungen ab <%= esp_eur(esp_num("min", 1000.0)) %></h1>
<p>Beispiel-Skonto (PL/pgSQL): <strong><%= esp_eur(gesamt_skonto) %></strong></p>
<ul>
<% for i = 1 to length(rows) do %>
  <li>#<%= rows[i][1] %> – <%= rows[i][2] %>: <strong><%= esp_eur(rows[i][3]) %></strong></li>
<% end for %>
</ul>
```

---

### Beispiel 9: JSON-REST-API-Endpunkt als `.esp`

Eine `.esp`-Datei muss kein HTML ausgeben – sie eignet sich perfekt als ultraschlanker JSON-REST-Endpunkt:

```html
<%@ page include="std/sqlite.e as sqlite" %>
<%@ page include="std/json.e as json" %>
<%
esp:set_content_type("application/json; charset=utf-8")
esp:set_header("Cache-Control", "no-store")

sequence method = esp_get("method", "GET")
integer db = sqlite:open("data/erp.db")

if equal(method, "GET") then
    sequence rows = sqlite:query_assoc(db, "SELECT id, firma, stadt, umsatz FROM kunden ORDER BY id DESC LIMIT 100;")
    sqlite:close(db)
    %><%- json:encode(rows) %><%

elsif equal(method, "POST") then
    object body = json:decode(esp_get("body", "{}"))
    sequence firma = json:get(body, "firma", "")
    if length(firma) = 0 then
        sqlite:close(db)
        esp:set_status(400)
        %>{"ok":false,"error":"Feld 'firma' ist erforderlich"}<%
    else
        sqlite:exec(db, "INSERT INTO kunden (firma, stadt, umsatz) VALUES (?, ?, ?);", {
            firma, json:get(body, "stadt", ""), json:get(body, "umsatz", 0.0)
        })
        atom new_id = sqlite:last_insert_id(db)
        sqlite:close(db)
        esp:set_status(201)
        %><%- sprintf(`{"ok":true,"id":%d}`, {new_id}) %><%
    end if

else
    sqlite:close(db)
    esp:set_status(405)
    %>{"ok":false,"error":"Method Not Allowed"}<%
end if
%>
```

---

### Beispiel 10: Live-Downloads (PDF-Rechnung & Excel `.xlsx`) aus `.esp`

`euphorix-httpd` erkennt binäre Content-Types (`application/pdf`, `application/vnd.openxmlformats-...`, `application/octet-stream`, `image/*`) automatisch und liefert Rohbytes **ohne UTF-8-Verfälschung** aus!

**`www/export_excel.esp`** (1-Klick Excel-`.xlsx`-Download):
```html
<%@ page include="std/sqlite.e as sqlite" %>
<%@ page include="std/excel.e as excel" %>
<%@ page include="std/io.e as io" %>
<%@ page include="std/filesys.e as fs" %>
<%
integer db = sqlite:open("data/erp.db")
sequence rows = sqlite:query(db, "SELECT id, firma, stadt, umsatz FROM kunden ORDER BY id;")
sqlite:close(db)

sequence tmp = sprintf("/tmp/kunden_%d.xlsx", {rand(999999)})
excel:export_table(tmp, {"ID", "Firma", "Stadt", "Umsatz EUR"}, rows)
sequence raw_bytes = io:read_file(tmp)
fs:delete_file(tmp)

esp:set_content_type("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
esp:set_header("Content-Disposition", "attachment; filename=\"kunden_export.xlsx\"")
%><%- raw_bytes %>
```

**`www/rechnung_pdf.esp`** (Live-PDF-Bericht im Browser anzeigen):
```html
<%@ page include="std/pdf_report.e as pdf" %>
<%@ page include="std/io.e as io" %>
<%@ page include="std/filesys.e as fs" %>
<%
sequence tmp = sprintf("/tmp/re_%d.pdf", {rand(999999)})
integer doc = pdf:create_report("Rechnung Nr. RE-2026-042")
pdf:add_heading(doc, "Leistungsübersicht", 1)
pdf:add_table(doc, {"Position", "Menge", "Betrag"}, {
    {"Euphorix Enterprise Support", "1", "1.490,00 EUR"},
    {"Schulungstag ESP & PG 19",    "2", "1.900,00 EUR"}
})
pdf:save_pdf(doc, tmp)
sequence pdf_bytes = io:read_file(tmp)
fs:delete_file(tmp)

esp:set_content_type("application/pdf")
esp:set_header("Content-Disposition", "inline; filename=\"RE-2026-042.pdf\"")
%><%- pdf_bytes %>
```

---

### Beispiel 11: Multipart-Datei-Upload in `.esp`

```html
<%@ page include="std/filesys.e as fs" %>
<%
sequence status_msg = ""
if equal(esp_get("method", "GET"), "POST") then
    sequence ups = esp_get("files", {})
    if length(ups) > 0 then
        -- Jeder Upload-Eintrag: {field, filename, content_type, size, temp_path}
        sequence u = ups[1]
        sequence orig_name = fs:filename(u[2]) -- Path-Traversal ausschließen!
        sequence dst_path  = "uploads/" & orig_name
        fs:create_directory("uploads")
        fs:copy_file(u[5], dst_path, 1)
        status_msg = sprintf("Datei '%s' (%d Bytes, %s) gespeichert!", {orig_name, u[4], u[3]})
    else
        status_msg = "Keine Datei ausgewählt."
    end if
end if
%>
<form method="POST" enctype="multipart/form-data">
  <input type="file" name="beleg" required>
  <button type="submit">Hochladen</button>
</form>
<% if length(status_msg) > 0 then %><p><strong><%= status_msg %></strong></p><% end if %>
```

---

### Beispiel 12: Nicht-HTML-Templating (E-Mail + SMTP, Nginx-Config, Markdown)

Bei Nicht-HTML-Formaten immer **`<%- ... %>`** (Rohausgabe) und **`-%>`** (Zeilenumbruch-Trimming) verwenden!

```euphoria
include std/esp.e as esp
include std/mail.e as mail

-- 1. DIN-5008-Rechnungs-E-Mail aus Template rendern
sequence mail_tpl =
    "Sehr geehrte(r) <%- kunde %>,\n\n" &
    "anbei Ihre Rechnung Nr. <%- nr %> vom <%- date_de() %>:\n" &
    "<% foreach p in pos do -%>\n" &
    "  - <%- p.name %>: <%- eur(p.betrag) %>\n" &
    "<% end foreach -%>\n" &
    "Gesamtbetrag (inkl. 19% MwSt): <%- eur(summe * 1.19) %>\n"

sequence mail_text = esp:render(mail_tpl, {
    {"kunde", "Frau Dr. Weber"},
    {"nr",    "RE-2026-108"},
    {"summe", 1500.0},
    {"pos", {
        {{"name", "Beratung"}, {"betrag", 1000.0}},
        {{"name", "Hosting"},  {"betrag", 500.0}}
    }}
})

-- Direkt per std/mail.e versenden:
-- sequence cfg = mail:config("smtp.firma.de", 587, "user", "pass", "starttls", "buchhaltung@firma.de")
-- mail:send(cfg, "weber@kunde.de", "Ihre Rechnung RE-2026-108", mail_text)
```

---

### Beispiel 13: Reaktives 3-stufiges Master-Detail mit VS-UI + ESP (Muster 2)

Die stärkste Kombination in Euphorix verbindet **ESP** (lesbares HTML-Layout, Clean URLs, `F5`-Hot-Reload auf `euphorix-httpd`) mit **VS-UI** (22 ERP-Widgets wie `vsui:grid`, DIN-5008-`vsui:numinput`, `vsui:theme_toggle` und **flackerfreie JSON-Partial-Patches ohne Seiten-Reload**).

Eine komplette, sofort startbare 3-stufige ERP-Demo (`Kunden → Rechnungen → Rechnungsposten`) liegt unter [`demo/vsui_esp/`](demo/vsui_esp/):
```bash
./euphorix-httpd demo/vsui_esp/httpd.json
# Im Browser öffnen: http://localhost:8093/
```

**Die 3 Design-Regeln für Master-Detail:**
1. **Multi-Tab-sicherer Kontext im DOM:** `vsui:esp_ctx_field("ctx_kunde_id", sel_kid)` rendert ein verstecktes Feld mit `data-vs-ctx="1"` – wird bei jedem Event automatisch mitgeschickt, ohne globalen Server-RAM-State.
2. **Formular-Scoping (`data-vs-form`):** Jeder Aktionsbutton sendet nur die Felder seines eigenen Formulars/Modals (`{"data-vs-form", "form_posten"}`) plus die globalen `data-vs-ctx`-Felder – keine Namenskollisionen zwischen Ebenen.
3. **Optionales Ziel-Routing (`data-vs-url`):** Standardmäßig postet `sendVsEvent` an die aktuelle `.esp`-Seite (inkl. Query-String); für sehr große Apps kann jeder Button optional auf einen eigenen Handler (`{"data-vs-url", "/api/posten.esp"}`) zeigen.

```html
<%@ page include="std/vsui.e as vsui, std/sqlite.e as sqlite" %>
<%
if vsui:is_esp_event(ctx) then
    sequence ev  = vsui:esp_event(ctx)
    sequence act = vsui:esp_action(ev)
    -- Beispiel: Neuer Posten aktualisiert gleichzeitig alle 3 Ebenen + KPI ohne Reload!
    if equal(act, "add_posten") then
        atom preis = vsui:val_num(ev, "p_preis", 0.0) -- DIN 5008 "1.250,50" automatisch geparst!
        -- ... DB-Insert ...
        %><%- vsui:esp_reply({
            vsui:grid_set_data("grid_posten", posten_rows),
            vsui:grid_set_data("grid_rechnungen", rechnungen_rows),
            vsui:patch("kpi_gesamt_val", esp_eur(gesamt)),
            vsui:clear_form("form_posten"),
            vsui:toast_show("Posten gebucht!", vsui:TOAST_SUCCESS)
        }) %><%
    end if
else
%>
<!DOCTYPE html>
<html lang="de">
<head><%- vsui:esp_head("ERP Master-Detail") %></head>
<body>
  <%- vsui:esp_ctx_field("ctx_kunde_id", 1) %>
  <%- vsui:esp_ctx_field("ctx_rechnung_id", 1) %>

  <div id="form_posten">
    <%- vsui:input("p_artikel", "", {{"placeholder", "Artikel..."}}) %>
    <%- vsui:numinput("p_preis", 0.0, 2) %>
    <%- vsui:button("btn_add", "+ Posten", {{"data-vs-click", "add_posten"}, {"data-vs-form", "form_posten"}}) %>
  </div>

  <%- vsui:grid("grid_posten", {"Artikel", "Menge", "Preis", "Summe"}, posten_rows) %>
  <%- vsui:esp_scripts() %>
</body>
</html>
<% end if %>
```

---

## 5. Eigene Backend-Funktionen (`esp:register_func`), `esp:serve_dir` & Fehlerseiten

### Eigene Euphorix-Funktion im In-Process-Template nutzbar machen

```euphoria
include std/esp.e as esp
include finanz/kredit.e as kredit

function tpl_rate(sequence args)
    atom summe   = esp:parse_num_de(args[1], 50000.0)
    integer mon  = floor(esp:parse_num_de(args[2], 60))
    atom zins    = esp:parse_num_de(args[3], 4.5)
    sequence res = kredit:calc_kredit(summe, mon, zins, 1)
    return res[1] -- Monatsrate
end function

esp:register_func("monatsrate", routine_id("tpl_rate"))

puts(1, esp:render("Rate: <%= eur(monatsrate(50000, 60, 4.5)) %>", {}))
-- Ausgabe: Rate: 932,15 €
```

### Eingebetteter Live-Dateiserver in 4 Zeilen (`std/http.e`)

```euphoria
include std/http.e as http
include std/esp.e as esp

integer srv = http:server_create("127.0.0.1", 8091)
esp:set_dev_errors(1) -- In Produktion auf 0 setzen!
esp:serve_dir(srv, "/", "demo/views")
```

---

## 6. Produktionsbetrieb mit `euphorix-httpd`, Sicherheit & Performance

### Empfohlene Produktions-`httpd.json`

```json
{
  "host": "0.0.0.0",
  "root": "./www",
  "http_port": 80,
  "https_port": 443,
  "redirect_https": true,
  "index_files": ["index.esp", "index.html"],
  "clean_esp_urls": true,
  "gzip": true,
  "esp": {
    "enabled": true,
    "dev_errors": false,
    "cache_dir": "./.esp_cache",
    "include_dirs": ["./lib"]
  },
  "error_pages": {
    "404": "404.esp",
    "500": "500.esp"
  },
  "rate_limit": { "enabled": true, "requests_per_second": 50, "burst": 100 }
}
```

### Sicherheits-Checkliste für Produktion
1. **`"dev_errors": false`** setzen, damit keine internen Pfade/Stacktraces an Endanwender gelangen.
2. **Immer `<%= ... %>` für Benutzereingaben** verwenden (`<%- ... %>` nur für bewusstes Roh-HTML oder Nicht-HTML!).
3. **Partials mit `_` benennen** (z. B. `_nav.esp`, `_header.esp`): `euphorix-httpd` blockiert den direkten Aufruf automatisch mit `HTTP 403`.
4. **Sensible Dateien geschützt:** `.env`, `.db`, `.sqlite`, `.sql`, `.log`, `.e` und `..`-Pfadtraversal werden von `euphorix-httpd` strikt mit `403 Forbidden` abgewiesen.
5. **Formulare mit `esp:csrf_token` / `esp:verify_csrf`** absichern; Session-Cookies immer mit `HttpOnly = 1` und (bei HTTPS) `Secure = 1` setzen.
6. **SQL immer parametrisiert** (`?` bei SQLite, `$1` bei PostgreSQL) – niemals Benutzereingaben in SQL-Strings kleben!

### Performance-Tipps
* **Reine Anzeige-Seiten (~33.600 req/s):** Ohne `<%@ page %>`, `<%@ layout %>` und `register_func` greift automatisch der native **Java-Fast-Path** (`EspFastRenderer`) mit AST-Cache.
* **Datenbank-Seiten (~2.300+ req/s):** Bei SQLite immer `PRAGMA journal_mode=WAL;` aktivieren; bei PostgreSQL unter hoher Last `pg:pool_open` nutzen.
* **Clean URLs:** Mit `"clean_esp_urls": true` ist `www/kunden.esp` sauber unter `/kunden` erreichbar.

---

## 7. Vollständige API-Referenz aller 30 öffentlichen `std/esp.e`-Routinen

### Rendering & Ausführung
| Routine | Rückgabe | Beschreibung |
|---|---|---|
| `esp:render(tpl, ctx = {}, base_dir = ".")` | `sequence` | Rendert Template-String on-the-fly (wählt automatisch Fast-Path, In-Process oder Voll-ESP) |
| `esp:render_file(filepath, ctx = {})` | `sequence` | Liest `.esp`-Datei frisch von Disk (Hot-Reload) und rendert sie |
| `esp:exec(tpl, ctx = {}, base_dir = ".")` | `sequence` | Führt Template explizit im Voll-Euphorix-ESP-Modus aus |
| `esp:exec_file(filepath, ctx = {})` | `sequence` | Führt `.esp`-Datei explizit im Voll-Euphorix-ESP-Modus aus |
| `esp:transpile(tpl, base_dir = ".")` | `sequence` | Transpiliert ESP-Template in eigenständigen Euphorix-Quellcode |
| `esp:transpile_inproc(filepath)` | `sequence` | Intern für `euphorix-httpd`: liefert `{is_jsp, eu_code, deps, layout, err}` |
| `esp:http_response(filepath, ctx = {}, status = 200)` | `sequence` | Rendert `.esp`-Datei direkt als `std/http.e`-Response |
| `esp:serve_dir(srv_id, url_prefix, views_dir, ctx_builder_rid = -1)` | `procedure` | Startet einen Live-ESP-Dateiserver auf einem `std/http.e`-Server |

### HTTP-Response-Steuerung (innerhalb von `.esp`-Seiten)
| Routine | Rückgabe | Beschreibung |
|---|---|---|
| `esp:reset_response()` | `procedure` | Setzt Status, Content-Type und Header für den aktuellen Request zurück |
| `esp:set_status(code)` | `procedure` | Setzt den HTTP-Statuscode (z. B. `201`, `400`, `403`, `404`) |
| `esp:set_content_type(ctype)` | `procedure` | Setzt `Content-Type` (z. B. `application/json`, `application/pdf`, `text/csv`) |
| `esp:set_header(name, val)` | `procedure` | Fügt einen beliebigen HTTP-Response-Header hinzu (z. B. `Content-Disposition`) |
| `esp:set_cookie(name, val, max_age=-1, path="/", http_only=1, secure=0, same_site="Lax")` | `procedure` | Sendet einen `Set-Cookie`-Header (standardmäßig `HttpOnly`, `SameSite=Lax`) |
| `esp:delete_cookie(name, path = "/")` | `procedure` | Löscht ein Browser-Cookie (`Max-Age=0`) |
| `esp:redirect(url, status = 302)` | `procedure` | Sendet HTTP-Weiterleitung (`302` / `303` / `301`) mit `Location`-Header |
| `esp:get_response_meta()` / `esp:encode_response_meta()` | `sequence` | Liefert die gesammelten Response-Metadaten (Status, Content-Type, Header) |

### Sicherheit (XSS & CSRF)
| Routine | Rückgabe | Beschreibung |
|---|---|---|
| `esp:escape_html(s)` | `sequence` | Maskiert `&`, `<`, `>`, `"`, `'` nativ in Java (XSS-Schutz) |
| `esp:csrf_token(secret, session_id = "", ttl_secs = 3600)` | `sequence` | Erzeugt ein signiertes HMAC-SHA256-CSRF-Token mit Ablaufzeit |
| `esp:csrf_field(token, field_name = "_csrf")` | `sequence` | Rendert `<input type="hidden" name="_csrf" value="...">` |
| `esp:verify_csrf(token, secret, session_id = "")` | `integer` | Verifiziert das CSRF-Token zeitkonstant (`1` = gültig, `0` = ungültig) |

### Konfiguration, Kontext & Hilfsfunktionen
| Routine | Rückgabe | Beschreibung |
|---|---|---|
| `esp:register_func(name, rid)` | `procedure` | Registriert eine eigene Euphorix-Funktion für In-Process-Templates |
| `esp:set_dev_errors(enabled)` | `procedure` | Aktiviert/deaktiviert ausführliche Entwickler-Fehlerseiten (`1` / `0`) |
| `esp:set_cache_dir(dir_path)` | `procedure` | Legt das Cache-Verzeichnis für transpilierte ESP-Skripte fest |
| `esp:set_euphorix_bin(bin_path)` | `procedure` | Konfiguriert den Interpreter-Pfad für Subprozess-ESP-Aufrufe |
| `esp:get_last_error()` | `sequence` | Liefert die letzte Template-Fehlermeldung (oder `""` bei Erfolg) |
| `esp:format_num_de(val, nk = 2)` | `sequence` | Formatiert Zahl nach DIN 5008 nativ in Java (z. B. `"12.345,67"`) |
| `esp:parse_num_de(v, def_val = 0.0)` | `atom` | Parst deutsche/englische Zahlenstrings robust in ein `atom` |
| `esp:ctx_get(ctx, key, def_val = "")` | `object` | Liest Wert aus Kontext-Liste `{{key, val}, ...}` |
| `esp:ctx_has(ctx, key)` | `integer` | Prüft, ob Schlüssel im Kontext vorhanden ist (`1` / `0`) |
| `esp:ctx_set(ctx, key, val)` | `sequence` | Setzt oder aktualisiert ein Schlüssel-Wert-Paar im Kontext |
| `esp:url_decode(s)` / `esp:parse_query(query_str)` | `sequence` | Dekodiert URL-Strings und parst Query-Parameter in eine Kontext-Liste |
| `esp:is_string(x)` / `esp:to_str(x)` | `integer` / `sequence` | Prüft auf flachen String bzw. konvertiert beliebige Werte in einen String |
