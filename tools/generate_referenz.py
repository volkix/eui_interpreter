#!/usr/bin/env python3
"""
Euphorix Funktions- & Prozedur-Referenz Generator (FUNKTIONSREFERENZ.md)
Extrahiert ausnahmslos alle Built-in-Standardroutinen sowie alle öffentlichen
Prozeduren und Funktionen aller eu_include/-Module inkl. Erklärung & Praxisbeispiel.
"""

import glob
import os
import re
from collections import OrderedDict

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
EU_INCLUDE = os.path.join(ROOT, "eu_include")
OUTPUT_MD = os.path.join(ROOT, "FUNKTIONSREFERENZ.md")

# =============================================================================
# 1. Alle fest eingebauten Built-in-Routinen (mit Erklärung & wirksamem Beispiel)
# =============================================================================

BUILTIN_SECTIONS = [
    ("1.1 Typprüfungen & Vergleiche", [
        ("function integer(object x)",
         "Prüft, ob `x` eine Ganzzahl (Integer) ist. Gibt `1` zurück, sonst `0`.",
         'integer ok = integer(42)       -- 1\ninteger no = integer(3.14)     -- 0\ninteger no2 = integer("42")    -- 0'),
        ("function atom(object x)",
         "Prüft, ob `x` ein numerischer Einzelwert (Ganzzahl oder Gleitkommazahl) ist. Gibt `1` oder `0` zurück.",
         'atom a = atom(3.14159)         -- 1\natom b = atom(7)               -- 1\natom c = atom({1, 2, 3})       -- 0'),
        ("function sequence(object x)",
         "Prüft, ob `x` eine Sequenz (Liste oder Zeichenkette) ist. Gibt `1` oder `0` zurück.",
         'integer s1 = sequence("Hallo") -- 1\ninteger s2 = sequence({1, 2})  -- 1\ninteger s3 = sequence(99)      -- 0'),
        ("function object(object x)",
         "Prüft, ob die Variable `x` initialisiert ist (immer `1` für jeden zugewiesenen Wert).",
         'object wert = "Euphorix"\nif object(wert) then\n    puts(1, "Variable ist belegt\\n")\nend if'),
        ("function equal(object a, object b)",
         "Vergleicht zwei beliebige Euphorix-Objekte (Zahlen, Strings, tief verschachtelte Sequenzen) exakt auf Gleichheit (`1` oder `0`).",
         'if equal("Euphorix", "Euphorix") then\n    puts(1, "Identisch!\\n")\nend if\ninteger eq = equal({1, {2, 3}}, {1, {2, 3}}) -- 1'),
        ("function compare(object a, object b)",
         "Vergleicht zwei beliebige Objekte lexikographisch: `-1` wenn `a < b`, `0` wenn gleich, `+1` wenn `a > b`.",
         'integer c1 = compare("Apfel", "Birne") -- -1\ninteger c2 = compare(10, 10)           --  0\ninteger c3 = compare({2, 1}, {1, 9})   --  1'),
    ]),
    ("1.2 Sequenz- & Stringoperationen", [
        ("function length(object s)",
         "Gibt die Anzahl der Elemente einer Sequenz (bzw. Zeichen/Bytes eines Strings) zurück.",
         'integer n1 = length("Euphorix")    -- 8\ninteger n2 = length({10, 20, 30})  -- 3'),
        ("function append(sequence s, object x)",
         "Hängt `x` als **einzelnes neues Element** an das Ende der Sequenz `s` an.",
         'sequence liste = {1, 2}\nliste = append(liste, 3)         -- {1, 2, 3}\nliste = append(liste, {4, 5})    -- {1, 2, 3, {4, 5}}'),
        ("function prepend(sequence s, object x)",
         "Fügt `x` als einzelnes neues Element an den **Anfang** der Sequenz `s` ein.",
         'sequence namen = {"Berta", "Cäsar"}\nnamen = prepend(namen, "Anton")  -- {"Anton", "Berta", "Cäsar"}'),
        ("function repeat(object item, atom count)",
         "Erzeugt eine neue Sequenz der Länge `count`, in der jedes Element gleich `item` ist.",
         'sequence linie = repeat(\'-\', 40)        -- "----------------------------------------"\nsequence nullen = repeat(0, 5)          -- {0, 0, 0, 0, 0}'),
        ("function insert(sequence target, object what, integer index)",
         "Fügt `what` als einzelnes Element an der 1-basierten Position `index` ein.",
         'sequence s = {10, 30, 40}\ns = insert(s, 20, 2)             -- {10, 20, 30, 40}'),
        ("function splice(sequence target, object what, integer index)",
         "Spleißt alle Elemente der Sequenz `what` flach an Position `index` in `target` ein.",
         'sequence s = "Hallo Welt"\ns = splice(s, "schöne ", 7)      -- "Hallo schöne Welt"'),
        ("function head(sequence source, atom size = 1)",
         "Gibt die ersten `size` Elemente der Sequenz `source` zurück.",
         'sequence top3 = head({10, 20, 30, 40, 50}, 3) -- {10, 20, 30}'),
        ("function tail(sequence source, atom size = length(source)-1)",
         "Gibt die letzten `size` Elemente (oder ohne `size` alle Elemente ab Index 2) zurück.",
         'sequence rest = tail({10, 20, 30, 40})        -- {20, 30, 40}\nsequence last2 = tail({10, 20, 30, 40}, 2)    -- {30, 40}'),
        ("function remove(sequence target, atom start, atom stop = start)",
         "Entfernt das Element bei `start` (oder den gesamten Bereich `start..stop`) aus `target`.",
         'sequence s = "Hallo schöne Welt"\ns = remove(s, 7, 13)             -- "Hallo Welt"'),
        ("function replace(sequence target, object replacement, integer start, integer stop = start)",
         "Ersetzt den Bereich `start..stop` in `target` durch `replacement`.",
         'sequence s = "Hallo Welt"\ns = replace(s, "Euphorix", 7, 10) -- "Hallo Euphorix"'),
        ("function find(object needle, sequence haystack, integer start = 1)",
         "Sucht das Element `needle` in `haystack` ab Position `start` und liefert den 1-basierten Index oder `0`.",
         'integer pos = find("Berlin", {"Hamburg", "Berlin", "München"}) -- 2'),
        ("function find_from(object needle, sequence haystack, integer start)",
         "Sucht `needle` in `haystack` explizit ab Index `start` (hilfreich für Mehrfachtreffer).",
         'integer p1 = find(\'a\', "Banane")          -- 2\ninteger p2 = find_from(\'a\', "Banane", 3)  -- 4'),
        ("function match(sequence needle, sequence haystack, integer start = 1)",
         "Sucht die Teilsequenz / den Teilstring `needle` in `haystack` ab `start` (1-basierter Startindex oder `0`).",
         'integer pos = match("Server", "Euphorix Server Pages") -- 10'),
        ("function match_from(sequence needle, sequence haystack, integer start)",
         "Sucht den Teilstring `needle` in `haystack` ab der expliziten Startposition `start`.",
         'integer p2 = match_from("an", "Ananas Banane", 4) -- 9'),
    ]),
    ("1.3 Konsole, Formatierung & Datei-I/O", [
        ("procedure puts(integer fn, object text)",
         "Schreibt Text oder ein einzelnes Byte auf den Kanal `fn` (`1` = STDOUT, `2` = STDERR oder offenes Datei-Handle).",
         'puts(1, "Hallo Euphorix!\\n")\nputs(2, "Warnung: Demo-Modus aktiv\\n")'),
        ("procedure print(integer fn, object x)",
         "Gibt beliebige Euphorix-Objekte (Zahlen, verschachtelte Sequenzen) in ihrer Rohform auf `fn` aus.",
         'print(1, {10, 20, {30, 40}})  -- {10,20,{30,40}}'),
        ("procedure printf(integer fn, sequence fmt, object values)",
         "Formatiert Werte nach C-/Euphoria-Formatstring (`%d`, `%f`, `%.2f`, `%s`, `%x`) und schreibt sie auf `fn`.",
         'printf(1, "Artikel: %-12s | Preis: %8.2f EUR\\n", {"NVMe SSD", 129.90})'),
        ("function sprintf(sequence fmt, object values)",
         "Formatiert Werte nach Formatstring und gibt das Ergebnis als neuen String zurück (ohne Ausgabe).",
         'sequence zeile = sprintf("Rechnung #%04d: %.2f €", {42, 199.50})\n-- "Rechnung #0042: 199.50 €"'),
        ("function open(sequence path, sequence mode, integer cleanup = 0)",
         "Öffnet eine Datei im Modus `\"r\"`, `\"w\"`, `\"a\"`, `\"rb\"`, `\"wb\"` oder `\"u\"`. Gibt ein Datei-Handle (`>= 3`) oder `-1` bei Fehler zurück.",
         'integer fn = open("protokoll.txt", "w")\nif fn != -1 then\n    puts(fn, "Eintrag 1\\n")\n    close(fn)\nend if'),
        ("procedure close(atom fn)",
         "Schließt ein zuvor mit `open()` geöffnetes Datei-Handle und schreibt gepufferte Daten auf die Platte.",
         'integer fn = open("daten.txt", "r")\nif fn != -1 then\n    object zeile = gets(fn)\n    close(fn)\nend if'),
        ("function gets(integer fn)",
         "Liest die nächste Textzeile (inkl. `\\n`) aus Datei `fn` (`0` = STDIN) oder gibt `-1` bei Dateiende (EOF) zurück.",
         'integer fn = open("README.md", "r")\nobject z = gets(fn)\nif sequence(z) then puts(1, z) end if\nclose(fn)'),
        ("function getc(integer fn)",
         "Liest ein einzelnes Byte (`0..255`) aus Datei `fn` oder gibt `-1` bei EOF zurück.",
         'integer fn = open("README.md", "rb")\ninteger ch = getc(fn) -- z. B. 35 (\'#\')\nclose(fn)'),
        ("function seek(integer fn, atom pos)",
         "Positioniert den Lese-/Schreibzeiger der Datei `fn` auf Byte-Offset `pos` (`-1` springt ans Dateiende). Gibt `0` bei Erfolg zurück.",
         'integer fn = open("README.md", "rb")\ninteger rc = seek(fn, 0) -- Anfang der Datei\nclose(fn)'),
        ("function where(integer fn)",
         "Gibt die aktuelle Byte-Position des Dateizeigers in der geöffneten Datei `fn` zurück.",
         'integer fn = open("README.md", "rb")\ninteger _ = seek(fn, -1)\natom groesse = where(fn)\nclose(fn)'),
        ("procedure flush(integer fn)",
         "Leert den Ausgabepuffer des Kanals `fn` sofort auf Betriebssystemebene.",
         'puts(1, "Fortschritt 50%... ")\nflush(1)'),
        ("function get_key()",
         "Liest nicht-blockierend eine gedrückte Taste von der Konsole (gibt `-1` zurück, wenn keine Taste im Puffer liegt).",
         'integer k = get_key()\nif k != -1 then printf(1, "Taste: %d\\n", {k}) end if'),
        ("procedure clear_screen()",
         "Löscht den sichtbaren Konsolenbildschirm und setzt den Cursor nach links oben.",
         'clear_screen()\nputs(1, "Willkommen im Terminal-Cockpit\\n")'),
        ("procedure position(integer row, integer column)",
         "Setzt den Terminal-Cursor auf die 1-basierte Zeile `row` und Spalte `column`.",
         'position(3, 10)\nputs(1, "Status: BEREIT")'),
    ]),
    ("1.4 Mathematik, Bit-Operationen, Zufall & Hashing", [
        ("function floor(object x)",
         "Rundet `x` (Zahl oder Sequenz von Zahlen) auf die nächstkleinere Ganzzahl ab.",
         'integer a = floor(3.9)          -- 3\ninteger b = floor(-3.1)         -- -4\nsequence s = floor({1.7, 2.2})  -- {1, 2}'),
        ("function remainder(object a, object b)",
         "Berechnet den Divisionsrest `a mod b` (Vorzeichen entspricht `a`). Funktioniert elementweise auf Sequenzen.",
         'integer r = remainder(17, 5)    -- 2\ninteger gerade = (remainder(42, 2) = 0) -- 1'),
        ("function sqrt(object x)",
         "Berechnet die Quadratwurzel von `x` (Atom oder Sequenz).",
         'atom wurzel = sqrt(81)          -- 9.0\nsequence w = sqrt({4, 9, 16})   -- {2, 3, 4}'),
        ("function power(object base, object exp)",
         "Berechnet `base` hoch `exp` (z. B. Zinseszins `power(1.05, 10)`).",
         'atom endkap = 10000 * power(1.05, 10) -- 16288.95'),
        ("function log(object x)",
         "Berechnet den natürlichen Logarithmus $\\ln(x)$ (Basis $e$).",
         'atom ln_e = log(2.718281828459) -- ca. 1.0\natom log10_100 = log(100) / log(10) -- 2.0'),
        ("function sin(object angle)",
         "Berechnet den Sinus eines Winkels im Bogenmaß (Radiant).",
         'atom y = sin(3.1415926535 / 2)  -- 1.0'),
        ("function cos(object angle)",
         "Berechnet den Kosinus eines Winkels im Bogenmaß (Radiant).",
         'atom x = cos(0)                 -- 1.0'),
        ("function tan(object angle)",
         "Berechnet den Tangens eines Winkels im Bogenmaß (Radiant).",
         'atom t = tan(3.1415926535 / 4)  -- ca. 1.0'),
        ("function arctan(object tangent)",
         "Berechnet den Arkustangens im Bogenmaß (`-PI/2` bis `+PI/2`).",
         'atom pi = 4 * arctan(1)         -- 3.14159265358979'),
        ("function and_bits(object a, object b)",
         "Führt ein bitweises logisches UND auf 32-Bit-Werten (oder Sequenzen) aus.",
         'integer masked = and_bits(#FF0A, #00FF) -- #0A (10)'),
        ("function or_bits(object a, object b)",
         "Führt ein bitweises logisches ODER aus (ideal zum Kombinieren von Flag-Bitmasken).",
         'integer flags = or_bits(#01, #04) -- #05 (5)'),
        ("function xor_bits(object a, object b)",
         "Führt ein bitweises Exklusiv-ODER (XOR) aus.",
         'integer toggled = xor_bits(#0F, #03) -- #0C (12)'),
        ("function not_bits(object a)",
         "Invertiert alle Bits eines 32-Bit-Wertes.",
         'atom inv = not_bits(0)'),
        ("function rand(object maximum)",
         "Liefert eine ganzzahlige Zufallszahl zwischen `1` und `maximum` (inklusive).",
         'integer wuerfel = rand(6)            -- 1..6\nsequence lotto = rand(repeat(49, 6)) -- 6 Zufallszahlen 1..49'),
        ("function hash(object source, atom algo)",
         "Berechnet einen Hashwert für ein beliebiges Euphorix-Objekt (`std/hash.e`: `ADLER32`, `HSIEH32`, `MD5`, `SHA256`).",
         'include std/hash.e as h\nobject digest = hash("Euphorix", h:ADLER32)'),
    ]),
    ("1.5 Zeit, System, Kommandozeile & Prozesssteuerung", [
        ("function time()",
         "Gibt die seit Programmstart vergangene Zeit in Sekunden (mit hoher Nachkomma-Auflösung) zurück.",
         'atom t0 = time()\n-- Arbeit ausführen ...\nprintf(1, "Dauer: %.4f s\\n", {time() - t0})'),
        ("function date()",
         "Gibt das aktuelle Systemdatum als 8-elementige Sequenz `{Jahr-1900, Monat, Tag, Std, Min, Sek, Wochentag, TagImJahr}` zurück.",
         'sequence d = date()\nprintf(1, "Heute: %02d.%02d.%04d\\n", {d[3], d[2], d[1] + 1900})'),
        ("function command_line()",
         "Gibt Programmname und alle übergebenen CLI-Argumente als Sequenz von Strings zurück.",
         'sequence args = command_line()\nfor i = 1 to length(args) do\n    printf(1, "Arg %d: %s\\n", {i, args[i]})\nend for'),
        ("function option_switches()",
         "Gibt die beim Start der VM übergebenen Interpreter-Schalter (z. B. `-w`, `-i`) als Sequenz zurück.",
         'sequence sw = option_switches()\nprintf(1, "Anzahl Schalter: %d\\n", {length(sw)})'),
        ("function include_paths(integer convert)",
         "Liefert alle aktiven Suchpfade für `include`-Dateien.",
         'sequence pfade = include_paths(0)\nprintf(1, "Erster Include-Pfad: %s\\n", {pfade[1]})'),
        ("function getenv(sequence var_name)",
         "Liest eine Umgebungsvariable des Betriebssystems (gibt String zurück oder `-1`, wenn nicht gesetzt).",
         'object home = getenv("HOME")\nif sequence(home) then puts(1, "HOME=" & home & "\\n") end if'),
        ("function platform()",
         "Gibt die aktuelle Plattform-Konstante zurück (`2` = WIN32, `3` = LINUX, `7` = OSX).",
         'if platform() = 3 then\n    puts(1, "Läuft unter Linux\\n")\nend if'),
        ("procedure system(sequence command, integer mode = 0)",
         "Führt einen Betriebssystem-Befehl über die Shell aus (ohne Rückgabewert).",
         'system("uname -s", 2)'),
        ("function system_exec(sequence command, integer mode = 0)",
         "Führt einen Betriebssystem-Befehl aus und gibt dessen Exit-Code zurück (`0` = Erfolg).",
         'integer rc = system_exec("ls -la >/dev/null", 2)\nprintf(1, "Exit-Code: %d\\n", {rc})'),
        ("procedure abort(atom error_code)",
         "Beendet das Programm sofort mit dem angegebenen Exit-Code (`0` = Erfolg, ungleich `0` = Fehler).",
         'if not equal("ok", "ok") then\n    puts(2, "Abbruch wegen Fehler\\n")\n    abort(1)\nend if'),
        ("procedure warning(sequence message)",
         "Gibt eine Laufzeit-Warnmeldung auf STDERR aus, ohne das Programm abzubrechen.",
         'warning("Veralteter Parameter verwendet – bitte auf v2 umstellen.")'),
        ("procedure profile(integer enabled)",
         "Aktiviert (`1`) oder deaktiviert (`0`) den eingebauten VM-Profiler zur Laufzeit. Am Programmende wird eine nach Eigenzeit sortierte Hotspot-Tabelle aller aufgerufenen Routinen ausgegeben (alternativ per CLI `--profile`).",
         'profile(1)\n-- rechenintensiver Code ...\nprofile(0)'),
        ("procedure trace(integer level)",
         "Aktiviert (`1`/`2`) oder deaktiviert (`0`) leichtgewichtiges Routine-Tracing auf STDERR zur Fehlersuche.",
         'trace(1)\n-- Routinenaufrufe werden protokolliert\ntrace(0)'),
    ]),
    ("1.6 Dynamische Aufrufe, C-FFI, Speicher & Kooperatives Multitasking", [
        ("function routine_id(sequence routine_name)",
         "Ermittelt die numerische ID einer Prozedur oder Funktion anhand ihres Namens (für Callbacks, Events, `esp:register_func`). Gibt `-1` zurück, wenn nicht gefunden.",
         'function doppelt(atom x) return x * 2 end function\ninteger rid = routine_id("doppelt")\nprintf(1, "Ergebnis: %g\\n", {call_func(rid, {21})}) -- 42'),
        ("function call_func(integer id, sequence args = {})",
         "Ruft eine per `routine_id()` ermittelte Funktion dynamisch mit der Argumentliste `args` auf und liefert deren Rückgabewert.",
         'function addiere(atom a, atom b) return a + b end function\ninteger rid = routine_id("addiere")\natom summe = call_func(rid, {17, 25}) -- 42'),
        ("procedure call_proc(integer id, sequence args = {})",
         "Ruft eine per `routine_id()` ermittelte Prozedur dynamisch mit der Argumentliste `args` auf.",
         'procedure sag_hallo(sequence name) printf(1, "Hallo %s!\\n", {name}) end procedure\ncall_proc(routine_id("sag_hallo"), {"Euphorix"})'),
        ("function machine_func(integer machine_id, object args = {})",
         "Ruft eine interne VM-Maschinenfunktion direkt über ihre numerische Opcode-ID auf (Basis für `std/http.e`, `std/sqlite.e`, `std/java.e` etc.).",
         '-- Beispiel: Internen VM-Aufruf kapseln (typischerweise über std/*.e genutzt)\nobject res = machine_func(64, {})'),
        ("procedure machine_proc(integer machine_id, object args = {})",
         "Ruft eine interne VM-Maschinenprozedur über ihre numerische ID auf.",
         '-- Beispiel: Interner VM-Prozeduraufruf (typischerweise über std/*.e gekapselt)\n-- machine_proc(M_SLEEP, 1)'),
        ("function peek(object addr_n_length) / peeks / peek2s / peek2u / peek4s / peek4u / peek8s / peek8u / peek_longs / peek_longu / peek_string / peek_pointer",
         "Liest Bytes, 16-/32-/64-Bit-Ganzzahlen, C-Strings oder Pointer direkt aus einem mit `machine:allocate()` reservierten nativen Speicherblock.",
         'include std/machine.e as m\natom buf = m:allocate(16)\npoke(buf, "Euphorix" & 0)\nsequence txt = peek_string(buf) -- "Euphorix"\nm:free(buf)'),
        ("procedure poke(atom addr, object x) / poke2 / poke4 / poke8 / poke_long / poke_pointer",
         "Schreibt Bytes, 16-/32-/64-Bit-Werte oder Pointer direkt in einen nativen Speicherblock.",
         'include std/machine.e as m\natom buf = m:allocate(8)\npoke4(buf, 123456)\nprintf(1, "Gelesen: %d\\n", {peek4s(buf)})\nm:free(buf)'),
        ("procedure mem_copy(atom dest, atom src, integer len)",
         "Kopiert `len` Bytes direkt von der nativen Speicheradresse `src` nach `dest`.",
         'include std/machine.e as m\natom a = m:allocate(8)\natom b = m:allocate(8)\npoke(a, "12345678")\nmem_copy(b, a, 8)\nm:free(a) m:free(b)'),
        ("procedure mem_set(atom dest, integer byte_val, integer count)",
         "Füllt `count` Bytes ab Adresse `dest` mit dem Byte-Wert `byte_val`.",
         'include std/machine.e as m\natom buf = m:allocate(16)\nmem_set(buf, 0, 16) -- Kompletten Block nullen\nm:free(buf)'),
        ("function delete_routine(object x, integer rid)",
         "Verknüpft ein Objekt `x` mit einer Destruktor-Routine `rid`, die automatisch beim Freigeben oder `delete(x)` aufgerufen wird.",
         'procedure aufraeumen(object res) puts(1, "Ressource freigegeben\\n") end procedure\nobject h = delete_routine({1, 2}, routine_id("aufraeumen"))\ndelete(h)'),
        ("procedure delete(object x)",
         "Führt die per `delete_routine()` registrierten Aufräum-Routinen für `x` explizit sofort aus.",
         'procedure cleanup(object o) puts(1, "Freigegeben\\n") end procedure\nobject res = delete_routine("handle", routine_id("cleanup"))\ndelete(res)'),
        ("function task_create(integer rid, sequence args)",
         "Erzeugt einen kooperativen Task für die Prozedur `rid` mit Argumentliste `args` und liefert dessen Task-ID zurück.",
         'procedure arbeiter(sequence tag) puts(1, tag & "\\n") task_yield() end procedure\natom tid = task_create(routine_id("arbeiter"), {"Job-1"})\ntask_schedule(tid, 1)'),
        ("procedure task_schedule(atom task_id, object schedule)",
         "Plant einen kooperativen Task zur Ausführung ein (entweder Anzahl Durchläufe oder Zeitintervall `{min_s, max_s}`).",
         'task_schedule(tid, 1) -- Task sofort im nächsten Scheduling-Zyklus ausführen'),
        ("procedure task_yield()",
         "Gibt die CPU kooperativ an den nächsten eingeplanten Task frei.",
         'for i = 1 to 5 do\n    printf(1, "Schritt %d\\n", {i})\n    task_yield()\nend for'),
        ("function task_self()",
         "Gibt die Task-ID des aktuell laufenden Tasks zurück (`0` = Haupt-Task).",
         'printf(1, "Aktuelle Task-ID: %g\\n", {task_self()})'),
        ("function task_list()",
         "Liefert eine Sequenz aller derzeit aktiven oder pausierten Task-IDs.",
         'sequence aktive = task_list()\nprintf(1, "Aktive Tasks: %d\\n", {length(aktive)})'),
        ("function task_status(atom task_id)",
         "Gibt den Status eines Tasks zurück (`1` = aktiv, `0` = pausiert, `-1` = beendet/unbekannt).",
         'integer st = task_status(task_self()) -- 1'),
        ("procedure task_suspend(atom task_id)",
         "Pausiert einen eingeplanten Task, bis er per `task_schedule()` wieder aktiviert wird.",
         'task_suspend(tid)'),
        ("procedure task_clock_start() / procedure task_clock_stop()",
         "Startet bzw. pausiert die interne Zeitbasis für zeitgesteuerte kooperative Tasks.",
         'task_clock_stop()\n-- zeitkritische Pause ohne Ablauf der Task-Timer\ntask_clock_start()'),
    ]),
]

