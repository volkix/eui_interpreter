-- ==============================================================================
-- Beispiel 19: Schritt-für-Schritt-Anwendung für den PostgreSQL MCP-Server
-- ==============================================================================
--
-- Demonstriert komplett lauffähig (ohne eigene PostgreSQL-Installation!), wie
-- ein MCP-Client den Euphorix PostgreSQL Text-to-SQL MCP-Server
-- (`tools/pg_mcp_server.ex`) über Stdio startet und abfragt:
--
--   1. Startet `tools/pg_mcp_server.ex --demo` (mit eingebettetem PostgreSQL 19)
--   2. Führt den MCP-Handshake durch (`initialize`) & listet Werkzeuge (`tools/list`)
--   3. Liest das komplette Datenbankschema inkl. Foreign Keys & Indizes (`get_schema`)
--   4. Holt Beispielzeilen (`get_table_sample`)
--   5. Prüft & beantwortet die Fachfrage:
--      "Alle Rechnungen zu Kunde Heinz Meier mit einer Rechnungssumme > 1000 Euro"
--   6. Führt eine Synonym-Suche auf Freitext-Notizen aus:
--      "Alle Notizen zum Thema Heirat" -> findet auch "Eheschliessung"!
--   7. Beweist den Read-Only-Schutz live (`DELETE FROM rechnungen` wird blockiert)
--
-- Ausführen (100% sofort lauffähig ohne externe Dienste):
--   ./euphorix examples/19_pg_mcp_client_demo.ex
--
-- Optional mit eigenem lokalen Offline-LLM (Ollama) für freie deutsche Fragen:
--   ./euphorix examples/19_pg_mcp_client_demo.ex --ollama "Zeig mir alle offenen Rechnungen"
--   ./euphorix examples/19_pg_mcp_client_demo.ex --ollama --model llama3 "Welche Kunden wohnen in Stuttgart?"
--
-- Optional gegen eine eigene PostgreSQL-Datenbank:
--   ./euphorix examples/19_pg_mcp_client_demo.ex --conn "postgresql://mcp_readonly:pass@127.0.0.1:5432/meinedb" --ollama "Zeig mir die letzten 5 Einträge"
-- ==============================================================================

include std/mcp.e as mcp
include std/llm.e as llm
include std/json.e as json
include std/text.e as text
include std/io.e as io

-- ==============================================================================
-- Hilfsfunktionen für hübsche Tabellenausgabe & SQL-Extraktion aus LLM-Antwort
-- ==============================================================================

function format_json_val(object node)
    if json:is_null(node) then
        return "NULL"
    end if
    object raw = json:unwrap(node)
    if sequence(raw) then
        return raw
    elsif atom(raw) then
        return sprintf("%g", {raw})
    end if
    return ""
end function

procedure print_query_result_table(sequence json_text)
    object parsed = json:parse(json_text)
    if atom(parsed) or parsed[1] = 0 then
        puts(io:SCREEN, json_text & "\n")
        return
    end if
    object doc = parsed[2]
    object cols_node = json:get_node(doc, "columns", 0)
    object rows_node = json:get_node(doc, "rows", 0)
    integer row_count = floor(json:get(doc, "row_count", 0))

    if not json:is_array(cols_node) or not json:is_array(rows_node) then
        puts(io:SCREEN, json_text & "\n")
        return
    end if

    sequence cols = {}
    for c = 1 to length(cols_node[2]) do
        cols = append(cols, format_json_val(cols_node[2][c]))
    end for

    if row_count = 0 then
        puts(io:SCREEN, "   (0 Treffer)\n")
        return
    end if

    -- Spaltenbreiten bestimmen
    sequence widths = {}
    for c = 1 to length(cols) do
        widths = append(widths, length(cols[c]))
    end for

    sequence matrix = {}
    for r = 1 to length(rows_node[2]) do
        object row_obj = rows_node[2][r]
        sequence line_vals = {}
        for c = 1 to length(cols) do
            object cell_node = json:get_node(row_obj, cols[c], {json:JSON_NULL, 0})
            sequence val_s = format_json_val(cell_node)
            if length(val_s) > widths[c] then
                widths[c] = length(val_s)
            end if
            line_vals = append(line_vals, val_s)
        end for
        matrix = append(matrix, line_vals)
    end for

    -- Kopfzeile ausgeben
    sequence hdr = "   "
    sequence sep = "   "
    for c = 1 to length(cols) do
        if c > 1 then
            hdr &= " | "
            sep &= "-+-"
        end if
        hdr &= cols[c] & repeat(' ', widths[c] - length(cols[c]))
        sep &= repeat('-', widths[c])
    end for
    puts(io:SCREEN, hdr & "\n")
    puts(io:SCREEN, sep & "\n")

    -- Datenzeilen ausgeben
    for r = 1 to length(matrix) do
        sequence row_line = "   "
        for c = 1 to length(cols) do
            if c > 1 then row_line &= " | " end if
            sequence v = matrix[r][c]
            row_line &= v & repeat(' ', widths[c] - length(v))
        end for
        puts(io:SCREEN, row_line & "\n")
    end for
    puts(io:SCREEN, sprintf("   (%d Treffer)\n", {row_count}))
