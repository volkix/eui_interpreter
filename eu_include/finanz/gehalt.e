-- =============================================================================
-- Modul: finanz/gehalt.e
-- Euphorix Finanzrechner Suite (Clean-Room): Gehalt, Lohn & Arbeit
-- Brutto-Netto, Stundenlohn, Teilzeit, Midijob/Minijob, Pendlerpauschale,
-- Fahrradleasing, Arbeitslosengeld I, Kurzarbeitergeld, Krankengeld, Arbeitszeit
-- =============================================================================

include std/math.e
include finanz/steuern.e

public constant
    SV_BBG_RENTE_MONAT       = 8450.0,
    SV_BBG_KRANKEN_MONAT     = 5812.50,
    SV_RV_GESAMT_PCT         = 18.6,
    SV_AV_GESAMT_PCT         = 2.6,
    SV_KV_ALLGEMEIN_PCT      = 14.6,
    SV_KV_ZUSATZ_STANDARD    = 2.9,
    SV_PV_BASIS_PCT          = 3.6,
    SV_PV_KINDERLOS_AN_PCT   = 0.6,
    SV_PV_KINDERABSCHLAG_PCT = 0.25,
    SV_MINIJOB_GRENZE        = 603.0,
    SV_MIDIJOB_OBERGRENZE    = 2000.0,
    SV_MIDIJOB_FAKTOR_F      = 0.6619,
    SV_MINDESTLOHN_STUNDE    = 13.90,
    SV_WK_PAUSCHBETRAG       = 1230.0,
    SV_ENTLASTUNG_ALLEINERZ  = 4260.0,
    SV_SONDERAUSGABEN_PAUSCH = 36.0,
    SV_PENDLER_SATZ_KM       = 0.38

function runde_cent_g(atom wert)
    return floor(wert * 100.0 + 0.5) / 100.0
end function

