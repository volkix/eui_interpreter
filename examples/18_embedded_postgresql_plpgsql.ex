-- =============================================================================
-- Beispiel 18: Embedded PostgreSQL 19 mit permanentem Data-Directory & PL/pgSQL
-- Aufruf: ./euphorix examples/18_embedded_postgresql_plpgsql.ex
--
-- Demonstriert:
--   1. Automatische Erkennung von vendor/pgsql/bin (Linux & Windows)
--   2. Permanentes Data-Directory inkl. eigener Datenbank ("euphorix_app")
--   3. Volle PL/pgSQL-Kompatibilität: Trigger, FUNCTION, RETURNS TABLE,
--      PROCEDURE mit INOUT-Parametern & COMMIT, RAISE NOTICE, RAISE EXCEPTION
--   4. Echten Stopp & Neustart desselben Data-Directories (Persistenz-Nachweis)
-- =============================================================================
include std/pgsql.e
include std/json.e
include std/filesys.e

procedure assert_eq(sequence name, object actual, object expected)
    if not equal(actual, expected) then
        printf(2, "FEHLER in %s!\n  Erwartet: %s\n  Erhalten: %s\n", {name, sprint(expected), sprint(actual)})
        abort(1)
    end if
end procedure

puts(1, "=== Beispiel 18: Embedded PostgreSQL 19 (permanentes Data-Directory + PL/pgSQL) ===\n")

assert_eq("Embedded PostgreSQL verfuegbar", pgsql:embedded_available(), 1)

sequence data_dir = "/tmp/euphorix_perm_pgdata_test"
integer port = 54332

-- Fuer einen sauberen Selbsttest altes Testverzeichnis ggf. entfernen
if file_exists(data_dir) then
    remove_directory(data_dir, 1)
end if

-- ---------------------------------------------------------------------------
-- PHASE 1: Erststart -> initdb, Datenbank anlegen, PL/pgSQL & Daten schreiben
-- ---------------------------------------------------------------------------
sequence handle1 = pgsql:open_embedded(data_dir, port, "euphorix_app")
integer db  = handle1[1]
integer srv = handle1[2]
assert_eq("Phase 1 open_embedded", db > 0, 1)
printf(1, "  [1] Gestartet: %s (Server-Version %d)\n", {handle1[3], pgsql:server_version(db)})
assert_eq("PostgreSQL 19 erkannt", pgsql:server_version(db) >= 190000, 1)

assert_eq("CREATE TABLE", pgsql:exec(db,
    "CREATE TABLE bestellungen (id SERIAL PRIMARY KEY, kunde TEXT, netto NUMERIC, brutto NUMERIC);"
), 1)

-- PL/pgSQL Trigger: Brutto automatisch berechnen
assert_eq("CREATE TRIGGER FUNCTION", pgsql:exec(db,
    "CREATE OR REPLACE FUNCTION trg_calc_brutto() RETURNS TRIGGER AS $$\n" &
    "BEGIN\n" &
    "    NEW.brutto := ROUND(NEW.netto * 1.19, 2);\n" &
    "    RETURN NEW;\n" &
    "END;\n" &
    "$$ LANGUAGE plpgsql;"
), 1)
assert_eq("CREATE TRIGGER", pgsql:exec(db,
    "CREATE TRIGGER set_brutto BEFORE INSERT OR UPDATE ON bestellungen FOR EACH ROW EXECUTE FUNCTION trg_calc_brutto();"
), 1)

-- PL/pgSQL Skalar-Funktion mit RAISE NOTICE
assert_eq("CREATE SCALAR FUNCTION", pgsql:exec(db,
    "CREATE OR REPLACE FUNCTION rabatt(betrag NUMERIC, prozent NUMERIC) RETURNS NUMERIC AS $$\n" &
    "BEGIN\n" &
    "    RAISE NOTICE 'Rabatt von % Prozent auf % EUR berechnet', prozent, betrag;\n" &
    "    RETURN ROUND(betrag * (1.0 - prozent / 100.0), 2);\n" &
    "END;\n" &
    "$$ LANGUAGE plpgsql;"
), 1)

-- PL/pgSQL Tabellen-Funktion (RETURNS TABLE)
assert_eq("CREATE TABLE FUNCTION", pgsql:exec(db,
    "CREATE OR REPLACE FUNCTION top_bestellungen(min_brutto NUMERIC) RETURNS TABLE(kunde_name TEXT, summe_brutto NUMERIC) AS $$\n" &
    "BEGIN\n" &
    "    RETURN QUERY SELECT kunde, brutto FROM bestellungen WHERE brutto >= min_brutto ORDER BY brutto DESC;\n" &
    "END;\n" &
    "$$ LANGUAGE plpgsql;"
), 1)

