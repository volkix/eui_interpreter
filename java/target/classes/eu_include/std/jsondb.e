--****
-- == Embedded JSON Document Database with SQLite Backend, Indexing & Schema Filtering (std/jsondb.e)
--
-- Provides a high-performance, ACID-compliant, thread-safe embedded JSON document store
-- built on top of SQLite 3 (`std/sqlite.e` with WAL mode and native `json_extract()` B-Tree
-- expression indexes), JSON parser (`std/json.e`), and JSON-Schema Draft 2020-12 validator
-- (`std/json_schema.e`).
--
-- Features:
-- * **ACID & Crash-Safe**: Powered by SQLite WAL mode; atomic `insert`, `update`, and `delete`.
-- * **Multi-Instance & Thread-Safe**: Open and operate multiple JSON databases concurrently via handles (`":memory:"` or files).
-- * **Collections**: Schema-flexible JSON document collections (backed by SQLite tables).
-- * **Native B-Tree Secondary Indexes**: Arbitrary dot-path indexes (e.g. `"email"`, `"adresse.stadt"`, `"status"`) via SQLite expression indexes on `json_extract()`.
-- * **O(log N) Indexed Lookups & Range Queries**: Fast `find_by` and `find_range` queries.
-- * **JSON-Schema Search (`find_by_schema`)**: Filter and find documents using declarative JSON Schemas.
-- * **Schema Enforcement**: Optional collection-level schema validation on `insert` and `update` (validates BEFORE mutating data).
--
-- Namespace: `jsondb`
--

namespace jsondb

include std/sqlite.e as sqlite
include std/json.e as json
include std/json_schema.e as schema
include std/filesys.e as filesys

public constant JSONDB_HANDLE = -888999

constant META_TABLE = "__jsondb_meta__"

-- Currently active handle: {JSONDB_HANDLE, sqlite_db_id, filepath}
sequence current_jsondb = {}

-- Registry of open DB handles: list of {filepath, handle}
sequence open_dbs = {}

public function is_db(object o)
    if not sequence(o) then return 0 end if
    if length(o) != 3 then return 0 end if
    return equal(o[1], JSONDB_HANDLE)
end function

function active_sql_id(object db = {})
    if is_db(db) then
        current_jsondb = db
        return db[2]
    end if
    if is_db(current_jsondb) then
        return current_jsondb[2]
    end if
    return -1
end function

procedure register_handle(sequence filepath, sequence handle)
    for i = 1 to length(open_dbs) do
        if equal(open_dbs[i][1], filepath) then
            open_dbs[i][2] = handle
            return
        end if
    end for
    open_dbs = append(open_dbs, {filepath, handle})
end procedure

procedure unregister_handle(integer sql_id)
    sequence next_list = {}
    for i = 1 to length(open_dbs) do
        if open_dbs[i][2][2] != sql_id then
            next_list = append(next_list, open_dbs[i])
        end if
    end for
    open_dbs = next_list
end procedure

-- =============================================================================
-- Internal Helpers
-- =============================================================================

