-- =============================================================================
-- Modul: finanz/gehalt.e
-- Euphorix Finanzrechner Suite: Gehalt & Lohn
-- Gehalt, Stundenlohn, Teilzeit, Minijob/Gleitzone, Pendlerpauschale, Fahrradleasing
-- =============================================================================

include std/math.e

-- 1. Stundenlohnrechner (stundenlohnrechner.html)
-- Gesetzliche Formel: Monatsgehalt = Wochenstunden * 13 / 3 * Stundenlohn = Stunden * 4.33333 * Stundenlohn
public function calc_stundenlohn(atom monatsgehalt, atom wochenstunden)
    if wochenstunden <= 0 then return 0.0 end if
    atom stunden_pro_monat = wochenstunden * (13.0 / 3.0)
    atom stundenlohn = monatsgehalt / stunden_pro_monat
    return stundenlohn
end function

public function calc_monatsgehalt(atom stundenlohn, atom wochenstunden)
    atom stunden_pro_monat = wochenstunden * (13.0 / 3.0)
    return stundenlohn * stunden_pro_monat
end function

-- 2. Teilzeitrechner (teilzeitrechner.html)
public function calc_teilzeit(atom vollzeit_gehalt, atom vollzeit_stunden, atom teilzeit_stunden)
    if vollzeit_stunden <= 0 then return 0.0 end if
    atom teilzeit_gehalt = vollzeit_gehalt * (teilzeit_stunden / vollzeit_stunden)
    return teilzeit_gehalt
end function

-- 3. Minijob und Übergangsbereich / Gleitzone (minijob.html, gleitzonenrechner.html)
-- Minijob-Grenze: 538 € (bzw. 556 € ab 2025/2026 je nach Mindestlohn)
-- Übergangsbereich bis 2.000 € mit Faktor F
public function calc_uebergangsbereich(atom brutto, atom faktor_f = 0.6865)
    if brutto <= 538.0 then
        -- Minijob: Keine AN-Sozialabgaben
        return {0.0, brutto}
    elsif brutto <= 2000.0 then
        -- Reduzierte Beitragsbemessungsgrundlage
        -- Formel: BBG = F * 538 + ((2000 / (2000 - 538)) - (538 / (2000 - 538)) * F) * (brutto - 538)
        atom bbg = faktor_f * 538.0 + (1.367989 - 0.367989 * faktor_f) * (brutto - 538.0)
        atom an_anteil = bbg * 0.20 -- ca. 20% Sozialabgaben
        atom netto_vor_steuer = brutto - an_anteil
        return {an_anteil, netto_vor_steuer}
    else
        atom an_anteil = brutto * 0.20
        return {an_anteil, brutto - an_anteil}
    end if
end function

-- 4. Pendlerpauschale (pendlerpauschale.html)
-- 30 Cent für die ersten 20 km, 38 Cent ab dem 21. km
public function calc_pendlerpauschale(atom einfache_entfernung_km, integer arbeitstage = 220)
    atom abzug_tag = 0.0
    if einfache_entfernung_km <= 20.0 then
        abzug_tag = einfache_entfernung_km * 0.30
    else
        abzug_tag = (20.0 * 0.30) + ((einfache_entfernung_km - 20.0) * 0.38)
    end if
    atom werbungskosten_jahr = abzug_tag * arbeitstage
    return {abzug_tag, werbungskosten_jahr}
end function

-- 5. Fahrradleasing / Dienstrad (fahrradleasing.html)
-- Gehaltsumwandlung: Leasingrate wird vom Brutto abgezogen, 0.25% des UVP geldwerter Vorteil
public function calc_fahrradleasing(atom uvp_fahrrad, atom monatsrate_leasing, atom steuersatz_prozent = 35.0)
    atom geldwerter_vorteil = (uvp_fahrrad * 0.25) / 100.0 -- 0.25% des UVP
    atom brutto_abzug = monatsrate_leasing
    atom steuer_ersparnis = brutto_abzug * (steuersatz_prozent / 100.0)
    atom netto_aufwand = (brutto_abzug - steuer_ersparnis) + (geldwerter_vorteil * (steuersatz_prozent / 100.0))
    return {geldwerter_vorteil, steuer_ersparnis, netto_aufwand}
end function
