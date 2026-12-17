-- Testsuite: HttpdServer Hardening (/healthz, /metrics, ACME, .db-Block),
--            LSP v1.2 (References, Rename, Workspace Symbols, .esp Diagnostics)
--            & CRUD-Generator v2 (Pagination, Sortierung, CSV/XLSX/PDF-Export, --auth & --db embedded-pgsql)
include std/unittest.e
include std/http.e as http
include std/io.e as io
include std/filesys.e as fs
include std/pipeio.e as pipeio
include std/json.e as json
include std/os.e as os
include std/pgsql.e as pg

function wait_for_http(sequence url, integer max_tries = 120)
    for i = 1 to max_tries do
        object r = http:request("GET", url, "", {}, 1000, 0, 0)
        if sequence(r) and r[http:STATUS] > 0 then
            return 1
        end if
        os:sleep(0.1)
    end for
    return 0
end function

-- =============================================================================
-- 1. HttpdServer Hardening: .db/.sqlite/.sql/.log/.bak gesperrt, /healthz, /metrics, ACME
-- =============================================================================
sequence hdir = "/tmp/euphorix_httpd_hardening_test"
if fs:file_exists(hdir) then integer rm0 = fs:remove_directory(hdir, 1) end if
integer md1 = fs:create_directory(hdir & "/www")
integer md2 = fs:create_directory(hdir & "/acme")

integer w1 = io:write_file(hdir & "/www/index.html", "<h1>OK</h1>")
integer w2 = io:write_file(hdir & "/www/secret.db", "SQLite format 3")
integer w3 = io:write_file(hdir & "/www/backup.sql", "DROP TABLE users;")
integer w4 = io:write_file(hdir & "/www/app.log", "secret log line")
integer w5 = io:write_file(hdir & "/www/prod.env", "API_KEY=12345")
integer w6 = io:write_file(hdir & "/acme/test-token-12345678", "acme-key-auth-ok-999")

integer hport = 18941
sequence hcfg = sprintf(
    "{\"host\":\"127.0.0.1\",\"root\":\"./www\",\"http_port\":%d,\"acme_challenge_dir\":\"./acme\",\"access_log\":false,\"esp\":{\"enabled\":false}}",
    {hport}
)
integer w7 = io:write_file(hdir & "/httpd.json", hcfg)

object hp = pipeio:exec("./euphorix-httpd " & hdir & "/httpd.json", pipeio:create())
test_true("HttpdServer started", sequence(hp))
sequence base_url = sprintf("http://127.0.0.1:%d", {hport})
test_true("HttpdServer listening", wait_for_http(base_url & "/healthz"))

-- /healthz
sequence r_health = http:get(base_url & "/healthz")
test_equal("/healthz returns 200", 200, r_health[http:STATUS])
test_true("/healthz contains status ok", match("\"status\":\"ok\"", r_health[http:BODY]) > 0)

-- /metrics (Prometheus)
sequence r_metrics = http:get(base_url & "/metrics")
test_equal("/metrics returns 200", 200, r_metrics[http:STATUS])
test_true("/metrics contains Prometheus counters", match("euphorix_httpd_requests_total", r_metrics[http:BODY]) > 0)

-- ACME HTTP-01 Challenge
sequence r_acme = http:get(base_url & "/.well-known/acme-challenge/test-token-12345678")
test_equal("ACME HTTP-01 returns 200", 200, r_acme[http:STATUS])
test_equal("ACME HTTP-01 returns token content", "acme-key-auth-ok-999", r_acme[http:BODY])

-- Gesperrte sensible Dateiendungen (.db, .sql, .log, .env)
sequence r_db = http:get(base_url & "/secret.db")
test_equal(".db blocked with 403", 403, r_db[http:STATUS])
sequence r_sql = http:get(base_url & "/backup.sql")
test_equal(".sql blocked with 403", 403, r_sql[http:STATUS])
sequence r_log = http:get(base_url & "/app.log")
test_equal(".log blocked with 403", 403, r_log[http:STATUS])
sequence r_env = http:get(base_url & "/prod.env")
test_equal(".env blocked with 403", 403, r_env[http:STATUS])

integer hkill = pipeio:kill(hp)
integer rmh = fs:remove_directory(hdir, 1)

-- =============================================================================
-- 2. LSP v1.2: References, PrepareRename, Rename, Workspace Symbols & .esp Diagnostics
-- =============================================================================
function lsp_frame(sequence json_body)
    return sprintf("Content-Length: %d\r\n\r\n%s", {length(json_body), json_body})
end function

