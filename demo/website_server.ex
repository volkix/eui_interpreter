-- =============================================================================
-- Euphorix Website & Clean-Room Finanzrechner Backend Server
-- =============================================================================
-- Liefert die komplette statische Website (`website/`) sowie die native
-- Euphorix JSON-Rechen-API für alle 47 Clean-Room Finanz- & Steuerrechner:
--
--   GET  /                    -> website/index.html
--   GET  /api/health          -> Server- & Engine-Status
--   GET  /api/rechner         -> Katalog aller 47 Clean-Room-Rechner
--   GET  /api/wissen          -> Kompakte Stichpunkt-Infos zu allen Rechnern
--   POST /api/rechner/<id>    -> Live-Berechnung in der Euphorix VM (finanz/*.e)
--
-- Start:
--   ./euphorix demo/website_server.ex [port]
-- Standardport: 8080 (http://127.0.0.1:8080/)
-- =============================================================================

include std/http.e as http
include std/io.e as io
include std/filesys.e as fs
include std/text.e as text
include std/search.e as search
include std/get.e as get
include std/json.e as json
include finanz/finanz.e

sequence WEB_ROOT = "website"

function resolve_web_root()
    if fs:file_exists("website/index.html") then
        return fs:canonical_path("website")
    end if
    if fs:file_exists("/home/volkix/prj/intpret/website/index.html") then
        return "/home/volkix/prj/intpret/website"
    end if
    return "website"
end function

function is_binary_ext(sequence low_path)
    return search:ends(".jpg", low_path) or search:ends(".jpeg", low_path) or
           search:ends(".png", low_path) or search:ends(".gif", low_path) or
           search:ends(".webp", low_path) or search:ends(".ico", low_path) or
           search:ends(".pdf", low_path) or search:ends(".woff", low_path) or
           search:ends(".woff2", low_path) or search:ends(".ttf", low_path) or
           search:ends(".zip", low_path)
end function

function mime_type_for(sequence filepath)
    sequence low = text:lower(filepath)
    if search:ends(".html", low) or search:ends(".htm", low) then
        return "text/html; charset=utf-8"
    elsif search:ends(".css", low) then
        return "text/css; charset=utf-8"
    elsif search:ends(".js", low) or search:ends(".mjs", low) then
        return "application/javascript; charset=utf-8"
    elsif search:ends(".json", low) then
        return "application/json; charset=utf-8"
    elsif search:ends(".svg", low) then
        return "image/svg+xml"
    elsif search:ends(".jpg", low) or search:ends(".jpeg", low) then
        return "image/jpeg"
    elsif search:ends(".png", low) then
        return "image/png"
    elsif search:ends(".gif", low) then
        return "image/gif"
    elsif search:ends(".webp", low) then
        return "image/webp"
    elsif search:ends(".ico", low) then
        return "image/x-icon"
    elsif search:ends(".pdf", low) then
        return "application/pdf"
    elsif search:ends(".md", low) then
        return "text/markdown; charset=utf-8"
    elsif search:ends(".txt", low) then
        return "text/plain; charset=utf-8"
    elsif search:ends(".woff2", low) then
        return "font/woff2"
    end if
    return "application/octet-stream"
end function

function cors_headers()
    return {
        {"Access-Control-Allow-Origin", "*"},
        {"Access-Control-Allow-Methods", "GET, POST, OPTIONS"},
        {"Access-Control-Allow-Headers", "Content-Type, Accept"},
        {"Cache-Control", "no-cache"}
    }
end function

function handle_health(sequence req)
    sequence body = json:encode(json:object_new({
        {"ok",          json:bool(1)},
        {"engine",      json:str("Euphorix VM")},
        {"version",     json:str(EUPHORIX_FINANZ_VERSION)},
        {"calculators", EUPHORIX_CALCULATOR_COUNT}
    }))
    return http:response_json(200, body, cors_headers())
end function

function handle_catalog(sequence req)
    sequence path = WEB_ROOT & "/rechner/calculators.json"
    object data = io:read_file(path)
    if sequence(data) then
        return http:response_json(200, data, cors_headers())
    end if
    return http:response_json(404, "{\"ok\":false,\"error\":\"calculators.json nicht gefunden\"}", cors_headers())
end function

function handle_wissen(sequence req)
    sequence path = WEB_ROOT & "/rechner/wissen.json"
    object data = io:read_file(path)
    if sequence(data) then
        return http:response_json(200, data, cors_headers())
    end if
    return http:response_json(404, "{\"ok\":false,\"error\":\"wissen.json nicht gefunden\"}", cors_headers())
end function

function handle_calculate(sequence req)
    sequence method = req[http:REQ_METHOD]
    if equal(method, "OPTIONS") then
        return http:response(204, "", "text/plain", cors_headers())
    end if

    sequence path = req[http:REQ_PATH]
    sequence prefix = "/api/rechner/"
    if length(path) <= length(prefix) or not equal(path[1..length(prefix)], prefix) then
        return http:response_json(400, "{\"ok\":false,\"error\":\"Fehlende Rechner-ID\"}", cors_headers())
    end if

    sequence calc_id = path[length(prefix) + 1 .. $]
    -- Trailing Slash entfernen falls vorhanden
    if length(calc_id) > 0 and calc_id[$] = '/' then
        calc_id = calc_id[1 .. $-1]
    end if

    sequence body = req[http:REQ_BODY]
    if length(body) = 0 then
        body = "{}"
    end if

    sequence result_json = finanz_calculate_json(calc_id, body)
    if search:match("\"ok\":false", result_json) then
        return http:response_json(404, result_json, cors_headers())
    end if
    return http:response_json(200, result_json, cors_headers())
end function

function handle_static(sequence req)
    sequence method = req[http:REQ_METHOD]
    if equal(method, "OPTIONS") then
        return http:response(204, "", "text/plain", cors_headers())
    end if

    sequence req_path = req[http:REQ_PATH]
    if length(req_path) = 0 or equal(req_path, "/") then
        req_path = "/index.html"
    elsif req_path[$] = '/' then
        req_path &= "index.html"
    end if

    -- Path-Traversal-Schutz
    if search:match("..", req_path) or find('\\', req_path) > 0 or find(0, req_path) > 0 then
        return http:response_html(403, "<h1>403 Forbidden</h1>")
    end if

    sequence target = WEB_ROOT & req_path
    if not fs:file_exists(target) then
        return http:response_html(404, "<h1>404 Not Found</h1><p>Datei nicht gefunden: " & req_path & "</p>")
    end if

    sequence low = text:lower(target)
    object content
    if is_binary_ext(low) then
        content = io:read_file(target, io:BINARY_MODE)
    else
        content = io:read_file(target)
    end if

    if not sequence(content) then
        return http:response_html(500, "<h1>500 Read Error</h1>")
    end if

    sequence mime = mime_type_for(target)
    return http:response(200, content, mime, {{"Cache-Control", "no-cache"}})
end function

procedure main()
    WEB_ROOT = resolve_web_root()
    integer port = 8080

    sequence args = command_line()
    if length(args) >= 3 then
        sequence parsed = get:value(args[3])
        if length(parsed) = 2 and parsed[1] = get:GET_SUCCESS and atom(parsed[2]) and parsed[2] > 0 then
            port = floor(parsed[2])
        end if
    end if

    integer srv = http:server_create("127.0.0.1", port)
    if srv <= 0 then
        printf(2, "FEHLER: Euphorix Website-Server konnte auf Port %d nicht gestartet werden.\n", {port})
        abort(1)
    end if

    http:route(srv, "GET",  "/api/health",     routine_id("handle_health"))
    http:route(srv, "GET",  "/api/rechner",    routine_id("handle_catalog"))
    http:route(srv, "GET",  "/api/wissen",     routine_id("handle_wissen"))
    http:route(srv, "POST", "/api/rechner/*",  routine_id("handle_calculate"))
    http:route(srv, "OPTIONS", "/api/*",       routine_id("handle_calculate"))
    http:route(srv, "*",    "*",               routine_id("handle_static"))

    printf(1, "=====================================================================\n")
    printf(1, "  Euphorix Website & Clean-Room Finanzrechner Backend\n")
    printf(1, "  URL:         http://127.0.0.1:%d/\n", {port})
    printf(1, "  Web-Root:    %s\n", {WEB_ROOT})
    printf(1, "  API-Engine:  Euphorix VM (%d Clean-Room Rechner unter /api/rechner/<id>)\n", {EUPHORIX_CALCULATOR_COUNT})
    printf(1, "  Beenden:     Ctrl+C\n")
    printf(1, "=====================================================================\n")

    http:serve_forever(srv)
end procedure

main()
