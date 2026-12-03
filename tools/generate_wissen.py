#!/usr/bin/env python3
"""
Erzeugt komplett eigenständige, neutrale, stichpunktartige Hilfetexte (Steckbriefe
aus Eigenschaften, Eckdaten & Kennzahlen – ohne lange Sätze und ohne Fremdformulierungen)
für alle 108 Rechner in html/rechner/wissen.json, website/rechner/wissen.json sowie
tools/calculators.json und website/rechner/calculators.json.
"""

import json
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))

# Alle 108 Rechner: id -> (kurzinfo, [stichpunkte_eigenschaften_und_infos])
WISSEN_FACTS = {
    "abfindungsrechner": (
        "Steuerbelastung und Nettobetrag einer Entlassungsabfindung inkl. Fünftelregelung (§ 34 EStG).",
        [
            "Rechtsgrundlage: Ermäßigte Besteuerung außerordentlicher Einkünfte nach § 34 EStG (Fünftelregelung)",
            "Wirkprinzip: Rechnerische Verteilung auf 5 Jahre mildert die Einkommensteuerprogression",
            "Sozialversicherung: Echte Entlassungsabfindungen sind beitragsfrei (kein Arbeitsentgelt)",
            "Vergleichsansicht: Direkte Gegenüberstellung mit und ohne Abfindung (LSt, Soli, KiSt)",
            "Orientierungswert bei betriebsbedingter Kündigung: ca. 0,5 Monatsgehälter pro Beschäftigungsjahr (§ 1a KSchG)",
        ],
    ),
    "abgabenbelastung-benzin-diesel": (
        "Aufschlüsselung des Kraftstoffpreises in Warenwert, Energiesteuer, CO₂-Abgabe, Bevorratung und MwSt.",
        [
            "Energiesteuer: Fester Mengensteuersatz pro Liter (Benzin höher besteuert als Diesel)",
            "CO₂-Abgabe (BEHG): Emissionsabhängiger Aufschlag pro Liter Kraftstoff",
            "Erdölbevorratungsabgabe (EBV): Geringer Fixbetrag pro Liter zur Krisenvorsorge",
            "Mehrwertsteuer (19 %): Wird auf den Gesamtbetrag inkl. Energiesteuer und CO₂-Preis erhoben",
            "Ergebnis: Anteil staatlicher Abgaben in Euro und Prozent sowie reiner Produktpreis",
        ],
    ),
    "abgeltungsteuer": (
        "Kapitalertragsteuer auf Zinsen, Dividenden und Kursgewinne inkl. Soli, KiSt und Sparerpauschbetrag.",
        [
            "Steuersatz: 25 % Kapitalertragsteuer zzgl. 5,5 % Solidaritätszuschlag (26,375 % ohne KiSt)",
            "Mit Kirchensteuer: Reduzierter Effektivsatz durch Sonderausgabenabzug (8 % → 27,82 %, 9 % → 27,99 %)",
            "Sparerpauschbetrag: 1.000 € (Einzelveranlagung) bzw. 2.000 € (Zusammenveranlagung)",
            "Günstigerprüfung: Bei persönlichem Grenzsteuersatz unter 25 % über Steuererklärung nutzbar",
            "Nichtveranlagungsbescheinigung (NV): Befreit bei Einkommen unterhalb des Grundfreibetrags",
        ],
    ),
    "abzinsungsrechner": (
        "Ermittlung des heutigen Barwerts einer künftigen Einmalzahlung bei gegebenem Abzinsungssatz.",
        [
            "Formel: Barwert = Endwert / (1 + i)^n",
            "Zweck: Bewertung zukünftiger Zahlungen, Rückstellungen oder Forderungen zum Stichtag",
            "Einflussfaktoren: Zinssatz bzw. Kalkulationszins und Laufzeit in Jahren",
            "Ergebnis: Abgezinster Gegenwartswert sowie rechnerischer Zinsabschlag",
        ],
    ),
    "afa-rechner": (
        "Lineare Abschreibung (AfA) von Wirtschaftsgütern über die betriebsgewöhnliche Nutzungsdauer.",
        [
            "Methode: Gleichmäßige Verteilung der Anschaffungskosten über die Nutzungsdauer (§ 7 EStG)",
            "Anschaffungsjahr: Zeitanteilige (pro-rata-temporis) Abschreibung ab Kaufmonat",
            "GWG-Grenze: Geringwertige Wirtschaftsgüter bis 800 € netto sofort absetzbar",
            "Ausgabe: Jährliche AfA-Tabelle mit Abschreibungsbetrag und Restbuchwert pro Jahr",
        ],
    ),
    "aktivrente": (
        "Nettoberechnung für Weiterarbeit im Rentenalter unter Berücksichtigung steuerlicher Freibeträge.",
        [
            "Zielgruppe: Beschäftigte ab Erreichen der Regelaltersgrenze mit zusätzlichem Arbeitsentgelt",
            "Steuerwirkung: Kombination aus Regel-Grundfreibetrag und steuerfreiem Hinzuverdienstanteil",
            "Sozialabgaben: Geänderte Beitragspflichten in Renten- und Arbeitslosenversicherung im Alter",
            "Ergebnis: Monatliche und jährliche Steuer-, Abgaben- und Nettoübersicht",
        ],
    ),
    "altersteilzeit_beamte": (
        "Nettobezüge und Aufstockungsbetrag für Bundesbeamte in der Altersteilzeit.",
        [
            "Besoldungsbasis: Reduzierte Arbeitszeit (z. B. 50 %) plus steuerfreier Altersteilzeitzuschlag",
            "Modelle: Teilzeitmodell (kontinuierlich) oder Blockmodell (Arbeits- und Freistellungsphase)",
            "Progressionsvorbehalt: Steuerfreier Zuschlag erhöht den Steuersatz auf das übrige Einkommen",
            "Ergebnis: Vergleich Vollzeit- vs. Altersteilzeit-Netto inkl. Familien- und Amtszulagen",
        ],
    ),
    "altersteilzeitrechner": (
        "Nettoeinkommen und Arbeitgeber-Aufstockung für Arbeitnehmer in Altersteilzeit.",
        [
            "Mindestaufstockung (AltTZG): Mindestens 20 % des Regelarbeitsentgelts steuer- und SV-frei",
            "Rentenaufstockung: Arbeitgeber zahlt zusätzliche RV-Beiträge auf Basis von mindestens 80 % des Regelarbeitsentgelts",
            "Progressionsvorbehalt: Aufstockungsbetrag wirkt steuersatzerhöhend bei der Einkommensteuer",
            "Ergebnis: Teilzeit-Netto, Aufstockungsbetrag, Gesamtauszahlung und Abgabenübersicht",
        ],
    ),
    "altersvorsorgedepot": (
        "Vermögensentwicklung, staatliche Förderung und Auszahlung eines geförderten Altersvorsorgedepots.",
        [
            "Ansparphase: Kombination aus Eigenbeiträgen, prozentualer staatlicher Zulage und Wertentwicklung",
            "Renditeeffekt: Zinseszins bei laufender Anlage in ETFs/Fonds ohne jährliche Vorabbesteuerung",
            "Auszahlungsphase: Nachgelagerte Besteuerung der Auszahlungen im Ruhestand",
            "Ergebnis: Endkapital, Eigenanteil, Förderanteil und geschätzte Zusatzrente",
        ],
    ),
    "arbeitslosengeld1": (
        "Höhe des monatlichen und täglichen Arbeitslosengeldes I (SGB III) nach Steuerklasse und Kindern.",
        [
            "Leistungssatz: 60 % des pauschalierten Nettoentgelts (67 % mit mindestens einem Kind)",
            "Bemessungsgrenze: Begrenzt auf die Beitragsbemessungsgrenze der Arbeitslosenversicherung",
            "Bezugsdauer: 6 bis 12 Monate (ab 50 Jahren gestaffelt bis maximal 24 Monate)",
            "Sperrzeit: Bis zu 12 Wochen bei Eigenkündigung ohne wichtigen Grund (§ 159 SGB III)",
            "Steuer: ALG I ist steuerfrei, unterliegt jedoch dem Progressionsvorbehalt",
        ],
    ),
    "arbeitszeitrechner": (
        "Ermittlung der täglichen Nettoarbeitszeit nach Abzug aller Pausen gemäß Arbeitszeitgesetz.",
        [
            "Gesetzliche Pausen (ArbZG): Mindestens 30 Min. ab > 6 Std. und 45 Min. ab > 9 Std. Arbeitszeit",
            "Höchstarbeitszeit: Regulär 8 Std./Tag (Ausnahme bis 10 Std. mit Ausgleichszeitraum)",
            "Ruhezeit: Mindestens 11 Stunden ununterbrochen zwischen zwei Arbeitstagen",
            "Ausgabe: Brutto-Präsenzzeit, Pausen-Summe und exakte Nettoarbeitszeit",
        ],
    ),
    "asylrechner": (
        "Grundleistungen nach dem Asylbewerberleistungsgesetz (AsylbLG) je Haushaltszusammensetzung.",
        [
            "Leistungsbestandteile: Notwendiger Bedarf (Sach-/Geldleistung) + notwendiger persönlicher Bedarf",
            "Bedarfsstufen: Staffelung nach Alleinstehenden, Paaren, Gemeinschaftsunterkunft und Altersgruppen der Kinder",
            "Ausgabe: Monatliche und jährliche Gesamtleistung aufgeteilt in Bar- und Sachanteil",
        ],
    ),
    "autofinanzierung": (
        "Kostenvergleich zwischen Barzahlung (mit Rabatt), Ratenkredit und Ballon-/Drei-Wege-Finanzierung.",
        [
            "Finanzierungsarten: Klassischer Ratenkredit vs. Schlussraten-Finanzierung (Ballonkredit)",
            "Rabattvergleich: Barzahler-Rabatt bei externem Kredit oft günstiger als Händler-0-%-Finanzierung",
            "Kennzahlen: Monatsrate, Zinskosten, Gesamtaufwand und effektiver Preisvorteil",
            "Hinweis: Optionale Restschuldversicherungen erhöhen die effektiven Gesamtkosten deutlich",
        ],
    ),
    "autokostenvergleich": (
        "Betriebskosten- und Gesamtkostenvergleich zwischen Verbrenner (Benzin/Diesel) und Elektroauto.",
        [
            "Energievergleich: Kraftstoffverbrauch (l/100 km) gegen Stromverbrauch (kWh/100 km) und Ladepreis",
            "Fixkosten: Kfz-Steuer (E-Autos zeitweise steuerbefreit), Versicherung und Wartungsaufwand",
            "Anschaffung: Berücksichtigung von Kaufpreisdifferenz, Förderprämien und Haltedauer",
            "Ausgabe: Kosten pro 100 km, Jahreskosten und Amortisationszeitpunkt",
        ],
    ),
    "barwertrechner": (
        "Heutiger Gegenwert (Barwert) eines zukünftigen Betrags unter Berücksichtigung von Inflation oder Zins.",
        [
            "Formel: Barwert = Zukunftswert / (1 + Zinssatz)^Jahre",
            "Einsatz: Vergleich heutiger Kaufkraft mit zukünftigen Auszahlungen oder Lebensversicherungen",
            "Parameter: Zielbetrag, Zeitraum in Jahren und erwarteter Zinssatz bzw. Inflationsrate",
        ],
    ),
    "bav-rechner": (
        "Entgeltumwandlung in die betriebliche Altersvorsorge (bAV) mit Nettoaufwand und Rentenauswirkung.",
        [
            "Steuer- & SV-Freiheit: Beiträge aus Brutto bis 4 % der BBG RV sozialabgabenfrei, bis 8 % steuerfrei",
            "Arbeitgeberzuschuss: Gesetzlicher Pflichtzuschuss von mindestens 15 % bei SV-Ersparnis (§ 1a BetrAVG)",
            "Auszahlungsphase: Nachgelagerte Besteuerung sowie volle KV-/PV-Beiträge oberhalb des KV-Freibetrags",
            "Nebeneffekt: Geringere gesetzliche RV-Entgeltpunkte durch reduziertes SV-Brutto",
        ],
    ),
    "beitragsbemessungsgrenzen": (
        "Übersicht aktueller Rechengrößen, Beitragsbemessungsgrenzen und Durchschnittsentgelte (2026).",
        [
            "Renten- & Arbeitslosenversicherung (BBG 2026): 101.400 €/Jahr (8.450 €/Monat, bundeseinheitlich)",
            "Kranken- & Pflegeversicherung (BBG 2026): 69.750 €/Jahr (5.812,50 €/Monat)",
            "Versicherungspflichtgrenze (JAEG 2026): 77.400 €/Jahr",
            "Vorläufiges Durchschnittsentgelt RV (2026): 51.944 €/Jahr | Bezugsgröße: 47.460 €/Jahr",
        ],
    ),
    "brutto-netto-rechner": (
        "Schnelle Berechnung von Nettogehalt, Lohnsteuer, Soli, Kirchensteuer und Sozialabgaben.",
        [
            "Steuerklassen I–VI: Berücksichtigung von Grundfreibetrag, Splitting und Entlastungsbetrag",
            "Sozialversicherung (AN-Anteil): RV (9,3 %), AV (1,3 %), KV (7,3 % + halber Zusatzbeitrag), PV (inkl. Kinderstaffel)",
            "Kirchensteuer: 8 % (BY/BW) oder 9 % (übrige Bundesländer), optional 0 %",
            "Ergebnis: Monatliches und jährliches Netto sowie alle Einzelabzüge",
        ],
    ),
    "buergergeld": (
        "Anspruchsberechnung für Bürgergeld (SGB II) inkl. Regelbedarf, Mehrbedarf, Miete und Einkommensanrechnung.",
        [
            "Regelsätze (2026): Alleinstehende 563 €, Partner 506 €, Kinder nach Alter (357 € / 390 € / 471 € / 451 €)",
            "Kosten der Unterkunft (KdU): Angemessene Kaltmiete, Nebenkosten und Heizkosten",
            "Mehrbedarfe: Zuschläge u. a. für Alleinerziehende, Schwangere oder dezentrale Warmwasserbereitung",
            "Einkommensfreibeträge: 100 € Grundfreibetrag + gestaffelte prozentuale Erwerbstätigenfreibeträge",
        ],
    ),
    "dispokredit": (
        "Tagesgenaue Zinskostenberechnung für Kontoüberziehungen (Dispositionskredit).",
        [
            "Zinsmethode: Deutsche kaufmännische Zinsmethode (30/360 Tage)",
            "Formel: Zinsen = Überziehungsbetrag × Zinssatz × Tage / 36.000",
            "Eigenschaften: Jederzeit verfügbar ohne feste Tilgung, jedoch typischerweise hohe Sollzinsen",
            "Tipp: Bei längerfristigem Bedarf ist eine Umschuldung in einen Ratenkredit deutlich günstiger",
        ],
    ),
    "ehegattenunterhalt": (
        "Orientierungsberechnung zum Trennungs- und nachehelichen Ehegattenunterhalt nach bereinigtem Netto.",
        [
            "Berechnungsgrundlage: Bereinigtes Nettoeinkommen beider Ehepartner (abzgl. berufsbedingter Kosten & Kindesunterhalt)",
            "Erwerbstätigenbonus: Typischerweise 1/10 (10 %) Abzug vom Erwerbseinkommen (je nach OLG-Leitlinien)",
            "Halbteilungsgrundsatz: Differenzmethode (45 % / 50 % der Einkommensdifferenz)",
            "Selbstbehalt: Gesetzlicher Eigenbedarf des Unterhaltspflichtigen (Erwerbstätige vs. Nichterwerbstätige)",
        ],
    ),
    "einkommensteuer": (
        "Berechnung der tariflichen Einkommensteuer (§ 32a EStG), Solidaritätszuschlag, Kirchensteuer und Steuersätze.",
        [
            "Grundfreibetrag (2026): 12.348 € (Grundtarif) bzw. 24.696 € (Splittingtarif)",
            "Tarifzonen: Progressiver Verlauf von 14 % Eingangssteuersatz über 42 % Spitzensteuersatz bis 45 % Reichensteuer",
            "Solidaritätszuschlag: 5,5 % der ESt erst ab Freigrenze von 20.350 € (Grundtarif) / 40.700 € (Splitting)",
            "Kennzahlen: Durchschnittssteuersatz, Grenzsteuersatz, Gesamtsteuer und Netto-Einkommen",
        ],
    ),
    "elterngeldrechner": (
        "Berechnung von Basiselterngeld und ElterngeldPlus anhand des vorangehenden Nettoeinkommens.",
        [
            "Basiselterngeld: 300 € (Mindestbetrag) bis 1.800 € (Höchstbetrag), i. d. R. 65 %–67 % des Elterngeld-Nettos",
            "ElterngeldPlus: Halber Monatsbetrag (150 €–900 €) bei doppelter Bezugsdauer; vorteilhaft bei Teilzeit",
            "Bezugsdauer: Bis zu 14 Monate Basiselterngeld inkl. 2 Partnermonaten (plus Partnerschaftsbonus)",
            "Zuschläge: Geschwisterbonus (+10 %, min. 75 €) und Mehrlingszuschlag (300 € je weiteres Kind)",
        ],
    ),
    "elternunterhalt": (
        "Prüfung der Unterhaltspflicht gegenüber pflegebedürftigen Eltern unter Berücksichtigung der 100.000-€-Grenze.",
        [
            "Angehörigen-Entlastungsgesetz: Unterhaltspflicht erst ab Jahresbruttoeinkommen > 100.000 € (pro Kind)",
            "Einkommensbereinigung: Abzug von Steuern, Sozialabgaben, Altersvorsorge, Krediten und berufsbedingten Kosten",
            "Selbstbehalt: Erhöhter Familienselbstbehalt des unterhaltspflichtigen Kindes und Ehepartners",
            "Ergebnis: Leistungsfähigkeit und maximaler monatlicher Unterhaltsbeitrag",
        ],
    ),
    "entnahmeplan": (
        "Auszahlungsdauer, monatliche Rente oder Restkapital eines verzinsten Kapital-Entnahmeplans.",
        [
            "Varianten: Kapitalverzehr über festen Zeitraum vs. Kapitalerhalt (ewige Rente aus Zinserträgen)",
            "Parameter: Startkapital, Zinssatz, Entnahmerate, Laufzeit und optionale Abgeltungsteuer",
            "Dynamik: Optionaler Inflations- oder Dynamikausgleich der Entnahmen",
            "Ausgabe: Monatliche Auszahlung, Gesamtauszahlung, Zinsertrag und Restkapital",
        ],
    ),
    "erbschaftsteuer": (
        "Berechnung der Erbschaft- und Schenkungsteuer nach Steuerklasse, Verwandtschaftsgrad und Freibeträgen.",
        [
            "Persönliche Freibeträge (alle 10 Jahre): Ehepartner 500.000 €, Kinder 400.000 €, Enkel 200.000 €, übrige 20.000 €",
            "Steuerklassen I–III: Steuersätze je nach Klasse und steuerpflichtigem Erwerb zwischen 7 % und 50 %",
            "Nachlassverbindlichkeiten: Abzug von Schulden und Beerdigungskosten (Pauschale 15.000 €)",
            "Immobilien: Steuerbefreiung für selbstgenutztes Familienheim unter gesetzlichen Bedingungen möglich",
        ],
    ),
    "erbscheinrechner": (
        "Notar- und Gerichtskosten für die Beantragung eines Erbscheins nach dem Gerichts- und Notarkostengesetz (GNotKG).",
        [
            "Bemessungsgrundlage: Reinwert des Nachlasses (Vermögen abzgl. Nachlassschulden)",
            "Gebührenstruktur: Zwei volle Gebühren (1,0 für eidesstattliche Versicherung + 1,0 für Erbscheinerteilung)",
            "Kostenersparnis: Bei notariellem Testament oder Erbvertrag ist ein Erbschein meist entbehrlich",
            "Ausgabe: Aufschlüsselung von Nachlassgericht, Notar, Auslagen und MwSt.",
        ],
    ),
    "erwerbsminderungsrente": (
        "Abschätzung der gesetzlichen Rente bei voller oder teilweiser Erwerbsminderung inkl. Zurechnungszeit.",
        [
            "Leistungsstufen: Volle EM-Rente (< 3 Std./Tag arbeitsfähig) bzw. halbe EM-Rente (3 bis < 6 Std./Tag)",
            "Zurechnungszeit: Rechnerische Verlängerung der Beitragsjahre bis zur regulären Altersgrenze",
            "Abschläge: 0,3 % pro Monat vor Referenzalter, gedeckelt auf maximal 10,8 %",
            "Voraussetzung: Allgemeine Wartezeit von 5 Jahren sowie 3 Jahre Pflichtbeiträge in den letzten 5 Jahren",
        ],
    ),
    "fahrradleasing": (
        "Nettobelastung und Gesamtersparnis beim Dienstrad-Leasing per Gehaltsumwandlung.",
        [
            "0,25-%-Regel: Geldwerter Vorteil für private Nutzung beträgt monatlich 0,25 % der geviertelten UVP (gerundet)",
            "Vorteil: Einsparung bei Lohnsteuer und Sozialabgaben gegenüber dem Privatkauf",
            "Nebenwirkungen: Leicht reduzierte gesetzliche RV-Ansprüche durch geringeres SV-Brutto",
            "Laufzeitende: Optionaler vergünstigter Kaufpreis (Restwert) nach typischerweise 36 Monaten",
        ],
    ),
    "firmenwagenrechner": (
        "Geldwerter Vorteil und monatliche Nettokosten eines Dienstwagens nach 1-%-Methode (inkl. E-Auto-Förderung).",
        [
            "1-%-Methode: 1 % des Bruttolistenpreises monatlich + 0,03 % pro Entfernungskilometer Wohnung–Arbeitsstätte",
            "Elektrofahrzeuge: Reduzierung auf 0,25 % (bis Preisgrenze) bzw. 0,5 % (Plug-in-Hybride / teurere E-Autos)",
            "Alternative: Einzelnachweis über ordnungsgemäßes Fahrtenbuch bei geringer Privatnutzung",
            "Ausgabe: Monatlicher geldwerter Vorteil, zusätzliche Steuer-/SV-Belastung und Nettoauswirkung",
        ],
    ),
    "frugalisten-rechner": (
        "Benötigtes Kapital und Ansparzeit bis zur finanziellen Unabhängigkeit (FIRE / vorzeitige Auszeit).",
        [
            "Kernparameter: Monatlicher Lebensbedarf, Sparquote, Rendite in Anspar- und Entnahmephase",
            "4-%-Orientierung: Verhältnis von laufenden Ausgaben zu nachhaltiger Entnahmerate",
            "Ausgabe: Zielvermögen, erforderliche Sparjahre und voraussichtlicher Zeitpunkt der Unabhängigkeit",
        ],
    ),
    "gehaltsrechner": (
        "Umfassende Brutto-Netto-Berechnung (2025/2026/2027) inkl. PKV, Firmenwagen, Kinderfreibetrag und Sonderzahlungen.",
        [
            "Steuerjahre: Aktualisierte EStG-Tarife für 2025, 2026 und 2027",
            "Krankenversicherung: Wahlweise GKV (mit individuellem Zusatzbeitrag) oder PKV (mit AG-Zuschuss)",
            "Sonderfaktoren: Geldwerter Vorteil, Freibeträge, Einmalzahlungen/Bonus und Kinderzahl (PV-Staffel)",
            "Ausgabe: Detaillierte Monats- und Jahresabrechnung inkl. Arbeitgeber-Gesamtkosten",
        ],
    ),
    "gehaltsrechner_beamte": (
        "Netto-Besoldung für Bundesbeamte nach Besoldungsgruppen (A/B/W/R), Erfahrungsstufen und Familienzuschlag.",
        [
            "Besoldungstabelle: Grundgehalt nach Besoldungsgruppe und Erfahrungsstufe",
            "Zulagen: Familienzuschlag (Stufe 1 / Kinder), Amts- und Stellenzulagen",
            "Abzüge: Lohnsteuer, Soli und Kirchensteuer (keine gesetzliche RV/AV; PKV separat)",
            "Ausgabe: Brutto- und Nettobesoldung pro Monat und Jahr",
        ],
    ),
    "gewerbesteuerrechner": (
        "Gewerbesteuer für Einzelunternehmen, Personengesellschaften und Kapitalgesellschaften nach Gemeinde-Hebesatz.",
        [
            "Steuermesszahl: Einheitlich 3,5 % auf den abgerundeten Gewerbeertrag",
            "Freibetrag: 24.500 € für Einzelunternehmen und Personengesellschaften (0 € für GmbH/UG/AG)",
            "Hebesatz: Gemeindespezifischer Faktor (Mindesthebesatz 200 %, Großstädte oft 400 %–500 %)",
            "ESt-Anrechnung: Anrechnung bis Faktor 4,0 des Steuermessbetrags auf die Einkommensteuer (§ 35 EStG)",
        ],
    ),
    "gleitzonenrechner": (
        "Reduzierte Arbeitnehmer-Sozialabgaben im Übergangsbereich (Midijob zwischen Minijob-Grenze und 2.000 €).",
        [
            "Einkommenskorridor (2026): Oberhalb der Minijob-Grenze (603 €) bis 2.000 € Monatsbrutto",
            "Beitragsentlastung: Gleitend ansteigender Arbeitnehmeranteil statt vollem Regelsatz",
            "Rentenanspruch: Volle Entgeltpunkte auf Basis des tatsächlichen Bruttoentgelts",
            "Ausgabe: AN-/AG-Sozialabgaben, Ersparnis gegenüber regulärer Beschäftigung und Nettolohn",
        ],
    ),
    "grundbuch-notar-rechner": (
        "Notar- und Grundbuchgebühren beim Immobilienkauf nach dem Gerichts- und Notarkostengesetz (GNotKG).",
        [
            "Richtwert: Gesamtgebühren typischerweise ca. 1,5 % bis 2,0 % des Kaufpreises",
            "Notarposten: Beurkundung Kaufvertrag, Vollzug, Betreuung, ggf. Grundschuldbestellung & Notaranderkonto",
            "Grundbuchamt: Auflassungsvormerkung, Eigentumsumschreibung und Grundschuldeintragung",
            "Ausgabe: Detaillierte Einzelposten inkl. Auslagenpauschale und 19 % Umsatzsteuer",
        ],
    ),
    "grunderwerbsteuer": (
        "Grunderwerbsteuer beim Kauf von Grundstücken und Immobilien nach Bundesland.",
        [
            "Steuersätze nach Bundesland: Zwischen 3,5 % (Bayern) und 6,5 % (z. B. NRW, Brandenburg, Saarland, SH, Thüringen)",
            "Bemessungsgrundlage: Notariell beurkundeter Kaufpreis (bewegliches Inventar ggf. herausrechenbar)",
            "Fälligkeit: Einmalige Zahlung nach Kaufvertrag; Unbedenklichkeitsbescheinigung Voraussetzung für Grundbucheintrag",
        ],
    ),
    "grundrente": (
        "Prüfung und Abschätzung des Grundrentenzuschlags anhand von Jahresbruttoeinkommen und Versicherungsjahren.",
        [
            "Mindestzeit: Mindestens 33 Jahre Grundrentenzeiten (voller Zuschlag ab 35 Jahren)",
            "Entgeltpunkte-Bandbreite: Durchschnittlich 0,3 bis unter 0,8 EP/Jahr in den Grundrentenbewertungszeiten",
            "Einkommensprüfung: Automatische Anrechnung von Einkommen oberhalb gesetzlicher Freibeträge (Single / Paar)",
            "Ausgabe: Voraussichtlicher monatlicher Grundrentenzuschlag und Gesamtrechnung",
        ],
    ),
    "grundrente_entgeltpunkte": (
        "Detailberechnung des Grundrentenzuschlags direkt auf Basis individueller Jahres-Entgeltpunkte.",
        [
            "Bewertungsbasis: Exakte Erfassung der jährlichen Entgeltpunkte (EP) je Versicherungsjahr",
            "Aufwertung: Erhöhung des Durchschnitts auf bis zu 80 % (max. 0,8 EP), anschließend Kürzung um 12,5 %",
            "Berücksichtigungszeiten: Kindererziehungs- und Pflegezeiten zählen zu den Grundrentenzeiten",
            "Ausgabe: Zusätzliche Entgeltpunkte und monatlicher Brutto-/Netto-Zuschlag",
        ],
    ),
    "grundsicherung": (
        "Anspruch auf Grundsicherung im Alter und bei voller Erwerbsminderung (SGB XII).",
        [
            "Bedarf: Regelbedarf + angemessene Kosten für Unterkunft und Heizung + ggf. Mehrbedarfe",
            "Einkommensanrechnung: Alters-/EM-Renten, Zusatzrenten und sonstige Einkünfte (inkl. Freibetrag bei 33 Jahren Grundrentenzeiten)",
            "Schonvermögen: Gesetzlicher Vermögensfreibetrag (10.000 € pro erwachsene Person)",
            "Ausgabe: Monatlicher Aufstockungsbetrag und Gesamteinkommen",
        ],
    ),
    "grundsicherungsgeld": (
        "Bedarfsermittlung und Einkommensanrechnung für Grundsicherungsgeld (SGB II) je Haushalt.",
        [
            "Bedarfsbestandteile: Regelsätze je Haushaltsmitglied, Unterkunftskosten, Heizung und Mehrbedarfe",
            "Einkommen: Anrechnung von Erwerbseinkommen (abzgl. Freibeträge), Kindergeld und Unterhalt",
            "Ausgabe: Gesamtbedarf, anrechenbares Einkommen und monatlicher Auszahlungsbetrag",
        ],
    ),
    "haushaltsnahe_dienstleistung": (
        "Direkter Einkommensteuerabzug für Minijob-Haushaltshilfen, Dienstleister und Handwerker (§ 35a EStG).",
        [
            "Haushaltsnaher Minijob: 20 % der Kosten, maximal 510 € Steuerermäßigung pro Jahr",
            "Haushaltsnahe Dienstleistungen: 20 % der Arbeitskosten, maximal 4.000 € pro Jahr",
            "Handwerkerleistungen (Renovierung/Wartung): 20 % der Lohn- und Fahrtkosten, maximal 1.200 € pro Jahr",
            "Voraussetzung: Rechnung und unbare Zahlung per Überweisung (keine Barzahlung)",
        ],
    ),
    "haushaltsrechner": (
        "Monatliche Einnahmen-Ausgaben-Bilanz zur Ermittlung des frei verfügbaren Budgets.",
        [
            "Einnahmen: Nettogehälter, Kindergeld, Mieteinnahmen und weitere laufende Einkünfte",
            "Ausgaben: Wohnen, Nebenkosten, Lebenshaltung, Mobilität, Versicherungen, Kredite und Rücklagen",
            "Ergebnis: Gesamteinnahmen, Gesamtausgaben und monatlicher Überschuss bzw. Fehlbetrag",
        ],
    ),
    "hypothek": (
        "Baufinanzierungsrechner mit Monatsrate, Restschuld nach Zinsbindung und jährlichem Tilgungsplan.",
        [
            "Annuitätendarlehen: Konstante Monatsrate aus anfänglichem Sollzins plus Tilgungssatz",
            "Zinsbindung: Exakte Berechnung der Restschuld zum Ende der Zinsbindungsfrist",
            "Sondertilgungen: Optionale jährliche Extrazahlungen verkürzen Laufzeit und Zinskosten deutlich",
            "Ausgabe: Monatsrate, Gesamtzins, Volltilgungsdauer und Jahres-Tilgungsplan",
        ],
    ),
    "hypothekenvergleich": (
        "Direkte Gegenüberstellung zweier Baufinanzierungsangebote nach Rate, Restschuld und Zinskosten.",
        [
            "Vergleichsparameter: Sollzins, anfängliche Tilgung, Zinsbindungsdauer und Sondertilgung",
            "Kennzahlen: Monatliche Belastung, Restschuld am Ende der Bindung und Gesamtaufwand",
            "Nutzen: Sofortige Sichtbarkeit der Zinsersparnis zwischen zwei Bankangeboten",
        ],
    ),
    "immobilienrechner": (
        "Gesamtkosten- und Finanzierungskalkulation für den Kauf einer Immobilie inkl. aller Nebenkosten.",
        [
            "Kaufnebenkosten: Grunderwerbsteuer (bundeslandabhängig), Notar, Grundbuch und Maklercourtage",
            "Finanzierungsbedarf: Gesamtkosten abzgl. eingesetztem Eigenkapital",
            "Laufende Rate: Monatliche Annuität aus Darlehen, Sollzins und anfänglicher Tilgung",
        ],
    ),
    "inflationsrechner": (
        "Kaufkraftverlust von Geldvermögen und Preisentwicklung über wählbare Zeiträume.",
        [
            "Kaufkraftformel: Reale Kaufkraft = Betrag / (1 + Inflationsrate)^Jahre",
            "Preissteigerung: Künftiger Preis = Heutiger Preis × (1 + Inflationsrate)^Jahre",
            "Vergleich: Optionaler Abgleich mit realer Verzinsung einer Geldanlage (Realzins)",
        ],
    ),
    "kalte-progression": (
        "Auswirkung von Inflation und progressivem Steuertarif auf die reale Kaufkraft nach Gehaltserhöhung.",
        [
            "Mechanismus: Nominale Lohnsteigerung zum Inflationsausgleich führt zu höherem Durchschnittssteuersatz",
            "Effekt: Ohne Tarifanpassung sinkt trotz Gehaltsplus das reale Nettoeinkommen",
            "Ausgabe: Nominale vs. reale Einkommensveränderung und rechnerischer Kaufkraftverlust",
        ],
    ),
    "kapitalanlage-immobilie": (
        "Rendite-, Cashflow- und Steuerabschätzung für eine vermietete Anlageimmobilie.",
        [
            "Erträge: Jahreskaltmiete und Brutto-/Nettomietrendite bezogen auf Gesamtinvestition",
            "Aufwendungen: Zinsen, Tilgung, nicht umlagefähige Nebenkosten, Instandhaltungsrücklage und AfA",
            "Risikofaktoren: Mietausfall, Zinsänderungsrisiko nach Bindungsende und Sanierungspflichten",
        ],
    ),
    "kindergeldrechner": (
        "Monatliches und jährliches Kindergeld nach Anzahl der Kinder sowie Abgleich mit dem Kinderfreibetrag.",
        [
            "Kindergeldsatz (2026): Einheitlich 259 € pro Monat und Kind",
            "Altersgrenze: Grundsätzlich bis 18 Jahre (in Ausbildung/Studium bis 25 Jahre)",
            "Günstigerprüfung: Finanzamt prüft automatisch, ob Kindergeld oder Kinderfreibetrag günstiger ist",
        ],
    ),
    "kinderzuschlagrechner": (
        "Anspruchsprüfung und Höhe des Kinderzuschlags (KiZ) für Familien mit kleinem bis mittlerem Einkommen.",
        [
            "Höchstbetrag (2026): Bis zu 297 € pro Monat und Kind zusätzlich zum Kindergeld",
            "Mindesteinkommen: 900 € Brutto (Paare) bzw. 600 € Brutto (Alleinerziehende)",
            "Einkommensanrechnung: Elterneinkommen über dem eigenen SGB-II-Bedarf mindert den KiZ um 45 %",
            "Zusatzvorteil: Berechtigt regelmäßig zu Leistungen für Bildung und Teilhabe (BuT)",
        ],
    ),
    "kindesunterhalt": (
        "Unterhaltsberechnung nach Düsseldorfer Tabelle je Einkommensgruppe und Altersstufe der Kinder.",
        [
            "Altersstufen: 0–5 Jahre, 6–11 Jahre, 12–17 Jahre sowie volljährige Kinder ab 18 Jahre",
            "Kindergeldanrechnung: Bei Minderjährigen wird hälftiges Kindergeld vom Tabellenbetrag abgezogen (Zahlbetrag)",
            "Bedarfskontrollbetrag & Selbstbehalt: Schutz des notwendigen Eigenbedarfs des Unterhaltspflichtigen",
            "Mangelfall: Anteilige Verteilung bei Unterschreiten des Selbstbehalts",
        ],
    ),
    "klimahysterie": (
        "Einordnung von CO₂-Kennzahlen und Energie-Vergleichswerten.",
        [
            "Inhalt: Gegenüberstellung von Emissions- und Verbrauchskennzahlen",
            "Zweck: Veranschaulichung von Größenordnungen rund um Energieverbrauch und CO₂-Bilanz",
        ],
    ),
    "klimapaket_kosten": (
        "Jährliche Mehrkosten durch CO₂-Bepreisung bei Kraftstoff (Benzin/Diesel) und Heizenergie (Gas/Heizöl).",
        [
            "CO₂-Preis (BEHG): Preis pro Tonne CO₂ schlägt sich direkt auf Liter/kWh-Preise nieder",
            "Faktoren: Jahresfahrleistung, Verbrauch, Wohnfläche/Heizverbrauch und Energieträger",
            "Ausgabe: Zusätzliche jährliche Belastung für Mobilität, Heizung und Summe",
        ],
    ),
    "krankengeldrechner": (
        "Höhe des gesetzlichen Krankengeldes nach Ablauf der 6-wöchigen Entgeltfortzahlung.",
        [
            "Höhe: 70 % des Bruttoarbeitsentgelts, maximal 90 % des Nettoentgelts (gedeckelt auf KV-BBG)",
            "Abzüge: Arbeitnehmeranteile zu Renten-, Arbeitslosen- und Pflegeversicherung (KV beitragsfrei)",
            "Bezugsdauer: Bis zu 78 Wochen innerhalb von 3 Jahren wegen derselben Krankheit",
            "Steuer: Krankengeld ist steuerfrei, unterliegt jedoch dem Progressionsvorbehalt",
        ],
    ),
    "krankenversicherungsbeitrag": (
        "Monatlicher GKV- und Pflegeversicherungsbeitrag für Selbstständige und freiwillig Versicherte.",
        [
            "Beitragssatz: 14,6 % (mit Krankengeld) bzw. 14,0 % (ohne Krankengeld) zzgl. kassenindividuellem Zusatzbeitrag",
            "Bemessungsgrenzen: Mindestbemessungsgrundlage bis max. Beitragsbemessungsgrenze KV (5.812,50 €/Monat)",
            "Pflegeversicherung: Allgemeiner Satz inkl. Beitragszuschlag für Kinderlose bzw. Abschläge ab 2 Kindern",
        ],
    ),
    "kreditrechner": (
        "Monatsrate, Zinskosten, Gesamtaufwand und Effektivzins für klassische Ratenkredite.",
        [
            "Annuität: Feste monatliche Rate aus sinkendem Zinsanteil und steigendem Tilgungsanteil",
            "Zwei Modi: Berechnung der Rate aus Zinssatz oder umgekehrt des Effektivzinses aus vorgegebener Rate",
            "Parameter: Kreditsumme, Laufzeit in Monaten und Nominal-/Effektivzins",
        ],
    ),
    "kurzarbeitergeld": (
        "Nettoeinkommen und Kurzarbeitergeld (KUG) bei vorübergehendem Arbeitsausfall.",
        [
            "Leistungssatz: 60 % der Nettoentgeltdifferenz (67 % mit mindestens einem Kind auf der Steuerkarte)",
            "Berechnung: Soll-Netto abzgl. Ist-Netto ergibt die pauschalierten Ausfallbezüge",
            "Steuer: KUG ist steuerfrei, unterliegt aber dem Progressionsvorbehalt (Pflicht zur Steuererklärung ab 410 €/Jahr)",
        ],
    ),
    "leasingrechner": (
        "Monatliche Leasingrate und Gesamtkosten aus Kaufpreis, Anzahlung, Restwert, Laufzeit und Zinssatz.",
        [
            "Kostenbestandteile: Wertverlust (Anschaffungspreis minus Restwert) plus Finanzierungskosten",
            "Leasingfaktor: Verhältnis von Monatsrate zu Bruttolistenpreis als Vergleichskennzahl",
            "Praxishinweis: Rückgabeprotokoll und Restwertrisiko (Kilometer- vs. Restwertleasing) beachten",
        ],
    ),
    "leibrente": (
        "Monatliche Immobilien-Leibrente (Verrentung) nach Immobilienwert, Alter, Geschlecht und Wohnrecht.",
        [
            "Prinzip: Eigentumsübertragung gegen lebenslanges Wohnrecht und monatliche Rentenzahlung",
            "Bewertung: Verkehrswert abzgl. Barwert des Wohnrechts (Sterbetafel & Abzinsungsfaktor)",
            "Steuer: Besteuerung nur mit dem altersabhängigen niedrigen Ertragsanteil (§ 22 EStG)",
        ],
    ),
    "lohnkostenrechner": (
        "Gesamte Arbeitgeber-Lohnkosten inkl. AG-Sozialversicherungsanteilen und Umlagen U1, U2, Insolvenzgeld.",
        [
            "AG-Sozialabgaben: Jeweils hälftiger Anteil an RV, AV, KV (inkl. Zusatzbeitrag) und PV",
            "Umlagen: U1 (Entgeltfortzahlung Krankheit, bis 30 Mitarbeiter), U2 (Mutterschaft), Insolvenzgeldumlage",
            "Ergebnis: Monatliche und jährliche Arbeitgeber-Gesamtkosten sowie Lohnnebenkosten-Quote",
        ],
    ),
    "mehrere-einkommen": (
        "Steuerliche Gesamtauswirkung bei Zusammentreffen mehrerer Einkunftsarten (Lohn, Rente, Vermietung, Gewerbe).",
        [
            "Gesamtbetrag der Einkünfte: Addition aller steuerpflichtigen Einkünfte bestimmt das gemeinsame zvE",
            "Progressionseffekt: Zusätzliche Einkünfte werden mit dem persönlichen Grenzsteuersatz belastet",
            "Ausgabe: Gesamte Einkommensteuer, Soli, Kirchensteuer und Nettoeinkommen über alle Quellen",
        ],
    ),
    "mehrwertsteuerrechner": (
        "Bidirektionale Umrechnung zwischen Nettobetrag, Umsatzsteuer (19 % / 7 % / frei) und Bruttobetrag.",
        [
            "Steuersätze: Regelsteuersatz 19 %, ermäßigter Satz 7 % sowie beliebiger eigener Prozentsatz",
            "Richtungen: Netto → Brutto, Brutto → Netto oder Berechnung direkt aus dem Steuerbetrag",
            "Formeln: Brutto = Netto × (1 + Satz) | Netto = Brutto / (1 + Satz)",
        ],
    ),
    "mieten-oder-kaufen": (
        "Langfristiger Vermögensvergleich zwischen Immobilienkauf (Kredit + Nebenkosten) und Mieten mit Geldanlage.",
        [
            "Käuferseite: Kaufpreis, Nebenkosten, Darlehenszins, Tilgung, Instandhaltung und Wertentwicklung",
            "Mieterseite: Kaltmiete, jährliche Mietsteigerung und Rendite des alternativ angelegten Eigenkapitals",
            "Ergebnis: Gegenüberstellung des Endvermögens nach Ablauf des Betrachtungszeitraums",
        ],
    ),
    "mietrechner": (
        "Langzeit-Mietkostenbilanz über mehrere Jahre unter Berücksichtigung jährlicher Mietsteigerungen.",
        [
            "Parameter: Aktuelle Kaltmiete, jährliche Steigerungsrate (%) und Betrachtungsdauer",
            "Ausgabe: Endmiete am Ende der Laufzeit und kumulierte Gesamtausgaben für Miete",
        ],
    ),
    "mindestlohnrechner": (
        "Monatsbrutto, Jahresgehalt und Stundenlohn auf Basis des gesetzlichen Mindestlohns.",
        [
            "Gesetzlicher Mindestlohn (2026): 13,90 € brutto pro Arbeitsstunde",
            "Monatsformel: Stundenlohn × Wochenstunden × 13 / 3 (entspricht Faktor 4,333 Wochen/Monat)",
            "Ausgabe: Monatliches und jährliches Brutto sowie Vergleich zur regulären Arbeitszeit",
        ],
    ),
    "minijob": (
        "Abgaben für Arbeitgeber und Arbeitnehmer sowie Nettoauszahlung bei geringfügiger Beschäftigung.",
        [
            "Verdienstgrenze (2026): Dynamisch an den Mindestlohn gekoppelt (603 €/Monat)",
            "Arbeitnehmer: Steuer- und sozialversicherungsfrei; optionaler RV-Eigenanteil (3,6 %) mit Befreiungsmöglichkeit",
            "Arbeitgeber-Pauschalen: 13 % KV, 15 % RV, 2 % Pauschsteuer plus Umlagen (Privathaushalt ermäßigt)",
        ],
    ),
    "muetterrente": (
        "Zusätzliche Rentenansprüche durch Kindererziehungszeiten für vor und ab 1992 geborene Kinder.",
        [
            "Entgeltpunkte: Bis zu 2,5 EP (vor 1992 geboren) bzw. 3,0 EP (ab 1992 geboren) je Kind",
            "Bewertung: Multiplikation der zusätzlichen Entgeltpunkte mit dem aktuellen Rentenwert (2026: 42,52 €)",
            "Ausgabe: Monatlicher Brutto-Zuschlag zur gesetzlichen Altersrente",
        ],
    ),
    "mutterschaftsgeld": (
        "Höhe des Mutterschaftsgeldes von Krankenkasse und Arbeitgeber während der gesetzlichen Schutzfristen.",
        [
            "Schutzfristen: 6 Wochen vor und 8 Wochen nach der Entbindung (12 Wochen bei Früh-/Mehrlingsgeburten)",
            "Aufteilung: Bis zu 13 €/Tag von der GKV + Arbeitgeberzuschuss bis zum durchschnittlichen Netto der letzten 3 Monate",
            "Steuer & SV: Steuer- und beitragsfrei; unterliegt dem Progressionsvorbehalt",
        ],
    ),
    "nebenkosten": (
        "Übersicht aller Kaufnebenkosten beim Erwerb einer Immobilie (Grunderwerbsteuer, Notar, Grundbuch, Makler).",
        [
            "Grunderwerbsteuer: 3,5 % bis 6,5 % je nach Bundesland",
            "Notar & Grundbuch: Ca. 1,5 % bis 2,0 % des Kaufpreises",
            "Maklerprovision: Gesetzliche Teilung (häufig je ca. 3,57 % inkl. MwSt. für Käufer und Verkäufer)",
            "Ausgabe: Einzelposten, Summe der Kaufnebenkosten und Gesamtkaufpreis",
        ],
    ),
    "niessbrauchrechner": (
        "Kapitalwert eines lebenslangen Nießbrauchrechts zur Minderung der Schenkungsteuer bei Immobilienübertragung.",
        [
            "Prinzip: Eigentumsübertragung unter Vorbehalt der laufenden Nutzungen/Mieteinnahmen (Nießbrauch)",
            "Bewertung: Jahreswert der Nutzung × alters- und geschlechtsabhängiger Kapitalisierungsfaktor (BMF-Tabelle)",
            "Steuervorteil: Kapitalwert mindert die steuerpflichtige Bemessungsgrundlage der Schenkung",
        ],
    ),
    "pendlerpauschale": (
        "Steuerlich absetzbare Entfernungspauschale für Fahrten zwischen Wohnung und erster Tätigkeitsstätte.",
        [
            "Satz (2026): 0,38 € pro vollem Entfernungskilometer (einfache Wegstrecke)",
            "Verkehrsmittelunabhängig: Gilt für Pkw, ÖPNV, Fahrrad und Fußweg (Höchstbetrag 4.500 € ohne eigenen Pkw)",
            "Wirkung: Werbungskostenabzug erst steuerwirksam oberhalb des Arbeitnehmer-Pauschbetrags (1.230 €)",
        ],
    ),
    "pensionsrechner": (
        "Voraussichtliche Beamtenpension nach ruhegehaltfähigen Dienstjahren, Besoldungsgruppe und Abschlägen.",
        [
            "Ruhegehaltssatz: 1,79375 % pro Dienstjahr, gedeckelt auf maximal 71,75 % (nach 40 Dienstjahren)",
            "Abschläge: 0,3 % pro Monat vorzeitigen Ruhestands (3,6 %/Jahr, max. 14,4 % bzw. 10,8 % bei Dienstunfähigkeit)",
            "Ausgabe: Brutto- und Nettopension nach Lohnsteuer, Soli und Kirchensteuer",
        ],
    ),
    "pfaendungsrechner": (
        "Pfändbarer Anteil des Arbeitseinkommens nach aktueller Pfändungstabelle (§ 850c ZPO).",
        [
            "Pfändungsfreigrenze: Gesetzlicher Grundfreibetrag für Alleinstehende steigt mit jeder unterhaltsberechtigten Person",
            "Staffelung: Oberhalb der Freigrenze bleibt ein Anteil unpfändbar; oberhalb der Obergrenze voll pfändbar",
            "Ausgabe: Pfändbarer Betrag und verbleibendes unpfändbares Nettoeinkommen",
        ],
    ),
    "pflegegeld": (
        "Leistungen der sozialen Pflegeversicherung nach Pflegegrad (Pflegegeld, Pflegesachleistung, Kombinationsleistung).",
        [
            "Pflegegrade 1–5: Einstufung nach 6 Begutachtungsmodulen (Mobilität, Kognition, Selbstversorgung u. a.)",
            "Pflegegeld (häusliche Pflege durch Angehörige): Gestaffelt von Pflegegrad 2 bis Pflegegrad 5",
            "Kombinationsleistung: Anteilige Verrechnung von ambulantem Pflegedienst und verbleibendem Pflegegeld",
        ],
    ),
    "progressionsrechner": (
        "Zusätzliche Einkommensteuer durch steuerfreie Lohnersatzleistungen im Progressionsvorbehalt (§ 32b EStG).",
        [
            "Betroffene Leistungen: ALG I, Kurzarbeitergeld, Kranken-, Eltern-, Mutterschafts- und Übergangsgeld",
            "Mechanismus: Leistungen bleiben selbst steuerfrei, erhöhen aber den Steuersatz auf das reguläre zvE",
            "Ausgabe: Besonderer Steuersatz, reguläre Steuer und resultierende Steuermehrbelastung",
        ],
    ),
    "renditerechner": (
        "Jährliche Effektivrendite (CAGR) einer Geldanlage aus Startkapital, Endkapital und Laufzeit.",
        [
            "Formel: Rendite p. a. = (Endkapital / Startkapital)^(1 / Jahre) - 1",
            "Einsatz: Vergleich von Aktien, ETFs, Immobilien oder Festgeld über beliebige Zeiträume",
            "Ausgabe: Jährliche Durchschnittsrendite in Prozent sowie absoluter Wertzuwachs",
        ],
    ),
    "rente-steuer": (
        "Schnellprüfung, ob und in welcher Höhe auf eine gesetzliche Rente Einkommensteuer anfällt.",
        [
            "Steueranteil: Abhängig vom Jahr des Rentenbeginns (dauerhaft festgeschriebener persönlicher Rentenfreibetrag)",
            "Grundfreibetrag (2026): 12.348 € (Single) bzw. 24.696 € (Ehepaar)",
            "Abzüge: Beiträge zur KVdR und Pflegeversicherung mindern das zu versteuernde Einkommen",
        ],
    ),
    "rente_mit_63": (
        "Regelaltersgrenze, frühestmöglicher Rentenbeginn und Abschlag bei vorzeitigem Ruhestand nach Geburtsjahr.",
        [
            "Langjährig Versicherte (35 Jahre): Vorzeitiger Beginn ab 63 Jahren mit 0,3 % Abschlag pro Monat (max. 14,4 %)",
            "Besonders langjährig Versicherte (45 Jahre): Abschlagsfreie Rente je nach Geburtsjahrgang (schrittweise bis 65)",
            "Ausgabe: Individuelles Renteneintrittsalter und konkrete Abschlagstabelle (63–66 Jahre)",
        ],
    ),
    "rentenausgleich": (
        "Ausgleichszahlung (§ 187a SGB VI) zum Ausgleich von Rentenabschlägen bei vorzeitigem Rentenbeginn.",
        [
            "Voraussetzung: Versicherte ab dem 50. Lebensjahr mit geplanter vorzeitiger Altersrente",
            "Berechnung: Ausgleichsbetrag richtet sich nach fehlenden Entgeltpunkten und aktuellem Beitragssatz/Durchschnittsentgelt",
            "Steuervorteil: Zahlungen als Altersvorsorgeaufwendungen (Sonderausgaben) steuerlich absetzbar",
        ],
    ),
    "rentenbesteuerung": (
        "Detailberechnung der Einkommensteuer für Rentner mit gesetzlicher Rente, Betriebs-, Riester-, Basis- und Privatrente.",
        [
            "Rentenarten: Unterschiedliche Besteuerung (Kohortenanteil, volle Nachgelagerung, Ertragsanteil)",
            "Werbungskosten & Sonderausgaben: Berücksichtigung von KV/PV-Beiträgen und Altersentlastungsbetrag",
            "Ausgabe: Zu versteuerndes Einkommen, Einkommensteuer, Soli, Kirchensteuer und Nettorente",
        ],
    ),
    "rentenrechner": (
        "Prognose der künftigen gesetzlichen Altersrente, Rentenlücke und Kaufkraft unter Berücksichtigung der Inflation.",
        [
            "Rentenformel: Monatsrente = Entgeltpunkte × Zugangsfaktor × Rentenartfaktor × aktueller Rentenwert",
            "Rentenlücke: Differenz zwischen letztem Nettoeinkommen und erwarteter Nettorente",
            "Realwert: Optionale Einrechnung von Rentensteigerung und Inflation bis zum Ruhestand",
        ],
    ),
    "rentenverlust": (
        "Finanzielle Auswirkung eines vorzeitigen Renteneintritts (Abschlag + fehlende Beitragsjahre).",
        [
            "Doppelter Effekt: Lebenslanger Abschlag (0,3 %/Monat) plus entfallende künftige Entgeltpunkte",
            "Break-Even: Vergleich der früher bezogenen Rentenzahlungen gegen die lebenslang geringere Monatsrente",
            "Ausgabe: Monatliche Minderung, Gesamtdifferenz und Vergleichsalter",
        ],
    ),
    "riesterrechner": (
        "Zulagen, Eigenbeitrag und Steuervorteil eines Riester-Altersvorsorgevertrags.",
        [
            "Mindesteigenbeitrag: 4 % des Vorjahresbruttos abzgl. Zulagen (Sockelbetrag 60 €/Jahr, max. 2.100 € gefördert)",
            "Zulagen: 175 € Grundzulage + 185 € (vor 2008) bzw. 300 € (ab 2008) pro kindergeldberechtigtem Kind",
            "Steuerwirkung: Zusätzliche Steuerersparnis via Sonderausgabenabzug (Günstigerprüfung über Zulage hinaus)",
        ],
    ),
    "rueruprechner": (
        "Steuerersparnis durch Sonderausgabenabzug von Beiträgen in eine Basisrente (Rürup-Rente).",
        [
            "Absetzbarkeit: 100 % der Beiträge im Rahmen des jährlichen Höchstbetrags für Altersvorsorgeaufwendungen",
            "Zielgruppe: Insbesondere Selbstständige, Freiberufler und gut verdienende Angestellte",
            "Auszahlung: Lebenslange Leibrente mit nachgelagerter Besteuerung (kein Kapitalwahlrecht, nicht vererbbar ohne Zusatz)",
        ],
    ),
    "scheidungskosten": (
        "Geschätzte Gerichts- und Anwaltskosten einer Ehescheidung nach Verfahrenswert (RVG / FamGKG).",
        [
            "Verfahrenswert: Dreifaches gemeinsames Monatsnetto der Ehegatten zzgl. ggf. anrechenbarem Vermögen",
            "Versorgungsausgleich: Erhöht den Verfahrenswert pro auszugleichendem Rentenanrecht (mind. 1.000 €)",
            "Kostenersparnis: Bei einvernehmlicher Scheidung genügt ein gemeinsamer Anwalt",
        ],
    ),
    "solarrechner": (
        "Stromertrag, Eigenverbrauch, Einspeisevergütung und Amortisationsdauer einer Photovoltaikanlage.",
        [
            "Ertrag: Abhängig von Anlagenleistung (kWp), Ausrichtung/Sonnenstunden und Standort",
            "Wirtschaftlichkeit: Hoher Eigenverbrauch ersetzt teuren Netzstrom; Überschuss erhält Einspeisevergütung (EEG)",
            "Ausgabe: Jahresertrag (kWh), jährliche Ersparnis, Einspeiseerlös und Amortisationszeit in Jahren",
        ],
    ),
    "solirechner": (
        "Berechnung des Solidaritätszuschlags auf die Einkommensteuer unter Berücksichtigung der Freigrenze und Milderungszone.",
        [
            "Freigrenze (2026): Kein Soli bis 20.350 € ESt (Grundtarif) bzw. 40.700 € ESt (Splittingtarif)",
            "Milderungszone: Sanfter Anstieg (11,9 % der Überschreitung) bis zum vollen Satz von 5,5 %",
            "Hinweis: Für Kapitalerträge (Abgeltungsteuer) fällt der Soli unabhängig von dieser Freigrenze an",
        ],
    ),
    "sparratenrechner": (
        "Erforderliche monatliche Sparrate zum Erreichen eines festgelegten Kapitalziels.",
        [
            "Parameter: Zielkapital, optionales Startkapital, erwarteter Jahreszins und Ansparzeitraum",
            "Zinseszins: Berücksichtigt laufende Verzinsung aller Einzahlungen",
            "Ausgabe: Monatliche Sparrate, Summe eigener Einzahlungen und Zinsanteil",
        ],
    ),
    "sparrechner": (
        "Endkapital, Einzahlungen und Zinsertrag eines regelmäßigen Sparplans (z. B. Tagesgeld oder ETF-Sparplan).",
        [
            "Parameter: Anfangskapital, monatliche Sparrate, erwartete Rendite/Zins, Laufzeit und ggf. Steuern",
            "Steueroption: Optionale Berücksichtigung von Abgeltungsteuer und Sparerpauschbetrag",
            "Ausgabe: Endvermögen, eigene Einzahlungen, Zinsgewinn und Steuerabzug",
        ],
    ),
    "steuer": (
        "Umfassender Einkommensteuerrechner für die jährliche Steuererklärung inkl. Werbungskosten, Sonderausgaben und Kindern.",
        [
            "Veranlagung: Einzel- und Zusammenveranlagung (Splitting) mit allen Einkunftsarten",
            "Abzüge: Werbungskosten, Sonderausgaben, Vorsorgeaufwendungen, außergewöhnliche Belastungen und Handwerkerbonus",
            "Familie: Automatische Günstigerprüfung Kindergeld vs. Kinderfreibetrag sowie Betreuungskosten",
            "Ergebnis: Festzusetzende Steuer, bereits gezahlte Lohnsteuer und erwartete Erstattung bzw. Nachzahlung",
        ],
    ),
    "steuerklassenrechner": (
        "Optimale Steuerklassenkombination für Ehepaare (IV/IV, III/V oder IV/IV mit Faktor) im Monatsvergleich.",
        [
            "Kombinationen: Vergleich von IV/IV, III/V und Faktorverfahren anhand beider Bruttogehälter",
            "Jahressteuer: Die endgültige Jahres-Einkommensteuer ist bei allen Kombinationen identisch – nur der monatliche Abzug variiert",
            "Pflichtveranlagung: Bei Kombination III/V besteht grundsätzlich Pflicht zur Abgabe einer Steuererklärung",
        ],
    ),
    "stromkostenrechner": (
        "Stromverbrauch (kWh) und Betriebskosten elektrischer Geräte pro Tag, Monat und Jahr.",
        [
            "Formel: Verbrauch (kWh) = Leistung (Watt) × Betriebsstunden / 1.000",
            "Kosten: Verbrauch (kWh) × Strompreis (Cent/kWh) / 100",
            "Nutzen: Direkte Bewertung von Dauerverbrauchern, Standby-Geräten oder Einsparpotenzial bei Gerätetausch",
        ],
    ),
    "stundenlohnrechner": (
        "Umrechnung zwischen Brutto-Monatsgehalt, Wochenarbeitszeit und effektivem Stundenlohn.",
        [
            "Berechnungsformel: Monatsstunden = Wochenstunden × 13 / 3 (ca. 4,333 Wochen pro Monat)",
            "Stundenlohn: Monatsbrutto geteilt durch monatliche Arbeitsstunden",
            "Einsatz: Vergleich von Stellenangeboten mit unterschiedlicher Wochenarbeitszeit und Mindestlohnprüfung",
        ],
    ),
    "tagesgeldrechner": (
        "Zinsertrag einer kurz- bis mittelfristigen Tagesgeldanlage nach Anlagedauer in Tagen.",
        [
            "Zinsberechnung: Tagesgenaue Verzinsung (deutsche Methode 30/360 bzw. kalendertäglich)",
            "Eigenschaften: Tägliche Verfügbarkeit, variabler Zinssatz und gesetzliche Einlagensicherung bis 100.000 €",
            "Ausgabe: Zinsertrag, ggf. Abgeltungsteuer und Endbetrag",
        ],
    ),
    "teilrente": (
        "Flexible Kombination aus vorgezogener Teilrente (10 % bis 99,99 %) und Weiterarbeit im Übergang zum Ruhestand.",
        [
            "Flexibilität: Frei wählbarer Teilrentenanteil (z. B. 30 %, 50 % oder 99,99 %)",
            "Abschläge: Fallen nur auf den tatsächlich vorzeitig in Anspruch genommenen Rentenanteil an",
            "Zusatzvorteil: Weitere Pflichtbeiträge erhöhen die spätere Vollrente (Flexirentengesetz)",
        ],
    ),
    "teilzeitrechner": (
        "Direkter Vergleich von Vollzeit- und Teilzeit-Nettogehalt bei reduzierter Wochenarbeitszeit.",
        [
            "Progressionseffekt: Das Teilzeit-Netto sinkt prozentual geringer als die Arbeitszeitreduktion",
            "Parameter: Vollzeit-Brutto, Vollzeit- und Teilzeit-Stunden, Steuerklasse und Sozialabgaben",
            "Ausgabe: Gegenüberstellung von Vollzeit-Netto, Teilzeit-Netto und Netto-Differenz",
        ],
    ),
    "testament-notar-rechner": (
        "Notar- und Gerichtskosten für ein notarielles Einzeltestament, gemeinschaftliches Testament oder einen Erbvertrag.",
        [
            "Gebührensatz (GNotKG): 1,0-Gebühr für Einzeltestament, 2,0-Gebühr für gemeinschaftliches Testament / Erbvertrag",
            "Bemessungswert: Reinvermögen des Erblassers zum Zeitpunkt der Beurkundung",
            "Praxisvorteil: Ersetzt im Erbfall regelmäßig den kostenpflichtigen Erbschein",
        ],
    ),
    "uebergangsgeldrechner": (
        "Höhe des Übergangsgeldes während medizinischer oder beruflicher Rehabilitation (DRV / Unfallversicherung).",
        [
            "Leistungssatz: 68 % des letzten Nettoentgelts (75 % mit Kind oder pflegebedürftigem Angehörigen)",
            "Träger: In der Regel Deutsche Rentenversicherung oder gesetzliche Unfallversicherung",
            "Steuer: Steuerfrei, unterliegt jedoch dem Progressionsvorbehalt",
        ],
    ),
    "umschuldungsrechner": (
        "Zinsersparnis und neue Monatsrate bei Ablösung eines bestehenden Ratenkredits durch einen günstigeren Kredit.",
        [
            "Vorfälligkeitsentschädigung: Bei Ratenkrediten gesetzlich gedeckelt auf max. 1 % (unter 12 Mon. Restlaufzeit max. 0,5 %)",
            "Vergleich: Restkosten Altkredit gegen Gesamtkosten Neukredit inkl. eventueller Ablösegebühr",
            "Ausgabe: Netto-Zinsersparnis und neue monatliche Belastung",
        ],
    ),
    "verletztengeldrechner": (
        "Höhe des Verletztengeldes der gesetzlichen Unfallversicherung nach Arbeits- oder Wegeunfall.",
        [
            "Höhe: 80 % des Regelentgelts, begrenzt auf das regelmäßige Nettoarbeitsentgelt",
            "Abzüge: Arbeitnehmeranteile zu Renten- und Arbeitslosenversicherung (KV/PV beitragsfrei)",
            "Beginn: Nach Ende der 6-wöchigen Entgeltfortzahlung durch den Arbeitgeber",
        ],
    ),
    "vermietungsrechner": (
        "Steuerliche Überschussrechnung und Nach-Steuer-Cashflow einer vermieteten Immobilie.",
        [
            "Einnahmen & Werbungskosten: Kaltmiete abzgl. Schuldzinsen, AfA (i. d. R. 2 % / 3 %) und laufender Kosten",
            "Steuereffekt: Positive Überschüsse erhöhen das zvE; steuerliche Verluste mindern die übrige Einkommensteuer",
            "Veräußerung: Privater Verkauf nach 10 Jahren Haltedauer grundsätzlich steuerfrei (§ 23 EStG)",
        ],
    ),
    "waermepumpe": (
        "Heizkostenvergleich zwischen Gas-/Ölheizung und Wärmepumpe inkl. JAZ, Förderung und Amortisation.",
        [
            "Jahresarbeitszahl (JAZ): Verhältnis aus erzeugter Wärmeenergie zu eingesetztem Strom (typ. 3,0–4,5)",
            "Förderung (BEG): Staatliche Zuschüsse bis 70 % der förderfähigen Kosten (gedeckelter Höchstbetrag)",
            "Kennzahlen: Jährliche Heizkosten alt vs. neu, Netto-Investition, Jahresersparnis und Amortisationsdauer",
        ],
    ),
    "witwenrente": (
        "Höhe der großen und kleinen Witwen-/Witwerrente inkl. Einkommensanrechnung oberhalb des Freibetrags.",
        [
            "Rentenart: Große Witwenrente (55 % bzw. 60 % bei Altrecht vor 2002) vs. kleine Witwenrente (25 %, max. 24 Mon.)",
            "Einkommensanrechnung: Eigenes Nettoeinkommen oberhalb des dynamischen Freibetrags wird zu 40 % angerechnet",
            "Sterbevierteljahr: In den ersten 3 Monaten wird die volle Rente des Verstorbenen ausgezahlt",
        ],
    ),
    "zeitwertkonto": (
        "Guthabenentwicklung und Nettoauswirkung beim Ansparen eines Lebensarbeitszeitkontos (Wertguthaben).",
        [
            "Ansparphase: Steuer- und sozialversicherungsfreie Einbringung von Bruttoentgelt oder Überstunden",
            "Verwendung: Finanzierung bezahlter Freistellungen (Sabbatical, Pflegezeit, früherer Ruhestand)",
            "Auszahlung: Besteuerung und Verbeitragung erst in der späteren Freistellungsphase",
        ],
    ),
    "zinsrechner": (
        "Endkapital und Zinsertrag einer Einmalanlage mit Zinseszins und optionaler Abgeltungsteuer.",
        [
            "Zinseszins: Jährliche Wiederanlage der Zinserträge (monatliche oder jährliche Laufzeit wählbar)",
            "Steueroption: Abgeltungsteuer (Standard 26,375 %) inkl. jährlichem Sparerpauschbetrag (1.000 €)",
            "Ausgabe: Anlagebetrag, Zinsertrag, Abgeltungsteuer und Endkapital",
        ],
    ),
    "zumutbare_belastung": (
        "Eigenanteil (zumutbare Belastung) bei außergewöhnlichen Belastungen nach § 33 EStG (z. B. Krankheitskosten).",
        [
            "Stufenmodell: Dreistufige prozentuale Berechnung (1 % bis 7 %) je nach Einkommensstufe, Familienstand und Kinderzahl",
            "Wirkung: Nur Aufwendungen oberhalb der zumutbaren Belastung mindern das zu versteuernde Einkommen",
            "Typische Kosten: Selbst getragene Arzt-, Zahnarzt-, Brillen- und Kurkosten",
        ],
    ),
    "zuzahlungsrechner": (
        "Persönliche Belastungsgrenze für gesetzliche Zuzahlungen (Medikamente, Krankenhaus, Heilmittel).",
        [
            "Belastungsgrenze: 2 % des jährlichen Familien-Bruttoeinkommens (1 % bei anerkannter chronischer Erkrankung)",
            "Freibeträge: Abzug gesetzlicher Familienfreibeträge für Ehepartner und Kinder vor Berechnung",
            "Befreiung: Nach Erreichen der Grenze stellt die Krankenkasse einen Befreiungsausweis aus",
        ],
    ),
}


