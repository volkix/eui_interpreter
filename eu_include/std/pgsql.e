--****
-- == PostgreSQL Client Engine (std/pgsql.e)
--
-- Powered by the Java PostgreSQL engine & JDBC driver, providing a uniform API
-- with `std/sqlite.e`:
-- * Supports both PostgreSQL `$1, $2` and SQLite-style `?` placeholders in `params`.
-- * Supports URI (`postgresql://user:pass@host:5432/db`) and key-value connection strings.
-- * Automatically maps PostgreSQL OIDs (`BOOL`, `INT2/4/8`, `FLOAT4/8/NUMERIC`, `TEXT/JSONB`, `NULL`)
--   to Euphoria types and JSON-compatible associative objects (`query_assoc`).
--

namespace pgsql

include std/json.e

constant
    M_PGSQL_OPEN         = 250,
    M_PGSQL_CLOSE        = 251,
    M_PGSQL_EXEC         = 252,
    M_PGSQL_QUERY        = 253,
    M_PGSQL_INFO         = 254,
    M_PGSQL_ESCAPE       = 255,
    M_PGSQL_POOL_OPEN      = 401,
    M_PGSQL_POOL_ACQUIRE   = 402,
    M_PGSQL_POOL_RELEASE   = 403,
    M_PGSQL_POOL_CLOSE     = 404,
    M_PGSQL_EMBEDDED_START = 405,
    M_PGSQL_EMBEDDED_STOP  = 406,
    M_PGSQL_EMBEDDED_INFO  = 407,
    M_PGSQL_NOTICES        = 408

public constant
    SQL_NULL     = {json:JSON_NULL, 0},
    OK           = 1,
    COL_NAMES    = 2,
    ROWS         = 3,
    EMB_OK       = 1,
    EMB_SRV_ID   = 2,
    EMB_PORT     = 3,
    EMB_CONNINFO = 4,
    EMB_DATA_DIR = 5

--**
-- Return `1` if PostgreSQL support is available in the runtime, `0` otherwise.
public function is_available()
    return machine_func(M_PGSQL_INFO, {0, 4})
end function

--**
-- Return `1` if `val` represents an SQL `NULL` value.
public function is_null(object val)
    if sequence(val) and length(val) = 2 then
        return equal(val[1], json:JSON_NULL)
    end if
    return 0
end function

--**
-- Connect to a PostgreSQL server using a connection string or URI
-- (e.g. `"host=127.0.0.1 port=5432 dbname=mydb user=postgres password=secret"` or
-- `"postgresql://user:pass@127.0.0.1:5432/mydb"`).
-- Returns `db_id (> 0)` on success, or `0` on failure (check `pgsql:errmsg()`).
public function open(sequence conninfo = "")
    return machine_func(M_PGSQL_OPEN, conninfo)
end function

--**
-- Alias for `pgsql:open(conninfo)`.
public function connect(sequence conninfo = "")
    return machine_func(M_PGSQL_OPEN, conninfo)
end function

--**
-- Close an open PostgreSQL connection.
public function close(integer db_id)
    return machine_func(M_PGSQL_CLOSE, db_id)
end function

--**
-- Execute DDL/DML SQL statement(s) (`CREATE TABLE`, `INSERT`, `UPDATE`, `DELETE`)
-- with optional `$1, $2` or `?` parameter bindings. Returns `1` on success, `0` on error.
public function exec(integer db_id, sequence sql, sequence params = {})
    return machine_func(M_PGSQL_EXEC, {db_id, sql, params})
end function

--**
-- Execute a `SELECT` (or `INSERT ... RETURNING`) query and return `{ok, column_names, rows}`.
public function query_raw(integer db_id, sequence sql, sequence params = {})
    return machine_func(M_PGSQL_QUERY, {db_id, sql, params})
end function

--**
-- Execute a `SELECT` (or `RETURNING`) query and return the list of rows `{ {col1, col2, ...}, ... }`.
public function query(integer db_id, sequence sql, sequence params = {})
    sequence res = machine_func(M_PGSQL_QUERY, {db_id, sql, params})
    if res[OK] = 1 then
        return res[ROWS]
    end if
    return {}
end function

--**
-- Execute a `SELECT` query and return the first row, or `default_val` if empty.
public function query_one(integer db_id, sequence sql, sequence params = {}, object default_val = {})
    sequence rows = query(db_id, sql, params)
    if length(rows) > 0 then
        return rows[1]
    end if
    return default_val
end function

--**
-- Execute a `SELECT` query and return the single scalar value of the first column of the first row
-- (e.g. `SELECT COUNT(*) FROM users` or `INSERT ... RETURNING id`), or `default_val` if no row is returned.
public function query_value(integer db_id, sequence sql, sequence params = {}, object default_val = 0)
    sequence rows = query(db_id, sql, params)
    if length(rows) > 0 and length(rows[1]) > 0 then
        return rows[1][1]
    end if
    return default_val
end function