sequence lsp_input = ""
lsp_input &= lsp_frame("{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{}}")
lsp_input &= lsp_frame("{\"jsonrpc\":\"2.0\",\"method\":\"textDocument/didOpen\",\"params\":{\"textDocument\":{\"uri\":\"file:///tmp/lsp_demo.ex\",\"languageId\":\"euphoria\",\"version\":1,\"text\":\"function calc_tax(atom x)\\n    return x * 0.19\\nend function\\natom t = calc_tax(100)\\n\"}}}")
lsp_input &= lsp_frame("{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"textDocument/references\",\"params\":{\"textDocument\":{\"uri\":\"file:///tmp/lsp_demo.ex\"},\"position\":{\"line\":0,\"character\":12}}}")
lsp_input &= lsp_frame("{\"jsonrpc\":\"2.0\",\"id\":3,\"method\":\"textDocument/prepareRename\",\"params\":{\"textDocument\":{\"uri\":\"file:///tmp/lsp_demo.ex\"},\"position\":{\"line\":0,\"character\":12}}}")
lsp_input &= lsp_frame("{\"jsonrpc\":\"2.0\",\"id\":4,\"method\":\"textDocument/rename\",\"params\":{\"textDocument\":{\"uri\":\"file:///tmp/lsp_demo.ex\"},\"position\":{\"line\":0,\"character\":12},\"newName\":\"calc_vat\"}}")
lsp_input &= lsp_frame("{\"jsonrpc\":\"2.0\",\"id\":5,\"method\":\"workspace/symbol\",\"params\":{\"query\":\"calc_tax\"}}")
-- .esp file with intentional syntax error on line 3 (0-based line 2)
lsp_input &= lsp_frame("{\"jsonrpc\":\"2.0\",\"method\":\"textDocument/didOpen\",\"params\":{\"textDocument\":{\"uri\":\"file:///tmp/page.esp\",\"languageId\":\"euphoria\",\"version\":1,\"text\":\"<html>\\n<% integer ok = 1 %>\\n<% if ok then %>\\n</html>\"}}}")
lsp_input &= lsp_frame("{\"jsonrpc\":\"2.0\",\"id\":6,\"method\":\"shutdown\",\"params\":null}")
lsp_input &= lsp_frame("{\"jsonrpc\":\"2.0\",\"method\":\"exit\",\"params\":null}")

sequence lsp_in_file = "/tmp/euphorix_lsp_v2_in.txt"
integer wl = io:write_file(lsp_in_file, lsp_input)
object lp = pipeio:exec("./euphorix --lsp < " & lsp_in_file, pipeio:create())
sequence lsp_out = ""
if sequence(lp) then
    while 1 do
        object ch = pipeio:read(lp[pipeio:STDOUT], 4096)
        if atom(ch) or length(ch) = 0 then exit end if
        lsp_out &= ch
    end while
    integer lk = pipeio:kill(lp)
end if
integer rml = fs:delete_file(lsp_in_file)

test_true("LSP advertises referencesProvider", match("\"referencesProvider\":true", lsp_out) > 0)
test_true("LSP advertises renameProvider", match("\"renameProvider\"", lsp_out) > 0)
test_true("LSP advertises workspaceSymbolProvider", match("\"workspaceSymbolProvider\":true", lsp_out) > 0)
test_true("LSP rename produces calc_vat edits", match("\"newText\":\"calc_vat\"", lsp_out) > 0)
test_true("LSP workspace/symbol finds calc_tax", match("\"name\":\"calc_tax\"", lsp_out) > 0)
test_true("LSP .esp diagnostics published with source euphorix-esp", match("\"source\":\"euphorix-esp\"", lsp_out) > 0)

-- =============================================================================
-- 3. CRUD-Generator v2: --auth, Pagination, Sortierung, CSV/XLSX/PDF-Export
-- =============================================================================
sequence cdir = "/tmp/euphorix_crud_v2_sqlite"
if fs:file_exists(cdir) then integer rmc0 = fs:remove_directory(cdir, 1) end if
integer gen_rc = system_exec("./euphorix --crud-gen demo/crud_schema/kunden_rechnungen.schema.json -o " & cdir & " --auth --page-size 2 >/dev/null 2>&1", 2)
test_equal("CRUD v2 generation (--auth --page-size 2)", 0, gen_rc)
test_true("CRUD v2 generated login.esp", fs:file_exists(cdir & "/www/login.esp"))
test_true("CRUD v2 generated logout.esp", fs:file_exists(cdir & "/www/logout.esp"))
test_true("CRUD v2 generated export_kunden.esp", fs:file_exists(cdir & "/www/export_kunden.esp"))

-- Patch port in httpd.json
integer cport = 18942
object raw_cfg = io:read_file(cdir & "/httpd.json")
sequence patched_cfg = raw_cfg
sequence needle = "\"http_port\": 8080"
integer ppos = match(needle, patched_cfg)
if ppos > 0 then
    patched_cfg = patched_cfg[1..ppos-1] & sprintf("\"http_port\": %d", {cport}) & patched_cfg[ppos + length(needle)..$]
end if
integer wc = io:write_file(cdir & "/httpd.json", patched_cfg)

object cp = pipeio:exec("./euphorix-httpd " & cdir & "/httpd.json --quiet", pipeio:create())
sequence cbase = sprintf("http://127.0.0.1:%d", {cport})
test_true("CRUD v2 server listening", wait_for_http(cbase & "/healthz"))

-- Ohne Cookie: API liefert 401 Unauthorized
sequence r_unauth = http:get(cbase & "/api_kunden")
test_equal("CRUD --auth blocks unauthenticated API with 401", 401, r_unauth[http:STATUS])

