-- =============================================================================
-- Automated Test Suite: Reactive VS-UI + ESP Bridge (Pattern 2 & Master-Detail)
-- Tests both std/vsui.e esp_* helpers and live 3-level Master-Detail on euphorix-httpd
-- =============================================================================

include std/unittest.e
include std/vsui.e as vsui
include std/http.e as http
include std/json.e as json
include std/search.e as search
include std/filesys.e as fs
include std/os.e as os

set_test_verbosity(TEST_SHOW_ALL)

-- -----------------------------------------------------------------------------
-- 1. Unit tests for vsui:esp_* helpers
-- -----------------------------------------------------------------------------
sequence head_html = vsui:esp_head("ERP Cockpit")
test_true("esp_head sets _vs_esp_mode", search:match("window._vs_esp_mode = true", head_html) > 0)
test_true("esp_head includes vs.css", search:match("/css/vs.css", head_html) > 0)
test_true("esp_head escapes title", search:match("ERP Cockpit", head_html) > 0)

sequence ctx_inp = vsui:esp_ctx_field("ctx_kunde_id", 42)
test_true("esp_ctx_field renders data-vs-ctx", search:match(`data-vs-ctx="1"`, ctx_inp) > 0)
test_true("esp_ctx_field renders value 42", search:match(`value="42"`, ctx_inp) > 0)

sequence scripts_html = vsui:esp_scripts()
test_true("esp_scripts includes sendVsEvent", search:match("window.sendVsEvent", scripts_html) > 0)
test_true("esp_scripts includes X-VSUI-Event header", search:match("X-VSUI-Event", scripts_html) > 0)
test_true("esp_scripts includes data-vs-form scoping", search:match("data-vs-form", scripts_html) > 0)

sequence get_ctx = {{"method", "GET"}, {"headers", {}}}
test_equal("is_esp_event false on GET", 0, vsui:is_esp_event(get_ctx))

sequence post_ctx = {
    {"method", "POST"},
    {"headers", {{"x-vsui-event", "1"}, {"content-type", "application/json"}}},
    {"query", {{"kunde_id", "7"}}},
    {"body", `{"event":"button_click","data":{"action":"add_posten","p_artikel":"Beratung","p_preis":"1.250,50","p_preis__num":1250.5,"ctx_rechnung_id":"3"}}`}
}
test_equal("is_esp_event true on POST + X-VSUI-Event", 1, vsui:is_esp_event(post_ctx))

sequence ev = vsui:esp_event(post_ctx)
test_equal("esp_action extracts action", "add_posten", vsui:esp_action(ev))
test_equal("val extracts form field", "Beratung", vsui:val(ev, "p_artikel", ""))
test_equal("val extracts query fallback", "7", vsui:val(ev, "kunde_id", ""))
test_equal("val_num parses DIN-5008 / __num", 1250.5, vsui:val_num(ev, "p_preis", 0.0))

sequence patch_json = vsui:esp_patches_json({
    vsui:set_val("ctx_kunde_id", "2"),
    vsui:toast_show("OK", vsui:TOAST_SUCCESS)
})
test_true("esp_patches_json emits JSON array", search:match(`"type":"setValue"`, patch_json) > 0)
test_true("esp_patches_json includes toast", search:match(`"type":"toast"`, patch_json) > 0)

-- -----------------------------------------------------------------------------
-- 2. Live End-to-End Test on euphorix-httpd (demo/vsui_esp/)
-- -----------------------------------------------------------------------------
sequence root_prefix = ""
if not fs:file_exists("demo/vsui_esp/httpd.json") and fs:file_exists("../demo/vsui_esp/httpd.json") then
    root_prefix = "../"
end if

sequence cfg_path = root_prefix & "demo/vsui_esp/httpd.json"
test_true("demo/vsui_esp/httpd.json exists", fs:file_exists(cfg_path))

-- Fresh demo DB for deterministic assertions
fs:delete_file("/tmp/euphorix_vsui_esp_demo.db")
fs:delete_file("/tmp/euphorix_vsui_esp_demo.db-wal")
fs:delete_file("/tmp/euphorix_vsui_esp_demo.db-shm")

sequence httpd_bin = root_prefix & "./euphorix-httpd"
sequence pid_file  = "/tmp/t_vsui_esp_httpd.pid"
fs:delete_file(pid_file)
integer start_rc = system_exec(sprintf("%s %s >/tmp/t_vsui_esp_httpd.log 2>&1 & echo $! > %s", {httpd_bin, cfg_path, pid_file}), 2)
test_equal("euphorix-httpd launch command succeeded", 0, start_rc)

-- Wait for server to listen on 8093
integer ready = 0
for attempt = 1 to 30 do
    sequence probe = http:get("http://127.0.0.1:8093/")
    if probe[http:STATUS] = 200 then
        ready = 1
        exit
    end if
    os:sleep(0.2)
end for
test_equal("demo/vsui_esp listening on port 8093", 1, ready)

