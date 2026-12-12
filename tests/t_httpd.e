include std/unittest.e
include std/http.e as http
include std/socket.e as sock
include std/pipeio.e as pipeio
include std/filesys.e as fs
include std/io.e as io
include std/os.e as os
include std/search.e as search
include std/base64.e as b64
include std/auth.e as auth
include std/text.e as text

set_test_verbosity(TEST_SHOW_ALL)

-- Locate project root whether invoked from project root or tests/
sequence root_prefix = "./"
if not fs:file_exists("demo/httpd/httpd.json") and fs:file_exists("../demo/httpd/httpd.json") then
    root_prefix = "../"
end if

sequence cl = command_line()
sequence eu_bin = root_prefix & "euphorix"
if length(cl) >= 1 and search:match("standalone", cl[1]) > 0 and fs:file_exists(root_prefix & "euphorix-standalone") then
    eu_bin = root_prefix & "euphorix-standalone"
elsif not fs:file_exists(eu_bin) and length(cl) >= 1 then
    eu_bin = cl[1]
end if

function wait_server_ready(sequence url, integer max_tries = 80)
    for i = 1 to max_tries do
        object r = http:get(url, {}, 0)
        if sequence(r) and length(r) >= 2 and r[http:STATUS] > 0 then
            return 1
        end if
        os:sleep(0.1)
    end for
    return 0
end function

function run_shell_capture(sequence cmd)
    object p = pipeio:exec(cmd)
    if atom(p) then return "" end if
    sequence out = ""
    while 1 do
        sequence chunk = pipeio:read(p[pipeio:STDOUT], 4096)
        if length(chunk) = 0 then exit end if
        out &= chunk
    end while
    pipeio:kill(p)
    return out
end function

-- =============================================================================
-- 1. Main Hybrid Server Test (HTTP + HTTPS via httpd.json + CLI port override)
-- =============================================================================
integer HTTP_PORT  = 18981
integer HTTPS_PORT = 18982
sequence cfg_path  = root_prefix & "demo/httpd/httpd.json"

sequence srv_cmd = sprintf("%s --serve --config \"%s\" --port %d --https-port %d --quiet",
                           {eu_bin, cfg_path, HTTP_PORT, HTTPS_PORT})
object srv_proc = pipeio:exec(srv_cmd)
test_true("hybrid httpd process started", sequence(srv_proc))

sequence base_http  = sprintf("http://127.0.0.1:%d", {HTTP_PORT})
sequence base_https = sprintf("https://127.0.0.1:%d", {HTTPS_PORT})

integer ready = wait_server_ready(base_http & "/info.html", 80)
test_equal("hybrid httpd HTTP listening", 1, ready)