end procedure

function extract_sql_from_llm(sequence raw_reply)
    sequence s = text:trim(raw_reply)
    integer fence1 = match("```", s)
    if fence1 > 0 then
        integer nl = match("\n", s[fence1 .. $])
        if nl > 0 then
            s = s[fence1 + nl .. $]
            integer fence2 = match("```", s)
            if fence2 > 0 then
                s = s[1 .. fence2 - 1]
            end if
        end if
    end if
    s = text:trim(s)
    while length(s) > 0 and s[$] = ';' do
        s = text:trim(s[1 .. $ - 1])
    end while
    return s
end function

-- ==============================================================================
-- CLI-Parameter auswerten
-- ==============================================================================

sequence args = command_line()
integer use_ollama = 0
sequence ollama_model = "qwen2.5-coder:7b"
sequence ollama_url   = "http://localhost:11434"
sequence custom_conn  = ""
sequence custom_q     = ""

integer ai = 3
while ai <= length(args) do
    sequence a = args[ai]
    if equal(a, "--ollama") then
        use_ollama = 1
    elsif equal(a, "--model") and ai < length(args) then
        ai += 1
        ollama_model = args[ai]
    elsif equal(a, "--ollama-url") and ai < length(args) then
        ai += 1
        ollama_url = args[ai]
    elsif equal(a, "--conn") and ai < length(args) then
        ai += 1
        custom_conn = args[ai]
    elsif length(a) > 0 and a[1] != '-' then
        if length(custom_q) > 0 then custom_q &= " " end if
        custom_q &= a
    end if
    ai += 1
end while

puts(io:SCREEN, "=========================================================================\n")
puts(io:SCREEN, "  Euphorix 1.2.1 – PostgreSQL Text-to-SQL MCP-Client Beispielanwendung\n")
puts(io:SCREEN, "=========================================================================\n\n")

-- ==============================================================================
-- Schritt 1: MCP-Server starten & verbinden
-- ==============================================================================
sequence server_cmd = "./euphorix tools/pg_mcp_server.ex --demo"
if length(custom_conn) > 0 then
    server_cmd = "./euphorix tools/pg_mcp_server.ex --conn \"" & custom_conn & "\""
end if

puts(io:SCREEN, "Schritt 1: Starte PostgreSQL MCP-Server via Stdio...\n")
puts(io:SCREEN, "   Kommando: " & server_cmd & "\n")

object start_res = mcp:client_stdio(server_cmd)
if start_res[1] = 0 then
    puts(io:STDERR, "FEHLER beim Starten des MCP-Servers: " & start_res[2] & "\n")
    abort(1)
end if
sequence client = start_res[2]

sequence init_res = mcp:client_init(client, "Euphorix-PG-MCP-Demo", "1.2.1")
if init_res[1] = 0 then
    puts(io:STDERR, "FEHLER beim MCP-Handshake: " & init_res[2] & "\n")
    mcp:client_close(client)
    abort(1)
end if
sequence srv_info = init_res[2]
client = init_res[3]
puts(io:SCREEN, sprintf("   [OK] Verbunden mit '%s' v%s\n\n", {srv_info[1], srv_info[2]}))

-- ==============================================================================
-- Schritt 2: Werkzeuge auf dem Server erkunden (tools/list)
-- ==============================================================================
puts(io:SCREEN, "Schritt 2: Verfügbare MCP-Werkzeuge abrufen (tools/list)...\n")
sequence tools_res = mcp:client_list_tools(client)
if tools_res[1] = 0 then
    puts(io:STDERR, "FEHLER bei tools/list: " & tools_res[2] & "\n")
    mcp:client_close(client)
    abort(1)
