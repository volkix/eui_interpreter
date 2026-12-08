-- =============================================================================
-- Modul: finanz/steuern.e
-- Euphorix Finanzrechner Suite (Clean-Room): Steuern & Abgaben
-- ESt 2025/2026/2027 (§ 32a EStG), Soli, KiSt, Abfindung (§ 34), Abgeltung,
-- MwSt, Gewerbesteuer, Grunderwerbsteuer, Erbschaftsteuer, AfA, § 35a,
-- Progressionsvorbehalt (§ 32b), Kraftstoffabgaben, Firmenwagen
-- =============================================================================

include std/math.e

function runde_cent(atom wert)
    return floor(wert * 100.0 + 0.5) / 100.0
end function

function begrenze(atom wert, atom minimum, atom maximum)
    if wert < minimum then return minimum end if
    if wert > maximum then return maximum end if
    return wert
end function

-- 1. Einkommensteuertarif (§ 32a EStG) für Veranlagungsjahre 2025, 2026, 2027
public function calc_grundtarif(atom zve, integer jahr = 2026)
    atom einkommen = floor(zve)
    if einkommen <= 0 then return 0.0 end if
    atom steuer = 0.0

    if jahr = 2025 then
        atom grundfreibetrag = 12084.0
        if einkommen <= grundfreibetrag then
            steuer = 0.0
        elsif einkommen <= 17443.0 then
            atom y = (einkommen - grundfreibetrag) / 10000.0
            steuer = (932.18 * y + 1400.0) * y
        elsif einkommen <= 68480.0 then
            atom z = (einkommen - 17443.0) / 10000.0
            steuer = (176.64 * z + 2397.0) * z + 1015.42
        elsif einkommen <= 277825.0 then
            steuer = einkommen * 0.42 - 10911.92
        else
            steuer = einkommen * 0.45 - 19246.67
        end if
    elsif jahr = 2026 then
        atom grundfreibetrag = 12348.0
        if einkommen <= grundfreibetrag then
            steuer = 0.0
        elsif einkommen <= 17799.0 then
            atom y = (einkommen - grundfreibetrag) / 10000.0
            steuer = (914.51 * y + 1400.0) * y
        elsif einkommen <= 69878.0 then
            atom z = (einkommen - 17799.0) / 10000.0
            steuer = (173.10 * z + 2397.0) * z + 1034.87
        elsif einkommen <= 277825.0 then
            steuer = einkommen * 0.42 - 11135.63
        else
            steuer = einkommen * 0.45 - 19470.38
        end if
    else -- 2027
        atom grundfreibetrag = 12564.0
        if einkommen <= grundfreibetrag then
            steuer = 0.0
        elsif einkommen <= 18140.0 then
            atom y = (einkommen - grundfreibetrag) / 10000.0
            steuer = (901.20 * y + 1400.0) * y
        elsif einkommen <= 71200.0 then
            atom z = (einkommen - 18140.0) / 10000.0
            steuer = (170.40 * z + 2397.0) * z + 1052.10
        elsif einkommen <= 277825.0 then
            steuer = einkommen * 0.42 - 11340.50
        else
            steuer = einkommen * 0.45 - 19675.25
        end if
    end if

    if steuer < 0 then steuer = 0.0 end if
    return floor(steuer)
end function

-- 2. Solidaritätszuschlag mit Freigrenze und Milderungszone (SolZG)
public function calc_soli(atom einkommensteuer, integer jahr = 2026, integer split = 1)
    atom freigrenze = 20350.0
    if jahr = 2025 then
        freigrenze = 19950.0
    elsif jahr >= 2027 then
        freigrenze = 20700.0
    end if
    atom freigrenze_effektiv = freigrenze * split
    if einkommensteuer <= freigrenze_effektiv then
        return 0.0
    end if

    atom voll_soli = einkommensteuer * 0.055
    atom milderung = (einkommensteuer - freigrenze_effektiv) * 0.119
    if milderung < voll_soli then
        return runde_cent(milderung)
    end if
    return runde_cent(voll_soli)
end function

