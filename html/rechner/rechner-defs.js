/**
 * Deklarative UI-Definition aller 47 Clean-Room Finanz- & Steuerrechner.
 * Enthält ausschließlich die typisierten Eingabefelder (vsnuminput mit nk/Einheit,
 * Select-Listen, Checkboxen, Zeitfelder) sowie Fachwissen.
 *
 * Alle Berechnungen laufen zu 100 % in der Euphorix VM (eu_include/finanz/*.e
 * über POST /api/rechner/<id> in demo/website_server.ex).
 */

const STATE_OPTIONS = [
  { value: 'BY', label: 'Bayern (3,5 %)' },
  { value: 'BW', label: 'Baden-Württemberg (5,0 %)' },
  { value: 'BE', label: 'Berlin (6,0 %)' },
  { value: 'BB', label: 'Brandenburg (6,5 %)' },
  { value: 'HB', label: 'Bremen (5,5 %)' },
  { value: 'HH', label: 'Hamburg (5,5 %)' },
  { value: 'HE', label: 'Hessen (6,0 %)' },
  { value: 'MV', label: 'Mecklenburg-Vorpommern (6,0 %)' },
  { value: 'NI', label: 'Niedersachsen (5,0 %)' },
  { value: 'NW', label: 'Nordrhein-Westfalen (6,5 %)' },
  { value: 'RP', label: 'Rheinland-Pfalz (5,0 %)' },
  { value: 'SL', label: 'Saarland (6,5 %)' },
  { value: 'SN', label: 'Sachsen (5,5 %)' },
  { value: 'ST', label: 'Sachsen-Anhalt (5,0 %)' },
  { value: 'SH', label: 'Schleswig-Holstein (6,5 %)' },
  { value: 'TH', label: 'Thüringen (5,0 %)' },
];

const YEAR_OPTIONS = [
  { value: 2025, label: '2025 (Grundfreibetrag 12.084 €)' },
  { value: 2026, label: '2026 (Grundfreibetrag 12.348 €)' },
  { value: 2027, label: '2027 (Grundfreibetrag 12.564 €)' },
];

const CHURCH_TAX_OPTIONS = [
  { value: 0, label: 'Keine Kirchensteuer (0 %)' },
  { value: 8, label: 'Bayern / Baden-Württemberg (8 %)' },
  { value: 9, label: 'Übrige Bundesländer (9 %)' },
];

const TAX_CLASS_OPTIONS = [
  { value: 1, label: 'Steuerklasse I (Ledig / Geschieden)' },
  { value: 2, label: 'Steuerklasse II (Alleinerziehend)' },
  { value: 3, label: 'Steuerklasse III (Verheiratet, höheres Einkommen)' },
  { value: 4, label: 'Steuerklasse IV (Verheiratet, ähnliches Einkommen)' },
  { value: 5, label: 'Steuerklasse V (Verheiratet, geringeres Einkommen)' },
  { value: 6, label: 'Steuerklasse VI (Zweitjob)' },
];

const MONTH_OPTIONS = [
  { value: 1, label: 'Januar (12 Monate im 1. Jahr)' },
  { value: 2, label: 'Februar (11 Monate)' },
  { value: 3, label: 'März (10 Monate)' },
  { value: 4, label: 'April (9 Monate)' },
  { value: 5, label: 'Mai (8 Monate)' },
  { value: 6, label: 'Juni (7 Monate)' },
  { value: 7, label: 'Juli (6 Monate)' },
  { value: 8, label: 'August (5 Monate)' },
  { value: 9, label: 'September (4 Monate)' },
  { value: 10, label: 'Oktober (3 Monate)' },
  { value: 11, label: 'November (2 Monate)' },
  { value: 12, label: 'Dezember (1 Monat)' },
];

function parseTimeToHours(val, fallback) {
  if (typeof val === 'number' && !isNaN(val)) return val;
  const s = String(val || '').trim();
  const m = s.match(/^(\d{1,2}):(\d{2})$/);
  if (!m) return fallback;
  return parseInt(m[1], 10) + parseInt(m[2], 10) / 60;
}

/** Alias-Tabelle für alte Deep-Links (?calc=brutto-netto-rechner.html etc.) */
export const CALCULATOR_ALIASES = {
  'zinsrechner.html': 'zinsrechner',
  'brutto-netto-rechner.html': 'brutto-netto',
  'kreditrechner.html': 'kreditrechner',
  'einkommensteuer.html': 'einkommensteuer',
  'abfindungsrechner.html': 'abfindung',
  'abgeltungsteuer.html': 'abgeltungsteuer',
  'mehrwertsteuerrechner.html': 'mehrwertsteuer',
  'gewerbesteuerrechner.html': 'gewerbesteuer',
  'grunderwerbsteuer.html': 'grunderwerbsteuer',
  'erbschaftsteuer.html': 'erbschaftsteuer',
  'afa-rechner.html': 'afa-linear',
  'haushaltsnahe_dienstleistung.html': 'haushaltsnahe',
  'progressionsrechner.html': 'progressionsvorbehalt',
  'abgabenbelastung-benzin-diesel.html': 'kraftstoffsteuer',
  'stundenlohnrechner.html': 'stundenlohn',
  'teilzeitrechner.html': 'teilzeit',
  'gleitzonenrechner.html': 'midijob',
  'minijob.html': 'minijob',
  'pendlerpauschale.html': 'pendlerpauschale',
  'firmenwagenrechner.html': 'firmenwagen',
  'fahrradleasing.html': 'fahrradleasing',
  'arbeitslosengeld1.html': 'arbeitslosengeld',
  'kurzarbeitergeld.html': 'kurzarbeitergeld',
  'krankengeldrechner.html': 'krankengeld',
  'arbeitszeitrechner.html': 'arbeitszeit',
  'hypothek.html': 'hypothek',
  'dispokredit.html': 'dispokredit',
  'umschuldungsrechner.html': 'umschuldung',
  'leasingrechner.html': 'leasing',
  'sparrechner.html': 'sparrechner',
  'entnahmeplan.html': 'entnahmeplan',
  'sparratenrechner.html': 'sparrate',
  'renditerechner.html': 'renditerechner',
  'barwertrechner.html': 'barwert',
  'inflationsrechner.html': 'inflation',
  'frugalisten-rechner.html': 'frugalist',
  'rentenrechner.html': 'rente',
  'rentenverlust.html': 'rentenluecke',
  'elterngeldrechner.html': 'elterngeld',
  'kindergeldrechner.html': 'kindergeld',
  'buergergeld.html': 'buergergeld',
  'pfaendungsrechner.html': 'pfaendung',
  'waermepumpe.html': 'waermepumpe',
  'solarrechner.html': 'photovoltaik',
  'stromkostenrechner.html': 'stromkosten',
  'nebenkosten.html': 'kaufnebenkosten',
  'mieten-oder-kaufen.html': 'mieten-kaufen',
};

