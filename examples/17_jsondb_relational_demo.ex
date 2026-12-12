-- ==============================================================================
-- Euphorix 1.0 Demo 17: Relationales ERP-/Shop-Modell auf Basis von std/jsondb.e
-- ==============================================================================
--
-- Zeigt, wie std/jsondb.e (auf Basis von SQLite 3 WAL + Jackson JSON + JSON-Schema 2020-12)
-- ein vollwertiges relationales Datenmodell mit ACID-Garantien abbildet:
--
--   1. Schema-Enforcement (analog CHECK / NOT NULL) für 5 verknüpfte Collections:
--      kategorien (1) ──< produkte (N) ──< positionen (M:N) >── bestellungen (N) >── (1) kunden
--   2. Sekundärindizes (create_index) für Fachfelder UND Foreign Keys (O(log N))
--   3. Referenzielle Integrität: Foreign-Key-Prüfung, ON DELETE RESTRICT & CASCADE
--   4. Indizierte Exakt-, Pfad-, Bereichs- (find_range) & JSON-Schema-Suchen
--   5. Relationale JOINs über mehrere Collections (INNER JOIN, LEFT JOIN, M:N)
--   6. GROUP-BY-Aggregationen (Umsatz & Bestellzahl je Kunde und je Kategorie)
--   7. Live-UPDATE mit automatischer B-Tree-Index-Aktualisierung
--   8. Persistenz-Test (close_db -> open_db) & Index-Nachweis
--
-- Ausführen mit:
--   ./euphorix examples/17_jsondb_relational_demo.ex
-- ==============================================================================

include std/jsondb.e as jsondb
include std/json.e as json
include std/io.e as io
include std/filesys.e as fs
include std/math.e as math

-- ------------------------------------------------------------------------------
-- Hilfsfunktionen für JSON-Feldzugriff & Assert-Checks
-- ------------------------------------------------------------------------------

function parse_ok(sequence json_str)
    sequence p = json:parse(json_str)
    if p[1] != 1 then
        puts(io:STDERR, "JSON-Parse-Fehler: " & json_str & "\n")
        abort(1)
    end if
    return p[2]
end function

procedure assert_true(sequence msg, integer cond)
    if not cond then
        puts(io:STDERR, "FEHLER [" & msg & "]\n")
        abort(1)
    end if
end procedure

-- ------------------------------------------------------------------------------
-- Relationale Integritäts-Wrapper (analog FOREIGN KEY + ON DELETE RESTRICT/CASCADE)
-- ------------------------------------------------------------------------------

-- Prüft FK kategorie_id vor dem Einfügen eines Produkts
function insert_produkt_fk(sequence db, sequence prod_id, sequence prod_json)
    sequence doc = parse_ok(prod_json)
    sequence kat_id = json:get(doc, "kategorie_id", "")
    sequence kat_check = jsondb:get(db, "kategorien", kat_id)
    if kat_check[1] = 0 then
        return {0, sprintf("FOREIGN KEY verletzt: kategorie_id '%s' existiert nicht.", {kat_id})}
    end if
    return jsondb:insert(db, "produkte", prod_json, prod_id)
end function

-- Prüft FK kunde_id vor dem Einfügen einer Bestellung
function insert_bestellung_fk(sequence db, sequence best_id, sequence best_json)
    sequence doc = parse_ok(best_json)
    sequence kunde_id = json:get(doc, "kunde_id", "")
    sequence k_check = jsondb:get(db, "kunden", kunde_id)
    if k_check[1] = 0 then
        return {0, sprintf("FOREIGN KEY verletzt: kunde_id '%s' existiert nicht.", {kunde_id})}
    end if
    return jsondb:insert(db, "bestellungen", best_json, best_id)
end function

