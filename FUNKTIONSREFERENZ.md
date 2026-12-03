# Euphorix 1.0 – Vollständige Funktions- & Prozedur-Referenz

> 📘 **Handbuch (DE):** [HANDBUCH.md](HANDBUCH.md) | 🇬🇧 **Manual (EN):** [MANUAL.md](MANUAL.md) | 📄 **Übersicht:** [README.md](README.md)

Dieses Nachschlagewerk dokumentiert **ausnahmslos jede nutzbare Prozedur und Funktion** von Euphorix – insgesamt **83 fest eingebaute Standard-Routinen (Built-ins)** sowie **1063 öffentliche Routinen aus allen 94 Include-Modulen** unter `eu_include/` (**1146 Einträge gesamt**), jeweils mit exakter Signatur, klarer Erklärung und einem wirksamen Praxisbeispiel.

> [!TIP]
> **Automatisch synchronisierbar:** Diese Referenz lässt sich nach Erweiterungen der Standardbibliothek jederzeit mit `python3 tools/generate_referenz.py` vollständig neu erzeugen.

---

## Inhaltsverzeichnis

### Teil 1: Fest eingebaute Standardfunktionen & Prozeduren (Built-ins)

- [1.1 Typprüfungen & Vergleiche (6 Routinen)](#11-typprüfungen--vergleiche)
- [1.2 Sequenz- & Stringoperationen (14 Routinen)](#12-sequenz---stringoperationen)
- [1.3 Konsole, Formatierung & Datei-I/O (14 Routinen)](#13-konsole-formatierung--datei-io)
- [1.4 Mathematik, Bit-Operationen, Zufall & Hashing (15 Routinen)](#14-mathematik-bit-operationen-zufall--hashing)
- [1.5 Zeit, System, Kommandozeile & Prozesssteuerung (11 Routinen)](#15-zeit-system-kommandozeile--prozesssteuerung)
- [1.6 Dynamische Aufrufe, C-FFI, Speicher & Kooperatives Multitasking (23 Routinen)](#16-dynamische-aufrufe-c-ffi-speicher--kooperatives-multitasking)

### Teil 2: Alle Include-Module (`eu_include/`)

- [2.1 Template-Engine, Web-UI, TUI & Desktop-GUI (6 Module, 232 Routinen)](#21-template-engine-web-ui-tui--desktop-gui)
  - [`std/esp.e`](#stdespe) (22) · [`std/vsui.e`](#stdvsuie) (65) · [`std/vstui.e`](#stdvstuie) (29) · [`std/curses_web.e`](#stdcurses_webe) (15) · [`std/ui5.e`](#stdui5e) (65) · [`std/gui.e`](#stdguie) (36)
- [2.2 Künstliche Intelligenz: MCP, RAG & LLM (3 Module, 39 Routinen)](#22-künstliche-intelligenz-mcp-rag--llm)
  - [`std/mcp.e`](#stdmcpe) (24) · [`std/rag.e`](#stdrage) (11) · [`std/llm.e`](#stdllme) (4)
- [2.3 Finanz- & Steuer-Suite (finanz/*.e) (7 Module, 32 Routinen)](#23-finanz---steuer-suite-finanze)
  - [`finanz/finanz.e`](#finanzfinanze) (0) · [`finanz/kredit.e`](#finanzkredite) (6) · [`finanz/zins_anlage.e`](#finanzzins_anlagee) (5) · [`finanz/steuern.e`](#finanzsteuerne) (7) · [`finanz/gehalt.e`](#finanzgehalte) (6) · [`finanz/rente.e`](#finanzrentee) (4) · [`finanz/wohnen_energie.e`](#finanzwohnen_energiee) (4)
- [2.4 Datenbanken & Dokumentenformate (12 Module, 144 Routinen)](#24-datenbanken--dokumentenformate)
  - [`std/sqlite.e`](#stdsqlitee) (15) · [`std/pgsql.e`](#stdpgsqle) (19) · [`std/eds.e`](#stdedse) (30) · [`std/jsondb.e`](#stdjsondbe) (19) · [`std/json.e`](#stdjsone) (22) · [`std/json_schema.e`](#stdjson_schemae) (3) · [`std/xml.e`](#stdxmle) (20) · [`std/csv.e`](#stdcsve) (5) · [`std/excel.e`](#stdexcele) (3) · [`std/pdf_report.e`](#stdpdf_reporte) (2) · [`std/serialize.e`](#stdserializee) (4) · [`std/base64.e`](#stdbase64e) (2)
- [2.5 Web, Netzwerk, Sicherheit & Realtime (8 Module, 61 Routinen)](#25-web-netzwerk-sicherheit--realtime)
  - [`std/http.e`](#stdhttpe) (20) · [`std/socket.e`](#stdsockete) (18) · [`std/auth.e`](#stdauthe) (5) · [`std/session.e`](#stdsessione) (7) · [`std/sse.e`](#stdssee) (2) · [`std/net/common.e`](#stdnetcommone) (3) · [`std/net/dns.e`](#stdnetdnse) (2) · [`std/net/url.e`](#stdneturle) (4)
- [2.6 Nebenläufigkeit, Threads, Channels & Scheduling (5 Module, 33 Routinen)](#26-nebenläufigkeit-threads-channels--scheduling)
  - [`std/thread.e`](#stdthreade) (9) · [`std/channel.e`](#stdchannele) (9) · [`std/task.e`](#stdtaske) (2) · [`std/cron.e`](#stdcrone) (6) · [`std/pipeio.e`](#stdpipeioe) (7)
- [2.7 Datenstrukturen, Suche, Sortierung & Typen (9 Module, 111 Routinen)](#27-datenstrukturen-suche-sortierung--typen)
  - [`std/sequence.e`](#stdsequencee) (39) · [`std/map.e`](#stdmape) (26) · [`std/stack.e`](#stdstacke) (14) · [`std/search.e`](#stdsearche) (18) · [`std/sort.e`](#stdsorte) (5) · [`std/types.e`](#stdtypese) (4) · [`std/utils.e`](#stdutilse) (3) · [`std/flags.e`](#stdflagse) (2) · [`std/hash.e`](#stdhashe) (0)
- [2.8 Textverarbeitung, UTF-8, Regex & Lokalisierung (10 Module, 85 Routinen)](#28-textverarbeitung-utf-8-regex--lokalisierung)
  - [`std/text.e`](#stdtexte) (15) · [`std/utf8.e`](#stdutf8e) (16) · [`std/regex.e`](#stdregexe) (17) · [`std/wildcard.e`](#stdwildcarde) (1) · [`std/convert.e`](#stdconverte) (15) · [`std/get.e`](#stdgete) (3) · [`std/pretty.e`](#stdprettye) (2) · [`std/locale.e`](#stdlocalee) (13) · [`std/localeconv.e`](#stdlocaleconve) (3) · [`std/lcid.e`](#stdlcide) (0)
- [2.9 I/O, Dateisystem, Konsole, Grafik & Datum/Zeit (9 Module, 114 Routinen)](#29-io-dateisystem-konsole-grafik--datumzeit)
  - [`std/io.e`](#stdioe) (19) · [`std/filesys.e`](#stdfilesyse) (37) · [`std/console.e`](#stdconsolee) (20) · [`std/os.e`](#stdose) (7) · [`std/cmdline.e`](#stdcmdlinee) (4) · [`std/datetime.e`](#stddatetimee) (17) · [`std/graphics.e`](#stdgraphicse) (7) · [`std/graphcst.e`](#stdgraphcste) (1) · [`std/image.e`](#stdimagee) (2)
- [2.10 Mathematik, Statistik, Primzahlen & Zufall (7 Module, 76 Routinen)](#210-mathematik-statistik-primzahlen--zufall)
  - [`std/math.e`](#stdmathe) (38) · [`std/mathcons.e`](#stdmathconse) (0) · [`std/stats.e`](#stdstatse) (20) · [`std/rand.e`](#stdrande) (8) · [`std/primes.e`](#stdprimese) (3) · [`std/scinot.e`](#stdscinote) (4) · [`std/fenv.e`](#stdfenve) (3)
- [2.11 Java-Interoperabilität, C-FFI & Speicher (7 Module, 56 Routinen)](#211-java-interoperabilität-c-ffi--speicher)
  - [`std/java.e`](#stdjavae) (9) · [`std/dll.e`](#stddlle) (5) · [`std/machine.e`](#stdmachinee) (16) · [`std/memory.e`](#stdmemorye) (8) · [`std/memconst.e`](#stdmemconste) (3) · [`std/safe.e`](#stdsafee) (12) · [`std/eumem.e`](#stdeumeme) (3)
- [2.12 Fehlerbehandlung, Testing, Windows & Euphoria-Interna (11 Module, 80 Routinen)](#212-fehlerbehandlung-testing-windows--euphoria-interna)
  - [`std/error.e`](#stderrore) (5) · [`std/unittest.e`](#stdunitteste) (12) · [`std/win32/msgbox.e`](#stdwin32msgboxe) (1) · [`std/win32/sounds.e`](#stdwin32soundse) (1) · [`euphoria/debug/debug.e`](#euphoriadebugdebuge) (23) · [`euphoria/info.e`](#euphoriainfoe) (17) · [`euphoria/keywords.e`](#euphoriakeywordse) (0) · [`euphoria/stddebug.e`](#euphoriastddebuge) (0) · [`euphoria/symstruct.e`](#euphoriasymstructe) (0) · [`euphoria/syncolor.e`](#euphoriasyncolore) (6) · [`euphoria/tokenize.e`](#euphoriatokenizee) (15)

---

## Teil 1: Fest eingebaute Standardfunktionen & Prozeduren (Built-ins)

Diese Routinen stehen in jedem Euphorix-Programm **ohne `include`** unmittelbar zur Verfügung.

### 1.1 Typprüfungen & Vergleiche

#### `function integer(object x)`

Prüft, ob `x` eine Ganzzahl (Integer) ist. Gibt `1` zurück, sonst `0`.

```euphoria
integer ok = integer(42)       -- 1
integer no = integer(3.14)     -- 0
integer no2 = integer("42")    -- 0
```

#### `function atom(object x)`

Prüft, ob `x` ein numerischer Einzelwert (Ganzzahl oder Gleitkommazahl) ist. Gibt `1` oder `0` zurück.

```euphoria
atom a = atom(3.14159)         -- 1
atom b = atom(7)               -- 1
atom c = atom({1, 2, 3})       -- 0
```

#### `function sequence(object x)`

Prüft, ob `x` eine Sequenz (Liste oder Zeichenkette) ist. Gibt `1` oder `0` zurück.

```euphoria
integer s1 = sequence("Hallo") -- 1
integer s2 = sequence({1, 2})  -- 1
integer s3 = sequence(99)      -- 0
```

#### `function object(object x)`

Prüft, ob die Variable `x` initialisiert ist (immer `1` für jeden zugewiesenen Wert).

```euphoria
object wert = "Euphorix"
if object(wert) then
    puts(1, "Variable ist belegt\n")
end if
```

#### `function equal(object a, object b)`

Vergleicht zwei beliebige Euphorix-Objekte (Zahlen, Strings, tief verschachtelte Sequenzen) exakt auf Gleichheit (`1` oder `0`).

```euphoria
if equal("Euphorix", "Euphorix") then
    puts(1, "Identisch!\n")
end if
integer eq = equal({1, {2, 3}}, {1, {2, 3}}) -- 1
```

#### `function compare(object a, object b)`

Vergleicht zwei beliebige Objekte lexikographisch: `-1` wenn `a < b`, `0` wenn gleich, `+1` wenn `a > b`.

```euphoria
integer c1 = compare("Apfel", "Birne") -- -1
integer c2 = compare(10, 10)           --  0
integer c3 = compare({2, 1}, {1, 9})   --  1
```

### 1.2 Sequenz- & Stringoperationen

#### `function length(object s)`

Gibt die Anzahl der Elemente einer Sequenz (bzw. Zeichen/Bytes eines Strings) zurück.

```euphoria
integer n1 = length("Euphorix")    -- 8
integer n2 = length({10, 20, 30})  -- 3
```

#### `function append(sequence s, object x)`

Hängt `x` als **einzelnes neues Element** an das Ende der Sequenz `s` an.

```euphoria
sequence liste = {1, 2}
liste = append(liste, 3)         -- {1, 2, 3}
liste = append(liste, {4, 5})    -- {1, 2, 3, {4, 5}}
```

#### `function prepend(sequence s, object x)`

Fügt `x` als einzelnes neues Element an den **Anfang** der Sequenz `s` ein.

```euphoria
sequence namen = {"Berta", "Cäsar"}
namen = prepend(namen, "Anton")  -- {"Anton", "Berta", "Cäsar"}
```

#### `function repeat(object item, atom count)`

Erzeugt eine neue Sequenz der Länge `count`, in der jedes Element gleich `item` ist.

```euphoria
sequence linie = repeat('-', 40)        -- "----------------------------------------"
sequence nullen = repeat(0, 5)          -- {0, 0, 0, 0, 0}
```

#### `function insert(sequence target, object what, integer index)`

Fügt `what` als einzelnes Element an der 1-basierten Position `index` ein.

```euphoria
sequence s = {10, 30, 40}
s = insert(s, 20, 2)             -- {10, 20, 30, 40}
```

#### `function splice(sequence target, object what, integer index)`

Spleißt alle Elemente der Sequenz `what` flach an Position `index` in `target` ein.

```euphoria
sequence s = "Hallo Welt"
s = splice(s, "schöne ", 7)      -- "Hallo schöne Welt"
```

#### `function head(sequence source, atom size = 1)`

Gibt die ersten `size` Elemente der Sequenz `source` zurück.

```euphoria
sequence top3 = head({10, 20, 30, 40, 50}, 3) -- {10, 20, 30}
```

#### `function tail(sequence source, atom size = length(source)-1)`

Gibt die letzten `size` Elemente (oder ohne `size` alle Elemente ab Index 2) zurück.

```euphoria
sequence rest = tail({10, 20, 30, 40})        -- {20, 30, 40}
sequence last2 = tail({10, 20, 30, 40}, 2)    -- {30, 40}
```

#### `function remove(sequence target, atom start, atom stop = start)`

Entfernt das Element bei `start` (oder den gesamten Bereich `start..stop`) aus `target`.

```euphoria
sequence s = "Hallo schöne Welt"
s = remove(s, 7, 13)             -- "Hallo Welt"
```

#### `function replace(sequence target, object replacement, integer start, integer stop = start)`

Ersetzt den Bereich `start..stop` in `target` durch `replacement`.

```euphoria
sequence s = "Hallo Welt"
s = replace(s, "Euphorix", 7, 10) -- "Hallo Euphorix"
```

#### `function find(object needle, sequence haystack, integer start = 1)`

Sucht das Element `needle` in `haystack` ab Position `start` und liefert den 1-basierten Index oder `0`.

```euphoria
integer pos = find("Berlin", {"Hamburg", "Berlin", "München"}) -- 2
```

#### `function find_from(object needle, sequence haystack, integer start)`

Sucht `needle` in `haystack` explizit ab Index `start` (hilfreich für Mehrfachtreffer).

```euphoria
integer p1 = find('a', "Banane")          -- 2
integer p2 = find_from('a', "Banane", 3)  -- 4
```

#### `function match(sequence needle, sequence haystack, integer start = 1)`

Sucht die Teilsequenz / den Teilstring `needle` in `haystack` ab `start` (1-basierter Startindex oder `0`).

```euphoria
integer pos = match("Server", "Euphorix Server Pages") -- 10
```

#### `function match_from(sequence needle, sequence haystack, integer start)`

Sucht den Teilstring `needle` in `haystack` ab der expliziten Startposition `start`.

```euphoria
integer p2 = match_from("an", "Ananas Banane", 4) -- 9
```

### 1.3 Konsole, Formatierung & Datei-I/O

#### `procedure puts(integer fn, object text)`

Schreibt Text oder ein einzelnes Byte auf den Kanal `fn` (`1` = STDOUT, `2` = STDERR oder offenes Datei-Handle).

```euphoria
puts(1, "Hallo Euphorix!\n")
puts(2, "Warnung: Demo-Modus aktiv\n")
```

#### `procedure print(integer fn, object x)`

Gibt beliebige Euphorix-Objekte (Zahlen, verschachtelte Sequenzen) in ihrer Rohform auf `fn` aus.

```euphoria
print(1, {10, 20, {30, 40}})  -- {10,20,{30,40}}
```

#### `procedure printf(integer fn, sequence fmt, object values)`

Formatiert Werte nach C-/Euphoria-Formatstring (`%d`, `%f`, `%.2f`, `%s`, `%x`) und schreibt sie auf `fn`.

```euphoria
printf(1, "Artikel: %-12s | Preis: %8.2f EUR\n", {"NVMe SSD", 129.90})
```

#### `function sprintf(sequence fmt, object values)`

Formatiert Werte nach Formatstring und gibt das Ergebnis als neuen String zurück (ohne Ausgabe).

```euphoria
sequence zeile = sprintf("Rechnung #%04d: %.2f €", {42, 199.50})
-- "Rechnung #0042: 199.50 €"
```

#### `function open(sequence path, sequence mode, integer cleanup = 0)`

Öffnet eine Datei im Modus `"r"`, `"w"`, `"a"`, `"rb"`, `"wb"` oder `"u"`. Gibt ein Datei-Handle (`>= 3`) oder `-1` bei Fehler zurück.

```euphoria
integer fn = open("protokoll.txt", "w")
if fn != -1 then
    puts(fn, "Eintrag 1\n")
    close(fn)
end if
```

#### `procedure close(atom fn)`

Schließt ein zuvor mit `open()` geöffnetes Datei-Handle und schreibt gepufferte Daten auf die Platte.

```euphoria
integer fn = open("daten.txt", "r")
if fn != -1 then
    object zeile = gets(fn)
    close(fn)
end if
```

#### `function gets(integer fn)`

Liest die nächste Textzeile (inkl. `\n`) aus Datei `fn` (`0` = STDIN) oder gibt `-1` bei Dateiende (EOF) zurück.

```euphoria
integer fn = open("README.md", "r")
object z = gets(fn)
if sequence(z) then puts(1, z) end if
close(fn)
```

#### `function getc(integer fn)`

Liest ein einzelnes Byte (`0..255`) aus Datei `fn` oder gibt `-1` bei EOF zurück.

```euphoria
integer fn = open("README.md", "rb")
integer ch = getc(fn) -- z. B. 35 ('#')
close(fn)
```

#### `function seek(integer fn, atom pos)`

Positioniert den Lese-/Schreibzeiger der Datei `fn` auf Byte-Offset `pos` (`-1` springt ans Dateiende). Gibt `0` bei Erfolg zurück.

```euphoria
integer fn = open("README.md", "rb")
integer rc = seek(fn, 0) -- Anfang der Datei
close(fn)
```

#### `function where(integer fn)`

Gibt die aktuelle Byte-Position des Dateizeigers in der geöffneten Datei `fn` zurück.

```euphoria
integer fn = open("README.md", "rb")
integer _ = seek(fn, -1)
atom groesse = where(fn)
close(fn)
```

#### `procedure flush(integer fn)`

Leert den Ausgabepuffer des Kanals `fn` sofort auf Betriebssystemebene.

```euphoria
puts(1, "Fortschritt 50%... ")
flush(1)
```

#### `function get_key()`

Liest nicht-blockierend eine gedrückte Taste von der Konsole (gibt `-1` zurück, wenn keine Taste im Puffer liegt).

```euphoria
integer k = get_key()
if k != -1 then printf(1, "Taste: %d\n", {k}) end if
```

#### `procedure clear_screen()`

Löscht den sichtbaren Konsolenbildschirm und setzt den Cursor nach links oben.

```euphoria
clear_screen()
puts(1, "Willkommen im Terminal-Cockpit\n")
```

#### `procedure position(integer row, integer column)`

Setzt den Terminal-Cursor auf die 1-basierte Zeile `row` und Spalte `column`.

```euphoria
position(3, 10)
puts(1, "Status: BEREIT")
```

### 1.4 Mathematik, Bit-Operationen, Zufall & Hashing

#### `function floor(object x)`

Rundet `x` (Zahl oder Sequenz von Zahlen) auf die nächstkleinere Ganzzahl ab.

```euphoria
integer a = floor(3.9)          -- 3
integer b = floor(-3.1)         -- -4
sequence s = floor({1.7, 2.2})  -- {1, 2}
```

#### `function remainder(object a, object b)`

Berechnet den Divisionsrest `a mod b` (Vorzeichen entspricht `a`). Funktioniert elementweise auf Sequenzen.

```euphoria
integer r = remainder(17, 5)    -- 2
integer gerade = (remainder(42, 2) = 0) -- 1
```

#### `function sqrt(object x)`

Berechnet die Quadratwurzel von `x` (Atom oder Sequenz).

```euphoria
atom wurzel = sqrt(81)          -- 9.0
sequence w = sqrt({4, 9, 16})   -- {2, 3, 4}
```

#### `function power(object base, object exp)`

Berechnet `base` hoch `exp` (z. B. Zinseszins `power(1.05, 10)`).

```euphoria
atom endkap = 10000 * power(1.05, 10) -- 16288.95
```

#### `function log(object x)`

Berechnet den natürlichen Logarithmus $\ln(x)$ (Basis $e$).

```euphoria
atom ln_e = log(2.718281828459) -- ca. 1.0
atom log10_100 = log(100) / log(10) -- 2.0
```

#### `function sin(object angle)`

Berechnet den Sinus eines Winkels im Bogenmaß (Radiant).

```euphoria
atom y = sin(3.1415926535 / 2)  -- 1.0
```

#### `function cos(object angle)`

Berechnet den Kosinus eines Winkels im Bogenmaß (Radiant).

```euphoria
atom x = cos(0)                 -- 1.0
```

#### `function tan(object angle)`

Berechnet den Tangens eines Winkels im Bogenmaß (Radiant).

```euphoria
atom t = tan(3.1415926535 / 4)  -- ca. 1.0
```

#### `function arctan(object tangent)`

Berechnet den Arkustangens im Bogenmaß (`-PI/2` bis `+PI/2`).

```euphoria
atom pi = 4 * arctan(1)         -- 3.14159265358979
```

#### `function and_bits(object a, object b)`

Führt ein bitweises logisches UND auf 32-Bit-Werten (oder Sequenzen) aus.

```euphoria
integer masked = and_bits(#FF0A, #00FF) -- #0A (10)
```

#### `function or_bits(object a, object b)`

Führt ein bitweises logisches ODER aus (ideal zum Kombinieren von Flag-Bitmasken).

```euphoria
integer flags = or_bits(#01, #04) -- #05 (5)
```

#### `function xor_bits(object a, object b)`

Führt ein bitweises Exklusiv-ODER (XOR) aus.

```euphoria
integer toggled = xor_bits(#0F, #03) -- #0C (12)
```

#### `function not_bits(object a)`

Invertiert alle Bits eines 32-Bit-Wertes.

```euphoria
atom inv = not_bits(0)
```

#### `function rand(object maximum)`

Liefert eine ganzzahlige Zufallszahl zwischen `1` und `maximum` (inklusive).

```euphoria
integer wuerfel = rand(6)            -- 1..6
sequence lotto = rand(repeat(49, 6)) -- 6 Zufallszahlen 1..49
```

#### `function hash(object source, atom algo)`

Berechnet einen Hashwert für ein beliebiges Euphorix-Objekt (`std/hash.e`: `ADLER32`, `HSIEH32`, `MD5`, `SHA256`).

```euphoria
include std/hash.e as h
object digest = hash("Euphorix", h:ADLER32)
```

### 1.5 Zeit, System, Kommandozeile & Prozesssteuerung

#### `function time()`

Gibt die seit Programmstart vergangene Zeit in Sekunden (mit hoher Nachkomma-Auflösung) zurück.

```euphoria
atom t0 = time()
-- Arbeit ausführen ...
printf(1, "Dauer: %.4f s\n", {time() - t0})
```

#### `function date()`

Gibt das aktuelle Systemdatum als 8-elementige Sequenz `{Jahr-1900, Monat, Tag, Std, Min, Sek, Wochentag, TagImJahr}` zurück.

```euphoria
sequence d = date()
printf(1, "Heute: %02d.%02d.%04d\n", {d[3], d[2], d[1] + 1900})
```

#### `function command_line()`

Gibt Programmname und alle übergebenen CLI-Argumente als Sequenz von Strings zurück.

```euphoria
sequence args = command_line()
for i = 1 to length(args) do
    printf(1, "Arg %d: %s\n", {i, args[i]})
end for
```

#### `function option_switches()`

Gibt die beim Start der VM übergebenen Interpreter-Schalter (z. B. `-w`, `-i`) als Sequenz zurück.

```euphoria
sequence sw = option_switches()
printf(1, "Anzahl Schalter: %d\n", {length(sw)})
```

#### `function include_paths(integer convert)`

Liefert alle aktiven Suchpfade für `include`-Dateien.

```euphoria
sequence pfade = include_paths(0)
printf(1, "Erster Include-Pfad: %s\n", {pfade[1]})
```

#### `function getenv(sequence var_name)`

Liest eine Umgebungsvariable des Betriebssystems (gibt String zurück oder `-1`, wenn nicht gesetzt).

```euphoria
object home = getenv("HOME")
if sequence(home) then puts(1, "HOME=" & home & "\n") end if
```

#### `function platform()`

Gibt die aktuelle Plattform-Konstante zurück (`2` = WIN32, `3` = LINUX, `7` = OSX).

```euphoria
if platform() = 3 then
    puts(1, "Läuft unter Linux\n")
end if
```

#### `procedure system(sequence command, integer mode = 0)`

Führt einen Betriebssystem-Befehl über die Shell aus (ohne Rückgabewert).

```euphoria
system("uname -s", 2)
```

#### `function system_exec(sequence command, integer mode = 0)`

Führt einen Betriebssystem-Befehl aus und gibt dessen Exit-Code zurück (`0` = Erfolg).

```euphoria
integer rc = system_exec("ls -la >/dev/null", 2)
printf(1, "Exit-Code: %d\n", {rc})
```

#### `procedure abort(atom error_code)`

Beendet das Programm sofort mit dem angegebenen Exit-Code (`0` = Erfolg, ungleich `0` = Fehler).

```euphoria
if not equal("ok", "ok") then
    puts(2, "Abbruch wegen Fehler\n")
    abort(1)
end if
```

#### `procedure warning(sequence message)`

Gibt eine Laufzeit-Warnmeldung auf STDERR aus, ohne das Programm abzubrechen.

```euphoria
warning("Veralteter Parameter verwendet – bitte auf v2 umstellen.")
```

### 1.6 Dynamische Aufrufe, C-FFI, Speicher & Kooperatives Multitasking

#### `function routine_id(sequence routine_name)`

Ermittelt die numerische ID einer Prozedur oder Funktion anhand ihres Namens (für Callbacks, Events, `esp:register_func`). Gibt `-1` zurück, wenn nicht gefunden.

```euphoria
function doppelt(atom x) return x * 2 end function
integer rid = routine_id("doppelt")
printf(1, "Ergebnis: %g\n", {call_func(rid, {21})}) -- 42
```

#### `function call_func(integer id, sequence args = {})`

Ruft eine per `routine_id()` ermittelte Funktion dynamisch mit der Argumentliste `args` auf und liefert deren Rückgabewert.

```euphoria
function addiere(atom a, atom b) return a + b end function
integer rid = routine_id("addiere")
atom summe = call_func(rid, {17, 25}) -- 42
```

#### `procedure call_proc(integer id, sequence args = {})`

Ruft eine per `routine_id()` ermittelte Prozedur dynamisch mit der Argumentliste `args` auf.

```euphoria
procedure sag_hallo(sequence name) printf(1, "Hallo %s!\n", {name}) end procedure
call_proc(routine_id("sag_hallo"), {"Euphorix"})
```

#### `function machine_func(integer machine_id, object args = {})`

Ruft eine interne VM-Maschinenfunktion direkt über ihre numerische Opcode-ID auf (Basis für `std/http.e`, `std/sqlite.e`, `std/java.e` etc.).

```euphoria
-- Beispiel: Internen VM-Aufruf kapseln (typischerweise über std/*.e genutzt)
object res = machine_func(64, {})
```

#### `procedure machine_proc(integer machine_id, object args = {})`

Ruft eine interne VM-Maschinenprozedur über ihre numerische ID auf.

```euphoria
-- Beispiel: Interner VM-Prozeduraufruf (typischerweise über std/*.e gekapselt)
-- machine_proc(M_SLEEP, 1)
```

#### `function c_func(integer rid, sequence args = {})`

Ruft eine per `dll:define_c_func()` gebundene native C-Funktion aus einer `.so`/`.dll` (via Java 25 FFM API) auf.

```euphoria
include std/dll.e as dll
atom libc = dll:open_dll("libc.so.6")
integer c_abs = dll:define_c_func(libc, "abs", {dll:C_INT}, dll:C_INT)
integer r = c_func(c_abs, {-42}) -- 42
```

#### `procedure c_proc(integer rid, sequence args = {})`

Ruft eine per `dll:define_c_proc()` gebundene native C-Prozedur ohne Rückgabewert auf.

```euphoria
-- Nach dll:define_c_proc(...) Aufruf der nativen C-Prozedur:
-- c_proc(my_c_proc_id, {arg1, arg2})
```

#### `function sizeof(atom data_type)`

Gibt die Byte-Größe eines C-Datentyps (`C_CHAR`, `C_INT`, `C_DOUBLE`, `C_POINTER`) für FFI-Strukturen zurück.

```euphoria
include std/dll.e as dll
printf(1, "C_DOUBLE = %d Bytes\n", {sizeof(dll:C_DOUBLE)}) -- 8
```

#### `function peek(object addr_n_length) / peeks / peek2s / peek2u / peek4s / peek4u / peek8s / peek8u / peek_longs / peek_longu / peek_string / peek_pointer`

Liest Bytes, 16-/32-/64-Bit-Ganzzahlen, C-Strings oder Pointer direkt aus einem mit `machine:allocate()` reservierten nativen Speicherblock.

```euphoria
include std/machine.e as m
atom buf = m:allocate(16)
poke(buf, "Euphorix" & 0)
sequence txt = peek_string(buf) -- "Euphorix"
m:free(buf)
```

#### `procedure poke(atom addr, object x) / poke2 / poke4 / poke8 / poke_long / poke_pointer`

Schreibt Bytes, 16-/32-/64-Bit-Werte oder Pointer direkt in einen nativen Speicherblock.

```euphoria
include std/machine.e as m
atom buf = m:allocate(8)
poke4(buf, 123456)
printf(1, "Gelesen: %d\n", {peek4s(buf)})
m:free(buf)
```

#### `procedure mem_copy(atom dest, atom src, integer len)`

Kopiert `len` Bytes direkt von der nativen Speicheradresse `src` nach `dest`.

```euphoria
include std/machine.e as m
atom a = m:allocate(8)
atom b = m:allocate(8)
poke(a, "12345678")
mem_copy(b, a, 8)
m:free(a) m:free(b)
```

#### `procedure mem_set(atom dest, integer byte_val, integer count)`

Füllt `count` Bytes ab Adresse `dest` mit dem Byte-Wert `byte_val`.

```euphoria
include std/machine.e as m
atom buf = m:allocate(16)
mem_set(buf, 0, 16) -- Kompletten Block nullen
m:free(buf)
```

#### `procedure call(atom addr)`

Springt zu einer nativen Maschinenadresse (Legacy-Low-Level-Hook; für moderne C-Bibliotheken `std/dll.e` + `c_func` bevorzugen).

```euphoria
-- Low-Level-Aufruf einer Maschinenadresse (für C-Libs stattdessen c_func/c_proc nutzen)
```

#### `function delete_routine(object x, integer rid)`

Verknüpft ein Objekt `x` mit einer Destruktor-Routine `rid`, die automatisch beim Freigeben oder `delete(x)` aufgerufen wird.

```euphoria
procedure aufraeumen(object res) puts(1, "Ressource freigegeben\n") end procedure
object h = delete_routine({1, 2}, routine_id("aufraeumen"))
delete(h)
```

#### `procedure delete(object x)`

Führt die per `delete_routine()` registrierten Aufräum-Routinen für `x` explizit sofort aus.

```euphoria
procedure cleanup(object o) puts(1, "Freigegeben\n") end procedure
object res = delete_routine("handle", routine_id("cleanup"))
delete(res)
```

#### `function task_create(integer rid, sequence args)`

Erzeugt einen kooperativen Task für die Prozedur `rid` mit Argumentliste `args` und liefert dessen Task-ID zurück.

```euphoria
procedure arbeiter(sequence tag) puts(1, tag & "\n") task_yield() end procedure
atom tid = task_create(routine_id("arbeiter"), {"Job-1"})
task_schedule(tid, 1)
```

#### `procedure task_schedule(atom task_id, object schedule)`

Plant einen kooperativen Task zur Ausführung ein (entweder Anzahl Durchläufe oder Zeitintervall `{min_s, max_s}`).

```euphoria
task_schedule(tid, 1) -- Task sofort im nächsten Scheduling-Zyklus ausführen
```

#### `procedure task_yield()`

Gibt die CPU kooperativ an den nächsten eingeplanten Task frei.

```euphoria
for i = 1 to 5 do
    printf(1, "Schritt %d\n", {i})
    task_yield()
end for
```

#### `function task_self()`

Gibt die Task-ID des aktuell laufenden Tasks zurück (`0` = Haupt-Task).

```euphoria
printf(1, "Aktuelle Task-ID: %g\n", {task_self()})
```

#### `function task_list()`

Liefert eine Sequenz aller derzeit aktiven oder pausierten Task-IDs.

```euphoria
sequence aktive = task_list()
printf(1, "Aktive Tasks: %d\n", {length(aktive)})
```

#### `function task_status(atom task_id)`

Gibt den Status eines Tasks zurück (`1` = aktiv, `0` = pausiert, `-1` = beendet/unbekannt).

```euphoria
integer st = task_status(task_self()) -- 1
```

#### `procedure task_suspend(atom task_id)`

Pausiert einen eingeplanten Task, bis er per `task_schedule()` wieder aktiviert wird.

```euphoria
task_suspend(tid)
```

#### `procedure task_clock_start() / procedure task_clock_stop()`

Startet bzw. pausiert die interne Zeitbasis für zeitgesteuerte kooperative Tasks.

```euphoria
task_clock_stop()
-- zeitkritische Pause ohne Ablauf der Task-Timer
task_clock_start()
```

---

## Teil 2: Alle Include-Module (`eu_include/`)

### 2.1 Template-Engine, Web-UI, TUI & Desktop-GUI

#### `std/esp.e`

**Euphorix Server Pages (std/esp.e) – On-the-Fly JSP/PHP-Style Template Engine** · Namespace: `esp` · **Routinen:** 22 · Quelle: [std/esp.e](eu_include/std/esp.e)

Ermöglicht das direkte Mischen von HTML und Euphorix-Code wie in JSP oder PHP – komplett ohne Vorab-Build, on-the-fly beim Aufruf gerendert! `<%-- Kommentar --%>`              – Kommentar (wird nicht ausgegeben)

##### `function get_last_error()`
Gibt die letzte aufgetretene Fehlerbeschreibung der Template-Engine zurück (leer `""`, falls fehlerfrei).

```euphoria
include std/esp.e as esp
object res = esp:get_last_error()
```

##### `procedure set_cache_dir(sequence dir_path)`
Setzt das Cache-Verzeichnis für on-the-fly transpilierte Voll-Euphorix-Templates (Standard: `.esp_cache`).

```euphoria
include std/esp.e as esp
esp:set_cache_dir(".esp_cache")
```

##### `procedure set_euphorix_bin(sequence bin_path)`
Setzt den Pfad zum Euphorix-Interpreter für den Voll-Euphorix-JSP-Modus (Standard: `./euphorix`).

```euphoria
include std/esp.e as esp
esp:set_euphorix_bin("./euphorix")
```

##### `procedure set_dev_errors(integer enabled)`
Aktiviert (`1`) oder deaktiviert (`0`) ausführliche HTML-Fehlerseiten bei `esp:http_response()` / `esp:serve_dir()`.

```euphoria
include std/esp.e as esp
esp:set_dev_errors(1)
```

##### `procedure register_func(sequence name, integer rid)`
Registriert eine Euphorix-Funktion `function my_fn(sequence args)` unter `name`, sodass sie direkt in ESP-Templates aufgerufen werden kann (z. B. `<%= my_fn(a, b) %>`).

```euphoria
include std/esp.e as esp
function doppelt(sequence args) return args[1] * 2 end function
esp:register_func("doppelt", routine_id("doppelt"))
puts(1, esp:render("<%= doppelt(21) %>")) -- "42"
```

##### `function is_string(object x)`
Prüft, ob `x` eine gültige Zeichenkette (Sequenz aus Unicode-Codepoints) ist.

```euphoria
include std/esp.e as esp
object res = esp:is_string(10)
```

##### `function to_str(object x)`
Wandelt ein beliebiges Euphorix-Objekt (Integer, Atom, String, Sequenz) in eine lesbare Zeichenkette um.

```euphoria
include std/esp.e as esp
object res = esp:to_str(10)
```

##### `function escape_html(sequence s)`
Maskiert HTML-Sonderzeichen (`&`, `<`, `>`, `"`, `'`) zum Schutz gegen XSS.

```euphoria
include std/esp.e as esp
sequence safe = esp:escape_html("<script>alert(1)</script>")
```

##### `function format_num_de(atom val, integer nk = 2)`
Formatiert eine Zahl nach DIN 5008 mit Tausenderpunkten und Dezimalkomma (z. B. `12.667,70`).

```euphoria
include std/esp.e as esp
sequence s = esp:format_num_de(12667.70, 2) -- "12.667,70"
```

##### `function parse_num_de(object v, atom def_val = 0.0)`
Parst eine deutsche (DIN 5008, z. B. `"12.667,70"`) oder englische Zahl fehlertolerant in ein `atom`.

```euphoria
include std/esp.e as esp
atom v = esp:parse_num_de("12.667,70", 0.0) -- 12667.7
```

##### `function ctx_get(sequence ctx, sequence key, object def_val = "")`
Liest einen Schlüssel aus einem ESP-Kontext `{{"key", val}, ...}` (mit Standardwert `def_val`).

```euphoria
include std/esp.e as esp
object res = esp:ctx_get({}, "status")
```

##### `function ctx_has(sequence ctx, sequence key)`
Prüft, ob ein Schlüssel im ESP-Kontext vorhanden ist (`1` oder `0`).

```euphoria
include std/esp.e as esp
object res = esp:ctx_has({}, "status")
```

##### `function ctx_set(sequence ctx, sequence key, object val)`
Setzt oder aktualisiert einen Schlüssel-Wert-Eintrag im ESP-Kontext und liefert den aktualisierten Kontext zurück.

```euphoria
include std/esp.e as esp
object res = esp:ctx_set({}, "status", 10)
```

##### `function url_decode(sequence s)`
Dekodiert URL-kodierte Zeichenfolgen (`+` -> Leerzeichen, `%XX` -> Byte).

```euphoria
include std/esp.e as esp
object res = esp:url_decode("")
```

##### `function parse_query(sequence query_str)`
Parst einen HTTP-Query-String (z. B. `"summe=75000&name=Max+Mustermann"`) in eine Kontext-Liste `{{"key", "val"}, ...}`.

```euphoria
include std/esp.e as esp
sequence q = esp:parse_query("summe=75000&name=Max+Mustermann")
sequence name = esp:ctx_get(q, "name", "") -- "Max Mustermann"
```

##### `function transpile(sequence tpl, sequence base_dir = ".")`
Transpiliert ein ESP-Template in vollständigen, ausführbaren Euphorix-Quellcode (wie der JSP-Servlet-Compiler). Unterstützt 100 % der Euphorix-Sprache inkl. `include`, eigenen Funktionen (`<%! ... %>`), `switch`, `vsui`, Datenbankzugriff etc.

```euphoria
include std/esp.e as esp
sequence eu_src = esp:transpile("<p>Summe: <%= 20 + 22 %></p>")
puts(1, eu_src)
```

##### `function exec(sequence tpl, sequence ctx = {}, sequence base_dir = ".")`
Führt ein ESP-Template im vollen Euphorix-JSP-Modus on-the-fly aus.

```euphoria
include std/esp.e as esp
sequence tpl = "<%@ page include=\"finanz/kredit.e\" %><% sequence r = calc_kredit(50000, 60, 4.5, 1) %>Rate: <%= esp_eur(r[1]) %>"
puts(1, esp:exec(tpl))
```

##### `function exec_file(sequence filepath, sequence ctx = {})`
Führt eine `.esp`-Datei im vollen Euphorix-JSP-Modus on-the-fly aus. Prüft bei jedem Aufruf den Zeitstempel: geänderte `.esp`-Dateien werden sofort neu transpiliert.

```euphoria
include std/esp.e as esp
sequence html = esp:exec_file("demo/views/kredit_jsp.esp", {{"summe", "100000"}, {"zins", "4,0"}, {"monate", "120"}})
```

##### `function render(sequence tpl, sequence ctx = {}, sequence base_dir = ".")`
Rendert ein ESP-Template aus einem String on-the-fly mit dem Kontext `ctx`. * Standardmäßig ultra-schnell direkt im Prozess (keine Subprozesse). * Nutzt das Template `<%@ page ... %>`, `<%! ... %>` oder `include ...`, wird automatisch der vollständige Euphorix-JSP-Transpiler verwendet.

```euphoria
include std/esp.e as esp
sequence html = esp:render("<h1>Hallo <%= name %></h1>", {{"name", "Volker"}})
-- "<h1>Hallo Volker</h1>"
```

##### `function render_file(sequence filepath, sequence ctx = {})`
Liest eine `.esp`-Datei frisch von der Platte und rendert sie on-the-fly. Änderungen an der `.esp`-Datei wirken sofort beim nächsten Aufruf – ohne Neustart!

```euphoria
include std/esp.e as esp
sequence html = esp:render_file("demo/views/index.esp", {{"summe", "50000"}, {"zins", "4,5"}, {"jahre", "5"}})
```

##### `function http_response(sequence filepath, sequence ctx = {}, integer status = 200)`
Rendert eine `.esp`-Datei on-the-fly und gibt direkt ein `http:response_html(...)`-Tupel zurück.

```euphoria
include std/esp.e as esp
function on_kredit(sequence req)
    return esp:http_response("demo/views/index.esp", esp:parse_query(req[4]))
end function
```

##### `procedure serve_dir(integer srv_id, sequence url_prefix, sequence views_dir, integer ctx_builder_rid = -1)`
Registriert ein ganzes Verzeichnis mit `.esp`-Dateien auf einem `std/http.e`-Server (genau wie JSP/Tomcat oder PHP). Jede `.esp`-Datei wird beim Aufruf live gerendert! Beispiel:

```euphoria
include std/esp.e as esp
integer srv = http:server_create("127.0.0.1", 8080)
esp:serve_dir(srv, "/pages", "demo/views")
http:serve_forever(srv)
```

#### `std/vsui.e`

**VS-UI Autarkes High-Density Web-Framework für Euphorix (std/vsui.e)** · Namespace: `vsui` · **Routinen:** 65 · Quelle: [std/vsui.e](eu_include/std/vsui.e)

Native, leichtgewichtige Enterprise Web-UI Bibliothek mit Assets direkt im Projektverzeichnis html/. Features:

##### `function opt_xywh(integer x, integer y, integer w, integer h)`
Construct an option pair for pixel-exact positioning matching `ldom.js: setXYWH(x, y, w, h)`.

```euphoria
include std/vsui.e as vsui
object res = vsui:opt_xywh(10, 10, 80, 25)
```

##### `function xywh_style(integer x, integer y, integer w, integer h)`
Construct an inline CSS string for setXYWH.

```euphoria
include std/vsui.e as vsui
object res = vsui:xywh_style(10, 10, 80, 25)
```

##### `function page(sequence title, object content, sequence options = {})`
Construct a complete HTML5 page styled with the high-density VS-UI framework (`html/`).

```euphoria
include std/vsui.e as vsui
object res = vsui:page("Euphorix Demo", "Euphorix")
```

##### `function with_shortcut(sequence options, sequence shortcut_key)`
Attach a keyboard shortcut attribute (e.g. "ctrl+s", "f2", "escape") to a component options list.

```euphoria
include std/vsui.e as vsui
object res = vsui:with_shortcut({}, "status")
```

##### `function theme_toggle(sequence id = "btn_vs_theme", sequence options = {})`
Construct a Light/Dark Mode toggle button.

```euphoria
include std/vsui.e as vsui
object res = vsui:theme_toggle("btn_vs_theme", {})
```

##### `function stat_card(sequence id, sequence title, sequence val_str, sequence trend_str = "", integer trend_dir = TREND_NEUTRAL, sequence icon_str = "", sequence options = {})`
Construct an ERP KPI Dashboard Stat-Card widget.

```euphoria
include std/vsui.e as vsui
object res = vsui:stat_card("elem_1", "Euphorix Demo", "Euphorix")
```

##### `function button(sequence id, sequence text, sequence options = {})`
Construct a .vs-button.

```euphoria
include std/vsui.e as vsui
object res = vsui:button("elem_1", "Euphorix")
```

##### `function input(sequence id, sequence value = "", sequence options = {})`
Construct an input.vs-input text field.

```euphoria
include std/vsui.e as vsui
object res = vsui:input("elem_1")
```

##### `function format_num_de(atom val, integer nk = 2)`
Format a numeric atom as a German formatted string (e.g. 50000 -> "50.000,00") matching the behavior of html/lib2/vsnumber.js (n2s/fz).

```euphoria
include std/vsui.e as vsui
object res = vsui:format_num_de(10)
```

##### `function parse_num_de(sequence s, atom default_val = 0.0)`
Parse a German or standard number string into an atom (e.g. "1.234,56" or "1234.56" -> 1234.56).

```euphoria
include std/vsui.e as vsui
object res = vsui:parse_num_de("")
```

##### `function numinput(sequence id, object value = 0, object nk_or_options = 2, sequence options = {})`
Construct a numeric input using the lib2 vsnuminput / vsnumber architecture. Supports: * `nk`: Number of decimal places (default: 2; 0 for integers). * German number formatting (thousand dots, decimal comma) with auto-formatting on blur via `lib2/vsnumber.js`. * High-density right-aligned styling (`class="vs-input vs-number"`). * Direct element methods in browser: `setValue()`, `getValue()`, `setNumValue()`, `getNumValue()`. * Options: `style`, `placeholder`, `readonly`, `type` (default "text" for formatted strings, or "number"), `min`, `max`, `step`.

```euphoria
include std/vsui.e as vsui
object res = vsui:numinput("elem_1")
```

##### `function dateinput(sequence id, sequence value = "", sequence options = {})`
Construct a date input.vs-input.

```euphoria
include std/vsui.e as vsui
object res = vsui:dateinput("elem_1")
```

##### `function timeinput(sequence id, sequence value = "", sequence options = {})`
Construct a time input.vs-input.

```euphoria
include std/vsui.e as vsui
object res = vsui:timeinput("elem_1")
```

##### `function check(sequence id, sequence label_text, integer checked = 0, sequence options = {})`
Construct an input.vs-check checkbox with label.

```euphoria
include std/vsui.e as vsui
object res = vsui:check("elem_1", "Euphorix Demo")
```

##### `function textarea(sequence id, sequence value = "", integer rows = 4, sequence options = {})`
Construct a textarea.vs-input.

```euphoria
include std/vsui.e as vsui
object res = vsui:textarea("elem_1")
```

##### `function combo(sequence id, sequence options_list, sequence selected_val = "", sequence options = {})`
Construct a select.vs-combo dropdown.

```euphoria
include std/vsui.e as vsui
object res = vsui:combo("elem_1", {})
```

##### `function ui_label(sequence text, sequence for_id = "", sequence options = {})`
Construct a label.vs-label.

```euphoria
include std/vsui.e as vsui
object res = vsui:ui_label("Euphorix")
```

##### `function group(sequence legend_text, object content, sequence options = {})`
Construct a fieldset.vs-group container.

```euphoria
include std/vsui.e as vsui
object res = vsui:group("Euphorix", "Euphorix")
```

##### `function panel(sequence id, sequence title, object content, sequence options = {})`
Construct a .vs-panel container.

```euphoria
include std/vsui.e as vsui
object res = vsui:panel("elem_1", "Euphorix Demo", "Euphorix")
```

##### `function collapse(sequence id, sequence sections, integer open_first = 1, sequence options = {})`
Construct a .vscollapse collapsible details section.

```euphoria
include std/vsui.e as vsui
object res = vsui:collapse("elem_1", "")
```

##### `function grid(sequence id, sequence columns, sequence rows, sequence options = {})`
Construct a vsgrid (DataGrid matching `vsgrid.js`). Features sticky header, live search, alternating row styling, and mobile responsive card-views.

```euphoria
include std/vsui.e as vsui
object res = vsui:grid("elem_1", "kunden", {})
```

##### `function tabs(sequence id, sequence tabs_list, sequence options = {})`
Construct a .vs-tabs component.

```euphoria
include std/vsui.e as vsui
object res = vsui:tabs("elem_1", {})
```

##### `function modal(sequence id, sequence title, object content, object footer_buttons = {}, sequence options = {})`
Construct a .vs-modal dialog overlay.

```euphoria
include std/vsui.e as vsui
object res = vsui:modal("elem_1", "Euphorix Demo", "Euphorix")
```

##### `function splitter(sequence id, object left_content, object right_content, integer split_pct = 50, sequence options = {})`
Construct a .vs-splitter container with left & right panes.

```euphoria
include std/vsui.e as vsui
object res = vsui:splitter("elem_1", "Euphorix", "Euphorix")
```

##### `function blocker(sequence id, integer zindex = 9999, sequence options = {})`
Construct a full-page overlay blocker element (`vsblocker.js`).

```euphoria
include std/vsui.e as vsui
object res = vsui:blocker("elem_1")
```

##### `function treeview(sequence id, sequence nodes, sequence options = {})`
Construct a hierarchical treeview component (`vstreeview.js`). Each node in `nodes` is `{label, children = {}, is_expanded = 0}`.

```euphoria
include std/vsui.e as vsui
object res = vsui:treeview("elem_1", "")
```

##### `function with_tooltip(sequence element_html, sequence tooltip_text)`
Attach a floating tooltip (`vstooltip.js`) to any HTML element.

```euphoria
include std/vsui.e as vsui
object res = vsui:with_tooltip("<h1>Euphorix</h1>", "Euphorix")
```

##### `function with_contextmenu(sequence element_html, sequence items)`
Bind a custom right-click context menu (`vscontextmenu.js`) to an element. `items` is a list of `{label, action}` or `{"-"}` for dividers.

```euphoria
include std/vsui.e as vsui
object res = vsui:with_contextmenu("<h1>Euphorix</h1>", {})
```

##### `function patch(sequence id, sequence html)`
Öffentliche Funktion `patch` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
object res = vsui:patch("elem_1", "<h1>Euphorix</h1>")
```

##### `function append_html(sequence id, sequence html)`
Öffentliche Funktion `append_html` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
object res = vsui:append_html("elem_1", "<h1>Euphorix</h1>")
```

##### `function set_val(sequence id, sequence value)`
Öffentliche Funktion `set_val` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
object res = vsui:set_val("elem_1", "")
```

##### `function grid_set_data(sequence id, sequence data)`
Send updated data rows to a vsgrid component or table, causing it to re-render smoothly without rebuilding the entire page.

```euphoria
include std/vsui.e as vsui
object res = vsui:grid_set_data("elem_1", {})
```

##### `function set_focus(sequence id)`
Set input focus to the specified element ID.

```euphoria
include std/vsui.e as vsui
object res = vsui:set_focus("elem_1")
```

##### `function set_enabled(sequence id, integer is_enabled)`
Enable or disable an input or button element.

```euphoria
include std/vsui.e as vsui
object res = vsui:set_enabled("elem_1", 1)
```

##### `function set_visible(sequence id, integer is_visible)`
Show or hide an element (via display: none vs display: '').

```euphoria
include std/vsui.e as vsui
object res = vsui:set_visible("elem_1", 1)
```

##### `function set_css(sequence id, sequence prop, sequence val)`
Set a specific CSS style property on an element (e.g., border-color, color, background).

```euphoria
include std/vsui.e as vsui
object res = vsui:set_css("elem_1", "", {10, 20, 30})
```

##### `function set_xywh(sequence id, integer x, integer y, integer w, integer h)`
Dynamically set position and dimensions of an element matching `ldom: setXYWH(x, y, w, h)`.

```euphoria
include std/vsui.e as vsui
object res = vsui:set_xywh("elem_1", 10, 10, 80, 25)
```

##### `function center_win(sequence id, sequence axis = "both")`
Dynamically center an element in the browser window matching `ldom: centerWinX / centerWinY`. axis: "both", "x", or "y".

```euphoria
include std/vsui.e as vsui
object res = vsui:center_win("elem_1")
```

##### `function center_parent(sequence id, sequence axis = "both")`
Dynamically center an element within its parent container matching `ldom: centerX / centerY`.

```euphoria
include std/vsui.e as vsui
object res = vsui:center_parent("elem_1")
```

##### `function set_class(sequence id, sequence class_name, sequence action = "add")`
Add, remove, or toggle a CSS class on an element (action: "add", "remove", or "toggle").

```euphoria
include std/vsui.e as vsui
object res = vsui:set_class("elem_1", "Euphorix")
```

##### `function clear_form(sequence container_id = "")`
Clear all input, select, and textarea values within a container (or entire page if empty).

```euphoria
include std/vsui.e as vsui
object res = vsui:clear_form("")
```

##### `function toast_show(sequence text, sequence toast_type = TOAST_INFO, integer duration = 3000)`
Öffentliche Funktion `toast_show` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
object res = vsui:toast_show("Euphorix")
```

##### `function modal_open(sequence id)`
Öffentliche Funktion `modal_open` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
object res = vsui:modal_open("elem_1")
```

##### `function modal_close(sequence id)`
Öffentliche Funktion `modal_close` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
object res = vsui:modal_close("elem_1")
```

##### `function blocker_show(sequence id, integer zindex = 9999)`
Öffentliche Funktion `blocker_show` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
object res = vsui:blocker_show("elem_1")
```

##### `function blocker_hide(sequence id)`
Öffentliche Funktion `blocker_hide` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
object res = vsui:blocker_hide("elem_1")
```

##### `function redirect(sequence url)`
Öffentliche Funktion `redirect` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
object res = vsui:redirect("https://api.example.de/v1/status")
```

##### `function updates(sequence patches_list)`
Öffentliche Funktion `updates` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
object res = vsui:updates({})
```

##### `function val(sequence ctx, sequence key, sequence default_val = "")`
Öffentliche Funktion `val` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
object res = vsui:val({}, "status")
```

##### `function val_num(sequence ctx, sequence field_id, atom default_val = 0.0)`
Extract a numeric value from event data / form context, handling both German formatting (1.234,56) and raw float values.

```euphoria
include std/vsui.e as vsui
object res = vsui:val_num({}, "elem_1")
```

##### `function app(sequence title, integer port = DEFAULT_PORT, sequence static_dir = DEFAULT_STATIC_DIR)`
Öffentliche Funktion `app` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
object res = vsui:app("Euphorix Demo")
```

##### `procedure page_route(integer app_id, sequence path, integer handler_rid)`
Öffentliche Prozedur `page_route` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
vsui:page_route(handle, "beispiel.txt", routine_id("mein_handler"))
```

##### `procedure on_event(integer app_id, sequence event_name, integer handler_rid)`
Öffentliche Prozedur `on_event` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
vsui:on_event(handle, "Euphorix", routine_id("mein_handler"))
```

##### `procedure on_click(integer app_id, sequence button_id, integer handler_rid)`
Öffentliche Prozedur `on_click` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
vsui:on_click(handle, "elem_1", routine_id("mein_handler"))
```

##### `function internal_route_handler(sequence req)`
Öffentliche Funktion `internal_route_handler` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
object res = vsui:internal_route_handler({1, 2, 3})
```

##### `function field_error(sequence id, sequence error_msg)`
Highlight an input field with an error state and show an error message below it.

```euphoria
include std/vsui.e as vsui
object res = vsui:field_error("elem_1", "Euphorix")
```

##### `function field_clear_error(sequence id)`
Clear the error highlight and message from an input field.

```euphoria
include std/vsui.e as vsui
object res = vsui:field_clear_error("elem_1")
```

##### `function validate_required(sequence ctx, sequence field_id, sequence field_label = "")`
Validate that a field in `ctx` is not empty. Returns `{ok, error_msg}`.

```euphoria
include std/vsui.e as vsui
object res = vsui:validate_required({}, "elem_1")
```

##### `function validate_email(sequence email_str)`
Validate that a string contains a valid email format (`user@domain.tld`).

```euphoria
include std/vsui.e as vsui
object res = vsui:validate_email("info@example.de")
```

##### `function validate_number(sequence num_str, atom min_val = -1e9, atom max_val = 1e9)`
Validate that a string represents a valid number within [min_val, max_val]. Supports both German (1.234,56) and international (1234.56) formats.

```euphoria
include std/vsui.e as vsui
object res = vsui:validate_number("Euphorix")
```

##### `function upload(sequence id, sequence target_url = "/api/upload", sequence options = {})`
Create a modern drag-and-drop file upload dropzone.

```euphoria
include std/vsui.e as vsui
object res = vsui:upload("elem_1")
```

##### `function chart(sequence id, sequence chart_type, sequence labels, sequence datasets, sequence options = {})`
Create a responsive SVG chart (bar, line, pie, or doughnut).

```euphoria
include std/vsui.e as vsui
object res = vsui:chart("elem_1", "", "Euphorix Demo", {})
```

##### `function chart_set_data(sequence id, sequence chart_type, sequence labels, sequence datasets)`
Generate a live DOM patch to update a chart's data.

```euphoria
include std/vsui.e as vsui
object res = vsui:chart_set_data("elem_1", "", "Euphorix Demo", {})
```

##### `function init_server(integer app_id)`
Öffentliche Funktion `init_server` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
object res = vsui:init_server(handle)
```

##### `procedure run(integer app_id)`
Öffentliche Prozedur `run` aus `std/vsui.e`.

```euphoria
include std/vsui.e as vsui
vsui:run(handle)
```

#### `std/vstui.e`

**VS-TUI: Vollbild-Zeichenoberfläche (Modern TUI) im Webbrowser** · Namespace: `vstui` · **Routinen:** 29 · Quelle: [std/vstui.e](eu_include/std/vstui.e)

Moderne, tastatur- und mausgesteuerte Terminal-Benutzeroberfläche für den gesamten Browser-Bildschirm (100vw x 100vh). Nutzt den vollen Viewport ohne Retrogimmicks. Bietet den vollen Funktionsumfang von std/vsui.e im TUI-Design:

##### `function create(integer width = 126, integer height = 36, sequence title = "Euphorix TUI Cockpit")`
Erzeugt einen modernen TUI-Puffer für die angegebene Breite und Höhe. Standard ist 126 Spalten x 36 Zeilen für eine optimale Vollbild-Ausnutzung.

```euphoria
include std/vstui.e as vstui
object res = vstui:create(126, 36)
```

##### `function is_wide_cp(integer cp)`
Prüft, ob ein Unicode-Codepoint im Terminal/Monospace-Font 2 Spalten breit (Wide/Emoji) ist.

```euphoria
include std/vstui.e as vstui
object res = vstui:is_wide_cp(1)
```

##### `function str_display_width(sequence text)`
Berechnet die visuelle Spaltenbreite eines UTF-8 Strings im Monospace-Raster.

```euphoria
include std/vstui.e as vstui
object res = vstui:str_display_width("Euphorix")
```

##### `function set_cell(sequence tui, integer x, integer y, sequence ch, sequence fg = "", sequence bg = "", sequence action = "")`
Setzt ein einzelnes Zeichen an Koordinate (x, y). (1-basiert)

```euphoria
include std/vstui.e as vstui
object res = vstui:set_cell(tui, 10, 10, "")
```

##### `function print_at(sequence tui, integer x, integer y, sequence text, sequence fg = "", sequence bg = "", sequence action = "")`
Druckt einen Text ab Koordinate (x, y). Dekodiert UTF-8 sauber in Unicode-Codepoints. Wide-Characters (Emojis) belegen 2 Spalten und erzeugen eine leere Fortsetzungszelle, damit nachfolgende Spalten exakt ausgerichtet bleiben.

```euphoria
include std/vstui.e as vstui
object res = vstui:print_at(tui, 10, 10, "Euphorix")
```

##### `function fill(sequence tui, integer x, integer y, integer w, integer h, sequence ch = " ", sequence fg = "", sequence bg = "")`
Füllt einen rechteckigen Bereich mit Zeichen und Farben.

```euphoria
include std/vstui.e as vstui
object res = vstui:fill(tui, 10, 10, 80, 25)
```

##### `function box(sequence tui, integer x, integer y, integer w, integer h, sequence title = "", sequence border_color = "", sequence bg_color = "")`
Zeichnet einen modernen, feinen Kastenrahmen (Single Border ┌ ─ ┐ │ └ ┘) mit optionalem Titel.

```euphoria
include std/vstui.e as vstui
object res = vstui:box(tui, 10, 10, 80, 25)
```

##### `function format_num_de(object val, integer nk = 2, sequence currency_sym = "€")`
Formatiert Zahlen im deutschen Format (14.250,50 €) mit Tausendertrennpunkt und Dezimalkomma.

```euphoria
include std/vstui.e as vstui
object res = vstui:format_num_de(10)
```

##### `function parse_num_de(sequence str)`
Parst einen deutschen formatierten Zahlen-String wie "14.250,50 €" oder "18.500,00" in eine atom-Fließkommazahl.

```euphoria
include std/vstui.e as vstui
object res = vstui:parse_num_de("Euphorix")
```

##### `function draw_header(sequence tui, sequence app_title, sequence subtitle = "", sequence user_info = "admin@euphorix")`
1. Moderne Kopfzeile: System-Logo, Titel, Version und Schnellstatus

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_header(tui, "Euphorix Demo")
```

##### `function draw_tabs(sequence tui, sequence tab_items, integer active_idx, integer x, integer y, integer w)`
2. Modul-Tabs: Horizontale Reiter mit Mausbedienung (z.B. Kunden, Aufträge, Formular, Charts)

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_tabs(tui, {}, handle, 10, 10, 80)
```

##### `function draw_kpi_cards(sequence tui, sequence cards, integer x, integer y, integer total_w)`
3. KPI-Stat-Cards (vsstatcard): Leistungsindikatoren mit Trendpfeilen (↗, ↘)

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_kpi_cards(tui, {}, 10, 10, 80)
```

##### `function draw_table(sequence tui, sequence id, sequence headers, sequence rows, integer x, integer y, integer w, integer h, integer selected_idx = 1, integer scroll_top = 1)`
4. Vollbild-DataGrid (vsgrid) mit Spaltenbreiten, Trennlinien und Zeilenauswahl per Klick Unterstützt automatisches Viewport-Scrolling und echte TUI-Scrollbar (▲, █, ░, ▼) bei vielen Datensätzen.

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_table(tui, "elem_1", "Euphorix Demo", {}, 10, 10, 80, 25)
```

##### `function draw_input(sequence tui, sequence id, sequence label_text, sequence val, integer x, integer y, integer field_w, sequence bg = "")`
5. Standard-Texteingabefeld (vsinput)

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_input(tui, "elem_1", "Euphorix Demo", {10, 20, 30}, 10, 10, 80)
```

##### `function draw_numinput(sequence tui, sequence id, sequence label_text, object val, integer nk = 2, sequence currency_sym = "€", integer x = 1, integer y = 1, integer field_w = 16, sequence bg = "")`
5b. Numerisches Eingabefeld (vsnuminput): Rechtsbündig, deutsche Formatierung mit Tausendertrennpunkten, Komma und optionalem Währungssymbol.

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_numinput(tui, "elem_1", "Euphorix Demo", 10)
```

##### `function draw_dateinput(sequence tui, sequence id, sequence label_text, sequence val, integer x, integer y, integer field_w = 14, sequence bg = "")`
5c. Datums-Eingabefeld (vsdateinput): [ 2026-11-27 📅] mit Klick-Popup

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_dateinput(tui, "elem_1", "Euphorix Demo", {10, 20, 30}, 10, 10)
```

##### `function draw_timeinput(sequence tui, sequence id, sequence label_text, sequence val, integer x, integer y, integer field_w = 10, sequence bg = "")`
5d. Zeit-Eingabefeld (vstimeinput): [ 10:30 ⏰ ]

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_timeinput(tui, "elem_1", "Euphorix Demo", {10, 20, 30}, 10, 10)
```

##### `function draw_textarea(sequence tui, sequence id, sequence label_text, sequence lines, integer x, integer y, integer w, integer h, sequence bg = "")`
5e. Mehrzeiliges Textfeld (vstextarea): Echtes HTML5-Textarea mit Zeilenumbruch und Scrollen

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_textarea(tui, "elem_1", "Euphorix Demo", "", 10, 10, 80, 25)
```

##### `function draw_checkbox(sequence tui, sequence id, sequence label_text, integer is_checked, integer x, integer y, sequence bg = "")`
6. Checkbox (vscheck): [x] Aktiv  /  [ ] Gesperrt

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_checkbox(tui, "elem_1", "Euphorix Demo", 1, 10, 10)
```

##### `function draw_combo(sequence tui, sequence id, sequence label_text, sequence current_val, integer x, integer y, integer w, sequence bg = "")`
7. Dropdown / Combobox (vscombo): [ B-Kunde  ▼ ]

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_combo(tui, "elem_1", "Euphorix Demo", "", 10, 10, 80)
```

##### `function draw_button(sequence tui, sequence id, sequence label_text, integer x, integer y, sequence btn_style = "primary", integer w = 0, integer h = 1, sequence subtitle = "")`
8. Interaktive Schaltflächen (vsbutton): Unterstützt kompakte einzeilige Buttons (h = 1) sowie mehrzeilige Schaltflächen (z.B. h = 3 mit zentrierter Beschriftung in Zeile 2 und optionalem Kastenrahmen oder Shortcut-Untertitel).

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_button(tui, "elem_1", "Euphorix Demo", 10, 10)
```

##### `function draw_barchart(sequence tui, sequence id, sequence title, sequence labels, sequence values, integer x, integer y, integer w, integer h)`
8b. Balkendiagramm (vschart): Horizontale Balken mit █, Beschriftung und Werten

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_barchart(tui, "elem_1", "Euphorix Demo", "Euphorix Demo", "", 10, 10, 80, 25)
```

##### `function draw_image(sequence tui, sequence id, sequence src_url, integer x, integer y, integer w, integer h, sequence border_title = "", sequence object_fit = "contain")`
8c. Bilddarstellung im Terminal (Logo, Artikelbild, Produktgrafik, Avatar) Integriert Raster- und Vektorgrafiken (JPEG, PNG, SVG, WebP) pixelgenau in die TUI-Zeilen- und Spaltenkoordinaten. Optional mit feinem TUI-Rahmen.

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_image(tui, "elem_1", "https://api.example.de/v1/status", 10, 10, 80, 25)
```

##### `function draw_modal(sequence tui, sequence id, sequence title, sequence lines, sequence buttons = {})`
9. Schwebender Modal-Dialog (vsmodal) als isolierte 2. Screenebene (Overlay)

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_modal(tui, "elem_1", "Euphorix Demo", "")
```

##### `function draw_toast(sequence tui, sequence text, sequence toast_type = "success")`
9b. Toast-Benachrichtigung (vstoast) oben rechts

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_toast(tui, "Euphorix")
```

##### `function draw_calendar_modal(sequence tui, sequence target_field, integer year, integer month, integer selected_day = 0)`
9c. Reiner TUI-Kalender-Dialog (Datumsauswahl im Terminal-Look) als isolierte 2. Screenebene. Läuft unabhängig vom Hauptbildschirm, berührt keine Formularfelder und schützt den Basisscreen.

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_calendar_modal(tui, {1, 2, 3}, 1, 1)
```

##### `function draw_footer(sequence tui, sequence status_msg, sequence hint_text = "")`
10. Statuszeile unten: Status-Meldungen, Pfad und Tastaturtipps

```euphoria
include std/vstui.e as vstui
object res = vstui:draw_footer(tui, "Euphorix")
```

##### `function render_patch(sequence tui)`
Rendert den Screen in ein reaktives HTML-Fragment (für AJAX / Patches).

```euphoria
include std/vstui.e as vstui
object res = vstui:render_patch(tui)
```

##### `function render_page(sequence tui, sequence title = "Euphorix TUI Cockpit")`
Rendert eine vollwertige, moderne Vollbild-Webseite (100vw x 100vh) ohne Ränder und ohne Funktionstasten.

```euphoria
include std/vstui.e as vstui
object res = vstui:render_page(tui)
```

#### `std/curses_web.e`

**Curses Web: Zeichenbasierte Benutzeroberfläche (TUI) im Webbrowser** · Namespace: `curses_web` · **Routinen:** 15 · Quelle: [std/curses_web.e](eu_include/std/curses_web.e)

Inspiriert von Turbo Vision (Borland Pascal), Norton Commander, Curses und VT100. Bietet eine vollwertige, tastatur- und mausgesteuerte Zeichenzellen-Oberfläche (80x25, 120x40 etc.) direkt im modernen Webbrowser ohne externe Abhängigkeiten.

##### `function new_screen(integer width = 80, integer height = 25, sequence fg = WHITE, sequence bg = BLUE)`
Erzeugt einen neuen Screen-Puffer mit angegebener Zeichenbreite und -höhe. Standardmäßig 80x25 (klassische DOS-Auflösung) im Turbo-Vision-Blau.

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:new_screen(80, 25)
```

##### `function clear(sequence screen, sequence bg = BLUE)`
Löscht den gesamten Screen-Puffer mit der angegebenen Hintergrundfarbe.

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:clear(tui)
```

##### `function set_char(sequence screen, integer x, integer y, sequence ch, sequence fg = "", sequence bg = "", sequence action = "")`
Setzt ein einzelnes Zeichen an Koordinate (x, y). (1-basiert)

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:set_char(tui, 10, 10, "")
```

##### `function print_at(sequence screen, integer x, integer y, sequence text, sequence fg = "", sequence bg = "", sequence action = "")`
Schreibt einen Text ab Position (x, y). Verwendet Unicode-Codepoints, damit UTF-8-Zeichen (╔, ═, ║, ä, ö, ü, € etc.) exakt EINE Zelle belegen! Unterstützt Tilde-Hotkeys wie "~D~atei" (der Buchstabe zwischen den Tilden wird hervorgehoben).

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:print_at(tui, 10, 10, "Euphorix")
```

##### `function draw_box(sequence screen, integer x, integer y, integer w, integer h, integer border_style = BORDER_DOUBLE, sequence title = "", sequence fg = "", sequence bg = "")`
Zeichnet einen Rahmen (Single, Double oder ASCII) mit optionalem Titel.

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:draw_box(tui, 10, 10, 80, 25)
```

##### `function draw_shadow(sequence screen, integer x, integer y, integer w, integer h)`
Zeichnet einen DOS-typischen 3D-Halbton-Schatten (░) rechts und unterhalb eines Fensters.

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:draw_shadow(tui, 10, 10, 80, 25)
```

##### `function fill_rect(sequence screen, integer x, integer y, integer w, integer h, sequence ch = " ", sequence fg = "", sequence bg = "")`
Füllt einen rechteckigen Bereich mit Zeichen und Farben.

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:fill_rect(tui, 10, 10, 80, 25)
```

##### `function draw_window(sequence screen, sequence id, sequence title, integer x, integer y, integer w, integer h, sequence options = {})`
Zeichnet ein vollwertiges Fenster mit Hintergrund, Rahmen, Titel und 3D-Schatten.

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:draw_window(tui, "elem_1", "Euphorix Demo", 10, 10, 80, 25)
```

##### `function draw_button(sequence screen, sequence id, sequence text, integer x, integer y, integer is_focused = 0, sequence options = {})`
Zeichnet einen interaktiven Button: [ OK ] oder < Abbrechen >

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:draw_button(tui, "elem_1", "Euphorix", 10, 10)
```

##### `function draw_input(sequence screen, sequence id, sequence label_text, sequence value, integer x, integer y, integer field_w, integer is_focused = 0)`
Zeichnet ein Eingabefeld mit Label: "Kundennummer: [K-1001       ]"

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:draw_input(tui, "elem_1", "Euphorix Demo", "", 10, 10, 80)
```

##### `function draw_table(sequence screen, sequence id, sequence headers, sequence rows, integer x, integer y, integer w, integer h, integer selected_row = 1)`
Zeichnet eine tabellarische Datenübersicht (DataGrid) im Curses-Look mit Auswahbalken.

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:draw_table(tui, "elem_1", "Euphorix Demo", {}, 10, 10, 80, 25)
```

##### `function draw_menubar(sequence screen, sequence menu_items, integer active_idx = 0)`
Zeichnet die klassische Turbo-Vision-Menüleiste am oberen Bildschirmrand (Zeile 1).

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:draw_menubar(tui, {})
```

##### `function draw_statusbar(sequence screen, sequence fkeys)`
Zeichnet die klassische Funktionstastenleiste am unteren Bildschirmrand (Zeile 25). z.B. "1 Hilfe  2 Speichern  3 Suchen  7 Filter  10 Beenden"

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:draw_statusbar(tui, "status")
```

##### `function render_screen_html(sequence screen, sequence theme = THEME_DOS_BLUE)`
Rendert den Screen-Puffer in einen reaktiven HTML-Block (z.B. für Patches oder iframe). WICHTIG: Keine Zeilenumbrüche zwischen den HTML-Tags, damit keine unerwünschten Zwischenräume entstehen!

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:render_screen_html(tui)
```

##### `function render_page(sequence screen, sequence title, sequence theme = THEME_DOS_BLUE, sequence options = {})`
Rendert eine vollständige, autarke HTML5-Webseite mit Tastatur-Engine, CRT-Scanlines und Audio-Feedback.

```euphoria
include std/curses_web.e as curses_web
object res = curses_web:render_page(tui, "Euphorix Demo")
```

#### `std/ui5.e`

**SAP UI5 Web Components Framework for Euphorix (std/ui5.e)** · Namespace: `ui5` · **Routinen:** 65 · Quelle: [std/ui5.e](eu_include/std/ui5.e)

Powered by SAP UI5 Web Components (targeting version 2.29) and native Euphorix HTTP Server & JSON engine. Features:

##### `function page(sequence title, object content, sequence options = {})`
Construct a complete HTML5 UI5 Web Components page (v2.29).

```euphoria
include std/ui5.e as ui5
object res = ui5:page("Euphorix Demo", "Euphorix")
```

##### `function title(sequence text, sequence level = TITLE_H2, sequence options = {})`
----------------------------------------------------------------------------- Typography, Labels & Basic Text ----------------------------------------------------------------------------- Construct a <ui5-title> heading element.

```euphoria
include std/ui5.e as ui5
object res = ui5:title("Euphorix")
```

##### `function ui_label(sequence text, sequence for_id = "", integer required = 0, sequence options = {})`
Construct a <ui5-label> element.

```euphoria
include std/ui5.e as ui5
object res = ui5:ui_label("Euphorix")
```

##### `function form_label(sequence text, sequence for_id = "", integer required = 0, sequence options = {})`
Öffentliche Funktion `form_label` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
object res = ui5:form_label("Euphorix")
```

##### `function link(sequence text, sequence href = "#", sequence design = LINK_DEFAULT, sequence options = {})`
Construct a <ui5-link> hyperlink.

```euphoria
include std/ui5.e as ui5
object res = ui5:link("Euphorix")
```

##### `function text_block(sequence text, sequence options = {})`
Construct a <ui5-text> paragraph text.

```euphoria
include std/ui5.e as ui5
object res = ui5:text_block("Euphorix")
```

##### `function shellbar(sequence primary_title, sequence secondary_title = "", sequence options = {})`
----------------------------------------------------------------------------- ShellBar, Headers & Navigation ----------------------------------------------------------------------------- Construct a <ui5-shellbar> top header component.

```euphoria
include std/ui5.e as ui5
object res = ui5:shellbar("Euphorix Demo")
```

##### `function breadcrumbs(sequence items, sequence options = {})`
Construct a <ui5-breadcrumbs> navigation bar.

```euphoria
include std/ui5.e as ui5
object res = ui5:breadcrumbs({})
```

##### `function bar(object start_content, object middle_content = {}, object end_content = {}, sequence design = BAR_HEADER, sequence options = {})`
Construct a <ui5-bar> Fiori bar layout.

```euphoria
include std/ui5.e as ui5
object res = ui5:bar("Euphorix")
```

##### `function card(sequence title, object content, sequence options = {})`
----------------------------------------------------------------------------- Containers: Cards, Panels & Tabs ----------------------------------------------------------------------------- Construct a <ui5-card> container with header and content.

```euphoria
include std/ui5.e as ui5
object res = ui5:card("Euphorix Demo", "Euphorix")
```

##### `function panel(sequence header_text, object content, integer collapsed = 0, sequence options = {})`
Construct an expandable/collapsible <ui5-panel>.

```euphoria
include std/ui5.e as ui5
object res = ui5:panel("Euphorix Demo", "Euphorix")
```

##### `function tab_container(sequence tabs, sequence options = {})`
Construct a <ui5-tabcontainer> with <ui5-tab> elements.

```euphoria
include std/ui5.e as ui5
object res = ui5:tab_container("")
```

##### `function table(sequence columns, sequence rows, sequence options = {})`
----------------------------------------------------------------------------- Data Presentation: Tables, Lists & Trees ----------------------------------------------------------------------------- Construct a responsive <ui5-table> with columns and rows.

```euphoria
include std/ui5.e as ui5
object res = ui5:table("kunden", {})
```

##### `function table_from_query(sequence headers, sequence query_rows, sequence options = {})`
Helper to format database query rows directly into a UI5 table.

```euphoria
include std/ui5.e as ui5
object res = ui5:table_from_query("Euphorix Demo", {})
```

##### `function list(sequence items, sequence options = {})`
Construct a <ui5-list> with <ui5-li> items.

```euphoria
include std/ui5.e as ui5
object res = ui5:list({})
```

##### `function tree(sequence items, sequence options = {})`
Construct a <ui5-tree> with hierarchical items.

```euphoria
include std/ui5.e as ui5
object res = ui5:tree({})
```

##### `function button(sequence id, sequence text, sequence options = {})`
----------------------------------------------------------------------------- Buttons & Segmented Controls ----------------------------------------------------------------------------- Construct a <ui5-button>.

```euphoria
include std/ui5.e as ui5
object res = ui5:button("elem_1", "Euphorix")
```

##### `function toggle_button(sequence id, sequence text, integer pressed = 0, sequence options = {})`
Construct a <ui5-toggle-button>.

```euphoria
include std/ui5.e as ui5
object res = ui5:toggle_button("elem_1", "Euphorix")
```

##### `function menu_button(sequence id, sequence text, sequence options = {})`
Construct a <ui5-menu-button>.

```euphoria
include std/ui5.e as ui5
object res = ui5:menu_button("elem_1", "Euphorix")
```

##### `function segmented_button(sequence id, sequence items, sequence options = {})`
Construct a <ui5-segmented-button> with items.

```euphoria
include std/ui5.e as ui5
object res = ui5:segmented_button("elem_1", {})
```

##### `function input(sequence id, sequence value = "", sequence options = {})`
----------------------------------------------------------------------------- Form Inputs, Steppers, Sliders & Selectors ----------------------------------------------------------------------------- Construct a <ui5-input> field.

```euphoria
include std/ui5.e as ui5
object res = ui5:input("elem_1")
```

##### `function step_input(sequence id, atom value = 0, atom min_val = 0, atom max_val = 100, atom step_val = 1, sequence options = {})`
Construct a numeric <ui5-step-input>.

```euphoria
include std/ui5.e as ui5
object res = ui5:step_input("elem_1")
```

##### `function slider(sequence id, atom value = 0, atom min_val = 0, atom max_val = 100, atom step_val = 1, sequence options = {})`
Construct a <ui5-slider>.

```euphoria
include std/ui5.e as ui5
object res = ui5:slider("elem_1")
```

##### `function range_slider(sequence id, atom start_val = 20, atom end_val = 80, atom min_val = 0, atom max_val = 100, atom step_val = 1, sequence options = {})`
Construct a <ui5-range-slider>.

```euphoria
include std/ui5.e as ui5
object res = ui5:range_slider("elem_1")
```

##### `function rating_indicator(sequence id, atom value = 3, integer max_val = 5, sequence options = {})`
Construct a <ui5-rating-indicator> star rating component.

```euphoria
include std/ui5.e as ui5
object res = ui5:rating_indicator("elem_1")
```

##### `function textarea(sequence id, sequence value = "", sequence options = {})`
Construct a <ui5-textarea> multiline text field.

```euphoria
include std/ui5.e as ui5
object res = ui5:textarea("elem_1")
```

##### `function checkbox(sequence id, sequence text, integer checked = 0, sequence options = {})`
Construct a <ui5-checkbox>.

```euphoria
include std/ui5.e as ui5
object res = ui5:checkbox("elem_1", "Euphorix")
```

##### `function radio_button(sequence id, sequence name, sequence text, sequence value = "", integer checked = 0, sequence options = {})`
Construct a <ui5-radio-button>.

```euphoria
include std/ui5.e as ui5
object res = ui5:radio_button("elem_1", "Euphorix", "Euphorix")
```

##### `function switch_btn(sequence id, sequence text_on = "Ein", sequence text_off = "Aus", integer checked = 0, sequence options = {})`
Construct a <ui5-switch>.

```euphoria
include std/ui5.e as ui5
object res = ui5:switch_btn("elem_1")
```

##### `function select(sequence id, sequence options_list, sequence options = {})`
Construct a <ui5-select> dropdown with <ui5-option> entries.

```euphoria
include std/ui5.e as ui5
object res = ui5:select("elem_1", {})
```

##### `function combobox(sequence id, sequence value = "", sequence items = {}, sequence options = {})`
Construct a <ui5-combobox> with auto-complete items.

```euphoria
include std/ui5.e as ui5
object res = ui5:combobox("elem_1")
```

##### `function multi_combobox(sequence id, sequence items = {}, sequence options = {})`
Construct a <ui5-multi-combobox> for multiple token selection.

```euphoria
include std/ui5.e as ui5
object res = ui5:multi_combobox("elem_1")
```

##### `function datepicker(sequence id, sequence value = "", sequence options = {})`
Construct a <ui5-datepicker>.

```euphoria
include std/ui5.e as ui5
object res = ui5:datepicker("elem_1")
```

##### `function time_picker(sequence id, sequence value = "", sequence options = {})`
Construct a <ui5-time-picker>.

```euphoria
include std/ui5.e as ui5
object res = ui5:time_picker("elem_1")
```

##### `function datetime_picker(sequence id, sequence value = "", sequence options = {})`
Construct a <ui5-datetime-picker>.

```euphoria
include std/ui5.e as ui5
object res = ui5:datetime_picker("elem_1")
```

##### `function daterange_picker(sequence id, sequence value = "", sequence options = {})`
Construct a <ui5-daterange-picker>.

```euphoria
include std/ui5.e as ui5
object res = ui5:daterange_picker("elem_1")
```

##### `function file_uploader(sequence id, sequence placeholder = "Datei auswählen...", sequence options = {})`
Construct a <ui5-file-uploader>.

```euphoria
include std/ui5.e as ui5
object res = ui5:file_uploader("elem_1")
```

##### `function color_picker(sequence id, sequence color = "#0070f2", sequence options = {})`
Construct a <ui5-color-picker>.

```euphoria
include std/ui5.e as ui5
object res = ui5:color_picker("elem_1")
```

##### `function dialog(sequence id, sequence header_text, object content, object footer_buttons = {}, sequence options = {})`
----------------------------------------------------------------------------- Indicators, Badges, Tags & Overlays ----------------------------------------------------------------------------- Construct a modal <ui5-dialog>.

```euphoria
include std/ui5.e as ui5
object res = ui5:dialog("elem_1", "Euphorix Demo", "Euphorix")
```

##### `function popover(sequence id, sequence header_text, object content, object footer_buttons = {}, sequence options = {})`
Construct a <ui5-popover>.

```euphoria
include std/ui5.e as ui5
object res = ui5:popover("elem_1", "Euphorix Demo", "Euphorix")
```

##### `function toast(sequence id, sequence text = "", integer duration = 3000)`
Construct a <ui5-toast> notification element.

```euphoria
include std/ui5.e as ui5
object res = ui5:toast("elem_1")
```

##### `function badge(sequence text, integer color_scheme = 1, sequence options = {})`
Construct a <ui5-badge> with SAP Horizon color scheme (1 to 10).

```euphoria
include std/ui5.e as ui5
object res = ui5:badge("Euphorix")
```

##### `function tag(sequence text, integer color_scheme = 1, sequence options = {})`
Construct a <ui5-tag> (SAP UI5 2.0+ semantic tag).

```euphoria
include std/ui5.e as ui5
object res = ui5:tag("Euphorix")
```

##### `function icon(sequence name, sequence options = {})`
Construct a <ui5-icon>.

```euphoria
include std/ui5.e as ui5
object res = ui5:icon("Euphorix")
```

##### `function avatar(sequence initials_or_src, sequence size = AVATAR_M, sequence shape = AVATAR_CIRCLE, sequence options = {})`
Construct a <ui5-avatar>.

```euphoria
include std/ui5.e as ui5
object res = ui5:avatar("")
```

##### `function busy_indicator(integer active = 1, sequence size = BUSY_MEDIUM, sequence text = "", object content = {}, sequence options = {})`
Construct a <ui5-busy-indicator>.

```euphoria
include std/ui5.e as ui5
object res = ui5:busy_indicator(1, {10, 20, 30})
```

##### `function progress_indicator(integer value_pct, sequence display_value = "", sequence state = STATE_NONE, sequence options = {})`
Construct a <ui5-progress-indicator>.

```euphoria
include std/ui5.e as ui5
object res = ui5:progress_indicator(1)
```

##### `function message_strip(sequence text, sequence design = "Information", sequence options = {})`
Construct an informational <ui5-message-strip>.

```euphoria
include std/ui5.e as ui5
object res = ui5:message_strip("Euphorix")
```

##### `function timeline(sequence items, sequence options = {})`
Construct a <ui5-timeline> event log.

```euphoria
include std/ui5.e as ui5
object res = ui5:timeline({})
```

##### `function illustrated_message(sequence name = "NoData", sequence title_text = "Keine Daten vorhanden", sequence subtitle_text = "", sequence options = {})`
Construct a <ui5-illustrated-message> empty-state indicator.

```euphoria
include std/ui5.e as ui5
object res = ui5:illustrated_message("NoData", "Keine Daten vorhanden")
```

##### `function patch(sequence id, sequence html)`
Öffentliche Funktion `patch` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
object res = ui5:patch("elem_1", "<h1>Euphorix</h1>")
```

##### `function append_html(sequence id, sequence html)`
Öffentliche Funktion `append_html` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
object res = ui5:append_html("elem_1", "<h1>Euphorix</h1>")
```

##### `function set_val(sequence id, sequence value)`
Öffentliche Funktion `set_val` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
object res = ui5:set_val("elem_1", "")
```

##### `function set_value_state(sequence id, sequence state, sequence message = "")`
Öffentliche Funktion `set_value_state` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
object res = ui5:set_value_state("elem_1", "")
```

##### `function toast_show(sequence id, sequence text = "")`
Öffentliche Funktion `toast_show` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
object res = ui5:toast_show("elem_1")
```

##### `function open_dialog(sequence id)`
Öffentliche Funktion `open_dialog` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
object res = ui5:open_dialog("elem_1")
```

##### `function close_dialog(sequence id)`
Öffentliche Funktion `close_dialog` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
object res = ui5:close_dialog("elem_1")
```

##### `function redirect(sequence url)`
Öffentliche Funktion `redirect` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
object res = ui5:redirect("https://api.example.de/v1/status")
```

##### `function updates(sequence patches_list)`
Öffentliche Funktion `updates` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
object res = ui5:updates({})
```

##### `function val(sequence ctx, sequence key, sequence default_val = "")`
Öffentliche Funktion `val` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
object res = ui5:val({}, "status")
```

##### `function app(sequence title, integer port = 8080, sequence theme = THEME_HORIZON, sequence version = DEFAULT_VERSION, sequence cdn = DEFAULT_CDN_BASE)`
Öffentliche Funktion `app` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
object res = ui5:app("Euphorix Demo")
```

##### `procedure page_route(integer app_id, sequence path, integer handler_rid)`
Öffentliche Prozedur `page_route` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
ui5:page_route(handle, "beispiel.txt", routine_id("mein_handler"))
```

##### `procedure action(integer app_id, sequence action_name, integer handler_rid)`
Öffentliche Prozedur `action` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
ui5:action(handle, "Euphorix", routine_id("mein_handler"))
```

##### `function init_server(integer app_id)`
Öffentliche Funktion `init_server` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
object res = ui5:init_server(handle)
```

##### `procedure run(integer app_id)`
Öffentliche Prozedur `run` aus `std/ui5.e`.

```euphoria
include std/ui5.e as ui5
ui5:run(handle)
```

#### `std/gui.e`

**Swing GUI API for Euphorix on Java 25 (OpenEuphoria Syntax)** · Namespace: `gui` · **Routinen:** 36 · Quelle: [std/gui.e](eu_include/std/gui.e)

Provides a clean, declarative, high-level graphical user interface API powered natively by Java Swing and AWT on Linux 64-bit. Every widget handle returned is also a full Java object handle, allowing

##### `procedure init_gui()`
Initializes the GUI subsystem, applying the native Linux Look and Feel (GTK/System).

```euphoria
include std/gui.e as gui
gui:init_gui()
```

##### `procedure set_theme(sequence theme_name)`
Sets the UI theme / Look and Feel. Supported values for theme_name: # "gtk"           : Native Linux GTK+ Look and Feel # "flatlaf"       : Modern FlatLaf Light # "flatlaf-light" : Modern FlatLaf Light # "flatlaf-dark"  : Modern FlatLaf Dark # "nimbus"        : Modern Nimbus # "system"        : Host System Look and Feel

```euphoria
include std/gui.e as gui
gui:set_theme("Euphorix")
```

##### `function window(sequence title = "Euphoria", integer width = 600, integer height = 400, integer on_close = CLOSE_ON_EXIT)`
Creates a top-level application window (JFrame). **Rückgabe:** Window handle (atom).

```euphoria
include std/gui.e as gui
object res = gui:window("Euphoria", 600)
```

##### `procedure show(atom widget)`
Shows a window or component on screen.

```euphoria
include std/gui.e as gui
gui:show(handle)
```

##### `procedure hide(atom widget)`
Hides a window or component.

```euphoria
include std/gui.e as gui
gui:hide(handle)
```

##### `procedure close_window(atom widget)`
Destroys and disposes a window and releases its graphics resources.

```euphoria
include std/gui.e as gui
gui:close_window(handle)
```

##### `procedure pack(atom win)`
Resizes window to fit the preferred size and layout of its subcomponents.

```euphoria
include std/gui.e as gui
gui:pack(handle)
```

##### `function button(sequence text, integer on_click_rid = -1)`
Creates a button widget. **Rückgabe:** Button handle (atom).

```euphoria
include std/gui.e as gui
object res = gui:button("Euphorix")
```

##### `procedure on_click(atom widget, integer on_click_rid)`
Attaches an on-click action listener to a button or interactive component.

```euphoria
include std/gui.e as gui
gui:on_click(handle, routine_id("mein_handler"))
```

##### `function text_label(sequence text = "", integer align = ALIGN_LEFT)`
Creates a text label widget.

```euphoria
include std/gui.e as gui
object res = gui:text_label("", 1)
```

##### `function create_label(sequence text = "", integer align = ALIGN_LEFT)`
Öffentliche Funktion `create_label` aus `std/gui.e`.

```euphoria
include std/gui.e as gui
object res = gui:create_label("", 1)
```

##### `function text_field(sequence initial_text = "", integer columns = 20)`
Creates a single-line text input field.

```euphoria
include std/gui.e as gui
object res = gui:text_field("", 20)
```

##### `function text_area(sequence initial_text = "", integer rows = 10, integer cols = 30)`
Creates a multi-line text area.

```euphoria
include std/gui.e as gui
object res = gui:text_area("", 10)
```

##### `function scroll_pane(atom view_widget)`
Wraps a component in a scroll pane with horizontal and vertical scrollbars.

```euphoria
include std/gui.e as gui
object res = gui:scroll_pane(handle)
```

##### `function check_box(sequence text, integer checked = 0, integer on_change_rid = -1)`
Creates a checkbox.

```euphoria
include std/gui.e as gui
object res = gui:check_box("Euphorix")
```

##### `function radio_button(sequence text, integer selected = 0)`
Creates a radio button.

```euphoria
include std/gui.e as gui
object res = gui:radio_button("Euphorix")
```

##### `function combo_box(sequence items = {})`
Creates a dropdown selection combo box.

```euphoria
include std/gui.e as gui
object res = gui:combo_box({})
```

##### `function panel(integer layout_type = FLOW_LAYOUT, integer rows = 0, integer cols = 0, integer hgap = 0, integer vgap = 0)`
Creates an empty panel container.

```euphoria
include std/gui.e as gui
object res = gui:panel(1, 0)
```

##### `function progress_bar(integer min_val = 0, integer max_val = 100)`
Creates a progress bar.

```euphoria
include std/gui.e as gui
object res = gui:progress_bar(0, 100)
```

##### `function slider(integer min_val = 0, integer max_val = 100, integer init_val = 50)`
Creates a slider.

```euphoria
include std/gui.e as gui
object res = gui:slider(0, 100)
```

##### `procedure add(atom container, atom child, object constraint = 0)`
Adds a child component into a container (window, panel).

```euphoria
include std/gui.e as gui
gui:add(10.5, 10.5)
```

##### `procedure set_layout(atom container, integer layout_type, integer rows = 0, integer cols = 0, integer hgap = 0, integer vgap = 0)`
Sets the layout manager of a container.

```euphoria
include std/gui.e as gui
gui:set_layout(10.5, 1)
```

##### `procedure set_text(atom widget, sequence text)`
Sets the text of a widget (label, button, text field, text area).

```euphoria
include std/gui.e as gui
gui:set_text(handle, "Euphorix")
```

##### `function get_text(atom widget)`
Returns the text of a widget.

```euphoria
include std/gui.e as gui
object res = gui:get_text(handle)
```

##### `procedure set_value(atom widget, integer val)`
Sets the integer value of a widget (slider, progress bar).

```euphoria
include std/gui.e as gui
gui:set_value(handle, 10)
```

##### `function get_value(atom widget)`
Returns the integer value of a widget (slider, progress bar).

```euphoria
include std/gui.e as gui
object res = gui:get_value(handle)
```

##### `procedure set_padding(atom widget, integer top, integer left, integer bottom, integer right)`
Sets an empty border (padding) on a widget in pixels.

```euphoria
include std/gui.e as gui
gui:set_padding(handle, 1, 1, 1, 1)
```

##### `procedure set_font(atom widget, sequence name = "Ubuntu", integer size = 13, integer is_bold = 0)`
Sets the font of a widget.

```euphoria
include std/gui.e as gui
gui:set_font(handle)
```

##### `procedure set_enabled(atom widget, integer enabled)`
Enables or disables a component.

```euphoria
include std/gui.e as gui
gui:set_enabled(handle, 1)
```

##### `function is_selected(atom widget)`
Returns whether a checkbox or radio button is selected.

```euphoria
include std/gui.e as gui
object res = gui:is_selected(handle)
```

##### `procedure set_selected(atom widget, integer sel)`
Selects or deselects a checkbox or radio button.

```euphoria
include std/gui.e as gui
gui:set_selected(handle, 1)
```

##### `procedure msgbox(sequence title, sequence message, integer msg_type = MSG_INFO)`
Displays a modal informational/error message dialog.

```euphoria
include std/gui.e as gui
gui:msgbox("Euphorix Demo", "Euphorix")
```

##### `function input_box(sequence title, sequence message)`
Displays a modal text input dialog and returns the entered string (or "" on cancel).

```euphoria
include std/gui.e as gui
object res = gui:input_box("Euphorix Demo", "Euphorix")
```

##### `function confirm_box(sequence title, sequence message)`
Displays a modal YES/NO confirmation dialog. Returns 1 for YES, 0 for NO/Cancel.

```euphoria
include std/gui.e as gui
object res = gui:confirm_box("Euphorix Demo", "Euphorix")
```

##### `function file_dialog(sequence title = "Datei auswählen", integer is_save = 0, sequence cur_dir = "")`
Displays a native file selection dialog. **Rückgabe:** Absolute file path string, or "" if cancelled.

```euphoria
include std/gui.e as gui
object res = gui:file_dialog("Datei auswählen", 0)
```

##### `procedure wait_window(atom win)`
Blocks execution until the specified window is closed.

```euphoria
include std/gui.e as gui
gui:wait_window(handle)
```

### 2.2 Künstliche Intelligenz: MCP, RAG & LLM

#### `std/mcp.e`

**Model Context Protocol (MCP) Standard Library for Euphorix (std/mcp.e)** · Namespace: `mcp` · **Routinen:** 24 · Quelle: [std/mcp.e](eu_include/std/mcp.e)

Implements the Model Context Protocol (MCP) Specification (v2024-11-05). Provides fully native MCP Server and MCP Client capabilities for OpenEuphoria / Euphorix: MCP Server**:

##### `function server(sequence name, sequence version = "1.0.0", sequence description = "")`
Create a new MCP Server instance. Returns `server_id` integer handle.

```euphoria
include std/mcp.e as mcp
object res = mcp:server("Euphorix")
```

##### `procedure register_tool(integer srv_id, sequence name, sequence description, object params_spec, integer handler_rid)`
Register an executable Tool with the server.

```euphoria
include std/mcp.e as mcp
mcp:register_tool(handle, "Euphorix", "", {}, routine_id("mein_handler"))
```

##### `procedure register_resource(integer srv_id, sequence uri, sequence name, sequence mime_type, integer handler_rid, sequence description = "")`
Register a readable Resource with the server.

```euphoria
include std/mcp.e as mcp
mcp:register_resource(handle, {1, 2, 3}, "Euphorix", "", routine_id("mein_handler"))
```

##### `procedure register_prompt(integer srv_id, sequence name, sequence description, sequence args_spec, integer handler_rid)`
Register a reusable Prompt template with the server.

```euphoria
include std/mcp.e as mcp
mcp:register_prompt(handle, "Euphorix", "", {}, routine_id("mein_handler"))
```

##### `function arg(sequence args, sequence key, sequence default_val = "")`
Extract string argument from `args` key-value sequence.

```euphoria
include std/mcp.e as mcp
object res = mcp:arg({}, "status")
```

##### `function arg_num(sequence args, sequence key, atom default_val = 0)`
Extract numeric argument from `args` key-value sequence.

```euphoria
include std/mcp.e as mcp
object res = mcp:arg_num({}, "status")
```

##### `function arg_bool(sequence args, sequence key, integer default_val = 0)`
Extract boolean argument (0 or 1) from `args` key-value sequence.

```euphoria
include std/mcp.e as mcp
object res = mcp:arg_bool({}, "status")
```

##### `function tool_result(sequence text, integer is_error = 0)`
Construct a standardized MCP tool execution result.

```euphoria
include std/mcp.e as mcp
object res = mcp:tool_result("Euphorix")
```

##### `function tool_error(sequence error_message)`
Construct a standardized MCP tool error result.

```euphoria
include std/mcp.e as mcp
object res = mcp:tool_error("Euphorix")
```

##### `function tool_json_result(object data, integer is_error = 0)`
Construct an MCP tool result containing JSON data.

```euphoria
include std/mcp.e as mcp
object res = mcp:tool_json_result({})
```

##### `function resource_result(sequence uri, sequence mime_type, sequence text_content)`
Construct an MCP resource reading result.

```euphoria
include std/mcp.e as mcp
object res = mcp:resource_result({1, 2, 3}, "", "Euphorix")
```

##### `function prompt_result(sequence description, sequence messages_list)`
Construct an MCP prompt result.

```euphoria
include std/mcp.e as mcp
object res = mcp:prompt_result("", "Euphorix")
```

##### `function dispatch(integer srv_id, sequence json_str)`
Dispatch a raw JSON-RPC string against server `srv_id`. Returns formatted JSON-RPC response string (or `""` if message was a notification).

```euphoria
include std/mcp.e as mcp
object res = mcp:dispatch(handle, `{"name":"Euphorix","aktiv":true}`)
```

##### `procedure run_stdio(integer srv_id)`
Run the server on Standard Input / Output (`stdio`). This is the native standard transport for Claude Desktop, Antigravity, Cursor, and Roo Code. Runs until the client terminates the pipe (EOF on stdin).

```euphoria
include std/mcp.e as mcp
mcp:run_stdio(handle)
```

##### `function run_http(integer srv_id, integer port = 8095, sequence host = "0.0.0.0")`
Start an HTTP + SSE MCP Server listening on `host:port`. Returns `{1, srv_http_id}` on success, or `{0, err_msg}` on failure.

```euphoria
include std/mcp.e as mcp
object res = mcp:run_http(handle)
```

##### `procedure serve_http(integer srv_id, integer port = 8095, sequence host = "0.0.0.0")`
Run the HTTP MCP Server in a blocking loop (suitable for standalone server scripts).

```euphoria
include std/mcp.e as mcp
mcp:serve_http(handle)
```

##### `function client_stdio(sequence command)`
Create an MCP Client connected to a subprocess via Standard-I/O pipes.

```euphoria
include std/mcp.e as mcp
object res = mcp:client_stdio("")
```

##### `function client_http(sequence url)`
Create an MCP Client connected to a remote MCP Server via HTTP.

```euphoria
include std/mcp.e as mcp
object res = mcp:client_http("https://api.example.de/v1/status")
```

##### `function client_init(sequence client, sequence client_name = "Euphorix-MCP-Client", sequence client_version = "1.0.0")`
Perform the MCP handshake (`initialize` and `notifications/initialized`). Returns `{1, server_info, updated_client}` on success, or `{0, err_msg, client}` on failure.

```euphoria
include std/mcp.e as mcp
object res = mcp:client_init("")
```

##### `function client_list_tools(sequence client)`
Retrieve the list of available tools from the server. Returns `{1, tools_list, updated_client}`. Each tool is `{name, description, raw_tool_node}`.

```euphoria
include std/mcp.e as mcp
object res = mcp:client_list_tools("")
```

##### `function client_call_tool(sequence client, sequence tool_name, sequence args_pairs = {})`
Execute a Tool call on the server.

```euphoria
include std/mcp.e as mcp
object res = mcp:client_call_tool("", "Euphorix")
```

##### `function client_list_resources(sequence client)`
Retrieve the list of resources from the server. Returns `{1, resources_list, updated_client}`. Each resource is `{uri, name, mimeType, description}`.

```euphoria
include std/mcp.e as mcp
object res = mcp:client_list_resources("")
```

##### `function client_read_resource(sequence client, sequence uri)`
Read the content of a resource URI from the server. Returns `{1, text_content, mime_type, updated_client}`.

```euphoria
include std/mcp.e as mcp
object res = mcp:client_read_resource("", {1, 2, 3})
```

##### `procedure client_close(sequence client)`
Close the client and terminate any associated subprocess.

```euphoria
include std/mcp.e as mcp
mcp:client_close("")
```

#### `std/rag.e`

**Retrieval-Augmented Generation (RAG) Engine for Euphorix (std/rag.e)** · Namespace: `rag` · **Routinen:** 11 · Quelle: [std/rag.e](eu_include/std/rag.e)

Combines SQLite Full-Text Search (FTS5 / BM25) and Semantic Vector Embeddings (Cosine Similarity) with Large Language Models (std/llm.e) to generate grounded, fact-based answers with source citations. Features:

##### `function create_kb(sequence name = "default", object llm_client = {}, sequence storage = ":memory:")`
Create a new RAG Knowledge Base.

```euphoria
include std/rag.e as rag
object res = rag:create_kb("default", wert)
```

##### `procedure close_kb(sequence kb)`
Close the Knowledge Base database.

```euphoria
include std/rag.e as rag
rag:close_kb({1, 2, 3})
```

##### `function chunk_text(sequence text_str, integer max_chars = 500, integer overlap_chars = 60)`
Chunk text into overlapping segments respecting word boundaries.

```euphoria
include std/rag.e as rag
object res = rag:chunk_text("Euphorix")
```

##### `function add_document(sequence kb, sequence doc_id, sequence title, sequence content, sequence metadata = {}, integer max_chunk_chars = 450, integer overlap_chars = 50)`
Ingest and index a document into the Knowledge Base.

```euphoria
include std/rag.e as rag
object res = rag:add_document({1, 2, 3}, "elem_1", "Euphorix Demo", "Euphorix")
```

##### `function cosine_similarity(sequence a, sequence b)`
Öffentliche Funktion `cosine_similarity` aus `std/rag.e`.

```euphoria
include std/rag.e as rag
object res = rag:cosine_similarity({10, 20, 30}, {10, 20, 30})
```

##### `function retrieve(sequence kb, sequence query, integer top_k = 3, sequence mode = "hybrid")`
Retrieve the most relevant chunks for a user query.

```euphoria
include std/rag.e as rag
object res = rag:retrieve({1, 2, 3}, {1, 2, 3})
```

##### `function build_augmented_prompt(sequence query, sequence retrieved_chunks, sequence system_instructions = "")`
Construct the augmented RAG prompt combining retrieved knowledge with instructions.

```euphoria
include std/rag.e as rag
object res = rag:build_augmented_prompt({1, 2, 3}, 2)
```

##### `function ask(sequence kb, sequence query, sequence options = {})`
Ask a question against the Knowledge Base using Retrieval-Augmented Generation.

```euphoria
include std/rag.e as rag
object res = rag:ask({1, 2, 3}, {1, 2, 3})
```

##### `function answer(sequence rag_result)`
Extract the generated answer text from a RAG result.

```euphoria
include std/rag.e as rag
object res = rag:answer("")
```

##### `function sources(sequence rag_result)`
Extract the list of sources from a RAG result.

```euphoria
include std/rag.e as rag
object res = rag:sources("")
```

##### `function format_sources(sequence rag_result)`
Format sources into a readable markdown/text citation list.

```euphoria
include std/rag.e as rag
object res = rag:format_sources("")
```

#### `std/llm.e`

**Universal Large Language Model (LLM) Client for Euphorix (std/llm.e)** · Namespace: `llm` · **Routinen:** 4 · Quelle: [std/llm.e](eu_include/std/llm.e)

Connects Euphorix to local and cloud-based Large Language Models: Local LLMs**: Ollama (`http://localhost:11434`), llama.cpp server, vLLM Cloud LLMs**: OpenAI (GPT-4o, GPT-4o-mini), Anthropic Claude (Claude 3.5 Sonnet), Groq

##### `function client(integer provider = PROVIDER_MOCK, sequence options = {})`
Create an LLM client instance.

```euphoria
include std/llm.e as llm
object res = llm:client(handle, {})
```

##### `function chat(sequence cli, sequence messages, sequence options = {})`
Execute a chat completion request with an LLM.

```euphoria
include std/llm.e as llm
object res = llm:chat("", "Euphorix")
```

##### `function complete(sequence cli, sequence prompt, sequence system_prompt = "")`
Single-prompt text completion shortcut.

```euphoria
include std/llm.e as llm
object res = llm:complete("", "Euphorix")
```

##### `function embeddings(sequence cli, sequence text_str)`
Calculate vector embeddings for a given text string. Returns `{1, vector}` on success, or `{0, err_msg}` on failure.

```euphoria
include std/llm.e as llm
object res = llm:embeddings("", "Euphorix")
```

### 2.3 Finanz- & Steuer-Suite (finanz/*.e)

#### `finanz/finanz.e`

**finanz/finanz.e** · **Routinen:** 0 · Quelle: [finanz/finanz.e](eu_include/finanz/finanz.e)

Hauptmodul: finanz/finanz.e Vollständige Euphorix Finanzrechner Suite

*Dieses Modul exportiert Konstanten/Typen oder bündelt Submodule per `include` (keine eigenen Prozeduren/Funktionen).*

```euphoria
include finanz/finanz.e
-- Bindet alle 6 Finanzmodule (kredit, zins_anlage, steuern, gehalt, rente, wohnen_energie) gleichzeitig ein!
sequence kr = calc_kredit(50000.0, 60, 4.5, 1)
```

#### `finanz/kredit.e`

**finanz/kredit.e** · **Routinen:** 6 · Quelle: [finanz/kredit.e](eu_include/finanz/kredit.e)

Modul: finanz/kredit.e Euphorix Finanzrechner Suite: Kredite & Darlehen Kredite, Annuitäten, Restschuld, Dispo, Umschuldung, Leasing

##### `function format_waehrung(atom betrag)`
Formatierungshilfe

```euphoria
include finanz/kredit.e
object res = format_waehrung(50000.0)
```

##### `function calc_kredit(atom kreditsumme, atom laufzeit_monate, atom zinssatz_prozent, integer art = 1)`
1. Kreditrechner (kreditrechner.html) art: 1 = Sparkassenformel (nominal), 2 = Effektivzinsformel

```euphoria
include finanz/finanz.e
sequence kr = calc_kredit(50000.0, 60, 4.5, 1)
printf(1, "Rate: %s | Zinsen: %s\n", {format_waehrung(kr[1]), format_waehrung(kr[3])})
```

##### `function calc_hypothek(atom darlehen, atom sollzins_prozent, atom anfaengliche_tilgung_prozent, integer zinsbindung_jahre)`
2. Hypothekenrechner / Baufinanzierung (hypothek.html) Berechnet Monatsrate, Zins/Tilgung im 1. Jahr und Restschuld nach Zinsbindung

```euphoria
include finanz/finanz.e
sequence hyp = calc_hypothek(300000.0, 3.8, 2.0, 10)
printf(1, "Monatsrate: %.2f € | Restschuld nach 10 J.: %.2f €\n", {hyp[1], hyp[2]})
```

##### `function calc_dispo(atom betrag, atom zinssatz_prozent, integer tage)`
3. Dispokreditrechner (dispokredit.html) Deutsche Zinsmethode (30/360 Tage)

```euphoria
include finanz/kredit.e
object res = calc_dispo(50000.0, 4.5, 30)
```

##### `function calc_umschuldung(atom restbetrag, atom restlaufzeit_monate, atom alt_zins_prozent, atom neu_zins_prozent)`
4. Umschuldungsrechner (umschuldungsrechner.html) Vergleich Altkredit vs Neukredit mit Zinsersparnis

```euphoria
include finanz/kredit.e
object res = calc_umschuldung(50000.0, 60, 4.5, 4.5)
```

##### `function calc_leasing(atom kaufpreis, atom anzahlung, atom restwert, atom laufzeit_monate, atom jahreszins_prozent)`
5. Leasingrechner (leasingrechner.html) Berechnung der monatlichen Leasingrate aus Anschaffungspreis, Anzahlung, Restwert und Zins

```euphoria
include finanz/kredit.e
object res = calc_leasing(10000.0, 10000.0, 10000.0, 60, 4.5)
```

#### `finanz/zins_anlage.e`

**finanz/zins_anlage.e** · **Routinen:** 5 · Quelle: [finanz/zins_anlage.e](eu_include/finanz/zins_anlage.e)

Modul: finanz/zins_anlage.e Euphorix Finanzrechner Suite: Zinsen & Geldanlage Zinseszins, Sparplan, Barwert, Inflation, Rendite, Frugalismus

##### `function calc_barwert(atom zukuenftige_zahlung, atom laufzeit_jahre, atom inflationsrate_prozent)`
1. Barwertrechner (barwertrechner.html) Kn = r * (1 / (1 + i)^n)

```euphoria
include finanz/zins_anlage.e
object res = calc_barwert(10.5, 2026, 4.5)
```

##### `function calc_inflation(atom startbetrag, atom jahre, atom inflationsrate_prozent)`
2. Inflationsrechner (inflationsrechner.html) Kaufkraftverlust und zukünftiger Preis

```euphoria
include finanz/zins_anlage.e
object res = calc_inflation(50000.0, 2026, 4.5)
```

##### `function calc_zinseszins(atom anfangskapital, atom jahreszins_prozent, atom laufzeit_jahre)`
3. Zins- und Zinseszinsrechner (zinsrechner.html)

```euphoria
include finanz/zins_anlage.e
object res = calc_zinseszins(50000.0, 4.5, 2026)
```

##### `function calc_sparen(atom anfangskapital, atom monatsrate, atom jahreszins_prozent, integer jahre, atom steuersatz_prozent = 0.0, atom freibetrag = 1000.0)`
4. Sparrechner mit Monatsrate & Abgeltungsteuer (sparrechner.html)

```euphoria
include finanz/finanz.e
sequence sp = calc_sparen(10000.0, 250.0, 5.0, 15)
printf(1, "Endkapital: %.2f € | Zinsgewinn: %.2f €\n", {sp[1], sp[3]})
```

##### `function calc_frugalist(atom monatlicher_bedarf, integer auszahl_jahre, integer spar_jahre, atom zins_sparen, atom zins_auszahlung)`
5. Frugalisten-Rechner / Entnahmephase (frugalisten-rechner.html) Ermittelt nötiges Ersparniskapital und monatliche Sparrate bis zum Renteneintritt

```euphoria
include finanz/zins_anlage.e
object res = calc_frugalist(60, 2026, 2026, 4.5, 4.5)
```

#### `finanz/steuern.e`

**finanz/steuern.e** · **Routinen:** 7 · Quelle: [finanz/steuern.e](eu_include/finanz/steuern.e)

Modul: finanz/steuern.e Euphorix Finanzrechner Suite: Steuern & Abgaben ESt 2025/2026/2027 (§ 32a EStG), Soli, KiSt, Abfindung (§ 34), Firmenwagen,

##### `function calc_grundtarif(atom zve, integer jahr = 2026)`
1. Einkommensteuertarif (§ 32a EStG) für Jahre 2025, 2026, 2027

```euphoria
include finanz/steuern.e
object res = calc_grundtarif(50000.0)
```

##### `function calc_soli(atom steuer, integer jahr = 2026, integer split = 1)`
2. Solidaritätszuschlag mit Freigrenze und Milderungszone

```euphoria
include finanz/steuern.e
object res = calc_soli(10.5)
```

##### `function calc_einkommensteuer(atom zve, integer split = 1, atom kirchensteuer_satz = 0.0, integer jahr = 2026)`
3. Komplette Einkommensteuerberechnung

```euphoria
include finanz/finanz.e
sequence est = calc_einkommensteuer(65000.0, 1, 9.0, 2026)
printf(1, "ESt: %.2f € | Soli: %.2f € | KiSt: %.2f € | Gesamt: %.2f €\n", est[1..4])
```

##### `function calc_abfindung(atom normales_zve, atom abfindungssumme, integer split = 1, integer jahr = 2026)`
4. Abfindungsrechner / Fünftelregelung § 34 EStG

```euphoria
include finanz/finanz.e
sequence abf = calc_abfindung(50000.0, 30000.0, 1, 2026)
printf(1, "Steuerersparnis § 34: %.2f €\n", {abf[4]})
```

##### `function calc_firmenwagen(atom bruttolistenpreis, atom entfernung_km, atom elektro_faktor = 1.0)`
5. Firmenwagenrechner / Geldwerter Vorteil (firmenwagenrechner.html) 1%-Regelung + 0,03% pro Entfernungskilometer Wohnung-Arbeitsstätte

```euphoria
include finanz/steuern.e
object res = calc_firmenwagen({}, 10.5)
```

##### `function calc_grunderwerbsteuer(atom kaufpreis, atom steuersatz_prozent)`
6. Grunderwerbsteuer (grunderwerbsteuer.html)

```euphoria
include finanz/steuern.e
object res = calc_grunderwerbsteuer(10000.0, 4.5)
```

##### `function calc_gewerbesteuer(atom gewerbeertrag, atom hebesatz_prozent, integer ist_juristische_person = 0)`
7. Gewerbesteuerrechner (gewerbesteuerrechner.html)

```euphoria
include finanz/steuern.e
object res = calc_gewerbesteuer(10.5, 4.5)
```

#### `finanz/gehalt.e`

**finanz/gehalt.e** · **Routinen:** 6 · Quelle: [finanz/gehalt.e](eu_include/finanz/gehalt.e)

Modul: finanz/gehalt.e Euphorix Finanzrechner Suite: Gehalt & Lohn Gehalt, Stundenlohn, Teilzeit, Minijob/Gleitzone, Pendlerpauschale, Fahrradleasing

##### `function calc_stundenlohn(atom monatsgehalt, atom wochenstunden)`
1. Stundenlohnrechner (stundenlohnrechner.html) Gesetzliche Formel: Monatsgehalt = Wochenstunden * 13 / 3 * Stundenlohn = Stunden * 4.33333 * Stundenlohn

```euphoria
include finanz/gehalt.e
object res = calc_stundenlohn(50000.0, 10.5)
```

##### `function calc_monatsgehalt(atom stundenlohn, atom wochenstunden)`
Öffentliche Funktion `calc_monatsgehalt` aus `finanz/gehalt.e`.

```euphoria
include finanz/gehalt.e
object res = calc_monatsgehalt(50000.0, 10.5)
```

##### `function calc_teilzeit(atom vollzeit_gehalt, atom vollzeit_stunden, atom teilzeit_stunden)`
2. Teilzeitrechner (teilzeitrechner.html)

```euphoria
include finanz/gehalt.e
object res = calc_teilzeit(50000.0, 10.5, 10.5)
```

##### `function calc_uebergangsbereich(atom brutto, atom faktor_f = 0.6865)`
3. Minijob und Übergangsbereich / Gleitzone (minijob.html, gleitzonenrechner.html) Minijob-Grenze: 538 € (bzw. 556 € ab 2025/2026 je nach Mindestlohn) Übergangsbereich bis 2.000 € mit Faktor F

```euphoria
include finanz/gehalt.e
object res = calc_uebergangsbereich(50000.0)
```

##### `function calc_pendlerpauschale(atom einfache_entfernung_km, integer arbeitstage = 220)`
4. Pendlerpauschale (pendlerpauschale.html) 30 Cent für die ersten 20 km, 38 Cent ab dem 21. km

```euphoria
include finanz/gehalt.e
object res = calc_pendlerpauschale(10.5)
```

##### `function calc_fahrradleasing(atom uvp_fahrrad, atom monatsrate_leasing, atom steuersatz_prozent = 35.0)`
5. Fahrradleasing / Dienstrad (fahrradleasing.html) Gehaltsumwandlung: Leasingrate wird vom Brutto abgezogen, 0.25% des UVP geldwerter Vorteil

```euphoria
include finanz/gehalt.e
object res = calc_fahrradleasing(10.5, 4.5)
```

#### `finanz/rente.e`

**finanz/rente.e** · **Routinen:** 4 · Quelle: [finanz/rente.e](eu_include/finanz/rente.e)

Modul: finanz/rente.e Euphorix Finanzrechner Suite: Rente & Altersvorsorge Gesetzliche Rente, Rentenwert, Vorzeitiger Ruhestand/Abschläge, Rentenbesteuerung,

##### `function calc_rente(atom entgeltpunkte, atom zugangsfaktor = 1.0, atom rentenartfaktor = 1.0, atom rentenwert = RENTENWERT_AKTUELL)`
1. Gesetzlicher Rentenrechner (rentenrechner.html) Formel: Monatsrente = EP * ZF * RAF * aRW

```euphoria
include finanz/finanz.e
sequence r = calc_rente(45.0, 1.0, 1.0, 39.32)
printf(1, "Brutto: %.2f € | Netto: %.2f €\n", {r[1], r[3]})
```

##### `function calc_rentenabschlag(atom entgeltpunkte, integer monate_vorzeitig)`
2. Rente mit Abschlägen / Vorzeitiger Eintritt (rente_mit_63.html, rentenverlust.html) 0,3 % Abschlag pro vorzeitigem Monat (max. 14,4 % bei 48 Monaten)

```euphoria
include finanz/rente.e
object res = calc_rentenabschlag(2, 60)
```

##### `function calc_rentensteuer_anteil(integer renteneintritt_jahr)`
3. Rentenbesteuerung (rentenbesteuerung.html) Besteuerungsanteil nach Renteneintrittsjahr

```euphoria
include finanz/rente.e
object res = calc_rentensteuer_anteil(2026)
```

##### `function calc_buergergeld(integer anzahl_erwachsene, integer anzahl_kinder, atom kosten_unterkunft_kalt, atom heizkosten)`
4. Bürgergeld / Grundsicherung (buergergeld.html, grundsicherung.html) Regelbedarfsstufen: Alleinstehend (563 €), Partner (506 €), Kind bis 5 (357 €), 6-13 (390 €), 14-17 (471 €)

```euphoria
include finanz/rente.e
object res = calc_buergergeld(1, 1, 10.5, 10.5)
```

#### `finanz/wohnen_energie.e`

**finanz/wohnen_energie.e** · **Routinen:** 4 · Quelle: [finanz/wohnen_energie.e](eu_include/finanz/wohnen_energie.e)

Modul: finanz/wohnen_energie.e Euphorix Finanzrechner Suite: Wohnen & Energie Wärmepumpe, Solaranlage / PV, Stromkosten, Mieten vs. Kaufen

##### `function calc_waermepumpe(atom gas_oel_verbrauch_kwh, atom brennstoffpreis_cent, atom strompreis_cent, atom jaz, atom anschaffungspreis, atom foerderung_prozent)`
1. Wärmepumpen-Rechner (waermepumpe.html) Vergleich bisherige Heizkosten (Gas/Öl) mit Wärmepumpe (JAZ, Strompreis, Ersparnis, Amortisation)

```euphoria
include finanz/finanz.e
sequence wp = calc_waermepumpe(20000.0, 11.5, 30.0, 3.8, 28000.0, 50.0)
printf(1, "Ersparnis/Jahr: %.2f € | Amortisation: %.1f Jahre\n", {wp[5], wp[6]})
```

##### `function calc_photovoltaik(atom kwp_leistung, atom sonnenstunden_jahr, atom strompreis_cent, atom einspeise_cent, atom eigenverbrauch_prozent)`
2. Solaranlagen- & Photovoltaik-Rechner (solarrechner.html) Berechnung Jahresertrag, Eigenverbrauchsersparnis, Einspeisevergütung

```euphoria
include finanz/wohnen_energie.e
object res = calc_photovoltaik(10.5, 2026, "Euphorix", 10.5, {})
```

##### `function calc_stromkosten(atom kwh_jahr, atom arbeitspreis_cent, atom grundpreis_euro_monat)`
3. Stromkostenrechner (stromkostenrechner.html)

```euphoria
include finanz/wohnen_energie.e
object res = calc_stromkosten(2026, 50000.0, 50000.0)
```

##### `function calc_mieten_kaufen(atom kaltmiete, atom mietsteigerung_prozent, atom kaufpreis, atom kaufnebenkosten_prozent, integer jahre)`
4. Mieten oder Kaufen (mieten-oder-kaufen.html)

```euphoria
include finanz/wohnen_energie.e
object res = calc_mieten_kaufen(10.5, 4.5, 10000.0, handle, 2026)
```

### 2.4 Datenbanken & Dokumentenformate

#### `std/sqlite.e`

**SQLite Database Engine (std/sqlite.e)** · Namespace: `sqlite` · **Routinen:** 15 · Quelle: [std/sqlite.e](eu_include/std/sqlite.e)

Powered by embedded SQLite JDBC within the runtime (zero external dependencies). Supports `:memory:` and file databases, parameterized queries (`?`), transactions, and direct JSON-compatible associative row objects (`query_assoc`).

##### `function is_null(object val)`
Return `1` if `val` represents an SQL `NULL` value.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:is_null(10)
```

##### `function open(sequence path = ":memory:")`
Open an SQLite database file (or `":memory:"` by default). Returns `db_id (> 0)` on success, or `-1` on error.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:open(":memory:")
```

##### `function close(integer db_id)`
Close an open SQLite database connection.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:close(handle)
```

##### `function exec(integer db_id, sequence sql, sequence params = {})`
Execute DDL/DML SQL statement(s) (`CREATE TABLE`, `INSERT`, `UPDATE`, `DELETE`) with optional `?` parameter bindings. Returns `1` on success, `0` on error.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:exec(handle, "SELECT * FROM kunden WHERE aktiv = 1")
```

##### `function query_raw(integer db_id, sequence sql, sequence params = {})`
Execute a `SELECT` query and return `{ok, column_names, rows}`.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:query_raw(handle, "SELECT * FROM kunden WHERE aktiv = 1")
```

##### `function query(integer db_id, sequence sql, sequence params = {})`
Execute a `SELECT` query and return the list of rows `{ {col1, col2, ...}, ... }`.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:query(handle, "SELECT * FROM kunden WHERE aktiv = 1")
```

##### `function query_one(integer db_id, sequence sql, sequence params = {}, object default_val = {})`
Execute a `SELECT` query and return the first row, or `default_val` if empty.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:query_one(handle, "SELECT * FROM kunden WHERE aktiv = 1")
```

##### `function query_value(integer db_id, sequence sql, sequence params = {}, object default_val = 0)`
Execute a `SELECT` query and return the single scalar value of the first column of the first row (e.g. `SELECT COUNT(*) FROM users`), or `default_val` if no row is returned.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:query_value(handle, "SELECT * FROM kunden WHERE aktiv = 1")
```

##### `function query_assoc(integer db_id, sequence sql, sequence params = {})`
Execute a `SELECT` query and return a list of JSON-compatible associative objects (`json:JSON_OBJECT`), allowing access via `json:get(row, "col_name")` or direct serialization via `json:stringify(rows)`.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:query_assoc(handle, "SELECT * FROM kunden WHERE aktiv = 1")
```

##### `function last_insert_id(integer db_id)`
Return the `ROWID` of the most recent successful `INSERT` on `db_id`.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:last_insert_id(handle)
```

##### `function changes(integer db_id)`
Return the number of rows modified, inserted, or deleted by the most recent statement.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:changes(handle)
```

##### `function errmsg(integer db_id = 0)`
Return the last SQLite error message string.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:errmsg(0)
```

##### `function begin(integer db_id)`
Transaction helpers: `begin(db)`, `commit(db)`, `rollback(db)`.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:begin(handle)
```

##### `function commit(integer db_id)`
Öffentliche Funktion `commit` aus `std/sqlite.e`.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:commit(handle)
```

##### `function rollback(integer db_id)`
Öffentliche Funktion `rollback` aus `std/sqlite.e`.

```euphoria
include std/sqlite.e as sqlite
object res = sqlite:rollback(handle)
```

#### `std/pgsql.e`

**PostgreSQL Client Engine (std/pgsql.e)** · Namespace: `pgsql` · **Routinen:** 19 · Quelle: [std/pgsql.e](eu_include/std/pgsql.e)

Powered by the Java PostgreSQL engine & JDBC driver, providing a uniform API with `std/sqlite.e`: Supports both PostgreSQL `$1, $2` and SQLite-style `?` placeholders in `params`.

##### `function is_available()`
Return `1` if PostgreSQL support is available in the runtime, `0` otherwise.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:is_available()
```

##### `function is_null(object val)`
Return `1` if `val` represents an SQL `NULL` value.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:is_null(10)
```

##### `function open(sequence conninfo = "")`
Connect to a PostgreSQL server using a connection string or URI (e.g. `"host=127.0.0.1 port=5432 dbname=mydb user=postgres password=secret"` or `"postgresql://user:pass@127.0.0.1:5432/mydb"`). Returns `db_id (> 0)` on success, or `0` on failure (check `pgsql:errmsg()`).

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:open("")
```

##### `function connect(sequence conninfo = "")`
Alias for `pgsql:open(conninfo)`.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:connect("")
```

##### `function close(integer db_id)`
Close an open PostgreSQL connection.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:close(handle)
```

##### `function exec(integer db_id, sequence sql, sequence params = {})`
Execute DDL/DML SQL statement(s) (`CREATE TABLE`, `INSERT`, `UPDATE`, `DELETE`) with optional `$1, $2` or `?` parameter bindings. Returns `1` on success, `0` on error.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:exec(handle, "SELECT * FROM kunden WHERE aktiv = 1")
```

##### `function query_raw(integer db_id, sequence sql, sequence params = {})`
Execute a `SELECT` (or `INSERT ... RETURNING`) query and return `{ok, column_names, rows}`.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:query_raw(handle, "SELECT * FROM kunden WHERE aktiv = 1")
```

##### `function query(integer db_id, sequence sql, sequence params = {})`
Execute a `SELECT` (or `RETURNING`) query and return the list of rows `{ {col1, col2, ...}, ... }`.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:query(handle, "SELECT * FROM kunden WHERE aktiv = 1")
```

##### `function query_one(integer db_id, sequence sql, sequence params = {}, object default_val = {})`
Execute a `SELECT` query and return the first row, or `default_val` if empty.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:query_one(handle, "SELECT * FROM kunden WHERE aktiv = 1")
```

##### `function query_value(integer db_id, sequence sql, sequence params = {}, object default_val = 0)`
Execute a `SELECT` query and return the single scalar value of the first column of the first row (e.g. `SELECT COUNT(*) FROM users` or `INSERT ... RETURNING id`), or `default_val` if no row is returned.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:query_value(handle, "SELECT * FROM kunden WHERE aktiv = 1")
```

##### `function query_assoc(integer db_id, sequence sql, sequence params = {})`
Execute a `SELECT` query and return a list of JSON-compatible associative objects (`json:JSON_OBJECT`), allowing access via `json:get(row, "col_name")` or direct serialization via `json:stringify(json:array(rows))`.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:query_assoc(handle, "SELECT * FROM kunden WHERE aktiv = 1")
```

##### `function changes(integer db_id)`
Return the number of rows affected (`INSERT`, `UPDATE`, `DELETE`) by the most recent statement.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:changes(handle)
```

##### `function server_version(integer db_id)`
Return the PostgreSQL server version integer (e.g. `160004` for PostgreSQL 16.4).

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:server_version(handle)
```

##### `function errmsg(integer db_id = 0)`
Return the last PostgreSQL error message string.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:errmsg(0)
```

##### `function escape_literal(integer db_id, sequence val)`
Safely escape a string literal (`'...'`) using `PQescapeLiteral`.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:escape_literal(handle, {10, 20, 30})
```

##### `function escape_identifier(integer db_id, sequence ident)`
Safely escape an SQL identifier (`"..."`, e.g. table or column name) using `PQescapeIdentifier`.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:escape_identifier(handle, "elem_1")
```

##### `function begin(integer db_id)`
Transaction helpers: `begin(db)`, `commit(db)`, `rollback(db)`.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:begin(handle)
```

##### `function commit(integer db_id)`
Öffentliche Funktion `commit` aus `std/pgsql.e`.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:commit(handle)
```

##### `function rollback(integer db_id)`
Öffentliche Funktion `rollback` aus `std/pgsql.e`.

```euphoria
include std/pgsql.e as pgsql
object res = pgsql:rollback(handle)
```

#### `std/eds.e`

**Euphoria Database (EDS)** · Namespace: `eds` · **Routinen:** 30 · Quelle: [std/eds.e](eu_include/std/eds.e)

##### `function db_get_errors(integer clearing = 1)`
Fetches the most recent set of errors recorded by the library. **Rückgabe:** A **sequence**, each element is a set of four fields. # Error Code. # Error Text. # Name of library routine that recorded the error. # Parameters passed to that routine.

```euphoria
include std/eds.e as eds
db_replace_data(recno, new_data)
errs = db_get_errors()
if length(errs) != 0 then
    display_errors(errs)
    abort(1)
end if
```

##### `procedure db_dump(object file_id, integer low_level_too = 0)`
Prints the current database in readable form to file `fn`.

```euphoria
include std/eds.e as eds
if db_open("mydata", DB_LOCK_SHARED) != DB_OK then
    puts(2, "Couldn't open the database!\n")
    abort(1)
end if
fn = open("db.txt", "w")
db_dump(fn) -- Simple output
db_dump("lowlvl_db.txt", 1) -- Full low-level dump created.
```

##### `procedure check_free_list()`
Detects corruption of the free list in a Euphoria database.

```euphoria
include std/eds.e as eds
eds:check_free_list()
```

##### `function db_connect(sequence dbalias, sequence path="", sequence dboptions = {})`
Defines a symbolic name for a database and its default attributes. **Rückgabe:** An **integer**, status code, either `DB_OK` if creation successful or anything else on an error.

```euphoria
include std/eds.e as eds
db_connect("myDB", "/usr/data/myapp/customer.edb", {{LOCK_METHOD,DB_LOCK_NO},
                                                            {INIT_TABLES,1}})
db_open("myDB")
```

##### `function db_create(sequence path, integer lock_method = DB_LOCK_NO, integer init_tables = DEF_INIT_TABLES, integer init_free = DEF_INIT_FREE)`
Creates a new database given a file path and a lock method. **Rückgabe:** An **integer**, status code, either `DB_OK` if creation successful or anything else on an error.

```euphoria
include std/eds.e as eds
if db_create("mydata", DB_LOCK_NO) != DB_OK then
    puts(2, "Couldn't create the database!\n")
    abort(1)
end if
```

##### `function db_open(sequence path, integer lock_method = DB_LOCK_NO)`
Opens an existing Euphoria database. **Rückgabe:** An **integer**, status code, either `DB_OK` if creation successful or anything else on an error. The return codes are~:

```euphoria
include std/eds.e as eds
public constant
    DB_OK = 0          -- success
    DB_OPEN_FAIL = -1  -- could not open the file
    DB_LOCK_FAIL = -3  -- could not lock the file in the
                       -- manner requested
```

##### `function db_select(sequence path, integer lock_method = -1)`
Chooses a new, already open, database to be the current database. **Rückgabe:** An **integer**, `DB_OK` on success or an error code.

```euphoria
include std/eds.e as eds
if db_select("employees") != DB_OK then
    puts(2, "Could not select employees database\n")
end if
```

##### `procedure db_close()`
Unlocks and closes the current database.

```euphoria
include std/eds.e as eds
eds:db_close()
```

##### `function db_select_table(sequence name)`
**Rückgabe:** An **integer**, either `DB_OK` on success or `DB_OPEN_FAIL` otherwise.

```euphoria
include std/eds.e as eds
if db_select_table("salary") != DB_OK then
    puts(2, "Couldn't find salary table!\n")
    abort(1)
end if
```

##### `function db_current_table()`
Gets the name of currently selected table. **Rückgabe:** A **sequence**, the name of the current table. An empty string means that no table is currently selected.

```euphoria
include std/eds.e as eds
s = db_current_table()
```

##### `function db_create_table(sequence name, integer init_records = DEF_INIT_RECORDS)`
Creates a new table within the current database. **Rückgabe:** An **integer**, either `DB_OK` on success or `DB_EXISTS_ALREADY` on failure.

```euphoria
include std/eds.e as eds
if db_create_table("my_new_table") != DB_OK then
    puts(2, "Could not create my_new_table!\n")
end if
```

##### `procedure db_delete_table(sequence name)`
Deletes a table in the current database.

```euphoria
include std/eds.e as eds
eds:db_delete_table("Euphorix")
```

##### `procedure db_clear_table(sequence name, integer init_records = DEF_INIT_RECORDS)`
Clears a table of all its records, in the current database.

```euphoria
include std/eds.e as eds
eds:db_clear_table("Euphorix")
```

##### `procedure db_rename_table(sequence name, sequence new_name)`
Renames a table in the current database.

```euphoria
include std/eds.e as eds
eds:db_rename_table("Euphorix", "Euphorix")
```

##### `function db_table_list()`
Lists all tables in the current database. **Rückgabe:** A **sequence**, of all the table names in the current database. Each element of this sequence is a sequence, the name of a table.

```euphoria
include std/eds.e as eds
sequence names = db_table_list()
for i = 1 to length(names) do
    puts(1, names[i] & '\n')
end for
```

##### `function db_find_key(object key, object table_name=current_table_name)`
Finds the record in the current table with supplied key. **Rückgabe:** An **integer**, either greater or less than zero: * If above zero, the record identified by `key` was found on the current table, and the returned integer is its record number. * If less than zero, the record was not found. The returned integer is the opposite of what the record number would have been, had the record been found. * If equal to zero, an error occured.

```euphoria
include std/eds.e as eds
rec_num = db_find_key("Millennium")
if rec_num > 0 then
    ? db_record_key(rec_num)
    ? db_record_data(rec_num)
else
    puts(2, "Not found, but if you insert it,\n")

    printf(2, "it will be #%d\n", -rec_num)
end if
```

##### `function db_insert(object key, object data, object table_name=current_table_name)`
Inserts a new record into the current table. **Rückgabe:** An **integer**, either `DB_OK` on success or an error code on failure.

```euphoria
include std/eds.e as eds
if db_insert("Smith", {"Peter", 100, 34.5}) != DB_OK then
    puts(2, "insert failed!\n")
end if
```

##### `procedure db_delete_record(integer key_location, object table_name=current_table_name)`
Deletes record number `key_location` from the current table.

```euphoria
include std/eds.e as eds
db_delete_record(55)
```

##### `procedure db_replace_data(integer key_location, object data, object table_name=current_table_name)`
Replaces, the current table, the data portion of a record  with new data.

```euphoria
include std/eds.e as eds
db_replace_data(67, {"Peter", 150, 34.5})
```

##### `function db_table_size(object table_name=current_table_name)`
Gets the size (number of records) of the default table.

```euphoria
include std/eds.e as eds
-- look at all records in the current table
for i = 1 to db_table_size() do
    if db_record_key(i) = 0 then
    	puts(1, "0 key found\n")
    	exit
    end if
end for
```

##### `function db_record_data(integer key_location, object table_name=current_table_name)`
Returns the data in a record queried by position. **Rückgabe:** An **object**, the data portion of requested record. Note: This function calls `fatal` and returns a value of `-1` if an error prevented the correct data being returned.

```euphoria
include std/eds.e as eds
puts(1, "The 6th record has data value: ")
? db_record_data(6)
```

##### `function db_fetch_record(object key, object table_name=current_table_name)`
Returns the data for the record with supplied key. **Rückgabe:** An **integer**, * If less than zero, the record was not found. The returned integer is the opposite of what the record number would have been, had the record been found. * If equal to zero, an error occured. A sequence, the data for the record.

```euphoria
include std/eds.e as eds
printf(1, "The record['%s'] has data value:\n", {"foo"})
? db_fetch_record("foo")
```

##### `function db_record_key(integer key_location, object table_name=current_table_name)`
Returns the key of a record given an index.

```euphoria
include std/eds.e as eds
puts(1, "The 6th record has key value: ")
? db_record_key(6)
```

##### `function db_compress()`
Compresses the current database. **Rückgabe:** An **integer**, either DB_OK on success or an error code on failure.

```euphoria
include std/eds.e as eds
if db_compress() != DB_OK then
    puts(2, "compress failed!\n")
end if
```

##### `function db_current()`
Gets name of currently selected database. **Rückgabe:** A **sequence**, the name of the current database. An empty string means that no database is currently selected.

```euphoria
include std/eds.e as eds
s = db_current_database()
```

##### `procedure db_cache_clear()`
Forces the database index cache to be cleared.

```euphoria
include std/eds.e as eds
db_cache_clear() -- Clear the cache.
```

##### `function db_set_caching(atom new_setting)`
Sets the key cache behavior. **Rückgabe:** An **integer**, the previous setting of the option.

```euphoria
include std/eds.e as eds
x = db_set_caching(0) -- Turn off key caching.
```

##### `procedure db_replace_recid(integer recid, object data)`
Replaces, in the current database, the data portion of a record with new data.

```euphoria
include std/eds.e as eds
rid = db_get_recid("Peter")
rec = db_record_recid(rid)
rec[2][3] *= 1.10
db_replace_recid(rid, rec[2])
```

##### `function db_record_recid(integer recid)`
Returns the key and data in a record queried by `recid`. **Rückgabe:** An **sequence**, the first element is the key and the second element is the data portion of requested record.

```euphoria
include std/eds.e as eds
rid = db_get_recid("SomeKey")
? db_record_recid(rid)
```

##### `function db_get_recid(object key, object table_name=current_table_name)`
Returns the unique record identifier (`recid`) value for the record. **Rückgabe:** An **atom**, either greater or equal to zero: * If above zero, it is a `recid`. * If less than zero, the record wasn't found. * If equal to zero, an error occured.

```euphoria
include std/eds.e as eds
rec_num = db_get_recid("Millennium")
if rec_num > 0 then
    ? db_record_recid(rec_num) -- fetch key and data.
else
    puts(2, "Not found\n")
end if
```

#### `std/jsondb.e`

**Embedded JSON Document Database with Indexing & Schema Filtering (std/jsondb.e)** · Namespace: `jsondb` · **Routinen:** 19 · Quelle: [std/jsondb.e](eu_include/std/jsondb.e)

Provides a high-performance, embedded JSON document store built directly on top of the Euphoria Database System (std/eds.e), JSON parser (std/json.e), and JSON-Schema Draft 2020-12 validator (std/json_schema.e).

##### `function is_db(object o)`
Öffentliche Funktion `is_db` aus `std/jsondb.e`.

```euphoria
include std/jsondb.e as jsondb
object res = jsondb:is_db(wert)
```

##### `function create_db(sequence filepath)`
Create a new JSON database file. Returns `{1, db_handle}` on success, or `{0, error_message}` on failure.

```euphoria
include std/jsondb.e as jdb
object db = jdb:create_db("app.jdb")
jdb:create_collection(db, "kunden")
jdb:close_db(db)
```

##### `function open_db(sequence filepath)`
Open an existing JSON database file. Returns `{1, db_handle}` on success, or `{0, error_message}` on failure.

```euphoria
include std/jsondb.e as jsondb
object res = jsondb:open_db("daten.json")
```

##### `function select_db(object db_or_path)`
Switch the active database to the given handle or file path.

```euphoria
include std/jsondb.e as jsondb
object res = jsondb:select_db("daten.json")
```

##### `procedure close_db(object db = {})`
Close a specific JSON database by handle, or close the currently active database.

```euphoria
include std/jsondb.e as jsondb
jsondb:close_db(handle)
```

##### `function create_collection(object db_or_col, object col_or_schema = {}, object schema_or_str = {})`
Create a new document collection with optional JSON-Schema enforcement. Supports both `create_collection(db, "name", schema)` and `create_collection("name", schema)`.

```euphoria
include std/jsondb.e as jsondb
object res = jsondb:create_collection("kunden")
```

##### `function set_collection_schema(object db_or_col, object col_or_schema, object schema_or_str = {})`
Set or update the JSON-Schema for a collection.

```euphoria
include std/jsondb.e as jsondb
object res = jsondb:set_collection_schema("kunden", `{"name":"Euphorix","aktiv":true}`)
```

##### `function list_collections(object db = {})`
Return a list of all collections in the database.

```euphoria
include std/jsondb.e as jsondb
object res = jsondb:list_collections(handle)
```

##### `function create_index(object db_or_col, sequence col_or_field, sequence field_path = "")`
Create a secondary index on a field path (e.g. `"email"`, `"adresse.stadt"`, `"status"`). Automatically backfills the index with all existing documents in the collection.

```euphoria
include std/jsondb.e as jsondb
object res = jsondb:create_index("kunden", "kunden")
```

##### `function list_indexes(object db_or_col, sequence col_name = "")`
List all registered secondary indexes for a collection.

```euphoria
include std/jsondb.e as jsondb
object res = jsondb:list_indexes("kunden")
```

##### `function insert(object db_or_col, object col_or_doc, object doc_or_id = {}, object custom_id = {})`
Insert a new JSON document into a collection. Validates against the collection schema if defined and updates all secondary indexes. Supports both: `insert(db, "kunden", doc, custom_id)` `insert("kunden", doc, custom_id)` Returns `{1, doc_id}` on success, or `{0, error_message}` on failure.

```euphoria
include std/jsondb.e as jsondb
object res = jsondb:insert("kunden", "kunden")
```

##### `function get(object db_or_col, object col_or_id, object doc_id = {})`
Retrieve a document by its primary ID.

```euphoria
include std/jsondb.e as jsondb
object res = jsondb:get("kunden", "kunden")
```

##### `function delete(object db_or_col, object col_or_id, object doc_id = {})`
Delete a document by its ID and clean up all secondary indexes.

```euphoria
include std/jsondb.e as jsondb
object res = jsondb:delete("kunden", "kunden")
```

##### `function update(object db_or_col, object col_or_id, object id_or_doc = {}, object new_doc = {})`
Update an existing document by ID.

```euphoria
include std/jsondb.e as jsondb
object res = jsondb:update("kunden", "kunden")
```

##### `function count(object db_or_col, sequence col_name = "")`
Return the total number of documents in a collection.

```euphoria
include std/jsondb.e as jsondb
object res = jsondb:count("kunden")
```

##### `function find_all(object db_or_col, sequence col_name = "")`
Return all documents in a collection as a list of `{doc_id, json_string}` tuples.

```euphoria
include std/jsondb.e as jsondb
object res = jsondb:find_all("kunden")
```

##### `function find_by(object db_or_col, object col_or_field, object field_or_val = {}, object search_val = {})`
Find documents by exact match on a field path. Uses the secondary index for instant O(log N) binary search if an index exists. Otherwise performs a full collection scan.

```euphoria
include std/jsondb.e as jdb
object db = jdb:open_db("app.jdb")
sequence treffer = jdb:find_by(db, "kunden", "stadt", "Hamburg")
```

##### `function find_range(object db_or_col, object col_or_field, object field_or_min = {}, object min_or_max = {}, atom max_val = 0)`
Find documents within a numeric range on an indexed field: `min_val <= field_value <= max_val`.

```euphoria
include std/jsondb.e as jdb
object db = jdb:open_db("app.jdb")
sequence top = jdb:find_range(db, "kunden", "umsatz", 10000, 50000)
```

##### `function find_by_schema(object db_or_col, object col_or_schema, object schema_or_str = {})`
Search documents in a collection using a declarative JSON-Schema. Every document is evaluated against the provided JSON-Schema Draft 2020-12 specification.

```euphoria
include std/jsondb.e as jdb
sequence hits = jdb:find_by_schema(db, "kunden", `{"type":"object","properties":{"aktiv":{"const":true}}}`)
```

#### `std/json.e`

**JSON Parser, Builder & Serializer (std/json.e)** · Namespace: `json` · **Routinen:** 22 · Quelle: [std/json.e](eu_include/std/json.e)

Powered by the Java JSON engine with tagged AST representation, dot/bracket path queries (`"user.items[1].name"`), and pretty printing.

##### `function null()`
Öffentliche Funktion `null` aus `std/json.e`.

```euphoria
include std/json.e as json
object res = json:null()
```

##### `function bool(integer b)`
Öffentliche Funktion `bool` aus `std/json.e`.

```euphoria
include std/json.e as json
object res = json:bool(10)
```

##### `function str(sequence s)`
Öffentliche Funktion `str` aus `std/json.e`.

```euphoria
include std/json.e as json
object res = json:str("")
```

##### `function array(sequence items = {})`
Öffentliche Funktion `array` aus `std/json.e`.

```euphoria
include std/json.e as json
object res = json:array({})
```

##### `function object_new(sequence pairs = {})`
Öffentliche Funktion `object_new` aus `std/json.e`.

```euphoria
include std/json.e as json
object res = json:object_new("")
```

##### `function type_of(object v)`
Öffentliche Funktion `type_of` aus `std/json.e`.

```euphoria
include std/json.e as json
object res = json:type_of(10)
```

##### `function is_null(object v)`
Öffentliche Funktion `is_null` aus `std/json.e`.

```euphoria
include std/json.e as json
object res = json:is_null(10)
```

##### `function is_bool(object v)`
Öffentliche Funktion `is_bool` aus `std/json.e`.

```euphoria
include std/json.e as json
object res = json:is_bool(10)
```

##### `function is_object(object v)`
Öffentliche Funktion `is_object` aus `std/json.e`.

```euphoria
include std/json.e as json
object res = json:is_object(10)
```

##### `function is_array(object v)`
Öffentliche Funktion `is_array` aus `std/json.e`.

```euphoria
include std/json.e as json
object res = json:is_array(10)
```

##### `function unwrap(object v)`
Öffentliche Funktion `unwrap` aus `std/json.e`.

```euphoria
include std/json.e as json
object res = json:unwrap(10)
```

##### `function parse(sequence json_str)`
Parse a JSON string and return `{ok, doc_or_error}`.

```euphoria
include std/json.e as json
object res = json:parse(`{"name":"Euphorix","aktiv":true}`)
```

##### `function decode(sequence json_str)`
Parse a JSON string and return the parsed document directly (or `{0, err}` on error).

```euphoria
include std/json.e as json
object res = json:decode(`{"name":"Euphorix","aktiv":true}`)
```

##### `function stringify(object val, integer indent = 0)`
Serialize a JSON document or Euphoria value to a JSON string. Set `indent > 0` (e.g. `2`) for pretty-printed output.

```euphoria
include std/json.e as json
object res = json:stringify(10)
```

##### `function encode(object val, integer indent = 0)`
Öffentliche Funktion `encode` aus `std/json.e`.

```euphoria
include std/json.e as json
object res = json:encode(10)
```

##### `function get_node(object doc, object path, object default_val = 0)`
Navigate a JSON document using a key, an integer index, a path list (e.g. `{"artikel", 2, "preis"}` or `{1, "name"}`), or a dot/bracket string path (e.g. `"user.roles[2]"` or `"name"`), returning the raw JSON node or `default_val` if not found.

```euphoria
include std/json.e as json
object res = json:get_node(wert, "daten.json")
```

##### `function get(object doc, object path, object default_val = 0)`
Navigate a JSON document using a key, an integer index, a path list (`{1, "name"}`), or a dot/bracket string path (e.g. `"user.address.city"` or `"items[1].price"`), automatically unwrapping primitive JSON strings, booleans, and numbers.

```euphoria
include std/json.e as json
object res = json:get(wert, "daten.json")
```

##### `function has(object doc, sequence path)`
Check whether a JSON object contains `key` (or path).

```euphoria
include std/json.e as json
object res = json:has(wert, "daten.json")
```

##### `function set(sequence obj_doc, sequence key, object val)`
Set or update a property `key` on a JSON object and return the updated object.

```euphoria
include std/json.e as json
object res = json:set("", "status", 10)
```

##### `function keys(object obj_doc)`
Return a sequence of all keys in a JSON object.

```euphoria
include std/json.e as json
object res = json:keys(wert)
```

##### `function size(object doc)`
Return the number of properties in a JSON object or elements in a JSON array.

```euphoria
include std/json.e as json
object res = json:size(wert)
```

##### `function jsonpath(object doc_or_str, sequence expr)`
Execute a RFC 9535 JSONPath query via `jsoncons::jsonpath` (e.g. `"$.employees[?(@.role == 'Network')].name"`), returning a sequence of unwrapped matching items.

```euphoria
include std/json.e as json
object res = json:jsonpath("Euphorix", "")
```

#### `std/json_schema.e`

**Native JSON-Schema Validator (std/json_schema.e)** · Namespace: `json_schema` · **Routinen:** 3 · Quelle: [std/json_schema.e](eu_include/std/json_schema.e)

Supports Draft-07 / 2020-12 JSON-Schema validation (`type`, `required`, `properties`, `additionalProperties`, `items`, `minItems`, `maxItems`, `uniqueItems`, `minimum`, `maximum`, `exclusiveMinimum`, `exclusiveMaximum`, `multipleOf`, `minLength`,

##### `function validate(object instance_or_str, object schema_or_str)`
Validate `instance` (parsed JSON node or JSON string) against `schema` (parsed JSON node or JSON string). Returns `{ is_valid (1 or 0), { {json_pointer_path, message}, ... } }`.

```euphoria
include std/json_schema.e as json_schema
object res = json_schema:validate("Euphorix", `{"name":"Euphorix","aktiv":true}`)
```

##### `function is_valid(object instance_or_str, object schema_or_str)`
Return `1` if `instance_or_str` conforms to `schema_or_str`, or `0` otherwise.

```euphoria
include std/json_schema.e as json_schema
object res = json_schema:is_valid("Euphorix", `{"name":"Euphorix","aktiv":true}`)
```

##### `function format_errors(sequence validation_res)`
Format all validation errors from `validate()` into human-readable `"<path>: <message>"` strings.

```euphoria
include std/json_schema.e as json_schema
object res = json_schema:format_errors("elem_1")
```

#### `std/xml.e`

**XML Parser, DOM Builder, Query & Serializer (std/xml.e)** · Namespace: `xml` · **Routinen:** 20 · Quelle: [std/xml.e](eu_include/std/xml.e)

Powered by the Java XML engine supporting XML declarations, comments, CDATA, entity decoding/encoding, DOM tree construction, and path/tag queries.

##### `function parse(sequence xml_str)`
Parse an XML document string and return `{ok, root_element_or_error}`.

```euphoria
include std/xml.e as xml
object res = xml:parse("<root><item id=\"1\">Euphorix</item></root>")
```

##### `function decode(sequence xml_str)`
Parse an XML document string and return the root element directly (or `{0, err}` on error).

```euphoria
include std/xml.e as xml
object res = xml:decode("<root><item id=\"1\">Euphorix</item></root>")
```

##### `function element(sequence tag_name, sequence attrs = {}, sequence children = {}, sequence text_val = "")`
Create a new XML element node `{XML_ELEMENT, tag, attrs, children, text}`.

```euphoria
include std/xml.e as xml
object res = xml:element("Euphorix")
```

##### `function stringify(sequence node, integer indent = 0)`
Serialize an XML element tree to an XML string. Set `indent > 0` (e.g. `2`) for pretty-printed multi-line output.

```euphoria
include std/xml.e as xml
object res = xml:stringify({1, 2, 3})
```

##### `function to_string(sequence node, integer indent = 0)`
Öffentliche Funktion `to_string` aus `std/xml.e`.

```euphoria
include std/xml.e as xml
object res = xml:to_string({1, 2, 3})
```

##### `function is_element(object node)`
Öffentliche Funktion `is_element` aus `std/xml.e`.

```euphoria
include std/xml.e as xml
object res = xml:is_element(wert)
```

##### `function tag(sequence node)`
Öffentliche Funktion `tag` aus `std/xml.e`.

```euphoria
include std/xml.e as xml
object res = xml:tag({1, 2, 3})
```

##### `function text(sequence node)`
Öffentliche Funktion `text` aus `std/xml.e`.

```euphoria
include std/xml.e as xml
object res = xml:text({1, 2, 3})
```

##### `function attrs(sequence node)`
Öffentliche Funktion `attrs` aus `std/xml.e`.

```euphoria
include std/xml.e as xml
object res = xml:attrs({1, 2, 3})
```

##### `function children(sequence node)`
Öffentliche Funktion `children` aus `std/xml.e`.

```euphoria
include std/xml.e as xml
object res = xml:children({1, 2, 3})
```

##### `function attr(sequence node, sequence name, sequence default_val = "")`
Get the value of attribute `name` on `node`, or `default_val` if absent.

```euphoria
include std/xml.e as xml
object res = xml:attr({1, 2, 3}, "Euphorix")
```

##### `function set_attr(sequence node, sequence name, sequence val)`
Set or update attribute `name` on `node` and return the updated element.

```euphoria
include std/xml.e as xml
object res = xml:set_attr({1, 2, 3}, "Euphorix", {10, 20, 30})
```

##### `function add_child(sequence node, sequence child)`
Append a child element to `node` and return the updated element.

```euphoria
include std/xml.e as xml
object res = xml:add_child({1, 2, 3}, "")
```

##### `function find_all(sequence node, sequence tag_or_path)`
Find all XML elements matching either a tag name (e.g. `"book"`) recursively, or a slash-separated hierarchy path (e.g. `"catalog/book/title"` or `"book/title"`).

```euphoria
include std/xml.e as xml
object res = xml:find_all({1, 2, 3}, "dokument.xml")
```

##### `function find_first(sequence node, sequence tag_or_path, object default_val = 0)`
Find the first XML element matching `tag_or_path`, or return `default_val` if none found.

```euphoria
include std/xml.e as xml
object res = xml:find_first({1, 2, 3}, "dokument.xml")
```

##### `function xpath(object node_or_xml, sequence xpath_expr)`
Execute a full W3C XPath 1.0 query (e.g. `"//book[@category='coding']/title"`) on a parsed XML node or raw XML string, returning all matching nodes/attribute values.

```euphoria
include std/xml.e as xml
object res = xml:xpath("<root><item id=\"1\">Euphorix</item></root>", "dokument.xml")
```

##### `function validate_xsd(object node_or_xml, sequence xsd_str)`
Validate an XML document (parsed node or XML string) against a W3C XML Schema (XSD 1.0). Returns `{is_valid (1 or 0), errors_list}`.

```euphoria
include std/xml.e as xml
object res = xml:validate_xsd("<root><item id=\"1\">Euphorix</item></root>", "Euphorix")
```

##### `function is_valid_xsd(object node_or_xml, sequence xsd_str)`
Öffentliche Funktion `is_valid_xsd` aus `std/xml.e`.

```euphoria
include std/xml.e as xml
object res = xml:is_valid_xsd("<root><item id=\"1\">Euphorix</item></root>", "Euphorix")
```

##### `function validate_relaxng(object node_or_xml, sequence rng_str)`
Validate an XML document (parsed node or XML string) against a RelaxNG schema. Returns `{is_valid (1 or 0), errors_list}`.

```euphoria
include std/xml.e as xml
object res = xml:validate_relaxng("<root><item id=\"1\">Euphorix</item></root>", "Euphorix")
```

##### `function is_valid_relaxng(object node_or_xml, sequence rng_str)`
Öffentliche Funktion `is_valid_relaxng` aus `std/xml.e`.

```euphoria
include std/xml.e as xml
object res = xml:is_valid_relaxng("<root><item id=\"1\">Euphorix</item></root>", "Euphorix")
```

#### `std/csv.e`

**RFC 4180 CSV Engine for Euphorix (std/csv.e)** · Namespace: `csv` · **Routinen:** 5 · Quelle: [std/csv.e](eu_include/std/csv.e)

High-performance CSV parser and serializer with support for custom delimiters (comma, semicolon, tab), quoted strings, embedded newlines, and UTF-8 encoding.

##### `function format_field(object val, integer delimiter = ',', integer quote_all = 0)`
Format a single value as a valid CSV field (escaping quotes and commas).

```euphoria
include std/csv.e as csv
object res = csv:format_field(10)
```

##### `function to_csv(sequence headers, sequence rows, integer delimiter = ',', integer quote_all = 0)`
Convert headers and rows sequences to a CSV string.

```euphoria
include std/csv.e as csv
object res = csv:to_csv("Euphorix Demo", {})
```

##### `function parse(sequence csv_text, integer delimiter = ',')`
Parse a CSV text into a sequence of rows: `{ {col1, col2, ...}, ... }`.

```euphoria
include std/csv.e as csv
object res = csv:parse("Euphorix")
```

##### `function write_file(sequence filepath, sequence headers, sequence rows, integer delimiter = ',', integer quote_all = 0)`
Write headers and rows to a CSV file. Returns `1` on success, `0` on error.

```euphoria
include std/csv.e as csv
object res = csv:write_file("tabelle.csv", "Euphorix Demo", {})
```

##### `function read_file(sequence filepath, integer delimiter = ',', integer has_header = 1)`
Read a CSV file and return `{headers, rows}`. If `has_header = 0`, `headers` will be empty and all rows will be in `rows`.

```euphoria
include std/csv.e as csv
object res = csv:read_file("tabelle.csv")
```

#### `std/excel.e`

**Native Excel (.xlsx) Engine for Euphorix (std/excel.e)** · Namespace: `excel` · **Routinen:** 3 · Quelle: [std/excel.e](eu_include/std/excel.e)

Generates and reads valid OpenXML Microsoft Excel (.xlsx) spreadsheets natively. Zero external dependencies, pure Java 25 zip & xml engine underneath. Compatible with Microsoft Excel, LibreOffice Calc, and Google Sheets.

##### `function write_file(sequence filepath, sequence headers, sequence rows, sequence sheet_name = "Tabelle1")`
Write a dataset to an Excel (.xlsx) file.

```euphoria
include std/excel.e as excel
object res = excel:write_file("bericht.xlsx", "Euphorix Demo", {})
```

##### `function export_table(sequence filepath, sequence headers, sequence rows, sequence sheet_name = "Export")`
Export a database/grid table directly to an Excel file.

```euphoria
include std/excel.e as excel
object res = excel:export_table("bericht.xlsx", "Euphorix Demo", {})
```

##### `function read_file(sequence filepath)`
Read an Excel (.xlsx) file. Returns `{ok, rows}` where `rows` is a sequence of all rows found in sheet 1. On error, returns `{0, error_message}`.

```euphoria
include std/excel.e as excel
object res = excel:read_file("bericht.xlsx")
```

#### `std/pdf_report.e`

**Native Business PDF Report Engine for Euphorix (std/pdf_report.e)** · Namespace: `pdf_report` · **Routinen:** 2 · Quelle: [std/pdf_report.e](eu_include/std/pdf_report.e)

Generates clean, corporate-styled PDF 1.4 reports, tables, invoices, and summaries. Features deep-blue header banners, metadata blocks, zebra-striped data tables, column auto-layout, automatic multi-page pagination, and page footers with numbering.

##### `function create_report(sequence filepath, sequence title, sequence metadata, sequence headers, sequence rows, sequence options = {})`
Create a professional PDF business report.

```euphoria
include std/pdf_report.e as pdf_report
object res = pdf_report:create_report("bericht.pdf", "Euphorix Demo", {}, "Euphorix Demo", {})
```

##### `function export_table(sequence filepath, sequence title, sequence headers, sequence rows)`
Convenience alias for quickly exporting a table to PDF.

```euphoria
include std/pdf_report.e as pdf_report
object res = pdf_report:export_table("bericht.pdf", "Euphorix Demo", "Euphorix Demo", {})
```

#### `std/serialize.e`

**Serialization of Euphoria Objects** · Namespace: `serialize` · **Routinen:** 4 · Quelle: [std/serialize.e](eu_include/std/serialize.e)

##### `function deserialize(object sdata, integer pos = 1)`
Converts a serialized object in to a standard Euphoria object. **Rückgabe:** The return **value**, depends on the input type. * If `sdata` is a file handle then this function returns a Euphoria object that had been stored in the file, and moves the current file to the first byte after the stored object. * If `sdata` is a sequence then this returns a two-element sequence. The *first* element is the Euphoria object that corresponds to the serialized object that begins at index `pos`, and the *second* element is the index position in the input parameter just after the serialized object.

```euphoria
include std/serialize.e as serialize
sequence objcache
 objcache = serialize(FirstName) &
            serialize(LastName) &
            serialize(PhoneNumber) &
            serialize(Address)

 sequence res
 integer pos = 1
 res = deserialize( objcache , pos)
 FirstName = res[1] pos = res[2]
 res = deserialize( objcache , pos)
 LastName = res[1] pos = res[2]
 res = deserialize( objcache , pos)
 PhoneNumber = res[1] pos = res[2]
 res = deserialize( objcache , pos)
 Address = res[1] pos = res[2]
```

##### `function serialize(object x)`
Converts a standard Euphoria object in to a serialized version of it. **Rückgabe:** A **sequence**, this is the serialized version of the input object.

```euphoria
include std/serialize.e as serialize
integer fh
 fh = open("cust.dat", "wb")
 puts(fh, serialize(FirstName))
 puts(fh, serialize(LastName))
 puts(fh, serialize(PhoneNumber))
 puts(fh, serialize(Address))
 close(fh)

 fh = open("cust.dat", "rb")
 FirstName = deserialize(fh)
 LastName = deserialize(fh)
 PhoneNumber = deserialize(fh)
 Address = deserialize(fh)
 close(fh)
```

##### `function dump(sequence data, sequence filename)`
Saves a Euphoria object to disk in a binary format. **Rückgabe:** An **integer**, 0 if the function fails, otherwise the number of bytes in the created file.

```euphoria
include std/serialize.e
integer size = dump(myData, theFileName)
if size = 0 then
    puts(1, "Failed to save data to file\n")
else
    printf(1, "Saved file is %d bytes long\n", size)
end if
```

##### `function load(sequence filename)`
Restores a Euphoria object that has been saved to disk by `dump`. **Rückgabe:** A **sequence**, the first element is the result code. If the result code is 0 then it means that the function failed, otherwise the restored data is in the second element.

```euphoria
include std/serialize.e
sequence mydata = load(theFileName)
if mydata[1] = 0 then
    puts(1, "Failed to load data from file\n")
else
    mydata = mydata[2] -- Restored data is in second element.
end if
```

#### `std/base64.e`

**Base 64 Encoding and Decoding** · Namespace: `base64` · **Routinen:** 2 · Quelle: [std/base64.e](eu_include/std/base64.e)

Base64 is used to encode binary data into an ASCII string; this allows binary data to be transmitted using media designed to transmit text data only. See `en.wikipedia.org/wiki/Base64` and the RFC 2045 standard for more

##### `function encode(sequence in, integer wrap_column = 0)`
** === Routines encodes to base64. **Rückgabe:** A **sequence**, a base64 encoded sequence representing `in`.

```euphoria
include std/base64.e as base64
puts(1, encode( "Hello Euphoria!") )
--> SGVsbG8gRXVwaG9yaWEh
```

##### `function decode(sequence in)`
Decodes from base64. **Rückgabe:** A **sequence**, base256 decode of passed sequence if the length of the data to decode is a multiple of `4` and a valid Base64 code. Otherwise, -1 is returned.

```euphoria
include std/base64.e as base64
object res = base64:decode({1, 2, 3})
```

### 2.5 Web, Netzwerk, Sicherheit & Realtime

#### `std/http.e`

**Modern HTTP & HTTPS Client + Server API (std/http.e)** · Namespace: `http` · **Routinen:** 20 · Quelle: [std/http.e](eu_include/std/http.e)

HTTP/HTTPS Client**: Powered by Java 25 HttpClient (TLS 1.2/1.3, HTTP/2, automatic redirects, gzip/deflate/br decompression, custom headers, JSON helpers). HTTP/HTTPS Server**: Powered by Java HttpServer with Virtual Threads and declarative

##### `function request(sequence method, sequence url, sequence body = "", sequence headers = {}, integer timeout_ms = 10000, integer verify_ssl = 1)`
Execute a general HTTP/HTTPS request via Java HttpClient. Returns `{status_code, body_string, headers_list}`.

```euphoria
include std/http.e as http
object res = http:request("GET", "https://api.example.de/v1/status")
```

##### `function get(sequence url, sequence headers = {}, integer verify_ssl = 1)`
Perform an HTTP/HTTPS GET request.

```euphoria
include std/http.e as http
object res = http:get("https://api.example.de/v1/status")
```

##### `function post(sequence url, sequence body, sequence headers = {}, integer verify_ssl = 1)`
Perform an HTTP/HTTPS POST request.

```euphoria
include std/http.e as http
object res = http:post("https://api.example.de/v1/status", "<h1>Euphorix</h1>")
```

##### `function post_json(sequence url, sequence json_body, sequence headers = {}, integer verify_ssl = 1)`
Perform an HTTP/HTTPS POST request with `Content-Type: application/json`.

```euphoria
include std/http.e as http
object res = http:post_json("https://api.example.de/v1/status", `{"name":"Euphorix","aktiv":true}`)
```

##### `function put(sequence url, sequence body, sequence headers = {}, integer verify_ssl = 1)`
Perform an HTTP/HTTPS PUT request.

```euphoria
include std/http.e as http
object res = http:put("https://api.example.de/v1/status", "<h1>Euphorix</h1>")
```

##### `function delete_req(sequence url, sequence headers = {}, integer verify_ssl = 1)`
Perform an HTTP/HTTPS DELETE request.

```euphoria
include std/http.e as http
object res = http:delete_req("https://api.example.de/v1/status")
```

##### `function header_get(sequence headers, sequence name, sequence default_val = "")`
Case-insensitive lookup of a header value in a `{ {key, val}, ... }` header sequence.

```euphoria
include std/http.e as http
object res = http:header_get("Euphorix Demo", "Euphorix")
```

##### `function server_create(sequence host = "127.0.0.1", integer port = 8080)`
Create a plain HTTP server listening on `host:port`. Returns `server_id` (> 0) on success, or `< 0` on error.

```euphoria
include std/http.e as http
object res = http:server_create("127.0.0.1", 8080)
```

##### `function server_create_tls(sequence host, integer port, sequence cert_pem, sequence key_pem)`
Create an HTTPS (TLS) server listening on `host:port` using a PEM certificate and private key. Returns `server_id` (> 0) on success, or `< 0` on error.

```euphoria
include std/http.e as http
object res = http:server_create_tls("127.0.0.1", 8080, "", "status")
```

##### `procedure route(integer srv_id, sequence method, sequence path, integer handler_rid)`
Register a route handler function `function handler(sequence req)` for `(srv_id, method, path)`. Setting `method = "*"` matches any HTTP method. Setting `path = "*"` or `path = "/prefix/*"` supports wildcard and prefix routing.

```euphoria
include std/http.e as http
http:route(handle, "GET", "beispiel.txt", routine_id("mein_handler"))
```

##### `procedure clear_routes(integer srv_id = 0)`
Remove all registered routes for `srv_id` (or all servers if `srv_id = 0`).

```euphoria
include std/http.e as http
http:clear_routes(0)
```

##### `function response(integer status, sequence body, sequence content_type = "text/plain; charset=utf-8", sequence extra_headers = {})`
Construct a server response tuple `{status, body, content_type, extra_headers}`.

```euphoria
include std/http.e as http
object res = http:response(1, "<h1>Euphorix</h1>")
```

##### `function response_json(integer status, sequence json_body, sequence extra_headers = {})`
Construct a JSON server response (`application/json; charset=utf-8`).

```euphoria
include std/http.e as http
object res = http:response_json(1, `{"name":"Euphorix","aktiv":true}`)
```

##### `function response_html(integer status, sequence html_body, sequence extra_headers = {})`
Construct an HTML server response (`text/html; charset=utf-8`).

```euphoria
include std/http.e as http
object res = http:response_html(1, "<h1>Euphorix</h1>")
```

##### `function accept_request(integer srv_id, integer timeout_ms = 5000)`
Wait up to `timeout_ms` for an incoming HTTP/HTTPS request on `srv_id`. Returns `0` on timeout, `< 0` on error, or `{conn_id, method, path, query, body, headers, client_ip}`.

```euphoria
include std/http.e as http
object res = http:accept_request(handle)
```

##### `function reply(integer conn_id, sequence resp)`
Send a response tuple `{status, body, content_type, extra_headers}` to `conn_id` and close the connection.

```euphoria
include std/http.e as http
object res = http:reply(handle, "")
```

##### `function handle_one(integer srv_id, integer timeout_ms = 5000)`
Accept and dispatch a single HTTP/HTTPS request using registered routes (`http:route`). Returns `1` if a request was processed, `0` on timeout, or `< 0` on error.

```euphoria
include std/http.e as http
object res = http:handle_one(handle)
```

##### `procedure serve_forever(integer srv_id)`
Blocking server loop that continuously accepts and dispatches requests on `srv_id`.

```euphoria
include std/http.e as http
http:serve_forever(handle)
```

##### `function server_background(integer srv_id, integer max_requests = 0)`
Start the HTTP/HTTPS server `srv_id` in a non-blocking background worker process. If `max_requests > 0`, the worker exits automatically after serving `max_requests`. Returns the worker PID (`> 0`) to the caller.

```euphoria
include std/http.e as http
object res = http:server_background(handle)
```

##### `function server_close(integer srv_id, integer bg_pid = 0)`
Close an HTTP/HTTPS server socket and free its TLS context (if any). If `bg_pid > 0`, also terminates and reaps the background server worker process.

```euphoria
include std/http.e as http
object res = http:server_close(handle)
```

#### `std/socket.e`

**Core Sockets** · Namespace: `sockets` · **Routinen:** 18 · Quelle: [std/socket.e](eu_include/std/socket.e)

##### `function error_code()`
Gets the error code. **Rückgabe:** Integer `OK` on no error, otherwise any one of the `ERR_` constants to follow.

```euphoria
include std/socket.e as sockets
object res = sockets:error_code()
```

##### `function create(integer family, integer sock_type, integer protocol)`
Creates a new socket. **Rückgabe:** An **object**, an atom, representing an integer code on failure, else a sequence representing a valid socket id.

```euphoria
include std/socket.e as sockets
socket = create(AF_INET, SOCK_STREAM, 0)
```

##### `function close(socket sock)`
Closes a socket. **Rückgabe:** An **integer**, 0 on success and -1 on error.

```euphoria
include std/socket.e as sockets
object res = sockets:close(handle)
```

##### `function shutdown(socket sock, atom method=SD_BOTH)`
Partially or fully close a socket. **Rückgabe:** An **integer**, 0 on success and -1 on error.

```euphoria
include std/socket.e as sockets
object res = sockets:shutdown(handle)
```

##### `function select(object sockets_read, object sockets_write, object sockets_err, integer timeout=0, integer timeout_micro=0)`
Determines the read, write and error status of one or more sockets. **Rückgabe:** A **sequence**, of the same size of all unique sockets containing `{ socket, read_status, write_status, error_status }` for each socket passed 2 to the function. Note that the sockets returned are not guaranteed to be in any particular order.

```euphoria
include std/socket.e as sockets
object res = sockets:select(handle, handle, handle)
```

##### `function send(socket sock, sequence data, atom flags=0)`
Sends TCP data to a socket connected remotely. **Rückgabe:** An **integer**, the number of characters sent, or -1 for an error.

```euphoria
include std/socket.e as sockets
object res = sockets:send(handle, {})
```

##### `function receive(socket sock, atom flags=0)`
Receives data from a bound socket. **Rückgabe:** A **sequence**, either a full string of data on success, or an atom indicating the error code.

```euphoria
include std/socket.e as sockets
object res = sockets:receive(handle)
```

##### `function get_option(socket sock, integer level, integer optname)`
Gets options for a socket. **Rückgabe:** An **object**, either: * On error, {"ERROR",error_code}. * On success, either an atom or a sequence containing the option value, depending on the option. An **atom**, On error, an atom indicating the error code.\\ A **sequence** or **atom**,   On success, either an atom or a sequence containing the option value.

```euphoria
include std/socket.e as sockets
object res = sockets:get_option(handle, 1, "Euphorix")
```

##### `function set_option(socket sock, integer level, integer optname, object val)`
Sets options for a socket. **Rückgabe:** An **integer**, 0 on success, -1 on error.

```euphoria
include std/socket.e as sockets
object res = sockets:set_option(handle, 1, "Euphorix", 10)
```

##### `function connect(socket sock, sequence address, integer port=-1)`
Establishes an outgoing connection to a remote computer. Only works with TCP sockets. **Rückgabe:** An **integer**, 0 for success and non-zero on failure.  See the `ERR_*` constants for supported values.

```euphoria
include std/socket.e as sockets
success = connect(sock, "11.1.1.1") -- uses default port 80
success = connect(sock, "11.1.1.1:110") -- uses port 110
success = connect(sock, "11.1.1.1", 345) -- uses port 345
```

##### `function bind(socket sock, sequence address, integer port=-1)`
Joins a socket to a specific local internet address and port so later calls only need to provide the socket. **Rückgabe:** An **integer**, 0 on success and -1 on failure.

```euphoria
include std/socket.e as sockets
-- Bind to all interfaces on the default port 80.
success = bind(socket, "0.0.0.0")
-- Bind to all interfaces on port 8080.
success = bind(socket, "0.0.0.0:8080")
-- Bind only to the 243.17.33.19 interface on port 345.
success = bind(socket, "243.17.33.19", 345)
```

##### `function listen(socket sock, integer backlog)`
Starts monitoring a connection. Only works with TCP sockets. **Rückgabe:** An **integer**, 0 on success and an error code on failure.

```euphoria
include std/socket.e as sockets
object res = sockets:listen(handle, 1)
```

##### `function accept(socket sock)`
Produces a new socket for an incoming connection. **Rückgabe:** An **atom**, on error\\ A **sequence**, `{socket client, sequence client_ip_address}` on success.

```euphoria
include std/socket.e as sockets
object res = sockets:accept(handle)
```

##### `function send_to(socket sock, sequence data, sequence address, integer port=-1, atom flags=0)`
Sends a UDP packet to a given socket. **Rückgabe:** An `integer` status code.

```euphoria
include std/socket.e as sockets
object res = sockets:send_to(handle, {}, "")
```

##### `function receive_from(socket sock, atom flags=0)`
Receives a UDP packet from a given socket. **Rückgabe:** A `sequence` containing { client_ip, client_port, data } or an `atom` error code.

```euphoria
include std/socket.e as sockets
object res = sockets:receive_from(handle)
```

##### `function service_by_name(sequence name, object protocol=0)`
Gets service information by name. **Rückgabe:** A **sequence**, containing `{ official protocol name, protocol, port number }` or an atom indicating the error code.

```euphoria
include std/socket.e as sockets
object result = getservbyname("http")
-- result = { "http", "tcp", 80 }
```

##### `function service_by_port(integer port, object protocol=0)`
Gets service information by port number. **Rückgabe:** A **sequence**, containing `{ official protocol name, protocol, port number }` or an atom indicating the error code.

```euphoria
include std/socket.e as sockets
object result = getservbyport(80)
-- result = { "http", "tcp", 80 }
```

##### `function info(integer Type)`
Gets constant definitions from the backend. **Rückgabe:** A **sequence**, containing the list of definitions from the backend. The resulting list can be indexed into using the Euphoria constants. Or an atom indicating an error.

```euphoria
include std/socket.e as sockets
object result = info(ESOCK_TYPE_AF)
-- result = { AF_UNIX, AF_INET, AF_INET6, AF_APPLETALK, AF_BTH, AF_UNSPEC }
```

#### `std/auth.e`

**Authentication, Cryptography & JWT Engine for Euphorix (std/auth.e)** · Namespace: `auth` · **Routinen:** 5 · Quelle: [std/auth.e](eu_include/std/auth.e)

Provides enterprise security functions: Secure Password Hashing (PBKDF2-HMAC-SHA256 with 65,536 iterations and salt) Constant-time Password Hash Verification against timing attacks

##### `function hash_password(sequence password, sequence salt = "")`
Hash a password with salt using PBKDF2-HMAC-SHA256. If `salt` is empty, a cryptographically secure 16-byte random salt is generated. Returns formatted string: `"pbkdf2$65536$<salt_hex>$<hash_hex>"`.

```euphoria
include std/auth.e as auth
object res = auth:hash_password("")
```

##### `function verify_password(sequence password, sequence hash_str)`
Verify a plaintext password against a stored PBKDF2 hash string in constant time. Returns `1` if the password matches, `0` otherwise.

```euphoria
include std/auth.e as auth
object res = auth:verify_password("", "Euphorix")
```

##### `function random_token(integer byte_count = 32)`
Generate a cryptographically secure random token (hex-encoded). `byte_count` specifies the random entropy size (default: 32 bytes -> 64 hex characters).

```euphoria
include std/auth.e as auth
object res = auth:random_token(32)
```

##### `function create_jwt(sequence payload, sequence secret_key, integer expiry_secs = 3600)`
Create a JSON Web Token (JWT) with HS256 signature.

```euphoria
include std/auth.e as auth
object res = auth:create_jwt("", "status")
```

##### `function verify_jwt(sequence token, sequence secret_key)`
Verify and decode a JSON Web Token (JWT).

```euphoria
include std/auth.e as auth
object res = auth:verify_jwt({1, 2, 3}, "status")
```

#### `std/session.e`

**HTTP Session Management for Euphorix (std/session.e)** · Namespace: `session` · **Routinen:** 7 · Quelle: [std/session.e](eu_include/std/session.e)

Server-side session management for web applications and APIs. Provides secure session ID generation, key-value storage per session, cookie parsing and `Set-Cookie` header formatting.

##### `function extract_sid(sequence cookie_header, sequence cookie_name = DEFAULT_COOKIE_NAME)`
Extract session ID from incoming HTTP `Cookie` header string.

```euphoria
include std/session.e as session
object res = session:extract_sid("Euphorix Demo")
```

##### `function start(sequence cookie_str = "", sequence cookie_name = DEFAULT_COOKIE_NAME)`
Start or resume a session from an incoming `Cookie` header string (or raw session ID). Returns `{sid, is_new}`.

```euphoria
include std/session.e as session
object res = session:start("", "Euphorix")
```

##### `procedure set(sequence sid, sequence key, object val)`
Store a key-value attribute in the session.

```euphoria
include std/session.e as session
session:set("elem_1", "status", 10)
```

##### `function get(sequence sid, sequence key, object default_val = {})`
Retrieve a key-value attribute from the session.

```euphoria
include std/session.e as session
object res = session:get("elem_1", "status")
```

##### `function has(sequence sid, sequence key)`
Check if a key exists in the session.

```euphoria
include std/session.e as session
object res = session:has("elem_1", "status")
```

##### `procedure destroy(sequence sid)`
Destroy an active session.

```euphoria
include std/session.e as session
session:destroy("elem_1")
```

##### `function cookie_header(sequence sid, integer max_age = DEFAULT_LIFETIME, sequence cookie_name = DEFAULT_COOKIE_NAME, sequence path = "/", integer http_only = 1)`
Format a standard HTTP `Set-Cookie` header string.

```euphoria
include std/session.e as session
object res = session:cookie_header("elem_1")
```

#### `std/sse.e`

**Server-Sent Events (SSE) Engine for Euphorix (std/sse.e)** · Namespace: `sse` · **Routinen:** 2 · Quelle: [std/sse.e](eu_include/std/sse.e)

Enables live, real-time push streaming to web browsers without WebSocket overhead. Formats standard W3C text/event-stream frames and HTTP response headers.

##### `function event(sequence event_name, sequence data, sequence id = "", integer retry_ms = 0)`
Format a Server-Sent Events message frame.

```euphoria
include std/sse.e as sse
object res = sse:event("Euphorix", {})
```

##### `function headers()`
Standard HTTP headers required for establishing a Server-Sent Events connection.

```euphoria
include std/sse.e as sse
object res = sse:headers()
```

#### `std/net/common.e`

**Common Internet Routines** · Namespace: `common` · **Routinen:** 3 · Quelle: [std/net/common.e](eu_include/std/net/common.e)

##### `function is_inetaddr(sequence address)`
Checks if x is an IP address in the form (#.#.#.#[:#]) **Rückgabe:** An **integer**, 1 if x is an inetaddr, 0 if it is not

```euphoria
include std/net/common.e as common
object res = common:is_inetaddr("")
```

##### `function parse_ip_address(sequence address, integer port = -1)`
Converts a text "address:port" into {"address", port} format. **Rückgabe:** A **sequence**, of two elements: "address" and integer port number.

```euphoria
include std/net/common.e as common
addr = parse_ip_address("11.1.1.1") --> {"11.1.1.1", 80} -- default port
addr = parse_ip_address("11.1.1.1:110") --> {"11.1.1.1", 110}
addr = parse_ip_address("11.1.1.1", 345) --> {"11.1.1.1", 345}
```

##### `function parse_url(sequence url)`
Parse a common URL. Currently supported URLs are http(s), ftp(s), gopher(s) and mailto. **Rückgabe:** A **sequence**, containing the URL details. You should use the `URL_` constants to access the values of the returned sequence. You should first check the protocol (`URL_PROTOCOL`) that was returned as the data contained in the return value can be of different lengths. On a parse error, -1 will be returned.

```euphoria
include std/net/common.e as common
object url_data = parse_url("http://john.com/index.html?name=jeff")
-- url_data = {
--     "http://john.com/index.html?name=jeff", -- URL_ENTIRE
--     "http",          -- URL_PROTOCOL
--     "john.com",      -- URL_DOMAIN
--     "/index.html",   -- URL_PATH
--     "?name=jeff"     -- URL_QUERY
-- }

url_data = parse_url("mailto:john@mail.doe.com?subject=Hello%20John%20Doe")
-- url_data = {
--   "mailto:john@mail.doe.com?subject=Hello%20John%20Doe",
--   "mailto",
--   "john@mail.doe.com",
--   "john",
--   "mail.doe.com",
--   "?subject=Hello%20John%20Doe"
-- }
```

#### `std/net/dns.e`

**DNS** · Namespace: `dns` · **Routinen:** 2 · Quelle: [std/net/dns.e](eu_include/std/net/dns.e)

##### `function host_by_name(sequence name)`
Get the host information by name. **Rückgabe:** A `sequence`, containing

```euphoria
include std/net/dns.e as dns
{
    official name,
    { alias1, alias2, ... },
    { ip1, ip2, ... },
    address_type
  }
```

##### `function host_by_addr(sequence address)`
Get the host information by address. **Rückgabe:** A `sequence`, containing

```euphoria
include std/net/dns.e as dns
{
    official name,
    { alias1, alias2, ... },
    { ip1, ip2, ... },
    address_type
  }
```

#### `std/net/url.e`

**URL handling** · Namespace: `url` · **Routinen:** 4 · Quelle: [std/net/url.e](eu_include/std/net/url.e)

##### `function parse_querystring(object query_string)`
Parse a query string into a map **Rückgabe:** `map` containing the key/value pairs

```euphoria
include std/net/url.e as url
map qs = parse_querystring("name=John&age=18")
printf(1, "%s is %s years old\n", { map:get(qs, "name"), map:get(qs, "age) })
```

##### `function parse(sequence url, integer querystring_also=0)`
Parse a URL returning its various elements. **Rückgabe:** A multi-element sequence containing: # protocol # host name # port # path # user name # password # query string Or, zero if the URL could not be parsed.

```euphoria
include std/net/url.e as url
sequence parsed =
      parse("http://user:pass@www.debian.org:80/index.html?name=John&age=39")
-- parsed is
-- {
--     "http",
--     "www.debian.org",
--     80,
--     "/index.html",
--     "user",
--     "pass",
--     "name=John&age=39"
-- }
```

##### `function encode(sequence what, sequence spacecode="+")`
Converts all non-alphanumeric characters in a string to their percent-sign hexadecimal representation, or plus sign for spaces. **Rückgabe:** A **sequence**, the encoded string.

```euphoria
include std/net/url.e as url
puts(1, encode("Fred & Ethel"))
-- Prints "Fred+%26+Ethel"
```

##### `function decode(sequence what)`
Convert all encoded entities to their decoded counter parts **Rückgabe:** A decoded sequence

```euphoria
include std/net/url.e as url
puts(1, decode("Fred+%26+Ethel"))
-- Prints "Fred & Ethel"
```

### 2.6 Nebenläufigkeit, Threads, Channels & Scheduling

#### `std/thread.e`

**High-Performance Virtual Threads & Async / Await (std/thread.e)** · Namespace: `thread` · **Routinen:** 9 · Quelle: [std/thread.e](eu_include/std/thread.e)

Powered by Java 25 Virtual Threads (Project Loom). Provides non-blocking, multi-core concurrency, fire-and-forget / joinable threads, and lightweight Async/Await Futures without manual lock synchronization.

##### `function spawn(integer routine_id, sequence args = {})`
Start an independent background task on a lightweight Java 25 Virtual Thread. Returns the unique thread ID (> 0).

```euphoria
include std/thread.e as thread
object res = thread:spawn(routine_id("mein_handler"))
```

##### `function async(integer routine_id, sequence args = {})`
Run a function asynchronously in the background and return a Job / Future handle. The return value of the function can later be retrieved via `await`.

```euphoria
include std/thread.e as thread
object res = thread:async(routine_id("mein_handler"))
```

##### `function await(atom job_id, atom timeout = -1)`
Wait for an asynchronous job to finish and return its result value. If `timeout` is negative (-1), waits indefinitely. If `timeout` is positive, returns "TIMEOUT" if not finished within that time.

```euphoria
include std/thread.e as thread
object res = thread:await(handle)
```

##### `function is_done(atom job_id)`
Check whether an asynchronous job has finished without blocking. Returns 1 if completed, 0 if still running.

```euphoria
include std/thread.e as thread
object res = thread:is_done(handle)
```

##### `function await_all(sequence job_ids, atom timeout = -1)`
Wait for a list of asynchronous jobs to complete and return a sequence of their results.

```euphoria
include std/thread.e as thread
object res = thread:await_all("elem_1")
```

##### `function join(atom thread_id, atom timeout = 0)`
Wait for an independent thread to terminate. Returns 1 if the thread has finished, 0 if timeout expired.

```euphoria
include std/thread.e as thread
object res = thread:join(handle)
```

##### `procedure sleep(atom seconds)`
Pause the current Virtual Thread non-blockingly for `seconds`. Other virtual threads continue running with zero performance degradation.

```euphoria
include std/thread.e as thread
thread:sleep(10.5)
```

##### `function current()`
Return the integer ID of the currently executing thread.

```euphoria
include std/thread.e as thread
object res = thread:current()
```

##### `procedure cancel(atom job_or_thread_id)`
Cancel an active async job or interrupt a running virtual thread.

```euphoria
include std/thread.e as thread
thread:cancel(handle)
```

#### `std/channel.e`

**Communicating Sequential Processes (CSP) Channels (std/channel.e)** · Namespace: `channel` · **Routinen:** 9 · Quelle: [std/channel.e](eu_include/std/channel.e)

Go-style thread-safe communication pipes backed by Java Concurrent Blocking Queues. Allows safe, lock-free data transfer between Virtual Threads.

##### `function new(integer capacity = 0)`
Create a new Channel. * `capacity = 0` creates an unbuffered rendezvous channel (synchronous handoff). * `capacity > 0` creates a buffered channel with the given queue size.

```euphoria
include std/channel.e as channel
object res = channel:new(0)
```

##### `function send(atom ch, object val, atom timeout = -1)`
Send a value into the channel. Blocks until space is available or timeout expires. **Rückgabe:** *  1 (OK): Sent successfully *  0 (TIMEOUT): Timeout expired * -1 (CLOSED): Channel is closed

```euphoria
include std/channel.e as channel
object res = channel:send(10.5, 10)
```

##### `function receive(atom ch, atom timeout = -1)`
Receive a message from the channel. Blocks until a message is available or timeout expires. Returns a 2-element sequence: `{status, value}` * `{1, val}`: Success * `{0, 0}`: Timeout * `{-1, 0}`: Channel is closed

```euphoria
include std/channel.e as channel
object res = channel:receive(10.5)
```

##### `function read(atom ch, object default_val = 0, atom timeout = -1)`
Convenience wrapper: receives and returns the message value directly. Returns `default_val` if closed or timed out.

```euphoria
include std/channel.e as channel
object res = channel:read(10.5)
```

##### `function try_send(atom ch, object val)`
Non-blocking send. Returns 1 if sent immediately, 0 if queue full, -1 if closed.

```euphoria
include std/channel.e as channel
object res = channel:try_send(10.5, 10)
```

##### `function try_receive(atom ch)`
Non-blocking receive. Returns `{status, value}` immediately.

```euphoria
include std/channel.e as channel
object res = channel:try_receive(10.5)
```

##### `procedure close(atom ch)`
Close a channel. Pending items can still be drained; subsequent sends will fail.

```euphoria
include std/channel.e as channel
channel:close(10.5)
```

##### `function size(atom ch)`
Return the current number of buffered items in the channel.

```euphoria
include std/channel.e as channel
object res = channel:size(10.5)
```

##### `function is_closed(atom ch)`
Return 1 if the channel has been closed, 0 if open.

```euphoria
include std/channel.e as channel
object res = channel:is_closed(10.5)
```

#### `std/task.e`

**Multi-Tasking** · Namespace: `task` · **Routinen:** 2 · Quelle: [std/task.e](eu_include/std/task.e)

For a complete overview of the task system, please see the mini-guide `Multitasking in Euphoria`.

##### `procedure task_delay(atom delaytime)`
Suspends a task for a short period, allowing other tasks to run in the meantime.

```euphoria
include std/task.e as task
task:task_delay(10.5)
```

##### `function create_thread(integer rid, sequence args = {})`
Start an independent Task running on a Java 25 Virtual Thread. Runs concurrently across CPU cores without blocking other tasks on I/O.

```euphoria
include std/task.e as task
object res = task:create_thread(routine_id("mein_handler"))
```

#### `std/cron.e`

**Task Scheduler & Cron Engine for Euphorix (std/cron.e)** · Namespace: `cron` · **Routinen:** 6 · Quelle: [std/cron.e](eu_include/std/cron.e)

Executes periodic or scheduled background tasks on lightweight Java 25 Virtual Threads. Supports interval timers (e.g. every N seconds/minutes) and daily scheduled jobs at specific wall-clock times (HH:MM).

##### `function schedule_interval(sequence name, atom interval_seconds, integer routine_id, sequence args = {})`
Schedule a background task to run every `interval_seconds`. Returns unique job ID (> 0).

```euphoria
include std/cron.e as cron
object res = cron:schedule_interval("Euphorix", 10.5, routine_id("mein_handler"))
```

##### `function schedule_daily(sequence name, integer hour, integer minute, integer routine_id, sequence args = {})`
Schedule a background task to run daily at a specific wall-clock time (`hour`, `minute`).

```euphoria
include std/cron.e as cron
object res = cron:schedule_daily("Euphorix", 1, 1, routine_id("mein_handler"))
```

##### `procedure start()`
Start the background scheduler.

```euphoria
include std/cron.e as cron
cron:start()
```

##### `procedure stop()`
Stop the background scheduler.

```euphoria
include std/cron.e as cron
cron:stop()
```

##### `function list_jobs()`
Return a list of all registered scheduled jobs.

```euphoria
include std/cron.e as cron
object res = cron:list_jobs()
```

##### `function trigger_now(sequence name)`
Immediately trigger a job by name once.

```euphoria
include std/cron.e as cron
object res = cron:trigger_now("Euphorix")
```

#### `std/pipeio.e`

**Pipe Input and Output (std/pipeio.e)** · Namespace: `pipeio` · **Routinen:** 7 · Quelle: [std/pipeio.e](eu_include/std/pipeio.e)

Powered natively by Java 25 ProcessBuilder & Virtual Threads (zero external C dependencies). Fully non-blocking, multi-platform, and safe against POSIX fork() deadlock.

##### `function create()`
Creates pipes for inter-process communication. Provided for backwards compatibility with legacy OpenEuphoria syntax: `object p = exec(cmd, create())`

```euphoria
include std/pipeio.e as pipeio
object res = pipeio:create()
```

##### `function exec(sequence cmd, sequence pipe = {})`
Executes command with inter-process communication pipes. **Rückgabe:** A **process** sequence `{stdin_fd, stdout_fd, stderr_fd, pid}`, or `-1` on error.

```euphoria
include std/pipeio.e as pipeio
object res = pipeio:exec("")
```

##### `function read(atom fd, integer bytes)`
Reads up to `bytes` from pipe handle `fd`. **Rückgabe:** A **sequence** containing raw bytes read, or `""` if EOF / empty.

```euphoria
include std/pipeio.e as pipeio
object res = pipeio:read(handle, 1)
```

##### `function write(atom fd, sequence str)`
Writes `str` to pipe handle `fd`. **Rückgabe:** An **integer**, number of bytes written, or `-1` on error.

```euphoria
include std/pipeio.e as pipeio
object res = pipeio:write(handle, "Euphorix")
```

##### `function close(atom fd)`
Closes handle `fd`. **Rückgabe:** An **integer**, 0 on success, -1 on failure

```euphoria
include std/pipeio.e as pipeio
object res = pipeio:close(handle)
```

##### `procedure kill(process p, atom signal = 15)`
Closes pipes and terminates process `p`.

```euphoria
include std/pipeio.e as pipeio
pipeio:kill(wert)
```

##### `function error_no()`
Gets error no from last call to a pipe function.

```euphoria
include std/pipeio.e as pipeio
object res = pipeio:error_no()
```

### 2.7 Datenstrukturen, Suche, Sortierung & Typen

#### `std/sequence.e`

**Sequence Manipulation** · Namespace: `stdseq` · **Routinen:** 39 · Quelle: [std/sequence.e](eu_include/std/sequence.e)

##### `function binop_ok(object a, object b)`
Checks whether two objects can perform a sequence operation together. **Rückgabe:** An **integer**, 1 if a sequence operation is valid between `a` and `b`, else 0.

```euphoria
include std/sequence.e as stdseq
i = binop_ok({1,2,3},{4,5})
-- i is 0

i = binop_ok({1,2,3},4)
-- i is 1

i = binop_ok({1,2,3},{4,{5,6},7})
-- i is 1
```

##### `function fetch(sequence source, sequence indexes)`
Retrieves an element nested arbitrarily deep into a sequence. **Rückgabe:** An **object**, which is `source[indexes[1]][indexes[2]]...[indexes[$]]`

```euphoria
include std/sequence.e as stdseq
x = fetch({0,1,2,3,{"abc","def","ghi"},6},{5,2,3})
-- x is 'f', or 102.
```

##### `function store(sequence target, sequence indexes, object x)`
Stores something at a location nested arbitrarily deep into a sequence. **Rückgabe:** A **sequence**, a **copy** of `target` with the specified place `indexes` modified by storing `x` into it.

```euphoria
include std/sequence.e as stdseq
s = store({0,1,2,3,{"abc","def","ghi"},6},{5,2,3},108)
-- s is {0,1,2,3,{"abc","del","ghi"},6}
```

##### `function valid_index(sequence st, object x)`
Checks whether an index exists on a sequence. **Rückgabe:** An **integer**, 1 if `s[x]` makes sense, else 0.

```euphoria
include std/sequence.e as stdseq
i = valid_index({51,27,33,14},2)
-- i is 1
```

##### `function rotate(sequence source, integer shift, integer start=1, integer stop=length(source))`
Rotates a slice of a sequence.

```euphoria
include std/sequence.e as stdseq
s = rotate({1, 2, 3, 4, 5}, ROTATE_LEFT)
-- s is {2, 3, 4, 5, 1}
```

##### `function columnize(sequence source, object cols = {}, object defval = 0)`
Converts a set of sub sequences into a set of "columns."

```euphoria
include std/sequence.e as stdseq
s = columnize({{1, 2}, {3, 4}, {5, 6}})
-- s is { {1,3,5}, {2,4,6}}
```

##### `function apply(sequence source, integer rid, object userdata = {})`
Applies a function to every element of a sequence returning a new sequence of the same size. **Rückgabe:** A **sequence**, the length of `source`. Each element there is the corresponding element in `source` mapped using the routine referred to by `rid`.

```euphoria
include std/sequence.e as stdseq
function greeter(object o, object d)
    return o[1] & ", " & o[2] & d
end function

s = apply({{"Hello", "John"}, {"Goodbye", "John"}},routine_id("greeter"),"!")
-- s is {"Hello, John!", "Goodbye, John!"}
```

##### `function mapping(object source_arg, sequence from_set, sequence to_set, integer one_level = 0)`
Changes each item from `source_arg` found in `from_set` into the corresponding item in `to_set` **Rückgabe:** An **object**, The transformed version of `source_arg`.

```euphoria
include std/sequence.e as stdseq
res = mapping("The Cat in the Hat", "aeiou", "AEIOU")
  -- res is now "ThE CAt In thE HAt"
```

##### `function reverse(object target, integer pFrom = 1, integer pTo = 0)`
Reverses the order of elements in a sequence. **Rückgabe:** A **sequence**, if `target` is a sequence, the same length as `target` and the same elements, but those with index between `pFrom` and `pTo` appear in reverse order.

```euphoria
include std/sequence.e as stdseq
reverse({1,3,5,7})          -- {7,5,3,1}
reverse({1,3,5,7,9}, 2, -1) -- {1,7,5,3,9}
reverse({1,3,5,7,9}, 2)     -- {1,9,7,5,3}
reverse({{1,2,3}, {4,5,6}}) -- {{4,5,6}, {1,2,3}}
reverse({99})               -- {99}
reverse({})                 -- {}
reverse(42)                 -- 42
```

##### `function shuffle(object seq)`
Shuffles the elements of a sequence. **Rückgabe:** A **sequence**

```euphoria
include std/sequence.e as stdseq
shuffle({1,2,3,3}) -- {3,1,3,2}
shuffle({1,2,3,3}) -- {2,3,1,3}
shuffle({1,2,3,3}) -- {1,2,3,3}
```

##### `function series(object start, object increment, integer count = 2, integer op = '+')`
Returns a new sequence built as a series from a given object. **Rückgabe:** An **object**, either 0 on failure or a sequence containing the series.

```euphoria
include std/sequence.e as stdseq
s = series( 1, 4, 5)
-- s is {1, 5, 9, 13, 17}
s = series( 1, 2, 6, '*')
-- s is {1, 2, 4, 8, 16, 32}
s = series({1,2,3}, 4, 2)
-- s is {{1,2,3}, {5,6,7}}
s = series({1,2,3}, {4,-1,10}, 2)
-- s is {{1,2,3}, {5,1,13}}
```

##### `function repeat_pattern(object pattern, integer count)`
Returns a periodic sequence, given a pattern and a count. **Rückgabe:** A **sequence**, empty on failure, and of length `count*length(pattern)` otherwise. The first elements of the returned sequence are those of `pattern`. So are those that follow, on to the end.

```euphoria
include std/sequence.e as stdseq
s = repeat_pattern({1,2,5},3)
-- s is {1,2,5,1,2,5,1,2,5}
```

##### `function pad_head(object target, integer size, object ch=' ')`
Pads the beginning of a sequence with an object so as to meet a minimum length condition. **Rückgabe:** A **sequence**, either `target` if it was long enough, or a sequence of length `size` whose last elements are those of `target` and whose first few head elements all equal `padding`.

```euphoria
include std/sequence.e as stdseq
s = pad_head("ABC", 6)
-- s is "   ABC"

s = pad_head("ABC", 6, '-')
-- s is "---ABC"
```

##### `function pad_tail(object target, integer size, object ch=' ')`
Pads the end of a sequence with an object so as to meet a minimum length condition. **Rückgabe:** A **sequence**, either `target` if it was long enough, or a sequence of length `size` whose first elements are those of `target` and whose last few head elements all equal `padding`.

```euphoria
include std/sequence.e as stdseq
s = pad_tail("ABC", 6)
-- s is "ABC   "

s = pad_tail("ABC", 6, '-')
-- s is "ABC---"
```

##### `function add_item(object needle, sequence haystack, integer pOrder = 1)`
Adds an item to the sequence if its not already there. If it already exists in the list, the list is returned unchanged. **Rückgabe:** A **sequence**, which is `haystack` with `needle` added to it.

```euphoria
include std/sequence.e as stdseq
s = add_item( 1, {3,4,2}, ADD_PREPEND ) -- prepend
-- s is {1,3,4,2}
```

##### `function remove_item(object needle, sequence haystack)`
Removes an item from the sequence. **Rückgabe:** A **sequence**, which is `haystack` with `needle` removed from it.

```euphoria
include std/sequence.e as stdseq
s = remove_item( 1, {3,4,2,1} ) --> {3,4,2}
s = remove_item( 5, {3,4,2,1} ) --> {3,4,2,1}
```

##### `function mid(sequence source, atom start, atom len)`
Returns a slice of a sequence, given by a starting point and a length. **Rückgabe:** A **sequence**, made of at most `len` elements of `source`. These elements are at contiguous positions in `source` starting at `start`.

```euphoria
include std/sequence.e as stdseq
s2 = mid("John Middle Doe", 6, 6)
-- s2 is Middle
```

##### `function slice(sequence source, atom start = 1, atom stop = 0)`
Returns a portion of the supplied sequence. **Rückgabe:** A **sequence**.

```euphoria
include std/sequence.e as stdseq
s2 = slice("John Doe", 6, 8)--> "Doe"
s2 = slice("John Doe", 6, 50) --> "Doe"
s2 = slice({1, 5.4, "John", 30}, 2, 3) --> {5.4, "John"}
s2 = slice({1,2,3,4,5}, 2, -1) --> {2,3,4}
s2 = slice({1,2,3,4,5}, 2) --> {2,3,4,5}
s2 = slice({1,2,3,4,5}, , 4) --> {1,2,3,4}
```

##### `function vslice(sequence source, atom colno, object error_control=0)`
Performs a vertical slice on a nested sequence. **Rückgabe:** A **sequence**, usually of the same length as `source`, made of all the `source[x][colno]`.

```euphoria
include std/sequence.e as stdseq
s = vslice({{5,1}, {5,2}, {5,3}}, 2)
-- s is {1,2,3}

s = vslice({{5,1}, {5,2}, {5,3}}, 1)
-- s is {5,5,5}
```

##### `function patch(sequence target, sequence source, integer start, object filler = ' ')`
Changes a sequence slice, possibly with padding. **Rückgabe:** A **sequence**, which looks like `target`, but a slice starting at `start` equals `source`.

```euphoria
include std/sequence.e as stdseq
sequence source = "abc", target = "John Doe"
sequence s = patch(target, source, 11,'0')
-- s is now "John Doe00abc"
```

##### `function remove_all(object needle, sequence haystack)`
Removes all occurrences of some object from a sequence. **Rückgabe:** A **sequence**, of length at most `length(haystack)`, and which has the same elements, without any copy of `needle` left

```euphoria
include std/sequence.e as stdseq
s = remove_all( 1, {1,2,4,1,3,2,4,1,2,3} )
-- s is {2,4,3,2,4,2,3}
```

##### `function retain_all(object needles, sequence haystack)`
Keeps all occurrences of a set of objects from a sequence and removes all others. **Rückgabe:** A **sequence** containing only those objects from `haystack` that are also in `needles`.

```euphoria
include std/sequence.e as stdseq
s = retain_all( {1,3,5}, {1,2,4,1,3,2,4,1,2,3} ) --> {1,1,3,1,3}
s = retain_all("0123456789", "+34 (04) 555-44392") -> "340455544392"
```

##### `function filter(sequence source, object rid, object userdata = {}, object rangetype = "")`
Filters a sequence based on a user supplied comparator function. **Rückgabe:** A **sequence**, made of the elements in `source` which passed the comparitor test.

```euphoria
include std/sequence.e as stdseq
function mask_nums(atom a, object t)
    if sequence(t) then
        return 0
    end if
    return and_bits(a, t) != 0
end function

function even_nums(atom a, atom t)
    return and_bits(a,1) = 0
end function

constant data = {5,8,20,19,3,2,10}
filter(data, routine_id("mask_nums"), 1) --> {5,19,3}
filter(data, routine_id("mask_nums"), 2) -->{19, 3, 2, 10}
filter(data, routine_id("even_nums")) -->{8, 20, 2, 10}

-- Using 'in' and 'out' with sets.
filter(data, "in", {3,4,5,6,7,8}) -->{5,8,3}
filter(data, "out", {3,4,5,6,7,8}) -->{20,19,2,10}

-- Using 'in' and 'out' with ranges.
filter(data, "in",  {3,8}, "[]") --> {5,8,3}
filter(data, "in",  {3,8}, "[)") --> {5,3}
filter(data, "in",  {3,8}, "(]") --> {5,8}
filter(data, "in",  {3,8}, "()") --> {5}
filter(data, "out", {3,8}, "[]") --> {20,19,2,10}
filter(data, "out", {3,8}, "[)") --> {8,20,19,2,10}
filter(data, "out", {3,8}, "(]") --> {20,19,3,2,10}
filter(data, "out", {3,8}, "()") --> {8,20,19,3,2,10}
```

##### `function extract(sequence source, sequence indexes)`
Picks out from a sequence a set of elements according to the supplied set of indexes. **Rückgabe:** A **sequence**, of the same length as `indexes`.

```euphoria
include std/sequence.e as stdseq
s = extract({11,13,15,17},{3,1,2,1,4})
-- s is {15,11,13,11,17}
```

##### `function project(sequence source, sequence coords)`
Creates a list of sequences based on selected elements from sequences in the source. **Rückgabe:** A **sequence**, with the same length as `source`. Each of its elements is a sequence, the length of `coords`. Each innermost sequence is made of the elements from the corresponding source sub-sequence.

```euphoria
include std/sequence.e as stdseq
s = project({ "ABCD",  "789"},  {{1,2}, {3,1}, {2}})
-- s is {{"AB","CA","B"},{"78","97","8"}}
```

##### `function split(sequence st, object delim=' ', integer no_empty = 0, integer limit=0)`
Splits a sequence on separator delimiters into a number of sub-sequences. **Rückgabe:** A **sequence**, of sub-sequences of `source`. Delimiters are removed.

```euphoria
include std/sequence.e as stdseq
result = split("John Middle Doe")
-- result is {"John", "Middle", "Doe"}
```

##### `function split_any(sequence source, object delim=", \t|", integer limit=0, integer no_empty=0)`
Splits a sequence by any of the separators in the list of delimiters. If `limit` is `> 0` then limit the number of tokens that will be split to limit.

```euphoria
include std/sequence.e as stdseq
result = split_any("One,Two|Three Four") -- Default delims
-- result is {"One", "Two", "Three", "Four"}
result = split_any("192.168.1.103:8080", ".:") -- Using dot and colon
-- result is {"192","168","1","103","8080"}
result = split_any("One,Two|Three Four",, 2) -- limited to two splits
-- result is {"One", "Two", "Three Four"}
result = split_any(",One,,Two| Three|| Four,"  ) -- Allow Empty option
-- result is {"","One","","Two","","Three","","","Four",""}
result = split_any(",One,,Two| Three|| Four,",,,1) -- No Empty option
-- result is {"One", "Two", "Three", "Four"}
result = split_any(",One,,Two| Three|| Four,", "") -- Empty delimiters
-- result is {",One,,Two| Three|| Four,"}
```

##### `function join(sequence items, object delim=" ")`
Joins sequences together using a delimiter.

```euphoria
include std/sequence.e as stdseq
result = join({"John", "Middle", "Doe"})
-- result is "John Middle Doe"
```

##### `function breakup(sequence source, object size, integer style = BK_LEN)`
Breaks up a sequence into multiple sequences of a given length. **Rückgabe:** A **sequence**, of sequences.

```euphoria
include std/sequence.e as stdseq
s = breakup("5545112133234454", 4)
-- s is {"5545", "1121", "3323", "4454"}
```

##### `function flatten(sequence pSource, object pDelim={})`
Removes all nesting from a sequence, while retaining all its atoms. **Rückgabe:** A **sequence** that contains only atoms. It has all the atoms in `Source`.

```euphoria
include std/sequence.e as stdseq
s = flatten({{18, 19}, 45,  {18.4,     29.3}}) --> {18, 19, 45, 18.4, 29.3}
s = flatten({18, {19, {45}},{18.4, {}, 29.3}}) --> {18, 19, 45, 18.4, 29.3}
```

##### `function pivot(object data_p, object pivot_p = 0)`
Returns a sequence of three sub-sequences. The sub-sequences contain all the elements less than the supplied pivot value, equal to the pivot, and greater than the pivot. **Rückgabe:** A **sequence**, { {less than pivot}, {equal to pivot}, {greater than pivot} }

```euphoria
include std/sequence.e as stdseq
pivot( {7, 2, 8.5, 6, 6, -4.8, 6, 6, 3.341, -8, "text"}, 6 )
-- Ans: {{2, -4.8, 3.341, -8}, {6, 6, 6, 6}, {7, 8.5, "text"}}
pivot( {4, 1, -4, 6, -1, -7, 9, 10} )
-- Ans: {{-4, -1, -7}, {}, {4, 1, 6, 9, 10}}
pivot( 5 )
-- Ans: {{}, {}, {5}}
```

##### `function build_list(sequence source, object transformer, integer singleton = 1, object user_data = {})`
Implements "List Comprehension" or building a list based on the contents of another list. **Rückgabe:** A **sequence**, The new list of items.

```euphoria
include std/sequence.e as stdseq
function remitem(object x, sequence i, object q)
	if (x < q) then
		return {0} -- no output
	else
		return {1,x} -- copy 'x'
	end if
end function

sequence s
-- Remove negative elements (x < 0)
s = build_list({-3, 0, 1.1, -2, 2, 3, -1.5}, routine_id("remitem"), , 0)
-- s is {0, 1.1, 2, 3}
```

##### `function transform(sequence source_data, object transformer_rids)`
Transforms the input sequence by using one or more user-supplied transformers. **Rückgabe:** The source **sequence**, that has been transformed.

```euphoria
include std/sequence.e as stdseq
res = transform(" hello    ", {
    { routine_id("trim"), " ", 0 },
    routine_id("upper")
})
--> "HELLO"
```

##### `function transmute(sequence source_data, sequence current_items, sequence new_items, integer start=1, integer limit = length(source_data))`
Replaces all instances of any element from the `current_items` sequence that occur in the `source_data` sequence with the corresponding item from the `new_items` sequence. **Rückgabe:** A **sequence**, an updated version of `source_data`.

```euphoria
include std/sequence.e as stdseq
res = transmute("the school shoes", {{}, "sh", "th", "sch"}, "123")
  -- res becomes "2e 3ool 1oes"
```

##### `function sim_index(sequence A, sequence B)`
Calculates the similarity between two sequences. **Rückgabe:** An **atom**, the closer to zero, the more the two sequences are alike.

```euphoria
include std/sequence.e as stdseq
? sim_index("sit",      "sin")      --> 0.08784
? sim_index("sit",      "sat")      --> 0.32394
? sim_index("sit",      "skit")     --> 0.34324
? sim_index("sit",      "its")      --> 0.68293
? sim_index("sit",      "kit")      --> 0.86603

? sim_index("knitting", "knitting") --> 0.00000
? sim_index("kitting",  "kitten")   --> 0.09068
? sim_index("knitting", "knotting") --> 0.27717
? sim_index("knitting", "kitten")   --> 0.35332
? sim_index("abacus","zoological")  --> 0.76304
```

##### `function remove_subseq(sequence source_list, object alt_value = SEQ_NOALT)`
Removes all sub-sequences from the supplied sequence, optionally replacing them with a supplied alternative value. One common use is to remove all strings from a mixed set of numbers and strings. **Rückgabe:** A **sequence**, which contains only the atoms from `source_list` and optionally the `alt_value` where sub-sequences used to be.

```euphoria
include std/sequence.e as stdseq
sequence s = remove_subseq({4,6,"Apple",0.1, {1,2,3}, 4})
-- 's' is now {4, 6, 0.1, 4} -- length now 4
s = remove_subseq({4,6,"Apple",0.1, {1,2,3}, 4}, -1)
-- 's' is now {4, 6, -1, 0.1, -1, 4} -- length unchanged.
```

##### `function remove_dups(sequence source_data, integer proc_option = RD_PRESORTED)`
Removes duplicate elements. **Rückgabe:** A **sequence**, that contains only the unique elements from `source_data`.

```euphoria
include std/sequence.e as stdseq
sequence s = { 4,7,9,7,2,5,5,9,0,4,4,5,6,5}
? remove_dups(s, RD_INPLACE) --> {4,7,9,2,5,0,6}
? remove_dups(s, RD_SORT) --> {0,2,4,5,6,7,9}
? remove_dups(s, RD_PRESORTED) --> {4,7,9,7,2,5,9,0,4,5,6,5}
? remove_dups(sort(s), RD_PRESORTED) --> {0,2,4,5,6,7,9}
```

##### `function combine(sequence source_data, integer proc_option = COMBINE_SORTED)`
Combines all the sub-sequences into a single, optionally sorted, list. **Rückgabe:** A **sequence**, that contains all the elements from all the first-level of sub-sequences from `source_data`.

```euphoria
include std/sequence.e as stdseq
sequence s = { {4,7,9}, {7,2,5,9}, {0,4}, {5}, {6,5}}
combine(s, COMBINE_SORTED)   --> {0,2,4,4,5,5,5,6,7,7,9,9}
combine(s, COMBINE_UNSORTED) --> {4,7,9,7,2,5,9,0,4,5,6,5}
```

##### `function minsize(object source_data, integer min_size = floor(length(source_data) * 1.5), object new_data = 0)`
Ensures that the supplied sequence is at least the supplied minimum length. **Rückgabe:** A **sequence**. The padded sequence, unchanged if its size was not less than `min_size` on input.

```euphoria
include std/sequence.e as stdseq
sequence s
s = minsize({4,3,6,2,7,1,2}, 10, -1) --> {4,3,6,2,7,1,2,-1,-1,-1}
s = minsize({4,3,6,2,7,1,2},  5, -1) --> {4,3,6,2,7,1,2}
```

#### `std/map.e`

**Map (Hash Table)** · Namespace: `map` · **Routinen:** 26 · Quelle: [std/map.e](eu_include/std/map.e)

A **map** is a special array, often called an associative array or dictionary; in a map the data **values** (any Euphoria object) are indexed by **keys** (also any Euphoria object). When programming think in terms of *key:value* pairs.

##### `function calc_hash(object key_p, integer max_hash_p)`
Calculates a Hashing value from the supplied data. **Rückgabe:** An **integer**, the value of which depends only on the supplied data.

```euphoria
include std/map.e as map
integer h1
  -- calculate a hash value and ensure it will be a value from 1 to 4097.
  h1 = calc_hash( symbol_name, 4097 )
```

##### `function threshold(integer new_value_p = 0)`
Deprecated. **Rückgabe:** Zero..

```euphoria
include std/map.e as map
object res = map:threshold(0)
```

##### `function type_of(map the_map_p)`
Deprecated **Rückgabe:** Zero.

```euphoria
include std/map.e as map
object res = map:type_of({})
```

##### `procedure rehash(map the_map_p, integer requested_size_p = 0)`
Changes the width (that is the number of buckets) of a map.

```euphoria
include std/map.e as map
map:rehash({})
```

##### `function new(integer initial_size_p = DEFAULT_SIZE)`
Creates a new map data structure. **Rückgabe:** An empty **map**.

```euphoria
include std/map.e as map
map m = new()  -- m is now an empty map
  x = new()    -- the resources for the map previously stored in x are released automatically
  delete( m )  -- the resources for the map are released
```

##### `function new_extra(object the_map_p, integer initial_size_p = 8)`
Returns either the supplied map or a new map. **Rückgabe:** A **map**, If `m` is an existing map then it is returned otherwise this returns a new empty **map**.

```euphoria
include std/map.e as map
map m = new_extra( foo() ) -- If foo() returns a map it is used, otherwise
                             --  a new map is created.
```

##### `function compare(map map_1_p, map map_2_p, integer scope_p = 'd')`
Compares two maps to test equality. **Rückgabe:** An **integer**, * -1 if they are not equal. * 0 if they are literally the same map. * 1 if they contain the same keys and/or values.

```euphoria
include std/map.e as map
map map_1_p = foo()
  map map_2_p = bar()
  if compare(map_1_p, map_2_p, 'k') >= 0 then
       ... -- two maps have the same keys
```

##### `function has(map the_map_p, object key)`
Checks whether map has a given key. **Rückgabe:** An **integer**, 0 if not present, 1 if present.

```euphoria
include std/map.e as map
map the_map_p
  the_map_p = new()
  put(the_map_p, "name", "John")
  ? has(the_map_p, "name") -- 1
  ? has(the_map_p, "age")  -- 0
```

##### `function get(map the_map_p, object key, object default = 0)`
Retrieves the value associated to a key in a map. **Rückgabe:** An **object**, the value that corresponds to `the_key_p` in `the_map_p`. If `the_key_p` is not in `the_map_p`, `default_value_p` is returned instead.

```euphoria
include std/map.e as map
map ages
  ages = new()
  put(ages, "Andy", 12)
  put(ages, "Budi", 13)

  integer age
  age = get(ages, "Budi", -1)
  if age = -1 then
      puts(1, "Age unknown")
  else
      printf(1, "The age is %d", age)
  end if
```

##### `function nested_get(map the_map_p, sequence the_keys_p, object default_value_p = 0)`
Returns the value given a nested key.

```euphoria
include std/map.e as map
object res = map:nested_get({}, "status")
```

##### `procedure put(map the_map_p, object key, object val, object op = PUT, object deprecated = 0)`
Adds or updates an entry on a map.

```euphoria
include std/map.e as map
map ages
  ages = new()
  put(ages, "Andy", 12)
  put(ages, "Budi", 13)
  put(ages, "Budi", 14)

  -- ages now contains 2 entries: "Andy" => 12, "Budi" => 14
```

##### `procedure nested_put(map the_map_p, sequence the_keys_p, object the_value_p, integer operation_p = PUT, object deprecated_trigger_p = 0)`
Adds or updates an entry on a map.

```euphoria
include std/map.e as map
map city_population
city_population = new()
nested_put(city_population, {"United States", "California", "Los Angeles"},
    3819951 )
nested_put(city_population, {"Canada",        "Ontario",    "Toronto"},
    2503281 )
```

##### `procedure remove(map the_map_p, object key)`
Removes an entry with given key from a map.

```euphoria
include std/map.e as map
map the_map_p
  the_map_p = new()
  put(the_map_p, "Amy", 66.9)
  remove(the_map_p, "Amy")
  -- the_map_p is now an empty map again
```

##### `procedure clear(map the_map_p)`
Removes all entries in a map.

```euphoria
include std/map.e as map
map the_map_p
  the_map_p = new()
  put(the_map_p, "Amy", 66.9)
  put(the_map_p, "Betty", 67.8)
  put(the_map_p, "Claire", 64.1)
  ...
  clear(the_map_p)
  -- the_map_p is now an empty map again
```

##### `function size(map the_map_p)`
Returns the number of entries in a map. **Rückgabe:** An **integer**, the number of entries it has.

```euphoria
include std/map.e as map
map the_map_p
  put(the_map_p, 1, "a")
  put(the_map_p, 2, "b")
  ? size(the_map_p) -- outputs 2
```

##### `function statistics(map the_map_p)`
Retrieves characteristics of a map. **Rückgabe:** A  **sequence**, of 7 integers: * `NUM_ENTRIES` -- number of entries * `NUM_IN_USE` -- number of buckets in use * `NUM_BUCKETS` -- number of buckets * `LARGEST_BUCKET` -- size of largest bucket * `SMALLEST_BUCKET` -- size of smallest bucket * `AVERAGE_BUCKET` -- average size for a bucket * `STDEV_BUCKET` -- standard deviation for the bucket length series

```euphoria
include std/map.e as map
sequence s = statistics(mymap)
  printf(1, "The average size of the buckets is %d", s[AVERAGE_BUCKET])
```

##### `function keys(map the_map_p, integer sorted_result = 0)`
Returns all keys in a map. **Rückgabe:** A **sequence** made of all the keys in the map.

```euphoria
include std/map.e as map
map the_map_p
  the_map_p = new()
  put(the_map_p, 10, "ten")
  put(the_map_p, 20, "twenty")
  put(the_map_p, 30, "thirty")
  put(the_map_p, 40, "forty")

  sequence keys
  keys = keys(the_map_p) -- keys might be {20,40,10,30} or some other order
  keys = keys(the_map_p, 1) -- keys will be {10,20,30,40}
```

##### `function values(map the_map, object keys=0, object default_values=0)`
Returns values, without their keys, from a map. **Rückgabe:** A **sequence**, of all values stored in `the_map`.

```euphoria
include std/map.e as map
map the_map_p
  the_map_p = new()
  put(the_map_p, 10, "ten")
  put(the_map_p, 20, "twenty")
  put(the_map_p, 30, "thirty")
  put(the_map_p, 40, "forty")

  sequence values
  values = values(the_map_p)
  -- values might be {"twenty","forty","ten","thirty"}
  -- or some other order
```

##### `function pairs(map the_map, integer sorted_result = 0)`
Returns all key:value pairs in a map. **Rückgabe:** A **sequence**, of all key:value pairs stored in `the_map_p`. Each pair is a sub-sequence in the form `{key, value}`

```euphoria
include std/map.e as map
map the_map_p

the_map_p = new()
put(the_map_p, 10, "ten")
put(the_map_p, 20, "twenty")
put(the_map_p, 30, "thirty")
put(the_map_p, 40, "forty")

sequence keyvals
keyvals = pairs(the_map_p)
-- might be {{20,"twenty"},{40,"forty"},{10,"ten"},{30,"thirty"}}

keyvals = pairs(the_map_p, 1)
-- will be {{10,"ten"},{20,"twenty"},{30,"thirty"},{40,"forty"}}
```

##### `procedure optimize(map the_map_p, integer deprecated_max_p = 0, atom deprecated_grow_p = 0)`
Rehashes a map to increase performance. This procedure is deprecated in favor of `rehash`.

```euphoria
include std/map.e as map
map:optimize({})
```

##### `function load_map(object input_file_name)`
Loads a map from a file. **Rückgabe:** Either a **map**, with all the entries found in `file_name_p`, or **-1** if the file failed to open, or **-2** if the file is incorrectly formatted.

```euphoria
include std/error.e

object loaded
map AppOptions
sequence SavedMap = "c:\\myapp\\options.txt"

loaded = load_map(SavedMap)
if equal(loaded, -1) then
    crash("Map '%s' failed to open", SavedMap)
end iF

-- By now we know that it was loaded and a new map created,
-- so we can assign it to a 'map' variable.
AppOptions = loaded
if get(AppOptions, "verbose", 1) = 3 then
    ShowIntructions()
end if
```

##### `function save_map(map the_map_, object file_name_p, integer type_ = SM_TEXT)`
Saves a map to a file. **Rückgabe:** An **integer**, the number of keys saved to the file, or -1 if the save failed.

```euphoria
include std/error.e

map AppOptions
if save_map(AppOptions, "c:\myapp\options.txt") = -1
    crash("Failed to save application options")
end if

if save_map(AppOptions, "c:\myapp\options.dat", SM_RAW) = -1
    crash("Failed to save application options")
end if
```

##### `function copy(map source_map, object dest_map=0, integer put_operation = PUT)`
Duplicates a map. **Rückgabe:** If `dest_map`  was not provided, an exact duplicate of `source_map` otherwise `dest_map`, which does not have to be empty, is returned with the new values copied from `source_map`, according to the `put_operation` value.

```euphoria
include std/map.e as map
map m1 = new()
  put(m1, 1, "one")
  put(m1, 2, "two")

  map m2 = copy(m1)
  printf(1, "%s, %s\n", { get(m2, 1), get(m2, 2) })
  -- one, two

  put(m1, 1, "one hundred")
  printf(1, "%s, %s\n", { get(m1, 1), get(m1, 2) })
  -- one hundred, two

  printf(1, "%s, %s\n", { get(m2, 1), get(m2, 2) })
  -- one, two
```

##### `function new_from_kvpairs(sequence kv_pairs)`
Converts a set of key:value pairs to a map. **Rückgabe:** A **map**, containing the data from `kv_pairs`

```euphoria
include std/map.e as map
map m1 = new_from_kvpairs( {
    { "application", "Euphoria" },
    { "version", "4.0" },
    { "genre", "programming language" },
    { "crc", 0x4F71AE10 }
})

v = map:get(m1, "application") --> "Euphoria"
```

##### `function new_from_string(sequence kv_string)`
Converts a set of key:value pairs contained in a string to a map. **Rückgabe:** A **map**, containing the data from `kv_string`

```euphoria
include std/map.e as map
map m1 = new_from_string( read_file("xyz.config", TEXT_MODE))

printf(1, "%s\n", {map:get(m1, "application")}) --> "Euphoria"
printf(1, "%s\n", {map:get(m1, "genre")})       --> "programming language"
printf(1, "%s\n", {map:get(m1, "version")})     --> "4.0"
printf(1, "%s\n", {map:get(m1, "crc")})         --> "4F71AE10"
```

##### `function for_each(map source_map, integer user_rid, object user_data = 0, integer in_sorted_order = 0, integer signal_boundary = 0)`
Calls a user-defined routine for each of the items in a map. **Rückgabe:** An integer: 0 means that all the items were processed, and anything else is whatever was returned by the user routine to abort the `for_each` process.

```euphoria
include std/map.e
include std/math.e
include std/io.e

function Process_A(object k, object v, object d, integer pc)
    writefln("[] = []", {k, v})
    return 0
end function

function Process_B(object k, object v, object d, integer pc)
    if pc = 0 then
      writefln("The map is empty")
    else
      integer c
      c = abs(pc)
      if c = 1 then
          writefln("---[]---", {d}) -- Write the report title.
      end if
      writefln("[]: [:15] = []", {c, k, v})
      if pc < 0 then
          writefln(repeat('-', length(d) + 6), {}) -- Write the report end.
      end if
    end if
    return 0
end function

map m1 = new()
map:put(m1, "application", "Euphoria")
map:put(m1, "version", "4.0")
map:put(m1, "genre", "programming language")
map:put(m1, "crc", "4F71AE10")

-- Unsorted
map:for_each(m1, routine_id("Process_A"))
-- Sorted
map:for_each(m1, routine_id("Process_B"), "List of Items", 1)
```

#### `std/stack.e`

**Stack** · Namespace: `stack` · **Routinen:** 14 · Quelle: [std/stack.e](eu_include/std/stack.e)

(c) Copyright - See License.txt

##### `function new(integer typ = FILO)`
Creates a new stack. **Rückgabe:** An empty **stack**, note that the variable storing the stack must not be an integer.  The resources allocated for the stack will be automatically cleaned up if the reference count of the returned value drops to zero, or if passed in a call to `delete`.

```euphoria
include std/stack.e as stack
object res = stack:new(1)
```

##### `function is_empty(stack sk)`
Determines whether a stack is empty. **Rückgabe:** An **integer**, 1 if the stack is empty, else 0.

```euphoria
include std/stack.e as stack
object res = stack:is_empty(wert)
```

##### `function size(stack sk)`
Returns how many elements a stack has. **Rückgabe:** An **integer**, the number of elements in `sk`.

```euphoria
include std/stack.e as stack
object res = stack:size(wert)
```

##### `function at(stack sk, integer idx = 1)`
Fetches a value from the stack without removing it from the stack. **Rückgabe:** An **object**, the `idx`-th item of the stack.

```euphoria
include std/stack.e as stack
stack sk = new(FILO)

push(sk, 5)
push(sk, "abc")
push(sk, 2.3)

at(sk, 0)  --> 5
at(sk, -1) --> "abc"
at(sk, 1)  --> 2.3
at(sk, 2)  --> "abc"
```

##### `procedure push(stack sk, object value)`
Adds something to a stack.

```euphoria
include std/stack.e as stack
stack sk = new(FIFO)

push(sk,5)
push(sk,"abc")
push(sk, 2.3)
top(sk)  --> 5
last(sk) --> 2.3
```

##### `function top(stack sk)`
Retrieve the top element on a stack. **Rückgabe:** An **object**, the top element on a stack.

```euphoria
include std/stack.e as stack
stack sk = new(FILO)

push(sk, 5)
push(sk, "abc")
push(sk, 2.3)

top(sk) --> 2.3
```

##### `function last(stack sk)`
Retrieves the end element on a stack. **Rückgabe:** An **object**, the end element on a stack.

```euphoria
include std/stack.e as stack
stack sk = new(FILO)

push(sk,5)
push(sk,"abc")
push(sk, 2.3)

last(sk) --> 5
```

##### `function pop(stack sk, integer idx = 1)`
Removes an object from a stack. **Rückgabe:** An **item**, from the stack, which is also removed from the stack.

```euphoria
include std/stack.e as stack
stack sk = new(FIFO)
push(sk, 1)
push(sk, 2)
push(sk, 3)
? size(sk) -- 3
? pop(sk) -- 1
? size(sk) -- 2
? pop(sk) -- 2
? size(sk) -- 1
? pop(sk) -- 3
? size(sk) -- 0
? pop(sk) -- *error*
```

##### `function peek_top(stack sk, integer idx = 1)`
Gets an object, relative to the top, from a stack. **Rückgabe:** An **item**, from the stack, which is **not** removed from the stack.

```euphoria
include std/stack.e as stack
stack sk = new(FIFO)
push(sk, 1)
push(sk, 2)
push(sk, 3)
? peek_top(sk) -- 1
? peek_top(sk,2) -- 2
? peek_top(sk,3) -- 3
? peek_top(sk,4) -- *error*
? peek_top(sk, size(sk)) -- 3 (end item)
```

##### `function peek_end(stack sk, integer idx = 1)`
Gets an object, relative to the end, from a stack. **Rückgabe:** An **item**, from the stack, which is **not** removed from the stack.

```euphoria
include std/stack.e as stack
stack sk = new(FIFO)
push(sk, 1)
push(sk, 2)
push(sk, 3)
? peek_end(sk) -- 3
? peek_end(sk,2) -- 2
? peek_end(sk,3) -- 1
? peek_end(sk,4) -- *error*
? peek_end(sk, size(sk)) -- 3 (top item)
```

##### `procedure swap(stack sk)`
Swaps the top two elements of a stack. **Rückgabe:** A **copy**, of the original **stack**, with the top two elements swapped.

```euphoria
include std/stack.e as stack
stack sk = new(FILO)

push(sk, 5)
push(sk, "abc")
push(sk, 2.3)
push(sk, "")

? peek_top(sk, 1) --> ""
? peek_top(sk, 2) --> 2.3

swap(sk)

? peek_top(sk, 1) --> 2.3
? peek_top(sk, 2) --> ""
```

##### `procedure dup(stack sk)`
Repeats the top element of a stack.

```euphoria
include std/stack.e as stack
stack sk = new(FILO)

push(sk,5)
push(sk,"abc")
push(sk, "")

dup(sk)

peek_top(sk,1) --> ""
peek_top(sk,2) --> "abc"
size(sk)       --> 3

dup(sk)

peek_top(sk,1) --> ""
peek_top(sk,2) --> ""
peek_top(sk,3) --> "abc"
size(sk)       --> 4
```

##### `procedure set(stack sk, object val, integer idx = 1)`
Updates a value on the stack.

```euphoria
include std/stack.e as stack
stack:set(wert, 10)
```

##### `procedure clear(stack sk)`
Wipes out a stack.

```euphoria
include std/stack.e as stack
stack:clear(wert)
```

#### `std/search.e`

**Searching** · Namespace: `search` · **Routinen:** 18 · Quelle: [std/search.e](eu_include/std/search.e)

##### `function find_any(object needles, sequence haystack, integer start=1)`
Finds any element from a list inside a sequence. Returns the location of the first hit. **Rückgabe:** An **integer**, the smallest index in `haystack` of an element of `needles`, or 0 if no needle is found.

```euphoria
include std/search.e as search
location = find_any("aeiou", "John Smith", 3)
  -- location is 8
```

##### `function match_any(sequence needles, sequence haystack, integer start=1)`
Determines if any element from `needles` is in `haystack`. **Rückgabe:** An **integer**, 0 if no matches, 1 if any matches.

```euphoria
include std/search.e as search
ok = match_any("aeiou", "John Smith")
  -- okay is 1
  ok = match_any("xyz", "John Smith" )
  -- okay is 0
```

##### `function find_each(sequence needles, sequence haystack, integer start=1)`
Finds all instances of any element from the needle sequence that occur in the haystack sequence. Returns a list of indexes. **Rückgabe:** A **sequence**, the list of indexes into `haystack` that point to an element that is also in `needles`.

```euphoria
include std/search.e as search
location = find_each("aeiou", "John Smith", 3)
  -- location is {8}
```

##### `function find_all(object needle, sequence haystack, integer start=1)`
Finds all occurrences of an object inside a sequence, starting at some specified point. **Rückgabe:** A **sequence**, the list of all indexes no less than `start` of elements of `haystack` that equal `needle`. This sequence is empty if no match found.

```euphoria
include std/search.e as search
s = find_all('A', "ABCABAB")
-- s is {1,4,6}
```

##### `function find_all_but(object needle, sequence haystack, integer start = 1)`
Finds all non-occurrences of an object inside a sequence, starting at some specified point. **Rückgabe:** A **sequence**, the list of all indexes no less than `start` of elements of `haystack` that not equal to `needle`. This sequence is empty if `haystack` only consists of `needle`.

```euphoria
include std/search.e as search
s = find_all_but('A', "ABCABAB")
-- s is {2,3,5,7}
```

##### `function find_nested(object needle, sequence haystack, integer flags=0, integer rtn_id=types:NO_ROUTINE_ID)`
Finds any object (among a list) in a sequence of arbitrary shape at arbitrary nesting. **Rückgabe:** A possibly empty **sequence**, of results, one for each hit.

```euphoria
include std/search.e as search
sequence s = find_nested(3, {5, {4, {3, {2}}}})
-- s is {2 ,2 ,1}
```

##### `function rfind(object needle, sequence haystack, integer start=length(haystack))`
Finds a needle in a haystack in reverse order. **Rückgabe:** An **integer**, 0 if no instance of `needle` can be found on `haystack` before index `start`, or the highest such index otherwise.

```euphoria
include std/search.e as search
location = rfind(11, {5, 8, 11, 2, 11, 3})
-- location is set to 5
```

##### `function find_replace(object needle, sequence haystack, object replacement, integer max=0)`
Finds a `needle` in the `haystack`, and replaces all or upto `max` occurrences with `replacement`. **Rückgabe:** A **sequence**, the modified `haystack`.

```euphoria
include std/search.e as search
s = find_replace('b', "The batty book was all but in Canada.", 'c', 0)
-- s is "The catty cook was all cut in Canada."
```

##### `function match_replace(object needle, sequence haystack, object replacement, integer max=0)`
Finds a "needle" in a "haystack", and replace any, or only the first few, occurrences with a replacement. **Rückgabe:** A **sequence**, the modified `haystack`.

```euphoria
include std/search.e as search
s = match_replace("the", "the cat ate the food under the table", "THE", 0)
-- s is "THE cat ate THE food under THE table"
```

##### `function binary_search(object needle, sequence haystack, integer start_point = 1, integer end_point = 0)`
Finds a "needle" in an ordered "haystack". Start and end point can be given for the search. **Rückgabe:** An **integer**, either: # a positive integer `i`, which means `haystack[i]` equals `needle`. # a negative integer, `-i`, with `i` between adjusted start and end points. This means that `needle` is not in the searched slice of `haystack`, but would be at index `i` if it were there. # a negative integer `-i` with `i` out of the searched range. This means than `needle`might be either below the start point if `i` is below the start point, or above the end point if `i` is.

```euphoria
include std/search.e as search
object res = search:binary_search(wert, "")
```

##### `function match_all(sequence needle, sequence haystack, integer start=1)`
Matches all items of haystack in needle. **Rückgabe:** A **sequence**, of integers, the list of all lower indexes, not less than `start`, of all slices in `haystack` that equal `needle`. The list may be empty.

```euphoria
include std/search.e as search
s = match_all("the", "the dog chased the cat under the table.")
-- s is {1,16,30}
```

##### `function rmatch(sequence needle, sequence haystack, integer start=length(haystack))`
Tries to match a needle against some slice of a haystack in reverse order. **Rückgabe:** An **integer**, either 0 if no slice of `haystack` starting before `start` equals `needle`, else the highest lower index of such a slice.

```euphoria
include std/search.e as search
location = rmatch("the", "the dog ate the steak from the table.")
-- location is set to 28 (3rd 'the')
location = rmatch("the", "the dog ate the steak from the table.", -11)
-- location is set to 13 (2nd 'the')
```

##### `function begins(object sub_text, sequence full_text)`
Tests whether a sequence is the head of another one. **Rückgabe:** An **integer**, 1 if `sub_text` begins `full_text`, else 0.

```euphoria
include std/search.e as search
s = begins("abc", "abcdef")
-- s is 1
s = begins("bcd", "abcdef")
-- s is 0
```

##### `function ends(object sub_text, sequence full_text)`
Tests whether a sequence ends another one. **Rückgabe:** An **integer**, 1 if `sub_text` ends `full_text`, else 0.

```euphoria
include std/search.e as search
s = ends("def", "abcdef")
-- s is 1
s = begins("bcd", "abcdef")
-- s is 0
```

##### `function is_in_range(object item, sequence range_limits, sequence boundries = "[]")`
Tests to see if the `item` is in a range of values supplied by `range_limits`. **Rückgabe:** An **integer**, 0 if `item` is not in the `range_limits` otherwise it returns 1.

```euphoria
include std/search.e as search
if is_in_range(2, {2, 75}) then
      procA(user_data) -- Gets run (both limits included)
  end if
  if is_in_range(2, {2, 75}, "(]") then
      procA(user_data) -- Does not get run
  end if
```

##### `function is_in_list(object item, sequence list)`
Tests to see if the `item` is in a list of values supplied by `list`. **Rückgabe:** An **integer**,  0 if `item` is not in the `list`, otherwise it returns 1.

```euphoria
include std/search.e as search
if is_in_list(user_data, {100, 45, 2, 75, 121}) then
      procA(user_data)
  end if
```

##### `function lookup(object find_item, sequence source_list, sequence target_list, object def_value = 0)`
Returns the corresponding element from the target list if the supplied item is in the source list. **Rückgabe:** An **object** * If `find_item` is found in `source_list` then this is the corresponding element from `target_list` * If `find_item` is not in `source_list` then if `target_list` is longer than `source_list` then the last item in `target_list` is returned otherwise `def_value` is returned.

```euphoria
include std/search.e as search
lookup('a', "cat", "dog") --> 'o'
lookup('d', "cat", "dogx") --> 'x'
lookup('d', "cat", "dog") --> 0
lookup('d', "cat", "dog", -1) --> -1
lookup("ant", {"ant","bear","cat"}, {"spider","seal","dog","unknown"})
            --> "spider"
lookup("dog", {"ant","bear","cat"}, {"spider","seal","dog","unknown"})
            --> "unknown"
```

##### `function vlookup(object find_item, sequence grid_data, integer source_col, integer target_col, object def_value = 0)`
Returns the corresponding element from the target column if the supplied item is in a source grid column. **Rückgabe:** An **object**, * If `find_item` is found in the `source_col` column then this is the corresponding element from the `target_col` column.

```euphoria
include std/search.e as search
sequence grid
grid = {
       {"ant", "spider", "mortein"},
       {"bear", "seal", "gun"},
       {"cat", "dog", "ranger"},
       $
 }
vlookup("ant", grid, 1, 2, "?") --> "spider"
vlookup("ant", grid, 1, 3, "?") --> "mortein"
vlookup("seal", grid, 2, 3, "?") --> "gun"
vlookup("seal", grid, 2, 1, "?") --> "bear"
vlookup("mouse", grid, 2, 3, "?") --> "?"
```

#### `std/sort.e`

**Sorting** · Namespace: `stdsort` · **Routinen:** 5 · Quelle: [std/sort.e](eu_include/std/sort.e)

##### `function sort(sequence x, integer order = ASCENDING)`
Sorts the elements of a sequence into ascending order. **Rückgabe:** A **sequence**, a copy of the original sequence in ascending order

```euphoria
include std/sort.e as stdsort
constant student_ages = {18,21,16,23,17,16,20,20,19}
  sequence sorted_ages
  sorted_ages = sort( student_ages )
  -- result is {16,16,17,18,19,20,20,21,23}
```

##### `function custom_sort(integer custom_compare, sequence x, object data = {}, integer order = NORMAL_ORDER)`
Sorts the elements of a sequence according to a user-defined order. **Rückgabe:** A **sequence**, a copy of the original sequence in sorted order

```euphoria
include std/sort.e as stdsort
constant students = {{"Anne",18},   {"Bob",21},
                     {"Chris",16},  {"Diane",23},
                     {"Eddy",17},   {"Freya",16},
                     {"George",20}, {"Heidi",20},
                     {"Ian",19}}
sequence sorted_byage
function byage(object a, object b)
 ----- If the ages are the same, compare the names otherwise just compare ages.
    if equal(a[2], b[2]) then
        return compare(upper(a[1]), upper(b[1]))
    end if
    return compare(a[2], b[2])
end function

sorted_byage = custom_sort( routine_id("byage"), students )
-- result is {{"Chris",16}, {"Freya",16},
--            {"Eddy",17},  {"Anne",18},
--            {"Ian",19},   {"George",20},
--            {"Heidi",20}, {"Bob",21},
--            {"Diane",23}}

sorted_byage = custom_sort( routine_id("byage"), students,, REVERSE_ORDER )
-- result is {{"Diane",23}, {"Bob",21},
--            {"Heidi",20}, {"George",20},
--            {"Ian",19},   {"Anne",18},
--            {"Eddy",17},  {"Freya",16},
--            {"Chris",16}}
--
```

##### `function sort_columns(sequence x, sequence column_list)`
Sorts the rows in a sequence according to a user-defined column order. **Rückgabe:** A **sequence**, a copy of the original sequence in sorted order.

```euphoria
include std/sort.e as stdsort
sequence dirlist
  dirlist = dir("c:\\temp")
  sequence sorted
  -- Order is Size:descending, Name
  sorted = sort_columns( dirlist, {-D_SIZE, D_NAME} )
```

##### `function merge(sequence a, sequence b, integer compfunc = -1, object userdata = "")`
Merges two pre-sorted sequences into a single sequence. **Rückgabe:** A **sequence**, consisting of `a` and `b` merged together.

```euphoria
include std/sort.e as stdsort
sequence X,Y
  X = sort( {5,3,7,1,9,0} ) --> {0,1,3,5,7,9}
  Y = sort( {6,8,10,2} ) --> {2,6,8,10}
  ? merge(X,Y) --> {0,1,2,3,5,6,7,8,9,10}
```

##### `function insertion_sort(sequence s, object e = "",  integer compfunc = -1, object userdata = "")`
Sorts a sequence and optionally another object together. **Rückgabe:** A **sequence**, consisting of `s` and `e` sorted together.

```euphoria
include std/sort.e as stdsort
sequence X = {}
  while true do
     newdata = get_data()
     if compare(-1, newdata) then
        exit
     end if
     X = insertion_sort(X, newdata)
     process(new_data)
  end while
```

#### `std/types.e`

**Types - Extended** · Namespace: `types` · **Routinen:** 4 · Quelle: [std/types.e](eu_include/std/types.e)

##### `function char_test(object test_data, sequence char_set)`
Determines whether one or more characters are in a given character set. **Rückgabe:** An **integer**, 1 if all characters are allowed, else 0.

```euphoria
include std/types.e as types
char_test("ABCD", {{'A', 'D'}})
-- TRUE, every char is in the range 'A' to 'D'

char_test("ABCD", {{'A', 'C'}})
-- FALSE, not every char is in the range 'A' to 'C'

char_test("Harry", {{'a', 'z'}, {'D', 'J'}})
-- TRUE, every char is either in the range 'a' to 'z',
--       or in the range 'D' to 'J'

char_test("Potter", "novel")
-- FALSE, not every character is in the set 'n', 'o', 'v', 'e', 'l'
```

##### `procedure set_default_charsets()`
Sets all the defined character sets to their default definitions.

```euphoria
include std/types.e as types
set_default_charsets()
```

##### `function get_charsets()`
Gets the definition for each of the defined character sets. **Rückgabe:** A **sequence**, of pairs. The first element of each pair is the character set id ( such as `CS_Whitespace` ) and the second is the definition of that character set.

```euphoria
include std/types.e as types
sequence sets
sets = get_charsets()
```

##### `procedure set_charsets(sequence charset_list)`
Sets the definition for one or more defined character sets.

```euphoria
include std/types.e as types
set_charsets({{CS_Whitespace, " \t"}})
t_space('\n') --> FALSE

t_specword('$') --> FALSE
set_charsets({{CS_SpecWord, "_-#$%"}})
t_specword('$') --> TRUE
```

#### `std/utils.e`

**Utilities** · Namespace: `utils` · **Routinen:** 3 · Quelle: [std/utils.e](eu_include/std/utils.e)

##### `function iif(atom test, object ifTrue, object ifFalse)`
Used to embed an 'if' test inside an expression. `iif` stands for inline if or immediate if. **Rückgabe:** An object. Either `ifTrue` or `ifFalse` is returned depending on the value of `test`. Warning Note:\\ You must take care when using this function because just like all other Euphoria routines, this does not do any *lazy evaluation*. All parameter expressions are evaluated **before** the function is called, thus, it cannot be used when one of the parameters could fail to evaluate correctly. For example, this is an **improper** use of the `iif` statement~: The reason for this is that both `var[1]` and `var` will be evaluated. Therefore if `var` happens to be an atom, the `var[1]` statement will fail. \\In situations like this, it is better to use the *long* style.

```euphoria
include std/utils.e as utils
first = iif(sequence(var), var[1], var)
```

##### `function assign(integer i1, object val1, integer i2  = 0, object val2  = 0, integer i3  = 0, object val3  = 0, integer i4  = 0, object val4  = 0, integer i5  = 0, object val5  = 0, integer i6  = 0, object val6  = 0, integer i7  = 0, object val7  = 0, integer i8  = 0, object val8  = 0, integer i9  = 0, object val9  = 0, integer i10 = 0, object val10 = 0)`
Öffentliche Funktion `assign` aus `std/utils.e`.

```euphoria
include std/utils.e as utils
object res = utils:assign(1, wert)
```

##### `function iff(atom test, object ifTrue, object ifFalse)`
@nodoc@

```euphoria
include std/utils.e as utils
object res = utils:iff(10.5, wert, wert)
```

#### `std/flags.e`

**Flags** · Namespace: `flags` · **Routinen:** 2 · Quelle: [std/flags.e](eu_include/std/flags.e)

##### `function which_bit(object theValue)`
Tests if the supplied value has only a single bit on in its representation. **Rückgabe:** An **integer**, either 0 if it contains multiple bits, zero bits or is an invalid value, otherwise the bit number set. The right-most bit is position 1 and the leftmost bit is position 32.

```euphoria
include std/flags.e as flags
? which_bit(2) --> 2
? which_bit(0) --> 0
? which_bit(3) --> 0
? which_bit(4)          --> 3
? which_bit(17)         --> 0
? which_bit(1.7)        --> 0
? which_bit(-2)         --> 0
? which_bit("one")      --> 0
? which_bit(0x80000000) --> 32
```

##### `function flags_to_string(object flag_bits, sequence flag_names, integer expand_flags = 0)`
Returns a list of strings that represent the human-readable identities of the supplied flag or flags. **Rückgabe:** A sequence. This contains the name or names for each supplied flag value or values.

```euphoria
include std/console.e
sequence s
s = {
	{#00000000, "WS_OVERLAPPED"},
	{#80000000, "WS_POPUP"},
	{#40000000, "WS_CHILD"},
	{#20000000, "WS_MINIMIZE"},
	{#10000000, "WS_VISIBLE"},
	{#08000000, "WS_DISABLED"},
	{#44000000, "WS_CLIPPINGCHILD"},
	{#04000000, "WS_CLIPSIBLINGS"},
	{#02000000, "WS_CLIPCHILDREN"},
	{#01000000, "WS_MAXIMIZE"},
	{#00C00000, "WS_CAPTION"},
	{#00800000, "WS_BORDER"},
	{#00400000, "WS_DLGFRAME"},
	{#00100000, "WS_HSCROLL"},
	{#00200000, "WS_VSCROLL"},
	{#00080000, "WS_SYSMENU"},
	{#00040000, "WS_THICKFRAME"},
	{#00020000, "WS_MINIMIZEBOX"},
	{#00010000, "WS_MAXIMIZEBOX"},
	{#00300000, "WS_SCROLLBARS"},
	{#00CF0000, "WS_OVERLAPPEDWINDOW"},
	$
}
display( flags_to_string( {#0C20000,2,9,0}, s,1))
--> {
-->     "WS_BORDER",
-->     "WS_DLGFRAME",
-->     "WS_MINIMIZEBOX"
-->   },
-->   {
-->     "?"
-->   },
-->   {
-->     "?"
-->   },
-->   {
-->     "WS_OVERLAPPED"
-->   }
--> }
display( flags_to_string( #80000000, s))
--> {
-->   "WS_POPUP"
--> }
display( flags_to_string( #00C00000, s))
--> {
-->   "WS_CAPTION"
--> }
display( flags_to_string( #44000000, s))
--> {
-->   "WS_CLIPPINGCHILD"
--> }
display( flags_to_string( #44000000, s, 1))
--> {
-->   "WS_CHILD",
-->   "WS_CLIPSIBLINGS"
--> }
display( flags_to_string( #00000000, s))
--> {
-->   "WS_OVERLAPPED"
--> }
display( flags_to_string( #00CF0000, s))
--> {
-->   "WS_OVERLAPPEDWINDOW"
--> }
display( flags_to_string( #00CF0000, s, 1))
--> {
-->   "WS_BORDER",
-->   "WS_DLGFRAME",
-->   "WS_SYSMENU",
-->   "WS_THICKFRAME",
-->   "WS_MINIMIZEBOX",
-->   "WS_MAXIMIZEBOX"
--> }
```

#### `std/hash.e`

**Hashing Algorithms** · Namespace: `stdhash` · **Routinen:** 0 · Quelle: [std/hash.e](eu_include/std/hash.e)

*Dieses Modul exportiert Konstanten/Typen oder bündelt Submodule per `include` (keine eigenen Prozeduren/Funktionen).*

```euphoria
include std/hash.e as h
atom crc = hash("Euphorix", h:ADLER32)
```

### 2.8 Textverarbeitung, UTF-8, Regex & Lokalisierung

#### `std/text.e`

**Text Manipulation** · Namespace: `text` · **Routinen:** 15 · Quelle: [std/text.e](eu_include/std/text.e)

##### `function sprint(object x)`
Returns the representation of any Euphoria object as a string of characters. **Rückgabe:** A **sequence**, a string representation of `x`.

```euphoria
include std/text.e as text
s = sprint(12345)
-- s is "12345"
```

##### `function trim_head(sequence source, object what=" \t\r\n", integer ret_index = 0)`
Trims all items in the supplied set from the leftmost (start or head) of a sequence. **Rückgabe:** A **sequence**, if `ret_index` is zero, which is the trimmed version of `source`\\ A **integer**, if `ret_index` is not zero, which is index of the leftmost element in `source` that is not in `what`.

```euphoria
include std/text.e as text
object s
s = trim_head("\r\nSentence read from a file\r\n", "\r\n")
-- s is "Sentence read from a file\r\n"
s = trim_head("\r\nSentence read from a file\r\n", "\r\n", TRUE)
-- s is 3
```

##### `function trim_tail(sequence source, object what=" \t\r\n", integer ret_index = 0)`
Trims all items in the supplied set from the rightmost (end or tail) of a sequence. **Rückgabe:** A **sequence**, if `ret_index` is zero, which is the trimmed version of `source`\\ A **integer**, if `ret_index` is not zero, which is index of the rightmost element in `source` that is not in `what`.

```euphoria
include std/text.e as text
object s
s = trim_tail("\r\nSentence read from a file\r\n", "\r\n")
-- s is "\r\nSentence read from a file"
s = trim_tail("\r\nSentence read from a file\r\n", "\r\n", TRUE)
-- s is 27
```

##### `function trim(sequence source, object what=" \t\r\n", integer ret_index = 0)`
Trims all items in the supplied set from both the left end (head/start) and right end (tail/end) of a sequence. **Rückgabe:** A **sequence**, if `ret_index` is zero, which is the trimmed version of `source`\\ A **2-element sequence**, if `ret_index` is not zero, in the form `{left_index, right_index}` .

```euphoria
include std/text.e as text
object s
s = trim("\r\nSentence read from a file\r\n", "\r\n")
-- s is "Sentence read from a file"
s = trim("\r\nSentence read from a file\r\n", "\r\n", TRUE)
-- s is {3,27}
s = trim(" This is a sentence.\n")  -- Default is to trim off all " \t\r\n"
-- s is "This is a sentence."
```

##### `procedure set_encoding_properties(sequence en = "", sequence lc = "", sequence uc = "")`
Sets the table of lowercase and uppercase characters that is used by `lower` and `upper`

```euphoria
include std/text.e as text
set_encoding_properties( "Elvish", "aeiouy", "AEIOUY")
```

##### `function get_encoding_properties()`
Gets the table of lowercase and uppercase characters that is used by `lower` and `upper`. **Rückgabe:** A **sequence**, containing three items.\\ `{Encoding_Name, LowerCase_Set, UpperCase_Set}`

```euphoria
include std/text.e as text
encode_sets = get_encoding_properties()
```

##### `function lower(object x)`
Öffentliche Funktion `lower` aus `std/text.e`.

```euphoria
include std/text.e as text
object res = text:lower(10)
```

##### `function upper(object x)`
Converts an atom or sequence to upper case. **Rückgabe:** A **sequence**, the uppercase version of `x`

```euphoria
include std/text.e as text
s = upper("Euphoria")
-- s is "EUPHORIA"

a = upper('b')
-- a is 'B'

s = upper({"Euphoria", "Programming"})
-- s is {"EUPHORIA", "PROGRAMMING"}
```

##### `function proper(sequence x)`
Converts a text sequence to capitalized words. **Rückgabe:** A **sequence**, the Capitalized Version of `x`

```euphoria
include std/text.e as text
s = proper("euphoria programming language")
-- s is "Euphoria Programming Language"
s = proper("EUPHORIA PROGRAMMING LANGUAGE")
-- s is "Euphoria Programming Language"
s = proper({"EUPHORIA PROGRAMMING", "language", "rapid dEPLOYMENT", "sOfTwArE"})
-- s is {"Euphoria Programming", "Language", "Rapid Deployment", "Software"}
s = proper({'a', 'b', 'c'})
-- s is {'A', 'b', c'} -- "Abc"
s = proper({'a', 'b', 'c', 3.1472})
-- s is {'a', 'b', c', 3.1472} -- Unchanged because it contains a non-character.
s = proper({"abc", 3.1472})
-- s is {"Abc", 3.1472} -- The embedded text sequence is converted.
```

##### `function keyvalues(sequence source, object pair_delim = ";,", object kv_delim = ":=", object quotes =  "\"'`", object whitespace = " \t\n\r", integer haskeys = 1)`
Converts a string containing Key/Value pairs into a set of sequences, one per K/V pair. **Rückgabe:** A **sequence**, of pairs. Each pair is in the form `{key, value}`.

```euphoria
include std/text.e as text
s= keyvalues("foo=bar, qwe=1234, asdf='contains space, comma, and equal(=)'")
-- s is
-- {
--   {"foo", "bar"},
--   {"qwe", "1234"},
--   {"asdf", "contains space, comma, and equal(=)"}
--  }
```

##### `function escape(sequence s, sequence what="\"")`
Escapes special characters in a string. **Rückgabe:** An escaped `sequence` representing `s`.

```euphoria
include std/text.e as text
sequence s = escape("John \"Mc\" Doe")
puts(1, s)
-- output is: John \"Mc\" Doe
```

##### `function quote(sequence text_in, object quote_pair = {"\"", "\""}, integer esc = -1, t_text sp = "")`
Returns a quoted version of the first argument. **Rückgabe:** A **sequence**, the quoted version of `text_in`.

```euphoria
include std/text.e as text
-- Using the defaults. Output enclosed in double-quotes, no escapes and no specials.
s = quote("The small man")
-- 's' now contains '"the small man"' including the double-quote characters.
```

##### `function dequote(sequence text_in, object quote_pairs = {{"\"", "\""}}, integer esc = -1)`
Removes 'quotation' text from the argument. **Rückgabe:** A **sequence**, the original text but with 'quote' strings stripped of quotes.

```euphoria
include std/text.e as text
-- Using the defaults.
s = dequote("\"The small man\"")
-- 's' now contains "The small man"
```

##### `function format(sequence format_pattern, object arg_list = {})`
Öffentliche Funktion `format` aus `std/text.e`.

```euphoria
include std/text.e as text
object res = text:format("")
```

##### `function wrap(sequence content, integer width = 78, sequence wrap_with = "\n", sequence wrap_at = " \t")`
Wraps text to a column width. **Rückgabe:** Sequence containing wrapped text

```euphoria
include std/text.e as text
sequence result = wrap("Hello, World")
-- result = "Hello, World"
```

#### `std/utf8.e`

**UTF-8 String Engine (std/utf8.e)** · Namespace: `utf8` · **Routinen:** 16 · Quelle: [std/utf8.e](eu_include/std/utf8.e)

Powered by Java 25 Unicode and UTF-8 string manipulation engine. In Euphoria, string literals (`"Größe €"`) are stored as UTF-8 byte sequences: `length("Größe €")` returns `11` (byte count).

##### `function valid(sequence s)`
Return `1` if `s` is a valid UTF-8 byte sequence, `0` otherwise.

```euphoria
include std/utf8.e as utf8
object res = utf8:valid("")
```

##### `function len(sequence s)`
Return the number of Unicode characters (codepoints) in UTF-8 string `s`.

```euphoria
include std/utf8.e as utf8
object res = utf8:len("")
```

##### `function char_at(sequence s, integer idx)`
Return the `idx`-th Unicode character (1-based) as a UTF-8 string (e.g. `"ö"`).

```euphoria
include std/utf8.e as utf8
object res = utf8:char_at("", handle)
```

##### `function slice(sequence s, integer start_cp, integer end_cp)`
Extract a UTF-8 substring from character position `start_cp` to `end_cp` (1-based, inclusive). Never splits multi-byte UTF-8 characters.

```euphoria
include std/utf8.e as utf8
object res = utf8:slice("", 1, 1)
```

##### `function to_codepoints(sequence s)`
Decode a UTF-8 byte string into a sequence of Unicode codepoint integers (UTF-32), e.g. `"Größe"` -> `{71, 114, 246, 223, 101}`.

```euphoria
include std/utf8.e as utf8
object res = utf8:to_codepoints("")
```

##### `function from_codepoints(object cp_seq)`
Encode a sequence of Unicode codepoint integers (or a single codepoint atom) into a UTF-8 string.

```euphoria
include std/utf8.e as utf8
object res = utf8:from_codepoints(wert)
```

##### `function upper(sequence s)`
Convert a UTF-8 string to uppercase (supporting Unicode characters like `ä -> Ä`, `ö -> Ö`, `ü -> Ü`).

```euphoria
include std/utf8.e as utf8
object res = utf8:upper("")
```

##### `function lower(sequence s)`
Convert a UTF-8 string to lowercase (supporting Unicode characters like `Ä -> ä`, `Ö -> ö`, `Ü -> ü`).

```euphoria
include std/utf8.e as utf8
object res = utf8:lower("")
```

##### `function find(sequence needle, sequence haystack, integer start_cp = 1)`
Find the 1-based Unicode character (codepoint) position of `needle` inside `haystack`, starting at character `start_cp` (default `1`). Returns `0` if not found.

```euphoria
include std/utf8.e as utf8
object res = utf8:find({1, 2, 3}, "")
```

##### `function byte_length(sequence s)`
Return the number of UTF-8 bytes in `s` (alias for `length(s)`).

```euphoria
include std/utf8.e as utf8
object res = utf8:byte_length("")
```

##### `function strip_bom(sequence s)`
Remove a leading UTF-8 BOM (`{239, 187, 191}`) from `s` if present.

```euphoria
include std/utf8.e as utf8
object res = utf8:strip_bom("")
```

##### `function getc_utf8(integer fn)`
Read a single complete UTF-8 character (1 to 4 bytes) from open file handle `fn`. Returns the UTF-8 character as a string (e.g. `"€"` or `"ä"`), or `-1` at EOF.

```euphoria
include std/utf8.e as utf8
object res = utf8:getc_utf8(handle)
```

##### `function getc_codepoint(integer fn)`
Read a single complete Unicode codepoint integer (e.g. `8364` for `'€'`) from open file handle `fn`, or `-1` at EOF.

```euphoria
include std/utf8.e as utf8
object res = utf8:getc_codepoint(handle)
```

##### `function read_file(sequence path, integer remove_bom = 1)`
Read an entire UTF-8 file into a string. Automatically removes a leading UTF-8 BOM when `remove_bom = 1` (the default). Returns `-1` if the file cannot be opened.

```euphoria
include std/utf8.e as utf8
object res = utf8:read_file("beispiel.txt")
```

##### `function read_lines(sequence path, integer remove_bom = 1)`
Read all lines from a UTF-8 file as a sequence of UTF-8 strings (without trailing `\r` or `\n`). Automatically removes a leading UTF-8 BOM on the first line when `remove_bom = 1` (default). Returns `-1` if the file cannot be opened.

```euphoria
include std/utf8.e as utf8
object res = utf8:read_lines("beispiel.txt")
```

##### `function write_file(sequence path, sequence content, integer add_bom = 0)`
Write a UTF-8 string `content` to `path`. Optionally prepends a UTF-8 BOM when `add_bom = 1`. Returns `1` on success, `0` on failure.

```euphoria
include std/utf8.e as utf8
object res = utf8:write_file("beispiel.txt", "Euphorix")
```

#### `std/regex.e`

**Regular Expressions** · Namespace: `regex` · **Routinen:** 17 · Quelle: [std/regex.e](eu_include/std/regex.e)

Regular expressions in Euphoria are based on the PCRE (Perl Compatible Regular Expressions) library created by Philip Hazel. This document will detail the Euphoria interface to Regular Expressions, not really

##### `function option_spec_to_string(option_spec o)`
Converts an option spec to a string. This can be useful for debugging what options were passed in. Without it you have to convert a number to hex and lookup the constants in the source code.

```euphoria
include std/regex.e as regex
object res = regex:option_spec_to_string(wert)
```

##### `function error_to_string(integer i)`
Converts an regex error to a string. This can be useful for debugging and even something rough to give to the user incase of a regex failure.  It is preferable to a number.

```euphoria
include std/regex.e as regex
object res = regex:error_to_string(10)
```

##### `function new(string pattern, option_spec options=DEFAULT)`
Returns an allocated regular expression. **Rückgabe:** A **regex**, which other regular expression routines can work on or an atom to indicate an error. If an error, you can call `error_message` to get a detailed error message.

```euphoria
-- Bad Example
  include std/regex.e as re

  while sequence(line) do
      re:regex proper_name = re:new("[A-Z][a-z]+ [A-Z][a-z]+")
      if re:find(proper_name, line) then
          -- code
      end if
  end while
```

##### `function error_message(object re)`
Returns a text based error message. **Rückgabe:** An atom (0) when no error message exists, otherwise a sequence describing the error.

```euphoria
include std/regex.e
object r = regex:new("[A-Z[a-z]*")
if atom(r) then
  printf(1, "Regex failed to compile: %s\n", { regex:error_message(r) })
end if
```

##### `function escape(string s)`
Escapes special regular expression characters that may be entered into a search string from user input. **Rückgabe:** An escaped `sequence` representing `s`. Note: Special regex characters are~: {{{ . \ + * ? [ ^ ] $ ( ) { } = ! < > | : - }}}

```euphoria
include std/regex.e as re
sequence search_s = re:escape("Payroll is $***15.00")
-- search_s = "Payroll is \\$\\*\\*\\*15\\.00"
```

##### `function get_ovector_size(regex ex, integer maxsize=0)`
Returns the number of capturing subpatterns (the ovector size) for a regex. **Rückgabe:** An **integer**

```euphoria
include std/regex.e as regex
object res = regex:get_ovector_size(wert)
```

##### `function find(regex re, string haystack, integer from=1, option_spec options=DEFAULT, integer size = get_ovector_size(re, 30))`
Returns the first match of `re` in `haystack`. You can optionally start at the position `from`. **Rückgabe:** An **object**, which is either an atom of 0, meaning nothing matched or a sequence of index pairs.  These index pairs may be fewer than the number of groups specified.  These index pairs may be the invalid index pair `{0,0}`. The first pair is the starting and ending indeces of the sub-string that matches the expression.  This pair may be followed by indeces of the groups.  The groups are subexpressions in the regular expression surrounded by parenthesis (). Now, it is possible to get a match without having all of the groups match. This can happen when there is a quantifier after a group.  For example: `'([01])*'` or `'([01])?'`. In this case, the returned sequence of pairs will be missing the last group indeces for which there is no match. However, if the missing group is followed by a group that *does* match, `{0,0}` will be used as a place holder. You can ensure your groups match when your expression matches by keeping quantifiers inside your groups~: For example use: `'([01]?)'` instead of `'([01])?'`

```euphoria
include std/regex.e as re
  r = re:new("([A-Za-z]+) ([0-9]+)") -- John 20 or Jane 45
  object result = re:find(r, "John 20")

  -- The return value will be:
  -- {
  --    { 1, 7 }, -- Total match
  --    { 1, 4 }, -- First grouping "John" ([A-Za-z]+)
  --    { 6, 7 }  -- Second grouping "20" ([0-9]+)
  -- }
```

##### `function find_all(regex re, string haystack, integer from=1, option_spec options=DEFAULT, integer size = get_ovector_size(re, 30))`
Returns all matches of `re` in `haystack` optionally starting at the sequence position `from`. **Rückgabe:** A **sequence** of **sequences** that were returned by `find` and in the case of no matches this returns an empty **sequence**.

```euphoria
include std/regex.e as re
  constant re_number = re:new("[0-9]+")
  object matches = re:find_all(re_number, "10 20 30")

  -- matches is:
  -- {
  --     {{1, 2}},
  --     {{4, 5}},
  --     {{7, 8}}
  -- }
```

##### `function has_match(regex re, string haystack, integer from=1, option_spec options=DEFAULT)`
Determines if `re` matches any portion of `haystack`. **Rückgabe:** An **atom**, 1 if `re` matches any portion of `haystack` or 0 if not.

```euphoria
include std/regex.e as regex
object res = regex:has_match(wert, wert)
```

##### `function is_match(regex re, string haystack, integer from=1, option_spec options=DEFAULT)`
Determines if the entire `haystack` matches `re`. **Rückgabe:** An **atom**,  1 if `re` matches the entire `haystack` or 0 if not.

```euphoria
include std/regex.e as regex
object res = regex:is_match(wert, wert)
```

##### `function matches(regex re, string haystack, integer from=1, option_spec options=DEFAULT)`
Gets the matched text only. **Rückgabe:** Returns a **sequence** of strings, the first being the entire match and subsequent items being each of the captured groups or **ERROR_NOMATCH** of there is no match. The size of the sequence is the number of groups in the expression plus one (for the entire match). If `options` contains the bit `STRING_OFFSETS`, then the result is different. For each item, a sequence is returned containing the matched text, the starting index in `haystack` and the ending index in `haystack`.

```euphoria
include std/regex.e as re
  constant re_name = re:new("([A-Z][a-z]+) ([A-Z][a-z]+)")

  object matches = re:matches(re_name, "John Doe and Jane Doe")
  -- matches is:
  -- {
  --   "John Doe", -- full match data
  --   "John",     -- first group
  --   "Doe"       -- second group
  -- }

  matches = re:matches(re_name, "John Doe and Jane Doe", 1, re:STRING_OFFSETS)
  -- matches is:
  -- {
  --   { "John Doe", 1, 8 }, -- full match data
  --   { "John",     1, 4 }, -- first group
  --   { "Doe",      6, 8 }  -- second group
  -- }
```

##### `function all_matches(regex re, string haystack, integer from=1, option_spec options=DEFAULT)`
Gets the text of all matches. **Rückgabe:** Returns **ERROR_NOMATCH** if there are no matches, or a **sequence** of **sequences** of strings** if there is at least one match. In each member sequence of the returned sequence, the first string is the entire match and subsequent items being each of the captured groups.  The size of the sequence is the number of groups in the expression plus one (for the entire match).  In other words, each member of the return value will be of the same structure of that is returned by `matches`. If `options` contains the bit `STRING_OFFSETS`, then the result is different. In each member sequence, instead of each member being a string each member is itself a sequence containing the matched text, the starting index in `haystack` and the ending index in `haystack`.

```euphoria
include std/regex.e as re
  constant re_name = re:new("([A-Z][a-z]+) ([A-Z][a-z]+)")

  object matches = re:all_matches(re_name, "John Doe and Jane Doe")
  -- matches is:
  -- {
  --   {             -- first match
  --     "John Doe", -- full match data
  --     "John",     -- first group
  --     "Doe"       -- second group
  --   },
  --   {             -- second match
  --     "Jane Doe", -- full match data
  --     "Jane",     -- first group
  --     "Doe"       -- second group
  --   }
  -- }

  matches = re:all_matches(re_name, "John Doe and Jane Doe", , re:STRING_OFFSETS)
  -- matches is:
  -- {
  --   {                         -- first match
  --     { "John Doe",  1,  8 }, -- full match data
  --     { "John",      1,  4 }, -- first group
  --     { "Doe",       6,  8 }  -- second group
  --   },
  --   {                         -- second match
  --     { "Jane Doe", 14, 21 }, -- full match data
  --     { "Jane",     14, 17 }, -- first group
  --     { "Doe",      19, 21 }  -- second group
  --   }
  -- }
```

##### `function split(regex re, string text, integer from=1, option_spec options=DEFAULT)`
Splits a string based on a regex as a delimiter. **Rückgabe:** A **sequence** of string values split at the delimiter and if no delimiters were matched this **sequence** will be a one member sequence equal to `{text}`.

```euphoria
include std/regex.e as re
regex comma_space_re = re:new(`,\s`)
sequence data = re:split(comma_space_re,
                         "euphoria programming, source code, reference data")
-- data is
-- {
--   "euphoria programming",
--   "source code",
--   "reference data"
-- }
```

##### `function split_limit(regex re, string text, integer limit=0, integer from=1, option_spec options=DEFAULT)`
Öffentliche Funktion `split_limit` aus `std/regex.e`.

```euphoria
include std/regex.e as regex
object res = regex:split_limit(wert, "Euphorix")
```

##### `function find_replace(regex ex, string text, sequence replacement, integer from=1, option_spec options=DEFAULT)`
Replaces all matches of a regex with the replacement text. **Rückgabe:** A **sequence**, the modified `text`.  If there is no match with `re` the return value will be the same as `text` when it was passed in.

```euphoria
include std/regex.e
regex r = new(`([A-Za-z]+)\.([A-Za-z]+)`)
sequence details = find_replace(r, "hello.txt",
                                        `Filename: \U\1\e Extension: \U\2\e`)
-- details = "Filename: HELLO Extension: TXT"
```

##### `function find_replace_limit(regex ex, string text, sequence replacement, integer limit, integer from=1, option_spec options=DEFAULT)`
Replaces up to `limit` matches of `ex` in `text` except when `limit` is 0.  When `limit` is 0, this routine replaces all of the matches. **Rückgabe:** A **sequence**, the modified `text`.

```euphoria
include std/regex.e as regex
object res = regex:find_replace_limit(wert, "Euphorix", "", 1)
```

##### `function find_replace_callback(regex ex, string text, integer rid, integer limit=0, integer from=1, option_spec options=DEFAULT)`
Finds and then replaces text that is processed by a call back function. **Rückgabe:** A **sequence**, the modified `text`.

```euphoria
include std/text.e
function my_convert(sequence params)
    switch params[1] do
        case "1" then
            return "one "
        case "2" then
            return "two "
        case else
            return "unknown "
    end switch
end function

regex r = re:new(`\d`)
sequence result = re:find_replace_callback(r, "125",routine_id("my_convert"))
-- result = "one two unknown "


integer missing_data_flag = 0
regex r2 = re:new(`[A-Z][a-z]+ ([A-Z][a-z]+)?`)
function my_toupper( sequence params)
      -- here params[2] may be 0.
      return upper( params[1] )
end function

result = find_replace_callback(r2, "John Doe", routine_id("my_toupper"))
-- params[2] is "Doe"
-- result = "JOHN DOE"
printf(1, "result=%s\n", {result} )
result = find_replace_callback(r2, "Mary", routine_id("my_toupper"))
-- result = "MARY"
```

#### `std/wildcard.e`

**Wildcard Matching** · Namespace: `wildcard` · **Routinen:** 1 · Quelle: [std/wildcard.e](eu_include/std/wildcard.e)

##### `function is_match(sequence pattern, sequence string)`
Determines whether a string matches a pattern. The pattern may contain `*` and `?` wildcards. **Rückgabe:** An **integer**, TRUE if `string` matches `pattern`, else FALSE.

```euphoria
include std/wildcard.e as wildcard
i = is_match('*' & pattern & '*', string)
```

#### `std/convert.e`

**Data Type Conversion** · Namespace: `convert` · **Routinen:** 15 · Quelle: [std/convert.e](eu_include/std/convert.e)

##### `function int_to_bytes(atom x, integer size = 4)`
Converts an atom that represents an integer to a sequence of 4 bytes. **Rückgabe:** A **sequence**, of 4 bytes, lowest significant byte first.

```euphoria
include std/convert.e
sequence s = int_to_bytes(999)
?s
```

##### `function bytes_to_int(sequence s)`
Converts a sequence of at most 4 bytes into an atom. **Rückgabe:** An **atom**, the value of the concatenated bytes of `s`.

```euphoria
include std/convert.e as convert
atom int32

int32 = bytes_to_int({37,1,0,0})
-- int32 is 37 + 256*1 = 293
```

##### `function int_to_bits(atom x, integer nbits = 32)`
Extracts the lower bits from an integer. **Rückgabe:** A **sequence**, of length `nbits`, made of 1's and 0's.

```euphoria
include std/convert.e
sequence s = int_to_bits(177, 8)
-- s is {1,0,0,0,1,1,0,1} -- "reverse" order
```

##### `function bits_to_int(sequence bits)`
Converts a sequence of bits to an atom that has no fractional part. **Rückgabe:** A positive **atom**, whose machine representation was given by `bits`.

```euphoria
include std/convert.e as convert
a = bits_to_int({1,1,1,0,1})
-- a is 23 (binary 10111)
```

##### `function atom_to_float64(atom a)`
Converts an atom to a sequence of 8 bytes in IEEE 64-bit format. **Rückgabe:** A **sequence**, of 8 bytes, which can be poked in memory to represent `a`.

```euphoria
include std/convert.e
sequence bytes = atom_to_float64( 3.14159265359 )
? bytes
atom pi = float64_to_atom( bytes )
? pi

Result:

{234,46,68,84,251,33,9,64}
3.141592654
```

##### `function atom_to_float80(atom a)`
Öffentliche Funktion `atom_to_float80` aus `std/convert.e`.

```euphoria
include std/convert.e as convert
object res = convert:atom_to_float80(10)
```

##### `function float80_to_atom(sequence bytes)`
Öffentliche Funktion `float80_to_atom` aus `std/convert.e`.

```euphoria
include std/convert.e as convert
object res = convert:float80_to_atom("")
```

##### `function atom_to_float32(atom a)`
Converts an atom to a sequence of 4 bytes in IEEE 32-bit format. **Rückgabe:** A **sequence**, of 4 bytes, which can be poked in memory to represent `a`.

```euphoria
include std/convert.e
sequence bytes = atom_to_float32( 3.14159265359 )
? bytes
atom pi = float32_to_atom( bytes )
? pi

Result:

{219,15,73,64}
3.141592741
```

##### `function float64_to_atom(sequence_8 ieee64)`
Converts a sequence of 8 bytes in IEEE 64-bit format to an atom. **Rückgabe:** An **atom**, the same value as the FPU would see by peeking `ieee64` from RAM.

```euphoria
include std/convert.e as convert
object res = convert:float64_to_atom({1, 2, 3})
```

##### `function float32_to_atom(sequence_4 ieee32)`
Converts a sequence of 4 bytes in IEEE 32-bit format to an atom. **Rückgabe:** An **atom**, the same value as the FPU would see by peeking `ieee64` from RAM.

```euphoria
include std/convert.e as convert
object res = convert:float32_to_atom({1, 2, 3})
```

##### `function hex_text(sequence text)`
Converts a text representation of a hexadecimal number to an atom. **Rückgabe:** An **atom**, the numeric equivalent to `text`

```euphoria
include std/convert.e
include std/console.e
atom h1 = hex_text("-#3_4FA.00E_1BD")
?h1
display("h1 is:[]",h1)
atom h2 = hex_text("DEAD_BEEF")
?h2
display("h2 is:[]",h2)

Results:

-13562.00344
H1 is:-13562.0034444928
3735928559
H2 is:3735928559
```

##### `function set_decimal_mark(integer new_mark)`
Gets, and possibly sets, the decimal mark that `to_number` uses. **Rückgabe:** An **integer**, The current value, before `new_mark` changes it.

```euphoria
include std/convert.e
atom n1 = to_number("12,345.95")
? n1
set_decimal_mark(',')
atom n2 = to_number("12.345,95")
? n2

Result:

12345.95
12345.95
```

##### `function to_number(sequence text_in, integer return_bad_pos = 0)`
Converts the text into a number. **Rückgabe:** * an **atom**, If `return_bad_pos` is zero, the number represented by `text_in`. If `text_in` contains invalid characters, zero is returned.\\ * a **sequence**, If `return_bad_pos` is non-zero. If `return_bad_pos` is -1 it returns a 1-element sequence containing the spot inside `text_in` where conversion stopped. Otherwise it returns a 2-element sequence containing the number represented by `text_in` and either 0 or the position in `text_in` where conversion stopped.

```euphoria
include std/convert.e
object val
val = to_number("12.34")      ---> 12.34 -- No errors and no error return needed.
val = to_number("12.34", 1)   ---> {12.34, 0} -- No errors.
val = to_number("12.34", -1)  ---> 12.34 -- No errors.
val = to_number("12.34a", 1)  ---> {12.34, 6} -- Error at position 6
val = to_number("12.34a", -1) ---> {6} -- Error at position 6
val = to_number("12.34a")     ---> 0 because its not a valid number

val = to_number("#f80c")        --> 63500
val = to_number("#f80c.7aa")    --> 63500.47900390625
val = to_number("@1703")        --> 963
val = to_number("!101101")      --> 45
val = to_number("12_583_891")   --> 12583891
val = to_number("12_583_891%")  --> 125838.91
val = to_number("12,583,891%%") --> 12583.891
```

##### `function to_integer(object data_in, integer def_value = 0)`
Converts an object into a integer. **Rückgabe:** An **integer**, either the integer rendition of `data_in` or `def_value` if it has no integer value.

```euphoria
include std/convert.e
? to_integer(12)            --> 12
? to_integer(12.4)          --> 12
? to_integer("12")          --> 12
? to_integer("12.9")        --> 12

? to_integer("a12")         --> 0 (not a valid number)
? to_integer("a12",-1)      --> -1 (not a valid number)
? to_integer({"12"})        --> 0 (sub-sequence found)
? to_integer(#3FFFFFFF)     --> 1073741823
? to_integer(#3FFFFFFF + 1) --> 0 (too big for a Euphoria integer)
```

##### `function to_string(object data_in, integer string_quote = 0, integer embed_string_quote = '"')`
Converts an object into a text string. **Rückgabe:** A **sequence**. This is the string repesentation of `data_in`.

```euphoria
include std/convert.e
include std/console.e
display(to_string(12))           --> 12
display(to_string("abc"))        --> abc
display(to_string("abc",'"'))    --> "abc"
display(to_string(`abc\"`,'"'))  --> "abc\\\""
display(to_string({12,"abc",{4.5, -99}}))    --> {12, "abc", {4.5, -99}}
display(to_string({12,"abc",{4.5, -99}},,0)) --> {12, abc, {4.5, -99}}
```

#### `std/get.e`

**Input Routines** · Namespace: `stdget` · **Routinen:** 3 · Quelle: [std/get.e](eu_include/std/get.e)

##### `function get(integer file, integer offset=0, integer answer=GET_SHORT_ANSWER)`
Reads from an open file a human-readable string of characters representing a Euphoria object. Converts the string into the numeric value of that object. **Rückgabe:** A **sequence**, of length two (`GET_SHORT_ANSWER`) or four (`GET_LONG_ANSWER`) consisting of: * an integer, the return status. This is any of: `GET_SUCCESS` -- object was read successfully `GET_EOF` --     end of file before object was read completely `GET_FAIL` --    object is not syntactically correct `GET_NOTHING` -- nothing was read, even a partial object string, before end of input * an object, the value that was read. This is valid only if return status is `GET_SUCCESS`. * an integer, the number of characters read. On an error, this is the point at which the error was detected. * an integer, the amount of initial whitespace read before the first active character was found

```euphoria
include std/get.e as stdget
-- If he types 77.5, get(0) would return:
{GET_SUCCESS, 77.5}

-- whereas gets(0) would return:
"77.5\n"
```

##### `function value(sequence st, integer start_point=1, integer answer=GET_SHORT_ANSWER)`
Reads, from a string, a human-readable string of characters representing a Euphoria object. Converts the string into the numeric value of that object. **Rückgabe:** A **sequence**, of length two (`GET_SHORT_ANSWER`) or four (`GET_LONG_ANSWER`) made of: * an integer, the return status. This is any of `GET_SUCCESS` -- object was read successfully `GET_EOF` --     end of file before object was read completely `GET_FAIL` --    object is not syntactically correct `GET_NOTHING` -- nothing was read, even a partial object string, before end of input * an object, the value that was read. This is valid only if return status is `GET_SUCCESS`. * an integer, the number of characters read. On an error, this is the point at which the error was detected. * an integer, the amount of initial whitespace read before the first active character was found

```euphoria
include std/get.e as stdget
s = value("12345"}
s is {GET_SUCCESS, 12345}
```

##### `function defaulted_value(object st, object def, integer start_point=1)`
Calls the `value` function and returns the resulting value on success or the default default on failure. **Rückgabe:** * If `st`, is an atom then `def` is returned. * If calling `value(st)` is a success. then `value()[2]`, otherwise it will return the parameter `def`.

```euphoria
include std/get.e as stdget
object i = defaulted_value("10", 0)
-- i is 10

i = defaulted_value("abc", 39)
-- i is 39

i = defaulted_value(12, 42)
-- i is 42

i = defaulted_value("{1,2}", 42)
-- i is {1,2}
```

#### `std/pretty.e`

**Pretty Printing** · Namespace: `pretty` · **Routinen:** 2 · Quelle: [std/pretty.e](eu_include/std/pretty.e)

##### `procedure pretty_print(integer fn, object x, sequence options = PRETTY_DEFAULT)`
Prints an object to a file or device using braces `{ , , , }`, indentation, and multiple lines to show the structure.

```euphoria
include std/pretty.e as pretty
pretty_print(1, "ABC", {})

{65'A',66'B',67'C'}
```

##### `function pretty_sprint(object x, sequence options = PRETTY_DEFAULT)`
Formats an object using braces { , , , }, indentation, and multiple lines to show the structure. **Rückgabe:** A **sequence**, of printable characters, representing `x` in an human-readable form.

```euphoria
include std/pretty.e as pretty
object res = pretty:pretty_sprint(10)
```

#### `std/locale.e`

**Locale Routines** · Namespace: `locale` · **Routinen:** 13 · Quelle: [std/locale.e](eu_include/std/locale.e)

##### `procedure set_lang_path(object pp)`
Sets the language path.

```euphoria
include std/locale.e as locale
locale:set_lang_path(wert)
```

##### `function get_lang_path()`
Gets the language path. **Rückgabe:** An **object**, the current language path.

```euphoria
include std/locale.e as locale
object res = locale:get_lang_path()
```

##### `function lang_load(sequence filename)`
Loads a language file. **Rückgabe:** A language **map**, if successful. This is to be used when calling `translate`. If the load fails it returns a zero.

```euphoria
include std/locale.e as locale
object res = locale:lang_load("beispiel.txt")
```

##### `procedure set_def_lang(object langmap)`
Sets the default language (translation) map.

```euphoria
include std/locale.e as locale
set_def_lang( lang_load("appmsgs") )
```

##### `function get_def_lang()`
Gets the default language (translation) map. **Rückgabe:** An **object**, a language map, or zero if there is no default language map yet.

```euphoria
include std/locale.e as locale
object langmap = get_def_lang()
```

##### `function translate(sequence word, object langmap = 0, object defval="", integer mode = 0)`
Translates a word, using the current language file. **Rückgabe:** A **sequence**, the value associated with `word`, or `defval` if there is no association.

```euphoria
include std/locale.e as locale
sequence newword
newword = translate(msgtext)
if length(msgtext) = 0 then
   error_message(msgtext)
else
   error_message(newword)
end if
```

##### `function trsprintf(sequence fmt, sequence data, object langmap = 0)`
Returns a formatted string with automatic translation performed on the parameters. **Rückgabe:** A **sequence**, the formatted result.

```euphoria
include std/locale.e as locale
-- Assuming a language has been loaded and
--   "greeting" translates as '%s %s, %s'
--   "hello"  translates as "G'day"
--   "how are you today" translates as "How's the family?"
sequence UserName = "Bob"
sequence result = trsprintf( "greeting", {"hello", "__" & UserName, "how are you today"})
   --> "G'day Bob, How's the family?"
```

##### `function set(sequence new_locale)`
Sets the computer locale, and possibly loads an appropriate translation file. **Rückgabe:** An **integer**, either 0 on failure or 1 on success.

```euphoria
include std/locale.e as locale
object res = locale:set("")
```

##### `function get()`
Gets the current locale string. **Rückgabe:** A **sequence**, a locale string.

```euphoria
include std/locale.e as locale
object res = locale:get()
```

##### `function money(object amount)`
Converts an amount of currency into a string representing that amount. **Rückgabe:** A **sequence**, a string that writes out `amount` of current currency.

```euphoria
include std/locale.e as locale
-- Assuming an en_US locale
money(1020.5) -- returns"$1,020.50"
```

##### `function number(object num)`
Converts a number into a string representing that number. **Rückgabe:** A **sequence**, a string that writes out `num`.

```euphoria
include std/locale.e as locale
-- Assuming an en_US locale
number(1020.5) -- returns "1,020.50"
```

##### `function datetime(sequence fmt, datetime:datetime dtm)`
Formats a date according to current locale. **Rückgabe:** A **sequence**, representing the formatted date.

```euphoria
include std/datetime.e

datetime("Today is a %A", datetime:now())
```

##### `function get_text(integer MsgNum, sequence LocalQuals = {}, sequence DBBase = "teksto")`
Gets the text associated with the message number in the requested locale. **Rückgabe:** A string **sequence**, the text associated with the message number and locale.\\ The **integer** zero, if associated text can not be found for any reason.

```euphoria
include std/locale.e as locale
object res = locale:get_text("Euphorix")
```

#### `std/localeconv.e`

**std/localeconv.e** · Namespace: `localconv` · **Routinen:** 3 · Quelle: [std/localeconv.e](eu_include/std/localeconv.e)

##### `function canonical(sequence new_locale)`
Get canonical name for a locale. **Rückgabe:** A **sequence**, either the translated locale on success or `new_locale` on failure.

```euphoria
include std/localeconv.e as localconv
object res = localconv:canonical("")
```

##### `function decanonical(sequence new_locale)`
Gets the translation of a locale string for current platform. **Rückgabe:** A **sequence**, either the translated locale on success or `new_locale` on failure.

```euphoria
include std/localeconv.e as localconv
object res = localconv:decanonical("")
```

##### `function canon2win(sequence new_locale)`
Gets the translation of a canoncial locale string for the *Windows* platform. **Rückgabe:** A **sequence**, either the Windows native locale name on success or "C" on failure.

```euphoria
include std/localeconv.e as localconv
object res = localconv:canon2win("")
```

#### `std/lcid.e`

**std/lcid.e** · Namespace: `lcid` · **Routinen:** 0 · Quelle: [std/lcid.e](eu_include/std/lcid.e)

*Dieses Modul exportiert Konstanten/Typen oder bündelt Submodule per `include` (keine eigenen Prozeduren/Funktionen).*

```euphoria
include std/lcid.e
```

### 2.9 I/O, Dateisystem, Konsole, Grafik & Datum/Zeit

#### `std/io.e`

**I/O** · Namespace: `io` · **Routinen:** 19 · Quelle: [std/io.e](eu_include/std/io.e)

##### `function get_bytes(integer fn, integer n)`
Reads the next bytes from a file. **Rückgabe:** A **sequence**, of length at most `n`, made of the bytes that could be read from the file.

```euphoria
include std/io.e as io
integer fn
    fn = open("temp", "rb")  -- an existing file

    sequence whole_file
    whole_file = {}

    sequence chunk

    while 1 do
        chunk = get_bytes(fn, 100) -- read 100 bytes at a time
        whole_file &= chunk        -- chunk might be empty, that's ok
        if length(chunk) < 100 then
            exit
        end if
    end while

    close(fn)
    ? length(whole_file)  -- should match DIR size of "temp"
```

##### `function get_integer32(integer fh)`
Reads the next four bytes from a file and returns them as a single integer. **Rückgabe:** An **atom**, between `-1` and `power(2,32)-1`, made of the bytes that could be read from the file. When an end of file is encountered, it returns `-1`.

```euphoria
include std/io.e as io
integer fn
    fn = open("temp", "rb")  -- an existing file

    atom file_type_code
    file_type_code = get_integer32(fn)
```

##### `function get_integer16(integer fh)`
Reads the next two bytes from a file and returns them as a single integer. **Rückgabe:** An **integer**, made of the bytes that could be read from the file. When an end of file is encountered, it returns `-1`.

```euphoria
include std/io.e as io
integer fn
    fn = open("temp", "rb")  -- an existing file

    atom file_type_code
    file_type_code = get_integer16(fn)
```

##### `procedure put_integer32(integer fh, atom val)`
Writes the supplied integer as four bytes to a file.

```euphoria
include std/io.e as io
integer fn
    fn = open("temp", "wb")

    put_integer32(fn, 1234)
```

##### `procedure put_integer16(integer fh, atom val)`
Writes the supplied integer as two bytes to a file.

```euphoria
include std/io.e as io
integer fn
    fn = open("temp", "wb")

    put_integer16(fn, 1234)
```

##### `function get_dstring(integer fh, integer delim = 0)`
Read a delimited byte string from an opened file. **Rückgabe:** An **sequence**, made of the bytes that could be read from the file.

```euphoria
include std/io.e as io
integer fn
    fn = open("temp", "rb")  -- an existing file

    sequence text
    text = get_dstring(fn)	-- Get a zero-delimited string
    text = get_dstring(fn, '$')	-- Get a '$'-delimited string
```

##### `function seek(file_number fn, file_position pos)`
Seek (move) to any byte position in a file. **Rückgabe:** An **integer**, 0 on success, 1 on failure.

```euphoria
include std/io.e

integer fn
fn = open("my.data", "rb")
-- read and display first line of file 3 times:
for i = 1 to 3 do
    puts(STDOUT, gets(fn))
    if seek(fn, 0) then
        puts(STDOUT, "rewind failed!\n")
    end if
end for
```

##### `function where(file_number fn)`
Retrieves the current file position for an opened file or device. **Rückgabe:** An **atom**, the current byte position in the file.

```euphoria
include std/io.e as io
object res = io:where(handle)
```

##### `procedure flush(file_number fn)`
Forces writing any buffered data to an open file or device.

```euphoria
include std/io.e as io
f = open("file.log", "w")
puts(f, "Record#1\n")
puts(STDOUT, "Press Enter when ready\n")

flush(f)  -- This forces "Record #1" into "file.log" on disk.
          -- Without this, "file.log" will appear to have
          -- 0 characters when we stop for keyboard input.

s = gets(0) -- wait for keyboard input
```

##### `function lock_file(file_number fn, lock_type t, byte_range r={})`
Locks a file so access is restricted. **Rückgabe:** An **integer**, 0 on failure, 1 on success.

```euphoria
include std/io.e as io
public enum
    LOCK_SHARED,
    LOCK_EXCLUSIVE
```

##### `procedure unlock_file(file_number fn, byte_range r={})`
Unlock (a portion of) an open file.

```euphoria
include std/io.e as io
io:unlock_file(handle)
```

##### `function read_lines(object file)`
Reads the contents of a file as a sequence of lines. **Rückgabe:** -1 on error or a **sequence**, made of lines from the file, as `gets` could read them.

```euphoria
include std/io.e as io
data = read_lines("my_file.txt")
-- data contains the entire contents of ##my_file.txt##, 1 sequence per line:
-- {"Line 1", "Line 2", "Line 3"}
```

##### `function process_lines(object file, integer proc, object user_data = 0)`
Processes the contents of a file, one line at a time. **Rückgabe:** An object. If 0 then all the file was processed successfully. Anything else means that something went wrong and this is whatever value was returned by `proc`.

```euphoria
include std/io.e as io
-- Format each supplied line according to the format pattern supplied as well.
function show(sequence aLine, integer line_no, object data)
  writefln( data[1], {line_no, aLine})
  if data[2] > 0 and line_no = data[2] then
  	return 1
  else
  	return 0
  end if
end function
-- Show the first 20 lines.
process_lines("sample.txt", routine_id("show"), {"[1z:4] : [2]", 20})
```

##### `function write_lines(object file, sequence lines)`
Write a sequence of lines to a file. **Rückgabe:** An **integer**, 1 on success, -1 on failure.

```euphoria
include std/io.e as io
if write_lines("data.txt", {"This is important data", "Goodbye"}) != -1 then
    puts(STDERR, "Failed to write data\n")
end if
```

##### `function append_lines(sequence file, sequence lines)`
Appends a sequence of lines to a file. **Rückgabe:** An **integer**, 1 on success, -1 on failure.

```euphoria
include std/io.e as io
if append_lines("data.txt", {"This is important data", "Goodbye"}) != -1 then
    puts(STDERR, "Failed to append data\n")
end if
```

##### `function read_file(object file, integer as_text = BINARY_MODE)`
Reads the contents of a file as a single sequence of bytes. **Rückgabe:** A **sequence**, holding the entire file. Comments * When using `BINARY_MODE`, each byte in the file is returned as an element in the return sequence. * When not using `BINARY_MODE`, the file will be interpreted as a text file. This means that all line endings will be transformed to a single `0x0A` character and the first `0x1A` character (Control+Z) will indicate the end of file (all data after this will not be returned to the caller.)

```euphoria
include std/io.e as io
data = read_file("my_file.txt")
-- data contains the entire contents of ##my_file.txt##
```

##### `function write_file(object file, sequence data, integer as_text = BINARY_MODE)`
Write a sequence of bytes to a file. **Rückgabe:** An **integer**, 1 on success, -1 on failure.

```euphoria
include std/io.e as io
if write_file("data.txt", "This is important data\nGoodbye") = -1 then
    puts(STDERR, "Failed to write data\n")
end if
```

##### `procedure writef(object fm, object data={}, object fn = 1, object data_not_string = 0)`
Writes formatted text to a file.

```euphoria
include std/io.e as io
-- To console
writef("Today is [4], [u2:3] [3:02], [1:4].",
       {Year, MonthName, Day, DayName})
-- To "sample.txt"
writef("Today is [4], [u2:3] [3:02], [1:4].",
       {Year, MonthName, Day, DayName}, "sample.txt")
-- To "sample.dat"
integer dat = open("sample.dat", "w")
writef("Today is [4], [u2:3] [3:02], [1:4].",
       {Year, MonthName, Day, DayName}, dat)
-- Appended to "sample.log"
writef("Today is [4], [u2:3] [3:02], [1:4].",
       {Year, MonthName, Day, DayName}, {"sample.log", "a"})
-- Simple message to console
writef("A message")
-- Another console message
writef(STDERR, "This is a []", "message")
-- Outputs two numbers
writef(STDERR, "First [], second []", {65, 100}, 1)
     -- Note that {65, 100} is also "Ad"
```

##### `procedure writefln(object fm, object data={}, object fn = 1, object data_not_string = 0)`
Writes formatted text to a file, ensuring that a new line is also output.

```euphoria
include std/io.e as io
-- To console
writefln("Today is [4], [u2:3] [3:02], [1:4].",
         {Year, MonthName, Day, DayName})
-- To "sample.txt"
writefln("Today is [4], [u2:3] [3:02], [1:4].",
         {Year, MonthName, Day, DayName}, "sample.txt")
-- Appended to "sample.log"
writefln("Today is [4], [u2:3] [3:02], [1:4].",
         {Year, MonthName, Day, DayName}, {"sample.log", "a"})
```

#### `std/filesys.e`

**File System** · Namespace: `filesys` · **Routinen:** 37 · Quelle: [std/filesys.e](eu_include/std/filesys.e)

Cross platform file operations for Euphoria

##### `function dir(sequence name)`
Returns directory information for the specified file or directory. **Rückgabe:** An **object**,  -1 if no match found, else a sequence of sequence entries

```euphoria
include std/filesys.e as filesys
public constant
    -- File Attributes
    D_NAME       = 1,
    D_ATTRIBUTES = 2,
    D_SIZE       = 3,
    D_YEAR       = 4,
    D_MONTH      = 5,
    D_DAY        = 6,
    D_HOUR       = 7,
    D_MINUTE     = 8,
    D_SECOND     = 9,
    D_MILLISECOND = 10,
    D_ALTNAME    = 11
```

##### `function current_dir()`
Return the name of the current working directory. **Rückgabe:** A **sequence**, the name of the current working directory

```euphoria
include std/filesys.e as filesys
sequence s
s = current_dir()
-- s would have "C:\EUPHORIA\DOC" if you were in that directory
```

##### `function chdir(sequence newdir)`
Sets a new value for the current directory. **Rückgabe:** An **integer**, `0` on failure, `1` on success.

```euphoria
include std/filesys.e as filesys
if chdir("c:\\euphoria") then
    f = open("readme.doc", "r")
else
    puts(STDERR, "Error: No euphoria directory?\n")
end if
```

##### `function walk_dir(sequence path_name, object your_function, integer scan_subdirs = types:FALSE, object dir_source = types:NO_ROUTINE_ID)`
Generalized Directory Walker **Rückgabe:** An **object**, * `0` on success * `W_BAD_PATH`  an error occurred * anything else the custom function returned something to stop `walk_dir`.

```euphoria
include std/filesys.e as filesys
function look_at(sequence path_name, sequence item)
-- this function accepts two sequences as arguments
-- it displays all C/C++ source files and their sizes
    if find('d', item[D_ATTRIBUTES]) then
        -- Ignore directories
        if find('s', item[D_ATTRIBUTES]) then
           return W_SKIP_DIRECTORY -- Don't recurse a system directory
        else
           return 0 -- Keep processing as normal
        end if
    end if
    if not find(fileext(item[D_NAME]), {"c","h","cpp","hpp","cp"}) then
        return 0 -- ignore non-C/C++ files
    end if
    printf(STDOUT, "%s%s%s: %d\n",
           {path_name, {SLASH}, item[D_NAME], item[D_SIZE]})
    return 0 -- keep going
end function

function mysort(sequence path)
	object d

	d = dir(path)
	if atom(d) then
		return d
	end if
	-- Sort in descending file size.
 return sort_columns(d, {-D_SIZE})
end function

exit_code = walk_dir("C:\\MYFILES\\", routine_id("look_at"), TRUE,
                                                        routine_id("mysort"))
```

##### `function create_directory(sequence name, integer mode=448, integer mkparent = 1)`
Creates a new directory. **Rückgabe:** An **integer**, `0` on failure, `1` on success.

```euphoria
include std/filesys.e as filesys
if not create_directory("the_new_folder") then
		crash("Filesystem problem - could not create the new folder")
end if

-- This example will also create "myapp/" and "myapp/interface/"
-- if they don't exist.
if not create_directory("myapp/interface/letters") then
		crash("Filesystem problem - could not create the new folder")
end if

-- This example will NOT create "myapp/" and "myapp/interface/"
-- if they don't exist.
if not create_directory("myapp/interface/letters",,0) then
		crash("Filesystem problem - could not create the new folder")
end if
```

##### `function create_file(sequence name)`
Create a new file. **Rückgabe:** An **integer**, `0` on failure, `1` on success.

```euphoria
include std/filesys.e as filesys
if not create_file("the_new_file") then
		crash("Filesystem problem - could not create the new file")
end if
```

##### `function delete_file(sequence name)`
Deletes a file. **Rückgabe:** An **integer**, `0` on failure, `1` on success.

```euphoria
include std/filesys.e as filesys
object res = filesys:delete_file("Euphorix")
```

##### `function curdir(integer drive_id = 0)`
Returns the current directory, with a trailing SLASH **Rückgabe:** A **sequence**, the current directory.

```euphoria
include std/filesys.e as filesys
res = curdir('D') -- Find the current directory on the D: drive.
-- res might be "D:\backup\music\"
res = curdir()    -- Find the current directory on the current drive.
-- res might be "C:\myapp\work\"
```

##### `function init_curdir()`
Returns the original current directory. **Rückgabe:** A **sequence**, the current directory at the time the program started running.

```euphoria
include std/filesys.e as filesys
res = init_curdir() -- Find the original current directory.
```

##### `function clear_directory(sequence path, integer recurse = 1)`
Clears (deletes) a directory of all files, but retaining sub-directories. **Rückgabe:** An **integer**, `0` on failure, otherwise the number of files plus `1` .

```euphoria
include std/filesys.e as filesys
integer cnt = clear_directory("the_old_folder")
if cnt = 0 then
		crash("Filesystem problem - could not remove one or more of the files.")
end if
printf(1, "Number of files removed: %d\n", cnt - 1)
```

##### `function remove_directory(sequence dir_name, integer force=0)`
Removes a directory. **Rückgabe:** An **integer**, `0` on failure, `1` on success.

```euphoria
include std/filesys.e as filesys
if not remove_directory("the_old_folder") then
		crash("Filesystem problem - could not remove the old folder")
end if
```

##### `function pathinfo(sequence path, integer std_slash = 0)`
Parses a fully qualified pathname. **Rückgabe:** A **sequence**, of length five. Each of these elements is a string: * The path name. For *Windows* this excludes the drive id. * The full unqualified file name * the file name, without extension * the file extension * the drive id

```euphoria
include std/filesys.e as filesys
-- WINDOWS
info = pathinfo("C:\\euphoria\\docs\\readme.txt")
-- info is {"C:\\euphoria\\docs", "readme.txt", "readme", "txt", "C"}
```

##### `function dirname(sequence path, integer pcd = 0)`
Returns the directory name of a fully qualified filename. **Rückgabe:** A **sequence**, the full file name part of `path`.

```euphoria
include std/filesys.e as filesys
fname = dirname("/opt/euphoria/docs/readme.txt")
-- fname is "/opt/euphoria/docs"
```

##### `function pathname(sequence path)`
Returns the directory name of a fully qualified filename. **Rückgabe:** A **sequence**, the full file name part of `path`.

```euphoria
include std/filesys.e as filesys
fname = dirname("/opt/euphoria/docs/readme.txt")
-- fname is "/opt/euphoria/docs"
```

##### `function filename(sequence path)`
Returns the file name portion of a fully qualified filename. **Rückgabe:** A **sequence**, the file name part of `path`.

```euphoria
include std/filesys.e as filesys
fname = filename("/opt/euphoria/docs/readme.txt")
-- fname is "readme.txt"
```

##### `function filebase(sequence path)`
Returns the base filename of path. **Rückgabe:** A **sequence**, the base file name part of `path`. TODO: Test

```euphoria
include std/filesys.e as filesys
base = filebase("/opt/euphoria/readme.txt")
-- base is "readme"
```

##### `function fileext(sequence path)`
Returns the file extension of a fully qualified filename. **Rückgabe:** A **sequence**, the file extension part of `path`.

```euphoria
include std/filesys.e as filesys
fname = fileext("/opt/euphoria/docs/readme.txt")
-- fname is "txt"
```

##### `function driveid(sequence path)`
Returns the drive letter of the path on *Windows* platforms. **Rückgabe:** A **sequence**, the file extension part of `path`. TODO: Test

```euphoria
include std/filesys.e as filesys
letter = driveid("C:\\EUPHORIA\\Readme.txt")
-- letter is "C"
```

##### `function defaultext(sequence path, sequence defext)`
Returns the supplied filepath with the supplied extension, if the filepath does not have an extension already. **Rückgabe:** A **sequence**, the path with an extension.

```euphoria
include std/filesys.e as filesys
-- ensure that the supplied path has an extension,
 -- but if it doesn't use "tmp".
theFile = defaultext(UserFileName, "tmp")
```

##### `function absolute_path(sequence filename)`
Determines if the supplied string is an absolute path or a relative path. **Rückgabe:** An **integer**, `0` if `filename` is a relative path or `1` otherwise.

```euphoria
include std/filesys.e as filesys
? absolute_path("") -- returns 0
? absolute_path("/usr/bin/abc") -- returns 1
? absolute_path("\\temp\\somefile.doc") -- returns 1
? absolute_path("../abc") -- returns 0
? absolute_path("local/abc.txt") -- returns 0
? absolute_path("abc.txt") -- returns 0
? absolute_path("c:..\\abc") -- returns 0

-- The next two examples return
-- 0 on Unix platforms and
-- 1 on Microsoft platforms
? absolute_path("c:\\windows\\system32\\abc")
? absolute_path("c:/windows/system32/abc")
```

##### `function canonical_path(sequence path_in, integer directory_given = 0, case_flagset_type case_flags = AS_IS)`
Returns the full path and file name of the supplied file name. **Rückgabe:** A **sequence**, the full path and file name.

```euphoria
include std/filesys.e as filesys
-- Assuming the current directory is "/usr/foo/bar"
res = canonical_path("../abc.def")
-- res is now "/usr/foo/abc.def"
```

##### `function abbreviate_path(sequence orig_path, sequence base_paths = {})`
Returns a path string to the supplied file which is shorter than the given path string. **Rückgabe:** A **sequence**, an equivalent path to `orig_path` which is shorter than the supplied path. If a shorter one cannot be formed, then the original path is returned.

```euphoria
include std/filesys.e as filesys
-- Assuming the current directory is "/usr/foo/bar"
res = abbreviate_path("/usr/foo/abc.def")
-- res is now "../abc.def"
res = abbreviate_path("/usr/foo/bar/inc/abc.def")
-- res is now "inc/abc.def"
res = abbreviate_path("abc.def", {"/usr/foo"})
-- res is now "bar/abc.def"
```

##### `function split_path(sequence fname)`
Split a filename into path segments. **Rückgabe:** A sequence of strings representing each path element found in `fname`.

```euphoria
include std/filesys.e as filesys
sequence path_elements = split_path("/usr/home/john/hello.txt")
-- path_elements would be { "usr", "home", "john", "hello.txt" }
```

##### `function join_path(sequence path_elements)`
Join multiple path segments into a single path/filename **Rückgabe:** A string representing the path elements on the given platform

```euphoria
include std/filesys.e as filesys
sequence fname = join_path({ "usr", "home", "john", "hello.txt" })
-- fname would be "/usr/home/john/hello.txt" on Unix
-- fname would be "\\usr\\home\\john\\hello.txt" on Windows
```

##### `function file_type(sequence filename)`
Gets the type of a file. **Rückgabe:** An **integer**, * FILETYPE_UNDEFINED (-1) if file could be multiply defined (i.e., contains any wildcards - '*' or '?') * FILETYPE_NOT_FOUND (0) if filename does not exist * FILETYPE_FILE (1) if filename is a file * FILETYPE_DIRECTORY (2) if filename is a directory

```euphoria
include std/filesys.e as filesys
object res = filesys:file_type("beispiel.txt")
```

##### `function file_exists(object name)`
Checks to see if a file exists. **Rückgabe:** An **integer**, `1` on yes, `0` on no.

```euphoria
include std/filesys.e as filesys
if file_exists("abc.e") then
    puts(1, "abc.e exists already\n")
end if
```

##### `function file_timestamp(sequence fname)`
Gets the timestamp of the file. **Rückgabe:** A valid **datetime type**, representing the files date and time or `-1` if the file's date and time could not be read.

```euphoria
include std/filesys.e as filesys
object res = filesys:file_timestamp("beispiel.txt")
```

##### `function copy_file(sequence src, sequence dest, integer overwrite = 0)`
Copies a file. **Rückgabe:** An **integer**, `0` on failure, `1` on success.

```euphoria
include std/filesys.e as filesys
object res = filesys:copy_file("", "")
```

##### `function move_file(sequence src, sequence dest, integer overwrite = 0)`
Öffentliche Funktion `move_file` aus `std/filesys.e`.

```euphoria
include std/filesys.e as filesys
object res = filesys:move_file("", "")
```

##### `function rename_file(sequence old_name, sequence new_name, integer overwrite = 0)`
Öffentliche Funktion `rename_file` aus `std/filesys.e`.

```euphoria
include std/filesys.e as filesys
object res = filesys:rename_file("Euphorix", "Euphorix")
```

##### `function file_length(sequence filename)`
Returns the size of a file. **Rückgabe:** An **atom**, the file size, or `-1` if file is not found.

```euphoria
include std/filesys.e as filesys
object res = filesys:file_length("beispiel.txt")
```

##### `function locate_file(sequence filename, sequence search_list = {}, sequence subdir = {})`
Locates a file by looking in a set of directories for it. **Rückgabe:** A **sequence**, the located file path if found, else the original file name.

```euphoria
include std/filesys.e as filesys
res = locate_file("abc.def", {"/usr/bin", "/u2/someapp", "/etc"})
 res = locate_file("abc.def", "/usr/bin:/u2/someapp:/etc")
 res = locate_file("abc.def")
       -- Scan default locations.
 res = locate_file("abc.def", , "app")
       -- Scan the 'app' sub directory in the default locations.
```

##### `function disk_size(object disk_path)`
Returns some information about a disk drive. **Rückgabe:** A **sequence**, containing `SECTORS_PER_CLUSTER`, `BYTES_PER_SECTOR`, `NUMBER_OF_FREE_CLUSTERS`, and `TOTAL_NUMBER_OF_CLUSTERS`

```euphoria
include std/filesys.e as filesys
res = disk_metrics("C:\\")
min_file_size = res[SECTORS_PER_CLUSTER] * res[BYTES_PER_SECTOR]
```

##### `function disk_metrics(object disk_path)`
Öffentliche Funktion `disk_metrics` aus `std/filesys.e`.

```euphoria
include std/filesys.e as filesys
object res = filesys:disk_metrics("beispiel.txt")
```

##### `function dir_size(sequence dir_path, integer count_all = 0)`
Returns the amount of space used by a directory. **Rückgabe:** A **sequence**, containing four elements; the number of sub-directories `[COUNT_DIRS]`, the number of files `[COUNT_FILES]`, the total space used by the directory `[COUNT_SIZE]`, and breakdown of the file contents by file extension `[COUNT_TYPES]`.

```euphoria
include std/filesys.e as filesys
res = dir_size("/usr/localbin")
printf(1, "Directory %s contains %d files\n", {
        "/usr/localbin", res[COUNT_FILES]
    })
for i = 1 to length(res[COUNT_TYPES]) do
    printf(1, "Type: %s (%d files %d bytes)\n", {
        res[COUNT_TYPES][i][EXT_NAME],
        res[COUNT_TYPES][i][EXT_COUNT],
        res[COUNT_TYPES][i][EXT_SIZE]
    })
end for
```

##### `function temp_file(sequence temp_location = "", sequence temp_prefix = "", sequence temp_extn = "_T_", integer reserve_temp = 0)`
Returns a file name that can be used as a temporary file. **Rückgabe:** A **sequence**, A generated file name.

```euphoria
include std/filesys.e as filesys
temp_file("/usr/space", "myapp", "tmp") --> /usr/space/myapp736321.tmp
temp_file() --> /tmp/277382._T_
temp_file("/users/me/abc.exw") --> /users/me/992831._T_
```

##### `function checksum(sequence filename, integer size = 4, integer usename = 0, integer return_text = 0)`
Returns a checksum value for the specified file. **Rückgabe:** A **sequence** containing `size` atoms.

```euphoria
-- Example values. The exact values depend on the contents of the file.
 include std/console.e
 display( checksum("myfile", 1) ) --> {92837498}
 display( checksum("myfile", 2) ) --> {1238176, 87192873}
 display( checksum("myfile", 2,,1)) --> "0012E480 05327529"
 display( checksum("myfile", 4) ) --> {23448, 239807, 79283749, 427370}
 display( checksum("myfile") )    --> {23448, 239807, 79283749, 427370} -- default
```

#### `std/console.e`

**Console** · Namespace: `console` · **Routinen:** 20 · Quelle: [std/console.e](eu_include/std/console.e)

##### `function has_console()`
Determines if the process has a console (terminal) window. **Rückgabe:** An **atom**, * `1` if there is more than one process attached to the current console, * `0` if a console does not exist or only one process (Euphoria) is attached to the current console.

```euphoria
include std/console.e

if has_console() then
    printf(1, "Hello Console!")
end if
```

##### `function key_codes(object codes = 0)`
Gets and sets the keyboard codes used internally by Euphoria. **Rückgabe:** A **sequence**, of the current 256 keyboard codes, prior to any changes that this function might make.

```euphoria
include std/console.e
sequence kc
kc = key_codes() -- Get existing set.
kc[KC_LEFT] = 263 -- Change the code for the left-arrow press.
key_codes(kc) -- Set the new codes.
```

##### `function set_keycodes(object kcfile)`
Changes the default codes returned by the keyboard. **Rückgabe:** An **integer**, * `0` means no error. * `-1` means that the supplied file could not me loaded in to a `map`. * `-2` means that a new key value was not an integer. * `-3` means that an unknown key name was found in the file.

```euphoria
include std/console.e as console
set_keycodes( "doskeys.txt" )
```

##### `procedure allow_break(types:boolean b)`
Sets the behavior of Control+C and Control+Break keys.

```euphoria
include std/console.e as console
allow_break(0)  -- don't let the user kill the program!
```

##### `function check_break()`
Description: returns the number of Control+C and Control+Break key presses. **Rückgabe:** An **integer**, the number of times that Control+C or Control+Break have been pressed since the last call to `check_break`, or since the beginning of the program if this is the first call.

```euphoria
include std/console.e as console
k = get_key()
if check_break() then  -- ^C or ^Break was hit once or more
    temp = graphics_mode(-1)
    puts(STDOUT, "Shutting down...")
    save_all_user_data()
    abort(1)
end if
```

##### `function wait_key()`
Description: waits for user to press a key, unless any is pending, and returns key code. **Rückgabe:** An **integer**, which is a key code. If one is waiting in keyboard buffer, then return it. Otherwise, wait for one to come up.

```euphoria
include std/console.e as console
object res = console:wait_key()
```

##### `procedure any_key(sequence prompt="Press Any Key to continue...", integer con = 1)`
Description: displays a prompt to the user and waits for any key.

```euphoria
include std/console.e as console
any_key() -- "Press Any Key to continue..."
```

##### `procedure maybe_any_key(sequence prompt="Press Any Key to continue...", integer con = 1)`
Description: displays a prompt to the user and waits for any key. *Only* if the user is running under a GUI environment.

```euphoria
include std/console.e as console
maybe_any_key() -- "Press Any Key to continue..."
```

##### `function prompt_number(sequence prompt, sequence range={})`
Description: Displays a prompts then waits for the user to enter a number, which is returned. **Rückgabe:** An **atom**. The number that the user entered. A **sequence**. The user cancelled the prompt by pressing Control+Z.

```euphoria
include std/console.e as console
age = prompt_number("What is your age? ", {0, 150})
```

##### `function prompt_string(sequence prompt)`
Prompts the user to enter a string of text. **Rückgabe:** A **sequence**, the string that the user typed in, stripped of any new-line character.

```euphoria
include std/console.e as console
name = prompt_string("What is your name? ")
```

##### `function get_screen_char(positive_atom line, positive_atom column, integer fgbg = 0)`
Gets the value and attribute of the character at a given screen location. **Rückgabe:** * If fgbg is zero then a **sequence** of *two* elements, `{character, attribute_code}` for the specified location. * If fgbg is not zero then a **sequence** of *three* elements, `{characterfg_color, bg_color}`.

```euphoria
include std/console.e as console
-- read character and attributes at top left corner
s = get_screen_char(1,1)
-- s could be {'A', 92}
-- store character and attributes at line 25, column 10
put_screen_char(25, 10, s)
```

##### `procedure put_screen_char(positive_atom line, positive_atom column, sequence char_attr)`
Stores and displays a sequence of characters with attributes at a given location.

```euphoria
include std/console.e as console
-- write AZ to the top left of the screen
-- (attributes are platform-dependent)
put_screen_char(1, 1, {'A', 152, 'Z', 131})
```

##### `function attr_to_colors(integer attr_code)`
Converts an attribute code to its foreground and background color components. **Rückgabe:** A **sequence**, of two elements -- `{fgcolor, bgcolor}`

```euphoria
include std/console.e as console
? attr_to_colors(92) --> {12, 5}
```

##### `function colors_to_attr(object fgbg, integer bg = 0)`
Converts a foreground and background color set to its attribute code format. **Rückgabe:** An **integer**, an attribute code.

```euphoria
include std/console.e as console
? colors_to_attr({12, 5}) --> 92
? colors_to_attr(12, 5) --> 92
```

##### `procedure display_text_image(text_point xy, sequence text)`
Displays a text image in any text mode.

```euphoria
include std/console.e as console
clear_screen()
display_text_image({1,1}, {{'A', WHITE, 'B', GREEN},
                           {'C', RED+16*WHITE},
                           {'D', BLUE}})
-- displays:
--     AB
--     C
--     D
-- at the top left corner of the screen.
-- 'A' will be white with black (0) background color,
-- 'B' will be green on black,
-- 'C' will be red on white, and
-- 'D' will be blue on black.
```

##### `function save_text_image(text_point top_left, text_point bottom_right)`
Copies a rectangular block of text out of screen memory. **Rückgabe:** A **sequence**, of `{character, attribute, character, ...}` lists.

```euphoria
include std/console.e as console
-- Top 2 lines are: Hello and World
s = save_text_image({1,1}, {2,5})

-- s is something like: {"H-e-l-l-o-", "W-o-r-l-d-"}
```

##### `function text_rows(positive_int rows)`
Sets the number of lines on a text-mode screen. **Rückgabe:** An **integer**, the actual number of text lines.

```euphoria
include std/console.e as console
object res = console:text_rows({})
```

##### `procedure cursor(integer style)`
Selects a style of cursor.

```euphoria
include std/console.e as console
cursor(BLOCK_CURSOR)
```

##### `procedure free_console()`
Frees (deletes) any console window associated with your program.

```euphoria
include std/console.e as console
console:free_console()
```

##### `procedure display(object data_in, object args = 1, integer finalnl = -918_273_645)`
Displays the supplied data on the console screen at the current cursor position.

```euphoria
include std/console.e as console
display("Some plain text")
        -- Displays this string on the console plus a new line.
display("Your answer:",0)
       -- Displays this string on the console without a new line.
display("cat")
display("Your answer:",,0)
        -- Displays this string on the console without a new line.
display("")
display("Your answer:_")
       -- Displays this string,
       -- except the '_', on the console without a new line.
display("dog")
display({"abc", 3.44554})
       -- Displays the contents of 'res' on the console.
display("The answer to [1] was [2]", {"'why'", 42})
       -- formats these with a new line.
display("",2)
display({51,362,71}, {1})
```

#### `std/os.e`

**Operating System Helpers** · Namespace: `os` · **Routinen:** 7 · Quelle: [std/os.e](eu_include/std/os.e)

##### `function instance()`
Returns `hInstance` on *Windows* and Process ID (pid) on *Unix*.

```euphoria
include std/os.e as os
object res = os:instance()
```

##### `function get_pid()`
Returns the ID of the current Process (pid). **Rückgabe:** An atom: The current id for a process.

```euphoria
include std/os.e as os
mypid = get_pid()
```

##### `function uname()`
Retrieves the name of the host OS. **Rückgabe:** A **sequence**, starting with the OS name. If identification fails, returns an OS name of `UNKNOWN`. Extra information depends on the OS. On *Unix* returns the same information as the `uname` syscall in the same order as the struct `utsname`. This information is: {{{ OS Name/Kernel Name Local Hostname Kernel Version/Kernel Release Kernel Specific Version information (This is usually the date that the kernel was compiled on and the name of the host that performed the compiling.) Architecture Name (Usually a string of i386 vs x86_64 vs ARM vs etc) }}} Returns an empty string of "" if an internal error has occured.

```euphoria
include std/os.e as os
object res = os:uname()
```

##### `function is_win_nt()`
Reports whether the host system is a newer Windows version (NT/2K/XP/Vista). **Rückgabe:** An **integer**, 1 if host system is a newer Windows (NT/2K/XP/Vista), else 0.

```euphoria
include std/os.e as os
object res = os:is_win_nt()
```

##### `function setenv(sequence name, sequence val, integer overwrite=1)`
Sets an environment variable.

```euphoria
include std/os.e as os
? setenv("NAME", "John Doe")
? setenv("NAME", "Jane Doe")
? setenv("NAME", "Jim Doe", 0)
```

##### `function unsetenv(sequence env)`
Unsets an environment variable.

```euphoria
include std/os.e as os
? unsetenv("NAME")
```

##### `procedure sleep(atom t)`
Suspend thread execution for `t` seconds.

```euphoria
include std/os.e as os
puts(1, "Waiting 15 seconds and a quarter...\n")
sleep(15.25)
puts(1, "Done.\n")
```

#### `std/cmdline.e`

**Command Line Handling** · Namespace: `cmdline` · **Routinen:** 4 · Quelle: [std/cmdline.e](eu_include/std/cmdline.e)

##### `procedure show_help(sequence opts, object add_help_rid=-1, sequence cmds = command_line(), object parse_options = {})`
Shows the help message for the given opts.

```euphoria
include std/cmdline.e as cmdline
-- in myfile.ex
constant description = {
       "Creates a file containing an analysis of the weather.",
       "The analysis includes temperature and rainfall data",
       "for the past week."
    }

show_help({
    {"q", "silent", "Suppresses any output to console", NO_PARAMETER, -1},
    {"r", 0, "Sets how many lines the console should display",
    {HAS_PARAMETER,"lines"}, -1}}, description)
```

##### `function cmd_parse(sequence opts, object parse_options = {}, sequence cmds = command_line())`
Parses command line options and optionally calls procedures based on these options. **Rückgabe:** A **map**, containing the set of actual options used in `cmds`. The returned map has one special key, `EXTRAS` that are values passed on the command line that are not part of any of the defined options. This is commonly used to get the list of files entered on the command line. For instance, if the command line used was *`myprog -verbose file1.txt file2.txt`* then the `EXTRAS` data value would be `{"file1.txt", "file2.txt"}`.* NOTE: The extra values are not validated at all by this routine and it is your code's responsibility to check these values. When any command item begins with an **`@`** symbol then it is assumed that it prefixes a file name. That file will then be opened and its contents used to add to the command line, as if the file contents had actually been entered as part of the original command line. Parse Options~: `parse_options` is used to provide a set of behavior modifiers that change the default rules for parsing the command line. If used, it is a list of values that will affect the parsing of the command line options. These modifers can be any combination of~: # `VALIDATE_ALL` -- The default. All options will be validated for all possible errors. # `NO_VALIDATION` -- Do not validate any parameter. # `NO_VALIDATION_AFTER_FIRST_EXTRA` -- Do not validate any parameter after the first extra was encountered. This is helpful for programs such as the Interpreter itself: `eui -D TEST greet.ex -name John`. -D TEST should be validated but anything after "greet.ex" should not as it is meant for greet.ex to handle, not eui. # `HELP_RID` -- The next Parse Option must either a routine id or a set of text strings. The routine is called or the text is displayed when a parse error (invalid option given, mandatory option not given, no parameter given for an option that requires a parameter, etc...) occurs. This can be used to provide additional help text. By default, just the option switches and their descriptions will be displayed. However you can provide additional text by either supplying a routine_id of a procedure that accepts no parameters, or a sequence containing lines of text (one line per element).  The procedure is expected to write text to the stdout device. # `PAUSE_MSG` -- The next Parse Option must be some text that will be displayed if an error is detected during the parsing of options. The user must press a key to continue after the text is displayed. *NOTE*: This only applies when the application is running in a GUI environment. Has no effect when running as a command-line program. # `NO_HELP_ON_ERROR` -- Do not show a list of options on a command line error. # `NO_HELP` -- Do not automatically add the switches '-h', '-?', and '--help' to display the help text (if any). # `NO_AT_EXPANSION` -- Do not expand arguments that begin with '@.' # `AT_EXPANSION` -- Expand arguments that begin with '@'.  The name that follows @ will be opened as a file, read, and each trimmed non-empty line that does not begin with a '#' character will be inserted as arguments in the command line. These lines replace the original '@' argument as if they had been entered on the original command line. \\ If the name following the '@' begins with another '@', the extra '@' is removed and the remainder is the name of the file. However, if that file cannot be read, it is simply ignored. This allows *optional// files to be included on the command line. Normally, with just a single '@', if the file cannot be found the program aborts. Lines whose first non-whitespace character is '#' are treated as a comment and thus ignored. Lines enclosed with double quotes will have the quotes stripped off and the result is used as an argument. This can be used for arguments that begin with a '#' character, for example. Lines enclosed with single quotes will have the quotes stripped off and the line is then further split up use the space character as a delimiter. The resulting 'words' are then all treated as individual arguments on the command line. An example of parse options~:

```euphoria
include std/cmdline.e as cmdline
{ HELP_RID, routine_id("my_help"), NO_VALIDATION }
```

##### `function build_commandline(sequence cmds)`
Returns a text string based on the set of supplied strings. **Rückgabe:** A **sequence**, which is a text string. Each of the strings in `cmds` is quoted if they contain spaces, and then concatenated to form a single string.

```euphoria
include std/cmdline.e as cmdline
s = build_commandline( { "-d", canonical_path("/usr/my docs/",,TO_SHORT)} )
-- s now contains a short name equivalent to '-d "/usr/my docs/"'
```

##### `function parse_commandline(sequence cmdline)`
Parses a command line string breaking it into a sequence of command line options. **Rückgabe:** A **sequence**, of command line options

```euphoria
include std/cmdline.e as cmdline
sequence opts = parse_commandline("-v -f '%Y-%m-%d %H:%M'")
-- opts = { "-v", "-f", "%Y-%m-%d %H:%M" }
```

#### `std/datetime.e`

**Date and Time** · Namespace: `datetime` · **Routinen:** 17 · Quelle: [std/datetime.e](eu_include/std/datetime.e)

##### `function from_date(sequence src)`
Converts a sequence formatted according to the built-in `date` function to a valid datetime sequence. **Rückgabe:** A **sequence**, more precisely a `datetime`, corresponding to the same moment in time.

```euphoria
include std/datetime.e

sequence a_date
datetime today

a_date = date()
today = from_date(a_date)

?a_date
-- {119,9,20,21,0,57,6,263}

?today
-- {2019,9,20,21,0,57}
```

##### `function now()`
Creates a new datetime value initialized with the current date and time. **Rückgabe:** A **sequence**, more precisely a `datetime`, corresponding to the current moment in time.

```euphoria
include std/datetime.e
datetime dt = now()
?dt

Result:

{2019,09,19,8,47,13}
```

##### `function now_gmt()`
Create a new datetime value that falls into the Greenwich Mean Time (GMT) timezone.

```euphoria
include std/datetime.e
datetime lt = now() -- local time
datetime gmt = now_gmt()
?lt
?gmt

Result (varies depending on time and date!):

This result is from Central Standard Timezone.

{2019,9,23,11,3,42}
{2019,9,23,16,3,42}
```

##### `function new(integer year=0, integer month=0, integer day=0, integer hour=0, integer minute=0, atom second=0)`
Creates a new datetime value. !! TODO: test default parameter usage

```euphoria
include std/datetime.e as datetime
dt = new(2010, 1, 1, 0, 0, 0)
-- dt is Jan 1st, 2010
```

##### `function new_time(integer hour, integer minute, atom second)`
Creates a new datetime value with a date of zeros.

```euphoria
include std/datetime.e as datetime
dt = new_time(10, 30, 55)
dt is 10:30:55 AM
```

##### `function weeks_day(datetime dt)`
Gets the day of week of the datetime `dt`. **Rückgabe:** An **integer**, between 1 (Sunday) and 7 (Saturday).

```euphoria
include std/datetime.e as datetime
d = new(2008, 5, 2, 0, 0, 0)
day = weeks_day(d) -- day is 6 because May 2, 2008 is a Friday.
```

##### `function years_day(datetime dt)`
Gets the Julian day of year of the supplied date. **Rückgabe:** An **integer**, between 1 and 366.

```euphoria
include std/datetime.e as datetime
d = new(2008, 5, 2, 0, 0, 0)
day = years_day(d) -- day is 123
```

##### `function is_leap_year(datetime dt)`
Determines if `dt` falls within leap year. **Rückgabe:** An **integer**, of 1 if leap year, otherwise 0.

```euphoria
include std/datetime.e as datetime
d = new(2008, 1, 1, 0, 0, 0)
? is_leap_year(d) -- prints 1
d = new(2005, 1, 1, 0, 0, 0)
? is_leap_year(d) -- prints 0
```

##### `function days_in_month(datetime dt)`
Returns the number of days in the month of `dt`.

```euphoria
include std/datetime.e as datetime
d = new(2008, 1, 1, 0, 0, 0)
? days_in_month(d) -- 31
d = new(2008, 2, 1, 0, 0, 0) -- Leap year
? days_in_month(d) -- 29
```

##### `function days_in_year(datetime dt)`
Returns the number of days in the year of `dt`.

```euphoria
include std/datetime.e as datetime
d = new(2007, 1, 1, 0, 0, 0)
? days_in_year(d) -- 365
d = new(2008, 1, 1, 0, 0, 0) -- leap year
? days_in_year(d) -- 366
```

##### `function to_unix(datetime dt)`
Converts a datetime value to the *Unix* numeric format (seconds since `EPOCH_1970`). **Rückgabe:** An **atom**, so this will not overflow during the winter 2038-2039.

```euphoria
include std/datetime.e as datetime
secs_since_epoch = to_unix(now())
-- secs_since_epoch is equal to the current seconds since epoch
```

##### `function from_unix(atom unix)`
Creates a datetime value from the *Unix* numeric format (seconds since EPOCH). **Rückgabe:** A **sequence**, more precisely a **datetime** representing the same moment in time.

```euphoria
include std/datetime.e as datetime
d = from_unix(0)
-- d is 1970-01-01 00:00:00  (zero seconds since EPOCH)
```

##### `function format(datetime d, sequence pattern = "%Y-%m-%d %H:%M:%S")`
Formats the date according to the format pattern string. **Rückgabe:** A **string**, with the date `d` formatted according to the specification in `pattern`.

```euphoria
include std/datetime.e as datetime
d = new(2008, 5, 2, 12, 58, 32)
s = format(d, "%Y-%m-%d %H:%M:%S")
-- s is "2008-05-02 12:58:32"
```

##### `function parse(sequence val, sequence fmt="%Y-%m-%d %H:%M:%S", integer yylower = -80)`
Parses a datetime string according to the given format. **Rückgabe:** A **datetime**, value.

```euphoria
include std/datetime.e as datetime
datetime d = parse("05/01/2009 10:20:30", "%m/%d/%Y %H:%M:%S")
-- d is { 2009, 5, 1, 10, 20, 30 }
```

##### `function add(datetime dt, object qty, integer interval)`
Adds a number of *intervals* to a datetime. **Rückgabe:** A **sequence**, more precisely a **datetime** representing the new moment in time.

```euphoria
include std/datetime.e as datetime
d2 = add(d1, 35, SECONDS) -- add 35 seconds to d1
d2 = add(d1, 7, WEEKS)    -- add 7 weeks to d1
d2 = add(d1, 19, YEARS)   -- add 19 years to d1
```

##### `function subtract(datetime dt, atom qty, integer interval)`
Subtracts a number of *intervals* to a base datetime. **Rückgabe:** A **sequence**, more precisely a **datetime** representing the new moment in time.

```euphoria
include std/datetime.e as datetime
dt2 = subtract(dt1, 18, MINUTES) -- subtract 18 minutes from dt1
dt2 = subtract(dt1, 7, MONTHS)   -- subtract 7 months from dt1
dt2 = subtract(dt1, 12, HOURS)   -- subtract 12 hours from dt1
```

##### `function diff(datetime dt1, datetime dt2)`
Computes the difference, in seconds, between two dates. **Rückgabe:** An **atom**, the number of seconds elapsed from `dt2` to `dt1`.

```euphoria
include std/datetime.e as datetime
d1 = now()
sleep(15)  -- sleep for 15 seconds
d2 = now()

i = diff(d1, d2) -- i is 15
```

#### `std/graphics.e`

**Graphics - Cross Platform** · Namespace: `graphics` · **Routinen:** 7 · Quelle: [std/graphics.e](eu_include/std/graphics.e)

##### `function get_position()`
Returns the current line and column position of the cursor. **Rückgabe:** A **sequence**, `{line, column}`, the current position of the text mode cursor.

```euphoria
include std/graphics.e as graphics
object res = graphics:get_position()
```

##### `procedure text_color(color c)`
Sets the foreground text color.

```euphoria
include std/graphics.e as graphics
text_color(BRIGHT_BLUE)
```

##### `procedure bk_color(color c)`
Sets the background color to one of the sixteen standard colors.

```euphoria
include std/graphics.e as graphics
bk_color(BLACK)
```

##### `function console_colors(sequence colorset = {})`
Sets the codes for the colors used in `text_color` and `bk_color`. **Rückgabe:** A sequence: This contains two sets of sixteen color values currently in use for foreground and background respectively.

```euphoria
include std/graphics.e as graphics
sequence cs
cs = console_colors() -- Get the current FG and BG color values.
cs[FGSET][RED + 1] = 4 -- set RED to 4
cs[FGSET][BLUE + 1] = 1 -- set BLUE to 1
cs[BGSET][RED + 1] = 4 -- set RED to 4
cs[BGSET][BLUE + 1] = 1 -- set BLUE to 1
console_colors(cs)
```

##### `procedure wrap(object on = 1)`
Determines whether text will wrap when hitting the rightmost column.

```euphoria
include std/graphics.e as graphics
puts(1, repeat('x', 100) & "\n\n")
-- now have a line of 80 'x' followed a line of 20 more 'x'
wrap(0)
puts(1, repeat('x', 100) & "\n\n")
-- creates just one line of 80 'x'
```

##### `procedure scroll(integer amount, console:positive_int top_line, console:positive_int bottom_line)`
Scrolls a region of text on the screen.

```euphoria
include std/graphics.e as graphics
graphics:scroll(1, wert, wert)
```

##### `function graphics_mode(object m = -1)`
Attempts to set up a new graphics mode. **Rückgabe:** An **integer**, always returns zero.

```euphoria
include std/graphics.e as graphics
object res = graphics:graphics_mode(-1)
```

#### `std/graphcst.e`

**Graphics Constants** · Namespace: `graphcst` · **Routinen:** 1 · Quelle: [std/graphcst.e](eu_include/std/graphcst.e)

##### `function video_config()`
Returns a description of the current video configuration. **Rückgabe:** A **sequence**, of 10 non-negative integers, laid out as follows: # color monitor? -- 0 if monochrome, 1 otherwise # current video mode # number of text rows in console buffer # number of text columns in console buffer # screen width in pixels # screen height in pixels # number of colors # number of display pages # number of text rows for current screen size # number of text columns for current screen size

```euphoria
include std/graphcst.e as graphcst
vc = video_config()
-- vc could be {1, 3, 300, 132, 0, 0, 32, 8, 37, 90}
```

#### `std/image.e`

**Graphics - Image Routines** · Namespace: `image` · **Routinen:** 2 · Quelle: [std/image.e](eu_include/std/image.e)

##### `function read_bitmap(sequence file_name)`
Reads a bitmap (`.BMP`) file into a 2-d sequence of sequences (image) **Rückgabe:** An **object**, on success, a sequence of the form `{palette,image}`. On failure, an error code is returned.

```euphoria
include std/image.e as image
public constant
    BMP_OPEN_FAILED = 1,
    BMP_UNEXPECTED_EOF = 2,
    BMP_UNSUPPORTED_FORMAT = 3
```

##### `function save_bitmap(two_seq palette_n_image, sequence file_name)`
Create a `.BMP` bitmap file, given a palette and a 2-d sequence of sequences of colors. **Rückgabe:** An **integer**, 0 on success.

```euphoria
include std/image.e as image
public constant
    BMP_SUCCESS = 0,
    BMP_OPEN_FAILED = 1,
    BMP_INVALID_MODE = 4 -- invalid graphics mode
                         -- or invalid argument
```

### 2.10 Mathematik, Statistik, Primzahlen & Zufall

#### `std/math.e`

**Math** · Namespace: `math` · **Routinen:** 38 · Quelle: [std/math.e](eu_include/std/math.e)

##### `function abs(object a)`
Returns the absolute value of numbers. **Rückgabe:** An **object**, the same shape as `value`. When `value` is an atom, the result is the same if not less than zero, and the opposite value otherwise.

```euphoria
include std/math.e as math
x = abs({10.5, -12, 3})
-- x is {10.5, 12, 3}

i = abs(-4)
-- i is 4
```

##### `function sign(object a)`
Returns -1, 0 or 1 for each element according to it being negative, zero or positive. **Rückgabe:** An **object**, the same shape as `value`. When `value` is an atom, the result is -1 if `value` is less than zero, 1 if greater and 0 if equal.

```euphoria
include std/math.e as math
i = sign(5)
i is 1

i = sign(0)
-- i is 0

i = sign(-2)
-- i is -1
```

##### `function larger_of(object objA, object objB)`
Returns the larger of two objects. **Rückgabe:** Whichever of `objA` and `objB` is the larger one.

```euphoria
include std/math.e as math
? larger_of(10, 15.4) -- returns 15.4
? larger_of("cat", "dog") -- returns "dog"
? larger_of("apple", "apes") -- returns "apple"
? larger_of(10, 10) -- returns 10
```

##### `function smaller_of(object objA, object objB)`
Returns the smaller of two objects. **Rückgabe:** Whichever of `objA` and `objB` is the smaller one.

```euphoria
include std/math.e as math
? smaller_of(10, 15.4) -- returns 10
? smaller_of("cat", "dog") -- returns "cat"
? smaller_of("apple", "apes") -- returns "apes"
? smaller_of(10, 10) -- returns 10
```

##### `function max(object a)`
Computes the maximum value among all the argument's elements. **Rückgabe:** An **atom**, the maximum of all atoms in `flatten`(`values`).

```euphoria
include std/math.e as math
a = max({10,15.4,3})
-- a is 15.4
```

##### `function min(object a)`
Computes the minimum value among all the argument's elements. **Rückgabe:** An **atom**, the minimum of all atoms in `flatten`(`values`).

```euphoria
include std/math.e as math
a = min({10,15.4,3})
-- a is 3
```

##### `function ensure_in_range(object item, sequence range_limits)`
Ensures that the `item` is in a range of values supplied by inclusive `range_limits`. **Rückgabe:** A **object**, If `item` is lower than the first item in the `range_limits` it returns the first item. If  `item` is higher than the last element in the `range_limits` it returns the last item. Otherwise it returns `item`.

```euphoria
include std/math.e as math
object valid_data = ensure_in_range(user_data, {2, 75})
  if not equal(valid_data, user_data) then
      errmsg("Invalid input supplied. Using %d instead.", valid_data)
  end if
  procA(valid_data)
```

##### `function ensure_in_list(object item, sequence list, integer default=1)`
Ensures that the `item` is in a list of values supplied by `list`. **Rückgabe:** An **object**, if `item` is not in the list, it returns the list item of index `default`, otherwise it returns `item`.

```euphoria
include std/math.e as math
object valid_data = ensure_in_list(user_data, {100, 45, 2, 75, 121})
  if not equal(valid_data, user_data) then
      errmsg("Invalid input supplied. Using %d instead.", valid_data)
  end if
  procA(valid_data)
```

##### `function mod(object x, object y)`
Computes the remainder of the division of two objects using floored division. **Rückgabe:** An **object**, the shape of which depends on `dividend`'s and `divisor`'s. For two atoms, this is the remainder of dividing `dividend` by `divisor`, with `divisor`'s sign.

```euphoria
include std/math.e as math
a = mod(9, 4)
-- a is 1
```

##### `function trunc(object x)`
Returns the integer portion of a number. **Rückgabe:** An **object**, the shape of which depends on `values`'s. Each item in the returned object will be an integer. These are the same corresponding items in `value` except with any fractional portion removed.

```euphoria
include std/math.e as math
a = trunc(9.4)
-- a is 9
```

##### `function frac(object x)`
Returns the fractional portion of a number. **Rückgabe:** An **object**, the shape of which depends on `values`'s. Each item in the returned object will be the same corresponding items in `value` except with the integer portion removed.

```euphoria
include std/math.e as math
a = frac(9.4)
-- a is 0.4
```

##### `function intdiv(object a, object b)`
Returns an integral division of two objects. **Rückgabe:** An **object**, which will be a sequence if either `dividend` or `divisor` is a sequence.

```euphoria
include std/math.e as math
object Tokens = 101
object MaxPerEnvelope = 5
integer Envelopes = intdiv( Tokens, MaxPerEnvelope) --> 21
```

##### `function ceil(object a)`
Computes the next integer equal or greater than the argument. **Rückgabe:** An **object**, the same shape as `value`. Each atom in `value` is returned as an integer that is the smallest integer equal to or greater than the corresponding atom in `value`.

```euphoria
include std/math.e as math
sequence nums
nums = {8, -5, 3.14, 4.89, -7.62, -4.3}
nums = ceil(nums) -- {8, -5, 4, 5, -7, -4}
```

##### `function round(object a, object precision=1)`
Returns the argument's elements rounded to some precision. **Rückgabe:** An **object**, the same shape as `value`. When `value` is an atom, the result is that atom rounded to the nearest integer multiple of 1/`precision`.

```euphoria
include std/math.e as math
round(5.2) -- 5
round({4.12, 4.67, -5.8, -5.21}, 10) -- {4.1, 4.7, -5.8, -5.2}
round(12.2512, 100) -- 12.25
```

##### `function arccos(trig_range x)`
Returns an angle given its cosine. **Rückgabe:** An **object**, the same shape as `value`. When `value` is an atom, the result is an atom, an angle whose cosine is `value`.

```euphoria
include std/math.e as math
s = arccos({-1,0,1})
-- s is {3.141592654, 1.570796327, 0}
```

##### `function arcsin(trig_range x)`
Returns an angle given its sine. **Rückgabe:** An **object**, the same shape as `value`. When `value` is an atom, the result is an atom, an angle whose sine is `value`.

```euphoria
include std/math.e as math
s = arcsin({-1,0,1})
s is {-1.570796327, 0, 1.570796327}
```

##### `function atan2(atom y, atom x)`
Calculate the arctangent of a ratio. **Rückgabe:** An **atom**, which is equal to `arctan`(`y`/`x`), except that it can handle zero denominator and is more accurate.

```euphoria
include std/math.e as math
a = atan2(10.5, 3.1)
-- a is 1.283713958
```

##### `function rad2deg(object x)`
Converts an angle measured in radians to an angle measured in degrees. **Rückgabe:** An **object**, the same shape as `angle`, all atoms of which were multiplied by `180/PI`.

```euphoria
include std/math.e as math
x = rad2deg(3.385938749)
-- x is 194
```

##### `function deg2rad(object x)`
Converts an angle measured in degrees to an angle measured in radians. **Rückgabe:** An **object**, the same shape as `angle`, all atoms of which were multiplied by `PI/180`.

```euphoria
include std/math.e as math
x = deg2rad(194)
-- x is 3.385938749
```

##### `function log10(object x1)`
Returns the base 10 logarithm of a number. **Rückgabe:** An **object**, the same shape as `value`. When `value` is an atom, raising 10 to the returned atom yields `value` back.

```euphoria
include std/math.e as math
a = log10(12)
-- a is 2.48490665
```

##### `function exp(atom x)`
Computes some power of E. **Rückgabe:** An **object**, the same shape as `value`. When `value` is an atom, its exponential is being returned.

```euphoria
include std/math.e as math
x = exp(5.4)
-- x is 221.4064162
```

##### `function fib(integer i)`
** Signature: <built-in> function sqrt(object value) Description: calculates the square root of a number. **Rückgabe:** An **object**, the same shape as `value`. When `value` is an atom, the result is the positive atom whose square is `value`. An **atom**, * The Fibonacci Number specified by value.

```euphoria
include std/math.e as math
r = sqrt(16)
-- r is 4
```

##### `function cosh(object a)`
Computes the hyperbolic cosine of an object. **Rückgabe:** An **object**, the same shape as `x`, each atom of which was acted upon.

```euphoria
include std/math.e as math
? cosh(LN2) -- prints out 1.25
```

##### `function sinh(object a)`
Computes the hyperbolic sine of an object. **Rückgabe:** An **object**, the same shape as `x`, each atom of which was acted upon.

```euphoria
include std/math.e as math
? sinh(LN2) -- prints out 0.75
```

##### `function tanh(object a)`
Computes the hyperbolic tangent of an object. **Rückgabe:** An **object**, the same shape as `x`, each atom of which was acted upon.

```euphoria
include std/math.e as math
? tanh(LN2) -- prints out 0.6
```

##### `function arcsinh(object a)`
Computes the reverse hyperbolic sine of an object. **Rückgabe:** An **object**, the same shape as `x`, each atom of which was acted upon.

```euphoria
include std/math.e as math
? arcsinh(1) -- prints out 0,4812118250596034
```

##### `function arccosh(not_below_1 a)`
Computes the reverse hyperbolic cosine of an object. **Rückgabe:** An **object**, the same shape as `x`, each atom of which was acted upon.

```euphoria
include std/math.e as math
? arccosh(1) -- prints out 0
```

##### `function arctanh(abs_below_1 a)`
Computes the reverse hyperbolic tangent of an object. **Rückgabe:** An **object**, the same shape as `x`, each atom of which was acted upon.

```euphoria
include std/math.e as math
? arctanh(1/2) -- prints out 0,5493061443340548456976
```

##### `function sum(object a)`
Computes the sum of all atoms in the argument, no matter how deeply nested. **Rückgabe:** An **atom**, the sum of all atoms in `flatten`(`values`).

```euphoria
include std/math.e as math
a = sum({10, 20, 30})
  -- a is 60

  a = sum({10.5, {11.2} , 8.1})
  -- a is 29.8
```

##### `function product(object a)`
Computes the product of all the atom in the argument, no matter how deeply nested. **Rückgabe:** An **atom**, the product of all atoms in `flatten`(`values`).

```euphoria
include std/math.e as math
a = product({10, 20, 30})
  -- a is 6000

  a = product({10.5, {11.2} , 8.1})
  -- a is 952.56
```

##### `function or_all(object a)`
Or's together all atoms in the argument, no matter how deeply nested. **Rückgabe:** An **atom**, the result of bitwise or of all atoms in `flatten`(`values`).

```euphoria
include std/math.e as math
a = or_all({10, 7, 35})
  -- a is 47
  -- To see why notice:
  -- 10=0b1010, 7=0b111 and 35=0b100011.
  -- combining these gives:
  --               0b001010
  --      (or_bits)0b000111
  --               0b100011
  --               --------
  --               0b101111 = 47
```

##### `function shift_bits(object source_number, integer shift_distance)`
Moves the bits in the input value by the specified distance. **Rückgabe:** Atom or atoms containing a 32-bit integer. A single atom in `source_number` is an atom, or a sequence in the same form as `source_number` containing 32-bit integers.

```euphoria
include std/math.e as math
? shift_bits(7, -3) --> shift_bits(0b111, -3) -> 0b111000 (which is 56)
? shift_bits(0, -9) --> shift_bits(0b0, -9) -> 0b0000000000 -> 0
? shift_bits(4, -7) --> shift_bits(0b100, -7) -> 0b1000000000 (which is 512)
? shift_bits(8, -4) --> shift_bits(0b1000, -4) -> 0b1000_0000 (which is 128)
? shift_bits(0xFE427AAC, -7) --> shift_bits(0b11111110010000100111101010101100, -7)
                             -->            0b00100001001111010101011000000000
                             --             (which is 557_667_840)
? shift_bits(-7, -3) -->
 -->  shift_bits(0b11111111111111111111111111111001, -3)
            -->  0b11111111111111111111111111001000 ( which is 4_294_967_240)
? shift_bits(131, 0) --> 131
? shift_bits(184.464, 0) --> 184
? shift_bits(999_999_999_999_999, 0) --> 0xA4C67FFF
? shift_bits(184, 3) -- 23
? shift_bits(48, 2) --> 12
? shift_bits(121, 3) --> 15
? shift_bits(0xFE427AAC, 7) -->  0x01FC84F5
? shift_bits(-7, 3) --> 0x1FFFFFFF (which is 536_870_911)
-->  shift_bits(0b11111111111111111111111111111001, 3)
           -->  0b00011111111111111111111111111111 ( which is 536_870_911)
? shift_bits({48, 121}, 2) --> {12, 30}
```

##### `function rotate_bits(object source_number, integer shift_distance)`
Rotates the bits in the input value by the specified distance. **Rückgabe:** Atom or atoms containing a 32-bit integer. A single atom in `source_number` is an atom, or a sequence in the same form as `source_number` containing 32-bit integers.

```euphoria
include std/math.e as math
? rotate_bits(7, -3) --> 56
? rotate_bits(0, -9) --> 0
? rotate_bits(4, -7) --> 512
? rotate_bits(8, -4) --> 128
? rotate_bits(0xFE427AAC, -7) --> 0x213D567F
? rotate_bits(-7, -3) --> 4_294_967_247  which is 0xFFFFFFCF
? rotate_bits(131, 0) --> 131
? rotate_bits(184.464, 0) --> 184
? rotate_bits(999_999_999_999_999, 0) --> 2_764_472_319 which is 0xA4C67FFF
? rotate_bits(184, 3) -- 23
? rotate_bits(48, 2) --> 12
? rotate_bits(121, 3) --> 536_870_927
? rotate_bits(0xFE427AAC, 7) -->  0x59FC84F5
? rotate_bits(-7, 3) --> 0x3FFFFFFF
? rotate_bits({48, 121}, 2) --> {12, 1073741854}
```

##### `function gcd(atom p, atom q)`
Returns the greater common divisor of two atoms **Rückgabe:** A positive **integer**, which is the largest value that evenly divides into both parameters.

```euphoria
include std/math.e as math
? gcd(76.3, -114) --> 38
? gcd(0, -114) --> 114
? gcd(0, 0) --> 0 (This is often regarded as an error condition)
```

##### `function approx(object p, object q, atom epsilon = 0.005)`
** Floating Point compares two (sets of) numbers based on approximate equality. **Rückgabe:** An **integer**, * 1 when p > (q + epsilon) : P is definitely greater than q. * -1 when p < (q - epsilon) : P is definitely less than q. * 0 when p >= (q - epsilon) and p <= (q + epsilon) : p and q are approximately equal.

```euphoria
include std/math.e as math
? approx(10, 33.33 * 30.01 / 100)
          --> 0 because 10 and 10.002333 are within 0.005 of each other
? approx(10, 10.001)
          --> 0 because 10 and 10.001 are within 0.005 of each other
? approx(10, {10.001,9.999, 9.98, 10.04})
          --> {0,0,1,-1}
? approx({10.001,9.999, 9.98, 10.04}, 10)
          --> {0,0,-1,1}
? approx({10.001,{9.999, 10.01}, 9.98, 10.04}, {10.01,9.99, 9.8, 10.4})
          --> {-1,{1,1},1,-1}
? approx(23,32, 10)
          --> 0 because 23 and 32 are within 10 of each other.
```

##### `function powof2(object p)`
Tests for power of 2. **Rückgabe:** An **integer**, * 1 for each item in `p` that is a power of two (like ` 2,4,8,16,32, ...`) * 0 for each item in `p` that is **not** a power of two (like `3, 54.322, -2`)

```euphoria
include std/math.e as math
for i = 1 to 10 do
  ? {i, powof2(i)}
end for
-- output ...
-- {1,1}
-- {2,1}
-- {3,0}
-- {4,1}
-- {5,0}
-- {6,0}
-- {7,0}
-- {8,1}
-- {9,0}
-- {10,0}
```

##### `function is_even(integer test_integer)`
Tests if the supplied integer is a even or odd number. **Rückgabe:** An **integer**, * 1 if its even. * 0 if its odd.

```euphoria
include std/math.e as math
for i = 1 to 10 do
  ? {i, is_even(i)}
end for
-- output ...
-- {1,0}
-- {2,1}
-- {3,0}
-- {4,1}
-- {5,0}
-- {6,1}
-- {7,0}
-- {8,1}
-- {9,0}
-- {10,1}
```

##### `function is_even_obj(object test_object)`
Tests if the supplied Euphoria object is even or odd. **Rückgabe:** An **object**, * If `test_object` is an integer... 1 if its even. 0 if its odd. * Otherwise if `test_object` is an atom this always returns 0 * otherwise if `test_object` is an sequence it tests each element recursively, returning a sequence of the same structure containing ones and zeros for each element. A 1 means that the element at this position was even otherwise it was odd.

```euphoria
include std/math.e as math
for i = 1 to 5 do
  ? {i, is_even_obj(i)}
end for
-- output ...
-- {1,0}
-- {2,1}
-- {3,0}
-- {4,1}
-- {5,0}
```

#### `std/mathcons.e`

**Math Constants** · Namespace: `mathcons` · **Routinen:** 0 · Quelle: [std/mathcons.e](eu_include/std/mathcons.e)

*Dieses Modul exportiert Konstanten/Typen oder bündelt Submodule per `include` (keine eigenen Prozeduren/Funktionen).*

```euphoria
include std/mathcons.e
```

#### `std/stats.e`

**Statistics** · Namespace: `stats` · **Routinen:** 20 · Quelle: [std/stats.e](eu_include/std/stats.e)

##### `function small(sequence data_set, integer ordinal_idx)`
Determines the k-th smallest value from the supplied set of numbers. **Rückgabe:** A **sequence**, `{The k-th smallest value, its index in the set}`.

```euphoria
include std/stats.e as stats
small( {4,5,6,8,5,4,3,"text"}, 3 )
  --> Ans: {4,1} (The 3rd smallest value)
  small( {4,5,6,8,5,4,3,"text"}, 1 )
  --> Ans: {3,7} (The 1st smallest value)
  small( {4,5,6,8,5,4,3,"text"}, 7 )
  --> Ans: {8,4} (The 7th smallest value)
  small( {"def", "qwe", "abc", "try"}, 2 )
  --> Ans: {"def", 1} (The 2nd smallest value)
  small( {1,2,3,4}, -1)
  --> Ans: {} -- no-value
  small( {1,2,3,4}, 10)
  --> Ans: {} -- no-value
```

##### `function largest(object data_set)`
Returns the largest of the data points that are atoms. **Rückgabe:** An **object**, either of: * an atom (the largest value) if there is at least one atom item in the set\\ * `{} `if there *is* no largest value.

```euphoria
include std/stats.e as stats
largest( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,"text"} ) -- Ans: 8
  largest( {"just","text"} ) -- Ans: {}
```

##### `function smallest(object data_set)`
Returns the smallest of the data points. **Rückgabe:** An **object**, either of~: * an atom (the smallest value) if there is at least one atom item in the set\\ * `{} `if there *is* no largest value.

```euphoria
include std/stats.e as stats
? smallest( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,"text"} ) -- Ans: 1
  ? smallest( {"just","text"} ) -- Ans: {}
```

##### `function range(object data_set)`
Determines a number of *range* statistics for the data set. **Rückgabe:** A **sequence**, empty if no atoms were found, else like `{Lowest, Highest, Range, Mid-range}` ,

```euphoria
include std/stats.e as stats
? range( {7,2,8,5,6,6,4,8,6,16,3,3,4,1,8,"text"} ) -- Ans: {1, 16, 15, 8.5}
```

##### `function stdev(sequence data_set, object subseq_opt = ST_ALLNUM, integer population_type = ST_SAMPLE)`
Returns the standard deviation based on the population. **Rückgabe:** An **atom**, the estimated standard deviation. An empty **sequence** means that there is no meaningful data to calculate from.

```euphoria
include std/stats.e as stats
? stdev( {4,5,6,7,5,4,3,7} )                             -- Ans: 1.457737974
? stdev( {4,5,6,7,5,4,3,7} ,, ST_FULLPOP)                -- Ans: 1.363589014
? stdev( {4,5,6,7,5,4,3,"text"} , ST_IGNSTR)             -- Ans: 1.345185418
? stdev( {4,5,6,7,5,4,3,"text"}, ST_IGNSTR, ST_FULLPOP ) -- Ans: 1.245399698
? stdev( {4,5,6,7,5,4,3,"text"} , 0)                     -- Ans: 2.121320344
? stdev( {4,5,6,7,5,4,3,"text"}, 0, ST_FULLPOP )         -- Ans: 1.984313483
```

##### `function avedev(sequence data_set, object subseq_opt = ST_ALLNUM, integer population_type = ST_SAMPLE)`
Returns the average of the absolute deviations of data points from their mean. **Rückgabe:** An **atom** , the deviation from the mean.\\ An empty **sequence**, means that there is no meaningful data to calculate from.

```euphoria
include std/stats.e as stats
? avedev( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,7} )
   --> Ans: 1.966666667
? avedev( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,7},, ST_FULLPOP )
   --> Ans: 1.84375
? avedev( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,"text"}, ST_IGNSTR  )
   --> Ans: 1.99047619
? avedev( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,"text"}, ST_IGNSTR,ST_FULLPOP )
   --> Ans: 1.857777778
? avedev( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,"text"}, 0 )
    --> Ans: 2.225
? avedev( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,"text"}, 0, ST_FULLPOP )
   --> Ans: 2.0859375
```

##### `function sum(object data_set, object subseq_opt = ST_ALLNUM)`
Returns the sum of all the atoms in an object. **Rückgabe:** An **atom**,  the sum of the set.

```euphoria
include std/stats.e as stats
? sum( {7,2,8.5,6,6,-4.8,6,6,3.341,-8,"text"}, 0 ) -- Ans: 32.041
```

##### `function count(object data_set, object subseq_opt = ST_ALLNUM)`
Returns the count of all the atoms in an object. **Rückgabe:** An **integer**, the number of atoms in the set. When `data_set` is an atom, 1 is returned.

```euphoria
include std/stats.e as stats
? count( {7,2,8.5,6,6,-4.8,6,6,3.341,-8,"text"} ) -- Ans: 10
  ? count( {"cat", "dog", "lamb", "cow", "rabbit"} ) -- Ans: 0 (no atoms)
  ? count( 5 ) -- Ans: 1
```

##### `function average(object data_set, object subseq_opt = ST_ALLNUM)`
Returns the average (mean) of the data points. **Rückgabe:** An **object**, * `{}` (the empty sequence) if there are no atoms in the set. * an atom (the mean) if there are one or more atoms in the set.

```euphoria
include std/stats.e as stats
? average( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,"text"}, ST_IGNSTR ) -- Ans: 5.13333333
```

##### `function geomean(object data_set, object subseq_opt = ST_ALLNUM)`
Returns the geometric mean of the atoms in a sequence. **Rückgabe:** An **atom**, the geometric mean of the atoms in `data_set`. If there is no atom to take the mean of, 1 is returned.

```euphoria
include std/stats.e as stats
? geomean({3, "abc", -2, 6}, ST_IGNSTR) -- prints out power(36,1/3) = 3,30192724889462669
? geomean({1,2,3,4,5,6,7,8,9,10}) -- = 4.528728688
```

##### `function harmean(sequence data_set, object subseq_opt = ST_ALLNUM)`
Returns the harmonic mean of the atoms in a sequence. **Rückgabe:** An **atom**, the harmonic mean of the atoms in `data_set`.

```euphoria
include std/stats.e as stats
? harmean({3, "abc", -2, 6}, ST_IGNSTR) -- =  0.
? harmean({{2, 3, 4}) -- 3 / (1/2 + 1/3 + 1/4) = 2.769230769
```

##### `function movavg(object data_set, object period_delta)`
Returns the average (mean) of the data points for overlaping periods. This can be either a simple or weighted moving average. **Rückgabe:** A **sequence**, either the requested averages or `{}` if the Data sequence is empty or the supplied period is less than one. If a list of weights was supplied, the result is a weighted average; otherwise, it is a simple average.

```euphoria
include std/stats.e as stats
? movavg( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8}, 10 )
   -- Ans: {5.8, 5.4, 5.5, 5.1, 4.7, 4.9}
  ? movavg( {7,2,8,5,6}, 2 )
   -- Ans: {4.5, 5, 6.5, 5.5}
  ? movavg( {7,2,8,5,6}, {0.5, 1.5} )
   -- Ans: {3.25, 6.5, 5.75, 5.75}
```

##### `function emovavg(object data_set, atom smoothing_factor)`
Returns the exponential moving average of a set of data points. **Rückgabe:** A **sequence**, made of the requested averages, or `{}` if `data_set` is empty or the supplied period is less than one.

```euphoria
include std/stats.e as stats
? emovavg( {7,2,8,5,6}, 0.75 )
   -- Ans: {6.65,3.1625,6.790625,5.44765625,5.861914063}
  ? emovavg( {7,2,8,5,6}, 0.25 )
   -- Ans: {5.95,4.9625,5.721875,5.54140625,5.656054687}
  ? emovavg( {7,2,8,5,6}, -1 )
   -- Ans: {6.066666667,4.711111111,5.807407407,5.538271605,5.69218107}
```

##### `function median(object data_set, object subseq_opt = ST_ALLNUM)`
Returns the mid point of the data points. **Rückgabe:** An **object**, either `{}` if there are no items in the set, or an **atom** (the median) otherwise.

```euphoria
include std/stats.e as stats
? median( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,4} ) -- Ans: 5
```

##### `function raw_frequency(object data_set, object subseq_opt = ST_ALLNUM)`
Returns the frequency of each unique item in the data set. **Rückgabe:** A **sequence**. This will contain zero or more 2-element sub-sequences. The first element is the frequency count and the second element is the data item that was counted. The returned values are in descending order, meaning that the highest frequencies are at the beginning of the returned list.

```euphoria
include std/stats.e as stats
? raw_frequency("the cat is the hatter")
```

##### `function mode(sequence data_set, object subseq_opt = ST_ALLNUM)`
Returns the most frequent point(s) of the data set. **Rückgabe:** A **sequence**. The list of modal items in the data set.

```euphoria
include std/stats.e as stats
? mode( {7,2,8,5,6,6,4,8,6,6,3,3,4,1,8,4} ) -- Ans: {6}
? mode( {8,2,8,5,6,6,4,8,6,6,3,3,4,1,8,4} ) -- Ans: {8,6}
```

##### `function central_moment(sequence data_set, object datum, integer order_mag = 1, object subseq_opt = ST_ALLNUM)`
Returns the distance between a supplied value and the mean, to some supplied order of magnitude. This is used to get a measure of the *shape* of a data set. **Rückgabe:** An **object**. The same data type as `datum`. This is the set of calculated central moments.

```euphoria
include std/stats.e as stats
? central_moment("the cat is the hatter", "the",1) --> {23.14285714, 11.14285714, 8.142857143}
? central_moment("the cat is the hatter", 't',2) -->   535.5918367
? central_moment("the cat is the hatter", 't',3) -->   12395.12536
```

##### `function sum_central_moments(object data_set, integer order_mag = 1, object subseq_opt = ST_ALLNUM)`
Returns sum of the central moments of each item in a data set. **Rückgabe:** An **atom**. The total of the central moments calculated for each of the items in `data_set`.

```euphoria
include std/stats.e as stats
? sum_central_moments("the cat is the hatter", 1) --> -8.526512829e-14
? sum_central_moments("the cat is the hatter", 2) --> 19220.57143
? sum_central_moments("the cat is the hatter", 3) --> -811341.551
? sum_central_moments("the cat is the hatter", 4) --> 56824083.71
```

##### `function skewness(object data_set, object subseq_opt = ST_ALLNUM)`
Returns a measure of the asymmetry of a data set. Usually the data_set is a probablity distribution but it can be anything. This value is used to assess how suitable the data set is in representing the required analysis. It can help detect if there are too many extreme values in the data set. **Rückgabe:** An **atom**. The skewness measure of the data set.

```euphoria
include std/stats.e as stats
? skewness("the cat is the hatter") --> -1.36166186
? skewness("thecatisthehatter")     --> 0.1093730315
```

##### `function kurtosis(object data_set, object subseq_opt = ST_ALLNUM)`
Returns a measure of the spread of values in a dataset when compared to a *normal* probability curve. **Rückgabe:** An **object**. If this is an atom it is the kurtosis measure of the data set. Othewise it is a sequence containing an error integer. The return value `{0}` indicates that an empty dataset was passed, `{1}` indicates that the standard deviation is zero (all values are the same).

```euphoria
include std/stats.e as stats
? kurtosis("thecatisthehatter")     --> -1.737889192
```

#### `std/rand.e`

**Random Numbers** · Namespace: `random` · **Routinen:** 8 · Quelle: [std/rand.e](eu_include/std/rand.e)

##### `function rand_range(atom lo, atom hi)`
Returns a random integer from a specified inclusive integer range. **Rückgabe:** An **atom**, randomly drawn between `lo` and `hi` inclusive.

```euphoria
include std/rand.e as random
s = rand_range(18, 24)
-- s could be any of: 18, 19, 20, 21, 22, 23 or 24
```

##### `function rnd()`
Returns a random floating point number in the range 0 to 1. **Rückgabe:** An **atom**, randomly drawn between 0.0 and 1.0 inclusive.

```euphoria
include std/rand.e as random
set_rand(1001)
s = rnd()
  -- s is 0.6277338201
```

##### `function rnd_1()`
Returns a random floating point number in the range 0 to less than 1. **Rückgabe:** An **atom**, randomly drawn between 0.0 and a number less than 1.0

```euphoria
include std/rand.e as random
set_rand(1001)
s = rnd_1()
  -- s is 0.6277338201
```

##### `procedure set_rand(object seed)`
Resets the random number generator.

```euphoria
include std/rand.e as random
sequence s, t
s = repeat(0, 3)
t = s

set_rand(12345)
s[1] = rand(10)
s[2] = rand(100)
s[3] = rand(1000)

set_rand(12345)  -- same value for set_rand()
t[1] = rand(10)  -- same arguments to rand() as before
t[2] = rand(100)
t[3] = rand(1000)
-- at this point s and t will be identical
set_rand("") -- Reset the generator to an unknown seed.
t[1] = rand(10)  -- Could be anything now, no way to predict it.
```

##### `function get_rand()`
Retrieves the current values of the random generator's seeds. **Rückgabe:** a sequence. A 2-element sequence containing the values of the two internal seeds.

```euphoria
include std/rand.e as random
sequence seeds
 seeds = get_rand()
 some_func() -- Which might set the seeds to anything.
- set_rand(seeds) -- reset them back to whatever they were
                 -- before calling 'some_func()'.
```

##### `function chance(atom my_limit, atom top_limit = 100)`
Simulates the probability of a desired outcome. **Rückgabe:** an integer. 1 if the desired chance happened otherwise 0.

```euphoria
include std/rand.e as random
-- 65% of the days are sunny, so ...
 if chance(65) then
     puts(1, "Today will be a sunny day")
 elsif chance(40) then
     -- And 40% of non-sunny days it will rain.
     puts(1, "It will rain today")
 else
     puts(1, "Today will be a overcast day")
 end if
```

##### `function roll(object desired, integer sides = 6)`
Simulates the probability of a dice throw. **Rückgabe:** an integer. 0 if none of the desired outcomes occured, otherwise the face number that was rolled.

```euphoria
include std/rand.e as random
res = roll(1, 2)
      --> Simulate a coin toss.
res = roll({1,6})
      --> Try for a 1 or a 6 from a standard die toss.
res = roll({1,2,3,4}, 20)
      --> Looking for any number under 5 from a 20-sided die.
```

##### `function sample(sequence population, integer sample_size, integer sampling_method = 0)`
Selects a set of random samples from a population set. **Rückgabe:** A sequence. When `sampling_method` less than or equal to 0 then this is the set of samples, otherwise it returns a two-element sequence; the first is the samples, and the second is the remainder of the population (in the original order).

```euphoria
include std/rand.e as random
-- without replacement

set_rand("example")
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", 1)})
     --> "t"
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", 5)})
     --> "flukq"
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", -1)})
     --> ""
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", 26)})
     --> "kghrsxmjoeubaywlzftcpivqnd"
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", 25)})
    --> "omntrqsbjguaikzywvxflpedc"
```

#### `std/primes.e`

**Prime Numbers** · Namespace: `primes` · **Routinen:** 3 · Quelle: [std/primes.e](eu_include/std/primes.e)

##### `function calc_primes(integer approx_limit, atom time_limit_p = 10)`
Returns all the prime numbers below a threshold, with a cap on computation time. **Rückgabe:** A **sequence**, made of prime numbers in increasing order. The last value is the next prime number that falls on or *after* the value of `approx_limit`.

```euphoria
include std/primes.e as primes
? calc_primes(1000, 5)
-- On a very slow computer, you may only get all primes up to say 719.
-- On a faster computer, the last element printed out will be 1009.
-- This call will never take longer than 5 seconds.
```

##### `function next_prime(integer n, object fail_signal_p = -1, atom time_out_p = 1)`
Returns the next prime number on or after the supplied number. **Rückgabe:** An **integer**, which is prime only if it took less than one second to determine the next prime greater or equal to `n`.

```euphoria
include std/primes.e as primes
? next_prime(997)
-- On a very slow computer, you might get -997, but 1009 is expected.
```

##### `function prime_list(integer top_prime_p = 0)`
Returns a list of prime numbers. **Rückgabe:** An **sequence**, a list of prime numbers from `2` to `<=` `top_prime_p`

```euphoria
include std/primes.e as primes
sequence pList = prime_list(1000)
-- pList will now contain all the primes from 2 up to the largest less than or
--    equal to 1000, which is 997.
```

#### `std/scinot.e`

**std/scinot.e** · **Routinen:** 4 · Quelle: [std/scinot.e](eu_include/std/scinot.e)

(c) Copyright - See License.txt

##### `function bits_to_bytes(sequence bits)`
Description: Takes a sequence of bits (all elements either 0 or 1) and converts it into a sequence of bytes.

```euphoria
include std/scinot.e
object res = bits_to_bytes("")
```

##### `function bytes_to_bits(sequence bytes)`
Description: Converts a sequence of bytes (all elements integers between 0 and 255) and converts it into a sequence of bits. **Rückgabe:** Sequence of bits (ones and zeroes)

```euphoria
include std/scinot.e
object res = bytes_to_bits("")
```

##### `function scientific_to_float(sequence s, floating_point fp = NATIVE)`
Description: Takes a string reprepresentation of a number in scientific notation and the requested precision (DOUBLE or EXTENDED) and returns a sequence of bytes in the raw format of an IEEE 754 double or extended precision floating point number.  This value can be passed to the euphoria library function, ``float64_to_atom`` or ``float80_to_atom``, respectively. **Rückgabe:** Sequence of bytes that represents the physical form of the converted floating point number. Note: Does not check if the string exceeds IEEE 754 double precision limits.

```euphoria
include std/scinot.e
object res = scientific_to_float("")
```

##### `function scientific_to_atom(sequence s, floating_point fp = NATIVE)`
Description: Takes a string reprepresentation of a number in scientific notation and returns an atom. **Rückgabe:** Euphoria atom floating point number.

```euphoria
include std/scinot.e
object res = scientific_to_atom("")
```

#### `std/fenv.e`

**std/fenv.e** · **Routinen:** 3 · Quelle: [std/fenv.e](eu_include/std/fenv.e)

##### `function clear(object e_p)`
Clears a single exception or a sequence of exceptions

```euphoria
include std/fenv.e
object res = clear(wert)
```

##### `function raise(object e_p)`
Öffentliche Funktion `raise` aus `std/fenv.e`.

```euphoria
include std/fenv.e
object res = raise(wert)
```

##### `function test(object e_p)`
Öffentliche Funktion `test` aus `std/fenv.e`.

```euphoria
include std/fenv.e
object res = test(wert)
```

### 2.11 Java-Interoperabilität, C-FFI & Speicher

#### `std/java.e`

**Java Interoperability** · Namespace: `java` · **Routinen:** 9 · Quelle: [std/java.e](eu_include/std/java.e)

Exposes Java Virtual Machine reflection, dynamic JAR loading, object creation, method invocation, and field manipulation to Euphorix (OpenEuphoria syntax).

##### `function load_jar(sequence jar_path)`
Loads a .jar archive into the runtime classpath dynamically. **Rückgabe:** 1 on success, 0 on failure

```euphoria
include std/java.e as java
object res = java:load_jar("beispiel.txt")
```

##### `function find_class(sequence class_name)`
Resolves a Java class by its fully-qualified name or simple name in java.lang. **Rückgabe:** Class handle (>0) or 0 if not found.

```euphoria
include std/java.e as java
object res = java:find_class("Euphorix")
```

##### `function new_object(object class_or_name, sequence args = {})`
Instantiates a new Java object using the best matching constructor. **Rückgabe:** Object handle (>0) or 0 on failure.

```euphoria
include std/java.e as java
object res = java:new_object("Euphorix")
```

##### `function call_static(object class_or_name, sequence method_name, sequence args = {})`
Invokes a static method on a Java class. **Rückgabe:** Method result converted to Euphoria value, or 0.

```euphoria
include std/java.e as java
object res = java:call_static("Euphorix", "GET")
```

##### `function call_method(atom obj_handle, sequence method_name, sequence args = {})`
Invokes an instance method on a Java object handle. **Rückgabe:** Method result converted to Euphoria value, or 0.

```euphoria
include std/java.e as java
object res = java:call_method(handle, "GET")
```

##### `function get_field(object target_or_class, sequence field_name)`
Retrieves the value of a public field from a class or object. **Rückgabe:** Field value converted to Euphoria.

```euphoria
include std/java.e as java
object res = java:get_field(wert, "Euphorix")
```

##### `function set_field(object target_or_class, sequence field_name, object val)`
Sets the value of a public field on a class or object. **Rückgabe:** 1 on success, 0 on failure.

```euphoria
include std/java.e as java
object res = java:set_field(wert, "Euphorix", 10)
```

##### `function to_string(atom obj_handle)`
Calls toString() on a Java object handle and returns the Euphoria string. **Rückgabe:** Euphoria sequence string.

```euphoria
include std/java.e as java
object res = java:to_string(handle)
```

##### `function create_listener(object interface_class_or_name, integer routine_id)`
Creates a dynamic proxy implementing a Java listener interface (e.g. ActionListener, WindowListener, Runnable) which routes method calls to a Euphoria routine. **Rückgabe:** Proxy listener object handle (atom) or 0 on error.

```euphoria
include std/java.e as java
object res = java:create_listener("Euphorix", routine_id("mein_handler"))
```

#### `std/dll.e`

**Dynamic Linking to External Code** · Namespace: `dll` · **Routinen:** 5 · Quelle: [std/dll.e](eu_include/std/dll.e)

##### `function open_dll(sequence file_name)`
Opens a *Windows* dynamic link library (`.dll`) file, or a *Unix* shared library (`.so`) file. **Rückgabe:** An **atom**, actually a 32-bit address. 0 is returned if the `.dll` can not be found.

```euphoria
include std/dll.e as dll
atom user32
user32 = open_dll("user32.dll")
if user32 = 0 then
   puts(1, "Couldn't open user32.dll!\n")
end if
```

##### `function define_c_var(atom lib, sequence variable_name)`
Gets the address of a symbol in a shared library or in RAM. **Rückgabe:** An **atom**, the memory address of `variable_name`.

```euphoria
include std/dll.e as dll
object res = dll:define_c_var(10.5, "Euphorix")
```

##### `function define_c_proc(object lib, object routine_name, sequence arg_types)`
Defines the characteristics of either a C function, or a machine-code routine that you wish to call as a procedure from your Euphoria program. **Rückgabe:** A small **integer**, known as a routine id, will be returned.

```euphoria
include std/dll.e as dll
atom user32
integer ShowWindow

-- open user32.dll - it contains the ShowWindow C function
user32 = open_dll("user32.dll")

-- It has 2 parameters that are both C int.
ShowWindow = define_c_proc(user32, "ShowWindow", {C_INT, C_INT})
-- If ShowWindow used the cdecl convention,
-- we would have coded "+ShowWindow" here

if ShowWindow = -1 then
    puts(1, "ShowWindow not found!\n")
end if
```

##### `function define_c_func(object lib, object routine_name, sequence arg_types, atom return_type)`
Defines the characteristics of either a C function, or a machine-code routine that returns a value. **Rückgabe:** A small **integer**, known as a routine id, will be returned.

```euphoria
include std/dll.e as dll
atom user32
integer LoadIcon

-- open user32.dll - it contains the LoadIconA C function
user32 = open_dll("user32.dll")

-- It takes a C pointer and a C int as parameters.
-- It returns a C int as a result.
LoadIcon = define_c_func(user32, "LoadIconA",
                         {C_POINTER, C_INT}, C_INT)
-- We use "LoadIconA" here because we know that LoadIconA
-- needs the stdcall convention, as do
-- all standard .dll routines in the WINDOWS API.
-- To specify the cdecl convention, we would have used "+LoadIconA".

if LoadIcon = -1 then
    puts(1, "LoadIconA could not be found!\n")
end if
```

##### `function call_back(object id)`
Gets a machine address for an Euphoria procedure. **Rückgabe:** An **atom**, the address of the machine code of the routine. It can be used by *Windows*, an external C routine in a *Windows* `.dll`,  or *Unix* shared library (`.so`), as a 32-bit "call-back" address for calling your Euphoria routine.

```euphoria
include std/dll.e as dll
object res = dll:call_back(handle)
```

#### `std/machine.e`

**Machine Level Access** · Namespace: `machine` · **Routinen:** 16 · Quelle: [std/machine.e](eu_include/std/machine.e)

Warning: Some of these routines require a knowledge of machine-level programming. You could crash your system! These routines, along with `peek`, `poke` and `call`, let you access all

##### `function allocate(memory:positive_int n, types:boolean cleanup = 0)`
** === Memory Allocation This does the same as `allocate_data` but allows the DATA_EXECUTE defined word to cause it to return executable memory.

```euphoria
include std/machine.e as machine
object res = machine:allocate(10)
```

##### `function allocate_data(memory:positive_int n, types:boolean cleanup = 0)`
Allocate a contiguous block of data memory. **Rückgabe:** An **atom**, the address of the allocated memory or 0 if the memory can't be allocated. **NOTE** you must use either an atom or object to receive the returned value as sometimes the returned memory address is too larger for an integer to hold.

```euphoria
include std/machine.e as machine
buffer = allocate(100)
for i = 0 to 99 do
    poke(buffer+i, 0)
end for
```

##### `function allocate_pointer_array(sequence pointers, types:boolean cleanup = 0)`
Allocate a NULL terminated pointer array.

```euphoria
include std/machine.e as machine
atom pa
pa = allocate_pointer_array({ allocate_string("1"), allocate_string("2") })
```

##### `procedure free_pointer_array(atom pointers_array)`
Free a NULL terminated pointers array.

```euphoria
include std/machine.e as machine
machine:free_pointer_array(10.5)
```

##### `function allocate_string_pointer_array(object string_list, types:boolean cleanup = 0)`
Allocate a C-style null-terminated array of strings in memory **Rückgabe:** An **atom**, the address of the memory block where the string pointer array was stored.

```euphoria
include std/machine.e as machine
atom p = allocate_string_pointer_array({ "One", "Two", "Three" })
-- Same as C: char *p = { "One", "Two", "Three", NULL };
```

##### `function allocate_wstring(sequence s, types:boolean cleanup = 0)`
Create a C-style null-terminated wchar_t string in memory **Rückgabe:** An **atom**, the address of the allocated string, or 0 on failure.

```euphoria
include std/machine.e as machine
object res = machine:allocate_wstring("")
```

##### `function peek_wstring(atom addr)`
Returns a unicode (utf16) string that are stored at machine address a. **Rückgabe:** The **string**, at the memory position.  The terminator is the null word (two bytes equal to 0).

```euphoria
include std/machine.e as machine
object res = machine:peek_wstring(10.5)
```

##### `function poke_string(atom buffaddr, integer buffsize, sequence s)`
Stores a C-style null-terminated ANSI string in memory **Rückgabe:** An atom. If this is zero, then nothing was stored, otherwise it is the address of the first byte after the stored string.

```euphoria
include std/machine.e as machine
atom title

title = allocate(1000)
if poke_string(title, 1000, "The Wizard of Oz") then
    -- successful
else
    -- failed
end if
```

##### `function poke_wstring(atom buffaddr, integer buffsize, sequence s)`
Stores a C-style null-terminated Double-Byte string in memory. **Rückgabe:** An atom. If this is zero, then nothing was stored, otherwise it is the address of the first byte after the stored string.

```euphoria
include std/machine.e as machine
atom title

title = allocate(1000)
if poke_wstring(title, 1000, "The Wizard of Oz") then
    -- successful
else
    -- failed
end if
```

##### `function is_DEP_supported()`
@nodoc@

```euphoria
include std/machine.e as machine
object res = machine:is_DEP_supported()
```

##### `function is_using_DEP()`
@nodoc@

```euphoria
include std/machine.e as machine
object res = machine:is_using_DEP()
```

##### `procedure DEP_on(integer value)`
@nodoc@

```euphoria
include std/machine.e as machine
machine:DEP_on(1)
```

##### `function allocate_code(object data, memconst:valid_wordsize wordsize = 1)`
** === Allocating and Writing to memory: allocates and copies data into executable memory. **Rückgabe:** An **address**, The function returns the address in memory of the code, that can be safely executed whether DEP is enabled or not or 0 if it fails.  On the other hand, if you try to execute a code address returned by `allocate` with DEP enabled the program will receive a machine exception.

```euphoria
include std/machine.e as machine
object res = machine:allocate_code({})
```

##### `function allocate_string(sequence s, types:boolean cleanup = 0)`
Allocate a C-style null-terminated string in memory **Rückgabe:** An **atom**, the address of the memory block where the string was stored, or 0 on failure.

```euphoria
include std/machine.e as machine
atom title

title = allocate_string("The Wizard of Oz")
```

##### `function allocate_protect(object data, memconst:valid_wordsize wordsize = 1, valid_memory_protection_constant protection)`
Allocates and copies data into memory and gives it protection using `Standard Library Memory Protection Constants` or `Microsoft Windows Memory Protection Constants`.  The user may only pass in one of these constants.  If you only wish to execute a sequence as machine code use `allocate_code`. If you only want to read and write data into memory use `allocate`. See `http://msdn.microsoft.com/en-us/library/aa366786(VS.85).aspx "MSDN: Microsoft's Memory Protection Constants"` **Rückgabe:** An **address**, The function returns the address to the required memory or 0 if it fails.  This function is guaranteed to return memory on the 8 byte boundary.  It also guarantees that the memory returned with at least the protection given (but you may get more). If you want to call `allocate_protect( data, PAGE_READWRITE )`, you can use `allocate` instead.  It is more efficient and simpler. If you want to call `allocate_protect( data, PAGE_EXECUTE )`, you can use `allocate_code` instead.  It is simpler. You must not use `free` on memory returned from this function, instead use `free_code`.

```euphoria
include std/machine.e as machine
object res = machine:allocate_protect({}, wert)
```

##### `procedure free(object addr)`
Frees up a previously allocated block of memory.

```euphoria
include std/machine.e as machine
machine:free(wert)
```

#### `std/memory.e`

**Memory Management - Low-Level** · Namespace: `memory` · **Routinen:** 8 · Quelle: [std/memory.e](eu_include/std/memory.e)

##### `procedure deallocate(atom addr)`
@nodoc@ Internal use of the library only.  free() calls this.  It works with only atoms and in the SAFE implementation is different. @nodoc@

```euphoria
include std/memory.e as memory
memory:deallocate(10.5)
```

##### `procedure register_block(atom block_addr, atom block_len, integer protection)`
@nodoc@

```euphoria
include std/memory.e as memory
memory:register_block(10.5, 10.5, 1)
```

##### `procedure unregister_block(atom block_addr)`
@nodoc@

```euphoria
include std/memory.e as memory
memory:unregister_block(10.5)
```

##### `function safe_address(atom start, integer len, positive_int action)`
@nodoc@

```euphoria
include std/memory.e as memory
object res = memory:safe_address(10, 10, wert)
```

##### `procedure check_all_blocks()`
@nodoc@

```euphoria
include std/memory.e as memory
memory:check_all_blocks()
```

##### `function prepare_block(atom addr, integer a, integer protection)`
@nodoc@

```euphoria
include std/memory.e as memory
object res = memory:prepare_block(10.5, 10, 1)
```

##### `function dep_works()`
@nodoc@ Returns 1 if the DEP executing data only memory would cause an exception @nodoc@

```euphoria
include std/memory.e as memory
object res = memory:dep_works()
```

##### `procedure free_code(atom addr, integer size, valid_wordsize wordsize = 1)`
@nodoc@

```euphoria
include std/memory.e as memory
memory:free_code(10.5, 10)
```

#### `std/memconst.e`

**Memory Constants** · Namespace: `memconst` · **Routinen:** 3 · Quelle: [std/memconst.e](eu_include/std/memconst.e)

##### `function test_read(valid_memory_protection_constant protection)`
@nodoc@

```euphoria
include std/memconst.e as memconst
object res = memconst:test_read(wert)
```

##### `function test_write(valid_memory_protection_constant protection)`
@nodoc@

```euphoria
include std/memconst.e as memconst
object res = memconst:test_write(wert)
```

##### `function test_exec(valid_memory_protection_constant protection)`
@nodoc@

```euphoria
include std/memconst.e as memconst
object res = memconst:test_exec(wert)
```

#### `std/safe.e`

**Safe Machine Level Access** · Namespace: `safe` · **Routinen:** 12 · Quelle: [std/safe.e](eu_include/std/safe.e)

##### `function safe_address(machine_addr start, natural len, positive_int action)`
@nodoc@

```euphoria
include std/safe.e as safe
object res = safe:safe_address(10, 10, wert)
```

##### `procedure show_block(sequence block_info)`
@nodoc@

```euphoria
include std/safe.e as safe
safe:show_block("")
```

##### `procedure check_all_blocks()`
@nodoc@

```euphoria
include std/safe.e as safe
safe:check_all_blocks()
```

##### `procedure register_block(machine_addr block_addr, positive_int block_len, valid_memory_protection_constant memory_protection = PAGE_READ_WRITE)`
@nodoc@

```euphoria
include std/safe.e as safe
safe:register_block(wert, wert)
```

##### `procedure unregister_block(machine_addr block_addr)`
@nodoc@

```euphoria
include std/safe.e as safe
safe:unregister_block(wert)
```

##### `function prepare_block(int_addr iaddr, positive_int n, natural protection)`
@nodoc@

```euphoria
include std/safe.e as safe
object res = safe:prepare_block(wert, 10, wert)
```

##### `procedure deallocate(atom a)`
@devdoc@ Internal use of the library only.  `free` calls this.  It works with only atoms and in the unSAFE implementation is different. @nodoc@

```euphoria
include std/safe.e as safe
safe:deallocate(10)
```

##### `function dep_works()`
@devdoc@ Returns 1 if the DEP executing data only memory would cause an exception @nodoc@

```euphoria
include std/safe.e as safe
object res = safe:dep_works()
```

##### `procedure free_code(atom addr, integer size, valid_wordsize wordsize = 1)`
@nodoc@

```euphoria
include std/safe.e as safe
safe:free_code(10.5, 10)
```

##### `function info()`
Shawn's custom stuff: @nodoc@

```euphoria
include std/safe.e as safe
object res = safe:info()
```

##### `function memory_used()`
@nodoc@

```euphoria
include std/safe.e as safe
object res = safe:memory_used()
```

##### `function allocations()`
@nodoc@

```euphoria
include std/safe.e as safe
object res = safe:allocations()
```

#### `std/eumem.e`

**Pseudo Memory** · Namespace: `eumem` · **Routinen:** 3 · Quelle: [std/eumem.e](eu_include/std/eumem.e)

One use is to emulate PBR, such as Euphoria's map and stack types.

##### `function malloc(object mem_struct_p = 1, integer cleanup_p = 1)`
Allocates a block of (pseudo) memory. **Rückgabe:** A **handle**, to the acquired block. Once you acquire the handle you can use it as needed. Note that if `cleanup_p` is one, then the variable holding the handle must be capable of storing an atom (do not use an integer) as a double floating point value.

```euphoria
include std/eumem.e as eumem
my_spot = malloc()
 ram_space[my_spot] = my_data
```

##### `procedure free(atom mem_p)`
Deallocates a block of (pseudo) memory.

```euphoria
include std/eumem.e as eumem
my_spot = malloc(1,0)
 ram_space[my_spot] = my_data
     -- . . . do some processing  . . .
 free(my_spot)
```

##### `function valid(object mem_p, object mem_struct_p = 1)`
Validates a block of (pseudo) memory. **Rückgabe:** An **integer**,\\ 0 if either the `mem_p` is invalid or if the sequence at that location is the wrong length.\\ 1 if the handle and contents are okay.

```euphoria
include std/eumem.e as eumem
my_spot = malloc()
 ram_space[my_spot] = my_data
 . . . do some processing  . .
 if valid(my_spot, length(my_data)) then
     free(my_spot)
 end if
```

### 2.12 Fehlerbehandlung, Testing, Windows & Euphoria-Interna

#### `std/error.e`

**Errors and Warnings** · Namespace: `error` · **Routinen:** 5 · Quelle: [std/error.e](eu_include/std/error.e)

##### `procedure crash(sequence fmt, object data={})`
Crashes the running program and displays a formatted error message.

```euphoria
include std/error.e as error
if PI = 3 then
    crash("The structure of universe just changed -- reload solar_system.ex")
end if
```

##### `procedure crash_message(sequence msg)`
Specifies a final message to be displayed to your user, in the event that Euphoria has to shut down your program due to an error.

```euphoria
include std/error.e as error
crash_message("The password you entered must have at least 8 characters.")
pwd_key = input_text[1..8]
-- if ##input_text## is too short,
-- user will get a more meaningful message than
-- "index out of bounds".
```

##### `procedure crash_file(sequence file_path)`
Specifies a file path name in place of `"ex.err"` where you want any diagnostic information to be written.

```euphoria
include std/error.e as error
error:crash_file("beispiel.txt")
```

##### `procedure warning_file(object file_path)`
Specifies a file path where to output warnings.

```euphoria
include std/error.e as error
warning_file("warnings.lst")
-- some code
warning_file(0)
-- changed opinion: warnings will go to standard error as usual
```

##### `procedure crash_routine(integer func)`
Specifies a function to be called when an error takes place at run time.

```euphoria
include std/error.e as error
function report_error(integer dummy)
	  mylib:email("maintainer@remote_site.org", "ex.err")
   return 0 and dummy
end function
crash_routine(routine_id("report_error"))
```

#### `std/unittest.e`

**Unit Testing Framework** · Namespace: `unittest` · **Routinen:** 12 · Quelle: [std/unittest.e](eu_include/std/unittest.e)

Unit testing is the process of assuring that the smallest programming units are actually delivering functionality that complies with their specification. The units in question are usually individual routines rather than whole programs

##### `procedure set_test_verbosity(atom verbosity)`
Set the amount of information that is returned about passed and failed tests.

```euphoria
include std/unittest.e as unittest
unittest:set_test_verbosity(10.5)
```

##### `procedure set_wait_on_summary(integer to_wait)`
Requests the test report to pause before exiting.

```euphoria
include std/unittest.e as unittest
unittest:set_wait_on_summary(1)
```

##### `procedure set_accumulate_summary(integer accumulate)`
Requests the test report to save run stats in `"unittest.dat"` before exiting.

```euphoria
include std/unittest.e as unittest
unittest:set_accumulate_summary(1)
```

##### `function set_test_abort(integer abort_test)`
Sets the behavior on test failure, and return previous value. **Rückgabe:** An **integer**, the previous value for the setting.

```euphoria
include std/unittest.e as unittest
object res = unittest:set_test_abort(1)
```

##### `procedure test_report()`
Outputs the test report.

```euphoria
include std/unittest.e as unittest
unittest:test_report()
```

##### `procedure test_equal(sequence name, object expected, object outcome)`
Records whether a test passes by comparing two values.

```euphoria
include std/unittest.e as unittest
unittest:test_equal("Euphorix", wert, wert)
```

##### `procedure test_not_equal(sequence name, object a, object b)`
Records whether a test passes by comparing two values.

```euphoria
include std/unittest.e as unittest
unittest:test_not_equal("Euphorix", 10, 10)
```

##### `procedure test_true(sequence name, object outcome)`
Records whether a test passes.

```euphoria
include std/unittest.e as unittest
unittest:test_true("Euphorix", wert)
```

##### `procedure assert(object name, object outcome)`
Records whether a test passes. If it fails, the program also fails.

```euphoria
include std/unittest.e as unittest
unittest:assert("Euphorix", wert)
```

##### `procedure test_false(sequence name, object outcome)`
Records whether a test passes by comparing two values.

```euphoria
include std/unittest.e as unittest
unittest:test_false("Euphorix", wert)
```

##### `procedure test_fail(sequence name)`
Records that a test failed.

```euphoria
include std/unittest.e as unittest
unittest:test_fail("Euphorix")
```

##### `procedure test_pass(sequence name)`
Records that a test passed.

```euphoria
include std/unittest.e as unittest
unittest:test_pass("Euphorix")
```

#### `std/win32/msgbox.e`

**Windows Message Box** · Namespace: `msgbox` · **Routinen:** 1 · Quelle: [std/win32/msgbox.e](eu_include/std/win32/msgbox.e)

##### `function message_box(sequence text, sequence title, object style)`
Displays a window with a title, message, buttons and an icon, usually known as a message box. **Rückgabe:** An **integer**, the button which was clicked to close the message box, or 0 on failure.

```euphoria
include std/win32/msgbox.e as msgbox
object res = msgbox:message_box("Euphorix", "Euphorix Demo", wert)
```

#### `std/win32/sounds.e`

**Windows Sound** · Namespace: `sound` · **Routinen:** 1 · Quelle: [std/win32/sounds.e](eu_include/std/win32/sounds.e)

##### `procedure sound(atom sound_type = SND_DEFAULT)`
Makes a sound.

```euphoria
include std/win32/sounds.e as sound
sound( SND_EXCLAMATION )
```

#### `euphoria/debug/debug.e`

**euphoria/debug/debug.e** · Namespace: `debug` · **Routinen:** 23 · Quelle: [euphoria/debug/debug.e](eu_include/euphoria/debug/debug.e)

##### `function call_stack()`
** === Debugging Routines Description: Returns information about the call stack of the code currently running. **Rückgabe:** A sequence where each element represents one level in the call stack.  See the `Call Stack Constants` for constants that can be used to access the call stack information. # routine name # file name # line number

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:call_stack()
```

##### `procedure initialize_debugger(atom init_ptr)`
Description: Initializes an external debugger.

```euphoria
include euphoria/debug/debug.e as debug
debug:initialize_debugger(10.5)
```

##### `procedure set_debug_rid(DEBUG_ROUTINE rtn, integer rid)`
Description: Used to initialize the external debuggers handlers.

```euphoria
include euphoria/debug/debug.e as debug
debug:set_debug_rid(wert, routine_id("mein_handler"))
```

##### `function read_object(atom sym)`
Öffentliche Funktion `read_object` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:read_object(10.5)
```

##### `procedure trace_off()`
Öffentliche Prozedur `trace_off` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
debug:trace_off()
```

##### `procedure disable_trace()`
Öffentliche Prozedur `disable_trace` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
debug:disable_trace()
```

##### `procedure step_over()`
Öffentliche Prozedur `step_over` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
debug:step_over()
```

##### `procedure abort_program()`
Öffentliche Prozedur `abort_program` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
debug:abort_program()
```

##### `function get_current_line()`
Öffentliche Funktion `get_current_line` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:get_current_line()
```

##### `function symbol_lookup(sequence name, integer line = get_current_line(), atom pc = get_pc())`
Öffentliche Funktion `symbol_lookup` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:symbol_lookup("Euphorix")
```

##### `function get_pc()`
Öffentliche Funktion `get_pc` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:get_pc()
```

##### `function is_novalue(atom sym_ptr)`
Öffentliche Funktion `is_novalue` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:is_novalue(10.5)
```

##### `function debugger_call_stack()`
Öffentliche Funktion `debugger_call_stack` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:debugger_call_stack()
```

##### `function break_routine(atom routine_sym, integer enable)`
Öffentliche Funktion `break_routine` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:break_routine(routine_id("mein_handler"), 1)
```

##### `function get_name(atom sym)`
Öffentliche Funktion `get_name` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:get_name(10.5)
```

##### `function get_source(integer line)`
Öffentliche Funktion `get_source` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:get_source(1)
```

##### `function get_file_no(integer line)`
Öffentliche Funktion `get_file_no` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:get_file_no(1)
```

##### `function get_file_name(integer file_no)`
Öffentliche Funktion `get_file_name` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:get_file_name("beispiel.txt")
```

##### `function get_file_line(integer line)`
Öffentliche Funktion `get_file_line` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:get_file_line(1)
```

##### `function get_next(atom sym)`
Öffentliche Funktion `get_next` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:get_next(10.5)
```

##### `function is_variable(atom sym_ptr)`
Öffentliche Funktion `is_variable` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:is_variable(10.5)
```

##### `function get_parameter_syms(atom rtn_sym)`
Öffentliche Funktion `get_parameter_syms` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:get_parameter_syms(10.5)
```

##### `function get_symbol_table()`
Öffentliche Funktion `get_symbol_table` aus `euphoria/debug/debug.e`.

```euphoria
include euphoria/debug/debug.e as debug
object res = debug:get_symbol_table()
```

#### `euphoria/info.e`

**Euphoria Information** · Namespace: `info` · **Routinen:** 17 · Quelle: [euphoria/info.e](eu_include/euphoria/info.e)

##### `function platform_name()`
Get the platform name **Rückgabe:** A **sequence**, containing the platform name, i.e. Windows, Linux, FreeBSD or OS X.

```euphoria
include euphoria/info.e as info
object res = info:platform_name()
```

##### `function arch_bits()`
Get the native architecture word size. **Rückgabe:** A **sequence** in the form of "%d-bit", where %d is the word size for the architecture for which this version of euphoria was built.

```euphoria
include euphoria/info.e as info
object res = info:arch_bits()
```

##### `function version()`
Get the version, as an integer, of the host Euphoria **Rückgabe:** An **integer**, representing Major, Minor and Patch versions. Version 4.0.0 will return 40000, 4.0.1 will return 40001, 5.6.2 will return 50602, 5.12.24 will return 512624, etc...

```euphoria
include euphoria/info.e as info
object res = info:version()
```

##### `function version_major()`
Get the major version of the host Euphoria **Rückgabe:** An **integer**, representing the Major version number. Version 4.0.0 will return 4, version 5.6.2 will return 5, etc...

```euphoria
include euphoria/info.e as info
object res = info:version_major()
```

##### `function version_minor()`
Get the minor version of the hosting Euphoria **Rückgabe:** An **integer**, representing the Minor version number. Version 4.0.0 will return 0, 4.1.0 will return 1, 5.6.2 will return 6, etc...

```euphoria
include euphoria/info.e as info
object res = info:version_minor()
```

##### `function version_patch()`
Get the patch version of the hosting Euphoria **Rückgabe:** An **integer**, representing the Path version number. Version 4.0.0 will return 0, 4.0.1 will return 1, 5.6.2 will return 2, etc...

```euphoria
include euphoria/info.e as info
object res = info:version_patch()
```

##### `function version_node(integer full = 0, integer n = 12)`
Get the source code node id of the hosting Euphoria **Rückgabe:** A text **sequence**, containing the source code management systems node id that globally identifies the executing Euphoria.

```euphoria
include euphoria/info.e as info
object res = info:version_node(0, 12)
```

##### `function version_revision()`
Get the source code revision of the hosting Euphoria **Rückgabe:** A text **sequence**, containing the source code management systems revision number that the executing Euphoria was built from.

```euphoria
include euphoria/info.e as info
object res = info:version_revision()
```

##### `function version_date(integer full = 0)`
Get the compilation date of the hosting Euphoria **Rückgabe:** A text **sequence** containing the commit date of the the associated SCM revision. The date/time is UTC.

```euphoria
include euphoria/info.e as info
object res = info:version_date(0)
```

##### `function version_type()`
Get the type version of the hosting Euphoria **Rückgabe:** A **sequence**, representing the Type version string. Version 4.0.0 alpha 1 will return `alpha 1`. 4.0.0 beta 2 will return `beta 2`. 4.0.0 final, or release, will return `release`.

```euphoria
include euphoria/info.e as info
object res = info:version_type()
```

##### `function version_string(integer full = 0)`
Get a normal version string **Rückgabe:** A **#sequence**, representing the entire version information in one string. The amount of detail you get depends on if this version of Euphoria has been compiled as a developmental version (more detailed version information) or if you have indicated TRUE for the `full` argument.

```euphoria
include euphoria/info.e as info
object res = info:version_string(0)
```

##### `function version_string_short()`
Get a short version string **Rückgabe:** A **sequence**, representing the Major, Minor and Patch all in one string.

```euphoria
include euphoria/info.e as info
object res = info:version_string_short()
```

##### `function version_string_long(integer full = 0)`
Get a long version string **Rückgabe:** A **#sequence**, representing the entire version information in one string. The amount of detail you get depends on if this version of Euphoria has been compiled as a developmental version (more detailed version information) or if you have indicated TRUE for the `full` argument.

```euphoria
include euphoria/info.e as info
object res = info:version_string_long(0)
```

##### `function euphoria_copyright()`
Get the copyright statement for Euphoria **Rückgabe:** A **sequence**, containing 2 sequences: product name and copyright message

```euphoria
include euphoria/info.e as info
sequence info = euphoria_copyright()
-- info = {
--     "Euphoria v4.0.0 alpha 3",
--     "Copyright (c) XYZ, ABC\n" &
--     "Copyright (c) ABC, DEF"
-- }
```

##### `function pcre_copyright()`
Get the copyright statement for PCRE. **Rückgabe:** A **sequence**, containing 2 sequences: product name and copyright message.

```euphoria
include euphoria/info.e as info
object res = info:pcre_copyright()
```

##### `function all_copyrights()`
Get all copyrights associated with this version of Euphoria. **Rückgabe:** A **sequence**, of product names and copyright messages.

```euphoria
include euphoria/info.e as info
{
    { ProductName, CopyrightMessage },
    { ProductName, CopyrightMessage },
    ...
}
```

##### `function start_time()`
Euphoria start time. This time represents the time Euphoria itself started. This time is recorded before any of the users code is opened, parsed or executed. It can provide accurate timing information as to how long it takes for your application to go from start time to usable time. **Rückgabe:** An **atom** representing the start time of Euphoria itself

```euphoria
include euphoria/info.e as info
object res = info:start_time()
```

#### `euphoria/keywords.e`

**Keyword Data** · Namespace: `keywords` · **Routinen:** 0 · Quelle: [euphoria/keywords.e](eu_include/euphoria/keywords.e)

Keywords and routines built in to Euphoria.

*Dieses Modul exportiert Konstanten/Typen oder bündelt Submodule per `include` (keine eigenen Prozeduren/Funktionen).*

```euphoria
include euphoria/keywords.e
```

#### `euphoria/stddebug.e`

**euphoria/stddebug.e** · Namespace: `stddebug` · **Routinen:** 0 · Quelle: [euphoria/stddebug.e](eu_include/euphoria/stddebug.e)

TODO: document this file, i.e. what is it for, how is it used, do we have tests using it, is it up to date, etc...

*Dieses Modul exportiert Konstanten/Typen oder bündelt Submodule per `include` (keine eigenen Prozeduren/Funktionen).*

```euphoria
include euphoria/stddebug.e
```

#### `euphoria/symstruct.e`

**euphoria/symstruct.e** · Namespace: `symstruct` · **Routinen:** 0 · Quelle: [euphoria/symstruct.e](eu_include/euphoria/symstruct.e)

*Dieses Modul exportiert Konstanten/Typen oder bündelt Submodule per `include` (keine eigenen Prozeduren/Funktionen).*

```euphoria
include euphoria/symstruct.e
```

#### `euphoria/syncolor.e`

**Syntax Coloring** · Namespace: `syncolor` · **Routinen:** 6 · Quelle: [euphoria/syncolor.e](eu_include/euphoria/syncolor.e)

Syntax Color Break Euphoria statements into words with multiple colors. The editor and pretty printer (eprint.ex) both use this file.

##### `procedure set_colors(sequence pColorList)`
** === Routines

```euphoria
include euphoria/syncolor.e as syncolor
syncolor:set_colors("kunden")
```

##### `procedure init_class()`
Öffentliche Prozedur `init_class` aus `euphoria/syncolor.e`.

```euphoria
include euphoria/syncolor.e as syncolor
syncolor:init_class()
```

##### `function new()`
Create a new colorizer state

```euphoria
include euphoria/syncolor.e as syncolor
object res = syncolor:new()
```

##### `procedure reset(atom state = g_state)`
Öffentliche Prozedur `reset` aus `euphoria/syncolor.e`.

```euphoria
include euphoria/syncolor.e as syncolor
syncolor:reset(10.5)
```

##### `procedure keep_newlines(integer val = 1, atom state = g_state)`
Öffentliche Prozedur `keep_newlines` aus `euphoria/syncolor.e`.

```euphoria
include euphoria/syncolor.e as syncolor
syncolor:keep_newlines(1, 10.5)
```

##### `function SyntaxColor(sequence pline, atom state=g_state, multiline_token multi = 0)`
Parse Euphoria code into tokens of like colors. **Rückgabe:** A sequence that looks like:

```euphoria
include euphoria/syncolor.e as syncolor
{{color1, "text1"}, {color2, "text2"}, ... }
```

#### `euphoria/tokenize.e`

**Euphoria Source Tokenizer** · Namespace: `tokenize` · **Routinen:** 15 · Quelle: [euphoria/tokenize.e](eu_include/euphoria/tokenize.e)

##### `function error_string(integer err)`
Get an error message string for a given error code.

```euphoria
include euphoria/tokenize.e as tokenize
object res = tokenize:error_string(1)
```

##### `function new()`
Create a new tokenizer state

```euphoria
include euphoria/tokenize.e as tokenize
object res = tokenize:new()
```

##### `procedure reset(atom state = g_state)`
Reset the state to begin parsing a new file

```euphoria
include euphoria/tokenize.e as tokenize
tokenize:reset(10.5)
```

##### `procedure keep_builtins(integer val = 1, atom state = g_state)`
Specify whether to identify builtins specially or not default is FALSE

```euphoria
include euphoria/tokenize.e as tokenize
tokenize:keep_builtins(1, 10.5)
```

##### `procedure keep_keywords(integer val = 1, atom state = g_state)`
Specify whether to identify keywords specially or not default is TRUE

```euphoria
include euphoria/tokenize.e as tokenize
tokenize:keep_keywords(1, 10.5)
```

##### `procedure keep_whitespace(integer val = 1, atom state = g_state)`
Return white space (other than newlines) as tokens. default is FALSE

```euphoria
include euphoria/tokenize.e as tokenize
tokenize:keep_whitespace(1, 10.5)
```

##### `procedure keep_newlines(integer val = 1, atom state = g_state)`
Return new lines as tokens. default is FALSE

```euphoria
include euphoria/tokenize.e as tokenize
tokenize:keep_newlines(1, 10.5)
```

##### `procedure keep_comments(integer val = 1, atom state = g_state)`
Return comments as tokens default is FALSE

```euphoria
include euphoria/tokenize.e as tokenize
tokenize:keep_comments(1, 10.5)
```

##### `procedure return_literal_string(integer val = 1, atom state = g_state)`
When returning string tokens, we have the option to process them and return their value, or to return the literal text that made up the original string. Right now, this option only affects the processing of hex strings. default is FALSE - process the string and return its value

```euphoria
include euphoria/tokenize.e as tokenize
tokenize:return_literal_string(1, 10.5)
```

##### `procedure string_strip_quotes(integer val = 1, atom state = g_state)`
When returning string tokens, we have the option to strip the quotes. default is TRUE

```euphoria
include euphoria/tokenize.e as tokenize
tokenize:string_strip_quotes(1, 10.5)
```

##### `procedure string_numbers(integer val = 1, atom state = g_state)`
Return TDATA for all T_NUMBER tokens in "string" format. Defaults: * T_NUMBER tokens return atoms * T_CHAR tokens return single integer chars * T_EOF tokens return undefined data * Other tokens return strings

```euphoria
include euphoria/tokenize.e as tokenize
tokenize:string_numbers(1, 10.5)
```

##### `function last_multiline_token()`
**Rückgabe:** One of 0, TF_COMMENT_MULTIPLE, TF_STRING_BACKTICK, TF_STRING_TRIPLE.

```euphoria
include euphoria/tokenize.e as tokenize
object res = tokenize:last_multiline_token()
```

##### `function tokenize_string(sequence code, atom state = g_state, integer stop_on_error = TRUE, multiline_token multi = 0)`
Tokenize euphoria source code **Rückgabe:** Sequence of tokens

```euphoria
include euphoria/tokenize.e as tokenize
object res = tokenize:tokenize_string("")
```

##### `function tokenize_file(sequence fname, atom state = g_state, integer mode = io:BINARY_MODE)`
Tokenize euphoria source code **Rückgabe:** Sequence of tokens

```euphoria
include euphoria/tokenize.e as tokenize
object res = tokenize:tokenize_file("beispiel.txt")
```

##### `procedure show_tokens(integer fh, sequence tokens)`
Print token names and data for each token in `tokens` to the file handle `fh`

```euphoria
include euphoria/tokenize.e as tokenize
tokenize:show_tokens(1, "")
```
