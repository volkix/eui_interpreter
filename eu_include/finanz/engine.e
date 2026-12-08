-- =============================================================================
-- Modul: finanz/engine.e
-- Euphorix Finanzrechner Suite (Clean-Room): Einheitliche JSON-Rechenengine
-- Verarbeitet JSON-Eingaben für alle 47 Finanz- & Steuerrechner direkt in der
-- Euphorix VM und liefert strukturierte Ergebnisobjekte (KPI, Detailzeilen, Tabellen).
-- =============================================================================

include std/json.e as json
include std/get.e as get
include std/math.e

include finanz/steuern.e
include finanz/gehalt.e
include finanz/kredit.e
include finanz/zins_anlage.e
include finanz/rente.e
include finanz/wohnen_energie.e

function param_num(object doc, sequence key, atom default_val)
    object v = json:get(doc, key, default_val)
    if atom(v) then
        return v
    end if
    if sequence(v) and length(v) > 0 then
        -- String-Zahlen (auch mit Komma) robust parsen
        sequence norm = ""
        for i = 1 to length(v) do
            integer c = v[i]
            if c = ',' then
                norm &= '.'
            elsif (c >= '0' and c <= '9') or c = '.' or c = '-' or c = '+' then
                norm &= c
            end if
        end for
        if length(norm) > 0 then
            sequence parsed = get:value(norm)
            if length(parsed) = 2 and parsed[1] = get:GET_SUCCESS and atom(parsed[2]) then
                return parsed[2]
            end if
        end if
    end if
    return default_val
end function

function param_int(object doc, sequence key, integer default_val)
    return floor(param_num(doc, key, default_val) + 0.5)
end function

function param_bool(object doc, sequence key, integer default_val)
    object node = json:get_node(doc, key, -999999)
    if equal(node, -999999) then
        return default_val
    end if
    if json:is_bool(node) then
        return node[2]
    end if
    object v = json:unwrap(node)
    if atom(v) then
        if v != 0 then return 1 else return 0 end if
    end if
    if sequence(v) then
        if equal(v, "true") or equal(v, "1") or equal(v, "ja") then return 1 end if
        return 0
    end if
    return default_val
end function

function param_str(object doc, sequence key, sequence default_val)
    object v = json:get(doc, key, default_val)
    if sequence(v) then
        return v
    elsif atom(v) then
        return sprintf("%g", v)
    end if
    return default_val
end function

function item_num(sequence bezeichnung, atom val, sequence unit)
    return json:object_new({
        {"label", json:str(bezeichnung)},
        {"value", val},
        {"unit",  json:str(unit)}
    })
end function

function item_txt(sequence bezeichnung, sequence val)
    return json:object_new({
        {"label", json:str(bezeichnung)},
        {"value", json:str(val)},
        {"unit",  json:str("text")}
    })
end function

function build_table(sequence title, sequence headers, sequence raw_rows, sequence col_units)
    sequence h_arr = {}
    for i = 1 to length(headers) do
        h_arr = append(h_arr, json:str(headers[i]))
    end for
    sequence u_arr = {}
    for i = 1 to length(col_units) do
        u_arr = append(u_arr, json:str(col_units[i]))
    end for
    sequence r_arr = {}
    for i = 1 to length(raw_rows) do
        sequence row = raw_rows[i]
        sequence cells = {}
        for c = 1 to length(row) do
            if sequence(row[c]) then
                cells = append(cells, json:str(row[c]))
            else
                cells = append(cells, row[c])
            end if
        end for
        r_arr = append(r_arr, json:array(cells))
    end for
    return json:object_new({
        {"title",   json:str(title)},
        {"headers", json:array(h_arr)},
        {"units",   json:array(u_arr)},
        {"rows",    json:array(r_arr)}
    })
end function

function ok_json(sequence calc_id, object primary, sequence results, object tbl = 0)
    sequence pairs = {
        {"ok",      json:bool(1)},
        {"id",      json:str(calc_id)},
        {"engine",  json:str("Euphorix VM")},
        {"primary", primary},
        {"results", json:array(results)}
    }
    if sequence(tbl) then
        pairs = append(pairs, {"table", tbl})
    end if
    return json:encode(json:object_new(pairs))
end function

function err_json(sequence calc_id, sequence msg)
    return json:encode(json:object_new({
        {"ok",     json:bool(0)},
        {"id",     json:str(calc_id)},
        {"engine", json:str("Euphorix VM")},
        {"error",  json:str(msg)}
    }))
end function

--**
-- Liste aller 47 unterstützten Clean-Room-Rechner-IDs der Euphorix-Engine.
public function finanz_supported_ids()
    return {
        "einkommensteuer", "abfindung", "abgeltungsteuer", "mehrwertsteuer",
        "gewerbesteuer", "grunderwerbsteuer", "erbschaftsteuer", "afa-linear",
        "haushaltsnahe", "progressionsvorbehalt", "kraftstoffsteuer",
        "brutto-netto", "stundenlohn", "teilzeit", "midijob", "minijob",
        "pendlerpauschale", "firmenwagen", "fahrradleasing", "arbeitslosengeld",
        "kurzarbeitergeld", "krankengeld", "arbeitszeit",
        "kreditrechner", "hypothek", "dispokredit", "umschuldung", "leasing",
        "zinsrechner", "sparrechner", "entnahmeplan", "sparrate",
        "renditerechner", "barwert", "inflation", "frugalist",
        "rente", "rentenluecke", "elterngeld", "kindergeld", "buergergeld", "pfaendung",
        "waermepumpe", "photovoltaik", "stromkosten", "kaufnebenkosten", "mieten-kaufen"
    }
