-- =============================================================================
-- Modul: finanz/wohnen_energie.e
-- Euphorix Finanzrechner Suite (Clean-Room): Wohnen, Immobilien & Energie
-- Wärmepumpe, Photovoltaik, Stromkosten, Kaufnebenkosten, Mieten vs. Kaufen
-- =============================================================================

include std/math.e
include finanz/steuern.e
include finanz/kredit.e

function runde_cent_w(atom wert)
    return floor(wert * 100.0 + 0.5) / 100.0
end function

-- 1. Wärmepumpen-Wirtschaftlichkeitsrechner
-- Rückgabe: {nettokosten, kosten_bisher, wp_strom_kwh, kosten_wp, jahresersparnis, amortisation_jahre}
public function calc_waermepumpe(atom gas_oel_verbrauch_kwh, atom brennstoffpreis_cent,
                                 atom strompreis_cent, atom jaz,
                                 atom anschaffungspreis, atom foerderung_prozent)
    atom foerd = foerderung_prozent
    if foerd < 0 then foerd = 0.0 end if
    if foerd > 70.0 then foerd = 70.0 end if

    atom preis = anschaffungspreis
    if preis < 0 then preis = 0.0 end if
    atom verbrauch = gas_oel_verbrauch_kwh
    if verbrauch < 0 then verbrauch = 0.0 end if

    atom nettokosten = runde_cent_w(preis * (1.0 - foerd / 100.0))
    atom kosten_bisher = runde_cent_w(verbrauch * (brennstoffpreis_cent / 100.0))
    atom wp_strom_kwh = 0.0
    if jaz > 0 then
        wp_strom_kwh = verbrauch / jaz
    end if
    atom kosten_wp = runde_cent_w(wp_strom_kwh * (strompreis_cent / 100.0))
    atom jahresersparnis = runde_cent_w(kosten_bisher - kosten_wp)
    atom amortisation = 0.0
    if jahresersparnis > 0 then
        amortisation = nettokosten / jahresersparnis
    end if

    return {nettokosten, kosten_bisher, floor(wp_strom_kwh + 0.5), kosten_wp, jahresersparnis, amortisation}
end function

-- 2. Photovoltaik- & Solaranlagenrechner
-- Rückgabe: {jahresertrag_kwh, eigenverbrauch_kwh, einspeisung_kwh, strom_ersparnis, einspeise_erloes, jahresvorteil}
public function calc_photovoltaik(atom kwp_leistung, atom sonnenstunden_jahr, atom strompreis_cent,
                                  atom einspeise_cent, atom eigenverbrauch_prozent)
    atom kwp = kwp_leistung
    if kwp < 0 then kwp = 0.0 end if
    atom ertrag = kwp * sonnenstunden_jahr
    atom ev_pct = eigenverbrauch_prozent
    if ev_pct < 0 then ev_pct = 0.0 end if
    if ev_pct > 100.0 then ev_pct = 100.0 end if

    atom eigenverbrauch = ertrag * (ev_pct / 100.0)
    atom einspeisung = ertrag - eigenverbrauch
    atom ersparnis = runde_cent_w(eigenverbrauch * (strompreis_cent / 100.0))
    atom erloes = runde_cent_w(einspeisung * (einspeise_cent / 100.0))
    atom vorteil = runde_cent_w(ersparnis + erloes)
    return {floor(ertrag + 0.5), floor(eigenverbrauch + 0.5), floor(einspeisung + 0.5), ersparnis, erloes, vorteil}
end function

-- Erweiterte Photovoltaik-Berechnung inkl. Amortisationszeit
-- Rückgabe: {jahresertrag_kwh, strom_ersparnis, einspeise_erloes, jahresvorteil, amortisation_jahre}
public function calc_photovoltaik_detail(atom kwp_leistung, atom sonnenstunden_jahr, atom strompreis_cent,
                                         atom einspeise_cent, atom eigenverbrauch_prozent, atom investitionskosten)
    sequence kern = calc_photovoltaik(kwp_leistung, sonnenstunden_jahr, strompreis_cent, einspeise_cent, eigenverbrauch_prozent)
    atom amort = 0.0
    if kern[6] > 0 and investitionskosten > 0 then
        amort = investitionskosten / kern[6]
    end if
    return {kern[1], kern[4], kern[5], kern[6], amort}
end function

-- 3. Stromkostenrechner (Tarif & Einzelgerät)
public function calc_stromkosten(atom kwh_jahr, atom arbeitspreis_cent, atom grundpreis_euro_monat)
    atom arbeit = runde_cent_w(kwh_jahr * (arbeitspreis_cent / 100.0))
    atom grund = runde_cent_w(grundpreis_euro_monat * 12.0)
    atom gesamt = runde_cent_w(arbeit + grund)
    return {gesamt, runde_cent_w(gesamt / 12.0), arbeit, grund}
end function