# =============================================================================
# 2. Modul-Kategorisierung (alle eu_include/-Dateien)
# =============================================================================

CATEGORIES = OrderedDict([
    ("2.1 Template-Engine, Web-UI & TUI", [
        "std/esp.e", "std/vsui.e", "std/vstui.e", "std/ui5.e",
    ]),
    ("2.2 Künstliche Intelligenz: MCP, RAG & LLM", [
        "std/mcp.e", "std/rag.e", "std/llm.e",
    ]),
    ("2.3 Finanz- & Steuer-Suite (finanz/*.e)", [
        "finanz/finanz.e", "finanz/engine.e", "finanz/kredit.e", "finanz/zins_anlage.e", "finanz/steuern.e",
        "finanz/gehalt.e", "finanz/rente.e", "finanz/wohnen_energie.e",
    ]),
    ("2.4 Datenbanken & Dokumentenformate", [
        "std/sqlite.e", "std/pgsql.e", "std/migrate.e", "std/jsondb.e",
        "std/json.e", "std/json_schema.e", "std/xml.e",
        "std/csv.e", "std/excel.e", "std/pdf_report.e",
        "std/serialize.e", "std/base64.e",
    ]),
    ("2.5 Web, Netzwerk, Mail, Sicherheit & Realtime", [
        "std/http.e", "std/mail.e", "std/socket.e", "std/auth.e", "std/session.e", "std/sse.e",
        "std/net/common.e", "std/net/dns.e", "std/net/url.e",
    ]),
    ("2.6 Nebenläufigkeit, Threads, Channels & Scheduling", [
        "std/thread.e", "std/channel.e", "std/task.e", "std/cron.e", "std/pipeio.e",
    ]),
    ("2.7 Datenstrukturen, Suche, Sortierung & Typen", [
        "std/sequence.e", "std/map.e", "std/stack.e", "std/search.e", "std/sort.e",
        "std/types.e", "std/utils.e", "std/flags.e", "std/hash.e",
    ]),
    ("2.8 Textverarbeitung, UTF-8 & Regex", [
        "std/text.e", "std/utf8.e", "std/regex.e", "std/wildcard.e",
        "std/convert.e", "std/get.e", "std/pretty.e",
    ]),
    ("2.9 I/O, Dateisystem, Logging, Umgebung & Datum/Zeit", [
        "std/io.e", "std/filesys.e", "std/console.e",
        "std/os.e", "std/cmdline.e", "std/env.e", "std/log.e", "std/datetime.e",
    ]),
    ("2.10 Mathematik, Statistik, Primzahlen & Zufall", [
        "std/math.e", "std/mathcons.e", "std/stats.e", "std/rand.e",
        "std/primes.e", "std/scinot.e",
    ]),
    ("2.11 Java-Interoperabilität & Speicher", [
        "std/java.e", "std/machine.e",
    ]),
    ("2.12 Fehlerbehandlung, Testing & System-Info", [
        "std/error.e", "std/unittest.e", "euphoria/info.e",
    ]),
])