if ready then
    -- 1.1 Static HTML + Security Headers
    sequence r_html = http:get(base_http & "/info.html")
    test_equal("static HTML status 200", 200, r_html[http:STATUS])
    test_true("static HTML content-type", search:match("text/html", http:header_get(r_html[http:HEADERS], "Content-Type")) > 0)
    test_true("static HTML body", search:match("Statische HTML-Seite", r_html[http:BODY]) > 0)
    test_equal("security header X-Content-Type-Options", "nosniff",
               http:header_get(r_html[http:HEADERS], "X-Content-Type-Options"))

    -- 1.2 Static CSS + ETag + 304 Not Modified
    sequence r_css = http:get(base_http & "/style.css")
    test_equal("static CSS status 200", 200, r_css[http:STATUS])
    test_true("static CSS content-type", search:match("text/css", http:header_get(r_css[http:HEADERS], "Content-Type")) > 0)
    sequence etag = http:header_get(r_css[http:HEADERS], "ETag")
    test_true("static CSS has ETag", length(etag) > 2)

    sequence r_304 = http:get(base_http & "/style.css", {{"If-None-Match", etag}})
    test_equal("conditional GET returns 304", 304, r_304[http:STATUS])

    -- 1.3 HEAD request on static file
    sequence r_head = http:request("HEAD", base_http & "/info.html")
    test_equal("HEAD status 200", 200, r_head[http:STATUS])
    test_equal("HEAD empty body", 0, length(r_head[http:BODY]))

    -- 1.4 Byte-Range request (206 Partial Content)
    sequence r_rng = http:get(base_http & "/info.html", {{"Range", "bytes=0-14"}})
    test_equal("Range status 206", 206, r_rng[http:STATUS])
    test_equal("Range exact 15 bytes", "<!DOCTYPE html>", r_rng[http:BODY])
    test_true("Range has Content-Range header",
              search:match("bytes 0-14/", http:header_get(r_rng[http:HEADERS], "Content-Range")) > 0)

    -- 1.5 Dynamic index.esp via "/" + partial include + GET query + XSS escaping
    sequence r_esp = http:get(base_http & "/?name=Volker+%3CAdmin%3E&betrag=1250.50")
    test_equal("index.esp status 200", 200, r_esp[http:STATUS])
    test_true("index.esp includes _nav.esp partial", search:match("Euphorix HTTPD", r_esp[http:BODY]) > 0)
    test_true("index.esp XSS escapes query param", search:match("Volker &lt;Admin&gt;", r_esp[http:BODY]) > 0)
    test_true("index.esp formats DIN 5008 eur()", search:match("1.250,50", r_esp[http:BODY]) > 0)
    test_true("index.esp reports is_https=0 over HTTP", search:match("is_https=0", r_esp[http:BODY]) > 0)

    -- 1.6 Dynamic ESP POST form handling
    sequence r_post = http:post(base_http & "/", "name=EuphorixPost&betrag=2500.00",
                                {{"Content-Type", "application/x-www-form-urlencoded"}})
    test_equal("POST index.esp status 200", 200, r_post[http:STATUS])
    test_true("POST method reflected", search:match("Methode: <strong>POST</strong>", r_post[http:BODY]) > 0)
    test_true("POST form name rendered", search:match("Hallo <strong>EuphorixPost</strong>!", r_post[http:BODY]) > 0)
    test_true("POST form betrag rendered", search:match("2.500,00", r_post[http:BODY]) > 0)

    -- 1.7 Clean ESP URL (/rechner -> rechner.esp) + Full-Euphorix JSP Mode (finanz/kredit.e)
    sequence r_jsp = http:get(base_http & "/rechner?betrag=100000&zins=4&jahre=10")
    test_equal("clean URL /rechner JSP status 200", 200, r_jsp[http:STATUS])
    test_true("rechner.esp computes monthly rate (1.012,45)", search:match("1.012,45", r_jsp[http:BODY]) > 0)

    -- 1.8 Security: block _partial, path traversal, dotfiles, blocked extensions
    sequence r_partial = http:get(base_http & "/_nav.esp")
    test_equal("direct access to _nav.esp blocked (403)", 403, r_partial[http:STATUS])

    sequence r_dot = http:get(base_http & "/.env")
    test_equal("dotfile /.env blocked (403)", 403, r_dot[http:STATUS])

    sequence r_ext = http:get(base_http & "/secret.e")
    test_equal("source file *.e blocked (403)", 403, r_ext[http:STATUS])

    sock:socket ts = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
    if sock:connect(ts, "127.0.0.1", HTTP_PORT) = sock:OK then
        integer s1 = sock:send(ts, "GET /../httpd.json HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n")
        object raw_resp = sock:receive(ts, 0)
        integer c1 = sock:close(ts)
        test_true("raw path traversal /../httpd.json blocked (403)",
                  s1 > 0 and c1 >= 0 and sequence(raw_resp) and search:match("403", raw_resp) > 0)
    else
        test_fail("could not connect raw TCP for traversal test")
    end if

    -- 1.9 Custom 404.esp error page
    sequence r_404 = http:get(base_http & "/gibts-nicht-hier")
    test_equal("custom 404 status", 404, r_404[http:STATUS])
    test_true("custom 404.esp renders path", search:match("/gibts-nicht-hier", r_404[http:BODY]) > 0)

    -- 1.10 HTTPS / TLS (auto self-signed cert via httpd.json)
    sequence r_tls_static = http:get(base_https & "/info.html", {}, 0)
    test_equal("HTTPS static HTML status 200", 200, r_tls_static[http:STATUS])
    test_true("HTTPS static HTML body", search:match("Statische HTML-Seite", r_tls_static[http:BODY]) > 0)

    sequence r_tls_esp = http:get(base_https & "/?name=TLS-User", {}, 0)
    test_equal("HTTPS index.esp status 200", 200, r_tls_esp[http:STATUS])
    test_true("HTTPS index.esp reports is_https=1", search:match("is_https=1", r_tls_esp[http:BODY]) > 0)
    test_true("HTTPS index.esp shows HTTPS badge", search:match("HTTPS / TLS", r_tls_esp[http:BODY]) > 0)
    test_true("HTTPS index.esp renders query param", search:match("TLS-User", r_tls_esp[http:BODY]) > 0)