-- 1. Brutto-Netto-Gehaltsrechner (Lohnsteuer + SV 2026)
-- Rückgabe: {brutto_m, netto_m, netto_j, lst_m, soli_m, kist_m, steuern_m,
--            rv_an, av_an, kv_an, pv_an, sv_an_gesamt, ag_gesamtkosten_m}
public function calc_brutto_netto(atom monatsbrutto, integer steuerklasse = 1,
                                  atom kirchensteuer_satz = 0.0,
                                  atom kv_zusatzbeitrag = SV_KV_ZUSATZ_STANDARD,
                                  integer kinder_anzahl = 0,
                                  integer ueber_23 = 1,
                                  integer jahr = 2026)
    atom brutto_m = monatsbrutto
    if brutto_m < 0 then brutto_m = 0.0 end if
    atom brutto_j = brutto_m * 12.0

    atom rv_basis = brutto_m
    if rv_basis > SV_BBG_RENTE_MONAT then rv_basis = SV_BBG_RENTE_MONAT end if
    atom kv_basis = brutto_m
    if kv_basis > SV_BBG_KRANKEN_MONAT then kv_basis = SV_BBG_KRANKEN_MONAT end if

    atom zusatz = kv_zusatzbeitrag
    if zusatz < 0 then zusatz = 0.0 end if

    atom rv_an = runde_cent_g(rv_basis * (SV_RV_GESAMT_PCT / 200.0))
    atom av_an = runde_cent_g(rv_basis * (SV_AV_GESAMT_PCT / 200.0))
    atom kv_an = runde_cent_g(kv_basis * ((SV_KV_ALLGEMEIN_PCT + zusatz) / 200.0))

    atom pv_an_satz = SV_PV_BASIS_PCT / 2.0
    if kinder_anzahl <= 0 and ueber_23 != 0 then
        pv_an_satz = pv_an_satz + SV_PV_KINDERLOS_AN_PCT
    elsif kinder_anzahl >= 2 then
        integer rabatt_kinder = kinder_anzahl
        if rabatt_kinder > 5 then rabatt_kinder = 5 end if
        rabatt_kinder = rabatt_kinder - 1
        pv_an_satz = pv_an_satz - rabatt_kinder * SV_PV_KINDERABSCHLAG_PCT
        if pv_an_satz < 0.8 then pv_an_satz = 0.8 end if
    end if
    atom pv_an = runde_cent_g(kv_basis * (pv_an_satz / 100.0))
    atom sv_an_gesamt = runde_cent_g(rv_an + av_an + kv_an + pv_an)

    atom wk_abzug = SV_WK_PAUSCHBETRAG
    atom sa_abzug = SV_SONDERAUSGABEN_PAUSCH
    if steuerklasse = 6 then
        wk_abzug = 0.0
        sa_abzug = 0.0
    end if
    atom alleinerz = 0.0
    if steuerklasse = 2 then
        alleinerz = SV_ENTLASTUNG_ALLEINERZ
    end if
    atom vorsorge_jahr = (rv_an + kv_an + pv_an) * 12.0
    atom zve_jahr = brutto_j - wk_abzug - alleinerz - sa_abzug - vorsorge_jahr
    if zve_jahr < 0 then zve_jahr = 0.0 end if

    atom grundfreibetrag = 12348.0
    if jahr = 2025 then grundfreibetrag = 12084.0
    elsif jahr >= 2027 then grundfreibetrag = 12564.0
    end if

    atom jahres_lst = 0.0
    if steuerklasse = 3 then
        jahres_lst = calc_grundtarif(zve_jahr / 2.0, jahr) * 2.0
    elsif steuerklasse = 5 or steuerklasse = 6 then
        jahres_lst = calc_grundtarif(zve_jahr + grundfreibetrag, jahr)
    else
        jahres_lst = calc_grundtarif(zve_jahr, jahr)
    end if

    integer soli_split = 1
    if steuerklasse = 3 then soli_split = 2 end if
    atom jahres_soli = calc_soli(jahres_lst, jahr, soli_split)
    atom kist_satz = kirchensteuer_satz
    if kist_satz < 0 then kist_satz = 0.0 end if
    atom jahres_kist = runde_cent_g(jahres_lst * (kist_satz / 100.0))

    atom lst_m = runde_cent_g(jahres_lst / 12.0)
    atom soli_m = runde_cent_g(jahres_soli / 12.0)
    atom kist_m = runde_cent_g(jahres_kist / 12.0)
    atom steuern_m = runde_cent_g(lst_m + soli_m + kist_m)

    atom netto_m = runde_cent_g(brutto_m - steuern_m - sv_an_gesamt)
    if netto_m < 0 then netto_m = 0.0 end if

    atom ag_sv = runde_cent_g(
        rv_basis * ((SV_RV_GESAMT_PCT + SV_AV_GESAMT_PCT) / 200.0) +
        kv_basis * ((SV_KV_ALLGEMEIN_PCT + zusatz + SV_PV_BASIS_PCT) / 200.0)
    )
    atom ag_gesamt = runde_cent_g(brutto_m + ag_sv)

    return {brutto_m, netto_m, runde_cent_g(netto_m * 12.0),
            lst_m, soli_m, kist_m, steuern_m,
            rv_an, av_an, kv_an, pv_an, sv_an_gesamt, ag_gesamt}
end function

-- 2. Stundenlohn- & Monatsgehaltsrechner (13/3-Formel)
public function calc_stundenlohn(atom monatsgehalt, atom wochenstunden)
    if wochenstunden <= 0 then return 0.0 end if
    atom stunden_monat = wochenstunden * (13.0 / 3.0)
    return monatsgehalt / stunden_monat
end function

public function calc_monatsgehalt(atom stundenlohn, atom wochenstunden)
    return stundenlohn * wochenstunden * (13.0 / 3.0)
end function

-- Rückgabe: {monatsstunden, stundenlohn_brutto, jahresbrutto, ueber_mindestlohn}
public function calc_stundenlohn_detail(atom monatsgehalt, atom wochenstunden)
    atom std = wochenstunden
    if std < 0.1 then std = 0.1 end if
    atom stunden_monat = std * (13.0 / 3.0)
    atom stundenlohn = monatsgehalt / stunden_monat
    integer ok = 0
    if stundenlohn >= SV_MINDESTLOHN_STUNDE then ok = 1 end if
    return {runde_cent_g(stunden_monat), runde_cent_g(stundenlohn), runde_cent_g(monatsgehalt * 12.0), ok}
end function

-- 3. Teilzeitrechner
public function calc_teilzeit(atom vollzeit_gehalt, atom vollzeit_stunden, atom teilzeit_stunden)
    if vollzeit_stunden <= 0 then return 0.0 end if
    return vollzeit_gehalt * (teilzeit_stunden / vollzeit_stunden)