# Handkuratierte, besonders aussagekräftige Beispiele für die wichtigsten neuen Enterprise-Module
CURATED_EXAMPLES = {
    # std/esp.e
    ("std/esp.e", "render"): 'include std/esp.e as esp\nsequence html = esp:render("<h1>Hallo <%= name %></h1>", {{"name", "Volker"}})\n-- "<h1>Hallo Volker</h1>"',
    ("std/esp.e", "render_file"): 'include std/esp.e as esp\nsequence html = esp:render_file("demo/views/index.esp", {{"summe", "50000"}, {"zins", "4,5"}, {"jahre", "5"}})',
    ("std/esp.e", "exec"): 'include std/esp.e as esp\nsequence tpl = "<%@ page include=\\"finanz/kredit.e\\" %><% sequence r = calc_kredit(50000, 60, 4.5, 1) %>Rate: <%= esp_eur(r[1]) %>"\nputs(1, esp:exec(tpl))',
    ("std/esp.e", "exec_file"): 'include std/esp.e as esp\nsequence html = esp:exec_file("demo/views/kredit_jsp.esp", {{"summe", "100000"}, {"zins", "4,0"}, {"monate", "120"}})',
    ("std/esp.e", "transpile"): 'include std/esp.e as esp\nsequence eu_src = esp:transpile("<p>Summe: <%= 20 + 22 %></p>")\nputs(1, eu_src)',
    ("std/esp.e", "register_func"): 'include std/esp.e as esp\nfunction doppelt(sequence args) return args[1] * 2 end function\nesp:register_func("doppelt", routine_id("doppelt"))\nputs(1, esp:render("<%= doppelt(21) %>")) -- "42"',
    ("std/esp.e", "serve_dir"): 'include std/http.e as http\ninclude std/esp.e as esp\ninteger srv = http:server_create("127.0.0.1", 8095)\nesp:serve_dir(srv, "/", "demo/views")\nhttp:serve_forever(srv)',
    ("std/esp.e", "http_response"): 'include std/esp.e as esp\nfunction on_kredit(sequence req)\n    return esp:http_response("demo/views/index.esp", esp:parse_query(req[4]))\nend function',
    ("std/esp.e", "parse_query"): 'include std/esp.e as esp\nsequence q = esp:parse_query("summe=75000&name=Max+Mustermann")\nsequence name = esp:ctx_get(q, "name", "") -- "Max Mustermann"',
    ("std/esp.e", "format_num_de"): 'include std/esp.e as esp\nsequence s = esp:format_num_de(12667.70, 2) -- "12.667,70"',
    ("std/esp.e", "parse_num_de"): 'include std/esp.e as esp\natom v = esp:parse_num_de("12.667,70", 0.0) -- 12667.7',
    ("std/esp.e", "escape_html"): 'include std/esp.e as esp\nsequence safe = esp:escape_html("<script>alert(1)</script>")',
    ("std/esp.e", "redirect"): 'include std/esp.e as esp\nesp:set_cookie("sid", "abc123", 3600)\nesp:redirect("/dashboard", 302)',
    ("std/esp.e", "set_cookie"): 'include std/esp.e as esp\nesp:set_cookie("theme", "dark", 86400, "/", 1, 1, "Lax")',
    ("std/esp.e", "set_content_type"): 'include std/esp.e as esp\nesp:set_status(201)\nesp:set_content_type("application/json; charset=utf-8")',
    # std/mail.e, std/log.e, std/env.e, std/migrate.e
    ("std/mail.e", "send"): 'include std/mail.e as mail\nsequence cfg = mail:config("smtp.example.de", 587, "info@example.de", "geheim", "starttls")\nsequence res = mail:send(cfg, "kunde@example.de", "Ihre Rechnung", "Anbei PDF.", {{"attachments", {"rechnung.pdf"}}})',
    ("std/env.e", "load"): 'include std/env.e as env\nenv:load(".env")\ninteger port = env:get_int("APP_PORT", 8080)',
    ("std/log.e", "info"): 'include std/log.e as log\nlog:set_format("json")\nlog:set_file("logs/app.log", 10485760, 5)\nlog:info("Server gestartet", {{"port", 8080}})',
    ("std/migrate.e", "up"): 'include std/sqlite.e as db\ninclude std/migrate.e as mig\ninteger conn = db:open("app.db")\nsequence res = mig:up("sqlite", conn, "migrations")',
    # finanz/*.e
    ("finanz/kredit.e", "calc_kredit"): 'include finanz/finanz.e\nsequence kr = calc_kredit(50000.0, 60, 4.5, 1)\nprintf(1, "Rate: %s | Zinsen: %s\\n", {format_waehrung(kr[1]), format_waehrung(kr[3])})',
    ("finanz/kredit.e", "calc_hypothek"): 'include finanz/finanz.e\nsequence hyp = calc_hypothek(300000.0, 3.8, 2.0, 10)\nprintf(1, "Monatsrate: %.2f € | Restschuld nach 10 J.: %.2f €\\n", {hyp[1], hyp[2]})',
    ("finanz/steuern.e", "calc_einkommensteuer"): 'include finanz/finanz.e\nsequence est = calc_einkommensteuer(65000.0, 1, 9.0, 2026)\nprintf(1, "ESt: %.2f € | Soli: %.2f € | KiSt: %.2f € | Gesamt: %.2f €\\n", est[1..4])',
    ("finanz/steuern.e", "calc_abfindung"): 'include finanz/finanz.e\nsequence abf = calc_abfindung(50000.0, 30000.0, 1, 2026)\nprintf(1, "Steuerersparnis § 34: %.2f €\\n", {abf[4]})',
    ("finanz/zins_anlage.e", "calc_sparen"): 'include finanz/finanz.e\nsequence sp = calc_sparen(10000.0, 250.0, 5.0, 15)\nprintf(1, "Endkapital: %.2f € | Zinsgewinn: %.2f €\\n", {sp[1], sp[3]})',
    ("finanz/rente.e", "calc_rente"): 'include finanz/finanz.e\nsequence r = calc_rente(45.0, 1.0, 1.0, 39.32)\nprintf(1, "Brutto: %.2f € | Netto: %.2f €\\n", {r[1], r[3]})',
    ("finanz/wohnen_energie.e", "calc_waermepumpe"): 'include finanz/finanz.e\nsequence wp = calc_waermepumpe(20000.0, 11.5, 30.0, 3.8, 28000.0, 50.0)\nprintf(1, "Ersparnis/Jahr: %.2f € | Amortisation: %.1f Jahre\\n", {wp[5], wp[6]})',
    # std/jsondb.e
    ("std/jsondb.e", "create_db"): 'include std/jsondb.e as jdb\nsequence r = jdb:create_db("app.jdb")\nsequence db = r[2]\njdb:create_collection(db, "kunden")\njdb:close_db(db)',
    ("std/jsondb.e", "find_by"): 'include std/jsondb.e as jdb\nsequence r = jdb:open_db("app.jdb")\nsequence treffer = jdb:find_by(r[2], "kunden", "stadt", "Hamburg")',
    ("std/jsondb.e", "find_range"): 'include std/jsondb.e as jdb\nsequence r = jdb:open_db("app.jdb")\nsequence top = jdb:find_range(r[2], "kunden", "umsatz", 10000, 50000)',
    ("std/jsondb.e", "find_by_schema"): 'include std/jsondb.e as jdb\nsequence hits = jdb:find_by_schema(db, "kunden", `{"type":"object","properties":{"aktiv":{"const":true}}}`)',
}