end if

if sequence(srv_proc) then
    pipeio:kill(srv_proc)
end if

-- =============================================================================
-- 2. HTTP -> HTTPS 301 Redirect Test
-- =============================================================================
integer REDIR_HTTP  = 18983
integer REDIR_HTTPS = 18984
sequence redir_cmd = sprintf("%s --serve --config \"%s\" --port %d --https-port %d --redirect-https --quiet",
                             {eu_bin, cfg_path, REDIR_HTTP, REDIR_HTTPS})
object redir_proc = pipeio:exec(redir_cmd)
integer redir_ready = wait_server_ready(sprintf("https://127.0.0.1:%d/info.html", {REDIR_HTTPS}), 80)
test_equal("redirect httpd HTTPS listening", 1, redir_ready)

if redir_ready then
    sock:socket rs = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
    if sock:connect(rs, "127.0.0.1", REDIR_HTTP) = sock:OK then
        integer s2 = sock:send(rs, sprintf("GET /info.html?x=1 HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nConnection: close\r\n\r\n", {REDIR_HTTP}))
        object raw_redir = sock:receive(rs, 0)
        integer c2 = sock:close(rs)
        test_true("HTTP->HTTPS returns 301", s2 > 0 and c2 >= 0 and sequence(raw_redir) and search:match("301", raw_redir) > 0)
        test_true("HTTP->HTTPS Location header points to HTTPS port",
                  sequence(raw_redir) and search:match(sprintf("https://127.0.0.1:%d/info.html?x=1", {REDIR_HTTPS}), raw_redir) > 0)
    else
        test_fail("could not connect TCP for redirect test")
    end if
end if

if sequence(redir_proc) then
    pipeio:kill(redir_proc)
end if

-- =============================================================================
-- 3. Production Features Suite:
--    Basic Auth (PBKDF2), Reverse Proxy (+ 502), IP-ACL (CIDR),
--    Multi-Domain VHosts + SNI, TLS Zero-Downtime Hot-Reload, Rotating Log
-- =============================================================================
sequence tmp_dir = "/tmp/euphorix_httpd_prod_test"
integer rm_pre = system_exec("rm -rf " & tmp_dir, 2)
integer mk_ok = system_exec("mkdir -p " & tmp_dir & "/www/admin " & tmp_dir & "/www/local " & tmp_dir & "/www/blocked " & tmp_dir & "/site_a " & tmp_dir & "/site_b " & tmp_dir & "/certs " & tmp_dir & "/logs", 2)
test_equal("prod test temp dirs created", 0, mk_ok)

-- Create webroot files
io:write_file(tmp_dir & "/www/index.html", "DEFAULT-ROOT")
io:write_file(tmp_dir & "/www/admin/index.esp", "ADMIN-OK user=<%= auth_user %>")
io:write_file(tmp_dir & "/www/local/ok.txt", "LOCAL-ALLOWED")
io:write_file(tmp_dir & "/www/blocked/secret.txt", "SHOULD-NOT-SEE")
io:write_file(tmp_dir & "/site_a/index.html", "VHOST-ALPHA")
io:write_file(tmp_dir & "/site_b/index.html", "VHOST-BETA")

