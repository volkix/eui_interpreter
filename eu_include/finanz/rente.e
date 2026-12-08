-- =============================================================================
-- Modul: finanz/rente.e
-- Euphorix Finanzrechner Suite (Clean-Room): Rente, Familie & Soziales
-- Gesetzliche Rente, Abschläge, Rentenbesteuerung, Rentenlücke,
-- Elterngeld (BEEG), Kindergeld, Bürgergeld (SGB II), Pfändungsfreigrenze (ZPO)
-- =============================================================================

include std/math.e

-- Bundeseinheitlicher Rentenwert & Kindergeld (Stand 2026)
public constant
    RENTENWERT_AKTUELL = 42.52,
    KINDERGELD_MONAT   = 259.0

function runde_cent_r(atom wert)
    return floor(wert * 100.0 + 0.5) / 100.0
end function

-- 1. Gesetzliche Rente (Rentenformel: EP * ZF * RAF * aRW)
-- Rückgabe: {bruttorente, kv_pv_abzug, nettorente}
public function calc_rente(atom entgeltpunkte, atom zugangsfaktor = 1.0, atom rentenartfaktor = 1.0, atom rentenwert = RENTENWERT_AKTUELL)
    atom ep = entgeltpunkte
    if ep < 0 then ep = 0.0 end if
    atom rw = rentenwert
    if rw < 0 then rw = 0.0 end if

    atom bruttorente = runde_cent_r(ep * zugangsfaktor * rentenartfaktor * rw)
    atom kv_pv_abzug = runde_cent_r(bruttorente * 0.124)
    atom nettorente = runde_cent_r(bruttorente - kv_pv_abzug)
    return {bruttorente, kv_pv_abzug, nettorente}
end function

-- 2. Vorzeitiger Renteneintritt / Abschläge (0,3 % pro Monat, max. 14,4 % bei 48 Monaten)
-- Rückgabe: {regulaer_brutto, mit_abschlag_brutto, abschlag_pct, monatsverlust}
public function calc_rentenabschlag(atom entgeltpunkte, integer monate_vorzeitig)
    integer monate = monate_vorzeitig
    if monate < 0 then monate = 0 end if
    if monate > 48 then monate = 48 end if
    atom abschlag_pct = monate * 0.3
    atom zugangsfaktor = 1.0 - (abschlag_pct / 100.0)

    sequence reg = calc_rente(entgeltpunkte, 1.0)
    sequence frueh = calc_rente(entgeltpunkte, zugangsfaktor)
    return {reg[1], frueh[1], abschlag_pct, runde_cent_r(reg[1] - frueh[1])}
end function

-- Detail-Rentenberechnung inkl. Abschlag & Jahresrente
-- Rückgabe: {abschlag_pct, bruttorente, kv_pv_abzug, nettorente_vor_steuer, jahres_brutto}
public function calc_rente_detail(atom entgeltpunkte, integer monate_vorzeitig = 0, atom rentenwert = RENTENWERT_AKTUELL)
    integer monate = monate_vorzeitig
    if monate < 0 then monate = 0 end if
    if monate > 48 then monate = 48 end if
    atom abschlag_pct = monate * 0.3
    atom zf = 1.0 - (abschlag_pct / 100.0)
    sequence r = calc_rente(entgeltpunkte, zf, 1.0, rentenwert)
    return {abschlag_pct, r[1], r[2], r[3], runde_cent_r(r[1] * 12.0)}
end function

-- 3. Rentenbesteuerung: Besteuerungsanteil nach Renteneintrittsjahr (§ 22 EStG)
public function calc_rentensteuer_anteil(integer renteneintritt_jahr)
    atom anteil = 0.0
    if renteneintritt_jahr <= 2005 then
        anteil = 50.0
    elsif renteneintritt_jahr <= 2020 then
        anteil = 50.0 + (renteneintritt_jahr - 2005) * 2.0
    elsif renteneintritt_jahr <= 2058 then
        anteil = 80.0 + (renteneintritt_jahr - 2020) * 0.5
    else
        anteil = 100.0
    end if
    if anteil > 100.0 then anteil = 100.0 end if
    return anteil
end function

-- 4. Rentenlückenrechner (nominal & inflationsbereinigt)
-- Rückgabe: {nominale_luecke, reale_rente_heute, inflationsbereinigte_luecke}
public function calc_rentenluecke(atom aktuelles_netto, atom erwartete_nettorente, atom jahre_bis_rente, atom inflation_pct = 2.0)
    atom nom_luecke = aktuelles_netto - erwartete_nettorente
    if nom_luecke < 0 then nom_luecke = 0.0 end if
    atom n = jahre_bis_rente
    if n < 0 then n = 0.0 end if
    atom inf = inflation_pct / 100.0
    if inf < 0 then inf = 0.0 end if

    atom faktor = power(1.0 + inf, n)
    atom reale_rente = runde_cent_r(erwartete_nettorente / faktor)
    atom reale_luecke = aktuelles_netto - reale_rente
    if reale_luecke < 0 then reale_luecke = 0.0 end if
    return {runde_cent_r(nom_luecke), reale_rente, runde_cent_r(reale_luecke)}
end function