def clean_creole(text):
    """Wandelt OpenEuphoria-Creole-Doku in sauberes Markdown um."""
    if not text:
        return ""
    s = text
    # ##code## -> `code`
    s = re.sub(r"##([^#\n]+)##", r"`\1`", s)
    # [[:link|label]] or [[:link]]
    s = re.sub(r"\[\[:?[^\]|]+\|([^\]]+)\]\]", r"`\1`", s)
    s = re.sub(r"\[\[:?([^\]]+)\]\]", r"`\1`", s)
    # //italic// -> *italic* (but avoid http://)
    s = re.sub(r"(?<!:)//([^/\n]+)//", r"*\1*", s)
    # ~-- -> --
    s = s.replace("~--", "--")
    return s.strip()

def parse_params(param_str):
    """Zerlegt eine Parameterliste in [(type, name, default), ...]."""
    params = []
    if not param_str.strip():
        return params
    # Split by comma outside braces/parens/quotes
    parts = []
    buf = []
    depth = 0
    in_q = None
    for ch in param_str:
        if in_q:
            buf.append(ch)
            if ch == in_q:
                in_q = None
        else:
            if ch in ('"', "'"):
                in_q = ch
                buf.append(ch)
            elif ch in "({[":
                depth += 1
                buf.append(ch)
            elif ch in ")}]":
                depth = max(0, depth - 1)
                buf.append(ch)
            elif ch == "," and depth == 0:
                parts.append("".join(buf).strip())
                buf = []
            else:
                buf.append(ch)
    if buf:
        parts.append("".join(buf).strip())

    for p in parts:
        if not p:
            continue
        default = None
        if "=" in p:
            lhs, default = p.split("=", 1)
            lhs = lhs.strip()
            default = default.strip()
        else:
            lhs = p
        toks = lhs.split()
        if len(toks) >= 2:
            ptype = " ".join(toks[:-1])
            pname = toks[-1]
        elif len(toks) == 1:
            ptype = "object"
            pname = toks[0]
        else:
            continue
        params.append((ptype, pname, default))
    return params

