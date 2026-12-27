-- =============================================================================
-- Euphorix Tutorial - Kapitel 0: Spracheinstieg in 5 Minuten
-- Behandelt: Grundtypen, Sequenzen & Slicing, Copy-on-Write, Vektor-Arithmetik,
--            Funktionen, Namespaces, switch, ifdef & try/catch/finally/throw
-- Ausführen mit: ./euphorix tutorial/00_einstieg_sprache.ex
-- =============================================================================

include std/text.e as txt

puts(1, "=====================================================================\n")
puts(1, "  KAPITEL 0: Euphorix Spracheinstieg (OpenEuphoria-Syntax & v1.2)\n")
puts(1, "=====================================================================\n\n")

-- -----------------------------------------------------------------------------
-- 1. Die 4 Grundtypen: integer, atom, sequence, object
-- Keine Klassen-Hierarchien, kein Boilerplate: Alles besteht aus Zahlen oder
-- beliebig verschachtelbaren Sequenzen (Listen/Strings/Tabellen).
-- -----------------------------------------------------------------------------
puts(1, "--- 1. Grundtypen & 1-basierte Indizierung ---\n")
integer anzahl  = 42                  -- Schneller Ganzzahltyp
atom    preis   = 19.95               -- 64-Bit Fließkommazahl (IEEE-754)
sequence stadt  = "München"           -- Strings sind Sequenzen aus Zeichen
sequence preise = {10.0, 25.5, 49.0, 99.9}
object  flex    = "kann alles sein"   -- Dynamischer Obertyp (Atom oder Sequenz)

printf(1, "Anzahl=%d | Preis=%.2f € | Stadt=%s\n", {anzahl, preis, stadt})
-- Wichtig: Indizes beginnen bei 1; `$` steht für die Länge der Sequenz!
printf(1, "Erster Preis: %.2f | Letzter Preis ($): %.2f | Mitte [2..$-1]: %d Elemente\n\n", {
    preise[1], preise[$], length(preise[2..$-1])
})


-- -----------------------------------------------------------------------------
-- 2. Wertsemantik mit Copy-on-Write (CoW) & Vektor-Arithmetik
-- Zuweisungen teilen intern Speicher (O(1)), Änderungen kopieren erst bei Bedarf.
-- Rechenoperatoren wirken automatisch elementweise auf ganze Sequenzen!
-- -----------------------------------------------------------------------------
puts(1, "--- 2. Copy-on-Write & Vektor-Arithmetik ---\n")
sequence netto  = {100.0, 200.0, 500.0}
sequence kopie  = netto               -- O(1), kein teures Deep-Copy
kopie[1] = 999.0                      -- Erst hier greift Copy-on-Write

printf(1, "Original netto[1]: %.2f (unverändert!) | kopie[1]: %.2f\n", {netto[1], kopie[1]})

sequence brutto = netto * 1.19        -- Automatische Vektor-Multiplikation!
printf(1, "Netto {100, 200, 500} * 1.19 -> Brutto: {%.2f, %.2f, %.2f}\n\n", {
    brutto[1], brutto[2], brutto[3]
})


-- -----------------------------------------------------------------------------
-- 3. Funktionen, Default-Parameter, switch & Namespaces
-- -----------------------------------------------------------------------------
puts(1, "--- 3. Funktionen, switch & Namespaces ---\n")

function rabatt_betrag(atom summe, sequence kundengruppe = "standard")
    atom satz = 0.0
    switch txt:lower(kundengruppe) do
        case "vip" then
            satz = 0.15
        case "partner", "reseller" then
            satz = 0.10
        case else
            satz = 0.02
    end switch
    return summe * satz
end function

printf(1, "Rabatt Standard (1000 €): %.2f €\n", {rabatt_betrag(1000.0)})
printf(1, "Rabatt VIP      (1000 €): %.2f €\n", {rabatt_betrag(1000.0, "VIP")})
printf(1, "Rabatt Partner  (1000 €): %.2f €\n\n", {rabatt_betrag(1000.0, "partner")})


-- -----------------------------------------------------------------------------
-- 4. Bedingte Kompilierung (ifdef) & Strukturierte Exceptions (try/catch/finally)
-- Seit Euphorix 1.2 fängt try/catch sowohl eigene throw()-Werte als auch
-- VM-Laufzeitfehler (z. B. Division durch 0 oder Index-Überlauf) sauber ab.
-- -----------------------------------------------------------------------------
puts(1, "--- 4. ifdef & Exceptions (try / catch / finally / throw) ---\n")

ifdef LINUX then
    puts(1, "Plattform via ifdef: Linux\n")
elsifdef WINDOWS then
    puts(1, "Plattform via ifdef: Windows\n")
elsedef
    puts(1, "Plattform via ifdef: Sonstige\n")
end ifdef

function teile_sicher(atom a, atom b)
    if b = 0 then
        throw({"ERR_DIV_ZERO", "Division durch Null ist nicht erlaubt!"})
    end if
    return a / b
end function

integer aufgeraeumt = 0
try
    atom x = teile_sicher(100, 0)
    printf(1, "Unreachable: %.2f\n", {x})
catch err
    printf(1, "Gefangene Exception: [%s] %s\n", {err[1], err[2]})
finally
    aufgeraeumt = 1
end try
printf(1, "finally-Block garantiert ausgeführt: %d (1 = Ja)\n", {aufgeraeumt})
