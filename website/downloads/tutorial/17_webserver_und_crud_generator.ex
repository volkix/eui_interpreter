-- =============================================================================
-- Euphorix Tutorial - Kapitel 17: Hybrid-Webserver (euphorix-httpd) & CRUD-Generator v2
-- Behandelt: euphorix-httpd / --serve (httpd.json) & euphorix --crud-gen
-- Ausführen mit: ./euphorix tutorial/17_webserver_und_crud_generator.ex
-- =============================================================================

include std/os.e as os
include std/io.e as io
include std/filesys.e as fs
include std/json.e as json
include std/utils.e

puts(1, "=====================================================================\n")
puts(1, "  KAPITEL 17: Produktions-Webserver & Kaskadierender CRUD-Generator v2\n")
puts(1, "=====================================================================\n\n")

-- -----------------------------------------------------------------------------
-- 1. Hybrid HTTP/HTTPS + ESP Webserver (euphorix-httpd / euphorix --serve)
-- Ersetzt lighttpd/Nginx für statische Dateien, ESP-Templates, TLS/ACME,
-- PBKDF2-Basic-Auth, Rate-Limiting, CIDR-Filter, Reverse-Proxy & /metrics.
-- -----------------------------------------------------------------------------
puts(1, "--- 1. euphorix-httpd / --serve (httpd.json) ---\n")
sequence cfg_path = "demo/httpd/httpd.json"
if fs:file_exists(cfg_path) then
    object raw = io:read_file(cfg_path)
    object doc = json:decode(raw)
    printf(1, "Beispiel-Konfiguration geladen: %s (%d Bytes)\n", {cfg_path, length(raw)})
    puts(1, "Starten als eigenständiger Webserver:\n")
    puts(1, "  ./euphorix-httpd demo/httpd/httpd.json\n")
    puts(1, "  ./euphorix --serve demo/httpd/www --port 8080\n")
    puts(1, "PBKDF2-Passwort-Hash für Basic Auth erzeugen:\n")
    puts(1, "  ./euphorix-httpd --hash-password \"mein-geheimnis\"\n\n")
else
    puts(1, "Hinweis: Starte dieses Tutorial aus dem Euphorix-Hauptverzeichnis.\n\n")
end if


-- -----------------------------------------------------------------------------
-- 2. Kaskadierender VS-UI CRUD-Generator v2 (euphorix --crud-gen)
-- Erzeugt aus einem verschachtelten JSON-Schema (z. B. Kunden -> Rechnungen ->
-- Positionen) eine komplette Web-App mit SQLite oder Embedded PostgreSQL 19,
-- serverseitiger Pagination/Suche, CSV/Excel/PDF-Export, JSON-API & --auth!
-- -----------------------------------------------------------------------------
puts(1, "--- 2. euphorix --crud-gen (Live-Generierung aus JSON-Schema) ---\n")
sequence schema_file = "demo/crud_schema/kunden_rechnungen.schema.json"
sequence out_dir     = "/tmp/tutorial_crud_v2_demo"

if fs:file_exists(schema_file) then
    system_exec("rm -rf " & out_dir, 2)
    sequence cmd = sprintf("./euphorix --crud-gen %s -o %s --auth --page-size 10 >/dev/null 2>&1", {
        schema_file, out_dir
    })
    integer rc = system_exec(cmd, 2)
    printf(1, "CRUD-Generator Exit-Code: %d (0 = Erfolg)\n", {rc})

    sequence expected = {
        "httpd.json",
        "lib/crud_db.e",
        "migrations/001_initial_schema.sql",
        "www/index.esp",
        "www/login.esp",
        "www/export_kunden.esp"
    }
    integer ok_cnt = 0
    for i = 1 to length(expected) do
        integer ex = fs:file_exists(out_dir & "/" & expected[i])
        ok_cnt += ex
        printf(1, "  [%s] %s\n", {iff(ex, "OK", "FEHLT"), expected[i]})
    end for
    printf(1, "Erzeugte Kern-Dateien verifiziert: %d / %d\n", {ok_cnt, length(expected)})

    -- Temporäres Demo-Verzeichnis wieder aufräumen
    system_exec("rm -rf " & out_dir, 2)
    puts(1, "Temporäre CRUD-App bereinigt.\n\n")
    puts(1, "Tipp für Embedded PostgreSQL 19 Backend:\n")
    puts(1, "  ./euphorix --crud-gen demo/crud_schema/kunden_rechnungen.schema.json \\\n")
    puts(1, "             -o ./meine_pg_app --db embedded-pgsql --auth\n")
    puts(1, "  ./euphorix-httpd ./meine_pg_app/httpd.json\n")
else
    puts(1, "Schema-Datei nicht gefunden (bitte aus dem Projekt-Root starten).\n")
end if