-- Generate distinct PEM certs for default (v1 + v2 for hot-reload) and vhosts alpha/beta (for SNI)
integer g1 = system_exec("openssl req -x509 -newkey rsa:2048 -nodes -keyout " & tmp_dir & "/certs/def.key -out " & tmp_dir & "/certs/def.pem -days 1 -subj '/CN=cert-v1.local' 2>/dev/null", 2)
integer g2 = system_exec("openssl req -x509 -newkey rsa:2048 -nodes -keyout " & tmp_dir & "/certs/def_v2.key -out " & tmp_dir & "/certs/def_v2.pem -days 1 -subj '/CN=cert-v2.local' 2>/dev/null", 2)
integer g3 = system_exec("openssl req -x509 -newkey rsa:2048 -nodes -keyout " & tmp_dir & "/certs/alpha.key -out " & tmp_dir & "/certs/alpha.pem -days 1 -subj '/CN=alpha.local' 2>/dev/null", 2)
integer g4 = system_exec("openssl req -x509 -newkey rsa:2048 -nodes -keyout " & tmp_dir & "/certs/beta.key -out " & tmp_dir & "/certs/beta.pem -days 1 -subj '/CN=beta.local' 2>/dev/null", 2)
test_equal("generated test PEM certificates", 0, g1 + g2 + g3 + g4)

-- Hash password via CLI (--hash-password) and verify std/auth.e compatibility
sequence pw_hash = text:trim(run_shell_capture(sprintf("%s --serve --hash-password \"geheim123\"", {eu_bin})))
test_true("--hash-password emits pbkdf2$ format", search:match("pbkdf2$65536$", pw_hash) = 1)
test_equal("std/auth.e verifies httpd --hash-password hash", 1, auth:verify_password("geheim123", pw_hash))

-- Start a tiny local backend HTTP server for Reverse-Proxy tests (in background worker)
integer BACKEND_PORT = 18988
integer backend_srv = http:server_create("127.0.0.1", BACKEND_PORT)
test_true("proxy backend server created", backend_srv > 0)

function on_backend_req(sequence req)
    sequence xff = http:header_get(req[http:REQ_HEADERS], "X-Forwarded-For")
    sequence xfp = http:header_get(req[http:REQ_HEADERS], "X-Forwarded-Proto")
    sequence payload = sprintf("{\"method\":\"%s\",\"path\":\"%s\",\"query\":\"%s\",\"body\":\"%s\",\"xff\":\"%s\",\"xfp\":\"%s\"}",
                               {req[http:REQ_METHOD], req[http:REQ_PATH], req[http:REQ_QUERY], req[http:REQ_BODY], xff, xfp})
    return http:response_json(200, payload, {{"X-Backend", "Euphorix-Upstream"}})
end function
http:route(backend_srv, "*", "*", routine_id("on_backend_req"))
integer backend_pid = http:server_background(backend_srv, 10)