-- Prüft FKs bestellung_id & produkt_id, berechnet Zeilenpreis & aktualisiert Bestellsumme
function insert_position_fk(sequence db, sequence pos_id, sequence best_id, sequence prod_id, integer menge)
    sequence b_check = jsondb:get(db, "bestellungen", best_id)
    if b_check[1] = 0 then
        return {0, sprintf("FOREIGN KEY verletzt: bestellung_id '%s' existiert nicht.", {best_id})}
    end if
    sequence p_check = jsondb:get(db, "produkte", prod_id)
    if p_check[1] = 0 then
        return {0, sprintf("FOREIGN KEY verletzt: produkt_id '%s' existiert nicht.", {prod_id})}
    end if

    sequence prod_doc = parse_ok(p_check[2])
    atom einzelpreis = json:get(prod_doc, "preis", 0.0)
    atom zeilen_netto = math:round(einzelpreis * menge, 100)

    sequence pos_json = sprintf(
        "{\"bestellung_id\":\"%s\",\"produkt_id\":\"%s\",\"menge\":%d,\"einzelpreis\":%.2f,\"zeilen_netto\":%.2f}",
        {best_id, prod_id, menge, einzelpreis, zeilen_netto}
    )
    sequence ins_res = jsondb:insert(db, "positionen", pos_json, pos_id)
    if ins_res[1] = 0 then
        return ins_res
    end if

    -- Denormalisierte Gesamtsumme auf der Bestellung nachführen (wie ein SQL-Trigger)
    sequence best_doc = parse_ok(b_check[2])
    atom alt_summe = json:get(best_doc, "gesamt_netto", 0.0)
    atom neu_summe = math:round(alt_summe + zeilen_netto, 100)
    sequence best_neu = sprintf(
        "{\"kunde_id\":\"%s\",\"datum\":\"%s\",\"status\":\"%s\",\"gesamt_netto\":%.2f}",
        {
            json:get(best_doc, "kunde_id", ""),
            json:get(best_doc, "datum", ""),
            json:get(best_doc, "status", "OFFEN"),
            neu_summe
        }
    )
    return jsondb:update(db, "bestellungen", best_id, best_neu)
end function

-- ON DELETE RESTRICT: Kunde darf nur gelöscht werden, wenn keine Bestellungen auf ihn verweisen
function delete_kunde_restrict(sequence db, sequence kunde_id)
    sequence refs = jsondb:find_by(db, "bestellungen", "kunde_id", kunde_id)
    if length(refs) > 0 then
        return {0, sprintf("ON DELETE RESTRICT: Kunde '%s' hat noch %d Bestellung(en).", {kunde_id, length(refs)})}
    end if
    return jsondb:delete(db, "kunden", kunde_id)
end function

-- ON DELETE CASCADE: Löscht eine Bestellung samt aller abhängigen Positionen über FK-Index
function delete_bestellung_cascade(sequence db, sequence best_id)
    sequence pos_rows = jsondb:find_by(db, "positionen", "bestellung_id", best_id)
    integer removed_pos = 0
    for i = 1 to length(pos_rows) do
        sequence r = jsondb:delete(db, "positionen", pos_rows[i][1])
        if r[1] = 1 then
            removed_pos += 1
        end if
    end for
    sequence del_b = jsondb:delete(db, "bestellungen", best_id)
    if del_b[1] = 0 then
        return del_b
    end if
    return {1, sprintf("Bestellung '%s' inkl. %d Position(en) kaskadierend gelöscht.", {best_id, removed_pos})}
end function

-- ==============================================================================
-- HAUPTPROGRAMM
-- ==============================================================================

puts(io:SCREEN, "=========================================================================\n")
puts(io:SCREEN, "  Euphorix 1.0 – Relationales ERP-/Shop-Demo mit std/jsondb.e\n")
puts(io:SCREEN, "  5 Collections · FK-Indizes · JOINs · GROUP BY · RESTRICT/CASCADE\n")
puts(io:SCREEN, "=========================================================================\n\n")

sequence db_path = "/tmp/euphorix_erp_relational.jdb"
if fs:file_exists(db_path) then
    fs:delete_file(db_path)
end if

-- ------------------------------------------------------------------------------
-- 1. Datenbank & Schema-Collections anlegen (analog CREATE TABLE ...)
-- ------------------------------------------------------------------------------
puts(io:SCREEN, "1. Erstelle Datenbank & 5 schema-validierte Collections...\n")
sequence db_res = jsondb:create_db(db_path)
assert_true("create_db", db_res[1] = 1)
sequence db = db_res[2]

