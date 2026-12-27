-- =============================================================================
-- Modul: finanz/kredit.e
-- Euphorix Finanzrechner Suite (Clean-Room): Kredite, Darlehen & Leasing
-- Ratenkredit, Tilgungsplan, Baufinanzierung/Hypothek, Dispokredit,
-- Umschuldung mit Vorfälligkeit, Leasingrechner
-- =============================================================================

namespace kredit

include std/math.e

function runde_cent_k(atom wert)
    return floor(wert * 100.0 + 0.5) / 100.0
end function

-- Formatierungshilfe für Währungsbeträge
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

-- 1. Ratenkredit / Annuitätendarlehen
-- art: 1 = Nominalzins (monatliche Verzinsung), 2 = Effektivzinsformel (PAngV)
-- Rückgabe: {monatsrate, gesamtaufwand, zinsaufwand}
public function calc_kredit(atom kreditsumme, atom laufzeit_monate, atom zinssatz_prozent, integer art = 1)
    if laufzeit_monate <= 0 or kreditsumme <= 0 then
        return {0.0, 0.0, 0.0}
    end if
    atom p = zinssatz_prozent / 100.0
    if p < 0 then p = 0.0 end if
    atom rate = 0.0

    if p > 0 then
        if art = 1 then
            atom q = 1.0 + (p / 12.0)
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
    if zinsaufwand < 0 then zinsaufwand = 0.0 end if
    return {rate, gesamtaufwand, zinsaufwand}
end function

-- Ratenkredit inkl. Jahres-Tilgungsplan
-- Rückgabe: {monatsrate, gesamtaufwand, zinsaufwand, tilgungsplan}
-- tilgungsplan: Liste aus {jahr, anfangsschuld, jahreszins, jahrestilgung, restschuld}
public function calc_kredit_tilgungsplan(atom kreditsumme, integer laufzeit_monate, atom zinssatz_prozent)
    atom darlehen = kreditsumme
    if darlehen < 0 then darlehen = 0.0 end if
    integer monate = laufzeit_monate
    if monate < 1 then monate = 1 end if
    atom m_zins = zinssatz_prozent
    if m_zins < 0 then m_zins = 0.0 end if
    m_zins = m_zins / 100.0 / 12.0

    sequence kern = calc_kredit(darlehen, monate, zinssatz_prozent, 1)
    atom monatsrate = kern[1]

    sequence plan = {}
    atom rest = darlehen
    integer jahre = floor((monate + 11) / 12)
    for j = 1 to jahre do
        atom start_saldo = rest
        atom jahr_zins = 0.0
        atom jahr_tilg = 0.0
        integer monate_im_jahr = monate - (j - 1) * 12
        if monate_im_jahr > 12 then monate_im_jahr = 12 end if
        for m = 1 to monate_im_jahr do
            atom zins = rest * m_zins
            atom tilg = monatsrate - zins
            if tilg > rest then tilg = rest end if
            if tilg < 0 then tilg = 0.0 end if
            rest = rest - tilg
            if rest < 0 then rest = 0.0 end if
            jahr_zins = jahr_zins + zins
            jahr_tilg = jahr_tilg + tilg
        end for
        plan = append(plan, {j, runde_cent_k(start_saldo), runde_cent_k(jahr_zins), runde_cent_k(jahr_tilg), runde_cent_k(rest)})
    end for

    return {runde_cent_k(monatsrate), runde_cent_k(kern[2]), runde_cent_k(kern[3]), plan}
end function

-- 2. Baufinanzierung / Hypothekenrechner
-- Rückgabe: {monats_rate, restschuld, gesamt_zins, gesamt_tilgung}
public function calc_hypothek(atom darlehen, atom sollzins_prozent, atom anfaengliche_tilgung_prozent, integer zinsbindung_jahre)
    atom d = darlehen
    if d < 0 then d = 0.0 end if
    atom zins_p = sollzins_prozent
    if zins_p < 0 then zins_p = 0.0 end if
    atom tilg_p = anfaengliche_tilgung_prozent
    if tilg_p < 0.1 then tilg_p = 0.1 end if
    integer jahre = zinsbindung_jahre
    if jahre < 1 then jahre = 1 end if
    if jahre > 40 then jahre = 40 end if

    atom monats_rate = (d * (zins_p + tilg_p)) / 100.0 / 12.0
    atom restschuld = d
    atom gesamt_zins = 0.0
    atom gesamt_tilgung = 0.0
    atom m_zins = zins_p / 100.0 / 12.0

    for m = 1 to jahre * 12 do
        if restschuld <= 0.01 then exit end if
        atom zinsanteil = restschuld * m_zins
        atom tilgungsanteil = monats_rate - zinsanteil
        if tilgungsanteil < 0 then tilgungsanteil = 0.0 end if
        if tilgungsanteil > restschuld then tilgungsanteil = restschuld end if
        restschuld = restschuld - tilgungsanteil
        gesamt_zins = gesamt_zins + zinsanteil
        gesamt_tilgung = gesamt_tilgung + tilgungsanteil
    end for

    return {monats_rate, restschuld, gesamt_zins, gesamt_tilgung}
end function