integer PROD_HTTP  = 18985
integer PROD_HTTPS = 18986
sequence prod_cfg = sprintf(
    "{\n" &
    "  \"host\": \"127.0.0.1\",\n" &
    "  \"root\": \"%s/www\",\n" &
    "  \"http_port\": %d,\n" &
    "  \"https_port\": %d,\n" &
    "  \"tls\": {\n" &
    "    \"cert\": \"%s/certs/def.pem\",\n" &
    "    \"key\": \"%s/certs/def.key\",\n" &
    "    \"reload_interval_seconds\": 1\n" &
    "  },\n" &
    "  \"proxies\": [\n" &
    "    {\"prefix\": \"/api\", \"target\": \"http://127.0.0.1:%d\", \"strip_prefix\": true, \"timeout_ms\": 5000},\n" &
    "    {\"prefix\": \"/dead\", \"target\": \"http://127.0.0.1:18999\", \"strip_prefix\": true, \"timeout_ms\": 2000}\n" &
    "  ],\n" &
    "  \"auth\": [\n" &
    "    {\"prefix\": \"/admin\", \"realm\": \"Admin Zone\", \"users\": {\"boss\": \"%s\"}}\n" &
    "  ],\n" &
    "  \"access\": {\n" &
    "    \"paths\": [\n" &
    "      {\"prefix\": \"/blocked\", \"allow\": [\"10.0.0.0/8\"]},\n" &
    "      {\"prefix\": \"/local\", \"allow\": [\"127.0.0.0/8\"]}\n" &
    "    ]\n" &
    "  },\n" &
    "  \"vhosts\": {\n" &
    "    \"alpha.local\": {\"root\": \"%s/site_a\", \"tls\": {\"cert\": \"%s/certs/alpha.pem\", \"key\": \"%s/certs/alpha.key\"}},\n" &
    "    \"beta.local\": {\"root\": \"%s/site_b\", \"tls\": {\"cert\": \"%s/certs/beta.pem\", \"key\": \"%s/certs/beta.key\"}}\n" &
    "  },\n" &
    "  \"access_log\": false,\n" &
    "  \"access_log_file\": \"%s/logs/access.log\",\n" &
    "  \"access_log_max_mb\": 1,\n" &
    "  \"access_log_backups\": 2\n" &
    "}\n",
    {tmp_dir, PROD_HTTP, PROD_HTTPS, tmp_dir, tmp_dir, BACKEND_PORT, pw_hash,
     tmp_dir, tmp_dir, tmp_dir, tmp_dir, tmp_dir, tmp_dir, tmp_dir}
)
io:write_file(tmp_dir & "/httpd.json", prod_cfg)

sequence prod_cmd = sprintf("%s --serve --config \"%s/httpd.json\"", {eu_bin, tmp_dir})
object prod_proc = pipeio:exec(prod_cmd)
sequence prod_http  = sprintf("http://127.0.0.1:%d", {PROD_HTTP})
sequence prod_https = sprintf("https://127.0.0.1:%d", {PROD_HTTPS})

integer prod_ready = wait_server_ready(prod_http & "/", 80)
test_equal("production httpd listening", 1, prod_ready)

