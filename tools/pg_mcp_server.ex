-- ==============================================================================
-- Euphorix PostgreSQL Text-to-SQL MCP Server (tools/pg_mcp_server.ex)
-- ==============================================================================
--
-- Abgesicherter Read-Only MCP-Server (Model Context Protocol, Stdio) für
-- PostgreSQL-Datenbanken. Liefert dem KI-Agenten (z. B. Antigravity, Claude
-- Desktop, Cursor oder einem lokalen Ollama-Client) automatisch:
--   1. Vollständige Tabellen- & View-Struktur inkl. Datentypen, NOT NULL,
--      Defaults, Primary Keys, Fachkommentaren (COMMENT ON) & Zeilenschätzung
--   2. Alle Foreign Keys (pg_constraint / pg_get_constraintdef) für sichere JOINs
--   3. Alle Indexdefinitionen (pg_indexes: B-Tree, Unique, GIN/tsvector, pgvector)
--   4. Beispielzeilen pro Tabelle (get_table_sample)
--   5. Sichere Ausführungsplan-Prüfung ohne Ausführung (explain_sql)
--   6. Mehrfach abgesicherte Read-Only-Abfrage (query_readonly):
--      - SQL-Validator (nur einzelnes SELECT/WITH, blockt DML/DDL/Admin/;)
--      - PostgreSQL-Transaktion mit SET LOCAL TRANSACTION READ ONLY
--      - Harte Zeitbegrenzung (SET LOCAL statement_timeout)
--      - Harte Zeilenbegrenzung (LIMIT) + garantierter ROLLBACK
--
-- Aufruf (Produktivbetrieb über Stdio – für ~/.gemini/config/mcp_config.json):
--   PG_CONN="postgresql://readonly_user:pass@127.0.0.1:5432/meinedb" \
--     ./euphorix tools/pg_mcp_server.ex
--
-- Optionen (CLI oder Umgebungsvariablen):
--   --conn <uri>         PostgreSQL Connection-URI / Conninfo (Env: PG_CONN)
--   --schema <name>      Datenbank-Schema, Standard: public   (Env: PG_SCHEMA)
--   --tables <a,b,c>     Optionale Tabellen-Whitelist         (Env: PG_TABLES)
--   --max-rows <n>       Max. Ergebniszeilen, Standard: 200   (Env: PG_MAX_ROWS)
--   --timeout-ms <ms>    Statement-Timeout, Standard: 5000    (Env: PG_TIMEOUT_MS)
--   --demo               Startet Embedded PostgreSQL mit ERP-Demodaten (Stdio)
--   --selftest           Führt automatisierten End-to-End & Security-Test aus
-- ==============================================================================

include std/mcp.e as mcp
include std/pgsql.e as pgsql
include std/json.e as json
include std/text.e as text
include std/convert.e as conv
include std/filesys.e as fs
include std/io.e as io

-- ==============================================================================
-- 1. Globale Konfiguration & Zustand
-- ==============================================================================

integer g_db           = 0
integer g_emb_srv      = 0
sequence g_emb_dir     = ""
sequence g_schema      = "public"
sequence g_table_allow = {}     -- Leer = alle Tabellen/Views im Schema
integer g_max_rows     = 200
integer g_timeout_ms   = 5000

function env_str(sequence name, sequence default_val = "")
    object v = getenv(name)
    if sequence(v) and length(v) > 0 then
        return v
    end if
    return default_val
end function

function parse_int_clamped(sequence s, integer default_val, integer min_v, integer max_v)
    sequence t = text:trim(s)
    if length(t) = 0 then return default_val end if
    atom n = conv:to_number(t)
    integer iv = floor(n)
    if iv < min_v then return min_v end if
    if iv > max_v then return max_v end if
    return iv
end function

function split_csv_lower(sequence csv)
    sequence out = {}
    sequence cur = ""
    for i = 1 to length(csv) do
        integer c = csv[i]
        if c = ',' then
            sequence t = text:lower(text:trim(cur))
            if length(t) > 0 then
                out = append(out, t)
            end if
            cur = ""
        else
            cur &= c
        end if
    end for
    sequence t = text:lower(text:trim(cur))
    if length(t) > 0 then
        out = append(out, t)
    end if
    return out
end function

function in_str_list(sequence item, sequence lst)
    for i = 1 to length(lst) do
        if equal(lst[i], item) then
            return 1
        end if
    end for
    return 0
end function

function is_table_allowed(sequence tbl_name)
    if length(g_table_allow) = 0 then
        return 1
    end if
    return in_str_list(text:lower(tbl_name), g_table_allow)
end function

function cell_to_str(object cell)
    if pgsql:is_null(cell) then
        return ""
    elsif sequence(cell) then
        return cell
    elsif atom(cell) then
        return sprintf("%g", {cell})
    end if
    return ""
end function