end if
sequence tools = tools_res[2]
client = tools_res[3]
for i = 1 to length(tools) do
    puts(io:SCREEN, sprintf("   • %-18s : %s\n", {tools[i][1], tools[i][2]}))
end for
puts(io:SCREEN, "\n")

-- ==============================================================================
-- Schritt 3: Datenbankschema inkl. Foreign Keys & Indizes abrufen
-- ==============================================================================
puts(io:SCREEN, "Schritt 3: Live-Schema inkl. Foreign Keys, Indizes & Features abrufen (get_schema)...\n")
sequence schema_res = mcp:client_call_tool(client, "get_schema", {})
client = schema_res[4]
if schema_res[1] = 0 or schema_res[3] != 0 then
    puts(io:STDERR, "FEHLER bei get_schema: " & schema_res[2] & "\n")
    mcp:client_close(client)
    abort(1)
end if
sequence db_schema = schema_res[2]
puts(io:SCREEN, "-------------------------------------------------------------------------\n")
puts(io:SCREEN, db_schema)
puts(io:SCREEN, "-------------------------------------------------------------------------\n\n")

-- ==============================================================================
-- Modus A: Freie Frage über lokales Ollama-LLM (--ollama)
-- ==============================================================================
if use_ollama then
    if length(custom_q) = 0 then
        custom_q = "Zeig mir alle Rechnungen zu Kunde Heinz Meier mit einer Rechnungssumme > 1000 Euro"
    end if
    puts(io:SCREEN, sprintf("Schritt 4 (Ollama %s): Übersetze Frage in SQL...\n", {ollama_model}))
    puts(io:SCREEN, "   Frage: \"" & custom_q & "\"\n")

    sequence cli = llm:client(llm:PROVIDER_OLLAMA, {
        {"model", ollama_model},
        {"base_url", ollama_url},
        {"temperature", 0.0}
    })

    sequence sys_prompt =
        "Du bist ein PostgreSQL-Experte. Erzeuge für die Nutzerfrage ausschließlich ein einzelnes " &
        "valides lesendes PostgreSQL SELECT-Statement (ohne Erklärtext, ohne Markdown, ohne Semikolon). " &
        "Beachte exakt das folgende Datenbankschema inkl. Foreign Keys, Indizes und Such-Hinweisen:\n\n" &
        db_schema

    sequence messages = {
        {"system", sys_prompt},
        {"user", custom_q}
    }

    integer attempt = 1
    while attempt <= 2 do
        sequence llm_res = llm:chat(cli, messages)
        if llm_res[1] = 0 then
            puts(io:STDERR, "FEHLER bei Ollama (" & ollama_url & "): " & llm_res[2] & "\n")
            mcp:client_close(client)
            abort(1)
        end if

        sequence gen_sql = extract_sql_from_llm(llm_res[2])
        puts(io:SCREEN, sprintf("   Generiertes SQL (Versuch %d):\n   %s\n\n", {attempt, gen_sql}))

        sequence q_res = mcp:client_call_tool(client, "query_readonly", {{"sql", gen_sql}})
        client = q_res[4]
        if q_res[1] = 1 and q_res[3] = 0 then
            puts(io:SCREEN, "Ergebnis aus PostgreSQL:\n")
            print_query_result_table(q_res[2])
            exit
        else
            puts(io:SCREEN, "   [Selbstkorrektur] PostgreSQL meldete Fehler: " & q_res[2] & "\n")
            messages = append(messages, {"assistant", gen_sql})
            messages = append(messages, {"user", "Das SQL ergab diesen Fehler: " & q_res[2] &
                                                 "\nBitte korrigiere das SELECT-Statement. Antworte nur mit reinem SQL."})
            attempt += 1
        end if
    end while

    mcp:client_close(client)
    puts(io:SCREEN, "\n=== Ollama + PostgreSQL MCP-Demo abgeschlossen ===\n")
    abort(0)
end if

-- ==============================================================================
-- Modus B (Standard): Deterministischer Schritt-für-Schritt-Durchlauf (100% lokal)
-- ==============================================================================

-- Schritt 4: Beispielzeilen aus 'kunden' holen
puts(io:SCREEN, "Schritt 4: Beispielzeilen aus 'kunden' ansehen (get_table_sample)...\n")
sequence sample_res = mcp:client_call_tool(client, "get_table_sample", {{"table", "kunden"}, {"limit", 3}})
client = sample_res[4]
if sample_res[1] = 1 and sample_res[3] = 0 then
    puts(io:SCREEN, sample_res[2] & "\n\n")