-- 5. Elterngeldrechner (BEEG: Basiselterngeld & ElterngeldPlus + Geschwisterbonus)
-- Rückgabe: {ersatzrate_pct, auszahlung_monat, summe_basiszeitraum}
public function calc_elterngeld(atom monatsnetto_vorher, integer elterngeld_plus = 0, integer geschwisterbonus = 0)
    atom netto = monatsnetto_vorher
    if netto < 0 then netto = 0.0 end if

    atom quote = 0.65
    if netto < 1000.0 then
        quote = 0.67 + ((1000.0 - netto) / 2.0) * 0.001
        if quote > 1.0 then quote = 1.0 end if
    elsif netto <= 1200.0 then
        quote = 0.67
    elsif netto < 1240.0 then
        quote = 0.67 - ((netto - 1200.0) / 2.0) * 0.001
    end if

    atom basis = netto * quote
    if basis < 300.0 then basis = 300.0 end if
    if basis > 1800.0 then basis = 1800.0 end if

    if geschwisterbonus != 0 then
        atom bonus = basis * 0.10
        if bonus < 75.0 then bonus = 75.0 end if
        basis = basis + bonus
    end if

    atom monatlich = runde_cent_r(basis)
    integer monate = 12
    if elterngeld_plus != 0 then
        monatlich = runde_cent_r(basis / 2.0)
        monate = 24
    end if
    return {quote * 100.0, monatlich, runde_cent_r(monatlich * monate)}
end function

-- 6. Kindergeldrechner (2026: 259 € pro Kind)
-- Rückgabe: {monatlich, jaehrlich, satz_pro_kind}
public function calc_kindergeld(integer anzahl_kinder)
    integer n = anzahl_kinder
    if n < 0 then n = 0 end if
    atom m = n * KINDERGELD_MONAT
    return {m, m * 12.0, KINDERGELD_MONAT}
end function

-- 7. Bürgergeld / Grundsicherung (SGB II)
-- Rückgabe: {regelbedarf, kosten_unterkunft, gesamtanspruch}
public function calc_buergergeld(integer anzahl_erwachsene, integer anzahl_kinder, atom kaltmiete, atom heizkosten)
    atom regelbedarf = 0.0
    if anzahl_erwachsene = 1 then
        regelbedarf = 563.0
    elsif anzahl_erwachsene >= 2 then
        regelbedarf = anzahl_erwachsene * 506.0
    end if
    if anzahl_kinder > 0 then
        regelbedarf = regelbedarf + anzahl_kinder * 390.0
    end if
    atom kdu = kaltmiete + heizkosten
    if kdu < 0 then kdu = 0.0 end if
    return {regelbedarf, kdu, regelbedarf + kdu}
end function

-- Erweiterter Bürgergeldrechner nach Altersstufen und Einkommen
-- Rückgabe: {regelbedarf, kdu, gesamtbedarf, auszahlungsanspruch}
public function calc_buergergeld_detail(integer erwachsene, integer kinder_0_5, integer kinder_6_13,
                                        integer kinder_14_17, atom kaltmiete, atom heizkosten,
                                        atom anrechenbares_einkommen = 0.0)
    integer erw = erwachsene
    if erw < 1 then erw = 1 end if
    atom erw_bedarf = 563.0
    if erw >= 2 then erw_bedarf = erw * 506.0 end if

    atom k_bedarf = 0.0
    if kinder_0_5 > 0 then k_bedarf = k_bedarf + kinder_0_5 * 357.0 end if
    if kinder_6_13 > 0 then k_bedarf = k_bedarf + kinder_6_13 * 390.0 end if
    if kinder_14_17 > 0 then k_bedarf = k_bedarf + kinder_14_17 * 471.0 end if

    atom regelbedarf = runde_cent_r(erw_bedarf + k_bedarf)
    atom kdu = runde_cent_r(kaltmiete + heizkosten)
    if kdu < 0 then kdu = 0.0 end if
    atom gesamt = runde_cent_r(regelbedarf + kdu)
    atom eink = anrechenbares_einkommen
    if eink < 0 then eink = 0.0 end if
    atom anspruch = runde_cent_r(gesamt - eink)
    if anspruch < 0 then anspruch = 0.0 end if
    return {regelbedarf, kdu, gesamt, anspruch}
end function

-- 8. Pfändungsfreigrenzenrechner (§ 850c ZPO)
-- Rückgabe: {freigrenze, pfaendbarer_betrag, unpfaendbares_netto}
public function calc_pfaendung(atom monatsnetto, integer unterhaltspflichten = 0)
    atom netto = monatsnetto
    if netto < 0 then netto = 0.0 end if
    integer pflichten = unterhaltspflichten
    if pflichten < 0 then pflichten = 0 end if
    if pflichten > 5 then pflichten = 5 end if

    atom freigrenze = 1555.00
    if pflichten = 1 then
        freigrenze = 1555.00 + 585.23
    elsif pflichten >= 2 then
        freigrenze = 1555.00 + pflichten * 326.04
    end if
    atom obergrenze = 4766.99

    if netto <= freigrenze then
        return {runde_cent_r(freigrenze), 0.0, runde_cent_r(netto)}
    end if

    sequence anteile = {0.70, 0.50, 0.40, 0.30, 0.20, 0.10}
    atom mittel_obergrenze = netto
    if mittel_obergrenze > obergrenze then mittel_obergrenze = obergrenze end if
    atom mittel_pfaendbar = (mittel_obergrenze - freigrenze) * anteile[pflichten + 1]
    atom spitzen_pfaendbar = netto - obergrenze
    if spitzen_pfaendbar < 0 then spitzen_pfaendbar = 0.0 end if

    atom pfaendbar = runde_cent_r(mittel_pfaendbar + spitzen_pfaendbar)
    return {runde_cent_r(freigrenze), pfaendbar, runde_cent_r(netto - pfaendbar)}
end function
