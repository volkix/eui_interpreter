-- =============================================================================
-- Modul: finanz/kredit.e
-- Euphorix Finanzrechner Suite: Kredite & Darlehen
-- Kredite, Annuitäten, Restschuld, Dispo, Umschuldung, Leasing
-- =============================================================================

include std/math.e

-- Formatierungshilfe
public function format_waehrung(atom betrag)
    sequence s = sprintf("%.2f", {betrag})
    for i = 1 to length(s) do
        if s[i] = '.' then
            s[i] = ','
            exit
        end if
    end for
    return s & " €"
end function

-- 1. Kreditrechner (kreditrechner.html)
-- art: 1 = Sparkassenformel (nominal), 2 = Effektivzinsformel
public function calc_kredit(atom kreditsumme, atom laufzeit_monate, atom zinssatz_prozent, integer art = 1)
    if laufzeit_monate <= 0 then
        return {0.0, 0.0, 0.0}
    end if
    atom p = zinssatz_prozent / 100.0
    atom q = 1.0 + (p / 12.0)
    atom rate = 0.0
    
    if p > 0 then
        if art = 1 then
            atom qn = power(q, laufzeit_monate)
            rate = kreditsumme * qn * (q - 1.0) / (qn - 1.0)
        else
            atom z1 = power(1.0 + p, 1.0 / 12.0) - 1.0
            atom z2 = 1.0 - power(1.0 + p, -laufzeit_monate / 12.0)
            rate = kreditsumme * z1 / z2
        end if
    else
        rate = kreditsumme / laufzeit_monate
    end if
    
    atom gesamtaufwand = rate * laufzeit_monate
    atom zinsaufwand = gesamtaufwand - kreditsumme
    if zinsaufwand < 0 then
        zinsaufwand = 0
    end if
    
    return {rate, gesamtaufwand, zinsaufwand}
end function

-- 2. Hypothekenrechner / Baufinanzierung (hypothek.html)
-- Berechnet Monatsrate, Zins/Tilgung im 1. Jahr und Restschuld nach Zinsbindung
public function calc_hypothek(atom darlehen, atom sollzins_prozent, atom anfaengliche_tilgung_prozent, integer zinsbindung_jahre)
    atom jahres_rate = darlehen * (sollzins_prozent + anfaengliche_tilgung_prozent) / 100.0
    atom monats_rate = jahres_rate / 12.0
    
    atom restschuld = darlehen
    atom gesamt_zins = 0.0
    atom gesamt_tilgung = 0.0
    atom m_zins = sollzins_prozent / 100.0 / 12.0
    
    for m = 1 to zinsbindung_jahre * 12 do
        atom zinsanteil = restschuld * m_zins
        atom tilgungsanteil = monats_rate - zinsanteil
        if tilgungsanteil > restschuld then
            tilgungsanteil = restschuld
            monats_rate = zinsanteil + tilgungsanteil
        end if
        restschuld = restschuld - tilgungsanteil
        gesamt_zins = gesamt_zins + zinsanteil
        gesamt_tilgung = gesamt_tilgung + tilgungsanteil
        if restschuld <= 0 then
            exit
        end if
    end for
    
    return {monats_rate, restschuld, gesamt_zins, gesamt_tilgung}
end function

-- 3. Dispokreditrechner (dispokredit.html)
-- Deutsche Zinsmethode (30/360 Tage)
public function calc_dispo(atom betrag, atom zinssatz_prozent, integer tage)
    if tage <= 0 or zinssatz_prozent <= 0 then
        return 0.0
    end if
    atom zinsen = betrag * (zinssatz_prozent / 100.0) * (tage / 360.0)
    return zinsen
end function

-- 4. Umschuldungsrechner (umschuldungsrechner.html)
-- Vergleich Altkredit vs Neukredit mit Zinsersparnis
public function calc_umschuldung(atom restbetrag, atom restlaufzeit_monate, atom alt_zins_prozent, atom neu_zins_prozent)
    sequence alt_res = calc_kredit(restbetrag, restlaufzeit_monate, alt_zins_prozent, 1)
    sequence neu_res = calc_kredit(restbetrag, restlaufzeit_monate, neu_zins_prozent, 1)
    atom alt_rate = alt_res[1]
    atom neu_rate = neu_res[1]
    atom alt_zins = alt_res[3]
    atom neu_zins = neu_res[3]
    atom ersparnis = alt_zins - neu_zins
    return {alt_rate, neu_rate, ersparnis}
end function

-- 5. Leasingrechner (leasingrechner.html)
-- Berechnung der monatlichen Leasingrate aus Anschaffungspreis, Anzahlung, Restwert und Zins
public function calc_leasing(atom kaufpreis, atom anzahlung, atom restwert, atom laufzeit_monate, atom jahreszins_prozent)
    if laufzeit_monate <= 0 then
        return 0.0
    end if
    atom k0 = kaufpreis - anzahlung
    atom i = jahreszins_prozent / 100.0 / 12.0
    atom rate = 0.0
    if i > 0 then
        atom qn = power(1.0 + i, laufzeit_monate)
        rate = (k0 * qn - restwert) * i / (qn - 1.0)
    else
        rate = (k0 - restwert) / laufzeit_monate
    end if
    return rate
end function
