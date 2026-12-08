-- =============================================================================
-- Modul: finanz/zins_anlage.e
-- Euphorix Finanzrechner Suite (Clean-Room): Zinsen, Sparen & Geldanlage
-- Zinseszins, Sparplan mit Verlauf, Entnahmeplan, Ziel-Sparrate, Effektivrendite,
-- Barwert, Inflation, Frugalismus / FIRE
-- =============================================================================

include std/math.e

function runde_cent_z(atom wert)
    return floor(wert * 100.0 + 0.5) / 100.0
end function

-- 1. Barwertrechner (Abzinsung künftiger Zahlungen)
public function calc_barwert(atom zukuenftige_zahlung, atom laufzeit_jahre, atom zinssatz_prozent)
    atom betrag = zukuenftige_zahlung
    if betrag < 0 then betrag = 0.0 end if
    atom i = zinssatz_prozent / 100.0
    if i < 0 then i = 0.0 end if
    atom n = laufzeit_jahre
    if n < 0 then n = 0.0 end if
    return runde_cent_z(betrag / power(1.0 + i, n))
end function

-- 2. Inflationsrechner (Kaufkraftverlust & künftiger Preis)
-- Rückgabe: {kaufkraft, kuenftiger_preis, verlust}
public function calc_inflation(atom startbetrag, atom jahre, atom inflationsrate_prozent)
    atom b = startbetrag
    if b < 0 then b = 0.0 end if
    atom n = jahre
    if n < 0 then n = 0.0 end if
    atom i = inflationsrate_prozent / 100.0
    if i < 0 then i = 0.0 end if

    atom faktor = power(1.0 + i, n)
    atom kaufkraft = runde_cent_z(b / faktor)
    atom kuenftiger_preis = runde_cent_z(b * faktor)
    atom verlust = runde_cent_z(b - kaufkraft)
    return {kaufkraft, kuenftiger_preis, verlust}
end function

-- 3. Zins- und Zinseszinsrechner
public function calc_zinseszins(atom anfangskapital, atom jahreszins_prozent, atom laufzeit_jahre)
    atom k = anfangskapital
    if k < 0 then k = 0.0 end if
    atom p = jahreszins_prozent / 100.0
    if p < 0 then p = 0.0 end if
    atom n = laufzeit_jahre
    if n < 0 then n = 0.0 end if
    atom endkapital = k * power(1.0 + p, n)
    return {endkapital, endkapital - k}
end function

-- Erweiterter Zinseszinsrechner (Jahre/Monate + optionale Abgeltungsteuer & Freibetrag)
-- einheit_monate: 0 = Jahre, 1 = Monate
-- Rückgabe: {startkapital, zinsen_gesamt, steuer_gesamt, endkapital}
public function calc_zinseszins_detail(atom anfangskapital, atom jahreszins_prozent, atom laufzeit,
                                       integer einheit_monate = 0, integer mit_steuer = 0,
                                       atom freibetrag = 1000.0, atom steuersatz_prozent = 26.375)
    atom kapital = anfangskapital
    if kapital < 0 then kapital = 0.0 end if
    atom start_k = kapital
    atom satz = jahreszins_prozent / 100.0
    if satz < 0 then satz = 0.0 end if

    atom jahre_gesamt = laufzeit
    if jahre_gesamt < 0 then jahre_gesamt = 0.0 end if
    if einheit_monate != 0 then jahre_gesamt = jahre_gesamt / 12.0 end if

    integer volle_jahre = floor(jahre_gesamt)
    atom rest_jahr = jahre_gesamt - volle_jahre
    atom zins_summe = 0.0
    atom steuer_summe = 0.0
    atom fb = freibetrag
    if fb < 0 then fb = 0.0 end if
    atom st_quote = steuersatz_prozent / 100.0
    if st_quote < 0 then st_quote = 0.0 end if

    for j = 1 to volle_jahre do
        atom zins = kapital * satz
        atom steuer = 0.0
        if mit_steuer != 0 and zins > fb then
            steuer = (zins - fb) * st_quote
        end if
        zins_summe = zins_summe + zins
        steuer_summe = steuer_summe + steuer
        kapital = kapital + zins - steuer
    end for

    if rest_jahr > 0 then
        atom zins = kapital * satz * rest_jahr
        atom steuer = 0.0
        if mit_steuer != 0 and zins > fb then
            steuer = (zins - fb) * st_quote
        end if
        zins_summe = zins_summe + zins
        steuer_summe = steuer_summe + steuer
        kapital = kapital + zins - steuer
    end if

    return {runde_cent_z(start_k), runde_cent_z(zins_summe), runde_cent_z(steuer_summe), runde_cent_z(kapital)}
end function