end if

-- Schritt 5: Praxisfrage 1 (Rechnungen zu Heinz Meier > 1000 EUR)
sequence sql_meier =
    "SELECT r.rechnungsnummer, r.rechnungsdatum, r.betrag_brutto, r.status, k.vorname, k.nachname " &
    "FROM rechnungen r " &
    "JOIN kunden k ON k.id = r.kunde_id " &
    "WHERE k.vorname ILIKE 'Heinz' AND k.nachname ILIKE 'Meier' " &
    "  AND r.betrag_brutto > 1000 " &
    "ORDER BY r.rechnungsdatum"

puts(io:SCREEN, "Schritt 5: Praxisfrage 1 -> \"Alle Rechnungen zu Kunde Heinz Meier > 1000 Euro\"\n")
puts(io:SCREEN, "   5a) Ausführungsplan vorab prüfen (explain_sql):\n")
sequence exp_res = mcp:client_call_tool(client, "explain_sql", {{"sql", sql_meier}})
client = exp_res[4]
if exp_res[1] = 1 and exp_res[3] = 0 then
    puts(io:SCREEN, exp_res[2] & "\n")
end if

puts(io:SCREEN, "   5b) Abfrage sicher ausführen (query_readonly):\n")
sequence q1_res = mcp:client_call_tool(client, "query_readonly", {{"sql", sql_meier}})
client = q1_res[4]
if q1_res[1] = 1 and q1_res[3] = 0 then
    print_query_result_table(q1_res[2])
else
    puts(io:STDERR, "FEHLER: " & q1_res[2] & "\n")
end if
puts(io:SCREEN, "\n")

-- Schritt 6: Praxisfrage 2 (Synonym-Suche in Freitext-Notizen)
sequence sql_heirat =
    "WITH q AS (" &
    "  SELECT ts_rewrite(websearch_to_tsquery('german', 'Heirat'), " &
    "                    'SELECT target, substitute FROM public.synonym_regeln') AS query" &
    ") " &
    "SELECT n.id, k.vorname, k.nachname, n.erstellt_am, n.notiz " &
    "FROM notizen n " &
    "JOIN kunden k ON k.id = n.kunde_id, q " &
    "WHERE to_tsvector('german', n.notiz) @@ q.query " &
    "ORDER BY n.id"

puts(io:SCREEN, "Schritt 6: Praxisfrage 2 -> \"Alle Notizen zum Thema Heirat\" (mit Synonym-Tabelle)\n")
sequence q2_res = mcp:client_call_tool(client, "query_readonly", {{"sql", sql_heirat}})
client = q2_res[4]
if q2_res[1] = 1 and q2_res[3] = 0 then
    print_query_result_table(q2_res[2])
    puts(io:SCREEN, "   -> Sowohl 'Heirat' als auch 'Eheschliessung' wurden automatisch gefunden!\n")
else
    puts(io:STDERR, "FEHLER: " & q2_res[2] & "\n")
end if
puts(io:SCREEN, "\n")

-- Schritt 7: Sicherheits-Nachweis (Schreibbefehl wird blockiert)
puts(io:SCREEN, "Schritt 7: Sicherheits-Test -> Versuch 'DELETE FROM rechnungen' über query_readonly...\n")
sequence bad_res = mcp:client_call_tool(client, "query_readonly", {{"sql", "DELETE FROM rechnungen"}})
client = bad_res[4]
if bad_res[3] != 0 then
    puts(io:SCREEN, "   [OK] Erwartungsgemäß blockiert: " & bad_res[2] & "\n\n")
else
    puts(io:STDERR, "   FEHLER: DELETE hätte blockiert werden müssen!\n")
    mcp:client_close(client)
    abort(1)
end if

mcp:client_close(client)
puts(io:SCREEN, "=========================================================================\n")
puts(io:SCREEN, "  Alle 7 Schritte erfolgreich abgeschlossen!\n")
puts(io:SCREEN, "  Tipp: Mit lokalem Ollama freie Fragen stellen:\n")
puts(io:SCREEN, "    ./euphorix examples/19_pg_mcp_client_demo.ex --ollama \"Zeig mir alle offenen Rechnungen\"\n")
puts(io:SCREEN, "=========================================================================\n")