-- 3. Einkommensteuerberechnung (Kompakt-Signatur)
-- Rückgabe: {est, soli, kist, gesamtsteuer, durchschnitts_prozent}
public function calc_einkommensteuer(atom zve, integer split = 1, atom kirchensteuer_satz = 0.0, integer jahr = 2026)
    atom sicheres_zve = zve
    if sicheres_zve < 0 then sicheres_zve = 0.0 end if
    integer teiler = 1
    if split = 2 then teiler = 2 end if

    atom est = teiler * calc_grundtarif(sicheres_zve / teiler, jahr)
    atom soli = calc_soli(est, jahr, teiler)
    atom kist_satz = kirchensteuer_satz
    if kist_satz < 0 then kist_satz = 0.0 end if
    atom kist = runde_cent(est * (kist_satz / 100.0))
    atom gesamt = runde_cent(est + soli + kist)
    atom schnitt = 0.0
    if sicheres_zve > 0 then
        schnitt = (gesamt / sicheres_zve) * 100.0
    end if
    return {est, soli, kist, gesamt, schnitt}
end function

-- Erweiterte Einkommensteuerberechnung inkl. Netto, Durchschnitts- & Grenzsteuersatz
-- Rückgabe: {est, soli, kist, gesamt, netto, schnitt_est_pct, grenzsteuersatz_pct}
public function calc_einkommensteuer_detail(atom zve, integer split = 1, atom kirchensteuer_satz = 0.0, integer jahr = 2026)
    atom sicheres_zve = zve
    if sicheres_zve < 0 then sicheres_zve = 0.0 end if
    integer teiler = 1
    if split = 2 then teiler = 2 end if

    sequence basis = calc_einkommensteuer(sicheres_zve, teiler, kirchensteuer_satz, jahr)
    atom est = basis[1]
    atom soli = basis[2]
    atom kist = basis[3]
    atom gesamt = basis[4]
    atom netto = runde_cent(sicheres_zve - gesamt)
    atom schnitt_est = 0.0
    atom grenzsatz = 0.0
    if sicheres_zve > 0 then
        schnitt_est = (est / sicheres_zve) * 100.0
        atom est_plus = teiler * calc_grundtarif((sicheres_zve + 100.0) / teiler, jahr)
        grenzsatz = ((est_plus - est) / 100.0) * 100.0
    end if
    return {est, soli, kist, gesamt, netto, schnitt_est, grenzsatz}
end function

-- 4. Abfindungsrechner / Fünftelregelung (§ 34 EStG)
-- Rückgabe: {steuer_ohne, steuer_abfindung, steuer_gesamt, ersparnis}
public function calc_abfindung(atom normales_zve, atom abfindungssumme, integer split = 1, integer jahr = 2026)
    atom basis_zve = normales_zve
    if basis_zve < 0 then basis_zve = 0.0 end if
    atom abf = abfindungssumme
    if abf < 0 then abf = 0.0 end if
    integer teiler = 1
    if split = 2 then teiler = 2 end if

    atom steuer_ohne = teiler * calc_grundtarif(basis_zve / teiler, jahr)
    atom steuer_fuenftel = teiler * calc_grundtarif((basis_zve + abf / 5.0) / teiler, jahr)
    atom steuer_abfindung = 5.0 * (steuer_fuenftel - steuer_ohne)
    atom steuer_voll = teiler * calc_grundtarif((basis_zve + abf) / teiler, jahr)
    atom regulaere_mehrsteuer = steuer_voll - steuer_ohne

    if regulaere_mehrsteuer < steuer_abfindung then
        steuer_abfindung = regulaere_mehrsteuer
    end if
    atom steuer_gesamt = steuer_ohne + steuer_abfindung
    atom ersparnis = regulaere_mehrsteuer - steuer_abfindung
    if ersparnis < 0 then ersparnis = 0.0 end if

    return {steuer_ohne, steuer_abfindung, steuer_gesamt, ersparnis}
end function

