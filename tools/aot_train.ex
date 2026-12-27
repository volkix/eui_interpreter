-- =============================================================================
-- Euphorix Project Leyden AOT-Cache Training Workload (JDK 25 / JEP 514 + 515)
-- =============================================================================
-- Uebt die wichtigsten VM-, Compiler-, Jackson-JSON-, XML-, SQLite-, Regex-,
-- ESP-, VS-UI-, VS-TUI- und Concurrency-Klassen rein im Arbeitsspeicher
-- (keine Dateien auf Platte, keine Netzwerk-Ports) fuer schnellen Kaltstart.
-- =============================================================================

include std/sequence.e as seq
include std/sort.e as srt
include std/text.e as txt
include std/utf8.e as utf8
include std/regex.e as re
include std/map.e as mp
include std/json.e as json
include std/xml.e as xml
include std/sqlite.e as db
include std/esp.e as esp
include std/vsui.e as vsui
include std/vstui.e as tui
include std/ui5.e as ui5
include std/base64.e as b64
include std/datetime.e as dt
include std/math.e as mth
include std/thread.e as thr
include std/channel.e as ch

procedure aot_worker(atom c, atom val)
    integer ok = ch:send(c, val * 2)
    if ok != ch:OK then
        abort(1)
    end if
end procedure

procedure run_training()
    -- 1. Core VM loops, sequences, sort, math, find & in-place indexing
    sequence nums = {}
    for i = 1 to 200 do
        nums = append(nums, remainder(i * 37, 97))
    end for
    nums = srt:sort(nums)
    atom total = mth:sum(nums)
    if total < 0 then
        abort(1)
    end if
    sequence aot_on = repeat(1, 256)
    for it = 1 to 50 do
        sequence fl = aot_on
        integer p = 2
        while p <= 256 do
            p = find(1, fl, p)
            if not p then exit end if
            for k = p + p to 256 by p do
                fl[k] = 0
            end for
            p += 1
        end while
    end for

    -- 2. Text, UTF-8, Base64, DateTime
    sequence s = utf8:upper("Euphorix AOT-Training: äöü ß")
    sequence enc = b64:encode(s)
    sequence dec = b64:decode(enc)
    if not equal(s, dec) then
        abort(1)
    end if
    sequence now_dt = dt:now()
    sequence formatted_dt = dt:format(now_dt, "%Y-%m-%d %H:%M:%S")
    if length(formatted_dt) < 10 then
        abort(1)
    end if

    -- 3. Regex & Map
    object rx = re:new("([a-z]+)-([0-9]+)")
    object m = re:find(rx, "item-42")
    if atom(m) then
        abort(1)
    end if
    mp:map tbl = mp:new()
    for i = 1 to 50 do
        mp:put(tbl, sprintf("k%d", {i}), i * 10)
    end for
    if mp:get(tbl, "k10", 0) != 100 then
        abort(1)
    end if

    -- 4. Jackson JSON
    sequence jstr = "{\"app\":\"Euphorix\",\"version\":1,\"items\":[1,2,3],\"ok\":true}"
    object jval = json:parse(jstr)
    sequence jout = json:stringify(jval)
    if length(jout) < 10 then
        abort(1)
    end if

    -- 5. XML DOM & XPath
    sequence xml_src = "<root><item id=\"1\">Alpha</item><item id=\"2\">Beta</item></root>"
    object doc = xml:parse(xml_src)
    if sequence(doc) then
        object xres = xml:xpath(xml_src, "/root/item[@id='2']/text()")
        if atom(xres) then
            abort(1)
        end if
    end if

    -- 6. SQLite in-memory
    integer conn = db:open(":memory:")
    if conn > 0 then
        integer r1 = db:exec(conn, "CREATE TABLE t (id INTEGER PRIMARY KEY, name TEXT)")
        integer r2 = db:exec(conn, "INSERT INTO t (name) VALUES ('AOT')")
        sequence rows = db:query(conn, "SELECT id, name FROM t")
        integer r3 = db:close(conn)
        if r1 < 0 or r2 < 0 or r3 < 0 or length(rows) != 1 then
            abort(1)
        end if
    end if

    -- 7. ESP, VS-UI, VS-TUI, UI5 (rein im Arbeitsspeicher)
    sequence html = esp:render("<b><%= msg %></b>", {{"msg", "AOT"}})
    sequence btn = vsui:button("b1", "OK", "on_ok", "")
    sequence ubtn = ui5:button("u1", "OK", "Emphasized")
    sequence scr = tui:create(80, 20, "AOT")
    scr = tui:draw_header(scr, "AOT", "Warmup", "sys")
    sequence patch = tui:render_patch(scr)
    if length(html) = 0 or length(btn) = 0 or length(ubtn) = 0 or length(patch) = 0 then
        abort(1)
    end if

    -- 8. Loom Virtual Threads & Channels
    atom c = ch:new(2)
    atom t = thr:spawn(routine_id("aot_worker"), {c, 21})
    object res = ch:read(c, -1)
    integer joined = thr:join(t)
    ch:close(c)
    if not equal(res, 42) or joined = 0 then
        abort(1)
    end if
end procedure

run_training()
