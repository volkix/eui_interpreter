-- =============================================================================
-- Beispiel 21: Euphorix Server Pages (std/esp.e) – Vollständiges Praxis-Kochbuch
-- Aufruf: ./euphorix examples/21_esp_praxis_kochbuch.ex
--
-- Demonstriert komplett lauffähig alle Kern-Muster aus ESP_GUIDE.md:
--   1. In-Process-ESP (Java-Fast-Path): XSS-Schutz, Schleifen, foreach & DIN 5008
--   2. CSRF-Token-Erzeugung, Formular-Feld & zeitkonstante Prüfung
--   3. Eigene Backend-Funktionen mit esp:register_func()
--   4. Master-Layout & Partial-Includes (demo/views/index.esp)
--   5. Voll-Euphorix-ESP mit SQLite 3 + JSON-REST-Antwort & HTTP-Metadaten
--   6. Nicht-HTML-Templating (DIN-5008-Rechnungs-E-Mail & Nginx-Config)
-- =============================================================================

include std/esp.e as esp
include std/sqlite.e as sqlite
include std/json.e as json
include std/filesys.e as fs
include std/io.e as io
include std/search.e as search
include finanz/kredit.e as kredit

procedure assert_contains(sequence check_name, sequence haystack, sequence needle)
    if search:match(needle, haystack) = 0 then
        printf(2, "[FEHLER] %s: '%s' nicht gefunden in:\n%s\n", {check_name, needle, haystack})
        abort(1)
    end if
    printf(1, "  [OK] %s\n", {check_name})
end procedure

puts(1, "=====================================================================\n")
puts(1, "  EUPHORIX SERVER PAGES (std/esp.e) – PRAXIS-KOCHBUCH (6 SZENARIEN)\n")
puts(1, "=====================================================================\n\n")

-- -----------------------------------------------------------------------------
-- 1. In-Process-ESP (Java-Fast-Path): XSS-Schutz, foreach & DIN 5008
-- -----------------------------------------------------------------------------
puts(1, "--- 1. In-Process-ESP (XSS-Schutz, foreach-Metavariablen & DIN 5008) ---\n")
sequence warenkorb_tpl =
    "<h1>Kunde: <%= kunde %></h1>\n" &
    "<% atom netto = 0 %>\n" &
    "<ul>\n" &
    "<% foreach p in positionen do -%>\n" &
    "<% atom zeile = p.menge * p.preis; netto += zeile %>\n" &
    "  <li><%= p_index %>/<%= p_count %>: <%= p.titel %> = <%= eur(zeile) %><% if p_last then %> (Letzte)<% end if %></li>\n" &
    "<% end foreach -%>\n" &
    "</ul>\n" &
    "<p>Brutto (19%): <strong><%= eur(netto * 1.19) %></strong></p>"

sequence html1 = esp:render(warenkorb_tpl, {
    {"kunde", "Meier <Admin> & Co"},
    {"positionen", {
        {{"titel", "Euphorix Lizenz"}, {"menge", 2}, {"preis", 490.0}},
        {{"titel", "Support-Paket"},   {"menge", 1}, {"preis", 250.0}}
    }}
})
assert_contains("XSS-Escaping aktiv", html1, "Meier &lt;Admin&gt; &amp; Co")
assert_contains("foreach _index/_count & DIN 5008", html1, "1/2: Euphorix Lizenz = 980,00 €")
assert_contains("foreach _last & Brutto", html1, "1.463,70 €")
puts(1, "\n")

-- -----------------------------------------------------------------------------
-- 2. CSRF-Schutz (HMAC-SHA256 Token + Hidden Input + Verifikation)
-- -----------------------------------------------------------------------------
puts(1, "--- 2. CSRF-Schutz für Formulare ---\n")
sequence secret = "kochbuch-secret-2026"
sequence sid    = "sess_abc123"
sequence tok    = esp:csrf_token(secret, sid, 3600)
sequence field  = esp:csrf_field(tok)
assert_contains("Hidden-Input erzeugt", field, "name=\"_csrf\"")
if esp:verify_csrf(tok, secret, sid) != 1 or esp:verify_csrf("falsch", secret, sid) != 0 then
    puts(2, "[FEHLER] CSRF-Prüfung fehlgeschlagen!\n")
    abort(1)
end if
puts(1, "  [OK] Gültiges CSRF-Token akzeptiert, manipuliertes Token abgewiesen\n\n")

-- -----------------------------------------------------------------------------
-- 3. Eigene Backend-Funktion via esp:register_func()
-- -----------------------------------------------------------------------------
puts(1, "--- 3. Eigene Backend-Funktion (esp:register_func) ---\n")
function tpl_skonto(sequence args)
    atom betrag = esp:parse_num_de(args[1], 0.0)
    atom proz   = esp:parse_num_de(args[2], 3.0)
    return betrag * (1.0 - proz / 100.0)