if prod_ready then
    -- 3.1 Basic Auth (PBKDF2)
    sequence r_noauth = http:get(prod_http & "/admin/")
    test_equal("Basic Auth without credentials returns 401", 401, r_noauth[http:STATUS])
    test_true("401 includes WWW-Authenticate header",
              search:match("Basic realm=\"Admin Zone\"", http:header_get(r_noauth[http:HEADERS], "WWW-Authenticate")) > 0)

    sequence bad_hdr = {{"Authorization", "Basic " & b64:encode("boss:falsch")}}
    sequence r_badauth = http:get(prod_http & "/admin/", bad_hdr)
    test_equal("Basic Auth wrong password returns 401", 401, r_badauth[http:STATUS])

    sequence ok_hdr = {{"Authorization", "Basic " & b64:encode("boss:geheim123")}}
    sequence r_okauth = http:get(prod_http & "/admin/", ok_hdr)
    test_equal("Basic Auth valid PBKDF2 password returns 200", 200, r_okauth[http:STATUS])
    test_equal("Basic Auth injects auth_user into ESP", "ADMIN-OK user=boss", r_okauth[http:BODY])

    -- 3.2 Reverse Proxy (GET, POST, strip_prefix, X-Forwarded-*, upstream header, 502)
    sequence r_px_get = http:get(prod_http & "/api/items?page=2")
    test_equal("Reverse Proxy GET status 200", 200, r_px_get[http:STATUS])
    test_true("Reverse Proxy strips /api prefix", search:match("\"path\":\"/items\"", r_px_get[http:BODY]) > 0)
    test_true("Reverse Proxy forwards query string", search:match("\"query\":\"page=2\"", r_px_get[http:BODY]) > 0)
    test_true("Reverse Proxy sets X-Forwarded-For", search:match("\"xff\":\"127.0.0.1\"", r_px_get[http:BODY]) > 0)
    test_true("Reverse Proxy sets X-Forwarded-Proto http", search:match("\"xfp\":\"http\"", r_px_get[http:BODY]) > 0)
    test_equal("Reverse Proxy forwards upstream response header", "Euphorix-Upstream",
               http:header_get(r_px_get[http:HEADERS], "X-Backend"))

    sequence r_px_post = http:post(prod_https & "/api/submit", "hello=world",
                                   {{"Content-Type", "text/plain"}}, 0)
    test_equal("Reverse Proxy HTTPS POST status 200", 200, r_px_post[http:STATUS])
    test_true("Reverse Proxy forwards POST body", search:match("\"body\":\"hello=world\"", r_px_post[http:BODY]) > 0)
    test_true("Reverse Proxy sets X-Forwarded-Proto https", search:match("\"xfp\":\"https\"", r_px_post[http:BODY]) > 0)

    sequence r_502 = http:get(prod_http & "/dead/ping")
    test_equal("Reverse Proxy unreachable backend returns 502", 502, r_502[http:STATUS])

    -- 3.3 IP Access Control (CIDR)
    sequence r_ip_ok = http:get(prod_http & "/local/ok.txt")
    test_equal("CIDR allow 127.0.0.0/8 permits localhost (200)", 200, r_ip_ok[http:STATUS])
    sequence r_ip_deny = http:get(prod_http & "/blocked/secret.txt")
    test_equal("CIDR allow 10.0.0.0/8 blocks localhost (403)", 403, r_ip_deny[http:STATUS])

    -- 3.4 Multi-Domain Virtual Hosts (Host header routing + SNI certificates)
    sequence r_vh_def = http:get(prod_http & "/")
    test_equal("Default VHost serves default root", "DEFAULT-ROOT", r_vh_def[http:BODY])

    -- Raw HTTP Host header test for VHost routing (Java HttpClient restricts Host header override)
    sock:socket s_vh_a = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
    if sock:connect(s_vh_a, "127.0.0.1", PROD_HTTP) = sock:OK then
        integer sa = sock:send(s_vh_a, "GET / HTTP/1.1\r\nHost: alpha.local\r\nConnection: close\r\n\r\n")
        object resp_a = sock:receive(s_vh_a, 0)
        integer ca = sock:close(s_vh_a)
        test_true("VHost Host: alpha.local serves site_a", sa > 0 and ca >= 0 and sequence(resp_a) and search:match("VHOST-ALPHA", resp_a) > 0)
    else
        test_fail("could not connect for VHost alpha test")
    end if

    sock:socket s_vh_b = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
    if sock:connect(s_vh_b, "127.0.0.1", PROD_HTTP) = sock:OK then
        integer sb = sock:send(s_vh_b, "GET / HTTP/1.1\r\nHost: beta.local:18985\r\nConnection: close\r\n\r\n")
        object resp_b = sock:receive(s_vh_b, 0)
        integer cb = sock:close(s_vh_b)
        test_true("VHost Host: beta.local serves site_b", sb > 0 and cb >= 0 and sequence(resp_b) and search:match("VHOST-BETA", resp_b) > 0)
    else
        test_fail("could not connect for VHost beta test")
    end if

    -- SNI TLS certificate inspection via openssl s_client
    sequence sni_alpha = run_shell_capture(sprintf("echo | openssl s_client -connect 127.0.0.1:%d -servername alpha.local 2>/dev/null | openssl x509 -noout -subject 2>/dev/null", {PROD_HTTPS}))
    sequence sni_beta  = run_shell_capture(sprintf("echo | openssl s_client -connect 127.0.0.1:%d -servername beta.local 2>/dev/null | openssl x509 -noout -subject 2>/dev/null", {PROD_HTTPS}))
    test_true("TLS SNI alpha.local serves CN=alpha.local", search:match("alpha.local", sni_alpha) > 0)
    test_true("TLS SNI beta.local serves CN=beta.local", search:match("beta.local", sni_beta) > 0)

    -- 3.5 Zero-Downtime TLS Certificate Hot-Reload
    sequence cert_before = run_shell_capture(sprintf("echo | openssl s_client -connect 127.0.0.1:%d 2>/dev/null | openssl x509 -noout -subject 2>/dev/null", {PROD_HTTPS}))
    test_true("TLS default cert initially serves CN=cert-v1.local", search:match("cert-v1.local", cert_before) > 0)

    -- Replace PEM files on disk WITHOUT restarting the server
    os:sleep(1.1)
    integer cp_ok = system_exec("cp " & tmp_dir & "/certs/def_v2.pem " & tmp_dir & "/certs/def.pem && cp " & tmp_dir & "/certs/def_v2.key " & tmp_dir & "/certs/def.key", 2)
    test_equal("replaced TLS cert/key files on disk", 0, cp_ok)

    sequence cert_after = run_shell_capture(sprintf("echo | openssl s_client -connect 127.0.0.1:%d 2>/dev/null | openssl x509 -noout -subject 2>/dev/null", {PROD_HTTPS}))
    test_true("TLS hot-reload serves new CN=cert-v2.local without restart", search:match("cert-v2.local", cert_after) > 0)

    -- 3.6 Rotating Access Log File populated
    test_true("access_log_file created", fs:file_exists(tmp_dir & "/logs/access.log"))
    object log_content = io:read_file(tmp_dir & "/logs/access.log")
    test_true("access_log_file records HTTP requests", sequence(log_content) and search:match("/api/items", log_content) > 0)
