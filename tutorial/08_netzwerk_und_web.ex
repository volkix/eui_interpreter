-- =============================================================================
-- Euphorix Tutorial - Kapitel 8: Netzwerk, HTTP, SSE, Sockets & Authentifizierung
-- Behandelte Module: std/http.e, std/socket.e, std/net/url.e, std/net/dns.e,
--                    std/net/common.e, std/auth.e, std/session.e, std/sse.e
-- Ausführen mit: ./euphorix tutorial/08_netzwerk_und_web.ex
-- =============================================================================

include std/http.e as http
include std/socket.e as sock
include std/net/url.e as url
include std/net/dns.e as dns
include std/net/common.e as net_common
include std/auth.e as auth
include std/session.e as sess
include std/sse.e as sse

puts(1, "=====================================================================\n")
puts(1, "  KAPITEL 8: Netzwerk, HTTP, SSE, Sockets, Auth & Sessions\n")
puts(1, "=====================================================================\n\n")

-- -----------------------------------------------------------------------------
-- 1. std/net/url.e - URLs analysieren & Percent-Encoding
-- Zerlegen in Protokoll, Host, Port, Pfad und Parameter.
-- -----------------------------------------------------------------------------
puts(1, "--- 1. std/net/url.e ---\n")
sequence api_url = "https://api.beispiel.de:8443/v1/produkte?kategorie=hardware&limit=20"
sequence teile = url:parse(api_url)

printf(1, "Host:           %s\n", {teile[url:URL_HOSTNAME]})
printf(1, "Port:           %d\n", {teile[url:URL_PORT]})
printf(1, "Pfad:           %s\n", {teile[url:URL_PATH]})
printf(1, "Query-String:   %s\n", {teile[url:URL_QUERY_STRING]})

sequence enc = url:encode("Suchbegriff mit Leerzeichen & Sonderzeichen")
printf(1, "URL Encoded:    %s\n", {enc})
printf(1, "URL Decoded:    %s\n\n", {url:decode(enc)})


-- -----------------------------------------------------------------------------
-- 2. std/http.e - HTTP/REST Client & Integrierter Microservice-Server
-- Synchrone GET/POST Aufrufe und Server-Routing.
-- -----------------------------------------------------------------------------
puts(1, "--- 2. std/http.e ---\n")
puts(1, "HTTP-Client API bereit für synchrone REST-Calls:\n")
puts(1, "  - http:get(\"https://api.server.de/daten\")\n")
puts(1, "  - http:post_json(\"https://api.server.de/post\", \"{\\\"status\\\": 1}\")\n")

-- Demonstrativer HTTP Microservice Server
integer srv = http:server_create("127.0.0.1", 9099)
printf(1, "HTTP Microservice Server-Instanz erstellt auf Port 9099: ID %d\n", {srv})
http:server_close(srv)
puts(1, "Server-Instanz nach Demo sauber geschlossen.\n\n")


-- -----------------------------------------------------------------------------
-- 3. std/socket.e - Low-Level BSD/TCP Sockets
-- Verbindungen auf Transportebene für eigene Netzwerkprotokolle.
-- -----------------------------------------------------------------------------
puts(1, "--- 3. std/socket.e ---\n")
object s = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
integer ist_gueltig = sequence(s)
printf(1, "TCP Streaming-Socket erstellt: %d (1 = Gültig)\n", {ist_gueltig})
sock:close(s)
puts(1, "Socket geschlossen.\n\n")


-- -----------------------------------------------------------------------------
-- 4. std/net/dns.e - Domain Name System Lookups
-- Auflösung von Hostnamen zu IP-Adressen (IPv4/IPv6).
-- -----------------------------------------------------------------------------
puts(1, "--- 4. std/net/dns.e ---\n")
object host_info = dns:host_by_name("localhost")
if sequence(host_info) then
    printf(1, "Offizieller Hostname: %s\n", {host_info[dns:HOST_OFFICIAL_NAME]})
end if
sequence ip_parsed = net_common:parse_ip_address("127.0.0.1:8080")
printf(1, "std/net/common.e IP-Check ('127.0.0.1'): %d | Host=%s Port=%d\n\n", {
    net_common:is_inetaddr("127.0.0.1"), ip_parsed[1], ip_parsed[2]
})


-- -----------------------------------------------------------------------------
-- 5. std/auth.e - Passwort-Hashing (PBKDF2-SHA256) & JWT (HS256)
-- Kryptografisch sichere Authentifizierung ohne externe Bibliotheken.
-- -----------------------------------------------------------------------------
puts(1, "--- 5. std/auth.e ---\n")
sequence pw_hash = auth:hash_password("Geheim!2026")
printf(1, "Passwort-Hash erzeugt:   %s...\n", {pw_hash[1..28]})
printf(1, "Passwort-Prüfung OK:     %d (Falsch: %d)\n", {
    auth:verify_password("Geheim!2026", pw_hash),
    auth:verify_password("Falsch", pw_hash)
})

sequence jwt_secret = "super-geheimer-signaturschluessel-2026"
sequence token = auth:create_jwt(`{"sub":"admin","rolle":"CFO"}`, jwt_secret, 3600)
sequence jwt_check = auth:verify_jwt(token, jwt_secret)
printf(1, "JWT erstellt & geprüft:  Gültig=%d | Payload=%s\n\n", {jwt_check[1], jwt_check[2]})


-- -----------------------------------------------------------------------------
-- 6. std/session.e & std/sse.e - Server-Sessions & Server-Sent Events
-- Zustandsverwaltung für Web-Apps und Echtzeit-Push-Streams an den Browser.
-- -----------------------------------------------------------------------------
puts(1, "--- 6. std/session.e & std/sse.e ---\n")
sequence s_res = sess:start("")
sequence sid = s_res[1]
sess:set(sid, "benutzer", "Dr. Mustermann")
printf(1, "Session gestartet:       %s... | Benutzer: %s\n", {
    sid[1..12], sess:get(sid, "benutzer", "")
})
printf(1, "Set-Cookie Header:       %s\n", {sess:cookie_header(sid)})
sess:destroy(sid)

sequence sse_msg = sse:event("ticker", `{"kurs":184.25}`, "ev-42", 3000)
printf(1, "SSE Event-Frame:\n%s", {sse_msg})
