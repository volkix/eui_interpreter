-- =============================================================================
-- Euphorix Finanzrechner Suite
-- Vollständige Finanz- und Steuerberechnungen nach deutschem Recht
-- =============================================================================

include std/math.e
include std/text.e
include finanz/finanz.e

function eur(atom betrag)
    sequence s = sprintf("%.2f", {betrag})
    for i = 1 to length(s) do
        if s[i] = '.' then s[i] = ',' exit end if
    end for
    return s & " €"
end function

puts(1, "=====================================================================\n")
puts(1, "   EUPHORIX FINANZRECHNER SUITE (Clean-Room VM Engine)\n")
puts(1, "=====================================================================\n\n")

-- 1. Barwert & Inflation
atom bw = calc_barwert(50000.0, 10, 2.0)
printf(1, "1. Barwert (50.000 € in 10 Jahren bei 2%% Inflation): %s\n", {eur(bw)})

-- 2. Ratenkredit
sequence kr = calc_kredit(100000.0, 120, 3.5, 1)
printf(1, "2. Ratenkredit (100.000 € über 10 Jahre bei 3,5%%):\n" &
          "   - Monatsrate:   %s\n" &
          "   - Gesamtaufwand: %s\n" &
          "   - Zinskosten:   %s\n", {eur(kr[1]), eur(kr[2]), eur(kr[3])})

-- 3. Einkommensteuer 2026
sequence est = calc_einkommensteuer(65000.0, 1, 9.0, 2026)
printf(1, "3. Einkommensteuer 2026 (65.000 € zvE, Grundtarif, 9%% KiSt):\n" &
          "   - Tarifliche Steuer: %s\n" &
          "   - Soli:              %s\n" &
          "   - Kirchensteuer:     %s\n" &
          "   - Gesamtbelastung:   %s (Durchschnittssatz: %.2f %%)\n",
          {eur(est[1]), eur(est[2]), eur(est[3]), eur(est[4]), est[5]})

-- 4. Abfindung & Fünftelregelung
sequence abf = calc_abfindung(50000.0, 30000.0, 1, 2026)
printf(1, "4. Abfindungsrechner (§ 34 EStG Fünftelregelung bei 30.000 € Abfindung):\n" &
          "   - Steuer ohne Abfindung: %s\n" &
          "   - Steuer auf Abfindung:  %s\n" &
          "   - Steuerersparnis § 34:  %s\n", {eur(abf[1]), eur(abf[2]), eur(abf[4])})

-- 5. Sparplan
sequence sp = calc_sparen(10000.0, 250.0, 4.0, 15)
printf(1, "5. Sparplan (10.000 € Start, 250 €/Monat, 4%% Zins, 15 Jahre):\n" &
          "   - Endkapital:   %s\n" &
          "   - Einzahlungen: %s\n" &
          "   - Zinsgewinn:   %s\n", {eur(sp[1]), eur(sp[2]), eur(sp[3])})

-- 6. Wärmepumpen-Wirtschaftlichkeit
sequence wp = calc_waermepumpe(20000.0, 11.5, 30.0, 3.8, 28000.0, 50.0)
printf(1, "6. Wärmepumpen-Wirtschaftlichkeit:\n" &
          "   - Netto-Investition:  %s\n" &
          "   - Ersparnis pro Jahr: %s\n" &
          "   - Amortisationszeit:  %.1f Jahre\n", {eur(wp[1]), eur(wp[5]), wp[6]})

puts(1, "\n=====================================================================\n")
puts(1, "  Alle Testberechnungen erfolgreich abgeschlossen.\n")
puts(1, "=====================================================================\n")