-- 4. Sparplanrechner (Kompakt & mit Jahresverlauf)
public function calc_sparen(atom anfangskapital, atom monatsrate, atom jahreszins_prozent,
                            integer jahre, atom steuersatz_prozent = 0.0, atom freibetrag = 1000.0)
    integer n_jahre = jahre
    if n_jahre < 1 then n_jahre = 1 end if
    if n_jahre > 60 then n_jahre = 60 end if
    atom satz = jahreszins_prozent / 100.0
    if satz < 0 then satz = 0.0 end if
    atom kapital = anfangskapital
    if kapital < 0 then kapital = 0.0 end if
    atom eingezahlt = kapital
    atom zins_gesamt = 0.0
    atom steuer_gesamt = 0.0
    atom rate = monatsrate
    if rate < 0 then rate = 0.0 end if
    atom fb = freibetrag
    if fb < 0 then fb = 0.0 end if

    for j = 1 to n_jahre do
        atom jahr_einzahlung = rate * 12.0
        atom jahr_zins = kapital * satz + jahr_einzahlung * (satz * (13.0 / 24.0))
        atom jahr_steuer = 0.0
        if steuersatz_prozent > 0 and jahr_zins > fb then
            jahr_steuer = (jahr_zins - fb) * (steuersatz_prozent / 100.0)
        end if
        kapital = kapital + jahr_einzahlung + jahr_zins - jahr_steuer
        eingezahlt = eingezahlt + jahr_einzahlung
        zins_gesamt = zins_gesamt + jahr_zins
        steuer_gesamt = steuer_gesamt + jahr_steuer
    end for

    return {runde_cent_z(kapital), runde_cent_z(eingezahlt), runde_cent_z(zins_gesamt), runde_cent_z(steuer_gesamt)}
end function

-- Sparplan mit jährlicher Verlaufstabelle
-- Rückgabe: {endkapital, einzahlungen, zinsertrag, steuer_gesamt, tabelle}
public function calc_sparplan_verlauf(atom anfangskapital, atom monatsrate, atom jahreszins_prozent,
                                      integer jahre, integer mit_steuer = 0, atom freibetrag = 1000.0)
    integer n_jahre = jahre
    if n_jahre < 1 then n_jahre = 1 end if
    if n_jahre > 60 then n_jahre = 60 end if
    atom satz = jahreszins_prozent / 100.0
    if satz < 0 then satz = 0.0 end if
    atom kapital = anfangskapital
    if kapital < 0 then kapital = 0.0 end if
    atom rate = monatsrate
    if rate < 0 then rate = 0.0 end if
    atom fb = freibetrag
    if fb < 0 then fb = 0.0 end if

    atom eingezahlt = kapital
    atom zins_gesamt = 0.0
    atom steuer_gesamt = 0.0
    sequence tabelle = {}

    for j = 1 to n_jahre do
        atom jahr_einzahlung = rate * 12.0
        atom jahr_zins = kapital * satz + jahr_einzahlung * (satz * (13.0 / 24.0))
        atom jahr_steuer = 0.0
        if mit_steuer != 0 and jahr_zins > fb then
            jahr_steuer = (jahr_zins - fb) * 0.26375
        end if
        kapital = kapital + jahr_einzahlung + jahr_zins - jahr_steuer
        eingezahlt = eingezahlt + jahr_einzahlung
        zins_gesamt = zins_gesamt + jahr_zins
        steuer_gesamt = steuer_gesamt + jahr_steuer
        tabelle = append(tabelle, {j, runde_cent_z(eingezahlt), runde_cent_z(jahr_zins), runde_cent_z(kapital)})
    end for

    return {runde_cent_z(kapital), runde_cent_z(eingezahlt), runde_cent_z(zins_gesamt), runde_cent_z(steuer_gesamt), tabelle}
end function

-- 5. Entnahmeplan / Auszahlplan
-- Rückgabe: {restkapital, gesamt_entnommen, reichweite_jahre, ewige_rente_monat}
public function calc_entnahmeplan(atom startkapital, atom monatsentnahme, atom jahreszins_prozent, integer jahre)
    integer n_monate = jahre * 12
    if n_monate < 1 then n_monate = 12 end if
    if n_monate > 720 then n_monate = 720 end if

    atom m_satz = jahreszins_prozent / 100.0 / 12.0
    if m_satz < 0 then m_satz = 0.0 end if
    atom kapital = startkapital
    if kapital < 0 then kapital = 0.0 end if
    atom entnahme = monatsentnahme
    if entnahme < 0 then entnahme = 0.0 end if

    atom gesamt_entnommen = 0.0
    integer monate_gereicht = 0

    for m = 1 to n_monate do
        kapital = kapital * (1.0 + m_satz)
        atom auszahlung = entnahme
        if auszahlung > kapital then auszahlung = kapital end if
        kapital = kapital - auszahlung
        gesamt_entnommen = gesamt_entnommen + auszahlung
        if auszahlung > 0 then monate_gereicht = m end if
        if kapital <= 0.01 then exit end if
    end for

    atom ewige_rente = runde_cent_z(startkapital * m_satz)
    if ewige_rente < 0 then ewige_rente = 0.0 end if
    return {runde_cent_z(kapital), runde_cent_z(gesamt_entnommen), runde_cent_z(monate_gereicht / 12.0), ewige_rente}