sequence schema_kategorien =
    "{\"type\":\"object\",\"required\":[\"name\",\"mwst_satz\"]," &
    "\"properties\":{\"name\":{\"type\":\"string\",\"minLength\":2}," &
    "\"mwst_satz\":{\"type\":\"number\",\"minimum\":0,\"maximum\":30}}}"

sequence schema_produkte =
    "{\"type\":\"object\",\"required\":[\"sku\",\"name\",\"kategorie_id\",\"preis\",\"bestand\"]," &
    "\"properties\":{\"sku\":{\"type\":\"string\",\"minLength\":3}," &
    "\"name\":{\"type\":\"string\",\"minLength\":2}," &
    "\"kategorie_id\":{\"type\":\"string\"}," &
    "\"preis\":{\"type\":\"number\",\"minimum\":0.01}," &
    "\"bestand\":{\"type\":\"integer\",\"minimum\":0}}}"

sequence schema_kunden =
    "{\"type\":\"object\",\"required\":[\"name\",\"email\",\"status\",\"adresse\"]," &
    "\"properties\":{\"name\":{\"type\":\"string\",\"minLength\":2}," &
    "\"email\":{\"type\":\"string\",\"minLength\":5}," &
    "\"status\":{\"type\":\"string\",\"enum\":[\"VIP\",\"STANDARD\",\"NEU\"]}," &
    "\"adresse\":{\"type\":\"object\",\"required\":[\"stadt\",\"plz\"]}}}"

sequence schema_bestellungen =
    "{\"type\":\"object\",\"required\":[\"kunde_id\",\"datum\",\"status\",\"gesamt_netto\"]," &
    "\"properties\":{\"kunde_id\":{\"type\":\"string\"}," &
    "\"datum\":{\"type\":\"string\",\"minLength\":10}," &
    "\"status\":{\"type\":\"string\",\"enum\":[\"OFFEN\",\"BEZAHLT\",\"STORNIERT\"]}," &
    "\"gesamt_netto\":{\"type\":\"number\",\"minimum\":0}}}"

sequence schema_positionen =
    "{\"type\":\"object\",\"required\":[\"bestellung_id\",\"produkt_id\",\"menge\",\"einzelpreis\",\"zeilen_netto\"]," &
    "\"properties\":{\"bestellung_id\":{\"type\":\"string\"}," &
    "\"produkt_id\":{\"type\":\"string\"}," &
    "\"menge\":{\"type\":\"integer\",\"minimum\":1}," &
    "\"einzelpreis\":{\"type\":\"number\",\"minimum\":0}," &
    "\"zeilen_netto\":{\"type\":\"number\",\"minimum\":0}}}"

jsondb:create_collection(db, "kategorien",   schema_kategorien)
jsondb:create_collection(db, "produkte",     schema_produkte)
jsondb:create_collection(db, "kunden",       schema_kunden)
jsondb:create_collection(db, "bestellungen", schema_bestellungen)
jsondb:create_collection(db, "positionen",   schema_positionen)

sequence cols = jsondb:list_collections(db)
printf(io:SCREEN, "   ✓ %d Collections angelegt: ", {length(cols)})
for i = 1 to length(cols) do
    puts(io:SCREEN, cols[i])
    if i < length(cols) then puts(io:SCREEN, ", ") end if
end for
puts(io:SCREEN, "\n\n")

