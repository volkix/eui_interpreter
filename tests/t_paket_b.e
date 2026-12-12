include std/unittest.e
include std/env.e as env
include std/log.e as log
include std/migrate.e as mig
include std/mail.e as mail
include std/sqlite.e as db
include std/pgsql.e as pg
include std/socket.e as sock
include std/thread.e as thr
include std/channel.e as ch
include std/io.e as io
include std/filesys.e as fs
include std/search.e as search
include std/os.e as os

set_test_verbosity(TEST_SHOW_ALL)

sequence tmp_dir = "/tmp/euphorix_paket_b_test"
integer r0 = system_exec("rm -rf " & tmp_dir & " && mkdir -p " & tmp_dir & "/migrations", 2)
test_equal("paket_b temp dir ready", 0, r0)

-- =============================================================================
-- 1. std/env.e (.env Loader)
-- =============================================================================
io:write_file(tmp_dir & "/.env",
    "# Kommentar\n" &
    "APP_NAME=\"Euphorix ERP\"\n" &
    "export APP_PORT=8090 # inline comment\n" &
    "DEBUG_MODE=true\n" &
    "SECRET_KEY='s3cr3t#key'\n" &
    "MULTILINE=\"Zeile1\\nZeile2\"\n"
)
env:clear()
integer loaded = env:load(tmp_dir & "/.env", 1)
test_equal("env:load count", 5, loaded)
test_equal("env:get APP_NAME", "Euphorix ERP", env:get("APP_NAME"))
test_equal("env:get_int APP_PORT", 8090, env:get_int("APP_PORT", 0))
test_equal("env:get_bool DEBUG_MODE", 1, env:get_bool("DEBUG_MODE", 0))
test_equal("env:get single-quoted with #", "s3cr3t#key", env:get("SECRET_KEY"))
test_equal("env:get escaped newline", "Zeile1\nZeile2", env:get("MULTILINE"))
test_equal("env:get missing fallback", "default_v", env:get("NON_EXISTENT_XYZ", "default_v"))
test_equal("env:has APP_NAME", 1, env:has("APP_NAME"))

-- =============================================================================
-- 2. std/log.e (Structured Logging + JSON + File Rotation)
-- =============================================================================
sequence log_path = tmp_dir & "/app.log"
log:set_console(0)
log:set_level(log:INFO)
log:set_name("erp-test")
log:set_format("json")
log:set_file(log_path, 300, 2) -- tiny 300-byte limit to trigger real rotation!

log:debug("sollte gefiltert werden", {{"k", 1}})
log:info("Server gestartet", {{"port", 8080}, {"env", "prod"}})
log:warn("Langsame Abfrage", {{"ms", 420}})
log:error("Verbindung unterbrochen", {{"retry", 3}})
log:info("Noch ein Eintrag fuer Rotation", {{"seq", 100}})
log:info("Und noch ein Eintrag fuer Rotation", {{"seq", 101}})

test_true("log file exists", fs:file_exists(log_path))
test_true("rotated backup .1 exists", fs:file_exists(log_path & ".1"))
sequence all_logs = ""
object l0 = io:read_file(log_path)
object l1 = io:read_file(log_path & ".1")
object l2 = io:read_file(log_path & ".2")
if sequence(l0) then all_logs &= l0 end if
if sequence(l1) then all_logs &= l1 end if
if sequence(l2) then all_logs &= l2 end if
test_equal("DEBUG filtered out", 0, search:match("sollte gefiltert werden", all_logs))
test_true("JSON log contains level INFO", search:match("\"level\":\"INFO\"", all_logs) > 0)
test_true("JSON log contains structured field", search:match("\"ms\":420", all_logs) > 0)
log:set_console(1)

-- =============================================================================
-- 3. std/migrate.e (SQLite Schema Migrations + Rollback)
-- =============================================================================
io:write_file(tmp_dir & "/migrations/001_create_users.sql",
    "-- Initial user table\n" &
    "CREATE TABLE users (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL);\n" &
    "INSERT INTO users (name) VALUES ('Alice');\n"
)
io:write_file(tmp_dir & "/migrations/002_add_email.sql",
    "ALTER TABLE users ADD COLUMN email TEXT DEFAULT '';\n" &
    "UPDATE users SET email = 'alice@example.de' WHERE name = 'Alice';\n"
)

integer conn = db:open(":memory:")
test_true("sqlite memory opened", conn > 0)

sequence pend1 = mig:pending("sqlite", conn, tmp_dir & "/migrations")
test_equal("2 pending migrations initially", 2, length(pend1))

sequence mr1 = mig:up("sqlite", conn, tmp_dir & "/migrations")
test_equal("migrate:up ok", 1, mr1[mig:RES_OK])
test_equal("migrate:up applied 2", 2, mr1[mig:RES_APPLIED])

-- Idempotency check
sequence mr2 = mig:up("sqlite", conn, tmp_dir & "/migrations")
test_equal("migrate:up idempotent ok", 1, mr2[mig:RES_OK])
test_equal("migrate:up idempotent applied 0", 0, mr2[mig:RES_APPLIED])

sequence st = mig:status("sqlite", conn)
test_equal("migrate:status lists 2 versions", 2, length(st))
test_equal("migrated data intact", "alice@example.de", db:query_value(conn, "SELECT email FROM users WHERE name='Alice'"))