-- PL/pgSQL PROCEDURE mit COMMIT und PROCEDURE mit INOUT-Parametern
assert_eq("CREATE PROCEDURE buche", pgsql:exec(db,
    "CREATE OR REPLACE PROCEDURE buche_bestellung(p_kunde TEXT, p_netto NUMERIC) LANGUAGE plpgsql AS $$\n" &
    "BEGIN\n" &
    "    INSERT INTO bestellungen (kunde, netto) VALUES (p_kunde, p_netto);\n" &
    "    COMMIT;\n" &
    "END;\n" &
    "$$;"
), 1)

assert_eq("CREATE PROCEDURE stats", pgsql:exec(db,
    "CREATE OR REPLACE PROCEDURE bestell_stats(INOUT anzahl BIGINT, INOUT gesamt_brutto NUMERIC) LANGUAGE plpgsql AS $$\n" &
    "BEGIN\n" &
    "    SELECT COUNT(*), COALESCE(SUM(brutto), 0) INTO anzahl, gesamt_brutto FROM bestellungen;\n" &
    "END;\n" &
    "$$;"
), 1)

-- Aufrufe testen
assert_eq("call_proc buche 1", pgsql:call_proc(db, "buche_bestellung", {"Mueller GmbH", 100.00}), 1)
assert_eq("call_proc buche 2", pgsql:call_proc(db, "buche_bestellung", {"Baeckerei Sued", 250.00}), 1)

atom rab = pgsql:call_func(db, "rabatt", {200.00, 15})
assert_eq("call_func rabatt", rab, 170.0)
sequence nts = pgsql:notices(db)
assert_eq("RAISE NOTICE Anzahl", length(nts), 1)
printf(1, "  [2] PL/pgSQL Notice: %s\n", {nts[1]})

sequence top = pgsql:call_table(db, "top_bestellungen", {200.00})
assert_eq("call_table Anzahl", length(top), 1)
assert_eq("call_table Kunde", json:get(top[1], "kunde_name"), "Baeckerei Sued")
assert_eq("call_table Brutto", json:get(top[1], "summe_brutto"), 297.5)

object st_res = pgsql:call_proc(db, "bestell_stats", {0, 0})
assert_eq("INOUT anzahl", json:get(st_res, "anzahl"), 2)
assert_eq("INOUT gesamt_brutto", json:get(st_res, "gesamt_brutto"), 416.5)

-- RAISE EXCEPTION prüfen
integer bad = pgsql:exec(db, "DO $$ BEGIN RAISE EXCEPTION 'Testfehler' USING ERRCODE = 'P0001'; END $$;")
assert_eq("RAISE EXCEPTION fail", bad, 0)
sequence err = pgsql:errmsg(db)
assert_eq("SQLSTATE P0001 in errmsg", match("P0001", err) > 0, 1)

-- Sauber stoppen (pg_ctl stop -m fast)
assert_eq("Phase 1 close_embedded", pgsql:close_embedded(db, srv), 1)
puts(1, "  [3] Phase 1 sauber gestoppt. Starte Phase 2 mit demselben permanenten Data-Directory...\n")

-- ---------------------------------------------------------------------------
-- PHASE 2: Neustart mit demselben Data-Directory -> Daten & PL/pgSQL noch da!
-- ---------------------------------------------------------------------------
sequence handle2 = pgsql:open_embedded(data_dir, port, "euphorix_app")
integer db2  = handle2[1]
integer srv2 = handle2[2]
assert_eq("Phase 2 open_embedded", db2 > 0, 1)

object st_res2 = pgsql:call_proc(db2, "bestell_stats", {0, 0})
assert_eq("Persistenz: anzahl nach Neustart", json:get(st_res2, "anzahl"), 2)
assert_eq("Persistenz: gesamt_brutto nach Neustart", json:get(st_res2, "gesamt_brutto"), 416.5)
printf(1, "  [4] Persistenz bestaetigt nach Neustart: %d Bestellungen, Gesamtbrutto %.2f EUR\n",
    {json:get(st_res2, "anzahl"), json:get(st_res2, "gesamt_brutto")})

assert_eq("Phase 2 close_embedded", pgsql:close_embedded(db2, srv2), 1)

-- Aufraeumen
remove_directory(data_dir, 1)
puts(1, "  [OK] Embedded PostgreSQL 19 (permanentes Data-Directory + volles PL/pgSQL) erfolgreich verifiziert!\n")