function sanitize_ident(sequence name)
    sequence out = ""
    for i = 1 to length(name) do
        integer c = name[i]
        if (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z') or (c >= '0' and c <= '9') or c = '_' then
            out &= c
        else
            out &= '_'
        end if
    end for
    if length(out) = 0 then
        return "default"
    end if
    return out
end function

function col_table_name(sequence col_name)
    return "col_" & sanitize_ident(col_name)
end function

function idx_sql_name(sequence col_name, sequence field_path)
    return "idx_" & sanitize_ident(col_name) & "__" & sanitize_ident(field_path)
end function

function to_json_path(sequence field_path)
    sequence clean = ""
    for i = 1 to length(field_path) do
        integer c = field_path[i]
        if c = '\'' then
            clean &= "''"
        else
            clean &= c
        end if
    end for
    if length(clean) > 0 and clean[1] = '$' then
        return clean
    end if
    return "$." & clean
end function

function is_raw_json(object v)
    if not sequence(v) or length(v) = 0 then return 0 end if
    if length(v) = 2 and integer(v[1]) and v[1] <= json:JSON_NULL and v[1] >= json:JSON_OBJECT then
        return 0
    end if
    for i = 1 to length(v) do
        if not integer(v[i]) or v[i] < 1 or v[i] > 255 then return 0 end if
    end for
    return 1
end function

function to_json_str(object doc)
    if is_raw_json(doc) then
        return doc
    end if
    return json:stringify(doc)
end function

function to_json_ast(object doc)
    if is_raw_json(doc) then
        sequence p = json:parse(doc)
        if p[1] = 1 then
            return p[2]
        end if
        return {}
    end if
    return doc
end function

function parse_indexes_json(sequence idx_json)
    sequence p = json:parse(idx_json)
    if p[1] != 1 then return {} end if
    sequence ast = p[2]
    if length(ast) = 2 and equal(ast[1], json:JSON_ARRAY) then
        sequence items = ast[2]
        sequence out = {}
        for i = 1 to length(items) do
            if sequence(items[i]) and length(items[i]) = 2 and equal(items[i][1], json:JSON_STRING) then
                out = append(out, items[i][2])
            elsif sequence(items[i]) then
                out = append(out, items[i])
            end if
        end for
        return out
    end if
    return {}
end function

function encode_indexes_json(sequence idx_list)
    sequence arr = {}
    for i = 1 to length(idx_list) do
        arr = append(arr, {json:JSON_STRING, idx_list[i]})
    end for
    return json:stringify({json:JSON_ARRAY, arr})
end function

-- Returns {col_name, table_name, schema_str, indexes_list, next_id} or {}
function get_meta(integer sql_id, sequence col_name)
    if sql_id <= 0 then return {} end if
    sequence row = sqlite:query_one(
        sql_id,
        "SELECT col_name, table_name, schema_str, indexes_json, next_id FROM " & META_TABLE & " WHERE col_name = ?;",
        {col_name}
    )
    if length(row) < 5 then
        return {}
    end if
    return {row[1], row[2], row[3], parse_indexes_json(row[4]), row[5]}
end function

function init_pragmas(integer sql_id, sequence filepath)
    sqlite:exec(sql_id, "PRAGMA busy_timeout = 5000;")
    if not equal(filepath, ":memory:") then
        sqlite:exec(sql_id, "PRAGMA journal_mode = WAL;")
        sqlite:exec(sql_id, "PRAGMA synchronous = NORMAL;")
    end if
    return 1
end function

function ensure_meta_table(integer sql_id)
    return sqlite:exec(sql_id,
        "CREATE TABLE IF NOT EXISTS " & META_TABLE & " (" &
        "  col_name TEXT PRIMARY KEY," &
        "  table_name TEXT NOT NULL," &
        "  schema_str TEXT NOT NULL DEFAULT ''," &
        "  indexes_json TEXT NOT NULL DEFAULT '[]'," &
        "  next_id INTEGER NOT NULL DEFAULT 1" &
        ");"
    )
end function

-- =============================================================================
-- 1. Database & Collection Management
-- =============================================================================

--**
-- Create a new SQLite-backed JSON database file (or `":memory:"`).
-- Returns `{1, db_handle}` on success, or `{0, error_message}` on failure.
public function create_db(sequence filepath)
    if not equal(filepath, ":memory:") and filesys:file_exists(filepath) then
        return {0, sprintf("Datenbankdatei '%s' existiert bereits.", {filepath})}
    end if
    integer sql_id = sqlite:open(filepath)
    if sql_id <= 0 then
        return {0, "Fehler beim Erstellen der SQLite-Datenbank: " & sqlite:errmsg()}
    end if
    init_pragmas(sql_id, filepath)
    if ensure_meta_table(sql_id) = 0 then
        sqlite:close(sql_id)
        return {0, "Fehler beim Erstellen der Meta-Tabelle: " & sqlite:errmsg(sql_id)}
    end if
    sequence handle = {JSONDB_HANDLE, sql_id, filepath}
    current_jsondb = handle
    register_handle(filepath, handle)
    return {1, handle}
end function

--**
-- Open an existing SQLite-backed JSON database file.
-- Returns `{1, db_handle}` on success, or `{0, error_message}` on failure.
public function open_db(sequence filepath)
    if not equal(filepath, ":memory:") and not filesys:file_exists(filepath) then
        return {0, sprintf("Datenbankdatei '%s' nicht gefunden.", {filepath})}
    end if
    integer sql_id = sqlite:open(filepath)
    if sql_id <= 0 then
        return {0, "Fehler beim Öffnen der SQLite-Datenbank: " & sqlite:errmsg()}
    end if
    init_pragmas(sql_id, filepath)
    sequence chk = sqlite:query_one(
        sql_id,
        "SELECT name FROM sqlite_master WHERE type='table' AND name=?;",
        {META_TABLE}
    )
    if length(chk) = 0 then
        sqlite:close(sql_id)
        return {0, "Ungültige JSON-Datenbank: Meta-Tabelle fehlt."}
    end if
    sequence handle = {JSONDB_HANDLE, sql_id, filepath}
    current_jsondb = handle
    register_handle(filepath, handle)
    return {1, handle}
end function

--**
-- Switch the active database to the given handle or file path.
public function select_db(object db_or_path)
    if is_db(db_or_path) then
        current_jsondb = db_or_path
        return {1, current_jsondb}
    elsif sequence(db_or_path) then
        for i = 1 to length(open_dbs) do
            if equal(open_dbs[i][1], db_or_path) then
                current_jsondb = open_dbs[i][2]
                return {1, current_jsondb}
            end if
        end for
    end if
    return {0, "Konnte Datenbank nicht auswählen."}
end function

--**
-- Close a specific JSON database by handle, or close the currently active database.
public procedure close_db(object db = {})
    integer sql_id = active_sql_id(db)
    if sql_id > 0 then
        sqlite:close(sql_id)
        unregister_handle(sql_id)
        if is_db(current_jsondb) and current_jsondb[2] = sql_id then
            current_jsondb = {}
        end if
    end if
end procedure

--**
-- Transaction helpers for multi-document ACID operations.
public function begin(object db = {})
    integer sql_id = active_sql_id(db)
    if sql_id <= 0 then return 0 end if
    return sqlite:begin(sql_id)
end function

public function commit(object db = {})
    integer sql_id = active_sql_id(db)
    if sql_id <= 0 then return 0 end if
    return sqlite:commit(sql_id)
end function

public function rollback(object db = {})
    integer sql_id = active_sql_id(db)
    if sql_id <= 0 then return 0 end if
    return sqlite:rollback(sql_id)
end function

--**
-- Create a new document collection with optional JSON-Schema enforcement.
-- Supports both `create_collection(db, "name", schema)` and `create_collection("name", schema)`.
public function create_collection(object db_or_col, object col_or_schema = {}, object schema_or_str = {})
    integer sql_id = -1
    sequence col_name = ""
    object schema_def = {}
    if is_db(db_or_col) then
        sql_id = active_sql_id(db_or_col)
        col_name = col_or_schema
        schema_def = schema_or_str
    else
        sql_id = active_sql_id()
        col_name = db_or_col
        schema_def = col_or_schema
    end if

    if sql_id <= 0 then
        return {0, "Keine aktive JSON-Datenbank geöffnet."}
    end if
    if length(get_meta(sql_id, col_name)) > 0 then
        return {0, sprintf("Collection '%s' existiert bereits.", {col_name})}
    end if

    sequence tbl = col_table_name(col_name)
    integer ok = sqlite:exec(
        sql_id,
        "CREATE TABLE IF NOT EXISTS \"" & tbl & "\" (id PRIMARY KEY NOT NULL, doc TEXT NOT NULL);"
    )
    if ok = 0 then
        return {0, sprintf("Fehler beim Erstellen der Collection '%s': %s", {col_name, sqlite:errmsg(sql_id)})}
    end if

    sequence schema_str = ""
    if sequence(schema_def) and length(schema_def) > 0 then
        schema_str = to_json_str(schema_def)
    end if

    sqlite:exec(
        sql_id,
        "INSERT INTO " & META_TABLE & " (col_name, table_name, schema_str, indexes_json, next_id) VALUES (?, ?, ?, '[]', 1);",
        {col_name, tbl, schema_str}
    )
    return {1, col_name}
end function

--**
-- Set or update the JSON-Schema for a collection.
public function set_collection_schema(object db_or_col, object col_or_schema, object schema_or_str = {})
    integer sql_id = -1
    sequence col_name = ""
    object schema_def = {}
    if is_db(db_or_col) then
        sql_id = active_sql_id(db_or_col)
        col_name = col_or_schema
        schema_def = schema_or_str
    else
        sql_id = active_sql_id()
        col_name = db_or_col
        schema_def = col_or_schema
    end if

    sequence meta = get_meta(sql_id, col_name)
    if length(meta) = 0 then
        return {0, sprintf("Collection '%s' nicht gefunden.", {col_name})}
    end if
    sequence schema_str = ""
    if sequence(schema_def) and length(schema_def) > 0 then
        schema_str = to_json_str(schema_def)
    end if
    sqlite:exec(
        sql_id,
        "UPDATE " & META_TABLE & " SET schema_str = ? WHERE col_name = ?;",
        {schema_str, col_name}
    )
    return {1, col_name}
end function

--**
-- Return a list of all collections in the database.
public function list_collections(object db = {})
    integer sql_id = active_sql_id(db)
    if sql_id <= 0 then return {} end if
    sequence rows = sqlite:query(sql_id, "SELECT col_name FROM " & META_TABLE & " ORDER BY col_name;")
    sequence cols = {}
    for i = 1 to length(rows) do
        cols = append(cols, rows[i][1])
    end for
    return cols
end function

-- =============================================================================
-- 2. Index Management (Native SQLite B-Tree Expression Indexes)
-- =============================================================================

--**
-- Create a secondary B-Tree index on a JSON dot-path (e.g. `"email"`, `"adresse.stadt"`, `"status"`).
-- SQLite automatically indexes existing documents and keeps the index transactionally consistent.
public function create_index(object db_or_col, sequence col_or_field, sequence field_path = "")
    integer sql_id = -1
    sequence col_name = ""
    sequence target_path = ""
    if is_db(db_or_col) then
        sql_id = active_sql_id(db_or_col)
        col_name = col_or_field
        target_path = field_path
    else
        sql_id = active_sql_id()
        col_name = db_or_col
        target_path = col_or_field
    end if

    sequence meta = get_meta(sql_id, col_name)
    if length(meta) = 0 then
        return {0, sprintf("Collection '%s' nicht gefunden.", {col_name})}
    end if

    sequence tbl = meta[2]
    sequence indexes = meta[4]
    for i = 1 to length(indexes) do
        if equal(indexes[i], target_path) then
            return {1, "Index existiert bereits."}
        end if
    end for

    sequence idx_name = idx_sql_name(col_name, target_path)
    sequence jpath = to_json_path(target_path)
    sequence ddl = "CREATE INDEX IF NOT EXISTS \"" & idx_name & "\" ON \"" & tbl &
                   "\" (json_extract(doc, '" & jpath & "'));"
    if sqlite:exec(sql_id, ddl) = 0 then
        return {0, sprintf("Fehler beim Erstellen des Index '%s': %s", {idx_name, sqlite:errmsg(sql_id)})}
    end if

    indexes = append(indexes, target_path)
    sqlite:exec(
        sql_id,
        "UPDATE " & META_TABLE & " SET indexes_json = ? WHERE col_name = ?;",
        {encode_indexes_json(indexes), col_name}
    )
    return {1, target_path}
end function

--**
-- List all registered secondary indexes for a collection.
public function list_indexes(object db_or_col, sequence col_name = "")
    integer sql_id = -1
    sequence target_col = col_name
    if is_db(db_or_col) then
        sql_id = active_sql_id(db_or_col)
    else
        sql_id = active_sql_id()
        target_col = db_or_col
    end if
    sequence meta = get_meta(sql_id, target_col)
    if length(meta) = 0 then return {} end if
    return meta[4]
end function

-- =============================================================================
-- 3. Document CRUD Operations (ACID-Compliant)
-- =============================================================================

--**
-- Insert a new JSON document into a collection.
-- Validates against the collection schema if defined; SQLite maintains all secondary indexes atomically.
--
-- Supports both:
--   `insert(db, "kunden", doc, custom_id)`
--   `insert("kunden", doc, custom_id)`
--
-- Returns `{1, doc_id}` on success, or `{0, error_message}` on failure.
public function insert(object db_or_col, object col_or_doc, object doc_or_id = {}, object custom_id = {})
    integer sql_id = -1
    sequence col_name = ""
    object doc_or_str = {}
    object doc_id_opt = {}

    if is_db(db_or_col) then
        sql_id = active_sql_id(db_or_col)
        col_name = col_or_doc
        doc_or_str = doc_or_id
        doc_id_opt = custom_id
    else
        sql_id = active_sql_id()
        col_name = db_or_col
        doc_or_str = col_or_doc
        doc_id_opt = doc_or_id
    end if

    sequence meta = get_meta(sql_id, col_name)
    if length(meta) = 0 then
        return {0, sprintf("Collection '%s' nicht gefunden.", {col_name})}
    end if

    sequence tbl = meta[2]
    sequence schema_str = meta[3]
    sequence json_str = to_json_str(doc_or_str)

    -- 1. Validate against collection schema if defined
    if length(schema_str) > 0 then
        sequence val_res = schema:validate(json_str, schema_str)
        if val_res[schema:VALID] = 0 then
            sequence errs = schema:format_errors(val_res)
            sequence msg = "Dokument entspricht nicht dem JSON-Schema:"
            for e = 1 to length(errs) do
                msg &= "\n  • " & errs[e]
            end for
            return {0, msg}
        end if
    end if

    -- 2. Determine document ID
    object doc_id = doc_id_opt
    integer generated_id = 0
    integer next_num = meta[5]
    if sequence(doc_id) and length(doc_id) = 0 then
        sequence ast = to_json_ast(doc_or_str)
        if json:has(ast, "_id") then
            doc_id = json:get(ast, "_id")
        else
            doc_id = sprintf("doc_%d", {next_num})
            generated_id = 1
        end if
    end if

    -- 3. Insert into SQLite collection table (atomic with all B-Tree indexes)
    integer ok = sqlite:exec(
        sql_id,
        "INSERT INTO \"" & tbl & "\" (id, doc) VALUES (?, ?);",
        {doc_id, json_str}
    )
    if ok = 0 then
        return {0, sprintf("Dokument mit ID '%s' existiert bereits oder ungültig (%s).", {
            sprint(doc_id), sqlite:errmsg(sql_id)
        })}
    end if

    if generated_id then
        sqlite:exec(
            sql_id,
            "UPDATE " & META_TABLE & " SET next_id = ? WHERE col_name = ?;",
            {next_num + 1, col_name}
        )
    end if

    return {1, doc_id}
end function

--**
-- Retrieve a document by its primary ID.
public function get(object db_or_col, object col_or_id, object doc_id = {})
    integer sql_id = -1
    sequence col_name = ""
    object target_id = {}
    if is_db(db_or_col) then
        sql_id = active_sql_id(db_or_col)
        col_name = col_or_id
        target_id = doc_id
    else
        sql_id = active_sql_id()
        col_name = db_or_col
        target_id = col_or_id
    end if

    sequence meta = get_meta(sql_id, col_name)
    if length(meta) = 0 then
        return {0, sprintf("Collection '%s' nicht gefunden.", {col_name})}
    end if

    sequence row = sqlite:query_one(
        sql_id,
        "SELECT doc FROM \"" & meta[2] & "\" WHERE id = ?;",
        {target_id}
    )
    if length(row) = 0 then
        return {0, sprintf("Dokument '%s' nicht gefunden.", {sprint(target_id)})}
    end if
    return {1, row[1]}
end function

--**
-- Delete a document by its ID (SQLite cleans up all secondary indexes atomically).
public function delete(object db_or_col, object col_or_id, object doc_id = {})
    integer sql_id = -1
    sequence col_name = ""
    object target_id = {}
    if is_db(db_or_col) then
        sql_id = active_sql_id(db_or_col)
        col_name = col_or_id
        target_id = doc_id
    else
        sql_id = active_sql_id()
        col_name = db_or_col
        target_id = col_or_id
    end if

    sequence meta = get_meta(sql_id, col_name)
    if length(meta) = 0 then
        return {0, sprintf("Collection '%s' nicht gefunden.", {col_name})}
    end if

    sqlite:exec(
        sql_id,
        "DELETE FROM \"" & meta[2] & "\" WHERE id = ?;",
        {target_id}
    )
    if sqlite:changes(sql_id) = 0 then
        return {0, sprintf("Dokument '%s' nicht gefunden.", {sprint(target_id)})}
    end if
    return {1, target_id}
end function

--**
-- Atomically update an existing document by ID.
-- Validates the new document against the collection schema BEFORE updating,
-- guaranteeing the existing document is never lost on validation failure.
public function update(object db_or_col, object col_or_id, object id_or_doc = {}, object new_doc = {})
    integer sql_id = -1
    sequence col_name = ""
    object target_id = {}
    object doc_content = {}
    if is_db(db_or_col) then
        sql_id = active_sql_id(db_or_col)
        col_name = col_or_id
        target_id = id_or_doc
        doc_content = new_doc
    else
        sql_id = active_sql_id()
        col_name = db_or_col
        target_id = col_or_id
        doc_content = id_or_doc
    end if

    sequence meta = get_meta(sql_id, col_name)
    if length(meta) = 0 then
        return {0, sprintf("Collection '%s' nicht gefunden.", {col_name})}
    end if

    sequence tbl = meta[2]
    sequence schema_str = meta[3]
    sequence json_str = to_json_str(doc_content)

    -- 1. Validate BEFORE modifying anything (crash- & validation-safe!)
    if length(schema_str) > 0 then
        sequence val_res = schema:validate(json_str, schema_str)
        if val_res[schema:VALID] = 0 then
            sequence errs = schema:format_errors(val_res)
            sequence msg = "Dokument entspricht nicht dem JSON-Schema:"
            for e = 1 to length(errs) do
                msg &= "\n  • " & errs[e]
            end for
            return {0, msg}
        end if
    end if

    -- 2. Atomic SQLite UPDATE (updates document & all B-Tree indexes together)
    integer ok = sqlite:exec(
        sql_id,
        "UPDATE \"" & tbl & "\" SET doc = ? WHERE id = ?;",
        {json_str, target_id}
    )
    if ok = 0 then
        return {0, "Fehler beim Aktualisieren: " & sqlite:errmsg(sql_id)}
    end if
    if sqlite:changes(sql_id) = 0 then
        return {0, sprintf("Dokument '%s' nicht gefunden.", {sprint(target_id)})}
    end if
    return {1, target_id}
end function

--**
-- Return the total number of documents in a collection.
public function count(object db_or_col, sequence col_name = "")
    integer sql_id = -1
    sequence target_col = col_name
    if is_db(db_or_col) then
        sql_id = active_sql_id(db_or_col)
    else
        sql_id = active_sql_id()
        target_col = db_or_col
    end if
    sequence meta = get_meta(sql_id, target_col)
    if length(meta) = 0 then return 0 end if
    return sqlite:query_value(sql_id, "SELECT COUNT(*) FROM \"" & meta[2] & "\";", {}, 0)
end function

-- =============================================================================
-- 4. Searching & Querying (SQLite B-Tree Indexed & JSON-Schema)
-- =============================================================================

--**
-- Return all documents in a collection as a list of `{doc_id, json_string}` tuples.
public function find_all(object db_or_col, sequence col_name = "")
    integer sql_id = -1
    sequence target_col = col_name
    if is_db(db_or_col) then
        sql_id = active_sql_id(db_or_col)
    else
        sql_id = active_sql_id()
        target_col = db_or_col
    end if
    sequence meta = get_meta(sql_id, target_col)
    if length(meta) = 0 then return {} end if
    return sqlite:query(sql_id, "SELECT id, doc FROM \"" & meta[2] & "\" ORDER BY id;")
end function

--**
-- Find documents by exact match on a JSON dot-path.
-- Automatically uses the SQLite B-Tree expression index for O(log N) lookup if created.
public function find_by(object db_or_col, object col_or_field, object field_or_val = {}, object search_val = {})
    integer sql_id = -1
    sequence col_name = ""
    sequence field_path = ""
    object target_val = {}

    if is_db(db_or_col) then
        sql_id = active_sql_id(db_or_col)
        col_name = col_or_field
        field_path = field_or_val
        target_val = search_val
    else
        sql_id = active_sql_id()
        col_name = db_or_col
        field_path = col_or_field
        target_val = field_or_val
    end if

    sequence meta = get_meta(sql_id, col_name)
    if length(meta) = 0 then return {} end if

    sequence jpath = to_json_path(field_path)
    return sqlite:query(
        sql_id,
        "SELECT id, doc FROM \"" & meta[2] & "\" WHERE json_extract(doc, '" & jpath & "') = ? ORDER BY id;",
        {target_val}
    )
end function

--**
-- Find documents within a numeric range on a field path: `min_val <= field_value <= max_val`.
-- Automatically uses the SQLite B-Tree expression index if created.
public function find_range(object db_or_col, object col_or_field, object field_or_min = {}, object min_or_max = {}, atom max_val = 0)
    integer sql_id = -1
    sequence col_name = ""
    sequence field_path = ""
    atom min_v = 0.0
    atom max_v = 0.0

    if is_db(db_or_col) then
        sql_id = active_sql_id(db_or_col)
        col_name = col_or_field
        field_path = field_or_min
        min_v = min_or_max
        max_v = max_val
    else
        sql_id = active_sql_id()
        col_name = db_or_col
        field_path = col_or_field
        min_v = field_or_min
        max_v = min_or_max
    end if

    sequence meta = get_meta(sql_id, col_name)
    if length(meta) = 0 then return {} end if

    sequence jpath = to_json_path(field_path)
    return sqlite:query(
        sql_id,
        "SELECT id, doc FROM \"" & meta[2] & "\" " &
        "WHERE json_extract(doc, '" & jpath & "') >= ? AND json_extract(doc, '" & jpath & "') <= ? " &
        "ORDER BY json_extract(doc, '" & jpath & "'), id;",
        {min_v, max_v}
    )
end function

--**
-- Search documents in a collection using a declarative JSON-Schema.
-- Every document is evaluated against the provided JSON-Schema Draft 2020-12 specification.
public function find_by_schema(object db_or_col, object col_or_schema, object schema_or_str = {})
    integer sql_id = -1
    sequence col_name = ""
    object schema_def = {}
    if is_db(db_or_col) then
        sql_id = active_sql_id(db_or_col)
        col_name = col_or_schema
        schema_def = schema_or_str
    else
        sql_id = active_sql_id()
        col_name = db_or_col
        schema_def = col_or_schema
    end if

    sequence meta = get_meta(sql_id, col_name)
    if length(meta) = 0 then return {} end if

    sequence schema_str = to_json_str(schema_def)
    sequence rows = sqlite:query(sql_id, "SELECT id, doc FROM \"" & meta[2] & "\" ORDER BY id;")
    sequence matches = {}

    for i = 1 to length(rows) do
        if schema:is_valid(rows[i][2], schema_str) then
            matches = append(matches, {rows[i][1], rows[i][2]})
        end if
    end for

    return matches
end function
