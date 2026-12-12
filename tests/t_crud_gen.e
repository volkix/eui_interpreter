include std/unittest.e
include std/http.e as http
include std/socket.e as sock
include std/pipeio.e as pipeio
include std/filesys.e as fs
include std/io.e as io
include std/os.e as os
include std/search.e as search
include std/json.e as json

set_test_verbosity(TEST_SHOW_ALL)

sequence root_prefix = "./"
if not fs:file_exists("demo/crud_schema/kunden_rechnungen.schema.json") and fs:file_exists("../demo/crud_schema/kunden_rechnungen.schema.json") then
    root_prefix = "../"
end if

sequence cl = command_line()
sequence eu_bin = root_prefix & "euphorix"
if length(cl) >= 1 and search:match("standalone", cl[1]) > 0 and fs:file_exists(root_prefix & "euphorix-standalone") then
    eu_bin = root_prefix & "euphorix-standalone"
elsif not fs:file_exists(eu_bin) and length(cl) >= 1 then
    eu_bin = cl[1]
end if

function wait_port_ready(integer port, integer max_tries = 80)
    for i = 1 to max_tries do
        sock:socket s = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
        if sock:connect(s, "127.0.0.1", port) = sock:OK then
            integer c = sock:close(s)
            return 1
        end if
        integer c2 = sock:close(s)
        os:sleep(0.1)
    end for
    return 0
end function

-- =============================================================================
-- PART 1: Paket A Tests (ESP Response Control, Cookies, Redirect, Multipart Upload)
-- =============================================================================
sequence tmp_a = "/tmp/euphorix_paket_a_test"
integer ra0 = system_exec("rm -rf " & tmp_a & " && mkdir -p " & tmp_a & "/www", 2)
test_equal("paket_a temp dir ready", 0, ra0)

-- ESP page testing Set-Cookie, custom header, status 201, JSON content-type
io:write_file(tmp_a & "/www/api_cookie.esp",
    "<%@ page include=\"std/io.e as io\" %>\n" &
    "<%\n" &
    "esp:set_status(201)\n" &
    "esp:set_content_type(\"application/json; charset=utf-8\")\n" &
    "esp:set_header(\"X-ESP-Custom\", \"Euphorix-A\")\n" &
    "esp:set_cookie(\"sid\", \"abc123\", 3600, \"/\", 1, 0, \"Lax\")\n" &
    "esp:set_cookie(\"theme\", \"dark\", 3600, \"/\", 0, 0, \"Lax\")\n" &
    "%>{\"created\":true}"
)

-- ESP page testing redirect (302 + Location + Cookie)
io:write_file(tmp_a & "/www/do_login.esp",
    "<%\nset_cookie(\"user\", \"volker\", 600)\nredirect(\"/welcome\", 302)\n%>"
)

-- ESP page testing multipart/form-data file upload
io:write_file(tmp_a & "/www/upload.esp",
    "<%@ page include=\"std/io.e as io\" %>\n" &
    "<%\n" &
    "sequence title = esp:ctx_get(ctx, \"title\", \"\")\n" &
    "sequence files = esp:ctx_get(ctx, \"files\", {})\n" &
    "sequence f_info = esp:ctx_get(files, \"doc\", {})\n" &
    "sequence fname = esp:ctx_get(f_info, \"filename\", \"\")\n" &
    "sequence tpath = esp:ctx_get(f_info, \"temp_path\", \"\")\n" &
    "object fdata = \"\"\n" &
    "if length(tpath) > 0 then fdata = io:read_file(tpath) end if\n" &
    "if not sequence(fdata) then fdata = \"\" end if\n" &
    "%>TITLE=<%= title %>|FILE=<%= fname %>|CONTENT=<%= fdata %>"
)

integer PORT_A = 18994
object proc_a = pipeio:exec(sprintf("%s --serve \"%s/www\" --port %d --https-port 0 --quiet", {eu_bin, tmp_a, PORT_A}))
integer ready_a = wait_port_ready(PORT_A, 80)
test_equal("paket_a httpd listening", 1, ready_a)