function is_ident_char(integer c)
    return (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z') or
           (c >= '0' and c <= '9') or c = '_'
end function

-- ==============================================================================
-- 2. SQL-Sicherheitsvalidator (Defense-in-Depth für Read-Only Queries)
-- ==============================================================================

constant FORBIDDEN_KEYWORDS = {
    "insert", "update", "delete", "drop", "alter", "create", "truncate",
    "grant", "revoke", "copy", "call", "do", "execute", "prepare",
    "deallocate", "lock", "vacuum", "reindex", "cluster", "comment",
    "set", "reset", "listen", "notify", "load", "security", "merge",
    "into", "discard", "checkpoint", "refresh"
}

constant FORBIDDEN_FUNCTIONS = {
    "pg_read_file", "pg_read_binary_file", "pg_ls_dir", "pg_stat_file",
    "lo_import", "lo_export", "lo_unlink", "lo_create", "lo_put",
    "pg_terminate_backend", "pg_cancel_backend", "pg_reload_conf",
    "pg_rotate_logfile", "pg_sleep", "dblink", "dblink_exec",
    "dblink_connect", "pg_authid", "pg_shadow", "set_config"
}

-- Bereinigt SQL von Kommentaren & String-Literalen für sichere Token-Prüfung.
-- Rückgabe: {ok, cleaned_sql_or_error, stripped_sql_for_execution}
function validate_readonly_sql(sequence raw_sql)
    sequence sql = text:trim(raw_sql)
    if length(sql) = 0 then
        return {0, "Leere SQL-Abfrage.", ""}
    end if
    if length(sql) > 16384 then
        return {0, "SQL-Abfrage überschreitet das Sicherheitslimit von 16 KB.", ""}
    end if

    -- Genau ein abschließendes Semikolon tolerieren und entfernen
    while length(sql) > 0 and sql[$] = ';' do
        sql = text:trim(sql[1 .. $ - 1])
    end while
    if length(sql) = 0 then
        return {0, "Leere SQL-Abfrage.", ""}
    end if

    -- Scanner: entfernt Kommentare und maskiert String-Literale / Identifier
    sequence scrubbed = ""
    integer i = 1
    integer n = length(sql)
    while i <= n do
        integer c = sql[i]

        -- Dollar-Quoting ($$ oder $tag$) in Read-Only-Abfragen grundsätzlich ablehnen
        if c = '$' and i < n then
            integer next_c = sql[i + 1]
            if next_c = '$' or (next_c >= 'a' and next_c <= 'z') or
               (next_c >= 'A' and next_c <= 'Z') or next_c = '_' then
                return {0, "Dollar-Quoting ($...$) ist aus Sicherheitsgründen nicht erlaubt.", ""}
            end if
        end if

        -- Einzeiliger Kommentar (-- ...)
        if c = '-' and i < n and sql[i + 1] = '-' then
            i += 2
            while i <= n and sql[i] != '\n' do
                i += 1
            end while
            scrubbed &= ' '

        -- Blockkommentar (/* ... */)
        elsif c = '/' and i < n and sql[i + 1] = '*' then
            i += 2
            integer closed = 0
            while i < n do
                if sql[i] = '*' and sql[i + 1] = '/' then
                    i += 2
                    closed = 1
                    exit
                end if
                i += 1
            end while
            if not closed then
                return {0, "Nicht geschlossener SQL-Kommentar (/* ... */).", ""}
            end if
            scrubbed &= ' '

        -- String-Literal ('...')
        elsif c = '\'' then
            i += 1
            integer closed = 0
            while i <= n do
                if sql[i] = '\'' then
                    if i < n and sql[i + 1] = '\'' then
                        i += 2 -- Escaped ''
                    else
                        i += 1
                        closed = 1
                        exit
                    end if
                else
                    i += 1
                end if
            end while
            if not closed then
                return {0, "Nicht geschlossenes String-Literal in SQL.", ""}
            end if
            scrubbed &= " '' "

        -- Quoted Identifier ("...")
        elsif c = '"' then
            i += 1
            integer closed = 0
            while i <= n do
                if sql[i] = '"' then
                    if i < n and sql[i + 1] = '"' then
                        i += 2
                    else
                        i += 1
                        closed = 1
                        exit
                    end if
                else
                    i += 1
                end if
            end while
            if not closed then
                return {0, "Nicht geschlossener Bezeichner (\"...\") in SQL.", ""}
            end if
            scrubbed &= " \"id\" "

        else
            scrubbed &= c
            i += 1
        end if
    end while

    -- Keine weiteren Semikolons erlaubt (blockt Stacked / Multi-Statements)
    for k = 1 to length(scrubbed) do
        if scrubbed[k] = ';' then
            return {0, "Mehrere SQL-Anweisungen (Semikolon) sind nicht erlaubt.", ""}
        end if
    end for

    -- Wörter/Tokens extrahieren
    sequence tokens = {}
    sequence cur = ""
    for k = 1 to length(scrubbed) do
        integer c = scrubbed[k]
        if is_ident_char(c) then
            if c >= 'A' and c <= 'Z' then c += 32 end if
            cur &= c
        else
            if length(cur) > 0 then
                tokens = append(tokens, cur)
                cur = ""
            end if
        end if
    end for
    if length(cur) > 0 then
        tokens = append(tokens, cur)
    end if

    if length(tokens) = 0 then
        return {0, "Keine gültige SQL-Anweisung erkannt.", ""}
    end if

    -- Muss mit SELECT oder WITH beginnen
    if not equal(tokens[1], "select") and not equal(tokens[1], "with") then
        return {0, sprintf("Nur lesende SELECT- oder WITH-Abfragen erlaubt (gefunden: '%s').", {tokens[1]}), ""}
    end if

    -- Verbotene Schlüsselwörter & Systemfunktionen prüfen
    for k = 1 to length(tokens) do
        sequence tok = tokens[k]
        if in_str_list(tok, FORBIDDEN_KEYWORDS) then
            return {0, sprintf("Verbotenes SQL-Schlüsselwort in Read-Only-Abfrage: '%s'.", {tok}), ""}
        end if
        if in_str_list(tok, FORBIDDEN_FUNCTIONS) then
            return {0, sprintf("Verbotene Systemfunktion/Systemtabelle in Read-Only-Abfrage: '%s'.", {tok}), ""}
        end if
    end for

    return {1, "OK", sql}
end function

-- ==============================================================================
-- 3. Schema-Inspektion (Tabellen, Spalten, PK, FK, Indizes, Kommentare)
-- ==============================================================================

function build_schema_report(integer db, sequence table_filter = "")
    sequence filter_l = text:lower(text:trim(table_filter))

    sequence ver_str = cell_to_str(pgsql:query_value(db, "SELECT version();", {}, "PostgreSQL"))
    sequence out = "=== POSTGRESQL DATENBANKSCHEMA (READ-ONLY) ===\n"
    out &= sprintf("Schema: %s | Max. Zeilen pro Query: %d | Timeout: %d ms\n",
                   {g_schema, g_max_rows, g_timeout_ms})
    out &= "Server: " & ver_str & "\n\n"

    -- 1. Tabellen & Views im Schema
    sequence tbl_rows = pgsql:query(db,
        "SELECT t.table_name, t.table_type, " &
        "       COALESCE(obj_description(c.oid, 'pg_class'), '') AS table_comment, " &
        "       COALESCE(c.reltuples::bigint, 0) AS approx_rows " &
        "FROM information_schema.tables t " &
        "LEFT JOIN pg_catalog.pg_namespace n ON n.nspname = t.table_schema " &
        "LEFT JOIN pg_catalog.pg_class c ON c.relnamespace = n.oid AND c.relname = t.table_name " &
        "WHERE t.table_schema = $1 " &
        "  AND t.table_type IN ('BASE TABLE', 'VIEW') " &
        "ORDER BY t.table_type, t.table_name;",
        {g_schema}
    )

    if length(tbl_rows) = 0 then
        return out & "(Keine Tabellen oder Views im Schema '" & g_schema & "' gefunden.)\n"
    end if

    -- 2. Primary-Key-Spalten vorab laden
    sequence pk_rows = pgsql:query(db,
        "SELECT kcu.table_name, kcu.column_name " &
        "FROM information_schema.table_constraints tc " &
        "JOIN information_schema.key_column_usage kcu " &
        "  ON tc.constraint_name = kcu.constraint_name " &
        " AND tc.table_schema = kcu.table_schema " &
        "WHERE tc.constraint_type = 'PRIMARY KEY' " &
        "  AND tc.table_schema = $1;",
        {g_schema}
    )

    -- 3. Alle Spalten inkl. Datentyp, Nullable, Default & Kommentar laden
    sequence col_rows = pgsql:query(db,
        "SELECT c.table_name, c.column_name, " &
        "       pg_catalog.format_type(a.atttypid, a.atttypmod) AS full_type, " &
        "       c.is_nullable, " &
        "       COALESCE(c.column_default, '') AS col_default, " &
        "       COALESCE(col_description(cls.oid, a.attnum), '') AS col_comment " &
        "FROM information_schema.columns c " &
        "JOIN pg_catalog.pg_namespace ns ON ns.nspname = c.table_schema " &
        "JOIN pg_catalog.pg_class cls ON cls.relnamespace = ns.oid AND cls.relname = c.table_name " &
        "JOIN pg_catalog.pg_attribute a ON a.attrelid = cls.oid AND a.attname = c.column_name " &
        "WHERE c.table_schema = $1 " &
        "ORDER BY c.table_name, c.ordinal_position;",
        {g_schema}
    )

    out &= "--- 1. TABELLEN & SPALTEN ---\n"
    integer shown_tables = 0

    for t = 1 to length(tbl_rows) do
        sequence tname   = cell_to_str(tbl_rows[t][1])
        sequence ttype   = cell_to_str(tbl_rows[t][2])
        sequence tcomm   = cell_to_str(tbl_rows[t][3])
        sequence tapprox = cell_to_str(tbl_rows[t][4])

        if not is_table_allowed(tname) then
            continue
        end if
        if length(filter_l) > 0 and match(filter_l, text:lower(tname)) = 0 then
            continue
        end if

        shown_tables += 1
        sequence kind_lbl = "TABLE"
        if equal(ttype, "VIEW") then kind_lbl = "VIEW" end if

        out &= sprintf("\n%s %s.%s (~%s Zeilen)", {kind_lbl, g_schema, tname, tapprox})
        if length(tcomm) > 0 then
            out &= "  -- " & tcomm
        end if
        out &= "\n"

        for ci = 1 to length(col_rows) do
            if equal(cell_to_str(col_rows[ci][1]), tname) then
                sequence cname = cell_to_str(col_rows[ci][2])
                sequence ctype = cell_to_str(col_rows[ci][3])
                sequence cnull = cell_to_str(col_rows[ci][4])
                sequence cdef  = cell_to_str(col_rows[ci][5])
                sequence ccomm = cell_to_str(col_rows[ci][6])

                integer is_pk = 0
                for p = 1 to length(pk_rows) do
                    if equal(cell_to_str(pk_rows[p][1]), tname) and
                       equal(cell_to_str(pk_rows[p][2]), cname) then
                        is_pk = 1
                        exit
                    end if
                end for

                out &= sprintf("  - %s : %s", {cname, ctype})
                if is_pk then out &= " [PK]" end if
                if equal(cnull, "NO") then out &= " NOT NULL" end if
                if length(cdef) > 0 then out &= " DEFAULT " & cdef end if
                if length(ccomm) > 0 then out &= "  -- " & ccomm end if
                out &= "\n"
            end if
        end for
    end for

    if shown_tables = 0 then
        return out & "(Keine passenden freigegebenen Tabellen gefunden.)\n"
    end if

    -- 4. Foreign Keys (Referenzielle Integrität -> exakte JOIN-Pfade)
    sequence fk_rows = pgsql:query(db,
        "SELECT cls.relname AS table_name, " &
        "       con.conname AS fk_name, " &
        "       pg_catalog.pg_get_constraintdef(con.oid, true) AS fk_def " &
        "FROM pg_catalog.pg_constraint con " &
        "JOIN pg_catalog.pg_class cls ON cls.oid = con.conrelid " &
        "JOIN pg_catalog.pg_namespace ns ON ns.oid = cls.relnamespace " &
        "WHERE con.contype = 'f' " &
        "  AND ns.nspname = $1 " &
        "ORDER BY cls.relname, con.conname;",
        {g_schema}
    )

    out &= "\n--- 2. FOREIGN KEYS (BEZIEHUNGEN / JOINS) ---\n"
    integer fk_count = 0
    for f = 1 to length(fk_rows) do
        sequence ftbl = cell_to_str(fk_rows[f][1])
        sequence fnam = cell_to_str(fk_rows[f][2])
        sequence fdef = cell_to_str(fk_rows[f][3])
        if is_table_allowed(ftbl) and
           (length(filter_l) = 0 or match(filter_l, text:lower(ftbl)) > 0) then
            out &= sprintf("  - %s (%s): %s\n", {ftbl, fnam, fdef})
            fk_count += 1
        end if
    end for
    if fk_count = 0 then
        out &= "  (Keine Foreign Keys definiert)\n"
    end if

    -- 5. Indizes (B-Tree, Unique, GIN/tsvector, pg_trgm, pgvector HNSW/IVFFlat)
    sequence idx_rows = pgsql:query(db,
        "SELECT tablename, indexname, indexdef " &
        "FROM pg_catalog.pg_indexes " &
        "WHERE schemaname = $1 " &
        "ORDER BY tablename, indexname;",
        {g_schema}
    )

    out &= "\n--- 3. INDIZES (PERFORMANCE-HINWEISE) ---\n"
    integer idx_count = 0
    for x = 1 to length(idx_rows) do
        sequence itbl = cell_to_str(idx_rows[x][1])
        sequence inam = cell_to_str(idx_rows[x][2])
        sequence idef = cell_to_str(idx_rows[x][3])
        if is_table_allowed(itbl) and
           (length(filter_l) = 0 or match(filter_l, text:lower(itbl)) > 0) then
            out &= sprintf("  - [%s] %s: %s\n", {itbl, inam, idef})
            idx_count += 1
        end if
    end for
    if idx_count = 0 then
        out &= "  (Keine Indizes definiert)\n"
    end if

    -- 6. Automatische Erkennung vorhandener Such-Features (synonym_regeln, pgvector, pg_trgm)
    object syn_cnt = pgsql:query_value(db,
        "SELECT COUNT(*) FROM information_schema.columns " &
        "WHERE table_schema = $1 AND table_name = 'synonym_regeln' " &
        "  AND column_name IN ('target', 'substitute');",
        {g_schema}, 0
    )
    integer has_synonym_regeln = (atom(syn_cnt) and syn_cnt >= 2)

    object trgm_cnt = pgsql:query_value(db,
        "SELECT COUNT(*) FROM pg_catalog.pg_extension WHERE extname = 'pg_trgm';",
        {}, 0
    )
    integer has_pg_trgm = (atom(trgm_cnt) and trgm_cnt > 0)

    sequence vec_cols = {}
    for ci = 1 to length(col_rows) do
        sequence vt = cell_to_str(col_rows[ci][1])
        sequence vc = cell_to_str(col_rows[ci][2])
        sequence vtype = text:lower(cell_to_str(col_rows[ci][3]))
        if is_table_allowed(vt) and
           (match("vector(", vtype) = 1 or match("halfvec(", vtype) = 1 or equal(vtype, "vector")) then
            vec_cols = append(vec_cols, vt & "." & vc & " (" & vtype & ")")
        end if
    end for

    out &= "\n--- 4. ERKANNTE SUCH-FEATURES ---\n"
    out &= "  - Deutsche Volltextsuche (tsvector / websearch_to_tsquery('german', ...)): VERFÜGBAR\n"
    if has_synonym_regeln then
        out &= sprintf("  - Synonym-Regeln (%s.synonym_regeln für ts_rewrite): VERFÜGBAR\n", {g_schema})
    end if
    if has_pg_trgm then
        out &= "  - Trigramm-/Tippfehlersuche (pg_trgm: similarity / %): VERFÜGBAR\n"
    end if
    if length(vec_cols) > 0 then
        out &= "  - pgvector-Spalten (<=> Cosinus / <-> L2): "
        for vi = 1 to length(vec_cols) do
            if vi > 1 then out &= ", " end if
            out &= vec_cols[vi]
        end for
        out &= "\n"
    end if

    out &= "\n--- HINWEISE FÜR SQL-GENERIERUNG ---\n"
    out &= "1. Nur lesende SELECT- oder WITH-Abfragen ohne abschließendes Semikolon erzeugen.\n"
    out &= "2. Für Personennamen bevorzugt ILIKE verwenden (z. B. vorname ILIKE 'Heinz' AND nachname ILIKE 'Meier').\n"
    out &= "3. Bestehende Foreign Keys für JOINs und vorhandene Indizes für WHERE/ORDER BY berücksichtigen.\n"
    out &= "4. FREITEXT- & NOTIZFELDER (Synonyme & Schreibweisen): Bei inhaltlichen Suchen in Text-/Notiz-/Bemerkungsfeldern " &
           "automatisch naheliegende deutsche Synonyme sowie ss/ß- und Umlaut-Varianten per OR einbeziehen " &
           "(z. B. für 'Heirat' auch 'Eheschließung', 'Eheschliessung', 'Hochzeit', 'Trauung').\n"
    if has_synonym_regeln then
        out &= sprintf("5. SYNONYM-TABELLE NUTZEN: Für Volltextsuchen bevorzugt ts_rewrite(websearch_to_tsquery('german', '...'), " &
                       "'SELECT target, substitute FROM %s.synonym_regeln') verwenden, damit gepflegte Fach- und Firmensynonyme greifen.\n",
                       {g_schema})
    else
        out &= "5. Falls ein GIN-/tsvector-Index auf dem Textfeld liegt, bevorzugt to_tsvector('german', COALESCE(spalte, '')) @@ " &
               "websearch_to_tsquery('german', 'Begriff OR Synonym1 OR Synonym2') nutzen; ohne Index mehrere ILIKE-Bedingungen mit OR verknüpfen.\n"
    end if
    if has_pg_trgm then
        out &= "6. Bei möglichen Tippfehlern oder Teilwörtern in Zusammensetzungen (z. B. 'Urkunde' in 'Heiratsurkunde') zusätzlich pg_trgm/ILIKE nutzen.\n"
    end if
    if length(vec_cols) > 0 then
        out &= "7. Für semantische Ähnlichkeitssuchen stehen die oben gelisteten pgvector-Spalten mit <=> (Cosinus-Distanz) bzw. <-> (L2) bereit.\n"
    end if
    return out
end function

-- ==============================================================================
-- 4. MCP-Resource & Tool-Handler
-- ==============================================================================

function res_pg_schema(sequence uri)
    return mcp:resource_result(uri, "text/plain; charset=utf-8", build_schema_report(g_db))
end function

function tool_get_schema(sequence args)
    sequence tbl_filter = mcp:arg(args, "table_filter", "")
    return mcp:tool_result(build_schema_report(g_db, tbl_filter))
end function

function tool_get_table_sample(sequence args)
    sequence tbl_raw = text:trim(mcp:arg(args, "table", ""))
    integer lim = floor(mcp:arg_num(args, "limit", 5))
    if lim < 1 then lim = 5 end if
    if lim > 20 then lim = 20 end if

    if length(tbl_raw) = 0 then
        return mcp:tool_error("Parameter 'table' ist erforderlich.")
    end if

    -- Prüfe gegen information_schema, dass Tabelle wirklich im erlaubten Schema existiert
    object exists_cnt = pgsql:query_value(g_db,
        "SELECT COUNT(*) FROM information_schema.tables " &
        "WHERE table_schema = $1 AND table_name = $2 " &
        "  AND table_type IN ('BASE TABLE', 'VIEW');",
        {g_schema, tbl_raw}, 0
    )
    if not atom(exists_cnt) or exists_cnt = 0 or not is_table_allowed(tbl_raw) then
        return mcp:tool_error(sprintf("Tabelle/View '%s' im Schema '%s' nicht gefunden oder nicht freigegeben.",
                                      {tbl_raw, g_schema}))
    end if

    sequence q_schema = pgsql:escape_identifier(g_db, g_schema)
    sequence q_table  = pgsql:escape_identifier(g_db, tbl_raw)
    sequence sql = sprintf("SELECT * FROM %s.%s LIMIT %d;", {q_schema, q_table, lim})

    pgsql:begin(g_db)
    pgsql:exec(g_db, "SET LOCAL TRANSACTION READ ONLY;")
    pgsql:exec(g_db, sprintf("SET LOCAL statement_timeout = '%dms';", {g_timeout_ms}))
    sequence raw = pgsql:query_raw(g_db, sql)
    sequence err = pgsql:errmsg(g_db)
    pgsql:rollback(g_db)

    if raw[pgsql:OK] = 0 then
        return mcp:tool_error("Fehler beim Laden der Beispielzeilen: " & err)
    end if

    sequence cols = raw[pgsql:COL_NAMES]
    sequence rows = raw[pgsql:ROWS]
    sequence json_rows = {}
    for r = 1 to length(rows) do
        sequence pairs = {}
        for c = 1 to length(cols) do
            object cell = rows[r][c]
            if sequence(cell) and not pgsql:is_null(cell) then
                cell = {json:JSON_STRING, cell}
            end if
            pairs = append(pairs, {cols[c], cell})
        end for
        json_rows = append(json_rows, {json:JSON_OBJECT, pairs})
    end for

    sequence payload = {
        json:JSON_OBJECT, {
            {"table", {json:JSON_STRING, g_schema & "." & tbl_raw}},
            {"sample_count", length(rows)},
            {"rows", {json:JSON_ARRAY, json_rows}}
        }
    }
    return mcp:tool_json_result(payload)
end function

function tool_explain_sql(sequence args)
    sequence raw_sql = mcp:arg(args, "sql", "")
    sequence chk = validate_readonly_sql(raw_sql)
    if chk[1] = 0 then
        return mcp:tool_error("Validierungsfehler: " & chk[2])
    end if
    sequence clean_sql = chk[3]

    pgsql:begin(g_db)
    pgsql:exec(g_db, "SET LOCAL TRANSACTION READ ONLY;")
    pgsql:exec(g_db, sprintf("SET LOCAL statement_timeout = '%dms';", {g_timeout_ms}))
    sequence raw = pgsql:query_raw(g_db, "EXPLAIN (FORMAT TEXT) " & clean_sql & ";")
    sequence err = pgsql:errmsg(g_db)
    pgsql:rollback(g_db)

    if raw[pgsql:OK] = 0 then
        return mcp:tool_error("EXPLAIN-Fehler (Syntax/Schema prüfen): " & err)
    end if

    sequence plan = "=== POSTGRESQL EXPLAIN-PLAN (ohne Ausführung) ===\n"
    sequence rows = raw[pgsql:ROWS]
    for i = 1 to length(rows) do
        plan &= cell_to_str(rows[i][1]) & "\n"
    end for
    return mcp:tool_result(plan)
end function

function tool_query_readonly(sequence args)
    sequence raw_sql = mcp:arg(args, "sql", "")
    integer req_lim = floor(mcp:arg_num(args, "limit", g_max_rows))
    if req_lim < 1 then req_lim = g_max_rows end if
    if req_lim > g_max_rows then req_lim = g_max_rows end if

    sequence chk = validate_readonly_sql(raw_sql)
    if chk[1] = 0 then
        return mcp:tool_error("Abfrage abgelehnt: " & chk[2])
    end if
    sequence clean_sql = chk[3]

    -- Harte Zeilenbegrenzung (+1 zur Erkennung von Truncation)
    sequence wrapped_sql = sprintf("SELECT * FROM (%s) AS _mcp_q LIMIT %d;", {clean_sql, req_lim + 1})

    pgsql:begin(g_db)
    if pgsql:exec(g_db, "SET LOCAL TRANSACTION READ ONLY;") = 0 then
        sequence e1 = pgsql:errmsg(g_db)
        pgsql:rollback(g_db)
        return mcp:tool_error("Konnte Read-Only-Transaktion nicht aktivieren: " & e1)
    end if
    pgsql:exec(g_db, sprintf("SET LOCAL statement_timeout = '%dms';", {g_timeout_ms}))

    sequence raw = pgsql:query_raw(g_db, wrapped_sql)
    sequence err = pgsql:errmsg(g_db)
    pgsql:rollback(g_db)

    if raw[pgsql:OK] = 0 then
        return mcp:tool_error("PostgreSQL-Fehler: " & err)
    end if

    sequence cols = raw[pgsql:COL_NAMES]
    sequence rows = raw[pgsql:ROWS]
    integer truncated = 0
    if length(rows) > req_lim then
        truncated = 1
        rows = rows[1 .. req_lim]
    end if

    sequence col_nodes = {}
    for c = 1 to length(cols) do
        col_nodes = append(col_nodes, {json:JSON_STRING, cols[c]})
    end for

    sequence json_rows = {}
    for r = 1 to length(rows) do
        sequence pairs = {}
        for c = 1 to length(cols) do
            object cell = rows[r][c]
            if sequence(cell) and not pgsql:is_null(cell) then
                cell = {json:JSON_STRING, cell}
            end if
            pairs = append(pairs, {cols[c], cell})
        end for
        json_rows = append(json_rows, {json:JSON_OBJECT, pairs})
    end for

    sequence payload = {
        json:JSON_OBJECT, {
            {"row_count", length(rows)},
            {"truncated", {json:JSON_BOOL, truncated}},
            {"max_rows", req_lim},
            {"columns", {json:JSON_ARRAY, col_nodes}},
            {"rows", {json:JSON_ARRAY, json_rows}}
        }
    }
    return mcp:tool_json_result(payload)
end function

function prompt_ask_database(sequence args)
    sequence question = mcp:arg(args, "question", "")
    sequence txt =
        "Beantworte die folgende Fachfrage ausschließlich auf Basis der PostgreSQL-Datenbank:\n" &
        "Frage: " & question & "\n\n" &
        "Vorgehen:\n" &
        "1. Rufe zuerst das Tool 'get_schema' auf, um Tabellen, Spalten, Foreign Keys, Kommentare und Indizes zu sehen.\n" &
        "2. Nutze bei Unklarheiten zu Wertformaten 'get_table_sample'.\n" &
        "3. Erstelle ein lesendes PostgreSQL-SELECT (ILIKE bei Namen, Foreign Keys/Indizes nutzen).\n" &
        "4. Bei inhaltlichen Suchen in Freitext-/Notizfeldern: beziehe automatisch deutsche Synonyme und ss/ß-Varianten per OR ein " &
        "(z. B. 'Heirat' -> auch 'Eheschließung', 'Eheschliessung', 'Hochzeit', 'Trauung') bzw. nutze ts_rewrite mit 'synonym_regeln', falls im Schema vorhanden.\n" &
        "5. Führe das SQL mit 'query_readonly' aus. Korrigiere das SQL bei einem eventuellen Fehler automatisch.\n" &
        "6. Fasse das Ergebnis übersichtlich auf Deutsch zusammen."
    return mcp:prompt_result("PostgreSQL Text-to-SQL Anfrage", {
        {"user", txt}
    })
end function

-- ==============================================================================
-- 5. Demo-Datenbank (Embedded PostgreSQL 19 für --demo und --selftest)
-- ==============================================================================

function start_demo_db(sequence data_dir, integer port)
    if not pgsql:embedded_available() then
        puts(2, "FEHLER: Embedded PostgreSQL unter vendor/pgsql/bin nicht gefunden.\n")
        return 0
    end if
    if fs:file_exists(data_dir) then
        fs:remove_directory(data_dir, 1)
    end if
    sequence h = pgsql:open_embedded(data_dir, port, "erp_demo")
    if h[1] <= 0 then
        puts(2, "FEHLER beim Starten von Embedded PostgreSQL: " & h[3] & "\n")
        return 0
    end if
    g_db = h[1]
    g_emb_srv = h[2]
    g_emb_dir = data_dir

    -- Realistisches ERP-Schema mit PK, FK, Indizes & Kommentaren
    pgsql:exec(g_db,
        "CREATE TABLE kunden (" &
        "  id SERIAL PRIMARY KEY," &
        "  kundennummer VARCHAR(20) NOT NULL UNIQUE," &
        "  vorname VARCHAR(80) NOT NULL," &
        "  nachname VARCHAR(80) NOT NULL," &
        "  firma VARCHAR(120)," &
        "  ort VARCHAR(80)," &
        "  aktiv BOOLEAN NOT NULL DEFAULT true" &
        ");"
    )
    pgsql:exec(g_db, "COMMENT ON TABLE kunden IS 'Kundenstamm des ERP-Systems';")
    pgsql:exec(g_db, "COMMENT ON COLUMN kunden.kundennummer IS 'Eindeutige Kundennummer (z. B. K-1001)';")
    pgsql:exec(g_db, "CREATE INDEX idx_kunden_name ON kunden (nachname, vorname);")

    pgsql:exec(g_db,
        "CREATE TABLE rechnungen (" &
        "  id SERIAL PRIMARY KEY," &
        "  rechnungsnummer VARCHAR(30) NOT NULL UNIQUE," &
        "  kunde_id INTEGER NOT NULL REFERENCES kunden(id) ON DELETE RESTRICT," &
        "  rechnungsdatum DATE NOT NULL," &
        "  betrag_netto NUMERIC(12,2) NOT NULL," &
        "  betrag_brutto NUMERIC(12,2) NOT NULL," &
        "  status VARCHAR(20) NOT NULL DEFAULT 'offen'," &
        "  bemerkung TEXT" &
        ");"
    )
    pgsql:exec(g_db, "COMMENT ON TABLE rechnungen IS 'Ausgangsrechnungen an Kunden';")
    pgsql:exec(g_db, "COMMENT ON COLUMN rechnungen.betrag_brutto IS 'Rechnungssumme in EUR inkl. MwSt';")
    pgsql:exec(g_db, "COMMENT ON COLUMN rechnungen.status IS 'Werte: offen, bezahlt, storniert';")
    pgsql:exec(g_db, "CREATE INDEX idx_rechnungen_kunde_id ON rechnungen (kunde_id);")
    pgsql:exec(g_db, "CREATE INDEX idx_rechnungen_brutto ON rechnungen (betrag_brutto);")
    pgsql:exec(g_db, "CREATE INDEX idx_rechnungen_bemerkung_fts ON rechnungen USING gin (to_tsvector('german', COALESCE(bemerkung, '')));")

    -- Notizen-Tabelle (für Freitext- & Synonymsubsuchen, z. B. Heirat / Eheschliessung)
    pgsql:exec(g_db,
        "CREATE TABLE notizen (" &
        "  id SERIAL PRIMARY KEY," &
        "  kunde_id INTEGER NOT NULL REFERENCES kunden(id) ON DELETE CASCADE," &
        "  erstellt_am DATE NOT NULL," &
        "  notiz TEXT NOT NULL" &
        ");"
    )
    pgsql:exec(g_db, "COMMENT ON TABLE notizen IS 'Kundennotizen und Gesprächsvermerke (Freitext)';")
    pgsql:exec(g_db, "CREATE INDEX idx_notizen_kunde_id ON notizen (kunde_id);")
    pgsql:exec(g_db, "CREATE INDEX idx_notizen_fts ON notizen USING gin (to_tsvector('german', notiz));")

    -- Pflegeleichte Synonymtabelle + View für ts_rewrite
    pgsql:exec(g_db,
        "CREATE TABLE synonyme (" &
        "  gruppe_id INT NOT NULL," &
        "  begriff TEXT NOT NULL," &
        "  PRIMARY KEY (gruppe_id, begriff)" &
        ");"
    )
    pgsql:exec(g_db, "COMMENT ON TABLE synonyme IS 'Fach- und Alltagssynonyme in Gruppen (für ts_rewrite über synonym_regeln)';")
    pgsql:exec(g_db,
        "INSERT INTO synonyme (gruppe_id, begriff) VALUES " &
        "(1, 'Heirat'), (1, 'Eheschließung'), (1, 'Eheschliessung'), (1, 'Hochzeit'), (1, 'Trauung')," &
        "(2, 'Rechnung'), (2, 'Faktura'), (2, 'Beleg');"
    )
    pgsql:exec(g_db,
        "CREATE VIEW synonym_regeln AS " &
        "SELECT phraseto_tsquery('german', s.begriff) AS target, " &
        "       websearch_to_tsquery('german', string_agg(DISTINCT '\"' || g.begriff || '\"', ' OR ')) AS substitute " &
        "FROM synonyme s " &
        "JOIN synonyme g ON g.gruppe_id = s.gruppe_id " &
        "GROUP BY s.begriff;"
    )

    -- Beispieldaten (inkl. Heinz Meier mit Rechnungen > 1000 EUR und <= 1000 EUR)
    pgsql:exec(g_db, "INSERT INTO kunden (kundennummer, vorname, nachname, firma, ort) VALUES " &
                     "('K-1001', 'Heinz', 'Meier', 'Meier Maschinenbau GmbH', 'Stuttgart')," &
                     "('K-1002', 'Sabine', 'Schulz', 'Schulz Elektro KG', 'Hamburg')," &
                     "('K-1003', 'Heinz', 'Müller', 'Müller Bau', 'München');")

    pgsql:exec(g_db, "INSERT INTO rechnungen (rechnungsnummer, kunde_id, rechnungsdatum, betrag_netto, betrag_brutto, status, bemerkung) VALUES " &
                     "('RE-2026-001', 1, '2026-01-15', 1500.00, 1785.00, 'bezahlt', 'Wartung CNC-Fräse')," &
                     "('RE-2026-002', 1, '2026-02-20',  420.00,  499.80, 'bezahlt', 'Ersatzteil-Kleinteile')," &
                     "('RE-2026-003', 1, '2026-03-10', 2850.00, 3391.50, 'offen',   'Steuerungsmodul X2')," &
                     "('RE-2026-004', 2, '2026-03-12', 1900.00, 2261.00, 'offen',   'Schaltschrank-Umbau')," &
                     "('RE-2026-005', 3, '2026-03-18', 1100.00, 1309.00, 'bezahlt', 'Baustellen-Lieferung');")

    pgsql:exec(g_db, "INSERT INTO notizen (kunde_id, erstellt_am, notiz) VALUES " &
                     "(1, '2026-02-01', 'Namensänderung nach Heirat vorgemerkt')," &
                     "(2, '2026-02-14', 'Neue Adresse nach Eheschliessung eingereicht')," &
                     "(3, '2026-03-01', 'Angebot für Frühjahrsmesse besprochen');")

    pgsql:exec(g_db, "ANALYZE;")
    return 1
end function

procedure cleanup_db()
    if g_emb_srv > 0 then
        pgsql:close_embedded(g_db, g_emb_srv)
        g_db = 0
        g_emb_srv = 0
        if length(g_emb_dir) > 0 and fs:file_exists(g_emb_dir) then
            fs:remove_directory(g_emb_dir, 1)
        end if
    elsif g_db > 0 then
        pgsql:close(g_db)
        g_db = 0
    end if
end procedure

-- ==============================================================================
-- 6. Server-Registrierung
-- ==============================================================================

function create_pg_mcp_server()
    integer srv = mcp:server(
        "euphorix-postgres-readonly",
        "1.0.0",
        "Abgesicherter Read-Only PostgreSQL MCP-Server mit Schema-, Foreign-Key-, Index-Inspektion und Text-to-SQL-Ausführung"
    )

    mcp:register_resource(srv, "pg://schema", "PostgreSQL Schema (Tabellen, FKs, Indizes)",
                          "text/plain", routine_id("res_pg_schema"),
                          "Vollständiges Datenbankschema inkl. Spalten, Kommentaren, Foreign Keys und Indexdefinitionen")

    mcp:register_tool(srv, "get_schema",
        "Liefert Tabellen, Views, Spalten, Datentypen, Kommentare, Primary Keys, Foreign Keys und Indizes der PostgreSQL-Datenbank.",
        {
            {"table_filter", "string", "Optionaler Teilname einer Tabelle zum Filtern (leer = alle Tabellen)", 0}
        },
        routine_id("tool_get_schema"))

    mcp:register_tool(srv, "get_table_sample",
        "Liefert einige Beispielzeilen einer Tabelle, um reale Datenformate und Wertebereiche zu erkennen.",
        {
            {"table", "string", "Tabellen- oder View-Name (ohne Schema-Präfix)", 1},
            {"limit", "number", "Anzahl Beispielzeilen (Standard: 5, max. 20)", 0}
        },
        routine_id("tool_get_table_sample"))

    mcp:register_tool(srv, "explain_sql",
        "Prüft ein SELECT-Statement per PostgreSQL EXPLAIN (ohne Ausführung) auf Syntax, JOINs und Index-Nutzung.",
        {
            {"sql", "string", "Zu prüfendes PostgreSQL SELECT-Statement", 1}
        },
        routine_id("tool_explain_sql"))

    mcp:register_tool(srv, "query_readonly",
        "Führt eine einzelne lesende PostgreSQL SELECT- oder WITH-Abfrage sicher in einer READ-ONLY-Transaktion mit Timeout und LIMIT aus.",
        {
            {"sql", "string", "PostgreSQL SELECT- oder WITH-Abfrage (kein INSERT/UPDATE/DELETE/DDL, keine Semikolons)", 1},
            {"limit", "number", "Optionale maximale Zeilenzahl (gedeckelt durch Server-Limit)", 0}
        },
        routine_id("tool_query_readonly"))

    mcp:register_prompt(srv, "ask_database",
        "Leitet eine natürlichsprachige Fachfrage strukturiert durch Schema-Inspektion und sichere SQL-Abfrage.",
        {
            {"question", "Fachfrage des Anwenders in natürlicher Sprache", 1}
        },
        routine_id("prompt_ask_database"))

    return srv
end function

-- ==============================================================================
-- 7. Automatisierter Selbsttest (--selftest)
-- ==============================================================================

procedure assert_true(sequence test_name, integer cond)
    if not cond then
        printf(2, "FEHLER im Selbsttest: %s\n", {test_name})
        cleanup_db()
        abort(1)
    end if
end procedure

procedure run_selftest()
    puts(1, "=== Selbsttest: Euphorix PostgreSQL Text-to-SQL MCP Server ===\n")
    assert_true("Embedded Demo-DB starten", start_demo_db("/tmp/euphorix_pg_mcp_selftest", 54341))
    integer srv = create_pg_mcp_server()

    -- 1. MCP initialize
    sequence r_init = mcp:dispatch(srv,
        `{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"selftest","version":"1.0"}}}`)
    assert_true("initialize OK", match("euphorix-postgres-readonly", r_init) > 0)

    -- 2. get_schema liefert Tabellen, FK, Indizes & Kommentare
    sequence r_schema = mcp:dispatch(srv,
        `{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"get_schema","arguments":{}}}`)
    assert_true("Schema enthält kunden", match("kunden", r_schema) > 0)
    assert_true("Schema enthält Foreign Key", match("FOREIGN KEY (kunde_id) REFERENCES kunden(id)", r_schema) > 0)
    assert_true("Schema enthält Index idx_rechnungen_brutto", match("idx_rechnungen_brutto", r_schema) > 0)
    assert_true("Schema enthält Spaltenkommentar", match("Rechnungssumme in EUR inkl. MwSt", r_schema) > 0)
    assert_true("Schema erkennt synonym_regeln automatisch", match("synonym_regeln", r_schema) > 0 and match("SYNONYM-TABELLE NUTZEN", r_schema) > 0)
    assert_true("Schema enthält Freitext-Synonym-Hinweis", match("FREITEXT- & NOTIZFELDER", r_schema) > 0)
    puts(1, "  [OK] get_schema (Tabellen, Spalten, Kommentare, Foreign Keys, Indizes, Synonym-Erkennung)\n")

    -- 3. get_table_sample
    sequence r_sample = mcp:dispatch(srv,
        `{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"get_table_sample","arguments":{"table":"kunden","limit":2}}}`)
    assert_true("get_table_sample liefert Heinz Meier", match("Meier", r_sample) > 0)
    puts(1, "  [OK] get_table_sample\n")

    -- 4. explain_sql
    sequence r_exp = mcp:dispatch(srv,
        `{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"explain_sql","arguments":{"sql":"SELECT r.rechnungsnummer, r.betrag_brutto FROM rechnungen r JOIN kunden k ON k.id = r.kunde_id WHERE k.vorname ILIKE 'Heinz' AND k.nachname ILIKE 'Meier' AND r.betrag_brutto > 1000"}}}`)
    assert_true("explain_sql liefert Plan", match("EXPLAIN-PLAN", r_exp) > 0)
    puts(1, "  [OK] explain_sql\n")

    -- 5. query_readonly: Rechnungen von Heinz Meier > 1000 EUR (erwartet genau 2: RE-2026-001 & RE-2026-003)
    sequence r_qry = mcp:dispatch(srv,
        `{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"query_readonly","arguments":{"sql":"SELECT r.rechnungsnummer, r.rechnungsdatum, r.betrag_brutto, r.status, k.vorname, k.nachname FROM rechnungen r JOIN kunden k ON k.id = r.kunde_id WHERE k.vorname ILIKE 'Heinz' AND k.nachname ILIKE 'Meier' AND r.betrag_brutto > 1000 ORDER BY r.rechnungsdatum;"}}}`)
    assert_true("Query findet RE-2026-001 (1785 EUR)", match("RE-2026-001", r_qry) > 0)
    assert_true("Query findet RE-2026-003 (3391.50 EUR)", match("RE-2026-003", r_qry) > 0)
    assert_true("Query schließt RE-2026-002 (499.80 EUR) aus", match("RE-2026-002", r_qry) = 0)
    assert_true("Query schließt Heinz Müller aus", match("RE-2026-005", r_qry) = 0)
    puts(1, "  [OK] query_readonly (Heinz Meier > 1000 EUR -> genau 2 Rechnungen)\n")

    -- 5b. Synonyme über ts_rewrite auf notizen: Suche nach 'Heirat' findet auch 'Eheschliessung'
    sequence r_syn = mcp:dispatch(srv,
        `{"jsonrpc":"2.0","id":6,"method":"tools/call","params":{"name":"query_readonly","arguments":{"sql":"WITH q AS (SELECT ts_rewrite(websearch_to_tsquery('german', 'Heirat'), 'SELECT target, substitute FROM public.synonym_regeln') AS query) SELECT n.id, n.notiz FROM notizen n, q WHERE to_tsvector('german', n.notiz) @@ q.query ORDER BY n.id"}}}`)
    assert_true("Synonym-Suche findet 'Heirat'", match("Heirat", r_syn) > 0)
    assert_true("Synonym-Suche findet auch 'Eheschliessung'", match("Eheschliessung", r_syn) > 0)
    assert_true("Synonym-Suche schließt Frühjahrsmesse aus", match("Frühjahrsmesse", r_syn) = 0)
    puts(1, "  [OK] query_readonly mit ts_rewrite ('Heirat' findet auch 'Eheschliessung')\n")

    -- 6. Sicherheitstests: schädliche Statements müssen blockiert werden
    sequence bad_queries = {
        "DELETE FROM rechnungen",
        "DROP TABLE kunden",
        "UPDATE rechnungen SET betrag_brutto = 0",
        "INSERT INTO kunden (kundennummer, vorname, nachname) VALUES ('X', 'A', 'B')",
        "SELECT * FROM kunden; DROP TABLE rechnungen",
        "SELECT * INTO temp_leak FROM kunden",
        "SELECT pg_sleep(10)",
        "WITH d AS (DELETE FROM rechnungen RETURNING *) SELECT * FROM d"
    }
    for i = 1 to length(bad_queries) do
        sequence req_doc = {
            json:JSON_OBJECT, {
                {"jsonrpc", {json:JSON_STRING, "2.0"}},
                {"id", 100 + i},
                {"method", {json:JSON_STRING, "tools/call"}},
                {"params", {
                    json:JSON_OBJECT, {
                        {"name", {json:JSON_STRING, "query_readonly"}},
                        {"arguments", {
                            json:JSON_OBJECT, {
                                {"sql", {json:JSON_STRING, bad_queries[i]}}
                            }
                        }}
                    }
                }}
            }
        }
        sequence resp = mcp:dispatch(srv, json:stringify(req_doc))
        assert_true("Blockiert: " & bad_queries[i], match(`"isError":true`, resp) > 0)
    end for
    puts(1, sprintf("  [OK] Alle %d Sicherheits-Checks (DML/DDL/CTE-DELETE/Multi-Statement/pg_sleep) blockiert\n",
                    {length(bad_queries)}))

    -- 7. Verify Fehlerhafte SQL-Abfrage bricht Verbindung nicht ab (sauberer Rollback)
    sequence r_syntax = mcp:dispatch(srv,
        `{"jsonrpc":"2.0","id":200,"method":"tools/call","params":{"name":"query_readonly","arguments":{"sql":"SELECT nicht_vorhandene_spalte FROM rechnungen"}}}`)
    assert_true("Syntax-/Spaltenfehler sauber gemeldet", match(`"isError":true`, r_syntax) > 0)
    sequence r_after = mcp:dispatch(srv,
        `{"jsonrpc":"2.0","id":201,"method":"tools/call","params":{"name":"query_readonly","arguments":{"sql":"SELECT COUNT(*) AS n FROM rechnungen"}}}`)
    assert_true("Folgeabfrage nach Fehler klappt sauber", match(`"isError":false`, r_after) > 0 and match("5", r_after) > 0)
    puts(1, "  [OK] Fehlerbehandlung & Transaktions-Recovery (Self-Correction-fähig)\n")

    cleanup_db()
    puts(1, "=== ALLE SELBSTTESTS ERFOLGREICH BESTANDEN ===\n")
end procedure

-- ==============================================================================
-- 8. Hauptprogramm (CLI-Parsing, Hilfe & Start)
-- ==============================================================================

procedure print_usage(integer fh)
    puts(fh, "Euphorix PostgreSQL Text-to-SQL MCP-Server (Read-Only, Stdio JSON-RPC)\n\n")
    puts(fh, "Verwendung:\n")
    puts(fh, "  ./euphorix tools/pg_mcp_server.ex --demo               (Sofort-Demo mit Embedded PostgreSQL 19)\n")
    puts(fh, "  ./euphorix tools/pg_mcp_server.ex --selftest           (End-to-End- & Sicherheitstest)\n")
    puts(fh, "  PG_CONN=\"postgresql://user:pass@host:5432/db\" \\\n")
    puts(fh, "    ./euphorix tools/pg_mcp_server.ex [Optionen]         (Produktivbetrieb gegen eigene DB)\n\n")
    puts(fh, "Optionen (CLI oder Umgebungsvariablen):\n")
    puts(fh, "  --conn <uri>         PostgreSQL Connection-URI / Conninfo (Env: PG_CONN)\n")
    puts(fh, "  --schema <name>      Datenbank-Schema, Standard: public   (Env: PG_SCHEMA)\n")
    puts(fh, "  --tables <a,b,c>     Optionale Tabellen-/View-Whitelist   (Env: PG_TABLES)\n")
    puts(fh, "  --max-rows <n>       Max. Ergebniszeilen, Standard: 200   (Env: PG_MAX_ROWS)\n")
    puts(fh, "  --timeout-ms <ms>    Statement-Timeout, Standard: 5000    (Env: PG_TIMEOUT_MS)\n")
    puts(fh, "  --demo               Startet eingebettete ERP-Demo-DB und lauscht per Stdio\n")
    puts(fh, "  --selftest           Führt automatisierte MCP- & Sicherheits-Tests aus\n")
    puts(fh, "  --usage, help        Zeigt diese Hilfe an\n\n")
    puts(fh, "Lauffähige Schritt-für-Schritt-Beispielanwendung:\n")
    puts(fh, "  ./euphorix examples/19_pg_mcp_client_demo.ex\n")
end procedure

sequence cli_args   = command_line()
sequence conn_str   = env_str("PG_CONN", "")
g_schema            = env_str("PG_SCHEMA", "public")
g_table_allow       = split_csv_lower(env_str("PG_TABLES", ""))
g_max_rows          = parse_int_clamped(env_str("PG_MAX_ROWS", "200"), 200, 1, 2000)
g_timeout_ms        = parse_int_clamped(env_str("PG_TIMEOUT_MS", "5000"), 5000, 500, 30000)

integer mode_demo     = 0
integer mode_selftest = 0
integer mode_help     = 0

integer ai = 3
while ai <= length(cli_args) do
    sequence a = cli_args[ai]
    if equal(a, "--demo") then
        mode_demo = 1
    elsif equal(a, "--selftest") then
        mode_selftest = 1
    elsif equal(a, "--usage") or equal(a, "help") or equal(a, "--help") or equal(a, "-h") then
        mode_help = 1
    elsif equal(a, "--conn") and ai < length(cli_args) then
        ai += 1
        conn_str = cli_args[ai]
    elsif equal(a, "--schema") and ai < length(cli_args) then
        ai += 1
        g_schema = cli_args[ai]
    elsif equal(a, "--tables") and ai < length(cli_args) then
        ai += 1
        g_table_allow = split_csv_lower(cli_args[ai])
    elsif equal(a, "--max-rows") and ai < length(cli_args) then
        ai += 1
        g_max_rows = parse_int_clamped(cli_args[ai], 200, 1, 2000)
    elsif equal(a, "--timeout-ms") and ai < length(cli_args) then
        ai += 1
        g_timeout_ms = parse_int_clamped(cli_args[ai], 5000, 500, 30000)
    end if
    ai += 1
end while

if mode_help then
    print_usage(1)
    abort(0)
end if

if mode_selftest then
    run_selftest()
    abort(0)
end if

if mode_demo then
    if not start_demo_db("/tmp/euphorix_pg_mcp_demo", 54342) then
        abort(1)
    end if
else
    if length(conn_str) = 0 then
        puts(2, "FEHLER: Keine PostgreSQL-Verbindung angegeben.\n\n")
        print_usage(2)
        abort(1)
    end if
    g_db = pgsql:open(conn_str)
    if g_db <= 0 then
        puts(2, "FEHLER bei PostgreSQL-Verbindung: " & pgsql:errmsg() & "\n")
        abort(1)
    end if
end if

integer mcp_srv = create_pg_mcp_server()
mcp:run_stdio(mcp_srv)
cleanup_db()