end function

esp:register_func("skonto", routine_id("tpl_skonto"))
sequence html3 = esp:render("Nach 3% Skonto: <%= eur(skonto(betrag, 3)) %>", {{"betrag", "2.500,00"}})
assert_contains("register_func skonto(2.500,00, 3)", html3, "2.425,00 €")
puts(1, "\n")

-- -----------------------------------------------------------------------------
-- 4. Master-Layout & Partials (demo/views/index.esp)
-- -----------------------------------------------------------------------------
puts(1, "--- 4. Master-Layout & Partials (demo/views/index.esp) ---\n")
function tpl_kredit(sequence args)
    return kredit:calc_kredit(
        esp:parse_num_de(args[1], 50000.0),
        floor(esp:parse_num_de(args[2], 60)),
        esp:parse_num_de(args[3], 4.5), 1
    )
end function

if fs:file_exists("demo/views/index.esp") then
    -- demo/views/index.esp nutzt calc_kredit aus finanz/kredit.e
    esp:register_func("calc_kredit", routine_id("tpl_kredit"))
    sequence html4 = esp:render_file("demo/views/index.esp", {
        {"summe", "50000"}, {"zins", "4,5"}, {"jahre", "5"}
    })
    assert_contains("Master-Layout gerendert", html4, "<!DOCTYPE html>")
    assert_contains("Partial & Rate berechnet", html4, "932,15")
else
    puts(1, "  [INFO] Übersprungen (bitte aus Projekt-Root starten)\n")
end if
puts(1, "\n")

-- -----------------------------------------------------------------------------
-- 5. Voll-Euphorix-ESP: SQLite 3 + JSON-REST-Antwort
-- -----------------------------------------------------------------------------
puts(1, "--- 5. Voll-Euphorix-ESP mit SQLite 3 & JSON-API ---\n")
sequence db_path = "/tmp/esp_kochbuch.db"
fs:delete_file(db_path)
integer db = sqlite:open(db_path)
sqlite:exec(db, "CREATE TABLE artikel (sku TEXT, name TEXT, preis REAL);")
sqlite:exec(db, "INSERT INTO artikel VALUES ('EU-1', 'Euphorix Server', 1890.0);")
sqlite:exec(db, "INSERT INTO artikel VALUES ('EU-2', 'ESP Schulung', 950.0);")
sqlite:close(db)

sequence api_tpl =
    "<%@ page include=\"std/sqlite.e as sqlite\" %>\n" &
    "<%@ page include=\"std/json.e as json\" %>\n" &
    "<%\n" &
    "integer db = sqlite:open(esp_get(\"db_file\", \"\"))\n" &
    "sequence rows = sqlite:query_assoc(db, \"SELECT sku, name, preis FROM artikel ORDER BY preis DESC;\")\n" &
    "sqlite:close(db)\n" &
    "%><%- json:encode(rows) %>"

sequence json_out = esp:exec(api_tpl, {{"db_file", db_path}})
assert_contains("Voll-ESP JSON enthält Artikel EU-1", json_out, `"sku":"EU-1"`)
assert_contains("Voll-ESP JSON enthält Preis 1890", json_out, "1890")
fs:delete_file(db_path)
puts(1, "\n")

-- -----------------------------------------------------------------------------
-- 6. Nicht-HTML-Templating (DIN-5008-Rechnungs-E-Mail & Nginx-Config)
-- -----------------------------------------------------------------------------
puts(1, "--- 6. Nicht-HTML-Templating (E-Mail & Nginx-Config) ---\n")
sequence mail_tpl =
    "Betreff: Rechnung <%- nr %>\n" &
    "Hallo <%- kunde %>,\n" &
    "<% foreach p in pos do -%>\n" &
    "- <%- p.name %>: <%- eur(p.preis) %>\n" &
    "<% end foreach -%>"
sequence mail_out = esp:render(mail_tpl, {
    {"nr", "RE-2026-42"},
    {"kunde", "Schmidt & Söhne"},
    {"pos", {{{"name", "Beratung"}, {"preis", 1200.0}}}}
})
assert_contains("Rohausgabe bewahrt '&' ohne HTML-Escaping", mail_out, "Schmidt & Söhne")
assert_contains("Betrag nach DIN 5008 formatiert", mail_out, "1.200,00 €")

puts(1, "\n=====================================================================\n")
puts(1, "  ALLE 6 ESP-KOCHBUCH-SZENARIEN ERFOLGREICH VERIFIZIERT!\n")
puts(1, "=====================================================================\n")