--**
-- Execute a `SELECT` query and return a list of JSON-compatible associative objects
-- (`json:JSON_OBJECT`), allowing access via `json:get(row, "col_name")` or direct
-- serialization via `json:stringify(json:array(rows))`.
public function query_assoc(integer db_id, sequence sql, sequence params = {})
    sequence res = machine_func(M_PGSQL_QUERY, {db_id, sql, params})
    if res[OK] = 0 then
        return {}
    end if
    sequence cols = res[COL_NAMES]
    sequence rows = res[ROWS]
    sequence out  = {}
    for r = 1 to length(rows) do
        sequence row = rows[r]
        sequence pairs = {}
        for c = 1 to length(cols) do
            object cell = row[c]
            if sequence(cell) and not is_null(cell) then
                cell = {json:JSON_STRING, cell}
            end if
            pairs = append(pairs, {cols[c], cell})
        end for
        out = append(out, {json:JSON_OBJECT, pairs})
    end for
    return out
end function

--**
-- Return the number of rows affected (`INSERT`, `UPDATE`, `DELETE`) by the most recent statement.
public function changes(integer db_id)
    return machine_func(M_PGSQL_INFO, {db_id, 1})
end function

--**
-- Return the PostgreSQL server version integer (e.g. `160004` for PostgreSQL 16.4).
public function server_version(integer db_id)
    return machine_func(M_PGSQL_INFO, {db_id, 2})
end function

--**
-- Return the last PostgreSQL error message string.
public function errmsg(integer db_id = 0)
    return machine_func(M_PGSQL_INFO, {db_id, 3})
end function

--**
-- Safely escape a string literal (`'...'`) using `PQescapeLiteral`.
public function escape_literal(integer db_id, sequence val)
    return machine_func(M_PGSQL_ESCAPE, {db_id, val, 0})
end function

--**
-- Safely escape an SQL identifier (`"..."`, e.g. table or column name) using `PQescapeIdentifier`.
public function escape_identifier(integer db_id, sequence ident)
    return machine_func(M_PGSQL_ESCAPE, {db_id, ident, 1})
end function

--**
-- Transaction helpers: `begin(db)`, `commit(db)`, `rollback(db)`.
public function begin(integer db_id)
    return exec(db_id, "BEGIN;")
end function

public function commit(integer db_id)
    return exec(db_id, "COMMIT;")
end function

public function rollback(integer db_id)
    return exec(db_id, "ROLLBACK;")
end function

-- =============================================================================
-- Connection Pooling (Loom-optimiert für nebenläufige Web- & API-Server)
-- =============================================================================

--**
-- Erzeugt einen PostgreSQL Connection-Pool für `conn_str` mit maximal `max_size` Verbindungen.
public function pool_open(sequence conn_str, integer max_size = 10)
    return machine_func(M_PGSQL_POOL_OPEN, {conn_str, max_size})
end function

--**
-- Entnimmt eine geprüfte Verbindung aus dem Pool (oder öffnet eine neue bis `max_size`).
public function pool_acquire(integer pool_id, integer timeout_ms = 5000)
    return machine_func(M_PGSQL_POOL_ACQUIRE, {pool_id, timeout_ms})
end function

--**
-- Gibt eine Verbindung nach Gebrauch sauber an den Pool zurück.
public function pool_release(integer pool_id, integer db_id)
    return machine_func(M_PGSQL_POOL_RELEASE, {pool_id, db_id})
end function

--**
-- Schließt den Pool und alle darin geparkten Verbindungen.
public function pool_close(integer pool_id)
    return machine_func(M_PGSQL_POOL_CLOSE, pool_id)
end function

-- =============================================================================
-- Embedded PostgreSQL (permanentes Data-Directory, Linux / Windows / macOS)
-- =============================================================================

--**
-- Prüft, ob ein portables PostgreSQL-Bundle (`pg_ctl`, `initdb`, `postgres`)
-- unter `vendor/pgsql/bin`, `vendor/pgsql/<os-arch>/bin` oder `bin_dir` verfügbar ist.
public function embedded_available(sequence bin_dir = "")
    if length(bin_dir) > 0 then
        return machine_func(M_PGSQL_EMBEDDED_INFO, bin_dir)
    end if
    return machine_func(M_PGSQL_EMBEDDED_INFO, 0)
end function

--**
-- Startet einen Embedded-PostgreSQL-Server mit permanentem `data_dir`.
-- Beim allerersten Start wird `initdb` ausgeführt; bei jedem Folgestart bleiben
-- alle Tabellen, Daten und PL/pgSQL-Funktionen dauerhaft erhalten.
-- Bei `port = 0` wird automatisch ein freier lokaler Port gewählt.
-- Rückgabe: `{ok, srv_id, port, conninfo, data_dir}` (bei Fehler: `ok = 0`, `conninfo = Fehlermeldung`).
public function embedded_start(sequence data_dir, integer port = 54329, sequence db_name = "postgres", sequence user = "postgres", sequence bin_dir = "")
    return machine_func(M_PGSQL_EMBEDDED_START, {data_dir, port, db_name, user, bin_dir})
