-- =============================================================================
-- Modul: finanz/rente.e
-- Euphorix Finanzrechner Suite: Rente & Altersvorsorge
-- Gesetzliche Rente, Rentenwert, Vorzeitiger Ruhestand/Abschläge, Rentenbesteuerung,
-- Bürgergeld / Grundsicherung
-- =============================================================================

include std/math.e

-- Aktueller Rentenwert (bundeseinheitlich 39,32 € Stand 2024/2025/2026)
public constant RENTENWERT_AKTUELL = 39.32

-- 1. Gesetzlicher Rentenrechner (rentenrechner.html)
-- Formel: Monatsrente = EP * ZF * RAF * aRW
public function calc_rente(atom entgeltpunkte, atom zugangsfaktor = 1.0, atom rentenartfaktor = 1.0, atom rentenwert = RENTENWERT_AKTUELL)
    atom bruttorente = entgeltpunkte * zugangsfaktor * rentenartfaktor * rentenwert
    
    -- Abzüge KVdR (ca. 7,3% + halber Zusatzbeitrag ca. 1,1% = 8,4%) + PV (ca. 4,0%)
    atom kv_pv_abzug = bruttorente * 0.124
    atom nettorente = bruttorente - kv_pv_abzug
    
    return {bruttorente, kv_pv_abzug, nettorente}
end function

-- 2. Rente mit Abschlägen / Vorzeitiger Eintritt (rente_mit_63.html, rentenverlust.html)
-- 0,3 % Abschlag pro vorzeitigem Monat (max. 14,4 % bei 48 Monaten)
public function calc_rentenabschlag(atom entgeltpunkte, integer monate_vorzeitig)
    atom prozent_abschlag = monate_vorzeitig * 0.3
    if prozent_abschlag > 18.0 then prozent_abschlag = 18.0 end if
    atom zugangsfaktor = 1.0 - (prozent_abschlag / 100.0)
    
    sequence r_regulaer = calc_rente(entgeltpunkte, 1.0)
    sequence r_mit_abschlag = calc_rente(entgeltpunkte, zugangsfaktor)
    atom lebenslanger_monatsverlust = r_regulaer[1] - r_mit_abschlag[1]
    
    return {r_regulaer[1], r_mit_abschlag[1], prozent_abschlag, lebenslanger_monatsverlust}
end function

-- 3. Rentenbesteuerung (rentenbesteuerung.html)
-- Besteuerungsanteil nach Renteneintrittsjahr
public function calc_rentensteuer_anteil(integer renteneintritt_jahr)
    atom anteil_prozent = 0.0
    if renteneintritt_jahr <= 2005 then
        anteil_prozent = 50.0
    elsif renteneintritt_jahr <= 2020 then
        anteil_prozent = 50.0 + (renteneintritt_jahr - 2005) * 2.0
    elsif renteneintritt_jahr <= 2040 then
        -- Wachstumschancengesetz: ab 2023 nur noch +0,5% pro Jahr
        anteil_prozent = 80.0 + (renteneintritt_jahr - 2020) * 0.5
    else
        anteil_prozent = 100.0
    end if
    if anteil_prozent > 100.0 then anteil_prozent = 100.0 end if
    return anteil_prozent
end function

-- 4. Bürgergeld / Grundsicherung (buergergeld.html, grundsicherung.html)
-- Regelbedarfsstufen: Alleinstehend (563 €), Partner (506 €), Kind bis 5 (357 €), 6-13 (390 €), 14-17 (471 €)
public function calc_buergergeld(integer anzahl_erwachsene, integer anzahl_kinder, atom kosten_unterkunft_kalt, atom heizkosten)
    atom regelbedarf = 0.0
    if anzahl_erwachsene = 1 then
        regelbedarf = 563.0
    elsif anzahl_erwachsene >= 2 then
        regelbedarf = anzahl_erwachsene * 506.0
    end if
    regelbedarf = regelbedarf + (anzahl_kinder * 390.0) -- Durchschnitt Kinder
    
    atom kdu = kosten_unterkunft_kalt + heizkosten
    atom gesamtanspruch = regelbedarf + kdu
    return {regelbedarf, kdu, gesamtanspruch}
end function