-- Baufinanzierung mit Sondertilgung & Jahres-Tilgungsplan
-- Rückgabe: {monats_rate, restschuld, gesamt_zins, gesamt_tilgung, tilgungsplan}
public function calc_hypothek_plan(atom darlehen, atom sollzins_prozent, atom anfaengliche_tilgung_prozent,
                                   integer zinsbindung_jahre, atom jaehrliche_sondertilgung = 0.0)
    atom d = darlehen
    if d < 0 then d = 0.0 end if
    atom zins_p = sollzins_prozent
    if zins_p < 0 then zins_p = 0.0 end if
    atom tilg_p = anfaengliche_tilgung_prozent
    if tilg_p < 0.1 then tilg_p = 0.1 end if
    integer jahre = zinsbindung_jahre
    if jahre < 1 then jahre = 1 end if
    if jahre > 40 then jahre = 40 end if
    atom sonder = jaehrliche_sondertilgung
    if sonder < 0 then sonder = 0.0 end if

    atom monats_rate = (d * (zins_p + tilg_p)) / 100.0 / 12.0
    atom m_zins = zins_p / 100.0 / 12.0
    atom rest = d
    atom gesamt_zins = 0.0
    atom gesamt_tilg = 0.0
    sequence plan = {}

    for j = 1 to jahre do
        atom start_saldo = rest
        atom jahr_zins = 0.0
        atom jahr_tilg = 0.0
        for m = 1 to 12 do
            if rest <= 0.01 then exit end if
            atom z = rest * m_zins
            atom t = monats_rate - z
            if t < 0 then t = 0.0 end if
            if t > rest then t = rest end if
            rest = rest - t
            jahr_zins = jahr_zins + z
            jahr_tilg = jahr_tilg + t
        end for
        if sonder > 0 and rest > 0 then
            atom extra = sonder
            if extra > rest then extra = rest end if
            rest = rest - extra
            jahr_tilg = jahr_tilg + extra
        end if
        gesamt_zins = gesamt_zins + jahr_zins
        gesamt_tilg = gesamt_tilg + jahr_tilg
        plan = append(plan, {j, runde_cent_k(start_saldo), runde_cent_k(jahr_zins), runde_cent_k(jahr_tilg), runde_cent_k(rest)})
        if rest <= 0.01 then exit end if
    end for

    return {runde_cent_k(monats_rate), runde_cent_k(rest), runde_cent_k(gesamt_zins), runde_cent_k(gesamt_tilg), plan}
end function

-- 3. Dispokreditrechner (deutsche Zinsmethode 30/360)
public function calc_dispo(atom betrag, atom zinssatz_prozent, integer tage)
    if tage <= 0 or zinssatz_prozent <= 0 or betrag <= 0 then
        return 0.0
    end if
    return runde_cent_k(betrag * (zinssatz_prozent / 100.0) * (tage / 360.0))
end function

-- 4. Umschuldungsrechner (Kompakt & Detail mit Vorfälligkeitsentschädigung)
public function calc_umschuldung(atom restbetrag, atom restlaufzeit_monate, atom alt_zins_prozent, atom neu_zins_prozent)
    sequence alt_res = calc_kredit(restbetrag, restlaufzeit_monate, alt_zins_prozent, 1)
    sequence neu_res = calc_kredit(restbetrag, restlaufzeit_monate, neu_zins_prozent, 1)
    return {alt_res[1], neu_res[1], alt_res[3] - neu_res[3]}
end function

-- Rückgabe: {alt_rate, neu_rate, vorfaelligkeit, netto_ersparnis, monats_ersparnis}
public function calc_umschuldung_detail(atom restbetrag, integer restlaufzeit_monate,
                                        atom alt_zins_prozent, atom neu_zins_prozent,
                                        atom vorfaelligkeit_prozent = 1.0)
    atom rest = restbetrag
    if rest < 0 then rest = 0.0 end if
    atom vfe_pct = vorfaelligkeit_prozent
    if vfe_pct < 0 then vfe_pct = 0.0 end if
    atom vfe = runde_cent_k(rest * (vfe_pct / 100.0))

    sequence alt_res = calc_kredit(rest, restlaufzeit_monate, alt_zins_prozent, 1)
    sequence neu_res = calc_kredit(rest + vfe, restlaufzeit_monate, neu_zins_prozent, 1)

    atom alt_rate = runde_cent_k(alt_res[1])
    atom neu_rate = runde_cent_k(neu_res[1])
    atom netto_ersparnis = runde_cent_k(alt_res[2] - neu_res[2])
    atom monats_ersparnis = runde_cent_k(alt_rate - neu_rate)
    return {alt_rate, neu_rate, vfe, netto_ersparnis, monats_ersparnis}
end function

-- 5. Leasingrechner
public function calc_leasing(atom kaufpreis, atom anzahlung, atom restwert, atom laufzeit_monate, atom jahreszins_prozent)
    if laufzeit_monate <= 0 then return 0.0 end if
    atom netto_kapital = kaufpreis - anzahlung
    if netto_kapital < 0 then netto_kapital = 0.0 end if
    atom rw = restwert
    if rw < 0 then rw = 0.0 end if
    atom abschreibung_m = (netto_kapital - rw) / laufzeit_monate
    atom zins_m = ((netto_kapital + rw) / 2.0) * (jahreszins_prozent / 100.0 / 12.0)
    atom rate = abschreibung_m + zins_m
    if rate < 0 then rate = 0.0 end if
    return runde_cent_k(rate)
end function

-- Rückgabe: {monatsrate, gesamtkosten, leasingfaktor}
public function calc_leasing_detail(atom kaufpreis, atom anzahlung, atom restwert, integer laufzeit_monate, atom jahreszins_prozent)
    integer m = laufzeit_monate
    if m < 1 then m = 1 end if
    atom rate = calc_leasing(kaufpreis, anzahlung, restwert, m, jahreszins_prozent)
    atom gesamt = runde_cent_k(anzahlung + rate * m)
    atom faktor = 0.0
    if kaufpreis > 0 then faktor = (rate / kaufpreis) * 100.0 end if
    return {rate, gesamt, faktor}
end function