if ready_a then
    sequence base_a = sprintf("http://127.0.0.1:%d", {PORT_A})

    -- 1.1 Custom status, Content-Type, Header, multiple Set-Cookie
    sequence r_ck = http:get(base_a & "/api_cookie")
    test_equal("ESP set_status(201)", 201, r_ck[http:STATUS])
    test_true("ESP set_content_type JSON", search:match("application/json", http:header_get(r_ck[http:HEADERS], "Content-Type")) > 0)
    test_equal("ESP set_header X-ESP-Custom", "Euphorix-A", http:header_get(r_ck[http:HEADERS], "X-ESP-Custom"))
    test_equal("ESP JSON body", "{\"created\":true}", r_ck[http:BODY])
    -- Check Set-Cookie presence in raw headers list
    integer found_sid = 0
    integer found_theme = 0
    for hi = 1 to length(r_ck[http:HEADERS]) do
        if search:match("sid=abc123", r_ck[http:HEADERS][hi][2]) > 0 then found_sid = 1 end if
        if search:match("theme=dark", r_ck[http:HEADERS][hi][2]) > 0 then found_theme = 1 end if
    end for
    test_equal("ESP Set-Cookie #1 (sid)", 1, found_sid)
    test_equal("ESP Set-Cookie #2 (theme)", 1, found_theme)

    -- 1.2 ESP Redirect (302 + Location + Set-Cookie via raw TCP so redirect isn't auto-followed)
    sock:socket sr = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
    if sock:connect(sr, "127.0.0.1", PORT_A) = sock:OK then
        integer s1 = sock:send(sr, "GET /do_login HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n")
        object raw_r = sock:receive(sr, 0)
        integer c1 = sock:close(sr)
        test_true("ESP redirect status 302", sequence(raw_r) and search:match("302", raw_r) > 0)
        test_true("ESP redirect Location: /welcome", sequence(raw_r) and search:match("Location: /welcome", raw_r) > 0)
        test_true("ESP redirect keeps Set-Cookie", sequence(raw_r) and search:match("user=volker", raw_r) > 0)
    else
        test_fail("could not connect for redirect test")
    end if

    -- 1.3 Multipart/form-data file upload
    sequence bnd = "EuphorixBoundary99"
    sequence mp_body = "--" & bnd & "\r\n" &
        "Content-Disposition: form-data; name=\"title\"\r\n\r\n" &
        "Monatsbericht\r\n" &
        "--" & bnd & "\r\n" &
        "Content-Disposition: form-data; name=\"doc\"; filename=\"beleg.txt\"\r\n" &
        "Content-Type: text/plain\r\n\r\n" &
        "Upload-Inhalt-12345\r\n" &
        "--" & bnd & "--\r\n"
    sequence r_up = http:post(base_a & "/upload", mp_body, {{"Content-Type", "multipart/form-data; boundary=" & bnd}})
    test_equal("multipart upload status 200", 200, r_up[http:STATUS])
    test_equal("multipart upload field + file content", "TITLE=Monatsbericht|FILE=beleg.txt|CONTENT=Upload-Inhalt-12345", r_up[http:BODY])
end if

if sequence(proc_a) then
    pipeio:kill(proc_a)
end if
integer ra1 = system_exec("rm -rf " & tmp_a, 2)

-- =============================================================================
-- PART 2: Cascading JSON-Schema CRUD Generator End-to-End Test
--         Schema: kunden -> rechnungen -> rechnungsposten (3 levels!)
-- =============================================================================
sequence crud_dir = "/tmp/euphorix_crud_gen_test"
integer rc0 = system_exec("rm -rf " & crud_dir, 2)
sequence schema_file = root_prefix & "demo/crud_schema/kunden_rechnungen.schema.json"

integer gen_rc = system_exec(sprintf("%s --crud-gen \"%s\" -o \"%s\" >/dev/null", {eu_bin, schema_file, crud_dir}), 2)
test_equal("crud-gen exit code 0", 0, gen_rc)
test_true("generated httpd.json exists", fs:file_exists(crud_dir & "/httpd.json"))
test_true("generated migration exists", fs:file_exists(crud_dir & "/migrations/001_initial_schema.sql"))
test_true("generated kunden.esp exists", fs:file_exists(crud_dir & "/www/kunden.esp"))
test_true("generated rechnungen.esp exists", fs:file_exists(crud_dir & "/www/rechnungen.esp"))
test_true("generated rechnungsposten.esp exists", fs:file_exists(crud_dir & "/www/rechnungsposten.esp"))
test_true("generated api_rechnungen.esp exists", fs:file_exists(crud_dir & "/www/api_rechnungen.esp"))
test_true("copied VS-UI vs.css exists", fs:file_exists(crud_dir & "/www/css/vs.css"))
test_true("copied VS-UI vsgrid.js exists", fs:file_exists(crud_dir & "/www/lib2/components/vsgrid.js"))
test_true("copied VS-UI vsnuminput.js exists", fs:file_exists(crud_dir & "/www/lib2/components/vsnuminput.js"))

integer CRUD_PORT = 18995
object crud_proc = pipeio:exec(sprintf("%s --serve --config \"%s/httpd.json\" --port %d --https-port 0 --quiet", {eu_bin, crud_dir, CRUD_PORT}))
integer crud_ready = wait_port_ready(CRUD_PORT, 80)
test_equal("generated CRUD app listening", 1, crud_ready)

if crud_ready then
    sequence base = sprintf("http://127.0.0.1:%d", {CRUD_PORT})

    -- 2.1 Dashboard shows all 3 cascading levels + VS-UI components & assets
    sequence r_dash = http:get(base & "/")
    test_equal("Dashboard status 200", 200, r_dash[http:STATUS])
    test_true("Dashboard shows Kunden", search:match("Kunden", r_dash[http:BODY]) > 0)
    test_true("Dashboard shows Rechnungen", search:match("Rechnungen", r_dash[http:BODY]) > 0)
    test_true("Dashboard shows Rechnungsposten", search:match("Rechnungsposten", r_dash[http:BODY]) > 0)
    test_true("Dashboard uses VS-UI vs.css", search:match("/css/vs.css", r_dash[http:BODY]) > 0)
    test_true("Dashboard uses vsui:stat_card", search:match("vs-stat-card", r_dash[http:BODY]) > 0)
    test_true("Dashboard uses vsui:theme_toggle", search:match("vs-theme-toggle", r_dash[http:BODY]) > 0)

    sequence r_vscss = http:get(base & "/css/vs.css")
    test_equal("VS-UI static /css/vs.css status 200", 200, r_vscss[http:STATUS])
    sequence r_vsjs = http:get(base & "/lib2/components/vsgrid.js")
    test_equal("VS-UI static /lib2/components/vsgrid.js status 200", 200, r_vsjs[http:STATUS])

    -- 2.2 Create Kunde #1 via POST /kunden_form (PRG redirect followed to /kunden_form?id=1&saved=1)
    sequence r_k1 = http:post(base & "/kunden_form",
        "action=save&kunden_nr=KD-1001&name=Muster+GmbH&email=info%40muster.de&ort=Berlin&aktiv=1",
        {{"Content-Type", "application/x-www-form-urlencoded"}})
    test_equal("Create Kunde status 200 after PRG", 200, r_k1[http:STATUS])
    test_true("Kunde form shows saved banner", search:match("erfolgreich gespeichert", r_k1[http:BODY]) > 0)
    test_true("Kunde form shows Detail section Rechnungen", search:match("Detail: Rechnungen", r_k1[http:BODY]) > 0)

    -- 2.3 DIRECT ENTRY via /rechnungen_form (Level 2 entry!)
    sequence r_rf_get = http:get(base & "/rechnungen_form")
    test_equal("Direct entry /rechnungen_form status 200", 200, r_rf_get[http:STATUS])
    test_true("Direct /rechnungen_form offers Kunde dropdown with Muster GmbH", search:match("Muster GmbH", r_rf_get[http:BODY]) > 0)

    sequence r_r1 = http:post(base & "/rechnungen_form",
        "action=save&kunden_id=1&rechnungs_nr=RE-2026-001&datum=2026-12-12&status=Offen&bemerkung=Jahreswartung",
        {{"Content-Type", "application/x-www-form-urlencoded"}})
    test_equal("Create Rechnung directly status 200 after PRG", 200, r_r1[http:STATUS])
    test_true("Rechnung form shows Detail section Rechnungsposten", search:match("Detail: Rechnungsposten", r_r1[http:BODY]) > 0)
    test_true("Rechnung form includes VS-UI delete confirmation modal", search:match("id=\"mdl_crud_delete\"", r_r1[http:BODY]) > 0)
    test_true("Rechnung form includes VS-UI AJAX child modal", search:match("id=\"mdl_child_rechnungsposten\"", r_r1[http:BODY]) > 0)
    test_true("Rechnung form shows full breadcrumb up to Muster GmbH", search:match("Muster GmbH", r_r1[http:BODY]) > 0)

    -- 2.4 Verify Kunde #1 detail view cascades & lists RE-2026-001
    sequence r_k1_det = http:get(base & "/kunden_form?id=1")
    test_equal("Kunde detail view status 200", 200, r_k1_det[http:STATUS])
    test_true("Kunde detail table lists RE-2026-001", search:match("RE-2026-001", r_k1_det[http:BODY]) > 0)

    -- 2.5 Create Rechnungsposten #1 via DIRECT ENTRY /rechnungsposten_form (Level 3 entry!)
    sequence r_pf_get = http:get(base & "/rechnungsposten_form")
    test_equal("Direct entry /rechnungsposten_form status 200", 200, r_pf_get[http:STATUS])
    test_true("Direct /rechnungsposten_form offers Rechnung dropdown RE-2026-001", search:match("RE-2026-001", r_pf_get[http:BODY]) > 0)
    test_true("Form uses VS-UI vsnuminput for numeric fields", search:match("data-vs-type=\"vsnuminput\"", r_pf_get[http:BODY]) > 0)

    sequence r_p1 = http:post(base & "/rechnungsposten_form",
        "action=save&rechnungen_id=1&bezeichnung=Beratung+Architektur&menge=10&einzelpreis=150.00&mwst_satz=19",
        {{"Content-Type", "application/x-www-form-urlencoded"}})
    test_equal("Create Rechnungsposten #1 directly status 200", 200, r_p1[http:STATUS])
    test_true("Rechnungsposten breadcrumb shows full 3-level chain (Muster GmbH -> RE-2026-001)",
              search:match("Muster GmbH", r_p1[http:BODY]) > 0 and search:match("RE-2026-001", r_p1[http:BODY]) > 0)

    -- 2.6 Create Rechnungsposten #2 via inline Quick-Add (with return_to=/rechnungen_form?id=1)
    sequence r_p2 = http:post(base & "/rechnungsposten_form",
        "action=save&rechnungen_id=1&return_to=%2Frechnungen_form%3Fid%3D1&bezeichnung=Serverbetrieb&menge=1&einzelpreis=499.50&mwst_satz=19",
        {{"Content-Type", "application/x-www-form-urlencoded"}})
    test_equal("Quick-Add Rechnungsposten #2 redirects back to Rechnung form", 200, r_p2[http:STATUS])
    test_true("Rechnung detail table shows both Posten",
              search:match("Beratung Architektur", r_p2[http:BODY]) > 0 and search:match("Serverbetrieb", r_p2[http:BODY]) > 0)

    -- 2.7 Direct Entry List Views (/rechnungen & /rechnungsposten)
    sequence r_list_r = http:get(base & "/rechnungen")
    test_equal("Direct list /rechnungen status 200", 200, r_list_r[http:STATUS])
    test_true("List /rechnungen uses vsui:grid", search:match("vsgrid-container", r_list_r[http:BODY]) > 0)
    test_true("List /rechnungen shows parent Kunde Muster GmbH", search:match("Muster GmbH", r_list_r[http:BODY]) > 0)
    test_true("List /rechnungen shows 2 Rechnungsposten count", search:match("2 Rechnungsposten", r_list_r[http:BODY]) > 0)

    sequence r_list_p = http:get(base & "/rechnungsposten")
    test_equal("Direct list /rechnungsposten status 200", 200, r_list_p[http:STATUS])
    test_true("List /rechnungsposten shows parent RE-2026-001", search:match("RE-2026-001", r_list_p[http:BODY]) > 0)
    test_true("List /rechnungsposten shows Serverbetrieb", search:match("Serverbetrieb", r_list_p[http:BODY]) > 0)

    -- 2.8 JSON REST API for every subschema (/api_rechnungen & POST /api_kunden)
    sequence r_api_r = http:get(base & "/api_rechnungen")
    test_equal("REST API /api_rechnungen status 200", 200, r_api_r[http:STATUS])
    test_true("REST API content-type application/json", search:match("application/json", http:header_get(r_api_r[http:HEADERS], "Content-Type")) > 0)
    test_true("REST API returns RE-2026-001 JSON", search:match("RE-2026-001", r_api_r[http:BODY]) > 0)

    sequence r_api_k = http:post(base & "/api_kunden", "kunden_nr=KD-2002&name=Zweitkunde+AG&ort=Hamburg&aktiv=1",
                                 {{"Content-Type", "application/x-www-form-urlencoded"}})
    test_equal("REST API POST /api_kunden returns 201", 201, r_api_k[http:STATUS])
    test_true("REST API POST returns new id", search:match("\"id\":2", r_api_k[http:BODY]) > 0)

    -- 2.8b REST API PUT update (used by AJAX detail modal)
    sequence r_api_put = http:put(base & "/api_rechnungsposten?id=1",
                                  "rechnungen_id=1&bezeichnung=Beratung+Architektur+Update&menge=12,50&einzelpreis=160,00&mwst_satz=19",
                                  {{"Content-Type", "application/x-www-form-urlencoded"}})
    test_equal("REST API PUT /api_rechnungsposten?id=1 returns 200", 200, r_api_put[http:STATUS])
    test_true("REST API PUT returns ok true", search:match("\"ok\":true", r_api_put[http:BODY]) > 0)
    sequence r_api_p1 = http:get(base & "/api_rechnungsposten?id=1")
    test_true("REST API PUT persisted updated bezeichnung", search:match("Beratung Architektur Update", r_api_p1[http:BODY]) > 0)

    -- 2.9 Cascading Delete: deleting Kunde #1 cascades to Rechnungen AND Rechnungsposten!
    sequence r_del = http:post(base & "/kunden", "action=delete&id=1",
                               {{"Content-Type", "application/x-www-form-urlencoded"}})
    test_equal("Delete Kunde #1 status 200 after PRG", 200, r_del[http:STATUS])

    sequence r_api_r_after = http:get(base & "/api_rechnungen")
    test_equal("ON DELETE CASCADE removed all Rechnungen of Kunde #1", "[]", r_api_r_after[http:BODY])

    sequence r_api_p_after = http:get(base & "/api_rechnungsposten")
    test_equal("ON DELETE CASCADE removed all Rechnungsposten of Kunde #1", "[]", r_api_p_after[http:BODY])
end if

if sequence(crud_proc) then
    pipeio:kill(crud_proc)
end if
integer rc1 = system_exec("rm -rf " & crud_dir, 2)
test_report()
