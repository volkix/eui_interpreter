--****
-- == Datenbank-Schema-Migrationen für SQLite & PostgreSQL (std/migrate.e)
--
-- Versionierte, wiederholbare Schema-Updates aus einem Verzeichnis (`001_init.sql`,
-- `002_add_index.sql`, ...) oder einer In-Memory-Liste:
-- * Protokolliert angewendete Versionen inkl. Prüfsumme in `_schema_migrations`
-- * Führt jede Migration atomar in einer Transaktion aus (Rollback bei Fehler)
-- * Unterstützt sowohl `std/sqlite.e` (`"sqlite"`) als auch `std/pgsql.e` (`"pgsql"`)
--

namespace migrate

include std/io.e as io
include std/filesys.e as fs
include std/sort.e as sort
include std/text.e as text
include std/search.e as search
include std/hash.e as hash
include std/datetime.e as dt
include std/sqlite.e as sq
include std/pgsql.e as pg

public constant
    RES_OK      = 1,
    RES_APPLIED = 2,
    RES_ERROR   = 3

sequence last_error = ""

public function get_last_error()
    return last_error
end function

function db_exec(sequence db_type, integer conn, sequence sql, sequence params = {})
    if equal(db_type, "pgsql") or equal(db_type, "postgres") then
        return pg:exec(conn, sql, params)
    else
        return sq:exec(conn, sql, params)
    end if
end function

function db_query(sequence db_type, integer conn, sequence sql, sequence params = {})
    if equal(db_type, "pgsql") or equal(db_type, "postgres") then
        return pg:query(conn, sql, params)
    else
        return sq:query(conn, sql, params)
    end if
end function

function db_errmsg(sequence db_type, integer conn)
    if equal(db_type, "pgsql") or equal(db_type, "postgres") then
        return pg:errmsg(conn)
    else
        return sq:errmsg(conn)
    end if
end function

function db_begin(sequence db_type, integer conn)
    if equal(db_type, "pgsql") or equal(db_type, "postgres") then
        return pg:begin(conn)
    else
        return sq:begin(conn)
    end if
end function

function db_commit(sequence db_type, integer conn)
    if equal(db_type, "pgsql") or equal(db_type, "postgres") then
        return pg:commit(conn)
    else
        return sq:commit(conn)
    end if
end function

function db_rollback(sequence db_type, integer conn)
    if equal(db_type, "pgsql") or equal(db_type, "postgres") then
        return pg:rollback(conn)
    else
        return sq:rollback(conn)
    end if
end function

--**
-- Legt die interne Tracking-Tabelle `_schema_migrations` an, falls noch nicht vorhanden.
public function ensure_table(sequence db_type, integer conn)
    sequence ddl = "CREATE TABLE IF NOT EXISTS _schema_migrations (" &
                   "version TEXT PRIMARY KEY, " &
                   "name TEXT NOT NULL, " &
                   "checksum TEXT NOT NULL, " &
                   "applied_at TEXT NOT NULL)"
    integer r = db_exec(db_type, conn, ddl)
    if r <= 0 then
        last_error = "Konnte _schema_migrations nicht anlegen: " & db_errmsg(db_type, conn)
        return 0
    end if
    return 1
end function

-- Zerlegt ein SQL-Skript sauber in einzelne Statements (beachtet String-Literale und `--`-Kommentare)
function split_sql_statements(sequence sql)
    sequence stmts = {}
    sequence cur = ""
    integer in_sq = 0
    integer in_dq = 0
    integer i = 1
    integer n = length(sql)
    while i <= n do
        integer c = sql[i]
        if not in_sq and not in_dq and c = '-' and i < n and sql[i+1] = '-' then
            -- Zeilenkommentar überspringen
            while i <= n and sql[i] != '\n' do i += 1 end while
            continue
        elsif c = '\'' and not in_dq then
            in_sq = not in_sq
            cur = append(cur, c)
        elsif c = '"' and not in_sq then
            in_dq = not in_dq
            cur = append(cur, c)
        elsif c = ';' and not in_sq and not in_dq then
            sequence trimmed = text:trim(cur)
            if length(trimmed) > 0 then
                stmts = append(stmts, trimmed)
            end if
            cur = ""
        else
            cur = append(cur, c)
        end if
        i += 1
    end while
    sequence tail = text:trim(cur)
    if length(tail) > 0 then
        stmts = append(stmts, tail)
    end if
    return stmts
end function

--**
-- Gibt die Liste aller bereits angewendeten Migrationen als `{{version, name, checksum, applied_at}, ...}` zurück.
public function status(sequence db_type, integer conn)
    if not ensure_table(db_type, conn) then
        return {}
    end if
    return db_query(db_type, conn, "SELECT version, name, checksum, applied_at FROM _schema_migrations ORDER BY version ASC")
end function

function is_applied(sequence applied_rows, sequence version)
    for i = 1 to length(applied_rows) do
        if length(applied_rows[i]) >= 1 and equal(applied_rows[i][1], version) then
            return i
        end if
    end for
    return 0