def sample_arg(ptype, pname, default, rel_path):
    """Erzeugt einen realistischen, sprechenden Beispiel-Argumentwert anhand Typ & Name."""
    if default is not None and default not in ("", "{}"):
        # Use default if it looks clean and self-contained (not an internal constant)
        if re.match(r'^(-?\d+(\.\d+)?|"[^"]*"|\'[^\']*\')$', default):
            return default
    ln = pname.lower()
    lt = ptype.lower()

    if any(k in ln for k in ("rid", "routine", "handler", "callback")):
        return 'routine_id("mein_handler")'
    if any(k in ln for k in ("url", "endpoint")):
        return '"https://api.example.de/v1/status"'
    if any(k in ln for k in ("host",)):
        return '"127.0.0.1"'
    if any(k in ln for k in ("port",)):
        return "8080"
    if any(k in ln for k in ("email", "mail")):
        return '"info@example.de"'
    if any(k in ln for k in ("dir_path", "cache_dir")):
        return '".esp_cache"'
    if any(k in ln for k in ("bin_path",)):
        return '"./euphorix"'
    if any(k in ln for k in ("path", "file", "fname", "dir")):
        if "json" in rel_path:
            return '"daten.json"'
        if "xml" in rel_path:
            return '"dokument.xml"'
        if "csv" in rel_path:
            return '"tabelle.csv"'
        if "excel" in rel_path:
            return '"bericht.xlsx"'
        if "pdf" in rel_path:
            return '"bericht.pdf"'
        if "sqlite" in rel_path or "db" in ln:
            return '":memory:"'
        if "esp" in rel_path:
            return '"demo/views/index.esp"'
        return '"beispiel.txt"'
    if any(k in ln for k in ("sql", "query")) and ("sqlite" in rel_path or "pgsql" in rel_path):
        return '"SELECT * FROM kunden WHERE aktiv = 1"'
    if any(k in ln for k in ("json", "schema")):
        return '`{"name":"Euphorix","aktiv":true}`'
    if any(k in ln for k in ("xml",)):
        return '"<root><item id=\\"1\\">Euphorix</item></root>"'
    if any(k in ln for k in ("html", "body", "tpl", "template")):
        return '"<h1>Euphorix</h1>"'
    if any(k in ln for k in ("title", "titel", "caption", "label", "header")):
        return '"Euphorix Demo"'
    if any(k in ln for k in ("prompt", "msg", "message", "text", "str", "content", "name", "key", "col", "table", "method")):
        if "method" in ln:
            return '"GET"'
        if "col" in ln or "table" in ln:
            return '"kunden"'
        if "key" in ln:
            return '"status"'
        if "id" in ln:
            return '"item_1"'
        return '"Euphorix"'
    if any(k in ln for k in ("id", "srv", "app", "db", "conn", "sock", "win", "handle", "fd", "fn", "chan", "tid")):
        if "sequence" in lt or "str" in lt:
            return '"elem_1"'
        return "handle"
    if any(k in ln for k in ("tui", "screen")):
        return "tui"
    if any(k in ln for k in ("ctx", "env", "map", "dict", "opts", "options", "headers", "params", "args", "rows", "data", "items", "list", "cards")):
        return "{}"
    if any(k in ln for k in ("zins", "rate", "satz", "prozent")):
        return "4.5"
    if any(k in ln for k in ("anzahlung", "restwert", "kaufpreis")):
        return "10000.0"
    if any(k in ln for k in ("summe", "betrag", "darlehen", "preis", "gehalt", "brutto", "lohn", "zve", "kapital")):
        return "50000.0"
    if any(k in ln for k in ("jahr",)):
        return "2026"
    if any(k in ln for k in ("monat",)):
        return "60"
    if any(k in ln for k in ("tag",)):
        return "30"
    if any(k in ln for k in ("nk", "prec", "digits")):
        return "2"
    if ln in ("width", "w", "field_w", "total_w"):
        return "80"
    if ln in ("height", "h"):
        return "25"
    if ln in ("x", "y", "a", "b", "n", "i", "k", "val", "v", "num", "count", "len", "size", "min", "max", "start", "stop", "idx", "index"):
        if "sequence" in lt:
            return "{10, 20, 30}"
        return "10"
    if "integer" in lt:
        return "1"
    if "atom" in lt:
        return "10.5"
    if "sequence" in lt:
        return '""' if any(k in ln for k in ("s", "c", "p", "v")) else "{1, 2, 3}"
    return "wert"