-- Erweiterte Abfindungsberechnung inkl. Soli, KiSt und Netto-Abfindung
-- Rückgabe: {est_abfindung, soli_abfindung, kist_abfindung, gesamt_abzug, netto_abfindung, ersparnis_fuenftel}
public function calc_abfindung_detail(atom normales_zve, atom abfindungssumme, integer split = 1, atom kirchensteuer_satz = 0.0, integer jahr = 2026)
    atom basis_zve = normales_zve
    if basis_zve < 0 then basis_zve = 0.0 end if
    atom abf = abfindungssumme
    if abf < 0 then abf = 0.0 end if
    integer teiler = 1
    if split = 2 then teiler = 2 end if
    atom kist_satz = kirchensteuer_satz
    if kist_satz < 0 then kist_satz = 0.0 end if

    sequence kern = calc_abfindung(basis_zve, abf, teiler, jahr)
    atom est_ohne = kern[1]
    atom est_abf = runde_cent(kern[2])
    atom ersparnis = runde_cent(kern[4])

    atom soli_ohne = calc_soli(est_ohne, jahr, teiler)
    atom soli_gesamt = calc_soli(est_ohne + est_abf, jahr, teiler)
    atom soli_abf = runde_cent(soli_gesamt - soli_ohne)
    if soli_abf < 0 then soli_abf = 0.0 end if

    atom kist_abf = runde_cent(est_abf * (kist_satz / 100.0))
    atom gesamt_abzug = runde_cent(est_abf + soli_abf + kist_abf)
    atom netto_abf = runde_cent(abf - gesamt_abzug)

    return {est_abf, soli_abf, kist_abf, gesamt_abzug, netto_abf, ersparnis}
end function

-- 5. Abgeltungsteuer (§ 32d EStG) inkl. Sparer-Pauschbetrag und Kirchensteuer-Ermäßigung
-- Rückgabe: {steuerpflichtig, abgeltungsteuer, soli, kist, gesamtsteuer, netto_gewinn, effektiv_prozent}
public function calc_abgeltungsteuer(atom gewinn, atom freibetrag = 1000.0, atom kirchensteuer_satz = 0.0)
    atom sicherer_gewinn = gewinn
    if sicherer_gewinn < 0 then sicherer_gewinn = 0.0 end if
    atom sicherer_fb = freibetrag
    if sicherer_fb < 0 then sicherer_fb = 0.0 end if

    atom steuerpflichtig = sicherer_gewinn - sicherer_fb
    if steuerpflichtig < 0 then steuerpflichtig = 0.0 end if

    atom kist_quote = kirchensteuer_satz
    if kist_quote < 0 then kist_quote = 0.0 end if
    kist_quote = kist_quote / 100.0

    atom effektiver_basissatz = 0.25 / (1.0 + 0.25 * kist_quote)
    atom kap_steuer = runde_cent(steuerpflichtig * effektiver_basissatz)
    atom soli = runde_cent(kap_steuer * 0.055)
    atom kist = runde_cent(kap_steuer * kist_quote)
    atom gesamt = runde_cent(kap_steuer + soli + kist)
    atom netto = runde_cent(sicherer_gewinn - gesamt)
    atom effektiv_pct = 0.0
    if steuerpflichtig > 0 then
        effektiv_pct = (gesamt / steuerpflichtig) * 100.0
    end if
    return {steuerpflichtig, kap_steuer, soli, kist, gesamt, netto, effektiv_pct}
end function

-- 6. Mehrwertsteuerrechner (UStG)
-- modus: 1 = Netto -> Brutto, 2 = Brutto -> Netto, 3 = MwSt -> Netto/Brutto
-- Rückgabe: {netto, mwst, brutto}
public function calc_mehrwertsteuer(atom betrag, atom steuersatz_prozent = 19.0, integer modus = 1)
    atom b = betrag
    if b < 0 then b = 0.0 end if
    atom satz = steuersatz_prozent
    if satz < 0 then satz = 0.0 end if
    atom quote = satz / 100.0

    atom netto = 0.0
    atom mwst = 0.0
    atom brutto = 0.0

    if modus = 2 then
        brutto = b
        netto = runde_cent(brutto / (1.0 + quote))
        mwst = runde_cent(brutto - netto)
    elsif modus = 3 then
        mwst = b
        if quote > 0 then
            netto = runde_cent(mwst / quote)
        end if
        brutto = runde_cent(netto + mwst)
    else
        netto = b
        mwst = runde_cent(netto * quote)
        brutto = runde_cent(netto + mwst)
    end if
    return {netto, mwst, brutto}
end function