end if

if sequence(prod_proc) then
    pipeio:kill(prod_proc)
    os:sleep(0.1)
end if
http:server_close(backend_srv, backend_pid)

-- =============================================================================
-- 4. Per-IP Token-Bucket Rate Limiting Test (429 Too Many Requests)
-- =============================================================================
integer RL_PORT = 18987
sequence rl_cfg = sprintf(
    "{\"host\":\"127.0.0.1\",\"root\":\"%s/www\",\"http_port\":%d,\"https_port\":0,\"access_log\":false," &
    "\"rate_limit\":{\"enabled\":true,\"requests_per_second\":0.5,\"burst\":2}}\n",
    {tmp_dir, RL_PORT}
)
io:write_file(tmp_dir & "/rl.json", rl_cfg)

object rl_proc = pipeio:exec(sprintf("%s --serve --config \"%s/rl.json\"", {eu_bin, tmp_dir}))
-- Wait until port is accepting via raw socket (so we don't burn rate-limit tokens during wait!)
integer rl_ready = 0
for i = 1 to 60 do
    sock:socket ps = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
    if sock:connect(ps, "127.0.0.1", RL_PORT) = sock:OK then
        integer cp = sock:close(ps)
        rl_ready = 1
        exit
    end if
    integer cp2 = sock:close(ps)
    os:sleep(0.1)
end for
test_equal("rate-limit httpd listening", 1, rl_ready)

if rl_ready then
    sequence rl_url = sprintf("http://127.0.0.1:%d/", {RL_PORT})
    sequence r1 = http:get(rl_url)
    sequence r2 = http:get(rl_url)
    sequence r3 = http:get(rl_url)
    test_equal("RateLimit request #1 allowed (200)", 200, r1[http:STATUS])
    test_equal("RateLimit request #2 allowed (200)", 200, r2[http:STATUS])
    test_equal("RateLimit request #3 throttled (429)", 429, r3[http:STATUS])
    test_equal("RateLimit 429 includes Retry-After header", "1", http:header_get(r3[http:HEADERS], "Retry-After"))
    test_equal("RateLimit includes X-RateLimit-Limit header", "2", http:header_get(r1[http:HEADERS], "X-RateLimit-Limit"))
end if

if sequence(rl_proc) then
    pipeio:kill(rl_proc)
end if

integer rm_post = system_exec("rm -rf " & tmp_dir, 2)
test_report()
