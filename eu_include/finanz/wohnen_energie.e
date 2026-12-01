-- =============================================================================
-- Modul: finanz/wohnen_energie.e
-- Euphorix Finanzrechner Suite: Wohnen & Energie
-- Wärmepumpe, Solaranlage / PV, Stromkosten, Mieten vs. Kaufen
-- =============================================================================

include std/math.e

-- 1. Wärmepumpen-Rechner (waermepumpe.html)
-- Vergleich bisherige Heizkosten (Gas/Öl) mit Wärmepumpe (JAZ, Strompreis, Ersparnis, Amortisation)
public function calc_waermepumpe(atom gas_oel_verbrauch_kwh, atom brennstoffpreis_cent, atom strompreis_cent, atom jaz, atom anschaffungspreis, atom foerderung_prozent)
    if foerderung_prozent > 70.0 then foerderung_prozent = 70.0 end if
    atom nettokosten = anschaffungspreis * (1.0 - foerderung_prozent / 100.0)
    
    atom kosten_bisher = gas_oel_verbrauch_kwh * (brennstoffpreis_cent / 100.0)
    atom wp_strom_kwh = 0.0
    if jaz > 0 then
        wp_strom_kwh = gas_oel_verbrauch_kwh / jaz
    end if
    atom kosten_wp = wp_strom_kwh * (strompreis_cent / 100.0)
    atom jahresersparnis = kosten_bisher - kosten_wp
    
    atom amortisation_jahre = 0.0
    if jahresersparnis > 0 then
        amortisation_jahre = nettokosten / jahresersparnis
    end if
    
    return {nettokosten, kosten_bisher, wp_strom_kwh, kosten_wp, jahresersparnis, amortisation_jahre}
end function

-- 2. Solaranlagen- & Photovoltaik-Rechner (solarrechner.html)
-- Berechnung Jahresertrag, Eigenverbrauchsersparnis, Einspeisevergütung
public function calc_photovoltaik(atom kwp_leistung, atom sonnenstunden_jahr, atom strompreis_cent, atom einspeise_cent, atom eigenverbrauch_prozent)
    -- Typischer Ertrag in D: ca. 900 - 1050 kWh pro kWp
    atom jahresertrag_kwh = kwp_leistung * (sonnenstunden_jahr * 0.95)
    atom eigenverbrauch_kwh = jahresertrag_kwh * (eigenverbrauch_prozent / 100.0)
    atom einspeisung_kwh = jahresertrag_kwh - eigenverbrauch_kwh
    
    atom ersparnis_strombezug = eigenverbrauch_kwh * (strompreis_cent / 100.0)
    atom erloes_einspeisung = einspeisung_kwh * (einspeise_cent / 100.0)
    atom jahresvorteil = ersparnis_strombezug + erloes_einspeisung
    
    return {jahresertrag_kwh, eigenverbrauch_kwh, einspeisung_kwh, ersparnis_strombezug, erloes_einspeisung, jahresvorteil}
end function

-- 3. Stromkostenrechner (stromkostenrechner.html)
public function calc_stromkosten(atom kwh_jahr, atom arbeitspreis_cent, atom grundpreis_euro_monat)
    atom arbeit_euro = kwh_jahr * (arbeitspreis_cent / 100.0)
    atom grund_jahr = grundpreis_euro_monat * 12.0
    atom gesamt_jahr = arbeit_euro + grund_jahr
    atom monatsabschlag = gesamt_jahr / 12.0
    return {gesamt_jahr, monatsabschlag, arbeit_euro, grund_jahr}
end function

-- 4. Mieten oder Kaufen (mieten-oder-kaufen.html)
public function calc_mieten_kaufen(atom kaltmiete, atom mietsteigerung_prozent, atom kaufpreis, atom kaufnebenkosten_prozent, integer jahre)
    atom gesamt_miete = 0.0
    atom m = kaltmiete * 12.0
    for y = 1 to jahre do
        gesamt_miete = gesamt_miete + m
        m = m * (1.0 + mietsteigerung_prozent / 100.0)
    end for
    
    atom kauf_gesamt = kaufpreis * (1.0 + kaufnebenkosten_prozent / 100.0)
    return {gesamt_miete, kauf_gesamt}
end function