-- Login via POST /login (ohne Auto-Redirect) -> 302 + Session-Cookie erhalten
sequence r_login = http:request("POST", cbase & "/login", "username=admin&password=admin123",
    {{"Content-Type", "application/x-www-form-urlencoded"}}, 10000, 1, 0)
test_equal("CRUD --auth login returns 302 redirect", 302, r_login[http:STATUS])
sequence cookie_val = ""
for i = 1 to length(r_login[http:HEADERS]) do
    sequence hk = r_login[http:HEADERS][i][1]
    sequence hv = r_login[http:HEADERS][i][2]
    if match("crud_session=", hv) > 0 then
        integer semi = find(';', hv)
        if semi > 0 then cookie_val = hv[1..semi-1] else cookie_val = hv end if
        exit
    end if
end for
test_true("CRUD --auth login issued crud_session cookie", length(cookie_val) > 20)
sequence auth_hdr = {{"Cookie", cookie_val}, {"Content-Type", "application/x-www-form-urlencoded"}}
sequence auth_get = {{"Cookie", cookie_val}}

-- 3 Kunden anlegen & Pagination (?page=1&limit=2&sort=name&dir=asc) prüfen
sequence r_k1 = http:post(cbase & "/api_kunden", "kunden_nr=K01&name=Alpha%20GmbH&email=a@test.de", auth_hdr)
sequence r_k2 = http:post(cbase & "/api_kunden", "kunden_nr=K02&name=Beta%20AG&email=b@test.de", auth_hdr)
sequence r_k3 = http:post(cbase & "/api_kunden", "kunden_nr=K03&name=Gamma%20KG&email=g@test.de", auth_hdr)
test_equal("Create Kunde 1", 201, r_k1[http:STATUS])
test_equal("Create Kunde 2", 201, r_k2[http:STATUS])
test_equal("Create Kunde 3", 201, r_k3[http:STATUS])

sequence r_paged = http:get(cbase & "/api_kunden?page=1&limit=2&sort=name&dir=asc", auth_get)
test_equal("Paged API returns 200", 200, r_paged[http:STATUS])
test_true("Paged API contains total:3", match("\"total\":3", r_paged[http:BODY]) > 0)
test_true("Paged API contains pages:2", match("\"pages\":2", r_paged[http:BODY]) > 0)
test_true("Paged API sorted ASC starts with Alpha", match("Alpha GmbH", r_paged[http:BODY]) > 0)

-- CSV, Excel (.xlsx) & PDF Exporte testen!
sequence r_csv = http:get(cbase & "/export_kunden?format=csv", auth_get)
test_equal("CSV export returns 200", 200, r_csv[http:STATUS])
test_true("CSV export contains Alpha GmbH", match("Alpha GmbH", r_csv[http:BODY]) > 0)

sequence r_xlsx = http:get(cbase & "/export_kunden?format=xlsx", auth_get)
test_equal("XLSX export returns 200", 200, r_xlsx[http:STATUS])
integer xlsx_ok = 0
if length(r_xlsx[http:BODY]) > 100 and equal(r_xlsx[http:BODY][1..2], "PK") then xlsx_ok = 1 end if
test_true("XLSX export starts with PK zip header", xlsx_ok)

sequence r_pdf = http:get(cbase & "/export_kunden?format=pdf", auth_get)
test_equal("PDF export returns 200", 200, r_pdf[http:STATUS])
integer pdf_ok = 0
if length(r_pdf[http:BODY]) > 100 and equal(r_pdf[http:BODY][1..5], "%PDF-") then pdf_ok = 1 end if
test_true("PDF export starts with %PDF-", pdf_ok)

integer ckill = pipeio:kill(cp)
integer rmc1 = fs:remove_directory(cdir, 1)

-- =============================================================================
-- 4. CRUD-Generator v2 mit Embedded PostgreSQL 19 (--db embedded-pgsql)
-- =============================================================================
if pg:embedded_available() then
    sequence pgdir = "/tmp/euphorix_crud_v2_pg"
    if fs:file_exists(pgdir) then integer rmp0 = fs:remove_directory(pgdir, 1) end if
    integer pg_gen_rc = system_exec(
        "./euphorix --crud-gen demo/crud_schema/kunden_rechnungen.schema.json -o " & pgdir & " --db embedded-pgsql --pg-port 54342 >/dev/null 2>&1",
        2
    )
    test_equal("CRUD v2 generation (--db embedded-pgsql)", 0, pg_gen_rc)
    object mig_sql = io:read_file(pgdir & "/migrations/001_initial_schema.sql")
    test_true("PG migration uses SERIAL PRIMARY KEY", sequence(mig_sql) and match("SERIAL PRIMARY KEY", mig_sql) > 0)
    integer init_rc = system_exec("./euphorix " & pgdir & "/init_db.ex >/dev/null 2>&1", 2)
    test_equal("CRUD v2 Embedded PG init_db.ex runs migrations cleanly", 0, init_rc)
    integer rmp1 = fs:remove_directory(pgdir, 1)
end if

test_report()