end function

--**
-- Stoppt einen laufenden Embedded-PostgreSQL-Server sauber via `pg_ctl -m fast -w stop`.
-- Akzeptiert entweder `srv_id` (integer) oder den Pfad `data_dir` (sequence).
public function embedded_stop(object srv_id_or_dir)
    return machine_func(M_PGSQL_EMBEDDED_STOP, srv_id_or_dir)
end function

--**
-- Liefert Statusinformationen `{running, port, conninfo, data_dir, bin_dir}` für `srv_id`.
public function embedded_info(integer srv_id)
    return machine_func(M_PGSQL_EMBEDDED_INFO, srv_id)
end function

--**
-- Komfort-Funktion: Startet Embedded PostgreSQL im permanenten `data_dir` (falls noch
-- nicht gestartet), öffnet direkt eine Verbindung und gibt `{db_id, srv_id, conninfo}` zurück.
-- Bei Fehler ist `db_id = 0` (Fehlermeldung über `pgsql:errmsg()`).
public function open_embedded(sequence data_dir, integer port = 54329, sequence db_name = "postgres", sequence user = "postgres", sequence bin_dir = "")
    sequence srv = embedded_start(data_dir, port, db_name, user, bin_dir)
    if srv[EMB_OK] = 0 then
        return {0, 0, srv[EMB_CONNINFO]}
    end if
    integer db_id = open(srv[EMB_CONNINFO])
    if db_id = 0 then
        return {0, srv[EMB_SRV_ID], errmsg()}
    end if
    return {db_id, srv[EMB_SRV_ID], srv[EMB_CONNINFO]}
end function

--**
-- Schließt die DB-Verbindung und stoppt optional (`srv_id > 0`) den Embedded-PostgreSQL-Server sauber.
public function close_embedded(integer db_id, integer srv_id = 0)
    integer ok = 1
    if db_id > 0 then
        ok = close(db_id)
    end if
    if srv_id > 0 then
        ok = embedded_stop(srv_id) and ok
    end if
    return ok
end function

-- =============================================================================
-- PL/pgSQL Komfort-Helfer (`RAISE NOTICE`, `CALL`, Skalar- & Tabellen-Funktionen)
-- =============================================================================

--**
-- Liefert alle `RAISE NOTICE`-Meldungen des letzten SQL-/PL/pgSQL-Aufrufs als Liste von Strings.
public function notices(integer db_id)
    return machine_func(M_PGSQL_NOTICES, db_id)
end function

function build_placeholders(integer n)
    if n <= 0 then return "" end if
    sequence s = ""
    for i = 1 to n do
        if i > 1 then s &= "," end if
        s &= sprintf("$%d", {i})
    end for
    return s
end function

--**
-- Ruft eine PostgreSQL-`PROCEDURE` (`CALL proc_name($1, ...)`) auf.
-- Besitzt die Prozedur `OUT`/`INOUT`-Parameter, wird das Ergebnis als JSON-Objekt (`query_assoc`-Zeile)
-- zurückgegeben; ansonsten `1` bei Erfolg bzw. `0` bei Fehler.
public function call_proc(integer db_id, sequence proc_name, sequence params = {})
    sequence sql = "CALL " & proc_name & "(" & build_placeholders(length(params)) & ");"
    sequence res = query_raw(db_id, sql, params)
    if res[OK] = 0 then
        return 0
    end if
    if length(res[ROWS]) > 0 and length(res[COL_NAMES]) > 0 then
        sequence cols = res[COL_NAMES]
        sequence row  = res[ROWS][1]
        sequence pairs = {}
        for c = 1 to length(cols) do
            object cell = row[c]
            if sequence(cell) and not is_null(cell) then
                cell = {json:JSON_STRING, cell}
            end if
            pairs = append(pairs, {cols[c], cell})
        end for
        return {json:JSON_OBJECT, pairs}
    end if
    return 1
end function

--**
-- Ruft eine Skalar-PL/pgSQL-`FUNCTION` (`SELECT func_name($1, ...)`) auf und gibt den Einzelwert zurück.
public function call_func(integer db_id, sequence func_name, sequence params = {}, object default_val = 0)
    sequence sql = "SELECT " & func_name & "(" & build_placeholders(length(params)) & ");"
    return query_value(db_id, sql, params, default_val)
end function

--**
-- Ruft eine Tabellen-PL/pgSQL-`FUNCTION` (`SELECT * FROM func_name($1, ...)`) auf
-- und gibt das Ergebnis als Liste von JSON-Objekten (`query_assoc`) zurück.
public function call_table(integer db_id, sequence func_name, sequence params = {})
    sequence sql = "SELECT * FROM " & func_name & "(" & build_placeholders(length(params)) & ");"
    return query_assoc(db_id, sql, params)
end function
