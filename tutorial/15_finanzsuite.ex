-- =============================================================================
-- Euphorix Tutorial - Kapitel 15: Deutsche Finanz- & Steuerrechner-Suite
-- Behandelte Module: finanz/finanz.e, finanz/kredit.e, finanz/steuern.e,
--                    finanz/gehalt.e, finanz/rente.e, finanz/zins_anlage.e,
--                    finanz/wohnen_energie.e, finanz/engine.e
-- Ausführen mit: ./euphorix tutorial/15_finanzsuite.ex
-- =============================================================================

include finanz/finanz.e
include finanz/engine.e

puts(1, "=====================================================================\n")
puts(1, "  KAPITEL 15: Euphorix Clean-Room Finanz- & Steuerrechner-Suite\n")
puts(1, "=====================================================================\n\n")

-- -----------------------------------------------------------------------------
-- 1. finanz/kredit.e - Annuitätendarlehen & Tilgungsplan
-- -----------------------------------------------------------------------------
puts(1, "--- 1. finanz/kredit.e ---\n")
sequence k = calc_kredit(50000.0, 60, 4.5, 1)
printf(1, "Ratenkredit 50.000 €, 60 Monate, 4,5%% -> Rate: %s | Zinsen: %s\n\n", {
    format_waehrung(k[1]), format_waehrung(k[3])
})


-- -----------------------------------------------------------------------------
-- 2. finanz/steuern.e - Einkommensteuer (§ 32a EStG) & Mehrwertsteuer
-- -----------------------------------------------------------------------------
puts(1, "--- 2. finanz/steuern.e ---\n")
sequence est = calc_einkommensteuer(60000.0, 1, 0.0, 2026)
printf(1, "ESt 2026 (zvE 60.000 €, Grundtarif): ESt=%s | Soli=%s | Gesamt=%s\n", {
    format_waehrung(est[1]), format_waehrung(est[2]), format_waehrung(est[4])
})
sequence mwst = calc_mehrwertsteuer(1000.0, 19.0, 1)
printf(1, "MwSt auf 1.000 € Netto (19%%):        Steuer=%s | Brutto=%s\n\n", {
    format_waehrung(mwst[2]), format_waehrung(mwst[3])
})


-- -----------------------------------------------------------------------------
-- 3. finanz/gehalt.e - Brutto-Netto-Rechner & Pendlerpauschale
-- -----------------------------------------------------------------------------
puts(1, "--- 3. finanz/gehalt.e ---\n")
sequence bn = calc_brutto_netto(4500.0, 1)
printf(1, "Brutto 4.500 €/Monat (StKl I) -> Netto: %s | Lohnsteuer: %s | SV: %s\n", {
    format_waehrung(bn[2]), format_waehrung(bn[4]), format_waehrung(bn[12])
})
sequence pendler = calc_pendlerpauschale(32, 220)
printf(1, "Pendlerpauschale (32 km, 220 Tage): %s/Jahr\n\n", {format_waehrung(pendler[2])})


-- -----------------------------------------------------------------------------
-- 4. finanz/rente.e & finanz/zins_anlage.e - Rente, Kindergeld & Zinseszins
-- -----------------------------------------------------------------------------
puts(1, "--- 4. finanz/rente.e & finanz/zins_anlage.e ---\n")
sequence rente = calc_rente(40.0)
printf(1, "Monatsrente (40 EP):                Brutto %s | Netto %s\n", {
    format_waehrung(rente[1]), format_waehrung(rente[3])
})
sequence kg = calc_kindergeld(2)
printf(1, "Kindergeld für 2 Kinder:            %s/Monat (%s/Jahr)\n", {
    format_waehrung(kg[1]), format_waehrung(kg[2])
})
sequence zz = calc_zinseszins(10000.0, 5.0, 15)
printf(1, "Zinseszins (10.000 €, 5%%, 15 J.):   Endkapital %s\n\n", {format_waehrung(zz[1])})


-- -----------------------------------------------------------------------------
-- 5. finanz/wohnen_energie.e & finanz/engine.e - Kaufnebenkosten & JSON-Engine
-- -----------------------------------------------------------------------------
puts(1, "--- 5. finanz/wohnen_energie.e & finanz/engine.e ---\n")
sequence knk = calc_kaufnebenkosten(400000.0, "BY")
printf(1, "Kaufnebenkosten 400.000 € (Bayern): Nebenkosten %s | Gesamt %s\n", {
    format_waehrung(knk[6]), format_waehrung(knk[8])
})

sequence ids = finanz_supported_ids()
printf(1, "finanz/engine.e unterstützt %d JSON-API-Rechner (z. B. '%s', '%s').\n", {
    length(ids), ids[1], ids[2]
})
sequence api_res = finanz_calculate_json("kreditrechner", `{"kreditsumme":25000,"laufzeit_monate":48,"zinssatz":4.2}`)
printf(1, "JSON-Engine Antwort: %s\n", {api_res})