end function

-- Rückgabe: {arbeitszeit_pct, vollzeit_netto, teilzeit_brutto, teilzeit_netto, netto_differenz, netto_erhalt_pct}
public function calc_teilzeit_detail(atom vollzeit_brutto, atom vollzeit_stunden, atom teilzeit_stunden,
                                     integer steuerklasse = 1, atom kirchensteuer_satz = 0.0)
    atom quote = 0.0
    if vollzeit_stunden > 0 then
        quote = teilzeit_stunden / vollzeit_stunden
        if quote < 0 then quote = 0.0 end if
        if quote > 1.5 then quote = 1.5 end if
    end if
    atom tz_brutto = runde_cent_g(vollzeit_brutto * quote)
    sequence vz = calc_brutto_netto(vollzeit_brutto, steuerklasse, kirchensteuer_satz)
    sequence tz = calc_brutto_netto(tz_brutto, steuerklasse, kirchensteuer_satz)
    atom vz_netto = vz[2]
    atom tz_netto = tz[2]
    atom erhalt_pct = 0.0
    if vz_netto > 0 then erhalt_pct = (tz_netto / vz_netto) * 100.0 end if
    return {quote * 100.0, vz_netto, tz_brutto, tz_netto, runde_cent_g(vz_netto - tz_netto), erhalt_pct}
end function

-- 4. Übergangsbereich / Midijob (603,01 € – 2.000,00 €)
public function calc_uebergangsbereich(atom brutto, atom faktor_f = SV_MIDIJOB_FAKTOR_F)
    atom b = brutto
    if b < 0 then b = 0.0 end if
    atom untergrenze = SV_MINIJOB_GRENZE
    atom obergrenze = SV_MIDIJOB_OBERGRENZE
    if b <= untergrenze then
        return {0.0, b}
    elsif b <= obergrenze then
        atom an_bemessung = (obergrenze / (obergrenze - untergrenze)) * (b - untergrenze)
        atom an_anteil = runde_cent_g(an_bemessung * 0.205)
        return {an_anteil, runde_cent_g(b - an_anteil)}
    else
        atom an_anteil = runde_cent_g(b * 0.205)
        return {an_anteil, runde_cent_g(b - an_anteil)}
    end if
end function

-- Rückgabe: {im_uebergangsbereich, an_bemessung, gesamt_bemessung, an_beitrag, ersparnis_monat, netto_schaetzung}
public function calc_midijob_detail(atom monatsbrutto)
    atom b = monatsbrutto
    if b < 0 then b = 0.0 end if
    atom u = SV_MINIJOB_GRENZE
    atom o = SV_MIDIJOB_OBERGRENZE
    atom f = SV_MIDIJOB_FAKTOR_F
    atom vollsatz = 0.205

    if b > u and b <= o then
        atom gesamt_bbg = f * u + ((o / (o - u)) - (u / (o - u)) * f) * (b - u)
        atom an_bbg = (o / (o - u)) * (b - u)
        atom an_beitrag = runde_cent_g(an_bbg * vollsatz)
        atom regulaer = runde_cent_g(b * vollsatz)
        atom ersparnis = runde_cent_g(regulaer - an_beitrag)
        if ersparnis < 0 then ersparnis = 0.0 end if
        return {1, runde_cent_g(an_bbg), runde_cent_g(gesamt_bbg), an_beitrag, ersparnis, runde_cent_g(b - an_beitrag)}
    end if
    atom an_reg = runde_cent_g(b * vollsatz)
    return {0, runde_cent_g(b), runde_cent_g(b), an_reg, 0.0, runde_cent_g(b - an_reg)}
end function