-- Geräte-Stromkosten nach Leistung (Watt) & täglicher Laufzeit
-- Rückgabe: {tag_kwh, jahr_kwh, kosten_monat, kosten_jahr}
public function calc_geraet_stromkosten(atom leistung_watt, atom stunden_pro_tag, atom strompreis_cent)
    atom watt = leistung_watt
    if watt < 0 then watt = 0.0 end if
    atom std = stunden_pro_tag
    if std < 0 then std = 0.0 end if
    if std > 24.0 then std = 24.0 end if
    atom preis_eur = strompreis_cent / 100.0
    if preis_eur < 0 then preis_eur = 0.0 end if

    atom tag_kwh = (watt * std) / 1000.0
    atom jahr_kwh = tag_kwh * 365.0
    atom kosten_jahr = runde_cent_w(jahr_kwh * preis_eur)
    atom kosten_monat = runde_cent_w(kosten_jahr / 12.0)
    return {runde_cent_w(tag_kwh), runde_cent_w(jahr_kwh), kosten_monat, kosten_jahr}
end function

-- 4. Kaufnebenkostenrechner für Immobilien (Grunderwerbsteuer, Notar, Grundbuch, Makler)
-- Rückgabe: {grunderwerbsteuer, grest_satz_pct, notarkosten, grundbuchkosten, maklerkosten, nebenkosten_gesamt, nebenkosten_pct, gesamtkosten}
public function calc_kaufnebenkosten(atom kaufpreis, sequence bundesland_code = "NI",
                                     atom makler_prozent = 3.57, integer mit_grundschuld = 1)
    atom preis = kaufpreis
    if preis < 0 then preis = 0.0 end if
    atom grest_satz = get_grunderwerbsteuer_satz(bundesland_code)
    atom grest = calc_grunderwerbsteuer(preis, grest_satz)

    atom notar_satz = 0.011
    atom grundbuch_satz = 0.0035
    if mit_grundschuld != 0 then
        notar_satz = 0.015
        grundbuch_satz = 0.005
    end if
    atom notar = runde_cent_w(preis * notar_satz)
    atom grundbuch = runde_cent_w(preis * grundbuch_satz)
    atom makler_p = makler_prozent
    if makler_p < 0 then makler_p = 0.0 end if
    atom makler = runde_cent_w(preis * (makler_p / 100.0))

    atom nebenkosten = runde_cent_w(grest + notar + grundbuch + makler)
    atom nk_pct = 0.0
    if preis > 0 then nk_pct = (nebenkosten / preis) * 100.0 end if
    return {grest, grest_satz, notar, grundbuch, makler, nebenkosten, nk_pct, runde_cent_w(preis + nebenkosten)}
end function

-- 5. Mieten oder Kaufen (Kompakt & Vollvergleich inkl. Darlehen & Instandhaltung)
public function calc_mieten_kaufen(atom kaltmiete, atom mietsteigerung_prozent, atom kaufpreis,
                                   atom kaufnebenkosten_prozent, integer jahre)
    atom gesamt_miete = 0.0
    atom m = kaltmiete * 12.0
    for j = 1 to jahre do
        gesamt_miete = gesamt_miete + m
        m = m * (1.0 + mietsteigerung_prozent / 100.0)
    end for
    atom kauf_gesamt = kaufpreis * (1.0 + kaufnebenkosten_prozent / 100.0)
    return {runde_cent_w(gesamt_miete), runde_cent_w(kauf_gesamt)}
end function

-- Rückgabe: {gesamtmiete, end_kaltmiete, darlehensbedarf, monatsrate_kredit, kauf_gesamtabfluss, kostendifferenz}
public function calc_mieten_kaufen_detail(atom kaltmiete, atom mietsteigerung_prozent, atom kaufpreis,
                                          atom kaufnebenkosten_prozent, atom eigenkapital,
                                          atom darlehenszins_prozent, integer jahre)
    integer n = jahre
    if n < 1 then n = 1 end if
    if n > 50 then n = 50 end if

    atom miete_aktuell = kaltmiete
    if miete_aktuell < 0 then miete_aktuell = 0.0 end if
    atom steigerung = mietsteigerung_prozent
    if steigerung < 0 then steigerung = 0.0 end if

    atom gesamt_miete = 0.0
    for j = 1 to n do
        gesamt_miete = gesamt_miete + miete_aktuell * 12.0
        miete_aktuell = miete_aktuell * (1.0 + steigerung / 100.0)
    end for

    atom kauf_basis = kaufpreis
    if kauf_basis < 0 then kauf_basis = 0.0 end if
    atom nk_pct = kaufnebenkosten_prozent
    if nk_pct < 0 then nk_pct = 0.0 end if
    atom ek = eigenkapital
    if ek < 0 then ek = 0.0 end if

    atom gesamterwerb = kauf_basis * (1.0 + nk_pct / 100.0)
    atom darlehen = gesamterwerb - ek
    if darlehen < 0 then darlehen = 0.0 end if

    sequence kredit = calc_kredit(darlehen, n * 12, darlehenszins_prozent, 1)
    atom instandhaltung = kauf_basis * 0.01 * n
    atom kauf_abfluss = runde_cent_w(ek + kredit[2] + instandhaltung)
    atom diff = runde_cent_w(kauf_abfluss - gesamt_miete)
    return {runde_cent_w(gesamt_miete), runde_cent_w(miete_aktuell), runde_cent_w(darlehen),
            runde_cent_w(kredit[1]), kauf_abfluss, diff}
end function