-- Failing migration rolls back cleanly
sequence mr_bad = mig:apply_list("sqlite", conn, {
    {"003", "broken", "INSERT INTO users (name) VALUES ('ShouldRollback'); INVALID SQL HERE;"}
})
test_equal("broken migration fails cleanly", 0, mr_bad[mig:RES_OK])
test_equal("broken migration rolled back insert", 1, db:query_value(conn, "SELECT COUNT(*) FROM users"))
integer rc_db = db:close(conn)

-- =============================================================================
-- 4. std/mail.e (SMTP Client against local Mock SMTP Server in Virtual Thread)
-- =============================================================================
integer SMTP_PORT = 18992
atom smtp_ch = ch:new(2)
atom ready_ch = ch:new(2)

procedure mock_smtp_server(integer port, atom rch, atom out_ch)
    sock:socket srv = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
    integer b = sock:bind(srv, "127.0.0.1", port)
    integer l = sock:listen(srv, 5)
    integer ok_r = ch:send(rch, 1)
    object acc = sock:accept(srv)
    if sequence(acc) and length(acc) >= 1 and sequence(acc[1]) then
        sock:socket cli = acc[1]
        integer s1 = sock:send(cli, "220 euphorix-mock.local ESMTP Ready\r\n")
        sequence transcript = ""
        integer in_data = 0
        for step = 1 to 80 do
            object chunk = sock:receive(cli, 0)
            if not sequence(chunk) or length(chunk) = 0 then exit end if
            transcript &= chunk
            if not in_data then
                if search:match("EHLO", chunk) > 0 then
                    integer s2 = sock:send(cli, "250-euphorix-mock.local\r\n250 AUTH PLAIN LOGIN\r\n")
                elsif search:match("AUTH PLAIN", chunk) > 0 then
                    integer s3 = sock:send(cli, "235 2.7.0 Authentication successful\r\n")
                elsif search:match("MAIL FROM:", chunk) > 0 then
                    integer s4 = sock:send(cli, "250 OK\r\n")
                elsif search:match("RCPT TO:", chunk) > 0 then
                    integer s5 = sock:send(cli, "250 OK\r\n")
                elsif search:match("DATA", chunk) > 0 then
                    in_data = 1
                    integer s6 = sock:send(cli, "354 End data with <CR><LF>.<CR><LF>\r\n")
                elsif search:match("QUIT", chunk) > 0 then
                    integer s7 = sock:send(cli, "221 Bye\r\n")
                    exit
                end if
            else
                if search:match("\r\n.\r\n", transcript) > 0 then
                    in_data = 0
                    integer s8 = sock:send(cli, "250 2.0.0 Queued\r\n")
                end if
            end if
        end for
        integer c_cli = sock:close(cli)
        integer ok_o = ch:send(out_ch, transcript)
    else
        integer ok_o2 = ch:send(out_ch, "")
    end if
    integer c_srv = sock:close(srv)
end procedure

atom smtp_tid = thr:spawn(routine_id("mock_smtp_server"), {SMTP_PORT, ready_ch, smtp_ch})
object smtp_ready = ch:read(ready_ch, 0, 5)
test_equal("mock SMTP server ready", 1, smtp_ready)

io:write_file(tmp_dir & "/rechnung.txt", "Rechnung #42: 199,00 EUR")
sequence mcfg = mail:config("127.0.0.1", SMTP_PORT, "mailer@euphorix.local", "pw123", "none", "Euphorix <mailer@euphorix.local>")
sequence mres = mail:send(mcfg, "kunde@example.de", "Ihre Rechnung äöü", "Hallo Kunde, anbei Ihre Rechnung.", {
    {"html", "<h1>Hallo Kunde</h1><p>Anbei Ihre Rechnung.</p>"},
    {"attachments", {tmp_dir & "/rechnung.txt"}}
})
test_equal("mail:send succeeded", 1, mres[mail:RES_OK])

object smtp_log = ch:read(smtp_ch, "", 5)
integer j_smtp = thr:join(smtp_tid, 3)
ch:close(smtp_ch)
ch:close(ready_ch)
test_true("SMTP sent AUTH PLAIN", sequence(smtp_log) and search:match("AUTH PLAIN", smtp_log) > 0)
test_true("SMTP sent MAIL FROM", sequence(smtp_log) and search:match("MAIL FROM:<mailer@euphorix.local>", smtp_log) > 0)
test_true("SMTP sent RCPT TO", sequence(smtp_log) and search:match("RCPT TO:<kunde@example.de>", smtp_log) > 0)
test_true("SMTP encoded UTF-8 subject", sequence(smtp_log) and search:match("=?UTF-8?B?", smtp_log) > 0)
test_true("SMTP included multipart/mixed attachment", sequence(smtp_log) and search:match("filename=\"rechnung.txt\"", smtp_log) > 0)

-- =============================================================================
-- 5. std/pgsql.e Connection Pool API sanity check
-- =============================================================================
integer pool = pg:pool_open("postgresql://127.0.0.1:5432/nonexistent", 4)
test_true("pg:pool_open returns handle > 0", pool > 0)
test_equal("pg:pool_close returns 1", 1, pg:pool_close(pool))

integer r1 = system_exec("rm -rf " & tmp_dir, 2)
test_report()