-- 5. Minijob-Rechner (Gewerbe & Privathaushalt)
-- Rückgabe: {innerhalb_grenze, an_rv_abzug, an_netto, ag_abgaben, ag_gesamtkosten}
public function calc_minijob(atom monatsbrutto, integer privathaushalt = 0, integer rv_befreiung = 0)
    atom b = monatsbrutto
    if b < 0 then b = 0.0 end if
    integer ok = 0
    if b <= SV_MINIJOB_GRENZE then ok = 1 end if

    atom an_rv = 0.0
    if rv_befreiung = 0 then
        if privathaushalt != 0 then
            an_rv = runde_cent_g(b * 0.136)
        else
            an_rv = runde_cent_g(b * 0.036)
        end if
    end if
    atom an_netto = runde_cent_g(b - an_rv)

    atom ag_kv = 0.0
    atom ag_rv = 0.0
    atom ag_umlagen = 0.0
    if privathaushalt != 0 then
        ag_kv = runde_cent_g(b * 0.05)
        ag_rv = runde_cent_g(b * 0.05)
        ag_umlagen = runde_cent_g(b * 0.0294)
    else
        ag_kv = runde_cent_g(b * 0.13)
        ag_rv = runde_cent_g(b * 0.15)
        ag_umlagen = runde_cent_g(b * 0.0114)
    end if
    atom ag_pauschsteuer = runde_cent_g(b * 0.02)
    atom ag_abgaben = runde_cent_g(ag_kv + ag_rv + ag_pauschsteuer + ag_umlagen)
    return {ok, an_rv, an_netto, ag_abgaben, runde_cent_g(b + ag_abgaben)}
end function

-- 6. Pendlerpauschale (Entfernungspauschale 0,38 €/km ab 2026)
public function calc_pendlerpauschale(atom einfache_entfernung_km, integer arbeitstage = 220)
    atom km = floor(einfache_entfernung_km)
    if km < 0 then km = 0.0 end if
    integer tage = arbeitstage
    if tage < 0 then tage = 0 end if
    atom abzug_tag = runde_cent_g(km * SV_PENDLER_SATZ_KM)
    atom jahr_gesamt = runde_cent_g(km * tage * SV_PENDLER_SATZ_KM)
    return {abzug_tag, jahr_gesamt}
end function

-- Rückgabe: {jahrespauschale, wk_pauschbetrag, ueberschuss}
public function calc_pendlerpauschale_detail(atom einfache_entfernung_km, integer arbeitstage = 220)
    sequence res = calc_pendlerpauschale(einfache_entfernung_km, arbeitstage)
    atom jahr = res[2]
    atom ueberschuss = runde_cent_g(jahr - SV_WK_PAUSCHBETRAG)
    if ueberschuss < 0 then ueberschuss = 0.0 end if
    return {jahr, SV_WK_PAUSCHBETRAG, ueberschuss}
end function

-- 7. Fahrradleasing / Dienstrad (0,25 %-Regel)
public function calc_fahrradleasing(atom uvp_fahrrad, atom monatsrate_leasing, atom steuersatz_prozent = 35.0)
    atom uvp = uvp_fahrrad
    if uvp < 0 then uvp = 0.0 end if
    atom rate = monatsrate_leasing
    if rate < 0 then rate = 0.0 end if
    atom satz = steuersatz_prozent
    if satz < 0 then satz = 0.0 end if
    if satz > 50.0 then satz = 50.0 end if

    atom geviertelt = floor((uvp * 0.25) / 100.0) * 100.0
    atom vorteil = runde_cent_g(geviertelt * 0.01)
    atom steuer_ersparnis = runde_cent_g(rate * (satz / 100.0))
    atom netto_aufwand = runde_cent_g((rate - steuer_ersparnis) + (vorteil * (satz / 100.0)))
    if netto_aufwand < 0 then netto_aufwand = 0.0 end if
    return {vorteil, steuer_ersparnis, netto_aufwand}
end function

-- Rückgabe: {geldwerter_vorteil, netto_monat, gesamt_36_monate, ersparnis_vs_barkauf}
public function calc_fahrradleasing_detail(atom uvp_fahrrad, atom monatsrate_leasing, atom steuersatz_prozent = 35.0)
    sequence kern = calc_fahrradleasing(uvp_fahrrad, monatsrate_leasing, steuersatz_prozent)
    atom gesamt_36 = runde_cent_g(kern[3] * 36.0)
    atom ersparnis = runde_cent_g(uvp_fahrrad - gesamt_36)
    if ersparnis < 0 then ersparnis = 0.0 end if
    return {kern[1], kern[3], gesamt_36, ersparnis}
end function