-- 7. Firmenwagen / Geldwerter Vorteil (§ 6 Abs. 1 Nr. 4 EStG)
-- Rückgabe: {monatswert_pauschal, monatswert_fahrten, vorteil_monat, vorteil_jahr}
public function calc_firmenwagen(atom bruttolistenpreis, atom entfernung_km, atom antriebs_faktor = 1.0)
    atom preis = bruttolistenpreis
    if preis < 0 then preis = 0.0 end if
    atom km = entfernung_km
    if km < 0 then km = 0.0 end if

    atom bemessung = preis * antriebs_faktor
    atom monatswert_pauschal = runde_cent(bemessung * 0.01)
    atom monatswert_fahrten = runde_cent(bemessung * 0.0003 * km)
    atom vorteil_monat = runde_cent(monatswert_pauschal + monatswert_fahrten)
    atom vorteil_jahr = runde_cent(vorteil_monat * 12.0)
    return {monatswert_pauschal, monatswert_fahrten, vorteil_monat, vorteil_jahr}
end function

-- 8. Grunderwerbsteuer nach Bundesland (GrEStG)
public function get_grunderwerbsteuer_satz(sequence bundesland_code)
    if equal(bundesland_code, "BY") then return 3.5
    elsif equal(bundesland_code, "BW") or equal(bundesland_code, "NI") or
          equal(bundesland_code, "RP") or equal(bundesland_code, "ST") or
          equal(bundesland_code, "TH") then return 5.0
    elsif equal(bundesland_code, "HB") or equal(bundesland_code, "HH") or
          equal(bundesland_code, "SN") then return 5.5
    elsif equal(bundesland_code, "BE") or equal(bundesland_code, "HE") or
          equal(bundesland_code, "MV") then return 6.0
    elsif equal(bundesland_code, "BB") or equal(bundesland_code, "NW") or
          equal(bundesland_code, "SL") or equal(bundesland_code, "SH") then return 6.5
    end if
    return 5.0
end function

public function calc_grunderwerbsteuer(atom kaufpreis, atom steuersatz_prozent)
    if kaufpreis < 0 or steuersatz_prozent < 0 then return 0.0 end if
    return runde_cent(kaufpreis * (steuersatz_prozent / 100.0))
end function

-- 9. Gewerbesteuer (GewStG) + ESt-Anrechnung (§ 35 EStG)
-- Rückgabe: {messbetrag, gewerbesteuer}
public function calc_gewerbesteuer(atom gewerbeertrag, atom hebesatz_prozent, integer ist_kapitalgesellschaft = 0)
    atom freibetrag = 24500.0
    if ist_kapitalgesellschaft = 1 then freibetrag = 0.0 end if
    atom abgerundet = floor(begrenze(gewerbeertrag, 0.0, 1e12) / 100.0) * 100.0
    atom steuerpflichtig = abgerundet - freibetrag
    if steuerpflichtig < 0 then steuerpflichtig = 0.0 end if

    atom messbetrag = runde_cent(steuerpflichtig * 0.035)
    atom hebesatz = hebesatz_prozent
    if hebesatz < 200.0 then hebesatz = 200.0 end if
    atom gewerbesteuer = runde_cent(messbetrag * (hebesatz / 100.0))
    return {messbetrag, gewerbesteuer}
end function

-- Erweiterte Gewerbesteuer inkl. Freibetrag, Anrechnung (§ 35 EStG) & Effektivbelastung
-- Rückgabe: {freibetrag, steuerpflichtig, messbetrag, gewerbesteuer, est_anrechnung, effektiv_belastung}
public function calc_gewerbesteuer_detail(atom gewerbeertrag, atom hebesatz_prozent, integer ist_kapitalgesellschaft = 0)
    atom freibetrag = 24500.0
    if ist_kapitalgesellschaft = 1 then freibetrag = 0.0 end if
    atom abgerundet = floor(begrenze(gewerbeertrag, 0.0, 1e12) / 100.0) * 100.0
    atom steuerpflichtig = abgerundet - freibetrag
    if steuerpflichtig < 0 then steuerpflichtig = 0.0 end if

    sequence kern = calc_gewerbesteuer(gewerbeertrag, hebesatz_prozent, ist_kapitalgesellschaft)
    atom messbetrag = kern[1]
    atom gewst = kern[2]
    atom anrechnung = 0.0
    if ist_kapitalgesellschaft = 0 then
        atom max_anr = runde_cent(messbetrag * 4.0)
        if max_anr < gewst then
            anrechnung = max_anr
        else
            anrechnung = gewst
        end if
    end if
    atom effektiv = runde_cent(gewst - anrechnung)
    return {freibetrag, steuerpflichtig, messbetrag, gewst, anrechnung, effektiv}