def synthesize_example(rel_path, ns, kind, name, params):
    """Erzeugt ein klares, idiomatisches Euphorix-Beispiel für eine Routine."""
    cur = CURATED_EXAMPLES.get((rel_path, name))
    if cur:
        return cur

    inc_stmt = f"include {rel_path}"
    prefix = ""
    if ns and not rel_path.startswith("finanz/"):
        inc_stmt = f"include {rel_path} as {ns}"
        prefix = f"{ns}:"

    # Pass required params (plus up to 1 optional if zero required and has params)
    req_params = [p for p in params if p[2] is None]
    use_params = req_params if req_params else params[:2]
    arg_strs = [sample_arg(pt, pn, pd, rel_path) for pt, pn, pd in use_params]
    call = f"{prefix}{name}({', '.join(arg_strs)})"

    if kind == "procedure":
        return f"{inc_stmt}\n{call}"
    else:
        return f"{inc_stmt}\nobject res = {call}"

def parse_module(rel_path):
    """Parst ein .e-Modul und extrahiert Namespace, Modulbeschreibung & alle exportierten Routinen."""
    full_path = os.path.join(EU_INCLUDE, rel_path)
    lines = open(full_path, encoding="utf-8", errors="replace").read().splitlines()

    ns = ""
    mod_title = ""
    mod_desc_lines = []

    # 1. Namespace und Kopfkommentar ermitteln
    in_header = True
    for line in lines[:80]:
        st = line.strip()
        m_ns = re.match(r"^namespace\s+([a-zA-Z0-9_]+)", st)
        if m_ns and not ns:
            ns = m_ns.group(1)
        if in_header:
            if st.startswith("--"):
                body = st.lstrip("-* ").strip()
                if body.startswith("== ") and not mod_title:
                    mod_title = body[3:].strip()
                elif body and not body.startswith("<<") and not body.startswith("===") and not body.startswith("===="):
                    mod_desc_lines.append(body)
            elif st != "":
                in_header = False

    mod_desc = clean_creole(" ".join(mod_desc_lines[:3]))
    if len(mod_desc) > 260:
        mod_desc = mod_desc[:257].rsplit(" ", 1)[0] + "…"

    # 2. Alle public/global/export Routinen inkl. Docblock & <eucode> extrahieren
    routines = []
    n = len(lines)
    i = 0
    while i < n:
        line = lines[i]
        m = re.match(r"^(public|global|export)\s+(function|procedure)\s+([a-zA-Z0-9_]+)\s*\(", line)
        if m:
            vis, kind, name = m.group(1), m.group(2), m.group(3)
            # Sammle vollständige Signatur (auch mehrzeilig)
            sig_lines = [line.strip()]
            j = i
            while ")" not in sig_lines[-1] and j + 1 < n:
                j += 1
                sig_lines.append(lines[j].strip())
            full_sig = " ".join(sig_lines)
            # Strip inline comments in sig
            full_sig = re.sub(r"--.*$", "", full_sig).strip()
            pm = re.search(r"\((.*)\)", full_sig)
            param_str = pm.group(1).strip() if pm else ""
            clean_sig = f"{kind} {name}({param_str})"

            # Rückwärts Docblock-Kommentare einsammeln
            doc_lines = []
            k = i - 1
            blank_seen = 0
            while k >= 0:
                s = lines[k].strip()
                if s == "":
                    blank_seen += 1
                    if blank_seen > 1 and doc_lines:
                        break
                    k -= 1
                    continue
                if s.startswith("--"):
                    # Stop at section dividers like -- === ... ===
                    if re.match(r"^--\s*={5,}", s):
                        break
                    doc_lines.append(s[2:])
                    k -= 1
                else:
                    break
            doc_lines.reverse()

            # Beschreibung & <eucode>-Beispiel aus Docblock trennen
            desc_parts = []
            returns_parts = []
            eucode_blocks = []
            in_code = False
            cur_code = []
            section = "desc"
            for dl in doc_lines:
                dst = dl.strip()
                if dst.startswith("**"):
                    dst = dst[2:].strip()
                    if not dst:
                        continue
                if "<eucode>" in dst.lower():
                    in_code = True
                    cur_code = []
                    continue
                if "</eucode>" in dst.lower():
                    in_code = False
                    if cur_code:
                        eucode_blocks.append("\n".join(cur_code).strip())
                    continue
                if in_code:
                    # strip single leading space if present
                    cur_code.append(dl[1:] if dl.startswith(" ") else dl)
                    continue

                low_d = dst.lower()
                if low_d.startswith("parameters:") or low_d.startswith("parameter:"):
                    section = "params"
                    continue
                elif low_d.startswith("returns:") or low_d.startswith("rückgabe:"):
                    section = "returns"
                    rest = dst.split(":", 1)[1].strip()
                    if rest:
                        returns_parts.append(rest)
                    continue
                elif low_d.startswith("comments:") or low_d.startswith("example") or low_d.startswith("see also:") or low_d.startswith("errors:") or low_d.startswith("platform:") or low_d.startswith("notes:"):
                    section = "other"
                    continue

                if section == "desc" and dst and not dst.startswith("===="):
                    desc_parts.append(dst)
                elif section == "returns" and dst:
                    returns_parts.append(dst)

            desc = clean_creole(" ".join(desc_parts))
            ret = clean_creole(" ".join(returns_parts))
            if desc and ret and ret.lower() not in desc.lower():
                desc = f"{desc} **Rückgabe:** {ret}"
            elif not desc and ret:
                desc = f"**Rückgabe:** {ret}"
            if not desc:
                if kind == "function":
                    desc = f"Öffentliche Funktion `{name}` aus `{rel_path}`."
                else:
                    desc = f"Öffentliche Prozedur `{name}` aus `{rel_path}`."
            # Capitalize first letter cleanly
            if desc and desc[0].islower():
                desc = desc[0].upper() + desc[1:]

            params = parse_params(param_str)
            if eucode_blocks:
                example = eucode_blocks[0]
                # Ensure include line is shown if example doesn't already have include
                if "include " not in example:
                    if ns and not rel_path.startswith("finanz/"):
                        example = f"include {rel_path} as {ns}\n" + example
                    else:
                        example = f"include {rel_path}\n" + example
            else:
                example = synthesize_example(rel_path, ns, kind, name, params)

            routines.append({
                "kind": kind,
                "name": name,
                "sig": clean_sig,
                "desc": desc,
                "example": example,
                "line": i + 1,
            })
            i = j + 1
        else:
            i += 1

    return {
        "rel_path": rel_path,
        "ns": ns,
        "title": mod_title or rel_path,
        "desc": mod_desc,
        "routines": routines,
    }

