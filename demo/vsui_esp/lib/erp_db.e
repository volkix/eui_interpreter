-- =============================================================================
-- Gemeinsame SQLite-3-Datenschicht für demo/vsui_esp/
-- Eingebunden per httpd.json ("include_dirs": ["./lib"]) in alle .esp-Seiten.
-- =============================================================================

namespace erp_db

include std/sqlite.e as sqlite
include std/text.e as text
include std/get.e as get

public constant DEMO_DB = "/tmp/euphorix_vsui_esp_demo.db"

public function open_demo_db()
    integer db = sqlite:open(DEMO_DB)
    sqlite:exec(db, "PRAGMA journal_mode=WAL;")
    sqlite:exec(db, "PRAGMA foreign_keys=ON;")
    sqlite:exec(db, "CREATE TABLE IF NOT EXISTS kunden (id INTEGER PRIMARY KEY AUTOINCREMENT, firma TEXT NOT NULL, ort TEXT NOT NULL);")
    sqlite:exec(db, "CREATE TABLE IF NOT EXISTS rechnungen (id INTEGER PRIMARY KEY AUTOINCREMENT, kunde_id INTEGER NOT NULL REFERENCES kunden(id) ON DELETE CASCADE, nr TEXT NOT NULL UNIQUE, datum TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'Offen');")
    sqlite:exec(db, "CREATE TABLE IF NOT EXISTS posten (id INTEGER PRIMARY KEY AUTOINCREMENT, rechnung_id INTEGER NOT NULL REFERENCES rechnungen(id) ON DELETE CASCADE, artikel TEXT NOT NULL, menge INTEGER NOT NULL DEFAULT 1, einzelpreis REAL NOT NULL);")

    if sqlite:query_value(db, "SELECT COUNT(*) FROM kunden;") = 0 then
        sqlite:exec(db, "INSERT INTO kunden (firma, ort) VALUES ('Alpha Maschinenbau GmbH', 'Hameln');")
        sqlite:exec(db, "INSERT INTO kunden (firma, ort) VALUES ('Beta Software AG', 'Hannover');")
        sqlite:exec(db, "INSERT INTO kunden (firma, ort) VALUES ('Gamma Logistik KG', 'München');")

        sqlite:exec(db, "INSERT INTO rechnungen (kunde_id, nr, datum, status) VALUES (1, 'RE-2026-101', '12.12.2026', 'Offen');")
        sqlite:exec(db, "INSERT INTO rechnungen (kunde_id, nr, datum, status) VALUES (1, 'RE-2026-102', '18.12.2026', 'Bezahlt');")
        sqlite:exec(db, "INSERT INTO rechnungen (kunde_id, nr, datum, status) VALUES (2, 'RE-2026-201', '20.12.2026', 'Offen');")
        sqlite:exec(db, "INSERT INTO rechnungen (kunde_id, nr, datum, status) VALUES (3, 'RE-2026-301', '22.12.2026', 'Offen');")

        sqlite:exec(db, "INSERT INTO posten (rechnung_id, artikel, menge, einzelpreis) VALUES (1, 'Euphorix Enterprise Support', 1, 1490.00);")
        sqlite:exec(db, "INSERT INTO posten (rechnung_id, artikel, menge, einzelpreis) VALUES (1, 'ESP Architektur-Workshop', 2, 950.00);")
        sqlite:exec(db, "INSERT INTO posten (rechnung_id, artikel, menge, einzelpreis) VALUES (2, 'PostgreSQL 19 Migration', 1, 2200.00);")
        sqlite:exec(db, "INSERT INTO posten (rechnung_id, artikel, menge, einzelpreis) VALUES (3, 'VS-UI Cockpit Lizenz', 5, 390.00);")
        sqlite:exec(db, "INSERT INTO posten (rechnung_id, artikel, menge, einzelpreis) VALUES (3, 'LSP IDE Setup', 1, 450.00);")
        sqlite:exec(db, "INSERT INTO posten (rechnung_id, artikel, menge, einzelpreis) VALUES (4, 'MCP Daten-Brücke', 1, 1850.00);")
    end if
    return db
end function

public function to_int(sequence s, integer def_v)
    sequence r = get:value(text:trim(s))
    if length(r) = 2 and r[1] = get:GET_SUCCESS and atom(r[2]) then
        return floor(r[2])
    end if
    return def_v
end function

public function kunden_name(integer db, integer kid)
    object v = sqlite:query_value(db, "SELECT firma FROM kunden WHERE id = ?;", {kid})
    if sequence(v) then return v end if
    return "(unbekannter Kunde)"
end function

public function rechnung_info(integer db, integer rid)
    sequence rows = sqlite:query(db,
        "SELECT r.id, r.kunde_id, r.nr, r.datum, r.status, k.firma " &
        "FROM rechnungen r JOIN kunden k ON k.id = r.kunde_id WHERE r.id = ?;", {rid})
    if length(rows) > 0 then
        return rows[1]
    end if
    return {0, 0, "(unbekannt)", "", "Offen", "(unbekannt)"}
end function

public function gesamt_umsatz(integer db)
    object v = sqlite:query_value(db, "SELECT COALESCE(SUM(menge * einzelpreis), 0) FROM posten;")
    if atom(v) then return v end if
    return 0.0
end function

public function kunde_umsatz(integer db, integer kid)
    object v = sqlite:query_value(db,
        "SELECT COALESCE(SUM(p.menge * p.einzelpreis), 0) " &
        "FROM rechnungen r LEFT JOIN posten p ON p.rechnung_id = r.id WHERE r.kunde_id = ?;", {kid})
    if atom(v) then return v end if
    return 0.0
end function

public function rechnung_summe(integer db, integer rid)
    object v = sqlite:query_value(db,
        "SELECT COALESCE(SUM(menge * einzelpreis), 0) FROM posten WHERE rechnung_id = ?;", {rid})
    if atom(v) then return v end if
    return 0.0
end function