-- ------------------------------------------------------------------------------
-- 2. Sekundärindizes für Fachfelder & Foreign Keys (analog CREATE INDEX ...)
-- ------------------------------------------------------------------------------
puts(io:SCREEN, "2. Erstelle B-Tree-Sekundärindizes (inkl. Foreign-Key-Indizes)...\n")
jsondb:create_index(db, "produkte",     "kategorie_id")  -- FK-Index für JOIN produkte -> kategorien
jsondb:create_index(db, "produkte",     "preis")         -- Bereichs-Index (find_range)
jsondb:create_index(db, "produkte",     "sku")           -- Artikelnummer-Lookup
jsondb:create_index(db, "kunden",       "status")        -- Segment-Suche
jsondb:create_index(db, "kunden",       "adresse.stadt") -- Verschachtelter Pfad-Index!
jsondb:create_index(db, "bestellungen", "kunde_id")      -- FK-Index für 1:N kunden -> bestellungen
jsondb:create_index(db, "bestellungen", "status")        -- Status-Filter
jsondb:create_index(db, "bestellungen", "gesamt_netto")  -- Umsatz-Range-Index
jsondb:create_index(db, "positionen",   "bestellung_id") -- FK-Index für 1:N bestellungen -> positionen
jsondb:create_index(db, "positionen",   "produkt_id")    -- FK-Index für N:1 positionen -> produkte

printf(io:SCREEN, "   ✓ Indizes auf 'produkte'    : %d (%s, %s, %s)\n",
    {length(jsondb:list_indexes(db, "produkte")), "kategorie_id", "preis", "sku"})
printf(io:SCREEN, "   ✓ Indizes auf 'kunden'      : %d (%s, %s)\n",
    {length(jsondb:list_indexes(db, "kunden")), "status", "adresse.stadt"})
printf(io:SCREEN, "   ✓ Indizes auf 'bestellungen': %d (%s, %s, %s)\n",
    {length(jsondb:list_indexes(db, "bestellungen")), "kunde_id", "status", "gesamt_netto"})
printf(io:SCREEN, "   ✓ Indizes auf 'positionen'  : %d (%s, %s)\n\n",
    {length(jsondb:list_indexes(db, "positionen")), "bestellung_id", "produkt_id"})

-- ------------------------------------------------------------------------------
-- 3. Stammdaten & relationale Datensätze einfügen
-- ------------------------------------------------------------------------------
puts(io:SCREEN, "3. Befülle Kategorien, Produkte, Kunden, Bestellungen & Positionen...\n")

-- Kategorien (inkl. unterschiedliche MwSt.-Sätze: 19 % vs. 7 %)
jsondb:insert(db, "kategorien", "{\"name\":\"Hardware\",\"mwst_satz\":19}",        "CAT-HW")
jsondb:insert(db, "kategorien", "{\"name\":\"Software & Lizenzen\",\"mwst_satz\":19}", "CAT-SW")
jsondb:insert(db, "kategorien", "{\"name\":\"Fachbücher\",\"mwst_satz\":7}",       "CAT-BK")

-- Produkte mit FK auf kategorien
assert_true("P-101", insert_produkt_fk(db, "P-101",
    "{\"sku\":\"SRV-2500\",\"name\":\"Workstation Pro 64GB\",\"kategorie_id\":\"CAT-HW\",\"preis\":1890.00,\"bestand\":12}")[1] = 1)
assert_true("P-102", insert_produkt_fk(db, "P-102",
    "{\"sku\":\"MON-4K27\",\"name\":\"27-Zoll 4K Studio-Monitor\",\"kategorie_id\":\"CAT-HW\",\"preis\":449.00,\"bestand\":25}")[1] = 1)
assert_true("P-103", insert_produkt_fk(db, "P-103",
    "{\"sku\":\"KEY-MECH\",\"name\":\"Mechanische Tastatur DE\",\"kategorie_id\":\"CAT-HW\",\"preis\":129.00,\"bestand\":40}")[1] = 1)
assert_true("P-201", insert_produkt_fk(db, "P-201",
    "{\"sku\":\"LIC-EUX1\",\"name\":\"Euphorix Enterprise Support\",\"kategorie_id\":\"CAT-SW\",\"preis\":690.00,\"bestand\":999}")[1] = 1)
assert_true("P-301", insert_produkt_fk(db, "P-301",
    "{\"sku\":\"BK-ARCH1\",\"name\":\"Handbuch Systemarchitektur\",\"kategorie_id\":\"CAT-BK\",\"preis\":49.50,\"bestand\":80}")[1] = 1)

-- Kunden (inkl. K-04 ohne Bestellung für den LEFT JOIN-Nachweis!)
jsondb:insert(db, "kunden",
    "{\"name\":\"VS IT-Solutions\",\"email\":\"info@vs-it.de\",\"status\":\"VIP\",\"adresse\":{\"stadt\":\"Hameln\",\"plz\":\"31789\"}}", "K-01")
