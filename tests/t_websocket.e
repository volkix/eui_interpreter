-- Testsuite: Native RFC 6455 WebSocket Server & Client (std/http.e)
include std/unittest.e
include std/http.e as http
include std/thread.e as thread

-- Startet einen lokalen HTTP-Server, der auf /ws ein WebSocket-Upgrade akzeptiert
integer port = 18949
integer srv = http:server_create("127.0.0.1", port)
test_true("WebSocket HTTP server created", srv > 0)

procedure ws_server_loop()
    object req = http:accept_request(srv, 5000)
    if sequence(req) then
        if http:ws_is_upgrade(req) then
            integer ws = http:ws_accept(req)
            if ws > 0 then
                -- 1. Textnachricht empfangen und spiegeln
                object m1 = http:ws_recv(ws, 5000)
                if sequence(m1) then
                    integer s1 = http:ws_send(ws, "ECHO:" & m1[2])
                end if
                -- 2. Binärnachricht empfangen und spiegeln
                object m2 = http:ws_recv(ws, 5000)
                if sequence(m2) then
                    integer s2 = http:ws_send_binary(ws, m2[2])
                end if
                -- 3. Nächste Nachricht empfangen (beantwortet Ping dazwischen automatisch mit Pong!)
                object m4 = http:ws_recv(ws, 5000)
                if sequence(m4) and m4[1] = http:WS_OP_TEXT then
                    integer s4 = http:ws_send(ws, "BYE:" & m4[2])
                end if
                integer cl = http:ws_close(ws, 1000, "done")
            end if
        else
            http:reply(req[http:REQ_CONN_ID], http:response(400, "Not WebSocket"))
        end if
    end if
end procedure

integer tid = thread:spawn(routine_id("ws_server_loop"), {})

-- Client verbindet per ws://
sequence ws_url = sprintf("ws://127.0.0.1:%d/ws", {port})
integer client = http:ws_connect(ws_url, {}, 5000, 1)
test_true("WebSocket client connected", client > 0)

-- 1. Text-Frame senden & Echo prüfen
test_equal("ws_send text", 1, http:ws_send(client, "Hallo Euphorix WebSocket!"))
object r1 = http:ws_recv(client, 5000)
test_true("ws_recv text is sequence", sequence(r1))
test_equal("ws_recv text opcode", http:WS_OP_TEXT, r1[1])
test_equal("ws_recv text echo", "ECHO:Hallo Euphorix WebSocket!", r1[2])

-- 2. Binary-Frame senden & prüfen
sequence bin_payload = {0, 1, 2, 127, 128, 254, 255}
test_equal("ws_send binary", 1, http:ws_send_binary(client, bin_payload))
object r2 = http:ws_recv(client, 5000)
test_true("ws_recv binary is sequence", sequence(r2))
test_equal("ws_recv binary opcode", http:WS_OP_BINARY, r2[1])
test_equal("ws_recv binary echo", bin_payload, r2[2])

-- 3. Client sendet Ping -> Server antwortet automatisch mit Pong -> danach finaler Text
test_equal("ws_ping client", 1, http:ws_ping(client, "hb"))
object rpong = http:ws_recv(client, 5000)
test_true("ws_recv pong is sequence", sequence(rpong))
test_equal("ws_recv pong opcode", http:WS_OP_PONG, rpong[1])
test_equal("ws_recv pong payload", "hb", rpong[2])

test_equal("ws_send final text", 1, http:ws_send(client, "tschau"))
object r3 = http:ws_recv(client, 5000)
test_true("ws_recv final reply is sequence", sequence(r3))
test_equal("ws_recv final text echo", "BYE:tschau", r3[2])

-- 4. Sauberes Schließen
test_equal("ws_close client", 1, http:ws_close(client, 1000, "bye"))
thread:join(tid)
integer sc = http:server_close(srv)

test_report()