def extract_io_labels(filename):
    """Liest die echten Eingabe- und Ausgabe-Labels direkt aus html/rechner/<filename>."""
    path = os.path.join(ROOT, "html", "rechner", filename)
    if not os.path.exists(path):
        return [], []
    html = open(path, encoding="utf-8", errors="replace").read()
    in_labels = []
    for m in re.finditer(r'<label class="fx-label"[^>]*>(.*?)</label>', html, re.S):
        txt = re.sub(r"<[^>]+>", "", m.group(1)).strip()
        txt = re.sub(r"\s+", " ", txt)
        if txt and txt not in in_labels and len(txt) <= 45:
            in_labels.append(txt)
    out_labels = []
    for m in re.finditer(r'<label class="fx-result-label"[^>]*>(.*?)</label>', html, re.S):
        txt = re.sub(r"<[^>]+>", "", m.group(1)).strip()
        txt = re.sub(r"\s+", " ", txt)
        if txt and txt not in out_labels and len(txt) <= 45 and not re.match(r"^(Dat|Test)\s*\d+$", txt, re.I):
            out_labels.append(txt)
    return in_labels[:8], out_labels[:8]


def main():
    wissen_path = os.path.join(ROOT, "html", "rechner", "wissen.json")
    old = json.load(open(wissen_path, encoding="utf-8"))
    new_calcs = []
    desc_by_id = {}

    for entry in old["calculators"]:
        cid = entry["id"]
        fname = entry["filename"]
        title = entry["title"]
        cat = entry["category"]
        related = entry.get("related", [])

        if cid in WISSEN_FACTS:
            summary, bullets = WISSEN_FACTS[cid]
        else:
            summary = f"Berechnung und Kennzahlen zu {title} ({cat})."
            bullets = [
                f"Kategorie: {cat}",
                "Berechnung: Lokale Auswertung im Browser nach aktuellen deutschen Parametern (Stand 2026)",
                "Eingabeformat: Kaufmännische Zahlenformatierung nach DIN 5008 (vsnuminput)",
            ]

        desc_by_id[cid] = summary
        in_lbls, out_lbls = extract_io_labels(fname)
        io_bullets = []
        if in_lbls:
            io_bullets.append("Eingaben: " + ", ".join(in_lbls))
        if out_lbls:
            io_bullets.append("Ergebnisse: " + ", ".join(out_lbls))
        io_bullets.append("Rechengrundlage: Aktuelle deutsche Parameter (Stand 2026) · lokale Berechnung im Browser")
        io_bullets.append("Zahlenformat: DIN 5008 (Tausenderpunkt, Dezimalkomma) über vsnuminput")

        sections = [
            {
                "heading": "Eigenschaften & Eckdaten",
                "paragraphs": [],
                "bullets": bullets,
            },
            {
                "heading": "Eingaben, Ergebnisse & Technik",
                "paragraphs": [],
                "bullets": io_bullets,
            },
        ]

        new_calcs.append({
            "id": cid,
            "filename": fname,
            "title": title,
            "category": cat,
            "summary": summary,
            "sections": sections,
            "related": related,
        })

    new_doc = {"version": "3.0", "calculators": new_calcs}
    out_json = json.dumps(new_doc, ensure_ascii=False, indent=2) + "\n"

    for dst in [
        os.path.join(ROOT, "html", "rechner", "wissen.json"),
        os.path.join(ROOT, "website", "rechner", "wissen.json"),
    ]:
        with open(dst, "w", encoding="utf-8") as fh:
            fh.write(out_json)
        print(f"[OK] {dst} aktualisiert ({len(new_calcs)} Steckbriefe, 0 Fließtext-Absätze)")

    # Auch descriptions in tools/calculators.json und website/rechner/calculators.json neutralisieren
    for cpath in [
        os.path.join(ROOT, "tools", "calculators.json"),
        os.path.join(ROOT, "website", "rechner", "calculators.json"),
    ]:
        if os.path.exists(cpath):
            cdata = json.load(open(cpath, encoding="utf-8"))
            for item in cdata:
                if item["id"] in desc_by_id:
                    item["description"] = desc_by_id[item["id"]]
            with open(cpath, "w", encoding="utf-8") as fh:
                fh.write(json.dumps(cdata, ensure_ascii=False, indent=2) + "\n")
            print(f"[OK] {cpath} Beschreibungen neutralisiert ({len(cdata)} Einträge)")


if __name__ == "__main__":
    main()
