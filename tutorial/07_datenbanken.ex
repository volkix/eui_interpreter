-- =============================================================================
-- Euphorix Tutorial - Kapitel 7: Relationale & JSON-Dokumentendatenbanken
-- Behandelte Module: std/sqlite.e, std/pgsql.e, std/jsondb.e
-- Ausführen mit: ./euphorix tutorial/07_datenbanken.ex
-- =============================================================================

include std/sqlite.e as sqlite
include std/pgsql.e as pgsql
include std/jsondb.e as jdb
include std/filesys.e

puts(1, "=====================================================================\n")
puts(1, "  KAPITEL 7: Datenbanken (SQLite 3, PostgreSQL & SQLite JSON-DB)\n")
puts(1, "=====================================================================\n\n")

-- -----------------------------------------------------------------------------
-- 1. std/sqlite.e - Embedded SQLite 3 Datenbank (In-Memory oder Datei)
-- Schnelle relationale SQL-Engine mit Prepared Statements und Transaktionen.
-- -----------------------------------------------------------------------------
puts(1, "--- 1. std/sqlite.e ---\n")
integer db = sqlite:open(":memory:")

-- Tabellenstruktur anlegen
sqlite:exec(db, `
    CREATE TABLE kunden (
        id      INTEGER PRIMARY KEY AUTOINCREMENT,
        firma   TEXT NOT NULL,
        umsatz  REAL DEFAULT 0.0
    );
`)

-- Parametrisierte Inserts (Schutz vor SQL-Injection)
sqlite:exec(db, "INSERT INTO kunden (firma, umsatz) VALUES (?, ?);", {"Alpha Industrie AG", 125000.50})
sqlite:exec(db, "INSERT INTO kunden (firma, umsatz) VALUES (?, ?);", {"Beta Solutions GmbH", 84200.00})
sqlite:exec(db, "INSERT INTO kunden (firma, umsatz) VALUES (?, ?);", {"Gamma Logistics KG", 210900.75})

-- SQL Abfrage ausführen
sequence kunden = sqlite:query(db, "SELECT id, firma, umsatz FROM kunden ORDER BY umsatz DESC;")
for i = 1 to length(kunden) do
    printf(1, "  [%d] %s: %.2f € Umsatz\n", {kunden[i][1], kunden[i][2], kunden[i][3]})
end for

-- Aggregatfunktion
atom gesamt_umsatz = sqlite:query_value(db, "SELECT SUM(umsatz) FROM kunden;")
printf(1, "Gesamtumsatz aller Kunden: %.2f €\n", {gesamt_umsatz})
sqlite:close(db)
puts(1, "\n")


-- -----------------------------------------------------------------------------
-- 2. std/pgsql.e - Native PostgreSQL & Embedded PostgreSQL 19 mit PL/pgSQL
-- Client-Treiber, Connection-Pooling & komplett eingebettetes PostgreSQL 19!
-- -----------------------------------------------------------------------------
puts(1, "--- 2. std/pgsql.e (Embedded PostgreSQL 19 & PL/pgSQL) ---\n")
printf(1, "PostgreSQL-Treiber verfügbar: %d | Embedded PG 19 verfügbar: %d\n", {
    pgsql:is_available(), pgsql:embedded_available()
})
if pgsql:embedded_available() then
    sequence pg_dir = "/tmp/tutorial_pg19_data"
    system_exec("rm -rf " & pg_dir, 2)
    sequence pg_res = pgsql:open_embedded(pg_dir, 54397, "postgres", "postgres")
    if pg_res[1] > 0 then
        integer pg_db  = pg_res[1]
        integer pg_srv = pg_res[2]
        printf(1, "Embedded PostgreSQL gestartet: %s\n", {pgsql:server_version(pg_db)})

        pgsql:exec(pg_db, "CREATE TABLE rechnungen (id SERIAL PRIMARY KEY, kunde TEXT, betrag NUMERIC(10,2));")
        pgsql:exec(pg_db, "INSERT INTO rechnungen (kunde, betrag) VALUES ($1, $2);", {"Alpha AG", 2500.00})
        pgsql:exec(pg_db, `
            CREATE OR REPLACE FUNCTION berechne_skonto(p_betrag NUMERIC, p_prozent NUMERIC)
            RETURNS NUMERIC LANGUAGE plpgsql AS $$
            BEGIN
                RAISE NOTICE 'Skonto berechnet für Betrag %', p_betrag;
                RETURN ROUND(p_betrag * (1.0 - p_prozent / 100.0), 2);
            END;
            $$;
        `)
        atom nach_skonto = pgsql:call_func(pg_db, "berechne_skonto", {2500.00, 3.0})
        sequence hinweise = pgsql:notices(pg_db)
        printf(1, "PL/pgSQL berechne_skonto(2500, 3%%) = %.2f € | Notices: %d\n", {nach_skonto, length(hinweise)})

        pgsql:close_embedded(pg_db, pg_srv)
        system_exec("rm -rf " & pg_dir, 2)
        puts(1, "Embedded PostgreSQL sauber beendet und bereinigt.\n\n")
    else
        puts(1, "Embedded PostgreSQL konnte nicht gestartet werden (Port/Umgebung).\n\n")
    end if
else
    puts(1, "Hinweis: Verbindung zu externem Server via pgsql:open(\"host=db.intern dbname=prod user=app\")\n\n")
end if


-- -----------------------------------------------------------------------------
-- 3. std/jsondb.e - ACID-JSON-Dokumentendatenbank auf SQLite-Basis (WAL)
-- NoSQL-Collections mit Schema-Validierung, Transaktionen & B-Tree-Indizes.
-- -----------------------------------------------------------------------------
puts(1, "--- 3. std/jsondb.e (SQLite-Backend mit WAL & json_extract()-Indizes) ---\n")
sequence jdb_datei = "/tmp/tutorial_jsondb.db"
delete_file(jdb_datei)

sequence jdb_res = jdb:create_db(jdb_datei)
if jdb_res[1] = 1 then
    jdb:create_collection("produkte")
    jdb:create_index("produkte", "kategorie")
    jdb:create_index("produkte", "preis")

    jdb:begin()
    jdb:insert("produkte", `{"sku":"HW-100","name":"Euphorix Server","kategorie":"Hardware","preis":1890.0}`, "HW-100")
    jdb:insert("produkte", `{"sku":"SW-200","name":"Enterprise Lizenz","kategorie":"Software","preis":490.0}`, "SW-200")
    jdb:insert("produkte", `{"sku":"HW-101","name":"NVMe Storage Array","kategorie":"Hardware","preis":950.0}`, "HW-101")
    jdb:commit()

    sequence hw_treffer = jdb:find_by("produkte", "kategorie", "Hardware")
    sequence preis_treffer = jdb:find_range("produkte", "preis", 500.0, 2000.0)
    printf(1, "JSON-DB Index-Suche (kategorie='Hardware'): %d Treffer\n", {length(hw_treffer)})
    printf(1, "JSON-DB Bereichssuche (500..2000 EUR):      %d Treffer\n", {length(preis_treffer)})
    jdb:close_db()
end if
delete_file(jdb_datei)
delete_file(jdb_datei & "-wal")
delete_file(jdb_datei & "-shm")
puts(1, "JSON-DB (SQLite-Backend) erfolgreich getestet und bereinigt.\n")
