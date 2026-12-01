-- =============================================================================
-- Modul: finanz/zins_anlage.e
-- Euphorix Finanzrechner Suite: Zinsen & Geldanlage
-- Zinseszins, Sparplan, Barwert, Inflation, Rendite, Frugalismus
-- =============================================================================

include std/math.e

-- 1. Barwertrechner (barwertrechner.html)
-- Kn = r * (1 / (1 + i)^n)
public function calc_barwert(atom zukuenftige_zahlung, atom laufzeit_jahre, atom inflationsrate_prozent)
    atom i = inflationsrate_prozent / 100.0
    if i = 0 then
        i = 0.0000001
    end if
    atom barwert = zukuenftige_zahlung * (1.0 / power(1.0 + i, laufzeit_jahre))
    return barwert
end function

-- 2. Inflationsrechner (inflationsrechner.html)
-- Kaufkraftverlust und zukünftiger Preis
public function calc_inflation(atom startbetrag, atom jahre, atom inflationsrate_prozent)
    atom i = inflationsrate_prozent / 100.0
    atom kaufkraft = startbetrag / power(1.0 + i, jahre)
    atom kuenftiger_preis = startbetrag * power(1.0 + i, jahre)
    atom verlust = startbetrag - kaufkraft
    return {kaufkraft, kuenftiger_preis, verlust}
end function

-- 3. Zins- und Zinseszinsrechner (zinsrechner.html)
public function calc_zinseszins(atom anfangskapital, atom jahreszins_prozent, atom laufzeit_jahre)
    atom p = jahreszins_prozent / 100.0
    atom endkapital = anfangskapital * power(1.0 + p, laufzeit_jahre)
    atom zinsen = endkapital - anfangskapital
    return {endkapital, zinsen}
end function

-- 4. Sparrechner mit Monatsrate & Abgeltungsteuer (sparrechner.html)
public function calc_sparen(atom anfangskapital, atom monatsrate, atom jahreszins_prozent, integer jahre, atom steuersatz_prozent = 0.0, atom freibetrag = 1000.0)
    atom p = jahreszins_prozent / 100.0
    atom q = 1.0 + p
    atom monate = jahre * 12
    atom k = anfangskapital
    atom eingezahlt = anfangskapital + (monatsrate * monate)
    atom steuer_summe = 0.0
    atom jahres_zins = 0.0
    
    for m = 1 to monate do
        atom zins_monat = k * (power(q, 1.0 / 12.0) - 1.0)
        jahres_zins = jahres_zins + zins_monat
        k = k + zins_monat + monatsrate
        
        -- Jahresabschluss bei jedem 12. Monat: Abgeltungsteuer abführen
        if remainder(m, 12) = 0 and steuersatz_prozent > 0 then
            atom steuer_basis = jahres_zins - freibetrag
            if steuer_basis > 0 then
                atom abzug = steuer_basis * (steuersatz_prozent / 100.0)
                k = k - abzug
                steuer_summe = steuer_summe + abzug
            end if
            jahres_zins = 0.0
        end if
    end for
    
    atom reiner_ertrag = k - eingezahlt
    return {k, eingezahlt, reiner_ertrag, steuer_summe}
end function

-- 5. Frugalisten-Rechner / Entnahmephase (frugalisten-rechner.html)
-- Ermittelt nötiges Ersparniskapital und monatliche Sparrate bis zum Renteneintritt
public function calc_frugalist(atom monatlicher_bedarf, integer auszahl_jahre, integer spar_jahre, atom zins_sparen, atom zins_auszahlung)
    atom ma = monatlicher_bedarf
    atom na = auszahl_jahre
    atom n = spar_jahre
    atom p = zins_sparen
    if p <= 0 then p = 0.0000001 end if
    atom q = 1.0 + (p / 100.0)
    atom ap = zins_auszahlung
    
    -- Ermittlung des benötigten Endkapitals Kn durch Rückwärts-Simulation
    atom kn_ziel = ma * 12 * na
    atom x = 0
    atom k_sim = 0
    
    while 1 do
        x = x + 100
        k_sim = kn_ziel - x
        for i = 1 to na * 12 do
            k_sim = k_sim + k_sim * ap / 1200.0
            k_sim = k_sim - ma
        end for
        if k_sim <= 0 then
            exit
        end if
    end while
    
    atom noetiges_kapital = kn_ziel - x + 100
    if noetiges_kapital < 0 then
        noetiges_kapital = 0
    end if
    
    -- Monatliche Sparrate r
    atom m = 12.0
    atom r = noetiges_kapital / ((m + (m + 1.0) * p / 200.0) * (power(q, n) - 1.0) / (q - 1.0))
    if r < 0 then r = 0 end if
    
    return {noetiges_kapital, r}
end function
