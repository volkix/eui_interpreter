-- Testsuite: Embedded PostgreSQL 19 (permanentes Data-Dir, PL/pgSQL, Pool & Migrationen)
include std/unittest.e
include std/pgsql.e as pg
include std/migrate.e as mig
include std/filesys.e as fs

if not pg:embedded_available() then
    puts(1, "[SKIP] vendor/pgsql/bin nicht vorhanden – Embedded-PostgreSQL-Test übersprungen.\n")
    test_report()
    abort(0)
end if

sequence data_dir = "/tmp/euphorix_test_pgdata_unit"
integer pg_port = 54341

if fs:file_exists(data_dir) then
    integer rm0 = fs:remove_directory(data_dir, 1)
end if

-- 1. Erststart, Tabelle + PL/pgSQL Trigger + Funktion + Procedure + Notices
sequence h1 = pg:open_embedded(data_dir, pg_port, "unit_db")
integer db = h1[1]
integer srv = h1[2]
test_true("Embedded PG open_embedded db > 0", db > 0)
test_true("Embedded PG open_embedded srv > 0", srv > 0)
test_true("PostgreSQL >= 15 erkannt", pg:server_version(db) >= 150000)

test_equal("CREATE TABLE", 1, pg:exec(db,
    "CREATE TABLE items (id SERIAL PRIMARY KEY, name TEXT NOT NULL, netto DOUBLE PRECISION NOT NULL, brutto DOUBLE PRECISION);"
))

test_equal("CREATE TRIGGER FUNCTION", 1, pg:exec(db,
    "CREATE OR REPLACE FUNCTION trg_brutto() RETURNS TRIGGER AS $$\n" &
    "BEGIN\n" &
    "    NEW.brutto := ROUND((NEW.netto * 1.19)::numeric, 2)::double precision;\n" &
    "    RETURN NEW;\n" &
    "END;\n" &
    "$$ LANGUAGE plpgsql;"
))

test_equal("CREATE TRIGGER", 1, pg:exec(db,
    "CREATE TRIGGER set_brutto BEFORE INSERT OR UPDATE ON items FOR EACH ROW EXECUTE FUNCTION trg_brutto();"
))

integer new_id = pg:query_value(db, "INSERT INTO items (name, netto) VALUES (?, ?) RETURNING id", {"Laptop", 1000.0}, 0)
test_equal("INSERT RETURNING id = 1", 1, new_id)

atom brutto = pg:query_value(db, "SELECT brutto FROM items WHERE id = ?", {new_id}, 0.0)
test_equal("PL/pgSQL Trigger berechnete Brutto", 1190.0, brutto)

-- PL/pgSQL Funktion & Notices
test_equal("CREATE FUNCTION with NOTICE", 1, pg:exec(db,
    "CREATE OR REPLACE FUNCTION calc_rabatt(betrag DOUBLE PRECISION, pct DOUBLE PRECISION) RETURNS DOUBLE PRECISION AS $$\n" &
    "BEGIN\n" &
    "    RAISE NOTICE 'Rabatt %.0f%%', pct;\n" &
    "    RETURN betrag * (1.0 - pct / 100.0);\n" &
    "END;\n" &
    "$$ LANGUAGE plpgsql;"
))

atom res_rabatt = pg:call_func(db, "calc_rabatt", {200.0, 10.0}, 0.0)
test_equal("call_func calc_rabatt", 180.0, res_rabatt)
sequence nts = pg:notices(db)
test_true("RAISE NOTICE empfangen", length(nts) >= 1)

-- Connection Pooling gegen Embedded PG
integer pool = pg:pool_open(h1[3], 4)
test_true("pg:pool_open", pool > 0)
integer pconn = pg:pool_acquire(pool, 5000)
test_true("pg:pool_acquire", pconn > 0)
test_equal("Pool query count", 1, pg:query_value(pconn, "SELECT COUNT(*) FROM items", {}, 0))
test_equal("pg:pool_release", 1, pg:pool_release(pool, pconn))
test_equal("pg:pool_close", 1, pg:pool_close(pool))

-- 2. Stopp & Neustart desselben Data-Directories (Persistenzprüfung)
test_equal("close_embedded Phase 1", 1, pg:close_embedded(db, srv))

sequence h2 = pg:open_embedded(data_dir, pg_port, "unit_db")
integer db2 = h2[1]
integer srv2 = h2[2]
test_true("Neustart Data-Dir erfolgreich", db2 > 0)
test_equal("Daten persistent nach Neustart", "Laptop", pg:query_value(db2, "SELECT name FROM items WHERE id = 1", {}, ""))
test_equal("close_embedded Phase 2", 1, pg:close_embedded(db2, srv2))

integer rm1 = fs:remove_directory(data_dir, 1)
test_report()