end function

-- 10. Erbschaft- & Schenkungsteuer (§ 15, § 16, § 19 ErbStG)
-- verwandtschaft: "spouse", "child", "grandchild", "parent", "sibling", "other"
-- Rückgabe: {steuerklasse, freibetrag, steuerpflichtig, steuersatz_pct, steuer, netto_erbe}
public function calc_erbschaftsteuer(atom nachlass_netto, sequence verwandtschaft = "child")
    integer steuerklasse = 1
    atom freibetrag = 400000.0

    if equal(verwandtschaft, "spouse") then
        steuerklasse = 1
        freibetrag = 500000.0
    elsif equal(verwandtschaft, "child") then
        steuerklasse = 1
        freibetrag = 400000.0
    elsif equal(verwandtschaft, "grandchild") then
        steuerklasse = 1
        freibetrag = 200000.0
    elsif equal(verwandtschaft, "parent") then
        steuerklasse = 1
        freibetrag = 100000.0
    elsif equal(verwandtschaft, "sibling") then
        steuerklasse = 2
        freibetrag = 20000.0
    else
        steuerklasse = 3
        freibetrag = 20000.0
    end if

    atom netto_basis = nachlass_netto
    if netto_basis < 0 then netto_basis = 0.0 end if
    atom ueberschuss = netto_basis - freibetrag
    if ueberschuss < 0 then ueberschuss = 0.0 end if
    atom steuerpflichtig = floor(ueberschuss / 100.0) * 100.0

    sequence stufen = {
        {75000.0,     {7, 15, 30}},
        {300000.0,    {11, 20, 30}},
        {600000.0,    {15, 25, 30}},
        {6000000.0,   {19, 30, 30}},
        {13000000.0,  {23, 35, 50}},
        {26000000.0,  {27, 40, 50}},
        {1e15,        {30, 43, 50}}
    }

    atom steuersatz = 0.0
    if steuerpflichtig > 0 then
        for i = 1 to length(stufen) do
            if steuerpflichtig <= stufen[i][1] then
                steuersatz = stufen[i][2][steuerklasse]
                exit
            end if
        end for
    end if

    atom steuer = runde_cent(steuerpflichtig * (steuersatz / 100.0))
    atom netto_erbe = runde_cent(netto_basis - steuer)
    return {steuerklasse, freibetrag, steuerpflichtig, steuersatz, steuer, netto_erbe}
end function

-- 11. Lineare Abschreibung (AfA nach § 7 Abs. 1 EStG, pro rata temporis)
-- Rückgabe: {jahres_afa, erstjahr_afa, nutzungsmonate, tabelle}
-- tabelle: Liste aus {jahr_nr, afa_betrag, restbuchwert}
public function calc_afa_linear(atom anschaffungskosten, integer nutzungsdauer_jahre, integer startmonat = 1)
    atom kosten = anschaffungskosten
    if kosten < 0 then kosten = 0.0 end if
    integer jahre = nutzungsdauer_jahre
    if jahre < 1 then jahre = 1 end if
    if jahre > 50 then jahre = 50 end if
    integer monat = startmonat
    if monat < 1 then monat = 1 end if
    if monat > 12 then monat = 12 end if

    atom jahres_betrag = kosten / jahre
    integer monate_erstjahr = 13 - monat
    integer max_jahre = jahre
    if monat > 1 then max_jahre = jahre + 1 end if

    sequence tabelle = {}
    atom restwert = kosten
    for j = 1 to max_jahre do
        atom afa = jahres_betrag
        if j = 1 then
            afa = (jahres_betrag / 12.0) * monate_erstjahr
        elsif afa > restwert then
            afa = restwert
        end if
        if afa > restwert then afa = restwert end if
        afa = runde_cent(afa)
        restwert = runde_cent(restwert - afa)
        if restwert < 0 then restwert = 0.0 end if
        tabelle = append(tabelle, {j, afa, restwert})
        if restwert <= 0.01 then exit end if
    end for

    atom erstjahr = 0.0
    if length(tabelle) > 0 then erstjahr = tabelle[1][2] end if
    return {runde_cent(jahres_betrag), erstjahr, jahre * 12, tabelle}