jsondb:insert(db, "kunden",
    "{\"name\":\"Weser Maschinenbau GmbH\",\"email\":\"einkauf@weser-mb.de\",\"status\":\"VIP\",\"adresse\":{\"stadt\":\"Hameln\",\"plz\":\"31785\"}}", "K-02")
jsondb:insert(db, "kunden",
    "{\"name\":\"Leine Softworks AG\",\"email\":\"order@leine-sw.de\",\"status\":\"STANDARD\",\"adresse\":{\"stadt\":\"Hannover\",\"plz\":\"30159\"}}", "K-03")
jsondb:insert(db, "kunden",
    "{\"name\":\"Elbe StartUp UG\",\"email\":\"hello@elbe-su.de\",\"status\":\"NEU\",\"adresse\":{\"stadt\":\"Hamburg\",\"plz\":\"20095\"}}", "K-04")

-- Bestellungen (1:N auf kunden)
assert_true("ORD-1001", insert_bestellung_fk(db, "ORD-1001",
    "{\"kunde_id\":\"K-01\",\"datum\":\"2026-11-15\",\"status\":\"BEZAHLT\",\"gesamt_netto\":0}")[1] = 1)
assert_true("ORD-1002", insert_bestellung_fk(db, "ORD-1002",
    "{\"kunde_id\":\"K-01\",\"datum\":\"2026-12-01\",\"status\":\"OFFEN\",\"gesamt_netto\":0}")[1] = 1)
assert_true("ORD-1003", insert_bestellung_fk(db, "ORD-1003",
    "{\"kunde_id\":\"K-02\",\"datum\":\"2026-12-03\",\"status\":\"BEZAHLT\",\"gesamt_netto\":0}")[1] = 1)
assert_true("ORD-1004", insert_bestellung_fk(db, "ORD-1004",
    "{\"kunde_id\":\"K-03\",\"datum\":\"2026-12-05\",\"status\":\"OFFEN\",\"gesamt_netto\":0}")[1] = 1)

-- Bestellpositionen (M:N zwischen bestellungen & produkte, aktualisiert gesamt_netto automatisch!)
assert_true("POS-1", insert_position_fk(db, "POS-1", "ORD-1001", "P-101", 1)[1] = 1) -- 1x Workstation (1890)
assert_true("POS-2", insert_position_fk(db, "POS-2", "ORD-1001", "P-102", 2)[1] = 1) -- 2x Monitor (898)
assert_true("POS-3", insert_position_fk(db, "POS-3", "ORD-1001", "P-301", 2)[1] = 1) -- 2x Fachbuch (99)
assert_true("POS-4", insert_position_fk(db, "POS-4", "ORD-1002", "P-201", 1)[1] = 1) -- 1x Enterprise Support (690)
assert_true("POS-5", insert_position_fk(db, "POS-5", "ORD-1003", "P-101", 2)[1] = 1) -- 2x Workstation (3780)
assert_true("POS-6", insert_position_fk(db, "POS-6", "ORD-1003", "P-103", 4)[1] = 1) -- 4x Tastatur (516)
assert_true("POS-7", insert_position_fk(db, "POS-7", "ORD-1004", "P-102", 1)[1] = 1) -- 1x Monitor (449)
assert_true("POS-8", insert_position_fk(db, "POS-8", "ORD-1004", "P-301", 1)[1] = 1) -- 1x Fachbuch (49.50)

printf(io:SCREEN, "   ✓ Daten geladen: %d Kategorien, %d Produkte, %d Kunden, %d Bestellungen, %d Positionen\n\n", {
    jsondb:count(db, "kategorien"), jsondb:count(db, "produkte"),
    jsondb:count(db, "kunden"), jsondb:count(db, "bestellungen"), jsondb:count(db, "positionen")
})

