-- =============================================================================
-- Modul: finanz/steuern.e
-- Euphorix Finanzrechner Suite: Steuern & Abgaben
-- ESt 2025/2026/2027 (§ 32a EStG), Soli, KiSt, Abfindung (§ 34), Firmenwagen,
-- Gewerbesteuer, Grunderwerbsteuer
-- =============================================================================

include std/math.e

-- 1. Einkommensteuertarif (§ 32a EStG) für Jahre 2025, 2026, 2027
public function calc_grundtarif(atom zve, integer jahr = 2026)
    atom x = floor(zve)
    atom steuer = 0.0
    
    if jahr = 2025 then
        atom gf = 12084.0
        if x <= gf then
            steuer = 0.0
        elsif x < 17443.0 then
            atom y = (x - gf) / 10000.0
            steuer = (932.18 * y + 1400.0) * y
        elsif x < 68480.0 then
            atom z = (x - 17443.0) / 10000.0
            steuer = (176.64 * z + 2397.0) * z + 1015.42
        elsif x < 277826.0 then
            steuer = x * 0.42 - 10632.78
        else
            steuer = x * 0.45 - 18967.56
        end if
    elsif jahr = 2026 then
        atom gf = 12348.0
        if x <= gf then
            steuer = 0.0
        elsif x < 17799.0 then
            atom y = (x - gf) / 10000.0
            steuer = (914.51 * y + 1400.0) * y
        elsif x < 69879.0 then
            atom z = (x - 17799.0) / 10000.0
            steuer = (173.10 * z + 2397.0) * z + 1034.87
        elsif x < 277826.0 then
            steuer = x * 0.42 - 11135.63
        else
            steuer = x * 0.45 - 19470.38
        end if
    else -- 2027
        atom gf = 12564.0
        if x <= gf then
            steuer = 0.0
        elsif x < 17799.0 then
            atom y = (x - gf) / 10000.0
            steuer = (952.24 * y + 1400.0) * y
        elsif x < 70600.0 then
            atom z = (x - 17799.0) / 10000.0
            steuer = (170.74 * z + 2397.0) * z + 993.86
        elsif x < 249999.0 then
            steuer = x * 0.42 - 11241.33
        elsif x < 279999.0 then
            steuer = x * 0.45 - 18741.70
        else
            steuer = x * 0.47 - 24341.68
        end if
    end if
    
    return floor(steuer)
end function

-- 2. Solidaritätszuschlag mit Freigrenze und Milderungszone
public function calc_soli(atom steuer, integer jahr = 2026, integer split = 1)
    atom freigrenze = 20350.0
    if jahr = 2025 then freigrenze = 19950.0 end if
    atom minfaktor = 0.119
    atom solzfrei = freigrenze * split
    atom solz = 0.0
    
    if steuer > solzfrei then
        atom solzj = steuer * 0.055
        atom solzmin = (steuer - solzfrei) * minfaktor
        if solzmin < solzj then
            solz = solzmin
        else
            solz = solzj
        end if
    end if
    return solz
end function

-- 3. Komplette Einkommensteuerberechnung
public function calc_einkommensteuer(atom zve, integer split = 1, atom kirchensteuer_satz = 0.0, integer jahr = 2026)
    atom zve_teil = zve / split
    atom est = split * calc_grundtarif(zve_teil, jahr)
    atom soli = calc_soli(est, jahr, split)
    atom kist = est * (kirchensteuer_satz / 100.0)
    atom gesamt = est + soli + kist
    atom schnitt = 0.0
    if zve > 0 then
        schnitt = (gesamt / zve) * 100.0
    end if
    return {est, soli, kist, gesamt, schnitt}
end function

-- 4. Abfindungsrechner / Fünftelregelung § 34 EStG
public function calc_abfindung(atom normales_zve, atom abfindungssumme, integer split = 1, integer jahr = 2026)
    atom zve_oa = normales_zve / split
    atom steuer_oa = split * calc_grundtarif(zve_oa, jahr)
    
    atom zve_ma = (normales_zve + (abfindungssumme / 5.0)) / split
    atom steuer_fuenftel = split * calc_grundtarif(zve_ma, jahr)
    
    atom steuer_abfindung = 5.0 * (steuer_fuenftel - steuer_oa)
    atom steuer_gesamt = steuer_oa + steuer_abfindung
    
    atom zve_voll = (normales_zve + abfindungssumme) / split
    atom steuer_voll = split * calc_grundtarif(zve_voll, jahr)
    atom ersparnis = steuer_voll - steuer_gesamt
    
    return {steuer_oa, steuer_abfindung, steuer_gesamt, ersparnis}
end function

-- 5. Firmenwagenrechner / Geldwerter Vorteil (firmenwagenrechner.html)
-- 1%-Regelung + 0,03% pro Entfernungskilometer Wohnung-Arbeitsstätte
public function calc_firmenwagen(atom bruttolistenpreis, atom entfernung_km, atom elektro_faktor = 1.0)
    -- elektro_faktor: 1.0 = Verbrenner (1%), 0.5 = Plug-In (0.5%), 0.25 = reines E-Auto bis 70.000 € (0.25%)
    atom bemessung = bruttolistenpreis * elektro_faktor
    atom monatswert_pauschal = bemessung * 0.01
    atom monatswert_fahrten = bemessung * 0.0003 * entfernung_km
    atom geldwerter_vorteil_monat = monatswert_pauschal + monatswert_fahrten
    atom geldwerter_vorteil_jahr = geldwerter_vorteil_monat * 12.0
    return {monatswert_pauschal, monatswert_fahrten, geldwerter_vorteil_monat, geldwerter_vorteil_jahr}
end function

-- 6. Grunderwerbsteuer (grunderwerbsteuer.html)
public function calc_grunderwerbsteuer(atom kaufpreis, atom steuersatz_prozent)
    return kaufpreis * (steuersatz_prozent / 100.0)
end function

-- 7. Gewerbesteuerrechner (gewerbesteuerrechner.html)
public function calc_gewerbesteuer(atom gewerbeertrag, atom hebesatz_prozent, integer ist_juristische_person = 0)
    atom freibetrag = 24500.0
    if ist_juristische_person = 1 then
        freibetrag = 0.0
    end if
    atom ku_ertrag = gewerbeertrag - freibetrag
    if ku_ertrag < 0 then ku_ertrag = 0 end if
    atom messbetrag = ku_ertrag * 0.035
    atom gewerbesteuer = messbetrag * (hebesatz_prozent / 100.0)
    return {messbetrag, gewerbesteuer}
end function