export const CALCULATORS = [
  /* =========================================================================
   * 1. STEUERN & ABGABEN (11 Rechner)
   * ========================================================================= */
  {
    id: 'einkommensteuer',
    title: 'Einkommensteuerrechner (§ 32a EStG)',
    category: 'Steuern & Abgaben',
    description: 'Tarifliche Einkommensteuer, Solidaritätszuschlag, Kirchensteuer, Durchschnitts- und Grenzsteuersatz für 2025–2027.',
    related: ['brutto-netto', 'abfindung', 'progressionsvorbehalt'],
    fields: [
      { key: 'taxableIncome', label: 'Zu versteuerndes Einkommen (zvE / Jahr)', type: 'num', nk: 2, unit: '€', min: 0, max: 10000000, default: 60000 },
      { key: 'year', label: 'Veranlagungsjahr', type: 'select', valueType: 'number', options: YEAR_OPTIONS, default: 2026 },
      { key: 'churchTaxRatePercent', label: 'Kirchensteuer', type: 'select', valueType: 'number', options: CHURCH_TAX_OPTIONS, default: 0 },
      { key: 'isJointFiling', label: 'Zusammenveranlagung (Ehegattensplitting)', type: 'checkbox', default: false },
    ],
    wissen: {
      kurz: 'Berechnet die exakte deutsche Einkommensteuer nach der amtlichen Formel des § 32a EStG inklusive Solidaritätszuschlag und Kirchensteuer.',
      grundlagen: [
        'Grundfreibetrag: 12.084 € (2025), 12.348 € (2026), 12.564 € (2027) – beim Splittingtarif jeweils verdoppelt.',
        'Solidaritätszuschlag (5,5 %) fällt erst oberhalb der Freigrenze (20.350 € ESt bzw. 40.700 € bei Splitting 2026) mit Milderungszone an.',
        'Der Grenzsteuersatz zeigt die Steuerbelastung des nächsten zusätzlich verdienten Euros.',
      ],
    },
  },
  {
    id: 'abfindung',
    title: 'Abfindungsrechner (§ 34 EStG Fünftelregelung)',
    category: 'Steuern & Abgaben',
    description: 'Steuerlast, Netto-Abfindung und Steuerersparnis durch die Fünftelregelung bei Entlassungsabfindungen.',
    related: ['einkommensteuer', 'brutto-netto', 'arbeitslosengeld'],
    fields: [
      { key: 'regularAnnualTaxableIncome', label: 'Reguläres zu versteuerndes Jahreseinkommen', type: 'num', nk: 2, unit: '€', min: 0, max: 5000000, default: 55000 },
      { key: 'severanceGross', label: 'Brutto-Abfindung', type: 'num', nk: 2, unit: '€', min: 0, max: 5000000, default: 35000 },
      { key: 'year', label: 'Veranlagungsjahr', type: 'select', valueType: 'number', options: YEAR_OPTIONS, default: 2026 },
      { key: 'churchTaxRatePercent', label: 'Kirchensteuer', type: 'select', valueType: 'number', options: CHURCH_TAX_OPTIONS, default: 0 },
      { key: 'isJointFiling', label: 'Zusammenveranlagung (Splittingtarif)', type: 'checkbox', default: false },
    ],
    wissen: {
      kurz: 'Ermittelt die ermäßigte Besteuerung außerordentlicher Einkünfte nach § 34 Abs. 1 EStG (Fünftelregelung).',
      grundlagen: [
        'Die Abfindung wird rechnerisch zu einem Fünftel auf das laufende Jahreseinkommen addiert; die Differenzsteuer wird verfünffacht.',
        'Auf echte Entlassungsabfindungen fallen grundsätzlich keine Sozialversicherungsbeiträge an.',
        'Seit 2025 wird die Fünftelregelung nicht mehr im Lohnsteuerabzug, sondern über die Einkommensteuererklärung geltend gemacht.',
      ],
    },
  },
  {
    id: 'abgeltungsteuer',
    title: 'Abgeltungsteuer- & Kapitalertragsteuerrechner',
    category: 'Steuern & Abgaben',
    description: 'Kapitalertragsteuer (25 %), Solidaritätszuschlag und Kirchensteuer auf Zinsen, Dividenden und Kursgewinne.',
    related: ['zinsrechner', 'sparrechner', 'einkommensteuer'],
    fields: [
      { key: 'profit', label: 'Kapitalertrag / Gewinn (brutto)', type: 'num', nk: 2, unit: '€', min: 0, max: 10000000, default: 5000 },
      { key: 'allowance', label: 'Sparerpauschbetrag (1.000 € / 2.000 €)', type: 'num', nk: 2, unit: '€', min: 0, max: 10000, default: 1000 },
      { key: 'churchTaxRatePercent', label: 'Kirchensteuer', type: 'select', valueType: 'number', options: CHURCH_TAX_OPTIONS, default: 0 },
    ],
    wissen: {
      kurz: 'Berechnet die Abgeltungsteuer nach § 32d EStG inklusive Kirchensteuer-Ermäßigung der Bemessungsgrundlage.',
      grundlagen: [
        'Der Sparerpauschbetrag beträgt 1.000 € für Einzelpersonen bzw. 2.000 € bei Zusammenveranlagung.',
        'Ohne Kirchensteuer beträgt die Gesamtbelastung 26,375 % (25 % Abgeltungsteuer + 5,5 % Soli).',
        'Bei Kirchensteuerpflicht mindert sich der Abgeltungsteuersatz nach der Formel 25 % / (1 + KiSt-Satz / 4).',
      ],
    },
  },
  {
    id: 'mehrwertsteuer',
    title: 'Mehrwertsteuerrechner (Brutto ↔ Netto)',
    category: 'Steuern & Abgaben',
    description: 'Schnelle Umrechnung zwischen Nettobetrag, Umsatzsteuer (19 % / 7 % / frei wählbar) und Bruttobetrag.',
    related: ['gewerbesteuer', 'afa-linear', 'einkommensteuer'],
    fields: [
      { key: 'amount', label: 'Ausgangsbetrag', type: 'num', nk: 2, unit: '€', min: 0, max: 100000000, default: 1000 },
      { key: 'vatRatePercent', label: 'Mehrwertsteuersatz', type: 'num', nk: 2, unit: '%', min: 0, max: 50, default: 19 },
      {
        key: 'mode',
        label: 'Berechnungsrichtung',
        type: 'select',
        options: [
          { value: 'netToGross', label: 'Netto → Brutto (MwSt. aufschlagen)' },
          { value: 'grossToNet', label: 'Brutto → Netto (MwSt. herausrechnen)' },
          { value: 'vatToNetGross', label: 'MwSt.-Betrag → Netto & Brutto' },
        ],
        default: 'netToGross',
      },
    ],
    wissen: {
      kurz: 'Rechnet Umsatzsteuer-Beträge nach deutschem UStG exakt in alle drei Richtungen um.',
      grundlagen: [
        'Regelsteuersatz in Deutschland: 19 %; ermäßigter Steuersatz (z. B. Grundnahrungsmittel, Bücher): 7 %.',
        'Netto aus Brutto: Brutto / (1 + Steuersatz / 100).',
      ],
    },
  },
  {
    id: 'gewerbesteuer',
    title: 'Gewerbesteuerrechner (§ 11 GewStG)',
    category: 'Steuern & Abgaben',
    description: 'Gewerbesteuer für Einzelunternehmen, Personengesellschaften (inkl. 24.500 € Freibetrag & § 35 EStG) und Kapitalgesellschaften.',
    related: ['einkommensteuer', 'mehrwertsteuer', 'afa-linear'],
    fields: [
      { key: 'businessProfit', label: 'Gewerbeertrag (Gewinn / Jahr)', type: 'num', nk: 2, unit: '€', min: 0, max: 50000000, default: 85000 },
      { key: 'municipalMultiplierPercent', label: 'Gemeinde-Hebesatz (z. B. 400 %)', type: 'num', nk: 0, unit: '%', min: 200, max: 900, default: 400 },
      { key: 'isCorporation', label: 'Kapitalgesellschaft (GmbH / UG – kein Freibetrag)', type: 'checkbox', default: false },
    ],
    wissen: {
      kurz: 'Ermittelt die jährliche Gewerbesteuer sowie die anrechenbare Einkommensteuer-Ermäßigung nach § 35 EStG.',
      grundlagen: [
        'Einzelunternehmen und Personengesellschaften erhalten 24.500 € Freibetrag; GmbH/UG/AG erhalten keinen Freibetrag.',
        'Die Steuermesszahl beträgt bundeseinheitlich 3,5 % auf den auf volle 100 € abgerundeten Gewerbeertrag.',
        'Personengesellschafter können bis zum 4,0-fachen des Messbetrags auf ihre Einkommensteuer anrechnen.',
      ],
    },
  },
  {
    id: 'grunderwerbsteuer',
    title: 'Grunderwerbsteuerrechner (alle 16 Bundesländer)',
    category: 'Steuern & Abgaben',
    description: 'Berechnung der Grunderwerbsteuer beim Immobilienkauf mit aktuellen Steuersätzen (3,5 % bis 6,5 %) aller Bundesländer.',
    related: ['kaufnebenkosten', 'hypothek', 'mieten-kaufen'],
    fields: [
      { key: 'purchasePrice', label: 'Immobilien-Kaufpreis', type: 'num', nk: 2, unit: '€', min: 0, max: 50000000, default: 400000 },
      { key: 'stateCode', label: 'Bundesland', type: 'select', options: STATE_OPTIONS, default: 'NI' },
    ],
    wissen: {
      kurz: 'Ermittelt die einmalige Grunderwerbsteuer anhand des beurkundeten Kaufpreises und des jeweiligen Landessteuersatzes.',
      grundlagen: [
        'Die Sätze reichen von 3,5 % (Bayern) über 5,0 % (z. B. Niedersachsen, BW) bis 6,5 % (z. B. NRW, Brandenburg, Saarland, SH).',
        'Bewegliches Zubehör (z. B. Einbauküche) kann im Kaufvertrag separat ausgewiesen werden und unterliegt dann nicht der Grunderwerbsteuer.',
      ],
    },
  },
  {
    id: 'erbschaftsteuer',
    title: 'Erbschaft- & Schenkungsteuerrechner (ErbStG)',
    category: 'Steuern & Abgaben',
    description: 'Steuerklasse, persönlicher Freibetrag, Steuersatz nach § 19 ErbStG und verbleibender Netto-Nachlass.',
    related: ['grunderwerbsteuer', 'einkommensteuer', 'kaufnebenkosten'],
    fields: [
      { key: 'netEstate', label: 'Wert des Erbes / der Schenkung (netto)', type: 'num', nk: 2, unit: '€', min: 0, max: 100000000, default: 650000 },
      {
        key: 'relationship',
        label: 'Verwandtschaftsverhältnis',
        type: 'select',
        options: [
          { value: 'spouse', label: 'Ehe- / Lebenspartner (Freibetrag 500.000 €)' },
          { value: 'child', label: 'Kind / Stiefkind (Freibetrag 400.000 €)' },
          { value: 'grandchild', label: 'Enkelkind (Freibetrag 200.000 €)' },
          { value: 'parent', label: 'Eltern / Großeltern im Erbfall (100.000 €)' },
          { value: 'sibling', label: 'Geschwister / Nichten / Neffen (20.000 €)' },
          { value: 'other', label: 'Übrige Erwerber / Freunde (20.000 €)' },
        ],
        default: 'child',
      },
    ],
    wissen: {
      kurz: 'Berechnet die deutsche Erbschaft- und Schenkungsteuer nach den Freibeträgen (§ 16 ErbStG) und Steuersätzen (§ 19 ErbStG).',
      grundlagen: [
        'Freibeträge können bei Schenkungen alle 10 Jahre erneut in voller Höhe genutzt werden.',
        'Die Steuerklassen I, II und III bestimmen sowohl die Freibeträge als auch die progressiven Steuersätze (7 % bis 50 %).',
      ],
    },
  },
  {
    id: 'afa-linear',
    title: 'AfA-Rechner (Lineare Abschreibung)',
    category: 'Steuern & Abgaben',
    description: 'Berechnung der linearen Abschreibung pro rata temporis inklusive vollständigem Abschreibungsplan über die Nutzungsdauer.',
    related: ['gewerbesteuer', 'mehrwertsteuer', 'photovoltaik'],
    fields: [
      { key: 'acquisitionCost', label: 'Anschaffungs- / Herstellungskosten (netto)', type: 'num', nk: 2, unit: '€', min: 0, max: 50000000, default: 24000 },
      { key: 'usefulLifeYears', label: 'Nutzungsdauer', type: 'num', nk: 0, unit: 'Jahre', min: 1, max: 50, default: 6 },
      { key: 'startMonth', label: 'Anschaffungsmonat', type: 'select', valueType: 'number', options: MONTH_OPTIONS, default: 1 },
    ],
    wissen: {
      kurz: 'Ermittelt die jährliche Absetzung für Abnutzung (AfA) gemäß § 7 Abs. 1 EStG zeitanteilig nach Monaten.',
      grundlagen: [
        'Im Jahr der Anschaffung wird die AfA monatsgenau ab dem Monat der Anschaffung berücksichtigt (pro rata temporis).',
        'Der verbleibende Anteil entfällt auf ein zusätzliches Abschlussjahr nach Ende der vollen Kalenderjahre.',
      ],
    },
  },
  {
    id: 'haushaltsnahe',
    title: 'Haushaltsnahe Dienstleistungen & Handwerker (§ 35a EStG)',
    category: 'Steuern & Abgaben',
    description: 'Direkte Einkommensteuer-Ermäßigung (20 %) für Minijobs im Privathaushalt, Dienstleistungen und Handwerkerlohn.',
    related: ['einkommensteuer', 'minijob', 'waermepumpe'],
    fields: [
      { key: 'minijobCosts', label: 'Minijob im Privathaushalt (Jahreskosten)', type: 'num', nk: 2, unit: '€', min: 0, max: 100000, default: 1200 },
      { key: 'serviceCosts', label: 'Haushaltsnahe Dienstleistungen (z. B. Reinigung, Garten)', type: 'num', nk: 2, unit: '€', min: 0, max: 100000, default: 3000 },
      { key: 'craftLaborCosts', label: 'Handwerkerleistungen (nur Arbeitslohn & Fahrtkosten)', type: 'num', nk: 2, unit: '€', min: 0, max: 100000, default: 2500 },
    ],
    wissen: {
      kurz: 'Berechnet den direkten Abzug von der Einkommensteuer nach § 35a EStG – bis zu 5.710 € pro Jahr.',
      grundlagen: [
        '20 % der Kosten werden direkt von der tariflichen Einkommensteuer abgezogen (keine Barzahlung, Rechnung & Überweisung erforderlich).',
        'Höchstbeträge: 510 € (Minijob), 4.000 € (haushaltsnahe Dienstleistungen), 1.200 € (Handwerker-Lohnanteil).',
      ],
    },
  },
  {
    id: 'progressionsvorbehalt',
    title: 'Progressionsvorbehalt-Rechner (§ 32b EStG)',
    category: 'Steuern & Abgaben',
    description: 'Steuer-Mehrbelastung durch steuerfreie Lohnersatzleistungen wie Elterngeld, ALG I, Kurzarbeiter- oder Krankengeld.',
    related: ['einkommensteuer', 'elterngeld', 'kurzarbeitergeld'],
    fields: [
      { key: 'regularTaxableIncome', label: 'Reguläres zu versteuerndes Einkommen', type: 'num', nk: 2, unit: '€', min: 0, max: 5000000, default: 38000 },
      { key: 'progressionBenefits', label: 'Lohnersatzleistungen (Elterngeld, ALG I, KuG, Krankengeld)', type: 'num', nk: 2, unit: '€', min: 0, max: 500000, default: 9000 },
      { key: 'year', label: 'Veranlagungsjahr', type: 'select', valueType: 'number', options: YEAR_OPTIONS, default: 2026 },
      { key: 'isJointFiling', label: 'Zusammenveranlagung (Splittingtarif)', type: 'checkbox', default: false },
    ],
    wissen: {
      kurz: 'Zeigt die Steuernachzahlung, die entsteht, weil Lohnersatzleistungen den persönlichen Steuersatz anheben.',
      grundlagen: [
        'Lohnersatzleistungen selbst bleiben steuerfrei, werden aber zur Ermittlung des besonderen Steuersatzes dem Einkommen hinzugerechnet.',
        'Bei Lohnersatzleistungen über 410 € im Jahr besteht Pflicht zur Abgabe einer Einkommensteuererklärung.',
      ],
    },
  },
  {
    id: 'kraftstoffsteuer',
    title: 'Kraftstoffsteuer- & CO₂-Abgabenrechner',
    category: 'Steuern & Abgaben',
    description: 'Aufschlüsselung der Tankrechnung in reinen Warenwert, Energiesteuer, CO₂-Abgabe, EBV-Beitrag und Mehrwertsteuer.',
    related: ['pendlerpauschale', 'firmenwagen', 'stromkosten'],
    fields: [
      { key: 'liters', label: 'Getankte Menge', type: 'num', nk: 1, unit: 'Liter', min: 1, max: 10000, default: 50 },
      {
        key: 'fuelType',
        label: 'Kraftstoffart',
        type: 'select',
        options: [
          { value: 'benzin', label: 'Benzin / Super E5 & E10' },
          { value: 'diesel', label: 'Diesel' },
        ],
        default: 'benzin',
      },
      { key: 'grossPricePerLiter', label: 'Zapfsäulenpreis (brutto / Liter)', type: 'num', nk: 3, unit: '€/L', min: 0.5, max: 5, default: 1.78 },
    ],
    wissen: {
      kurz: 'Zerlegt den Literpreis an der Tankstelle in alle staatlichen Steuer- und Abgabenbestandteile.',
      grundlagen: [
        'Energiesteuer: 65,45 Ct/L bei Benzin, 47,04 Ct/L bei Diesel – zuzüglich CO₂-Preis (65 €/t netto, Orientierungswert 2026).',
        'Auf Energiesteuer, CO₂-Abgabe, EBV-Beitrag und Warenwert wird abschließend zusätzlich 19 % Mehrwertsteuer erhoben.',
      ],
    },
  },

  /* =========================================================================
   * 2. GEHALT & ARBEIT (12 Rechner)
   * ========================================================================= */
  {
    id: 'brutto-netto',
    title: 'Brutto-Netto-Rechner (Gehaltsrechner 2025–2027)',
    category: 'Gehalt & Arbeit',
    description: 'Monats- und Jahresnetto, Lohnsteuer, Soli, Kirchensteuer, Sozialabgaben (RV/AV/KV/PV) und Arbeitgeberkosten.',
    related: ['teilzeit', 'stundenlohn', 'einkommensteuer'],
    fields: [
      { key: 'monthlyGross', label: 'Monatsbrutto', type: 'num', nk: 2, unit: '€', min: 0, max: 100000, default: 4200 },
      { key: 'taxClass', label: 'Steuerklasse', type: 'select', valueType: 'number', options: TAX_CLASS_OPTIONS, default: 1 },
      { key: 'year', label: 'Steuerjahr', type: 'select', valueType: 'number', options: YEAR_OPTIONS, default: 2026 },
      { key: 'churchTaxRatePercent', label: 'Kirchensteuer', type: 'select', valueType: 'number', options: CHURCH_TAX_OPTIONS, default: 0 },
      { key: 'healthExtraRatePercent', label: 'KV-Zusatzbeitrag (gesamt)', type: 'num', nk: 2, unit: '%', min: 0, max: 6, default: 2.9 },
      { key: 'childrenCount', label: 'Anzahl Kinder (für Pflegeversicherung)', type: 'num', nk: 0, unit: 'Kinder', min: 0, max: 10, default: 0 },
      { key: 'isOver23', label: 'Über 23 Jahre alt (PV-Beitragszuschlag für Kinderlose)', type: 'checkbox', default: true },
    ],
    wissen: {
      kurz: 'Ermittelt das monatliche Nettogehalt anhand der aktuellen Beitragsbemessungsgrenzen 2026 und des § 32a EStG.',
      grundlagen: [
        'Beitragsbemessungsgrenzen 2026: 8.450 €/Monat (RV/AV) und 5.812,50 €/Monat (KV/PV).',
        'Kinderlose über 23 Jahre zahlen +0,6 % PV-Zuschlag; ab dem 2. Kind sinkt der AN-Anteil der Pflegeversicherung um je 0,25 %.',
      ],
    },
  },
  {
    id: 'stundenlohn',
    title: 'Stundenlohn- & Mindestlohnrechner',
    category: 'Gehalt & Arbeit',
    description: 'Umrechnung von Monatsgehalt und Wochenstunden in den Brutto-Stundenlohn (13/3-Formel) mit Mindestlohn-Prüfung.',
    related: ['brutto-netto', 'teilzeit', 'minijob'],
    fields: [
      { key: 'monthlyGross', label: 'Monatsbrutto', type: 'num', nk: 2, unit: '€', min: 0, max: 100000, default: 3800 },
      { key: 'weeklyHours', label: 'Wochenarbeitszeit', type: 'num', nk: 1, unit: 'Std.', min: 1, max: 60, default: 40 },
    ],
    wissen: {
      kurz: 'Berechnet den exakten Stundenlohn nach der arbeitsrechtlichen 13/3-Quartalsformel (4,333 Wochen pro Monat).',
      grundlagen: [
        'Monatsstunden = Wochenstunden × 13 / 3 (bei 40 Std./Woche genau 173,33 Stunden).',
        'Prüft automatisch gegen den gesetzlichen Mindestlohn (13,90 € Orientierungswert 2026).',
      ],
    },
  },
  {
    id: 'teilzeit',
    title: 'Teilzeitrechner (Vollzeit vs. Teilzeit Netto)',
    category: 'Gehalt & Arbeit',
    description: 'Vergleich von Vollzeit- und Teilzeit-Netto inkl. Progressionsvorteil und Netto-Erhaltungsquote.',
    related: ['brutto-netto', 'stundenlohn', 'midijob'],
    fields: [
      { key: 'fullTimeGross', label: 'Vollzeit-Monatsbrutto', type: 'num', nk: 2, unit: '€', min: 0, max: 100000, default: 4500 },
      { key: 'fullTimeHours', label: 'Vollzeit-Wochenstunden', type: 'num', nk: 1, unit: 'Std.', min: 10, max: 60, default: 40 },
      { key: 'partTimeHours', label: 'Gewünschte Teilzeit-Stunden', type: 'num', nk: 1, unit: 'Std.', min: 1, max: 60, default: 30 },
      { key: 'taxClass', label: 'Steuerklasse', type: 'select', valueType: 'number', options: TAX_CLASS_OPTIONS, default: 1 },
      { key: 'churchTaxRatePercent', label: 'Kirchensteuer', type: 'select', valueType: 'number', options: CHURCH_TAX_OPTIONS, default: 0 },
    ],
    wissen: {
      kurz: 'Zeigt, warum eine Arbeitszeitreduzierung prozentual weniger Netto kostet als Brutto wegfällt.',
      grundlagen: [
        'Durch den progressiven Einkommensteuertarif sinkt die durchschnittliche Steuerbelastung in Teilzeit überproportional.',
        'Bei 75 % Arbeitszeit verbleiben oft rund 78–82 % des bisherigen Nettogehalts.',
      ],
    },
  },
  {
    id: 'midijob',
    title: 'Midijob- & Übergangsbereichsrechner (Gleitzone)',
    category: 'Gehalt & Arbeit',
    description: 'Reduzierte Arbeitnehmer-Sozialabgaben im gesetzlichen Übergangsbereich (603,01 € bis 2.000 € monatlich).',
    related: ['minijob', 'brutto-netto', 'teilzeit'],
    fields: [
      { key: 'monthlyGross', label: 'Monatsbrutto im Übergangsbereich', type: 'num', nk: 2, unit: '€', min: 0, max: 10000, default: 1300 },
    ],
    wissen: {
      kurz: 'Berechnet die stufenweise ansteigenden Arbeitnehmerbeiträge im Midijob (§ 20 Abs. 2 SGB IV).',
      grundlagen: [
        'Der Übergangsbereich gilt für regelmäßige Monatsentgelte oberhalb der Minijob-Grenze (603 €) bis 2.000 €.',
        'Trotz ermäßigter Arbeitnehmerbeiträge werden Rentenpunkte aus dem vollen Bruttoentgelt gutgeschrieben.',
      ],
    },
  },
  {
    id: 'minijob',
    title: 'Minijob-Rechner (603-€-Grenze)',
    category: 'Gehalt & Arbeit',
    description: 'Netto-Auszahlung für Minijobber (mit/ohne RV-Befreiung) sowie Pauschalabgaben und Gesamtkosten für Arbeitgeber.',
    related: ['midijob', 'stundenlohn', 'haushaltsnahe'],
    fields: [
      { key: 'monthlyGross', label: 'Monatlicher Verdienst', type: 'num', nk: 2, unit: '€', min: 0, max: 2000, default: 603 },
      { key: 'isPrivateHousehold', label: 'Privathaushalt (ermäßigte AG-Pauschalen)', type: 'checkbox', default: false },
      { key: 'pensionExemption', label: 'Befreiung von der Rentenversicherungspflicht', type: 'checkbox', default: false },
    ],
    wissen: {
      kurz: 'Berechnet Arbeitnehmer-Netto und Arbeitgeber-Pauschalen für geringfügige Beschäftigungen.',
      grundlagen: [
        'Die dynamische Minijob-Grenze ist an den Mindestlohn gekoppelt (603 €/Monat im Jahr 2026).',
        'Ohne Befreiung beträgt der AN-Eigenanteil zur Rentenversicherung 3,6 % (gewerblich) bzw. 13,6 % (Privathaushalt).',
      ],
    },
  },
  {
    id: 'pendlerpauschale',
    title: 'Pendlerpauschale-Rechner (Entfernungspauschale)',
    category: 'Gehalt & Arbeit',
    description: 'Jährliche Werbungskosten für den Arbeitsweg (0,38 €/km einfache Strecke) im Vergleich zum Arbeitnehmer-Pauschbetrag.',
    related: ['einkommensteuer', 'firmenwagen', 'kraftstoffsteuer'],
    fields: [
      { key: 'distanceKm', label: 'Einfache Entfernung zur Arbeitsstätte', type: 'num', nk: 0, unit: 'km', min: 1, max: 500, default: 32 },
      { key: 'workDays', label: 'Arbeitstage pro Jahr (ohne Homeoffice)', type: 'num', nk: 0, unit: 'Tage', min: 1, max: 365, default: 220 },
    ],
    wissen: {
      kurz: 'Berechnet die steuerlich absetzbare Entfernungspauschale nach § 9 Abs. 1 Nr. 4 EStG.',
      grundlagen: [
        'Ab 2026 gilt eine einheitliche Entfernungspauschale von 0,38 € pro vollem Kilometer einfacher Strecke ab dem 1. Kilometer.',
        'Steuerlich wirksam werden Werbungskosten erst, soweit sie den Arbeitnehmer-Pauschbetrag (1.230 €) übersteigen.',
      ],
    },
  },
  {
    id: 'firmenwagen',
    title: 'Firmenwagenrechner (1-%-Regel, Hybrid & Elektro)',
    category: 'Gehalt & Arbeit',
    description: 'Geldwerter Vorteil für Privatnutzung und Arbeitsweg bei Verbrenner (1 %), Plug-in-Hybrid (0,5 %) und E-Auto (0,25 %).',
    related: ['brutto-netto', 'fahrradleasing', 'pendlerpauschale'],
    fields: [
      { key: 'listPrice', label: 'Bruttolistenpreis (BLP ab Werk)', type: 'num', nk: 2, unit: '€', min: 1000, max: 500000, default: 48000 },
      { key: 'distanceKm', label: 'Einfache Entfernung Wohnung–Arbeit', type: 'num', nk: 0, unit: 'km', min: 0, max: 300, default: 20 },
      {
        key: 'propulsion',
        label: 'Antriebsart',
        type: 'select',
        options: [
          { value: 'combustion', label: 'Verbrenner (1,0 % BLP)' },
          { value: 'hybrid', label: 'Plug-in-Hybrid (0,5 % BLP)' },
          { value: 'electric', label: 'Reines Elektroauto (0,25 % BLP)' },
        ],
        default: 'combustion',
      },
      { key: 'marginalTaxRatePercent', label: 'Persönlicher Grenzsteuersatz', type: 'num', nk: 1, unit: '%', min: 0, max: 50, default: 35 },
    ],
    wissen: {
      kurz: 'Ermittelt den monatlichen geldwerten Vorteil der Dienstwagen-Privatnutzung nach der Listenpreismethode (§ 6 Abs. 1 Nr. 4 EStG).',
      grundlagen: [
        'Neben der Pauschale (1 % / 0,5 % / 0,25 %) kommen monatlich 0,03 % je Entfernungskilometer für Fahrten zur ersten Tätigkeitsstätte hinzu.',
        'Die tatsächliche Nettobelastung hängt vom persönlichen Grenzsteuersatz und etwaigen Sozialabgaben ab.',
      ],
    },
  },
  {
    id: 'fahrradleasing',
    title: 'Dienstrad- & JobRad-Leasingrechner (0,25-%-Regel)',
    category: 'Gehalt & Arbeit',
    description: 'Geldwerter Vorteil, effektive Netto-Monatsrate und Gesamtersparnis gegenüber Barkauf über 36 Monate.',
    related: ['firmenwagen', 'brutto-netto', 'leasing'],
    fields: [
      { key: 'retailPrice', label: 'UVP des Fahrrads / E-Bikes (brutto)', type: 'num', nk: 2, unit: '€', min: 300, max: 25000, default: 3500 },
      { key: 'monthlyLeaseRate', label: 'Monatliche Brutto-Leasingrate', type: 'num', nk: 2, unit: '€', min: 10, max: 1000, default: 110 },
      { key: 'marginalTaxRatePercent', label: 'Kombinierte Steuer-/SV-Quote', type: 'num', nk: 1, unit: '%', min: 0, max: 50, default: 35 },
    ],
    wissen: {
      kurz: 'Berechnet die monatliche Netto-Rate bei Gehaltsumwandlung für ein Dienstfahrrad oder E-Bike.',
      grundlagen: [
        'Die Bemessungsgrundlage beträgt ein Viertel der auf volle 100 € abgerundeten UVP (0,25-%-Regel).',
        'Bei Gehaltsumwandlung sinken Lohnsteuer und Sozialabgaben, allerdings ggf. minimal auch spätere Rentenansprüche.',
      ],
    },
  },
  {
    id: 'arbeitslosengeld',
    title: 'Arbeitslosengeld-I-Rechner (ALG I)',
    category: 'Gehalt & Arbeit',
    description: 'Höhe des monatlichen und täglichen Arbeitslosengelds I (60 % bzw. 67 % mit Kind) inkl. BBG-Deckelung.',
    related: ['kurzarbeitergeld', 'buergergeld', 'abfindung'],
    fields: [
      { key: 'monthlyGross', label: 'Bisheriges Monatsbrutto', type: 'num', nk: 2, unit: '€', min: 0, max: 50000, default: 4000 },
      { key: 'taxClass', label: 'Steuerklasse', type: 'select', valueType: 'number', options: TAX_CLASS_OPTIONS, default: 1 },
      { key: 'hasChildren', label: 'Mindestens ein Kind (erhöhter Satz 67 %)', type: 'checkbox', default: false },
    ],
    wissen: {
      kurz: 'Schätzt das monatliche Arbeitslosengeld I gemäß §§ 149 ff. SGB III.',
      grundlagen: [
        'Das Bemessungsentgelt ist auf die Beitragsbemessungsgrenze der Arbeitslosenversicherung (8.450 €/Monat in 2026) begrenzt.',
        'Der Leistungssatz beträgt 60 % des pauschalierten Nettoentgelts (67 % bei mindestens einem Kind im Sinne des EStG).',
      ],
    },
  },
  {
    id: 'kurzarbeitergeld',
    title: 'Kurzarbeitergeld-Rechner (KuG)',
    category: 'Gehalt & Arbeit',
    description: 'Kurzarbeitergeld, verbleibendes Gesamt-Netto und Netto-Verlust bei reduziertem Arbeitsentgelt.',
    related: ['brutto-netto', 'arbeitslosengeld', 'progressionsvorbehalt'],
    fields: [
      { key: 'regularGross', label: 'Reguläres Soll-Brutto (Monat)', type: 'num', nk: 2, unit: '€', min: 0, max: 50000, default: 4200 },
      { key: 'reducedGross', label: 'Reduziertes Ist-Brutto in Kurzarbeit', type: 'num', nk: 2, unit: '€', min: 0, max: 50000, default: 2100 },
      { key: 'taxClass', label: 'Steuerklasse', type: 'select', valueType: 'number', options: TAX_CLASS_OPTIONS, default: 1 },
      { key: 'hasChildren', label: 'Mindestens ein Kind (67 % statt 60 %)', type: 'checkbox', default: false },
    ],
    wissen: {
      kurz: 'Berechnet das Kurzarbeitergeld aus der Nettoentgeltdifferenz zwischen Soll- und Ist-Entgelt.',
      grundlagen: [
        'Das KuG ersetzt 60 % (mit Kind 67 %) der ausgefallenen Nettoentgeltdifferenz.',
        'Kurzarbeitergeld ist steuerfrei, unterliegt aber dem Progressionsvorbehalt (§ 32b EStG).',
      ],
    },
  },
  {
    id: 'krankengeld',
    title: 'Krankengeldrechner (GKV)',
    category: 'Gehalt & Arbeit',
    description: 'Brutto- und Netto-Krankengeld pro Monat und Kalendertag nach Ende der 6-wöchigen Lohnfortzahlung.',
    related: ['brutto-netto', 'progressionsvorbehalt', 'arbeitslosengeld'],
    fields: [
      { key: 'monthlyGross', label: 'Reguläres Monatsbrutto', type: 'num', nk: 2, unit: '€', min: 0, max: 50000, default: 4000 },
    ],
    wissen: {
      kurz: 'Berechnet das gesetzliche Krankengeld nach § 47 SGB V inkl. Beitragsbemessungsgrenze und AN-Abzügen.',
      grundlagen: [
        'Brutto-Krankengeld beträgt 70 % des Bruttoentgelts, maximal 90 % des Nettoentgelts (gedeckelt auf die KV-BBG 5.812,50 €).',
        'Vom Brutto-Krankengeld werden AN-Anteile zur Renten-, Arbeitslosen- und Pflegeversicherung abgezogen.',
      ],
    },
  },
  {
    id: 'arbeitszeit',
    title: 'Arbeitszeit- & Pausenrechner (§ 4 ArbZG)',
    category: 'Gehalt & Arbeit',
    description: 'Netto-Arbeitszeit aus Beginn, Ende und Pause mit automatischer Prüfung der gesetzlichen Mindestpause.',
    related: ['stundenlohn', 'teilzeit', 'brutto-netto'],
    fields: [
      { key: 'startTime', label: 'Arbeitsbeginn', type: 'time', default: '08:00' },
      { key: 'endTime', label: 'Arbeitsende', type: 'time', default: '17:00' },
      { key: 'breakMinutes', label: 'Genommene Pause', type: 'num', nk: 0, unit: 'Min.', min: 0, max: 300, default: 45 },
    ],
    toApiPayload(v) {
      return {
        startHour: parseTimeToHours(v.startTime, 8.0),
        endHour: parseTimeToHours(v.endTime, 17.0),
        breakMinutes: v.breakMinutes,
      };
    },
    wissen: {
      kurz: 'Berechnet Anwesenheits- und Netto-Arbeitszeit (auch über Mitternacht) und prüft das Arbeitszeitgesetz.',
      grundlagen: [
        'Nach § 4 ArbZG sind bei mehr als 6 Stunden Arbeit mindestens 30 Minuten Pause vorgeschrieben.',
        'Bei mehr als 9 Stunden Arbeitszeit steigt die gesetzliche Mindestpause auf 45 Minuten.',
      ],
    },
  },

  /* =========================================================================
   * 3. KREDITE & FINANZIERUNG (5 Rechner)
   * ========================================================================= */
  {
    id: 'kreditrechner',
    title: 'Kreditrechner (Annuitätendarlehen & Tilgungsplan)',
    category: 'Kredite & Finanzierung',
    description: 'Monatliche Rate, Zinskosten, Gesamtrückzahlung und vollständiger Jahres-Tilgungsplan für Ratenkredite.',
    related: ['hypothek', 'umschuldung', 'dispokredit'],
    fields: [
      { key: 'principal', label: 'Kreditbetrag (Nettodarlehen)', type: 'num', nk: 2, unit: '€', min: 100, max: 10000000, default: 25000 },
      { key: 'annualRatePercent', label: 'Sollzins p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 30, default: 4.9 },
      { key: 'months', label: 'Laufzeit', type: 'num', nk: 0, unit: 'Monate', min: 1, max: 480, default: 60 },
    ],
    wissen: {
      kurz: 'Berechnet konstante monatliche Annuitätenraten inkl. vollständigem Tilgungsplan nach Jahren.',
      grundlagen: [
        'Bei einem Annuitätendarlehen bleibt die monatliche Rate konstant, während der Zinsanteil sinkt und der Tilgungsanteil steigt.',
        'Kürzere Laufzeiten erhöhen zwar die Monatsrate, reduzieren die Gesamtzinskosten aber deutlich.',
      ],
    },
  },
  {
    id: 'hypothek',
    title: 'Baufinanzierungs- & Hypothekenrechner',
    category: 'Kredite & Finanzierung',
    description: 'Monatsrate, Restschuld nach Zinsbindung, Sondertilgung und Jahres-Tilgungsplan für Immobilienkredite.',
    related: ['kaufnebenkosten', 'mieten-kaufen', 'kreditrechner'],
    fields: [
      { key: 'loanAmount', label: 'Darlehensbetrag', type: 'num', nk: 2, unit: '€', min: 1000, max: 20000000, default: 320000 },
      { key: 'interestPercent', label: 'Sollzins p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 20, default: 3.6 },
      { key: 'initialRepaymentPercent', label: 'Anfängliche Tilgung p. a.', type: 'num', nk: 2, unit: '%', min: 0.5, max: 20, default: 2.0 },
      { key: 'fixedYears', label: 'Sollzinsbindung', type: 'num', nk: 0, unit: 'Jahre', min: 1, max: 40, default: 15 },
      { key: 'annualExtraPayment', label: 'Jährliche Sondertilgung (optional)', type: 'num', nk: 2, unit: '€', min: 0, max: 500000, default: 0 },
    ],
    wissen: {
      kurz: 'Plant klassische Immobilienfinanzierungen inklusive Restschuld am Ende der Sollzinsbindung und Sondertilgungen.',
      grundlagen: [
        'Monatliche Rate = Darlehen × (Sollzins + anfängliche Tilgung) / 12.',
        'Schon kleine jährliche Sondertilgungen senken die Restschuld und das Zinsänderungsrisiko erheblich.',
      ],
    },
  },
  {
    id: 'dispokredit',
    title: 'Dispokredit-Zinsrechner (30/360)',
    category: 'Kredite & Finanzierung',
    description: 'Taggenaue Berechnung der Überziehungszinsen für Kontoüberziehungen nach der deutschen Zinsmethode.',
    related: ['kreditrechner', 'umschuldung', 'zinsrechner'],
    fields: [
      { key: 'amount', label: 'Überziehungsbetrag', type: 'num', nk: 2, unit: '€', min: 1, max: 500000, default: 2500 },
      { key: 'annualRatePercent', label: 'Dispo-Zinssatz p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 30, default: 11.9 },
      { key: 'days', label: 'Nutzungsdauer', type: 'num', nk: 0, unit: 'Tage', min: 1, max: 3650, default: 45 },
    ],
    wissen: {
      kurz: 'Zeigt die realen Kosten einer kurz- oder mittelfristigen Girokonto-Überziehung.',
      grundlagen: [
        'Berechnung nach der deutschen kaufmännischen Zinsmethode (30/360): Betrag × Zinssatz × Tage / 36.000.',
        'Bei längerer Nutzung lohnt sich meist die Umschuldung in einen günstigeren Ratenkredit.',
      ],
    },
  },
  {
    id: 'umschuldung',
    title: 'Umschuldungsrechner (Kreditvergleich)',
    category: 'Kredite & Finanzierung',
    description: 'Prüft, ob sich die Ablösung eines Altkredits inklusive Vorfälligkeitsentschädigung rechnerisch lohnt.',
    related: ['kreditrechner', 'hypothek', 'dispokredit'],
    fields: [
      { key: 'remainingBalance', label: 'Aktuelle Restschuld', type: 'num', nk: 2, unit: '€', min: 100, max: 10000000, default: 30000 },
      { key: 'remainingMonths', label: 'Restlaufzeit', type: 'num', nk: 0, unit: 'Monate', min: 1, max: 360, default: 48 },
      { key: 'oldRatePercent', label: 'Bisheriger Zinssatz p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 30, default: 7.5 },
      { key: 'newRatePercent', label: 'Neuer Zinssatz p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 30, default: 4.2 },
      { key: 'earlyFeePercent', label: 'Vorfälligkeitsentschädigung', type: 'num', nk: 2, unit: '%', min: 0, max: 10, default: 1.0 },
    ],
    wissen: {
      kurz: 'Vergleicht Restkosten des laufenden Kredits mit einem neuen Darlehen inklusive Ablösegebühr.',
      grundlagen: [
        'Bei Verbraucherdarlehen ist die Vorfälligkeitsentschädigung gesetzlich auf max. 1 % der Restschuld (0,5 % bei < 12 Monaten) begrenzt (§ 502 BGB).',
        'Ein positiver Wert bei der Netto-Zinsersparnis signalisiert eine lohnende Umschuldung.',
      ],
    },
  },
  {
    id: 'leasing',
    title: 'KFZ-Leasingrechner & Leasingfaktor',
    category: 'Kredite & Finanzierung',
    description: 'Kalkulation der monatlichen Leasingrate, Gesamtkosten und des Leasingfaktors aus Kaufpreis, Anzahlung und Restwert.',
    related: ['firmenwagen', 'kreditrechner', 'fahrradleasing'],
    fields: [
      { key: 'vehiclePrice', label: 'Fahrzeugpreis (brutto)', type: 'num', nk: 2, unit: '€', min: 1000, max: 500000, default: 42000 },
      { key: 'downPayment', label: 'Sonderzahlung / Anzahlung', type: 'num', nk: 2, unit: '€', min: 0, max: 200000, default: 4000 },
      { key: 'residualValue', label: 'Kalkulierter Restwert', type: 'num', nk: 2, unit: '€', min: 0, max: 400000, default: 22000 },
      { key: 'months', label: 'Leasinglaufzeit', type: 'num', nk: 0, unit: 'Monate', min: 6, max: 120, default: 36 },
      { key: 'annualRatePercent', label: 'Zinssatz p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 20, default: 4.5 },
    ],
    wissen: {
      kurz: 'Ermittelt Leasingrate und Leasingfaktor zur objektiven Bewertung von Fahrzeug-Leasingangeboten.',
      grundlagen: [
        'Der Leasingfaktor (Monatsrate / Fahrzeugpreis × 100) erlaubt den schnellen Vergleich: Werte unter 0,8 gelten als sehr günstig.',
        'Die Rate setzt sich aus dem monatlichen Wertverlust und der Finanzierungsverzinsung des durchschnittlich gebundenen Kapitals zusammen.',
      ],
    },
  },

  /* =========================================================================
   * 4. ZINSEN & GELDANLAGE (8 Rechner)
   * ========================================================================= */
  {
    id: 'zinsrechner',
    title: 'Zins- & Zinseszinsrechner (Festgeld / Anlage)',
    category: 'Zinsen & Geldanlage',
    description: 'Endkapital und Zinsertrag für Einmalanlagen mit jährlicher Zinsgutschrift und optionaler Abgeltungsteuer.',
    related: ['sparrechner', 'abgeltungsteuer', 'inflation'],
    fields: [
      { key: 'principal', label: 'Anlagebetrag (Startkapital)', type: 'num', nk: 2, unit: '€', min: 0, max: 50000000, default: 10000 },
      { key: 'annualRatePercent', label: 'Zinssatz p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 30, default: 3.5 },
      { key: 'duration', label: 'Anlagedauer', type: 'num', nk: 1, unit: 'Dauer', min: 0.1, max: 600, default: 10 },
      {
        key: 'unit',
        label: 'Zeiteinheit',
        type: 'select',
        options: [
          { value: 'years', label: 'Jahre' },
          { value: 'months', label: 'Monate' },
        ],
        default: 'years',
      },
      { key: 'applyTax', label: 'Abgeltungsteuer (26,375 %) berücksichtigen', type: 'checkbox', default: false },
      { key: 'taxAllowance', label: 'Jährlicher Sparerpauschbetrag', type: 'num', nk: 2, unit: '€', min: 0, max: 10000, default: 1000 },
    ],
    wissen: {
      kurz: 'Berechnet das Wachstum einer Einmalanlage mit Zinseszins und optionalem jährlichen Steuerabzug.',
      grundlagen: [
        'Jährliche Zinsen werden dem Kapital gutgeschrieben und im Folgejahr mitverzinst.',
        'Bei aktivierter Steuer wird der Sparerpauschbetrag jedes Jahr zuerst steuerfrei ausgeschöpft.',
      ],
    },
  },
  {
    id: 'sparrechner',
    title: 'Sparplan- & ETF-Rechner (mit Jahresverlauf)',
    category: 'Zinsen & Geldanlage',
    description: 'Vermögensaufbau mit Anfangskapital, monatlicher Sparrate, Zinseszins und tabellarischem Jahresverlauf.',
    related: ['sparrate', 'entnahmeplan', 'frugalist'],
    fields: [
      { key: 'initialCapital', label: 'Anfangskapital', type: 'num', nk: 2, unit: '€', min: 0, max: 50000000, default: 5000 },
      { key: 'monthlyContribution', label: 'Monatliche Sparrate', type: 'num', nk: 2, unit: '€', min: 0, max: 500000, default: 250 },
      { key: 'annualRatePercent', label: 'Erwartete Rendite / Zins p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 30, default: 5.0 },
      { key: 'years', label: 'Anlagedauer', type: 'num', nk: 0, unit: 'Jahre', min: 1, max: 60, default: 15 },
      { key: 'applyTax', label: 'Jährliche Abgeltungsteuer (26,375 %) abziehen', type: 'checkbox', default: false },
      { key: 'taxAllowance', label: 'Jährlicher Sparerpauschbetrag', type: 'num', nk: 2, unit: '€', min: 0, max: 10000, default: 1000 },
    ],
    wissen: {
      kurz: 'Simuliert regelmäßiges Sparen (z. B. ETF-Sparplan oder Banksparplan) mit vollständiger Jahresübersicht.',
      grundlagen: [
        'Langfristig macht der Zinseszinseffekt häufig mehr als die Hälfte des gesamten Endkapitals aus.',
        'Monatliche Einzahlungen werden vorschüssig im jeweiligen Jahr anteilig verzinst.',
      ],
    },
  },
  {
    id: 'entnahmeplan',
    title: 'Entnahmeplan-Rechner (Kapitalverzehr & ewige Rente)',
    category: 'Zinsen & Geldanlage',
    description: 'Restkapital, Kapitalreichweite und maximale ewige Monatsrente bei regelmäßigen Entnahmen aus dem Vermögen.',
    related: ['sparrechner', 'frugalist', 'rentenluecke'],
    fields: [
      { key: 'initialCapital', label: 'Vorhandenes Kapital', type: 'num', nk: 2, unit: '€', min: 0, max: 100000000, default: 250000 },
      { key: 'monthlyWithdrawal', label: 'Gewünschte monatliche Entnahme', type: 'num', nk: 2, unit: '€', min: 0, max: 500000, default: 1200 },
      { key: 'annualRatePercent', label: 'Rendite / Verzinsung p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 20, default: 4.0 },
      { key: 'years', label: 'Geplante Entnahmedauer', type: 'num', nk: 0, unit: 'Jahre', min: 1, max: 60, default: 25 },
    ],
    wissen: {
      kurz: 'Berechnet, wie lange ein angespartes Vermögen bei monatlicher Auszahlung reicht.',
      grundlagen: [
        'Bleibt die monatliche Entnahme unterhalb der „ewigen Rente“, bleibt das Anfangskapital dauerhaft erhalten.',
        'Bei höherer Entnahme erfolgt ein schrittweiser Kapitalverzehr über die Entnahmedauer.',
      ],
    },
  },
  {
    id: 'sparrate',
    title: 'Sparratenrechner (Wunsch-Zielkapital)',
    category: 'Zinsen & Geldanlage',
    description: 'Ermittelt die monatlich notwendige Sparrate, um ein festes Vermögensziel in der gewünschten Zeit zu erreichen.',
    related: ['sparrechner', 'zinsrechner', 'frugalist'],
    fields: [
      { key: 'targetCapital', label: 'Gewünschtes Zielkapital', type: 'num', nk: 2, unit: '€', min: 100, max: 100000000, default: 100000 },
      { key: 'initialCapital', label: 'Vorhandenes Startkapital', type: 'num', nk: 2, unit: '€', min: 0, max: 100000000, default: 10000 },
      { key: 'annualRatePercent', label: 'Erwartete Rendite p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 30, default: 5.0 },
      { key: 'years', label: 'Anlagehorizont', type: 'num', nk: 0, unit: 'Jahre', min: 1, max: 60, default: 15 },
    ],
    wissen: {
      kurz: 'Umkehrrechnung zum Sparplan: Wie viel muss monatlich zurückgelegt werden, um das Sparziel zu erreichen?',
      grundlagen: [
        'Vorhandenes Startkapital wird über die gesamte Laufzeit aufgezinst und verringert die benötigte Sparrate.',
      ],
    },
  },
  {
    id: 'renditerechner',
    title: 'Renditerechner (Effektive Jahresrendite / CAGR)',
    category: 'Zinsen & Geldanlage',
    description: 'Berechnet die durchschnittliche jährliche Rendite (CAGR) sowie den absoluten und prozentualen Wertzuwachs.',
    related: ['zinsrechner', 'inflation', 'barwert'],
    fields: [
      { key: 'startCapital', label: 'Startkapital / Kaufpreis', type: 'num', nk: 2, unit: '€', min: 1, max: 100000000, default: 10000 },
      { key: 'endCapital', label: 'Endkapital / Verkaufswert', type: 'num', nk: 2, unit: '€', min: 0, max: 100000000, default: 18500 },
      { key: 'years', label: 'Haltedauer', type: 'num', nk: 1, unit: 'Jahre', min: 0.1, max: 100, default: 10 },
    ],
    wissen: {
      kurz: 'Ermittelt die geometrische Jahresrendite (CAGR = Compound Annual Growth Rate) einer Geldanlage.',
      grundlagen: [
        'Formel: CAGR = (Endkapital / Startkapital)^(1 / Jahre) − 1.',
        'Ermöglicht den fairen Vergleich von Anlagen mit unterschiedlichen Laufzeiten.',
      ],
    },
  },
  {
    id: 'barwert',
    title: 'Barwert- & Abzinsungsrechner',
    category: 'Zinsen & Geldanlage',
    description: 'Heutiger Wert (Present Value) einer zukünftigen Einmalzahlung bei gegebenem Kalkulationszinssatz.',
    related: ['inflation', 'zinsrechner', 'renditerechner'],
    fields: [
      { key: 'futureValue', label: 'Künftiger Betrag (Endwert)', type: 'num', nk: 2, unit: '€', min: 0, max: 100000000, default: 50000 },
      { key: 'years', label: 'Zeitraum bis Fälligkeit', type: 'num', nk: 1, unit: 'Jahre', min: 0.1, max: 100, default: 10 },
      { key: 'discountRatePercent', label: 'Abzinsungs- / Kalkulationszins p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 30, default: 3.0 },
    ],
    wissen: {
      kurz: 'Diskontiert eine künftige Zahlung auf den heutigen Stichtag (Zeitwert des Geldes).',
      grundlagen: [
        'Formel: Barwert = Zukunftswert / (1 + Zinssatz)^Jahre.',
        'Wichtig bei der Bewertung von Rentenansprüchen, Lebensversicherungen oder gestundeten Kaufpreisen.',
      ],
    },
  },
  {
    id: 'inflation',
    title: 'Inflations- & Kaufkraftrechner',
    category: 'Zinsen & Geldanlage',
    description: 'Reale Kaufkraft eines Geldbetrags in der Zukunft sowie künftiger Preis für heutige Waren und Dienstleistungen.',
    related: ['rentenluecke', 'barwert', 'zinsrechner'],
    fields: [
      { key: 'amount', label: 'Heutiger Geldbetrag', type: 'num', nk: 2, unit: '€', min: 0, max: 100000000, default: 50000 },
      { key: 'years', label: 'Zeitraum', type: 'num', nk: 1, unit: 'Jahre', min: 0.5, max: 80, default: 15 },
      { key: 'inflationPercent', label: 'Erwartete Inflation p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 30, default: 2.5 },
    ],
    wissen: {
      kurz: 'Veranschaulicht den langfristigen Kaufkraftverlust durch Geldentwertung.',
      grundlagen: [
        'Selbst bei moderaten 2,5 % Inflation pro Jahr verliert Geld in 15 Jahren über 30 % seiner realen Kaufkraft.',
      ],
    },
  },
  {
    id: 'frugalist',
    title: 'Frugalisten- & FIRE-Rechner (Finanzielle Freiheit)',
    category: 'Zinsen & Geldanlage',
    description: 'Berechnet Zielvermögen und Jahre bis zur finanziellen Unabhängigkeit nach der 4-%-Entnahmeregel.',
    related: ['sparrechner', 'entnahmeplan', 'rentenluecke'],
    fields: [
      { key: 'monthlyExpenses', label: 'Monatliche Lebenshaltungskosten', type: 'num', nk: 2, unit: '€', min: 200, max: 100000, default: 2200 },
      { key: 'currentCapital', label: 'Aktuelles Anlagevermögen', type: 'num', nk: 2, unit: '€', min: 0, max: 100000000, default: 40000 },
      { key: 'monthlySavings', label: 'Monatliche Sparrate', type: 'num', nk: 2, unit: '€', min: 0, max: 100000, default: 1200 },
      { key: 'annualReturnPercent', label: 'Erwartete Realrendite p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 20, default: 6.5 },
      { key: 'withdrawalRatePercent', label: 'Sichere Entnahmerate (z. B. 4 %)', type: 'num', nk: 2, unit: '%', min: 1, max: 10, default: 4.0 },
    ],
    wissen: {
      kurz: 'Simuliert den Weg zur finanziellen Unabhängigkeit (FIRE – Financial Independence, Retire Early).',
      grundlagen: [
        'Bei einer Entnahmerate von 4 % entspricht das Zielvermögen dem 25-fachen der jährlichen Ausgaben.',
        'Entscheidend für die Zeitdauer ist vor allem die Sparquote im Verhältnis zu den laufenden Ausgaben.',
      ],
    },
  },

  /* =========================================================================
   * 5. RENTE, FAMILIE & SOZIALES (6 Rechner)
   * ========================================================================= */
  {
    id: 'rente',
    title: 'Rentenrechner (Entgeltpunkte & Abschlag)',
    category: 'Rente, Familie & Soziales',
    description: 'Gesetzliche Brutto- und Nettorente vor Steuer aus Entgeltpunkten, aktuellem Rentenwert und vorzeitigem Rentenbeginn.',
    related: ['rentenluecke', 'einkommensteuer', 'entnahmeplan'],
    fields: [
      { key: 'earningsPoints', label: 'Gesammelte Entgeltpunkte (EP)', type: 'num', nk: 2, unit: 'EP', min: 0, max: 120, default: 42 },
      { key: 'earlyMonths', label: 'Monate vorzeitiger Rentenbeginn (0 = regulär)', type: 'num', nk: 0, unit: 'Monate', min: 0, max: 48, default: 0 },
      { key: 'pensionValue', label: 'Aktueller Rentenwert (bundeseinheitlich)', type: 'num', nk: 2, unit: '€', min: 20, max: 100, default: 42.52 },
    ],
    wissen: {
      kurz: 'Berechnet die gesetzliche Altersrente nach der Rentenformel der Deutschen Rentenversicherung.',
      grundlagen: [
        'Jeder Monat vorzeitiger Inanspruchnahme mindert die Rente dauerhaft um 0,3 % (maximal 14,4 % bei 48 Monaten).',
        'Von der Bruttorente werden Kranken- (KVdR) und Pflegeversicherungsbeiträge abgezogen; zusätzlich kann Einkommensteuer anfallen.',
      ],
    },
  },
  {
    id: 'rentenluecke',
    title: 'Rentenlücken-Rechner (mit Inflation)',
    category: 'Rente, Familie & Soziales',
    description: 'Ermittelt die nominale und inflationsbereinigte Versorgungslücke im Alter gegenüber dem heutigen Nettoeinkommen.',
    related: ['rente', 'sparrechner', 'inflation'],
    fields: [
      { key: 'currentNetMonthly', label: 'Heutiges Monatsnetto (Bedarf)', type: 'num', nk: 2, unit: '€', min: 0, max: 50000, default: 2800 },
      { key: 'expectedNetPension', label: 'Erwartete Monatsrente (netto, nominal)', type: 'num', nk: 2, unit: '€', min: 0, max: 20000, default: 1650 },
      { key: 'yearsToRetirement', label: 'Jahre bis zum Renteneintritt', type: 'num', nk: 0, unit: 'Jahre', min: 0, max: 50, default: 20 },
      { key: 'inflationPercent', label: 'Erwartete Inflation p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 15, default: 2.0 },
    ],
    wissen: {
      kurz: 'Zeigt die echte Versorgungslücke im Alter nach Berücksichtigung der bis zum Rentenbeginn wirkenden Inflation.',
      grundlagen: [
        'Die Renteninformation nennt nominale Beträge; durch Inflation entspricht die künftige Rente real einem geringeren heutigen Wert.',
      ],
    },
  },
  {
    id: 'elterngeld',
    title: 'Elterngeldrechner (Basis & ElterngeldPlus)',
    category: 'Rente, Familie & Soziales',
    description: 'Ersatzrate (65–100 %), monatliches Elterngeld sowie Geschwisterbonus nach BEEG.',
    related: ['kindergeld', 'progressionsvorbehalt', 'brutto-netto'],
    fields: [
      { key: 'monthlyNetBefore', label: 'Durchschnittliches Monatsnetto vor Geburt', type: 'num', nk: 2, unit: '€', min: 0, max: 20000, default: 2400 },
      { key: 'isPlus', label: 'ElterngeldPlus (halber Monatsbetrag, doppelte Laufzeit)', type: 'checkbox', default: false },
      { key: 'hasSiblingBonus', label: 'Geschwisterbonus (+10 %, mind. 75 € / 37,50 €)', type: 'checkbox', default: false },
    ],
    wissen: {
      kurz: 'Berechnet das monatliche Basiselterngeld (300 € – 1.800 €) oder ElterngeldPlus (150 € – 900 €) nach BEEG.',
      grundlagen: [
        'Bei Nettoeinkommen ab 1.240 € beträgt die Ersatzrate 65 % (bei Geringverdienern unter 1.000 € stufenweise bis 100 %).',
        'Elterngeld ist steuerfrei, unterliegt jedoch dem Progressionsvorbehalt.',
      ],
    },
  },
  {
    id: 'kindergeld',
    title: 'Kindergeldrechner (2026)',
    category: 'Rente, Familie & Soziales',
    description: 'Monatlicher und jährlicher Kindergeldanspruch für Familien mit dem aktuellen einheitlichen Satz pro Kind.',
    related: ['elterngeld', 'buergergeld', 'brutto-netto'],
    fields: [
      { key: 'childrenCount', label: 'Anzahl kindergeldberechtigter Kinder', type: 'num', nk: 0, unit: 'Kinder', min: 0, max: 20, default: 2 },
    ],
    wissen: {
      kurz: 'Berechnet das monatliche und jährliche Kindergeld nach dem einheitlichen Satz pro Kind.',
      grundlagen: [
        'Seit 2023 wird das Kindergeld unabhängig von der Kinderzahl einheitlich gezahlt (259 €/Monat je Kind in 2026).',
        'Im Rahmen der Günstigerprüfung vergleicht das Finanzamt automatisch Kindergeld und Kinderfreibetrag.',
      ],
    },
  },
  {
    id: 'buergergeld',
    title: 'Bürgergeld-Rechner (SGB II)',
    category: 'Rente, Familie & Soziales',
    description: 'Regelbedarfe für Erwachsene und Kinder nach Altersstufen, Unterkunftskosten und monatlicher Leistungsanspruch.',
    related: ['kindergeld', 'arbeitslosengeld', 'pfaendung'],
    fields: [
      { key: 'adults', label: 'Erwachsene in der Bedarfsgemeinschaft (1 oder 2)', type: 'num', nk: 0, unit: 'Pers.', min: 1, max: 2, default: 1 },
      { key: 'childrenUnder6', label: 'Kinder 0–5 Jahre (357 €)', type: 'num', nk: 0, unit: 'Kinder', min: 0, max: 10, default: 0 },
      { key: 'children6To13', label: 'Kinder 6–13 Jahre (390 €)', type: 'num', nk: 0, unit: 'Kinder', min: 0, max: 10, default: 1 },
      { key: 'children14To17', label: 'Jugendliche 14–17 Jahre (471 €)', type: 'num', nk: 0, unit: 'Kinder', min: 0, max: 10, default: 0 },
      { key: 'coldRent', label: 'Warm-/Kaltmiete (angemessen)', type: 'num', nk: 2, unit: '€', min: 0, max: 5000, default: 520 },
      { key: 'heating', label: 'Heizkosten / Monat', type: 'num', nk: 2, unit: '€', min: 0, max: 2000, default: 110 },
      { key: 'netIncome', label: 'Anrechenbares Nettoeinkommen (inkl. Kindergeld)', type: 'num', nk: 2, unit: '€', min: 0, max: 20000, default: 0 },
    ],
    wissen: {
      kurz: 'Ermittelt den Orientierungsanspruch auf Bürgergeld nach den Regelbedarfsstufen des SGB II.',
      grundlagen: [
        'Regelbedarfe 2026: 563 € (Alleinstehende), 506 € (je Partner), 471 € (14–17 J.), 390 € (6–13 J.), 357 € (0–5 J.).',
        'Bei Erwerbseinkommen gelten zusätzlich die Erwerbstätigenfreibeträge (§ 11b SGB II).',
      ],
    },
  },
  {
    id: 'pfaendung',
    title: 'Pfändungsfreigrenzen-Rechner (§ 850c ZPO)',
    category: 'Rente, Familie & Soziales',
    description: 'Pfändbarer Betrag und unpfändbares Rest-Nettoeinkommen abhängig von der Anzahl unterhaltsberechtigter Personen.',
    related: ['brutto-netto', 'buergergeld', 'dispokredit'],
    fields: [
      { key: 'monthlyNet', label: 'Monatliches Nettoeinkommen', type: 'num', nk: 2, unit: '€', min: 0, max: 50000, default: 2500 },
      { key: 'dependentsCount', label: 'Unterhaltsberechtigte Personen (0–5)', type: 'num', nk: 0, unit: 'Pers.', min: 0, max: 5, default: 0 },
    ],
    wissen: {
      kurz: 'Berechnet den geschützten unpfändbaren Einkommensanteil und den pfändbaren Mehrbetrag nach § 850c ZPO.',
      grundlagen: [
        'Die Grundfreigrenze steigt mit jeder gesetzlich unterhaltsberechtigten Person deutlich an.',
        'Zwischen Grundfreigrenze und Höchstbetrag bleibt dem Schuldner zusätzlich ein prozentualer Anteil des Mehrverdienstes.',
      ],
    },
  },

  /* =========================================================================
   * 6. WOHNEN & ENERGIE (5 Rechner)
   * ========================================================================= */
  {
    id: 'waermepumpe',
    title: 'Wärmepumpen-Wirtschaftlichkeitsrechner',
    category: 'Wohnen & Energie',
    description: 'Vergleich von Gas-/Ölheizung vs. Wärmepumpe inkl. KfW-Förderung, Strombedarf (JAZ) und Amortisationszeit.',
    related: ['photovoltaik', 'stromkosten', 'haushaltsnahe'],
    fields: [
      { key: 'annualFuelKwh', label: 'Bisheriger Gas-/Ölverbrauch pro Jahr', type: 'num', nk: 0, unit: 'kWh', min: 1000, max: 200000, default: 20000 },
      { key: 'fuelPriceCents', label: 'Gas-/Ölpreis (Cent/kWh)', type: 'num', nk: 2, unit: 'Ct/kWh', min: 1, max: 50, default: 11.5 },
      { key: 'powerPriceCents', label: 'Wärmepumpen-Strompreis (Cent/kWh)', type: 'num', nk: 2, unit: 'Ct/kWh', min: 5, max: 80, default: 30.0 },
      { key: 'copValue', label: 'Jahresarbeitszahl (JAZ / COP)', type: 'num', nk: 2, unit: 'JAZ', min: 1.5, max: 7.0, default: 3.8 },
      { key: 'purchasePrice', label: 'Anschaffungs- & Einbaukosten', type: 'num', nk: 2, unit: '€', min: 1000, max: 200000, default: 28000 },
      { key: 'subsidyPercent', label: 'Fördersatz (KfW 30–70 %)', type: 'num', nk: 0, unit: '%', min: 0, max: 70, default: 50 },
    ],
    wissen: {
      kurz: 'Berechnet Betriebskosten, jährliche Ersparnis und Amortisation einer Wärmepumpe gegenüber fossilen Heizungen.',
      grundlagen: [
        'Wärmepumpen-Strombedarf ≈ bisheriger Brennstoffbedarf × 0,90 (Kesselwirkungsgrad) / JAZ.',
        'Eine höhere Jahresarbeitszahl (JAZ) und ein spezieller Wärmepumpen-Stromtarif verkürzen die Amortisationszeit spürbar.',
      ],
    },
  },
  {
    id: 'photovoltaik',
    title: 'Photovoltaik- & Solarrechner',
    category: 'Wohnen & Energie',
    description: 'Jahresertrag, Eigenverbrauchs-Ersparnis, Einspeisevergütung und Amortisationszeit einer PV-Anlage.',
    related: ['waermepumpe', 'stromkosten', 'afa-linear'],
    fields: [
      { key: 'kwpCapacity', label: 'Anlagenleistung', type: 'num', nk: 2, unit: 'kWp', min: 0.5, max: 200, default: 10 },
      { key: 'sunHoursPerYear', label: 'Spezifischer Jahresertrag (kWh/kWp)', type: 'num', nk: 0, unit: 'kWh/kWp', min: 500, max: 1400, default: 980 },
      { key: 'powerPriceCents', label: 'Netz-Strompreis (Cent/kWh)', type: 'num', nk: 2, unit: 'Ct/kWh', min: 5, max: 80, default: 32.0 },
      { key: 'feedInCents', label: 'EEG-Einspeisevergütung (Cent/kWh)', type: 'num', nk: 2, unit: 'Ct/kWh', min: 0, max: 30, default: 7.9 },
      { key: 'selfConsumptionPercent', label: 'Eigenverbrauchsanteil', type: 'num', nk: 0, unit: '%', min: 0, max: 100, default: 40 },
      { key: 'investmentCost', label: 'Investitionskosten (netto / 0 % USt)', type: 'num', nk: 2, unit: '€', min: 500, max: 500000, default: 16000 },
    ],
    wissen: {
      kurz: 'Kalkuliert Wirtschaftlichkeit, Eigenverbrauchsvorteil und Amortisationsdauer einer Solaranlage.',
      grundlagen: [
        'Jede selbst verbrauchte Kilowattstunde spart den vollen Netzstrompreis und ist deutlich wertvoller als die Einspeisung.',
        'Für private PV-Anlagen bis 30 kWp gelten 0 % Umsatzsteuer sowie Einkommensteuerbefreiung (§ 3 Nr. 72 EStG).',
      ],
    },
  },
  {
    id: 'stromkosten',
    title: 'Stromkostenrechner für Geräte',
    category: 'Wohnen & Energie',
    description: 'Tages-, Monats- und Jahresstromkosten sowie kWh-Verbrauch einzelner Haushalts- oder Bürogeräte.',
    related: ['photovoltaik', 'waermepumpe', 'kraftstoffsteuer'],
    fields: [
      { key: 'watts', label: 'Leistungsaufnahme des Geräts', type: 'num', nk: 0, unit: 'Watt', min: 1, max: 50000, default: 450 },
      { key: 'dailyHours', label: 'Betriebsdauer pro Tag', type: 'num', nk: 1, unit: 'Std.', min: 0.1, max: 24, default: 4.0 },
      { key: 'priceCentsPerKwh', label: 'Strompreis (Cent/kWh)', type: 'num', nk: 2, unit: 'Ct/kWh', min: 1, max: 100, default: 32.0 },
    ],
    wissen: {
      kurz: 'Rechnet Watt-Leistung und tägliche Laufzeit direkt in Kilowattstunden und Stromkosten um.',
      grundlagen: [
        'Verbrauch pro Tag (kWh) = Leistung (Watt) × Stunden / 1.000; Jahresverbrauch = Tagesverbrauch × 365.',
      ],
    },
  },
  {
    id: 'kaufnebenkosten',
    title: 'Kaufnebenkosten-Rechner (Immobilie)',
    category: 'Wohnen & Energie',
    description: 'Grunderwerbsteuer nach Bundesland, Notar-, Grundbuch- und Maklerkosten sowie Nebenkostenquote beim Hauskauf.',
    related: ['grunderwerbsteuer', 'hypothek', 'mieten-kaufen'],
    fields: [
      { key: 'purchasePrice', label: 'Kaufpreis der Immobilie', type: 'num', nk: 2, unit: '€', min: 10000, max: 50000000, default: 420000 },
      { key: 'stateCode', label: 'Bundesland', type: 'select', options: STATE_OPTIONS, default: 'NI' },
      { key: 'brokerPercent', label: 'Maklerprovision (Käuferanteil inkl. MwSt.)', type: 'num', nk: 2, unit: '%', min: 0, max: 10, default: 3.57 },
      { key: 'includeLandCharge', label: 'Grundschuldbestellung (ca. +0,5 % Notar/Grundbuch)', type: 'checkbox', default: true },
    ],
    wissen: {
      kurz: 'Ermittelt alle einmaligen Erwerbsnebenkosten beim Immobilienkauf nach Bundesland.',
      grundlagen: [
        'Banken verlangen in der Regel, dass zumindest die Kaufnebenkosten (ca. 9–12 %) aus Eigenkapital gedeckt werden.',
        'Die Maklercourtage wird bei Wohnimmobilien regelmäßig hälftig zwischen Käufer und Verkäufer geteilt (oft 3,57 %).',
      ],
    },
  },
  {
    id: 'mieten-kaufen',
    title: 'Mieten oder Kaufen – Vergleichsrechner',
    category: 'Wohnen & Energie',
    description: 'Langfristiger Gesamtkosten-Vergleich zwischen Miete (mit Mietsteigerung) und Immobilienkauf inkl. Darlehen & Instandhaltung.',
    related: ['hypothek', 'kaufnebenkosten', 'sparrechner'],
    fields: [
      { key: 'monthlyColdRent', label: 'Aktuelle Kaltmiete / Monat', type: 'num', nk: 2, unit: '€', min: 100, max: 20000, default: 1300 },
      { key: 'rentGrowthPercent', label: 'Jährliche Mietsteigerung', type: 'num', nk: 2, unit: '%', min: 0, max: 10, default: 2.0 },
      { key: 'purchasePrice', label: 'Kaufpreis der Immobilie', type: 'num', nk: 2, unit: '€', min: 10000, max: 20000000, default: 420000 },
      { key: 'closingCostPercent', label: 'Kaufnebenkosten', type: 'num', nk: 2, unit: '%', min: 0, max: 20, default: 10.5 },
      { key: 'equity', label: 'Vorhandenes Eigenkapital', type: 'num', nk: 2, unit: '€', min: 0, max: 20000000, default: 90000 },
      { key: 'loanInterestPercent', label: 'Darlehenszins p. a.', type: 'num', nk: 2, unit: '%', min: 0, max: 15, default: 3.7 },
      { key: 'years', label: 'Betrachtungszeitraum', type: 'num', nk: 0, unit: 'Jahre', min: 5, max: 45, default: 25 },
    ],
    wissen: {
      kurz: 'Stellt den kumulierten Geldabfluss für Miete und Immobilienkauf über den Betrachtungszeitraum gegenüber.',
      grundlagen: [
        'Beim Kauf werden Eigenkapital, Kaufnebenkosten, Kreditraten sowie ca. 1 % jährliche Instandhaltungsrücklage einbezogen.',
        'Dem höheren Gesamtabfluss beim Kauf steht am Ende der Laufzeit das schuldenfreie Immobilieneigentum gegenüber.',
      ],
    },
  },
];

export const CALCULATOR_MAP = Object.fromEntries(CALCULATORS.map((c) => [c.id, c]));