-- ------------------------------------------------------------------------------
-- 4. Foreign-Key- & Schema-Schutz testen
-- ------------------------------------------------------------------------------
puts(io:SCREEN, "4. Prüfe referenzielle Integrität & Schema-Schutz...\n")
sequence bad_fk = insert_bestellung_fk(db, "ORD-BAD",
    "{\"kunde_id\":\"K-9999\",\"datum\":\"2026-12-06\",\"status\":\"OFFEN\",\"gesamt_netto\":0}")
assert_true("FK reject", bad_fk[1] = 0)
puts(io:SCREEN, "   ✓ Ungültiger FK abgewehrt: " & bad_fk[2] & "\n")

sequence bad_restrict = delete_kunde_restrict(db, "K-01")
assert_true("RESTRICT reject", bad_restrict[1] = 0)
puts(io:SCREEN, "   ✓ Löschschutz aktiv     : " & bad_restrict[2] & "\n\n")

-- ------------------------------------------------------------------------------
-- 5. Indizierte Suchen: FK-Index, verschachtelter Pfad, Range & JSON-Schema
-- ------------------------------------------------------------------------------
puts(io:SCREEN, "5. Indizierte O(log N)-Abfragen & Bereichssuchen...\n")

sequence hw_prods = jsondb:find_by(db, "produkte", "kategorie_id", "CAT-HW")
assert_true("HW count", length(hw_prods) = 3)
printf(io:SCREEN, "   • FK-Index produkte[kategorie_id='CAT-HW']   : %d Treffer\n", {length(hw_prods)})

sequence hameln_k = jsondb:find_by(db, "kunden", "adresse.stadt", "Hameln")
assert_true("Hameln count", length(hameln_k) = 2)
printf(io:SCREEN, "   • Pfad-Index kunden[adresse.stadt='Hameln']  : %d Treffer\n", {length(hameln_k)})

sequence mid_prods = jsondb:find_range(db, "produkte", "preis", 100.0, 1000.0)
assert_true("Range count", length(mid_prods) = 3)
printf(io:SCREEN, "   • Range-Index produkte[preis 100..1000 €]    : %d Treffer\n", {length(mid_prods)})

sequence big_paid_schema =
    "{\"type\":\"object\",\"required\":[\"status\",\"gesamt_netto\"]," &
    "\"properties\":{\"status\":{\"const\":\"BEZAHLT\"},\"gesamt_netto\":{\"minimum\":1000}}}"
sequence big_paid = jsondb:find_by_schema(db, "bestellungen", big_paid_schema)
assert_true("Schema filter count", length(big_paid) = 2)
printf(io:SCREEN, "   • Schema-Filter bestellungen[BEZAHLT >= 1000]: %d Treffer\n\n", {length(big_paid)})

-- ------------------------------------------------------------------------------
-- 6. Multi-Table INNER JOIN (analog SQL: bestellungen JOIN kunden JOIN positionen JOIN produkte JOIN kategorien)
-- ------------------------------------------------------------------------------
puts(io:SCREEN, "6. Multi-Collection INNER JOIN: Detailrechnung für Bestellung 'ORD-1001'\n")
sequence ord_get = jsondb:get(db, "bestellungen", "ORD-1001")
sequence ord_doc = parse_ok(ord_get[2])
sequence k_get   = jsondb:get(db, "kunden", json:get(ord_doc, "kunde_id", ""))
sequence k_doc   = parse_ok(k_get[2])

printf(io:SCREEN, "   Bestellung: ORD-1001 | Datum: %s | Status: %s\n",
    {json:get(ord_doc, "datum", ""), json:get(ord_doc, "status", "")})
printf(io:SCREEN, "   Kunde     : %s (%s %s)\n",
    {json:get(k_doc, "name", ""), json:get(k_doc, "adresse.plz", ""), json:get(k_doc, "adresse.stadt", "")})
puts(io:SCREEN, "   ---------------------------------------------------------------------\n")
puts(io:SCREEN, "   Pos    | Produkt                     | Kat.       | Mge |   Netto | MwSt\n")
puts(io:SCREEN, "   ---------------------------------------------------------------------\n")