end function

function now_iso()
    dt:datetime d = dt:now()
    return sprintf("%04d-%02d-%02dT%02d:%02d:%02d",
                   {d[dt:YEAR], d[dt:MONTH], d[dt:DAY], d[dt:HOUR], d[dt:MINUTE], d[dt:SECOND]})
end function

--**
-- Wendet eine Liste von Migrationen `{{version, name, sql}, ...}` in Reihenfolge an.
-- Rückgabe: `{ok (1|0), applied_count, error_message}`.
public function apply_list(sequence db_type, integer conn, sequence migrations)
    last_error = ""
    if not ensure_table(db_type, conn) then
        return {0, 0, last_error}
    end if

    sequence applied = status(db_type, conn)
    integer applied_count = 0

    for i = 1 to length(migrations) do
        sequence m = migrations[i]
        sequence ver  = m[1]
        sequence name = m[2]
        sequence sql  = m[3]
        sequence csum = sprintf("%08x", {hash:hash(sql, hash:ADLER32)})

        integer idx = is_applied(applied, ver)
        if idx > 0 then
            continue
        end if

        integer b = db_begin(db_type, conn)
        sequence stmts = split_sql_statements(sql)
        integer failed = 0
        for s = 1 to length(stmts) do
            integer rc = db_exec(db_type, conn, stmts[s])
            if rc <= 0 then
                last_error = sprintf("Migration %s (%s) fehlgeschlagen bei Statement %d: %s",
                                     {ver, name, s, db_errmsg(db_type, conn)})
                failed = 1
                exit
            end if
        end for

        if failed then
            integer rb = db_rollback(db_type, conn)
            return {0, applied_count, last_error}
        end if

        sequence ins_sql
        if equal(db_type, "pgsql") or equal(db_type, "postgres") then
            ins_sql = "INSERT INTO _schema_migrations (version, name, checksum, applied_at) VALUES ($1, $2, $3, $4)"
        else
            ins_sql = "INSERT INTO _schema_migrations (version, name, checksum, applied_at) VALUES (?, ?, ?, ?)"
        end if
        integer ir = db_exec(db_type, conn, ins_sql, {ver, name, csum, now_iso()})
        if ir <= 0 then
            last_error = "Konnte Migration nicht protokollieren: " & db_errmsg(db_type, conn)
            integer rb2 = db_rollback(db_type, conn)
            return {0, applied_count, last_error}
        end if

        integer cm = db_commit(db_type, conn)
        if cm <= 0 then
            last_error = "Commit fehlgeschlagen: " & db_errmsg(db_type, conn)
            return {0, applied_count, last_error}
        end if
        applied_count += 1
    end for

    return {1, applied_count, ""}
end function

-- Liest alle `*.sql`-Dateien aus `migrations_dir` sortiert als `{{version, name, sql}, ...}`
function load_dir_migrations(sequence migrations_dir)
    if not fs:file_exists(migrations_dir) then
        return {}
    end if
    object entries = fs:dir(migrations_dir)
    if atom(entries) then
        return {}
    end if

    sequence sql_files = {}
    for i = 1 to length(entries) do
        sequence fname = entries[i][fs:D_NAME]
        if length(fname) > 4 and search:ends(".sql", text:lower(fname)) then
            sql_files = append(sql_files, fname)
        end if
    end for
    sql_files = sort:sort(sql_files)

    sequence migs = {}
    for i = 1 to length(sql_files) do
        sequence fname = sql_files[i]
        sequence full_path = migrations_dir & "/" & fname
        object content = io:read_file(full_path)
        if sequence(content) then
            sequence stem = fname[1..$-4]
            integer us = find('_', stem)
            sequence ver  = stem
            sequence name = stem
            if us > 1 then
                ver  = stem[1..us-1]
                name = stem[us+1..$]
            end if
            migs = append(migs, {ver, name, content})
        end if
    end for
    return migs
end function

--**
-- Wendet alle ausstehenden `.sql`-Migrationen aus `migrations_dir` in alphabetischer Reihenfolge an.
-- Dateinamenskonvention: `001_initial.sql`, `002_add_orders.sql`, ...
-- Rückgabe: `{ok (1|0), applied_count, error_message}`.
public function up(sequence db_type, integer conn, sequence migrations_dir)
    sequence migs = load_dir_migrations(migrations_dir)
    return apply_list(db_type, conn, migs)
end function

--**
-- Gibt die Liste der noch ausstehenden Migrationen `{ {version, name}, ... }` aus `migrations_dir` zurück.
public function pending(sequence db_type, integer conn, sequence migrations_dir)
    sequence applied = status(db_type, conn)
    sequence migs    = load_dir_migrations(migrations_dir)
    sequence out     = {}
    for i = 1 to length(migs) do
        if is_applied(applied, migs[i][1]) = 0 then
            out = append(out, {migs[i][1], migs[i][2]})
        end if
    end for
    return out
end function