end function

-- 6. Ziel-Sparratenrechner
-- Rückgabe: {monats_sparrate, einzahlungen_gesamt, zinsgewinn}
public function calc_sparrate_ziel(atom zielkapital, atom startkapital, atom jahreszins_prozent, integer jahre)
    integer n_jahre = jahre
    if n_jahre < 1 then n_jahre = 1 end if
    integer n_monate = n_jahre * 12
    atom m_satz = jahreszins_prozent / 100.0 / 12.0
    if m_satz < 0 then m_satz = 0.0 end if
    atom start_k = startkapital
    if start_k < 0 then start_k = 0.0 end if

    atom gewachsen_start = start_k * power(1.0 + m_satz, n_monate)
    atom rest_ziel = zielkapital - gewachsen_start
    if rest_ziel < 0 then rest_ziel = 0.0 end if

    atom rate = rest_ziel / n_monate
    if m_satz > 0 then
        atom faktor = (power(1.0 + m_satz, n_monate) - 1.0) / m_satz
        rate = rest_ziel / faktor
    end if
    atom einzahlungen = start_k + rate * n_monate
    atom gewinn = zielkapital - einzahlungen
    if gewinn < 0 then gewinn = 0.0 end if
    return {runde_cent_z(rate), runde_cent_z(einzahlungen), runde_cent_z(gewinn)}
end function

-- 7. Renditerechner (Effektivrendite p. a. / CAGR)
-- Rückgabe: {jahresrendite_pct, gesamtgewinn, gesamtrendite_pct}
public function calc_rendite(atom startkapital, atom endkapital, atom jahre)
    atom start_k = startkapital
    if start_k < 0.01 then start_k = 0.01 end if
    atom end_k = endkapital
    if end_k < 0 then end_k = 0.0 end if
    atom n = jahre
    if n < 0.1 then n = 0.1 end if

    atom cagr = -100.0
    if end_k > 0 then
        cagr = (power(end_k / start_k, 1.0 / n) - 1.0) * 100.0
    end if
    atom gewinn = runde_cent_z(end_k - start_k)
    atom gesamt_pct = ((end_k - start_k) / start_k) * 100.0
    return {cagr, gewinn, gesamt_pct}
end function

-- 8. Frugalisten- & FIRE-Rechner
public function calc_frugalist(atom monatlicher_bedarf, integer auszahl_jahre, integer spar_jahre,
                               atom zins_sparen, atom zins_auszahlung)
    atom bedarf = monatlicher_bedarf
    if bedarf < 0 then bedarf = 0.0 end if
    atom p = zins_sparen
    if p <= 0 then p = 0.0001 end if
    atom q = 1.0 + (p / 100.0)
    atom m_aus = zins_auszahlung / 100.0 / 12.0
    integer n_aus = auszahl_jahre * 12
    if n_aus < 1 then n_aus = 12 end if

    -- Barwert der gewünschten Entnahme
    atom noetiges_kapital = bedarf * n_aus
    if m_aus > 0 then
        noetiges_kapital = bedarf * (1.0 - power(1.0 + m_aus, -n_aus)) / m_aus
    end if
    integer n_spar = spar_jahre
    if n_spar < 1 then n_spar = 1 end if
    atom r = noetiges_kapital / ((12.0 + 13.0 * p / 200.0) * (power(q, n_spar) - 1.0) / (q - 1.0))
    if r < 0 then r = 0.0 end if
    return {runde_cent_z(noetiges_kapital), runde_cent_z(r)}
end function

-- FIRE-Rechner nach Entnahmerate (4 %-Regel etc.)
-- Rückgabe: {zielkapital, jahre_bis_freiheit, erreichbar}
public function calc_frugalist_fire(atom monatsausgaben, atom aktuelles_kapital, atom monats_sparrate,
                                    atom jahresrendite_pct, atom entnahmerate_pct = 4.0)
    atom ausgaben = monatsausgaben
    if ausgaben < 0 then ausgaben = 0.0 end if
    atom entnahme_r = entnahmerate_pct
    if entnahme_r < 0.5 then entnahme_r = 0.5 end if

    atom ziel = (ausgaben * 12.0) / (entnahme_r / 100.0)
    atom m_satz = jahresrendite_pct / 100.0 / 12.0
    if m_satz < 0 then m_satz = 0.0 end if
    atom stand = aktuelles_kapital
    if stand < 0 then stand = 0.0 end if
    atom sparrate = monats_sparrate
    if sparrate < 0 then sparrate = 0.0 end if

    integer monate = 0
    while stand < ziel and monate < 1200 do
        stand = stand * (1.0 + m_satz) + sparrate
        monate = monate + 1
    end while

    integer erreichbar = 0
    if stand >= ziel then erreichbar = 1 end if
    return {runde_cent_z(ziel), runde_cent_z(monate / 12.0), erreichbar}
end function