sequence ord_pos = jsondb:find_by(db, "positionen", "bestellung_id", "ORD-1001")
atom sum_netto = 0.0
atom sum_mwst  = 0.0
for i = 1 to length(ord_pos) do
    sequence pdoc   = parse_ok(ord_pos[i][2])
    sequence pr_get = jsondb:get(db, "produkte", json:get(pdoc, "produkt_id", ""))
    sequence pr_doc = parse_ok(pr_get[2])
    sequence kt_get = jsondb:get(db, "kategorien", json:get(pr_doc, "kategorie_id", ""))
    sequence kt_doc = parse_ok(kt_get[2])

    atom z_netto = json:get(pdoc, "zeilen_netto", 0.0)
    atom mwst_p  = json:get(kt_doc, "mwst_satz", 19.0)
    atom z_mwst  = math:round(z_netto * mwst_p / 100.0, 100)
    sum_netto += z_netto
    sum_mwst  += z_mwst

    printf(io:SCREEN, "   %-6s | %-27s | %-10s | %3d | %7.2f | %2.0f%%\n", {
        ord_pos[i][1], json:get(pr_doc, "name", ""), json:get(kt_doc, "name", ""),
        json:get(pdoc, "menge", 0), z_netto, mwst_p
    })
end for
puts(io:SCREEN, "   ---------------------------------------------------------------------\n")
printf(io:SCREEN, "   Summe Netto: %8.2f € | MwSt: %7.2f € | Brutto: %8.2f €\n\n",
    {sum_netto, sum_mwst, sum_netto + sum_mwst})
assert_true("ORD-1001 netto", math:abs(sum_netto - 2887.0) < 0.01)

-- ------------------------------------------------------------------------------
-- 7. LEFT JOIN + GROUP BY (analog SQL: kunden LEFT JOIN bestellungen GROUP BY kunde)
-- ------------------------------------------------------------------------------
puts(io:SCREEN, "7. LEFT JOIN + GROUP BY: Umsatz & Bestellungen pro Kunde (inkl. 0-Bestellungen)\n")
puts(io:SCREEN, "   Kunde                     | Stadt    | Status   | Anz |  Umsatz Netto\n")
puts(io:SCREEN, "   ---------------------------------------------------------------------\n")
sequence all_kunden = jsondb:find_all(db, "kunden")
for i = 1 to length(all_kunden) do
    sequence kid  = all_kunden[i][1]
    sequence kdoc = parse_ok(all_kunden[i][2])
    -- FK-Index-Lookup in O(log N) statt Full-Table-Scan!
    sequence k_orders = jsondb:find_by(db, "bestellungen", "kunde_id", kid)
    atom k_umsatz = 0.0
    for j = 1 to length(k_orders) do
        sequence bdoc = parse_ok(k_orders[j][2])
        k_umsatz += json:get(bdoc, "gesamt_netto", 0.0)
    end for
    printf(io:SCREEN, "   %-25s | %-8s | %-8s | %3d | %11.2f €\n", {
        json:get(kdoc, "name", ""), json:get(kdoc, "adresse.stadt", ""),
        json:get(kdoc, "status", ""), length(k_orders), k_umsatz
    })
end for
puts(io:SCREEN, "\n")

-- ------------------------------------------------------------------------------
-- 8. Kategorie-Auswertung (JOIN kategorien <- produkte <- positionen + GROUP BY)
-- ------------------------------------------------------------------------------
puts(io:SCREEN, "8. Kategorie-Auswertung (3-Ebenen-FK-JOIN: kategorien -> produkte -> positionen)\n")
sequence all_kats = jsondb:find_all(db, "kategorien")
for i = 1 to length(all_kats) do
    sequence kat_id   = all_kats[i][1]
    sequence kat_doc  = parse_ok(all_kats[i][2])
    sequence kat_prod = jsondb:find_by(db, "produkte", "kategorie_id", kat_id)
    integer stk_sum = 0
    atom    rev_sum = 0.0
    for p = 1 to length(kat_prod) do
        sequence p_positions = jsondb:find_by(db, "positionen", "produkt_id", kat_prod[p][1])
        for x = 1 to length(p_positions) do
            sequence xdoc = parse_ok(p_positions[x][2])
            stk_sum += json:get(xdoc, "menge", 0)
            rev_sum += json:get(xdoc, "zeilen_netto", 0.0)
        end for
    end for
    printf(io:SCREEN, "   • %-22s: %2d Produkte | %2d Stück verkauft | %9.2f € Netto\n", {
        json:get(kat_doc, "name", ""), length(kat_prod), stk_sum, rev_sum
    })