end function

--**
-- Führt eine beliebige Berechnung der 47 Clean-Room-Finanzrechner anhand ihrer ID
-- und eines JSON-Eingabeobjekts aus und liefert das strukturierte Ergebnis als JSON.
public function finanz_calculate_json(sequence calc_id, sequence req_json)
    object parsed = json:parse(req_json)
    object doc = json:object_new({})
    if sequence(parsed) and length(parsed) = 2 and parsed[1] = 1 and json:is_object(parsed[2]) then
        doc = parsed[2]
    end if

    -- =========================================================================
    -- 1. STEUERN & ABGABEN
    -- =========================================================================
    if equal(calc_id, "einkommensteuer") then
        atom zve = param_num(doc, "taxableIncome", 60000.0)
        integer jahr = param_int(doc, "year", 2026)
        integer split = 1
        if param_bool(doc, "isJointFiling", 0) then split = 2 end if
        atom kist = param_num(doc, "churchTaxRatePercent", 0.0)
        sequence r = calc_einkommensteuer_detail(zve, split, kist, jahr)
        return ok_json(calc_id,
            item_num("Gesamte Steuerlast", r[4], "eur"),
            {
                item_num("Tarifliche Einkommensteuer", r[1], "eur"),
                item_num("Solidaritätszuschlag", r[2], "eur"),
                item_num("Kirchensteuer", r[3], "eur"),
                item_num("Verbleibendes Netto-zvE", r[5], "eur"),
                item_num("Durchschnittssteuersatz (ESt)", r[6], "pct"),
                item_num("Grenzsteuersatz", r[7], "pct")
            })

    elsif equal(calc_id, "abfindung") then
        atom zve = param_num(doc, "regularAnnualTaxableIncome", 55000.0)
        atom abf = param_num(doc, "severanceGross", 35000.0)
        integer jahr = param_int(doc, "year", 2026)
        integer split = 1
        if param_bool(doc, "isJointFiling", 0) then split = 2 end if
        atom kist = param_num(doc, "churchTaxRatePercent", 0.0)
        sequence r = calc_abfindung_detail(zve, abf, split, kist, jahr)
        return ok_json(calc_id,
            item_num("Netto-Abfindung", r[5], "eur"),
            {
                item_num("ESt auf Abfindung (§ 34)", r[1], "eur"),
                item_num("Solidaritätszuschlag", r[2], "eur"),
                item_num("Kirchensteuer", r[3], "eur"),
                item_num("Steuerabzug gesamt", r[4], "eur"),
                item_num("Steuerersparnis Fünftelregelung", r[6], "eur")
            })

    elsif equal(calc_id, "abgeltungsteuer") then
        atom gewinn = param_num(doc, "profit", 5000.0)
        atom fb = param_num(doc, "allowance", 1000.0)
        atom kist = param_num(doc, "churchTaxRatePercent", 0.0)
        sequence r = calc_abgeltungsteuer(gewinn, fb, kist)
        return ok_json(calc_id,
            item_num("Netto-Kapitalertrag", r[6], "eur"),
            {
                item_num("Steuerpflichtiger Ertrag", r[1], "eur"),
                item_num("Abgeltungsteuer", r[2], "eur"),
                item_num("Solidaritätszuschlag", r[3], "eur"),
                item_num("Kirchensteuer", r[4], "eur"),
                item_num("Steuerabzug gesamt", r[5], "eur"),
                item_num("Effektiver Steuersatz", r[7], "pct")
            })

    elsif equal(calc_id, "mehrwertsteuer") then
        atom betrag = param_num(doc, "amount", 1000.0)
        atom satz = param_num(doc, "vatRatePercent", 19.0)
        sequence m_str = param_str(doc, "mode", "netToGross")
        integer modus = 1
        if equal(m_str, "grossToNet") then modus = 2
        elsif equal(m_str, "vatToNetGross") then modus = 3
        end if
        sequence r = calc_mehrwertsteuer(betrag, satz, modus)
        object prim = item_num("Bruttobetrag", r[3], "eur")
        if modus = 2 then prim = item_num("Nettobetrag", r[1], "eur") end if
        return ok_json(calc_id, prim, {
            item_num("Nettobetrag", r[1], "eur"),
            item_num("Mehrwertsteuer", r[2], "eur"),
            item_num("Bruttobetrag", r[3], "eur")
        })

    elsif equal(calc_id, "gewerbesteuer") then
        atom gewinn = param_num(doc, "businessProfit", 85000.0)
        atom hebesatz = param_num(doc, "municipalMultiplierPercent", 400.0)
        integer ist_kap = param_bool(doc, "isCorporation", 0)
        sequence r = calc_gewerbesteuer_detail(gewinn, hebesatz, ist_kap)
        return ok_json(calc_id,
            item_num("Gewerbesteuer pro Jahr", r[4], "eur"),
            {
                item_num("Freibetrag", r[1], "eur"),
                item_num("Steuerpflichtiger Ertrag", r[2], "eur"),
                item_num("Steuermessbetrag (3,5 %)", r[3], "eur"),
                item_num("Max. ESt-Anrechnung (§ 35)", r[5], "eur"),
                item_num("Effektive Mehrbelastung", r[6], "eur")
            })

    elsif equal(calc_id, "grunderwerbsteuer") then
        atom preis = param_num(doc, "purchasePrice", 400000.0)
        sequence bl = param_str(doc, "stateCode", "NI")
        atom satz = get_grunderwerbsteuer_satz(bl)
        atom steuer = calc_grunderwerbsteuer(preis, satz)
        return ok_json(calc_id,
            item_num("Grunderwerbsteuer", steuer, "eur"),
            {
                item_txt("Bundesland-Code", bl),
                item_num("Steuersatz", satz, "pct"),
                item_num("Kaufpreis inkl. GrESt", preis + steuer, "eur")
            })

    elsif equal(calc_id, "erbschaftsteuer") then
        atom nachlass = param_num(doc, "netEstate", 650000.0)
        sequence verw = param_str(doc, "relationship", "child")
        sequence r = calc_erbschaftsteuer(nachlass, verw)
        sequence sk_lbl = sprintf("Steuerklasse %d", {r[1]})
        return ok_json(calc_id,
            item_num("Erbschaftsteuer", r[5], "eur"),
            {
                item_txt("Einstufung", sk_lbl),
                item_num("Persönlicher Freibetrag", r[2], "eur"),
                item_num("Steuerpflichtiger Erwerb", r[3], "eur"),
                item_num("Steuersatz", r[4], "pct"),
                item_num("Netto-Nachlass", r[6], "eur")
            })

    elsif equal(calc_id, "afa-linear") then
        atom kosten = param_num(doc, "acquisitionCost", 24000.0)
        integer jahre = param_int(doc, "usefulLifeYears", 6)
        integer monat = param_int(doc, "startMonth", 1)
        sequence r = calc_afa_linear(kosten, jahre, monat)
        object tbl = build_table("Abschreibungsplan (linear)",
            {"Jahr", "AfA-Betrag", "Restbuchwert"}, r[4], {"int", "eur", "eur"})
        return ok_json(calc_id,
            item_num("Jährliche AfA (Volljahr)", r[1], "eur"),
            {
                item_num("AfA im Anschaffungsjahr", r[2], "eur"),
                item_num("Nutzungsdauer (Monate)", r[3], "int")
            }, tbl)

    elsif equal(calc_id, "haushaltsnahe") then
        atom mini = param_num(doc, "minijobCosts", 1200.0)
        atom dienst = param_num(doc, "serviceCosts", 3000.0)
        atom handw = param_num(doc, "craftLaborCosts", 2500.0)
        sequence r = calc_haushaltsnahe(mini, dienst, handw)
        return ok_json(calc_id,
            item_num("Steuerermäßigung gesamt", r[4], "eur"),
            {
                item_num("Minijob im Haushalt (max. 510 €)", r[1], "eur"),
                item_num("Dienstleistungen (max. 4.000 €)", r[2], "eur"),
                item_num("Handwerkerlohn (max. 1.200 €)", r[3], "eur")
            })

    elsif equal(calc_id, "progressionsvorbehalt") then
        atom zve = param_num(doc, "regularTaxableIncome", 38000.0)
        atom leist = param_num(doc, "progressionBenefits", 9000.0)
        integer jahr = param_int(doc, "year", 2026)
        integer split = 1
        if param_bool(doc, "isJointFiling", 0) then split = 2 end if
        sequence r = calc_progressionsvorbehalt(zve, leist, split, jahr)
        return ok_json(calc_id,
            item_num("Steuer-Mehrbelastung (§ 32b)", r[4], "eur"),
            {
                item_num("Reguläre ESt ohne Leistungen", r[1], "eur"),
                item_num("Besonderer Steuersatz", r[2], "pct"),
                item_num("ESt mit Progressionsvorbehalt", r[3], "eur")
            })

    elsif equal(calc_id, "kraftstoffsteuer") then
        atom liter = param_num(doc, "liters", 50.0)
        sequence typ = param_str(doc, "fuelType", "benzin")
        atom preis = param_num(doc, "grossPricePerLiter", 1.78)
        sequence r = calc_kraftstoff_abgaben(liter, typ, preis)
        return ok_json(calc_id,
            item_num("Staatliche Abgaben gesamt", r[6], "eur"),
            {
                item_num("Tankrechnung brutto", r[1], "eur"),
                item_num("Energiesteuer", r[3], "eur"),
                item_num("CO₂-Abgabe (netto)", r[4], "eur"),
                item_num("Mehrwertsteuer (19 %)", r[2], "eur"),
                item_num("EBV-Beitrag", r[5], "eur"),
                item_num("Reiner Warenwert", r[7], "eur"),
                item_num("Staatsanteil", r[8], "pct")
            })

    -- =========================================================================
    -- 2. GEHALT & ARBEIT
    -- =========================================================================
    elsif equal(calc_id, "brutto-netto") then
        atom brutto = param_num(doc, "monthlyGross", 4200.0)
        integer sk = param_int(doc, "taxClass", 1)
        atom kist = param_num(doc, "churchTaxRatePercent", 0.0)
        atom kv_z = param_num(doc, "healthExtraRatePercent", 2.9)
        integer kinder = param_int(doc, "childrenCount", 0)
        integer u23 = param_bool(doc, "isOver23", 1)
        integer jahr = param_int(doc, "year", 2026)
        sequence r = calc_brutto_netto(brutto, sk, kist, kv_z, kinder, u23, jahr)
        return ok_json(calc_id,
            item_num("Monatsnetto", r[2], "eur"),
            {
                item_num("Jahresnetto (12 Monate)", r[3], "eur"),
                item_num("Lohnsteuer", r[4], "eur"),
                item_num("Solidaritätszuschlag", r[5], "eur"),
                item_num("Kirchensteuer", r[6], "eur"),
                item_num("Rentenversicherung (AN)", r[8], "eur"),
                item_num("Arbeitslosenversicherung (AN)", r[9], "eur"),
                item_num("Krankenversicherung (AN)", r[10], "eur"),
                item_num("Pflegeversicherung (AN)", r[11], "eur"),
                item_num("Sozialabgaben gesamt (AN)", r[12], "eur"),
                item_num("Arbeitgeber-Gesamtkosten", r[13], "eur")
            })

    elsif equal(calc_id, "stundenlohn") then
        atom brutto = param_num(doc, "monthlyGross", 3800.0)
        atom std = param_num(doc, "weeklyHours", 40.0)
        sequence r = calc_stundenlohn_detail(brutto, std)
        sequence ml_txt = "Unter Mindestlohn"
        if r[4] != 0 then ml_txt = "Über gesetzl. Mindestlohn (13,90 €)" end if
        return ok_json(calc_id,
            item_num("Brutto-Stundenlohn", r[2], "eur"),
            {
                item_num("Monatsstunden (13/3-Formel)", r[1], "hours"),
                item_num("Jahresbrutto", r[3], "eur"),
                item_txt("Mindestlohn-Prüfung", ml_txt)
            })

    elsif equal(calc_id, "teilzeit") then
        atom vz_b = param_num(doc, "fullTimeGross", 4500.0)
        atom vz_h = param_num(doc, "fullTimeHours", 40.0)
        atom tz_h = param_num(doc, "partTimeHours", 30.0)
        integer sk = param_int(doc, "taxClass", 1)
        atom kist = param_num(doc, "churchTaxRatePercent", 0.0)
        sequence r = calc_teilzeit_detail(vz_b, vz_h, tz_h, sk, kist)
        return ok_json(calc_id,
            item_num("Teilzeit-Netto (Monat)", r[4], "eur"),
            {
                item_num("Arbeitszeitanteil", r[1], "pct"),
                item_num("Teilzeit-Brutto", r[3], "eur"),
                item_num("Vollzeit-Netto", r[2], "eur"),
                item_num("Netto-Differenz", r[5], "eur"),
                item_num("Netto-Erhaltungsquote", r[6], "pct")
            })

    elsif equal(calc_id, "midijob") then
        atom brutto = param_num(doc, "monthlyGross", 1300.0)
        sequence r = calc_midijob_detail(brutto)
        sequence status = "Außerhalb Übergangsbereich"
        if r[1] != 0 then status = "Im Übergangsbereich (603,01 – 2.000 €)" end if
        return ok_json(calc_id,
            item_num("AN-Sozialabgaben (reduziert)", r[4], "eur"),
            {
                item_txt("Status", status),
                item_num("AN-Bemessungsgrundlage", r[2], "eur"),
                item_num("Monatliche SV-Ersparnis", r[5], "eur"),
                item_num("Netto-Schätzung vor Steuer", r[6], "eur")
            })

    elsif equal(calc_id, "minijob") then
        atom brutto = param_num(doc, "monthlyGross", 603.0)
        integer priv = param_bool(doc, "isPrivateHousehold", 0)
        integer befr = param_bool(doc, "pensionExemption", 0)
        sequence r = calc_minijob(brutto, priv, befr)
        sequence grenze_txt = "Über Minijob-Grenze (603 €)"
        if r[1] != 0 then grenze_txt = "Innerhalb Minijob-Grenze (≤ 603 €)" end if
        return ok_json(calc_id,
            item_num("Netto-Auszahlung (AN)", r[3], "eur"),
            {
                item_txt("Grenzprüfung", grenze_txt),
                item_num("AN-Rentenversicherung", r[2], "eur"),
                item_num("AG-Pauschalabgaben", r[4], "eur"),
                item_num("Arbeitgeber-Gesamtkosten", r[5], "eur")
            })

    elsif equal(calc_id, "pendlerpauschale") then
        atom km = param_num(doc, "distanceKm", 32.0)
        integer tage = param_int(doc, "workDays", 220)
        sequence r = calc_pendlerpauschale_detail(km, tage)
        return ok_json(calc_id,
            item_num("Entfernungspauschale pro Jahr", r[1], "eur"),
            {
                item_num("Arbeitnehmer-Pauschbetrag", r[2], "eur"),
                item_num("Steuerwirksamer Überschuss", r[3], "eur")
            })

    elsif equal(calc_id, "firmenwagen") then
        atom preis = param_num(doc, "listPrice", 48000.0)
        atom km = param_num(doc, "distanceKm", 20.0)
        sequence antr = param_str(doc, "propulsion", "combustion")
        atom grenz = param_num(doc, "marginalTaxRatePercent", 35.0)
        atom faktor = 1.0
        if equal(antr, "hybrid") then faktor = 0.5
        elsif equal(antr, "electric") then faktor = 0.25
        end if
        sequence r = calc_firmenwagen(preis, km, faktor)
        atom netto_last = floor((r[3] * (grenz / 100.0)) * 100.0 + 0.5) / 100.0
        return ok_json(calc_id,
            item_num("Geldwerter Vorteil / Monat", r[3], "eur"),
            {
                item_num("Privatnutzung (Pauschale)", r[1], "eur"),
                item_num("Arbeitsweg (0,03 %/km)", r[2], "eur"),
                item_num("Geldwerter Vorteil / Jahr", r[4], "eur"),
                item_num("Geschätzte Steuerlast / Monat", netto_last, "eur")
            })

    elsif equal(calc_id, "fahrradleasing") then
        atom uvp = param_num(doc, "retailPrice", 3500.0)
        atom rate = param_num(doc, "monthlyLeaseRate", 110.0)
        atom grenz = param_num(doc, "marginalTaxRatePercent", 35.0)
        sequence r = calc_fahrradleasing_detail(uvp, rate, grenz)
        return ok_json(calc_id,
            item_num("Netto-Belastung / Monat", r[2], "eur"),
            {
                item_num("Geldwerter Vorteil (0,25 %)", r[1], "eur"),
                item_num("Gesamtaufwand (36 Monate)", r[3], "eur"),
                item_num("Ersparnis gegenüber Barkauf", r[4], "eur")
            })

    elsif equal(calc_id, "arbeitslosengeld") then
        atom brutto = param_num(doc, "monthlyGross", 4000.0)
        integer sk = param_int(doc, "taxClass", 1)
        integer kind = param_bool(doc, "hasChildren", 0)
        sequence r = calc_alg1(brutto, sk, kind)
        return ok_json(calc_id,
            item_num("Arbeitslosengeld I / Monat", r[4], "eur"),
            {
                item_num("Bemessungsbrutto (gedeckelt)", r[1], "eur"),
                item_num("Pauschaliertes Leistungsentgelt", r[2], "eur"),
                item_num("Leistungssatz", r[3], "pct"),
                item_num("Tagessatz (30 Tage)", r[5], "eur")
            })

    elsif equal(calc_id, "kurzarbeitergeld") then
        atom soll = param_num(doc, "regularGross", 4200.0)
        atom ist = param_num(doc, "reducedGross", 2100.0)
        integer sk = param_int(doc, "taxClass", 1)
        integer kind = param_bool(doc, "hasChildren", 0)
        sequence r = calc_kurzarbeitergeld(soll, ist, sk, kind)
        return ok_json(calc_id,
            item_num("Gesamt-Netto inkl. KuG", r[4], "eur"),
            {
                item_num("Kurzarbeitergeld / Monat", r[3], "eur"),
                item_num("Reguläres Soll-Netto", r[1], "eur"),
                item_num("Reduziertes Ist-Netto", r[2], "eur"),
                item_num("Verbleibender Netto-Verlust", r[5], "eur")
            })

    elsif equal(calc_id, "krankengeld") then
        atom brutto = param_num(doc, "monthlyGross", 4000.0)
        sequence r = calc_krankengeld(brutto)
        return ok_json(calc_id,
            item_num("Netto-Krankengeld / Monat", r[3], "eur"),
            {
                item_num("Brutto-Krankengeld / Monat", r[1], "eur"),
                item_num("AN-Sozialabgaben (ca. 12,4 %)", r[2], "eur"),
                item_num("Netto-Krankengeld / Tag", r[4], "eur")
            })

    elsif equal(calc_id, "arbeitszeit") then
        atom start_h = param_num(doc, "startHour", 8.0)
        atom ende_h = param_num(doc, "endHour", 17.0)
        atom pause_m = param_num(doc, "breakMinutes", 45.0)
        sequence r = calc_arbeitszeit(start_h, ende_h, pause_m)
        sequence konf = "Pause unter ArbZG-Minimum!"
        if r[5] != 0 then konf = "Gesetzliche Pause erfüllt (§ 4 ArbZG)" end if
        return ok_json(calc_id,
            item_num("Netto-Arbeitszeit", r[2], "hours"),
            {
                item_num("Gesamtanwesenheit", r[1], "hours"),
                item_num("Netto-Arbeitszeit (Min.)", r[3], "min"),
                item_num("Gesetzliche Mindestpause", r[4], "min"),
                item_txt("ArbZG-Prüfung", konf)
            })

    -- =========================================================================
    -- 3. KREDITE & FINANZIERUNG
    -- =========================================================================
    elsif equal(calc_id, "kreditrechner") then
        atom summe = param_num(doc, "principal", 25000.0)
        atom zins = param_num(doc, "annualRatePercent", 4.9)
        integer monate = param_int(doc, "months", 60)
        sequence r = calc_kredit_tilgungsplan(summe, monate, zins)
        object tbl = build_table("Jahres-Tilgungsplan",
            {"Jahr", "Restschuld Start", "Zinsanteil", "Tilgung", "Restschuld Ende"},
            r[4], {"int", "eur", "eur", "eur", "eur"})
        return ok_json(calc_id,
            item_num("Monatliche Rate", r[1], "eur"),
            {
                item_num("Gesamtrückzahlung", r[2], "eur"),
                item_num("Zinskosten gesamt", r[3], "eur")
            }, tbl)

    elsif equal(calc_id, "hypothek") then
        atom darlehen = param_num(doc, "loanAmount", 320000.0)
        atom zins = param_num(doc, "interestPercent", 3.6)
        atom tilg = param_num(doc, "initialRepaymentPercent", 2.0)
        integer jahre = param_int(doc, "fixedYears", 15)
        atom sonder = param_num(doc, "annualExtraPayment", 0.0)
        sequence r = calc_hypothek_plan(darlehen, zins, tilg, jahre, sonder)
        object tbl = build_table("Tilgungsplan während der Zinsbindung",
            {"Jahr", "Startsaldo", "Jahreszins", "Jahrestilgung", "Restschuld"},
            r[5], {"int", "eur", "eur", "eur", "eur"})
        return ok_json(calc_id,
            item_num("Monatliche Annuitätsrate", r[1], "eur"),
            {
                item_num("Restschuld nach Zinsbindung", r[2], "eur"),
                item_num("Gezahlte Zinsen", r[3], "eur"),
                item_num("Geleistete Tilgung", r[4], "eur")
            }, tbl)

    elsif equal(calc_id, "dispokredit") then
        atom betrag = param_num(doc, "amount", 2500.0)
        atom zins = param_num(doc, "annualRatePercent", 11.9)
        integer tage = param_int(doc, "days", 45)
        atom kosten = calc_dispo(betrag, zins, tage)
        return ok_json(calc_id,
            item_num("Dispozinsen (30/360)", kosten, "eur"),
            {
                item_num("Rückzahlungsbetrag gesamt", betrag + kosten, "eur")
            })

    elsif equal(calc_id, "umschuldung") then
        atom rest = param_num(doc, "remainingBalance", 30000.0)
        integer monate = param_int(doc, "remainingMonths", 48)
        atom alt = param_num(doc, "oldRatePercent", 7.5)
        atom neu = param_num(doc, "newRatePercent", 4.2)
        atom vfe = param_num(doc, "earlyFeePercent", 1.0)
        sequence r = calc_umschuldung_detail(rest, monate, alt, neu, vfe)
        return ok_json(calc_id,
            item_num("Netto-Zinsersparnis", r[4], "eur"),
            {
                item_num("Bisherige Monatsrate", r[1], "eur"),
                item_num("Neue Monatsrate", r[2], "eur"),
                item_num("Monatliche Entlastung", r[5], "eur"),
                item_num("Vorfälligkeitsentschädigung", r[3], "eur")
            })

    elsif equal(calc_id, "leasing") then
        atom preis = param_num(doc, "vehiclePrice", 42000.0)
        atom anz = param_num(doc, "downPayment", 4000.0)
        atom rest = param_num(doc, "residualValue", 22000.0)
        integer monate = param_int(doc, "months", 36)
        atom zins = param_num(doc, "annualRatePercent", 4.5)
        sequence r = calc_leasing_detail(preis, anz, rest, monate, zins)
        return ok_json(calc_id,
            item_num("Monatliche Leasingrate", r[1], "eur"),
            {
                item_num("Gesamtaufwand (Laufzeit)", r[2], "eur"),
                item_num("Leasingfaktor", r[3], "pct")
            })

    -- =========================================================================
    -- 4. ZINSEN & GELDANLAGE
    -- =========================================================================
    elsif equal(calc_id, "zinsrechner") then
        atom kap = param_num(doc, "principal", 10000.0)
        atom zins = param_num(doc, "annualRatePercent", 3.5)
        atom dauer = param_num(doc, "duration", 10.0)
        integer einheit_m = 0
        if equal(param_str(doc, "unit", "years"), "months") then einheit_m = 1 end if
        integer steuer = param_bool(doc, "applyTax", 0)
        atom fb = param_num(doc, "taxAllowance", 1000.0)
        sequence r = calc_zinseszins_detail(kap, zins, dauer, einheit_m, steuer, fb, 26.375)
        return ok_json(calc_id,
            item_num("Endkapital", r[4], "eur"),
            {
                item_num("Anfangskapital", r[1], "eur"),
                item_num("Zinsertrag brutto", r[2], "eur"),
                item_num("Abgeführte Abgeltungsteuer", r[3], "eur")
            })

    elsif equal(calc_id, "sparrechner") then
        atom start_k = param_num(doc, "initialCapital", 5000.0)
        atom rate = param_num(doc, "monthlyContribution", 250.0)
        atom zins = param_num(doc, "annualRatePercent", 5.0)
        integer jahre = param_int(doc, "years", 15)
        integer steuer = param_bool(doc, "applyTax", 0)
        atom fb = param_num(doc, "taxAllowance", 1000.0)
        sequence r = calc_sparplan_verlauf(start_k, rate, zins, jahre, steuer, fb)
        object tbl = build_table("Jährlicher Sparplan-Verlauf",
            {"Jahr", "Einzahlungen kum.", "Jahreszins", "Endstand"},
            r[5], {"int", "eur", "eur", "eur"})
        return ok_json(calc_id,
            item_num("Endkapital", r[1], "eur"),
            {
                item_num("Gesamteinzahlungen", r[2], "eur"),
                item_num("Zins- & Zinseszinsertrag", r[3], "eur"),
                item_num("Abgeführte Steuer", r[4], "eur")
            }, tbl)

    elsif equal(calc_id, "entnahmeplan") then
        atom start_k = param_num(doc, "initialCapital", 250000.0)
        atom entn = param_num(doc, "monthlyWithdrawal", 1200.0)
        atom zins = param_num(doc, "annualRatePercent", 4.0)
        integer jahre = param_int(doc, "years", 25)
        sequence r = calc_entnahmeplan(start_k, entn, zins, jahre)
        return ok_json(calc_id,
            item_num("Restkapital nach Laufzeit", r[1], "eur"),
            {
                item_num("Gesamtentnahme", r[2], "eur"),
                item_num("Kapitalreichweite", r[3], "years"),
                item_num("Ewige Rente (Kapitalerhalt)", r[4], "eur")
            })

    elsif equal(calc_id, "sparrate") then
        atom ziel = param_num(doc, "targetCapital", 100000.0)
        atom start_k = param_num(doc, "initialCapital", 10000.0)
        atom zins = param_num(doc, "annualRatePercent", 5.0)
        integer jahre = param_int(doc, "years", 15)
        sequence r = calc_sparrate_ziel(ziel, start_k, zins, jahre)
        return ok_json(calc_id,
            item_num("Erforderliche Monatsrate", r[1], "eur"),
            {
                item_num("Gesamteinzahlungen", r[2], "eur"),
                item_num("Zinsgewinn bis Ziel", r[3], "eur")
            })

    elsif equal(calc_id, "renditerechner") then
        atom start_k = param_num(doc, "startCapital", 10000.0)
        atom end_k = param_num(doc, "endCapital", 18500.0)
        atom jahre = param_num(doc, "years", 10.0)
        sequence r = calc_rendite(start_k, end_k, jahre)
        return ok_json(calc_id,
            item_num("Effektive Jahresrendite (p. a.)", r[1], "pct"),
            {
                item_num("Absoluter Wertzuwachs", r[2], "eur"),
                item_num("Gesamtrendite", r[3], "pct")
            })

    elsif equal(calc_id, "barwert") then
        atom zuk = param_num(doc, "futureValue", 50000.0)
        atom jahre = param_num(doc, "years", 10.0)
        atom zins = param_num(doc, "discountRatePercent", 3.0)
        atom bw = calc_barwert(zuk, jahre, zins)
        return ok_json(calc_id,
            item_num("Heutiger Barwert", bw, "eur"),
            {
                item_num("Abzinsungsabschlag", zuk - bw, "eur")
            })

    elsif equal(calc_id, "inflation") then
        atom betrag = param_num(doc, "amount", 50000.0)
        atom jahre = param_num(doc, "years", 15.0)
        atom inf = param_num(doc, "inflationPercent", 2.5)
        sequence r = calc_inflation(betrag, jahre, inf)
        atom verlust_pct = 0.0
        if betrag > 0 then verlust_pct = (r[3] / betrag) * 100.0 end if
        return ok_json(calc_id,
            item_num("Reale Kaufkraft", r[1], "eur"),
            {
                item_num("Kaufkraftverlust", r[3], "eur"),
                item_num("Verlust in Prozent", verlust_pct, "pct"),
                item_num("Künftiger Preis für gleiches Gut", r[2], "eur")
            })

    elsif equal(calc_id, "frugalist") then
        atom ausg = param_num(doc, "monthlyExpenses", 2200.0)
        atom kap = param_num(doc, "currentCapital", 40000.0)
        atom spar = param_num(doc, "monthlySavings", 1200.0)
        atom rend = param_num(doc, "annualReturnPercent", 6.5)
        atom entn = param_num(doc, "withdrawalRatePercent", 4.0)
        sequence r = calc_frugalist_fire(ausg, kap, spar, rend, entn)
        sequence status = "Innerhalb von 100 Jahren nicht erreichbar"
        if r[3] != 0 then status = "FIRE-Ziel erreichbar" end if
        return ok_json(calc_id,
            item_num("Jahre bis zur Freiheit", r[2], "years"),
            {
                item_num("Benötigtes FIRE-Zielkapital", r[1], "eur"),
                item_txt("Status", status)
            })

    -- =========================================================================
    -- 5. RENTE, FAMILIE & SOZIALES
    -- =========================================================================
    elsif equal(calc_id, "rente") then
        atom ep = param_num(doc, "earningsPoints", 42.0)
        integer frueh = param_int(doc, "earlyMonths", 0)
        atom rw = param_num(doc, "pensionValue", RENTENWERT_AKTUELL)
        sequence r = calc_rente_detail(ep, frueh, rw)
        return ok_json(calc_id,
            item_num("Monatliche Bruttorente", r[2], "eur"),
            {
                item_num("Rentenabschlag", r[1], "pct"),
                item_num("KVdR- & PV-Abzug (ca. 12,4 %)", r[3], "eur"),
                item_num("Nettorente vor Einkommensteuer", r[4], "eur"),
                item_num("Jahres-Bruttorente", r[5], "eur")
            })

    elsif equal(calc_id, "rentenluecke") then
        atom netto = param_num(doc, "currentNetMonthly", 2800.0)
        atom rente = param_num(doc, "expectedNetPension", 1650.0)
        atom jahre = param_num(doc, "yearsToRetirement", 20.0)
        atom inf = param_num(doc, "inflationPercent", 2.0)
        sequence r = calc_rentenluecke(netto, rente, jahre, inf)
        return ok_json(calc_id,
            item_num("Inflationsbereinigte Lücke", r[3], "eur"),
            {
                item_num("Nominale Rentenlücke", r[1], "eur"),
                item_num("Heutige Kaufkraft der Rente", r[2], "eur")
            })

    elsif equal(calc_id, "elterngeld") then
        atom netto = param_num(doc, "monthlyNetBefore", 2400.0)
        integer plus = param_bool(doc, "isPlus", 0)
        integer geschw = param_bool(doc, "hasSiblingBonus", 0)
        sequence r = calc_elterngeld(netto, plus, geschw)
        return ok_json(calc_id,
            item_num("Elterngeld / Monat", r[2], "eur"),
            {
                item_num("Ersatzrate", r[1], "pct"),
                item_num("Gesamtanspruch Basiszeitraum", r[3], "eur")
            })

    elsif equal(calc_id, "kindergeld") then
        integer n = param_int(doc, "childrenCount", 2)
        sequence r = calc_kindergeld(n)
        return ok_json(calc_id,
            item_num("Kindergeld / Monat", r[1], "eur"),
            {
                item_num("Kindergeld / Jahr", r[2], "eur"),
                item_num("Satz pro Kind (2026)", r[3], "eur")
            })

    elsif equal(calc_id, "buergergeld") then
        integer erw = param_int(doc, "adults", 1)
        integer k05 = param_int(doc, "childrenUnder6", 0)
        integer k613 = param_int(doc, "children6To13", 1)
        integer k1417 = param_int(doc, "children14To17", 0)
        atom kalt = param_num(doc, "coldRent", 520.0)
        atom heiz = param_num(doc, "heating", 110.0)
        atom eink = param_num(doc, "netIncome", 0.0)
        sequence r = calc_buergergeld_detail(erw, k05, k613, k1417, kalt, heiz, eink)
        return ok_json(calc_id,
            item_num("Bürgergeld-Anspruch / Monat", r[4], "eur"),
            {
                item_num("Regelbedarf gesamt", r[1], "eur"),
                item_num("Kosten Unterkunft & Heizung", r[2], "eur"),
                item_num("Gesamtbedarf", r[3], "eur")
            })

    elsif equal(calc_id, "pfaendung") then
        atom netto = param_num(doc, "monthlyNet", 2500.0)
        integer unterh = param_int(doc, "dependentsCount", 0)
        sequence r = calc_pfaendung(netto, unterh)
        return ok_json(calc_id,
            item_num("Unpfändbares Netto", r[3], "eur"),
            {
                item_num("Pfändbarer Betrag", r[2], "eur"),
                item_num("Grundfreigrenze (§ 850c ZPO)", r[1], "eur")
            })

    -- =========================================================================
    -- 6. WOHNEN & ENERGIE
    -- =========================================================================
    elsif equal(calc_id, "waermepumpe") then
        atom kwh = param_num(doc, "annualFuelKwh", 20000.0)
        atom brenn = param_num(doc, "fuelPriceCents", 11.5)
        atom strom = param_num(doc, "powerPriceCents", 30.0)
        atom jaz = param_num(doc, "copValue", 3.8)
        atom preis = param_num(doc, "purchasePrice", 28000.0)
        atom foerd = param_num(doc, "subsidyPercent", 50.0)
        sequence r = calc_waermepumpe(kwh, brenn, strom, jaz, preis, foerd)
        return ok_json(calc_id,
            item_num("Jährliche Heizkosten-Ersparnis", r[5], "eur"),
            {
                item_num("Netto-Investition nach Förderung", r[1], "eur"),
                item_num("Bisherige Heizkosten / Jahr", r[2], "eur"),
                item_num("WP-Stromverbrauch / Jahr", r[3], "kwh"),
                item_num("WP-Stromkosten / Jahr", r[4], "eur"),
                item_num("Amortisationszeit", r[6], "years")
            })

    elsif equal(calc_id, "photovoltaik") then
        atom kwp = param_num(doc, "kwpCapacity", 10.0)
        atom std = param_num(doc, "sunHoursPerYear", 980.0)
        atom strom = param_num(doc, "powerPriceCents", 32.0)
        atom einsp = param_num(doc, "feedInCents", 7.9)
        atom ev = param_num(doc, "selfConsumptionPercent", 40.0)
        atom inv = param_num(doc, "investmentCost", 16000.0)
        sequence r = calc_photovoltaik_detail(kwp, std, strom, einsp, ev, inv)
        return ok_json(calc_id,
            item_num("Jährlicher Gesamtvorteil", r[4], "eur"),
            {
                item_num("Jahresertrag", r[1], "kwh"),
                item_num("Stromkosten-Ersparnis", r[2], "eur"),
                item_num("Einspeisevergütung", r[3], "eur"),
                item_num("Amortisationszeit", r[5], "years")
            })

    elsif equal(calc_id, "stromkosten") then
        atom watt = param_num(doc, "watts", 450.0)
        atom std = param_num(doc, "dailyHours", 4.0)
        atom cent = param_num(doc, "priceCentsPerKwh", 32.0)
        sequence r = calc_geraet_stromkosten(watt, std, cent)
        return ok_json(calc_id,
            item_num("Stromkosten pro Jahr", r[4], "eur"),
            {
                item_num("Stromkosten pro Monat", r[3], "eur"),
                item_num("Verbrauch pro Tag", r[1], "kwh"),
                item_num("Verbrauch pro Jahr", r[2], "kwh")
            })

    elsif equal(calc_id, "kaufnebenkosten") then
        atom preis = param_num(doc, "purchasePrice", 420000.0)
        sequence bl = param_str(doc, "stateCode", "NI")
        atom makler = param_num(doc, "brokerPercent", 3.57)
        integer gs = param_bool(doc, "includeLandCharge", 1)
        sequence r = calc_kaufnebenkosten(preis, bl, makler, gs)
        return ok_json(calc_id,
            item_num("Kaufnebenkosten gesamt", r[6], "eur"),
            {
                item_num("Grunderwerbsteuer", r[1], "eur"),
                item_num("Notarkosten", r[3], "eur"),
                item_num("Grundbuchkosten", r[4], "eur"),
                item_num("Maklerprovision", r[5], "eur"),
                item_num("Nebenkostenquote", r[7], "pct"),
                item_num("Gesamtkaufpreis inkl. NK", r[8], "eur")
            })

    elsif equal(calc_id, "mieten-kaufen") then
        atom miete = param_num(doc, "monthlyColdRent", 1300.0)
        atom steig = param_num(doc, "rentGrowthPercent", 2.0)
        atom preis = param_num(doc, "purchasePrice", 420000.0)
        atom nk = param_num(doc, "closingCostPercent", 10.5)
        atom ek = param_num(doc, "equity", 90000.0)
        atom zins = param_num(doc, "loanInterestPercent", 3.7)
        integer jahre = param_int(doc, "years", 25)
        sequence r = calc_mieten_kaufen_detail(miete, steig, preis, nk, ek, zins, jahre)
        return ok_json(calc_id,
            item_num("Gesamte Mietzahlungen", r[1], "eur"),
            {
                item_num("Kaltmiete im Schlussjahr", r[2], "eur"),
                item_num("Darlehensbedarf beim Kauf", r[3], "eur"),
                item_num("Monatliche Kreditrate", r[4], "eur"),
                item_num("Gesamtabfluss Kauf (inkl. Instandh.)", r[5], "eur"),
                item_num("Differenz (Kauf minus Miete)", r[6], "eur")
            })
    end if

    return err_json(calc_id, "Unbekannter Rechner: " & calc_id)
end function