-- 8. Arbeitslosengeld I (SGB III)
-- Rückgabe: {gedeckeltes_brutto, leistungsentgelt, leistungssatz_pct, alg_monat, alg_tag}
public function calc_alg1(atom monatsbrutto, integer steuerklasse = 1, integer mit_kind = 0)
    atom gedeckelt = monatsbrutto
    if gedeckelt < 0 then gedeckelt = 0.0 end if
    if gedeckelt > SV_BBG_RENTE_MONAT then gedeckelt = SV_BBG_RENTE_MONAT end if

    sequence bn = calc_brutto_netto(gedeckelt, steuerklasse, 0.0)
    atom leistungsentgelt = bn[2]
    atom satz_pct = 60.0
    if mit_kind != 0 then satz_pct = 67.0 end if
    atom alg_m = runde_cent_g(leistungsentgelt * (satz_pct / 100.0))
    atom alg_tag = runde_cent_g(alg_m / 30.0)
    return {gedeckelt, leistungsentgelt, satz_pct, alg_m, alg_tag}
end function

-- 9. Kurzarbeitergeld (SGB III)
-- Rückgabe: {soll_netto, ist_netto, kug_monat, gesamt_netto, netto_verlust}
public function calc_kurzarbeitergeld(atom soll_brutto, atom ist_brutto, integer steuerklasse = 1, integer mit_kind = 0)
    atom soll = soll_brutto
    if soll < 0 then soll = 0.0 end if
    atom ist = ist_brutto
    if ist < 0 then ist = 0.0 end if
    if ist > soll then ist = soll end if

    atom soll_netto = calc_brutto_netto(soll, steuerklasse, 0.0)[2]
    atom ist_netto = calc_brutto_netto(ist, steuerklasse, 0.0)[2]
    atom differenz = soll_netto - ist_netto
    if differenz < 0 then differenz = 0.0 end if

    atom satz_pct = 60.0
    if mit_kind != 0 then satz_pct = 67.0 end if
    atom kug = runde_cent_g(differenz * (satz_pct / 100.0))
    atom gesamt = runde_cent_g(ist_netto + kug)
    return {soll_netto, ist_netto, kug, gesamt, runde_cent_g(soll_netto - gesamt)}
end function

-- 10. Krankengeld (§ 47 SGB V)
-- Rückgabe: {brutto_krankengeld, sv_abzug, netto_monat, netto_tag}
public function calc_krankengeld(atom monatsbrutto)
    atom gedeckelt = monatsbrutto
    if gedeckelt < 0 then gedeckelt = 0.0 end if
    if gedeckelt > SV_BBG_KRANKEN_MONAT then gedeckelt = SV_BBG_KRANKEN_MONAT end if

    atom netto_reg = calc_brutto_netto(gedeckelt, 1, 0.0)[2]
    atom kg_70 = gedeckelt * 0.70
    atom kg_90 = netto_reg * 0.90
    atom brutto_kg = kg_70
    if kg_90 < brutto_kg then brutto_kg = kg_90 end if
    brutto_kg = runde_cent_g(brutto_kg)

    atom sv_abzug = runde_cent_g(brutto_kg * 0.124)
    atom netto_m = runde_cent_g(brutto_kg - sv_abzug)
    return {brutto_kg, sv_abzug, netto_m, runde_cent_g(netto_m / 30.0)}
end function

-- 11. Arbeitszeit- & Pausenrechner (§ 4 ArbZG)
-- Rückgabe: {anwesenheit_std, netto_std, netto_min, mindestpause_min, pause_konform}
public function calc_arbeitszeit(atom start_stunde, atom ende_stunde, atom pause_minuten)
    atom start_min = start_stunde * 60.0
    atom ende_min = ende_stunde * 60.0
    atom roh_min = ende_min - start_min
    if roh_min < 0 then roh_min = roh_min + 24.0 * 60.0 end if
    atom pause = pause_minuten
    if pause < 0 then pause = 0.0 end if

    atom netto_min = roh_min - pause
    if netto_min < 0 then netto_min = 0.0 end if

    integer mindestpause = 0
    if netto_min > 9.0 * 60.0 then
        mindestpause = 45
    elsif netto_min > 6.0 * 60.0 then
        mindestpause = 30
    end if
    integer konform = 0
    if pause >= mindestpause then konform = 1 end if

    return {runde_cent_g(roh_min / 60.0), runde_cent_g(netto_min / 60.0), netto_min, mindestpause, konform}
end function