if ready then
    -- A) Cascading Level 1: GET / (Kunden) + reactive add_kunde
    sequence r_get = http:get("http://127.0.0.1:8093/")
    test_equal("GET / returns 200", 200, r_get[http:STATUS])
    test_true("GET / contains grid_kunden", search:match("grid_kunden", r_get[http:BODY]) > 0)
    test_true("GET / contains Alpha Maschinenbau GmbH", search:match("Alpha Maschinenbau GmbH", r_get[http:BODY]) > 0)
    test_true("GET / links to /rechnungen?kunde_id=1", search:match("/rechnungen?kunde_id=1", r_get[http:BODY]) > 0)
    test_true("GET / links to /cockpit", search:match("/cockpit", r_get[http:BODY]) > 0)
    test_true("GET / serves static /css/vs.css", http:get("http://127.0.0.1:8093/css/vs.css")[http:STATUS] = 200)

    sequence r_add_k = http:post(
        "http://127.0.0.1:8093/",
        `{"event":"button_click","data":{"action":"add_kunde","k_firma":"Delta Werk GmbH","k_ort":"Bremen"}}`,
        {{"Content-Type", "application/json"}, {"X-VSUI-Event", "1"}}
    )
    test_equal("POST / add_kunde returns 200", 200, r_add_k[http:STATUS])
    test_true("POST / add_kunde patches grid_kunden", search:match("Delta Werk GmbH", r_add_k[http:BODY]) > 0)

    -- B) Cascading Level 2: GET /rechnungen?kunde_id=1 + toggle_status + duplicate check
    sequence r_re = http:get("http://127.0.0.1:8093/rechnungen?kunde_id=1")
    test_equal("GET /rechnungen?kunde_id=1 returns 200", 200, r_re[http:STATUS])
    test_true("GET /rechnungen shows RE-2026-101", search:match("RE-2026-101", r_re[http:BODY]) > 0)
    test_true("GET /rechnungen links to /posten?rechnung_id=1", search:match("/posten?rechnung_id=1", r_re[http:BODY]) > 0)

    sequence r_tog = http:post(
        "http://127.0.0.1:8093/rechnungen?kunde_id=1",
        `{"event":"button_click","data":{"action":"toggle_status","id":"1","ctx_kunde_id":"1"}}`,
        {{"Content-Type", "application/json"}, {"X-VSUI-Event", "1"}}
    )
    test_equal("POST /rechnungen toggle_status returns 200", 200, r_tog[http:STATUS])
    test_true("POST /rechnungen toggle_status switches to Bezahlt", search:match("Bezahlt", r_tog[http:BODY]) > 0)

    sequence r_dup = http:post(
        "http://127.0.0.1:8093/rechnungen?kunde_id=1",
        `{"event":"button_click","data":{"action":"add_rechnung","ctx_kunde_id":"1","r_nr":"RE-2026-101"}}`,
        {{"Content-Type", "application/json"}, {"X-VSUI-Event", "1"}}
    )
    test_equal("POST /rechnungen duplicate returns 200", 200, r_dup[http:STATUS])
    test_true("POST /rechnungen duplicate emits fieldError", search:match(`"type":"fieldError","id":"r_nr"`, r_dup[http:BODY]) > 0)

    -- C) Cascading Level 3: GET /posten?rechnung_id=3 + reactive add_posten with Netto/MwSt/Brutto
    sequence r_po = http:get("http://127.0.0.1:8093/posten?rechnung_id=3")
    test_equal("GET /posten?rechnung_id=3 returns 200", 200, r_po[http:STATUS])
    test_true("GET /posten shows VS-UI Cockpit Lizenz", search:match("VS-UI Cockpit Lizenz", r_po[http:BODY]) > 0)

    sequence r_add_p = http:post(
        "http://127.0.0.1:8093/posten?rechnung_id=3",
        `{"event":"button_click","data":{"action":"add_posten","ctx_rechnung_id":"3","p_artikel":"ESP Schulung","p_menge":"2","p_preis":"1.000,00"}}`,
        {{"Content-Type", "application/json"}, {"X-VSUI-Event", "1"}}
    )
    test_equal("POST /posten add_posten returns 200", 200, r_add_p[http:STATUS])
    test_true("POST /posten patches grid_posten", search:match("ESP Schulung", r_add_p[http:BODY]) > 0)
    test_true("POST /posten updates kpi_brutto", search:match(`"id":"kpi_brutto"`, r_add_p[http:BODY]) > 0)

    -- D) Comparison 1-Page View: GET /cockpit + reactive select_kunde
    sequence r_cp = http:get("http://127.0.0.1:8093/cockpit")
    test_equal("GET /cockpit returns 200", 200, r_cp[http:STATUS])
    test_true("GET /cockpit contains all 3 grids", search:match("grid_posten", r_cp[http:BODY]) > 0)

    sequence r_sel = http:post(
        "http://127.0.0.1:8093/cockpit",
        `{"event":"button_click","data":{"action":"select_kunde","id":"2","ctx_kunde_id":"1","ctx_rechnung_id":"1"}}`,
        {{"Content-Type", "application/json"}, {"X-VSUI-Event", "1"}}
    )
    test_equal("POST /cockpit select_kunde returns 200", 200, r_sel[http:STATUS])
    test_true("POST /cockpit select_kunde updates ctx_kunde_id to 2", search:match(`"id":"ctx_kunde_id","val":"2"`, r_sel[http:BODY]) > 0)
    test_true("POST /cockpit select_kunde loads RE-2026-201", search:match("RE-2026-201", r_sel[http:BODY]) > 0)
end if

-- Clean shutdown of httpd
system_exec("if [ -f /tmp/t_vsui_esp_httpd.pid ]; then P=$(cat /tmp/t_vsui_esp_httpd.pid); pkill -P $P 2>/dev/null || true; kill $P 2>/dev/null || true; rm -f /tmp/t_vsui_esp_httpd.pid; fi", 2)
fs:delete_file("/tmp/t_vsui_esp_httpd.log")
fs:delete_file("/tmp/euphorix_vsui_esp_demo.db")
fs:delete_file("/tmp/euphorix_vsui_esp_demo.db-wal")
fs:delete_file("/tmp/euphorix_vsui_esp_demo.db-shm")

test_report()