end function

-- 12. Haushaltsnahe Dienstleistungen & Handwerkerleistungen (§ 35a EStG)
-- Rückgabe: {ermaessigung_minijob, ermaessigung_dienst, ermaessigung_handwerk, gesamt_ermaessigung}
public function calc_haushaltsnahe(atom kosten_minijob, atom kosten_dienstleistungen, atom kosten_handwerker_lohn)
    atom m = begrenze(kosten_minijob, 0.0, 1e9) * 0.20
    if m > 510.0 then m = 510.0 end if
    atom d = begrenze(kosten_dienstleistungen, 0.0, 1e9) * 0.20
    if d > 4000.0 then d = 4000.0 end if
    atom h = begrenze(kosten_handwerker_lohn, 0.0, 1e9) * 0.20
    if h > 1200.0 then h = 1200.0 end if

    m = runde_cent(m)
    d = runde_cent(d)
    h = runde_cent(h)
    return {m, d, h, runde_cent(m + d + h)}
end function

-- 13. Progressionsvorbehalt (§ 32b EStG)
-- Rückgabe: {regulaere_est, besonderer_steuersatz_pct, est_mit_progression, mehrbelastung}
public function calc_progressionsvorbehalt(atom regulaeres_zve, atom progressions_leistungen, integer split = 1, integer jahr = 2026)
    atom zve = regulaeres_zve
    if zve < 0 then zve = 0.0 end if
    atom leistungen = progressions_leistungen
    if leistungen < 0 then leistungen = 0.0 end if
    integer teiler = 1
    if split = 2 then teiler = 2 end if

    atom basis_est = teiler * calc_grundtarif(zve / teiler, jahr)
    atom gesamt_basis = zve + leistungen
    atom gesamt_est = teiler * calc_grundtarif(gesamt_basis / teiler, jahr)

    atom sondersatz_pct = 0.0
    if gesamt_basis > 0 then
        sondersatz_pct = (gesamt_est / gesamt_basis) * 100.0
    end if
    atom angepasste_est = floor(zve * (sondersatz_pct / 100.0))
    atom mehrbelastung = angepasste_est - basis_est
    if mehrbelastung < 0 then mehrbelastung = 0.0 end if

    return {basis_est, sondersatz_pct, angepasste_est, mehrbelastung}
end function

-- 14. Kraftstoff-Abgabenrechner (Energiesteuer, CO2-Abgabe, EBV, MwSt)
-- kraftstoff: "benzin" oder "diesel"
-- Rückgabe: {brutto_gesamt, mwst, energiesteuer, co2_abgabe, ebv_beitrag, staat_gesamt, warenwert, staatsanteil_pct}
public function calc_kraftstoff_abgaben(atom liter, sequence kraftstoff = "benzin", atom bruttopreis_liter = 1.78)
    atom menge = liter
    if menge < 0 then menge = 0.0 end if
    atom preis = bruttopreis_liter
    if preis < 0 then preis = 0.0 end if

    atom energie_satz = 0.6545
    atom co2_kg_liter = 2.37
    atom ebv_satz = 0.0035
    if equal(kraftstoff, "diesel") then
        energie_satz = 0.4704
        co2_kg_liter = 2.65
        ebv_satz = 0.0030
    end if

    atom brutto = runde_cent(menge * preis)
    atom netto = runde_cent(brutto / 1.19)
    atom mwst = runde_cent(brutto - netto)
    atom energiesteuer = runde_cent(menge * energie_satz)
    atom co2_abgabe = runde_cent(menge * (co2_kg_liter / 1000.0) * 65.0)
    atom ebv = runde_cent(menge * ebv_satz)
    atom staat = runde_cent(mwst + energiesteuer + co2_abgabe + ebv)
    atom warenwert = runde_cent(brutto - staat)
    if warenwert < 0 then warenwert = 0.0 end if
    atom staatsanteil = 0.0
    if brutto > 0 then
        staatsanteil = (staat / brutto) * 100.0
    end if

    return {brutto, mwst, energiesteuer, co2_abgabe, ebv, staat, warenwert, staatsanteil}
end function