end for
puts(io:SCREEN, "\n")

-- ------------------------------------------------------------------------------
-- 9. Live-UPDATE + B-Tree-Index-Konsistenz + ON DELETE CASCADE
-- ------------------------------------------------------------------------------
puts(io:SCREEN, "9. Live-UPDATE (Status OFFEN -> BEZAHLT) & ON DELETE CASCADE...\n")
assert_true("offen vor Update = 2", length(jsondb:find_by(db, "bestellungen", "status", "OFFEN")) = 2)

sequence o2_doc = parse_ok(jsondb:get(db, "bestellungen", "ORD-1002")[2])
sequence o2_paid = sprintf(
    "{\"kunde_id\":\"%s\",\"datum\":\"%s\",\"status\":\"BEZAHLT\",\"gesamt_netto\":%.2f}",
    {json:get(o2_doc, "kunde_id", ""), json:get(o2_doc, "datum", ""), json:get(o2_doc, "gesamt_netto", 0.0)}
)
assert_true("update ORD-1002", jsondb:update(db, "bestellungen", "ORD-1002", o2_paid)[1] = 1)
assert_true("offen nach Update = 1",   length(jsondb:find_by(db, "bestellungen", "status", "OFFEN")) = 1)
assert_true("bezahlt nach Update = 3", length(jsondb:find_by(db, "bestellungen", "status", "BEZAHLT")) = 3)
puts(io:SCREEN, "   ✓ ORD-1002 aktualisiert -> Sekundärindex 'status' sofort konsistent (OFFEN=1, BEZAHLT=3)\n")

sequence casc_res = delete_bestellung_cascade(db, "ORD-1004")
assert_true("cascade delete", casc_res[1] = 1)
assert_true("positionen nach cascade = 6", jsondb:count(db, "positionen") = 6)
puts(io:SCREEN, "   ✓ " & casc_res[2] & "\n")

-- Kunde K-03 hat jetzt keine Bestellungen mehr -> RESTRICT erlaubt nun Löschen!
sequence del_k3 = delete_kunde_restrict(db, "K-03")
assert_true("delete K-03 ok", del_k3[1] = 1)
puts(io:SCREEN, "   ✓ Kunde 'K-03' ohne offene Bestellungen sauber gelöscht (RESTRICT erfüllt)\n\n")

-- ------------------------------------------------------------------------------
-- 10. Persistenz-Test (close_db -> open_db)
-- ------------------------------------------------------------------------------
puts(io:SCREEN, "10. Persistenz-Test (Datenbank schließen & neu öffnen)...\n")
jsondb:close_db(db)

sequence reopen = jsondb:open_db(db_path)
assert_true("reopen_db", reopen[1] = 1)
sequence db2 = reopen[2]
assert_true("persist kunden = 3",       jsondb:count(db2, "kunden") = 3)
assert_true("persist bestellungen = 3", jsondb:count(db2, "bestellungen") = 3)
assert_true("persist positionen = 6",   jsondb:count(db2, "positionen") = 6)
assert_true("persist index bezahlt = 3", length(jsondb:find_by(db2, "bestellungen", "status", "BEZAHLT")) = 3)
puts(io:SCREEN, "   ✓ Alle Collections, Relationen & Sekundärindizes nach Neustart vollständig erhalten!\n\n")

-- Aufräumen
jsondb:close_db(db2)
fs:delete_file(db_path)
fs:delete_file(db_path & "-wal")
fs:delete_file(db_path & "-shm")

puts(io:SCREEN, "=========================================================================\n")
puts(io:SCREEN, "  ✓ Relationales JSONDB-Demo (17_jsondb_relational_demo.ex) BESTANDEN!\n")
puts(io:SCREEN, "=========================================================================\n")