def slugify(text):
    s = text.lower()
    s = re.sub(r"[^a-z0-9äöüß_\s-]", "", s)
    s = re.sub(r" ", "-", s.strip())
    return s

def main():
    # Alle .e-Dateien in eu_include einsammeln und sicherstellen, dass keine übersehen wird
    all_files = sorted(
        os.path.relpath(p, EU_INCLUDE).replace("\\", "/")
        for p in glob.glob(os.path.join(EU_INCLUDE, "**", "*.e"), recursive=True)
    )
    assigned = set()
    for flist in CATEGORIES.values():
        assigned.update(flist)
    unassigned = [f for f in all_files if f not in assigned]
    if unassigned:
        CATEGORIES["2.13 Weitere Include-Module"] = unassigned

    parsed_mods = {}
    total_mod_routines = 0
    for f in all_files:
        info = parse_module(f)
        parsed_mods[f] = info
        total_mod_routines += len(info["routines"])

    total_builtins = sum(len(items) for _, items in BUILTIN_SECTIONS)
    total_all = total_builtins + total_mod_routines

    out = []
    out.append("# Euphorix 1.2 – Vollständige Funktions- & Prozedur-Referenz\n")
    out.append("> 📘 **Handbuch (DE):** [HANDBUCH.md](HANDBUCH.md) | 🇬🇧 **Manual (EN):** [MANUAL.md](MANUAL.md) | 📄 **Übersicht:** [README.md](README.md)\n")
    out.append(f"Dieses Nachschlagewerk dokumentiert **ausnahmslos jede nutzbare Prozedur und Funktion** von Euphorix – insgesamt **{total_builtins} fest eingebaute Standard-Routinen (Built-ins)** sowie **{total_mod_routines} öffentliche Routinen aus allen {len(all_files)} Include-Modulen** unter `eu_include/` (**{total_all} Einträge gesamt**), jeweils mit exakter Signatur, klarer Erklärung und einem wirksamen Praxisbeispiel.\n")
    out.append("> [!TIP]\n> **Automatisch synchronisierbar:** Diese Referenz lässt sich nach Erweiterungen der Standardbibliothek jederzeit mit `python3 tools/generate_referenz.py` vollständig neu erzeugen.\n")
    out.append("---\n")

    # Inhaltsverzeichnis
    out.append("## Inhaltsverzeichnis\n")
    out.append("### Teil 1: Fest eingebaute Standardfunktionen & Prozeduren (Built-ins)\n")
    for sec_title, items in BUILTIN_SECTIONS:
        out.append(f"- [{sec_title} ({len(items)} Routinen)](#{slugify(sec_title)})")
    out.append("\n### Teil 2: Alle Include-Module (`eu_include/`)\n")
    for cat_title, flist in CATEGORIES.items():
        cat_count = sum(len(parsed_mods[f]["routines"]) for f in flist if f in parsed_mods)
        out.append(f"- [{cat_title} ({len(flist)} Module, {cat_count} Routinen)](#{slugify(cat_title)})")
        mod_links = []
        for f in flist:
            if f in parsed_mods:
                cnt = len(parsed_mods[f]["routines"])
                mod_links.append(f"[`{f}`](#{slugify(f)}) ({cnt})")
        out.append("  - " + " · ".join(mod_links))
    out.append("\n---\n")

    # Teil 1: Built-ins
    out.append("## Teil 1: Fest eingebaute Standardfunktionen & Prozeduren (Built-ins)\n")
    out.append("Diese Routinen stehen in jedem Euphorix-Programm **ohne `include`** unmittelbar zur Verfügung.\n")
    for sec_title, items in BUILTIN_SECTIONS:
        out.append(f"### {sec_title}\n")
        for sig, desc, ex in items:
            out.append(f"#### `{sig}`\n")
            out.append(f"{desc}\n")
            out.append("```euphoria")
            out.append(ex)
            out.append("```\n")

    out.append("---\n")

    # Teil 2: Include-Module
    out.append("## Teil 2: Alle Include-Module (`eu_include/`)\n")
    for cat_title, flist in CATEGORIES.items():
        out.append(f"### {cat_title}\n")
        for f in flist:
            if f not in parsed_mods:
                continue
            info = parsed_mods[f]
            ns_badge = f" · Namespace: `{info['ns']}`" if info["ns"] else ""
            out.append(f"#### `{f}`\n")
            out.append(f"**{info['title']}**{ns_badge} · **Routinen:** {len(info['routines'])} · Quelle: [{f}](eu_include/{f})\n")
            if info["desc"]:
                out.append(f"{info['desc']}\n")

            if not info["routines"]:
                out.append("*Dieses Modul exportiert Konstanten/Typen oder bündelt Submodule per `include` (keine eigenen Prozeduren/Funktionen).*")
                if f == "finanz/finanz.e":
                    out.append("\n```euphoria\ninclude finanz/finanz.e\n-- Bindet alle 6 Finanzmodule (kredit, zins_anlage, steuern, gehalt, rente, wohnen_energie) gleichzeitig ein!\nsequence kr = calc_kredit(50000.0, 60, 4.5, 1)\n```\n")
                elif f == "std/hash.e":
                    out.append("\n```euphoria\ninclude std/hash.e as h\natom crc = hash(\"Euphorix\", h:ADLER32)\n```\n")
                else:
                    out.append(f"\n```euphoria\ninclude {f}\n```\n")
                continue

            for r in info["routines"]:
                out.append(f"##### `{r['sig']}`")
                out.append(f"{r['desc']}\n")
                out.append("```euphoria")
                out.append(r["example"])
                out.append("```\n")

    with open(OUTPUT_MD, "w", encoding="utf-8") as fh:
        fh.write("\n".join(out))

    print(f"[OK] {OUTPUT_MD} erzeugt:")
    print(f"     - Built-ins:          {total_builtins}")
    print(f"     - Include-Module:     {len(all_files)}")
    print(f"     - Export-Routinen:    {total_mod_routines}")
    print(f"     - Gesamt dokumentiert:{total_all}")

if __name__ == "__main__":
    main()
