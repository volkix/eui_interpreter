-- =============================================================================
-- Euphorix Tutorial - Kapitel 13: Office-Integration, Excel, CSV & PDF-Reporting
-- Behandelte Module: std/csv.e, std/excel.e, std/pdf_report.e, std/filesys.e
-- Ausführen mit: ./euphorix tutorial/13_office_und_reporting.ex
-- =============================================================================

include std/csv.e as csv
include std/excel.e as excel
include std/pdf_report.e as pdf
include std/filesys.e as filesys

puts(1, "=====================================================================\n")
puts(1, "  KAPITEL 13: Office, Excel (.xlsx), CSV & PDF-Reporting\n")
puts(1, "=====================================================================\n\n")

sequence spalten = {"KundenNr", "Firma", "Stadt", "Umsatz_EUR", "Status"}
sequence zeilen = {
    {1001, "Müller Maschinenbau GmbH", "München", 84500.50, "Aktiv"},
    {1002, "Schmidt IT-Consulting", "Berlin", 42300.00, "Aktiv"},
    {1003, "Alpenlogistik AG", "Garmisch", 112000.00, "Premium"}
}

-- -----------------------------------------------------------------------------
-- 1. std/csv.e - RFC-4180 CSV-Erzeugung, Export & Import
-- Unterstützt beliebige Trennzeichen (z. B. ';' für deutsches Excel).
-- -----------------------------------------------------------------------------
puts(1, "--- 1. std/csv.e ---\n")
sequence csv_pfad = "/tmp/tutorial_kunden.csv"
integer csv_ok = csv:write_file(csv_pfad, spalten, zeilen, ';')
if csv_ok then
    sequence csv_daten = csv:read_file(csv_pfad, ';')
    printf(1, "CSV exportiert & importiert: %d Spalten, %d Zeilen (1. Firma: %s)\n", {
        length(csv_daten[1]), length(csv_daten[2]), csv_daten[2][1][2]
    })
    filesys:delete_file(csv_pfad)
end if
puts(1, "\n")


-- -----------------------------------------------------------------------------
-- 2. std/excel.e - Native Excel OpenXML (.xlsx) ohne Office-Installation
-- Schreibt und liest echte Excel-Arbeitsmappen direkt aus der JVM.
-- -----------------------------------------------------------------------------
puts(1, "--- 2. std/excel.e ---\n")
sequence xlsx_pfad = "/tmp/tutorial_kunden.xlsx"
integer xlsx_ok = excel:write_file(xlsx_pfad, spalten, zeilen, "Kundenübersicht")
if xlsx_ok then
    atom xlsx_bytes = filesys:file_length(xlsx_pfad)
    sequence xlsx_daten = excel:read_file(xlsx_pfad)
    printf(1, "Excel (.xlsx) erzeugt (%d Bytes) & zurückgelesen (%d Zeilen inkl. Header)\n", {
        xlsx_bytes, length(xlsx_daten[2])
    })
    filesys:delete_file(xlsx_pfad)
end if
puts(1, "\n")


-- -----------------------------------------------------------------------------
-- 3. std/pdf_report.e - Native Geschäftsberichte als PDF 1.4
-- Erzeugt druckfertige Berichte mit Titelbanner, Metadaten & Zebratabellen.
-- -----------------------------------------------------------------------------
puts(1, "--- 3. std/pdf_report.e ---\n")
sequence pdf_pfad = "/tmp/tutorial_bericht.pdf"
sequence meta = {
    "Mandant: Euphorix Demo GmbH",
    "Berichtszeitraum: Q4 2026",
    "Erstellt durch: Controlling"
}
integer pdf_ok = pdf:create_report(pdf_pfad, "Umsatzbericht 2026", meta, spalten, zeilen)
if pdf_ok then
    printf(1, "PDF-Geschäftsbericht erzeugt: %d Bytes (Standard PDF 1.4)\n", {
        filesys:file_length(pdf_pfad)
    })
    filesys:delete_file(pdf_pfad)
end if
puts(1, "Alle temporären Office-Dateien sauber bereinigt.\n")
