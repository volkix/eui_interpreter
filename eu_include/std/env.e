--****
-- == Umgebungs- & .env-Konfigurations-Loader (std/env.e)
--
-- Lädt `.env`-Dateien (`KEY=VALUE`, `export KEY=VALUE`, Kommentare `#`, einfache/doppelte
-- Anführungszeichen) und kombiniert sie sauber mit den echten Betriebssystem-Umgebungsvariablen.
-- Echte OS-Umgebungsvariablen haben standardmäßig Vorrang vor `.env`-Einträgen.
--

namespace env

include std/io.e as io
include std/text.e as text
include std/filesys.e as fs
include std/get.e as get

-- Geladene Schlüssel-Wert-Paare: {{key, val}, ...}
sequence env_store = {}

function find_key(sequence key)
    for i = 1 to length(env_store) do
        if equal(env_store[i][1], key) then
            return i
        end if
    end for
    return 0
end function

--**
-- Setzt einen Konfigurationswert im In-Process-Umgebungsspeicher.
public procedure set(sequence key, sequence val)
    integer idx = find_key(key)
    if idx > 0 then
        env_store[idx][2] = val
    else
        env_store = append(env_store, {key, val})
    end if
end procedure

--**
-- Löscht alle bisher geladenen `.env`-Einträge aus dem Speicher.
public procedure clear()
    env_store = {}
end procedure

function unquote_env(sequence raw)
    sequence s = text:trim(raw)
    if length(s) >= 2 then
        integer first = s[1]
        integer last  = s[$]
        if (first = '"' and last = '"') or (first = '\'' and last = '\'') then
            s = s[2..$-1]
            if first = '"' then
                -- Gängige Escape-Sequenzen in doppelt gequoteten Werten
                sequence out = ""
                integer i = 1
                while i <= length(s) do
                    if s[i] = '\\' and i < length(s) then
                        integer nxt = s[i+1]
                        if nxt = 'n' then out = append(out, '\n')
                        elsif nxt = 'r' then out = append(out, '\r')
                        elsif nxt = 't' then out = append(out, '\t')
                        else out = append(out, nxt)
                        end if
                        i += 2
                    else
                        out = append(out, s[i])
                        i += 1
                    end if
                end while
                return out
            end if
            return s
        end if
    end if
    -- Inline-Kommentare (` # ...`) bei ungequoteten Werten entfernen
    for i = 1 to length(s) do
        if s[i] = '#' and i > 1 and (s[i-1] = ' ' or s[i-1] = '\t') then
            return text:trim(s[1..i-1])
        end if
    end for
    return s
end function

--**
-- Lädt eine `.env`-Datei.
-- * `overwrite`: Bei `0` (Standard) überschreiben echte OS-Umgebungsvariablen die `.env`-Datei.
--   Bei `1` gewinnt die `.env`-Datei.
-- Gibt die Anzahl geladener Einträge zurück (oder `-1`, falls Datei nicht existiert).
public function load(sequence filepath = ".env", integer overwrite = 0)
    if not fs:file_exists(filepath) then
        return -1
    end if
    object raw = io:read_file(filepath)
    if not sequence(raw) then
        return -1
    end if

    integer count = 0
    sequence lines = {}
    integer start = 1
    for i = 1 to length(raw) do
        if raw[i] = '\n' then
            sequence ln = raw[start..i-1]
            if length(ln) > 0 and ln[$] = '\r' then ln = ln[1..$-1] end if
            lines = append(lines, ln)
            start = i + 1
        end if
    end for
    if start <= length(raw) then
        sequence ln = raw[start..$]
        if length(ln) > 0 and ln[$] = '\r' then ln = ln[1..$-1] end if
        lines = append(lines, ln)
    end if

    for i = 1 to length(lines) do
        sequence ln = text:trim(lines[i])
        if length(ln) = 0 or ln[1] = '#' then
            continue
        end if
        if length(ln) > 7 and equal(ln[1..7], "export ") then
            ln = text:trim(ln[8..$])
        end if
        integer eq = find('=', ln)
        if eq <= 1 then
            continue
        end if
        sequence k = text:trim(ln[1..eq-1])
        sequence v = unquote_env(ln[eq+1..$])
        if length(k) > 0 then
            object sys_v = getenv(k)
            if overwrite or atom(sys_v) then
                set(k, v)
                count += 1
            end if
        end if
    end for
    return count
end function

--**
-- Liest eine Konfigurationsvariable (prüft erst `.env`-Store / OS-Umgebung).
public function get(sequence key, sequence def_val = "")
    integer idx = find_key(key)
    if idx > 0 then
        return env_store[idx][2]
    end if
    object sys_v = getenv(key)
    if sequence(sys_v) then
        return sys_v
    end if
    return def_val
end function

--**
-- Prüft, ob eine Variable gesetzt ist (im Store oder in der OS-Umgebung).
public function has(sequence key)
    if find_key(key) > 0 then return 1 end if
    return sequence(getenv(key))
end function

--**
-- Liest eine Ganzzahl-Variable (mit Fallback `def_val`).
public function get_int(sequence key, integer def_val = 0)
    sequence s = text:trim(get(key, ""))
    if length(s) = 0 then return def_val end if
    sequence v = get:value(s)
    if length(v) = 2 and v[1] = get:GET_SUCCESS and atom(v[2]) then
        return floor(v[2])
    end if
    return def_val
end function

--**
-- Liest eine Boolean-Variable (`true`/`1`/`yes`/`on` -> `1`, `false`/`0`/`no`/`off` -> `0`).
public function get_bool(sequence key, integer def_val = 0)
    sequence s = text:lower(text:trim(get(key, "")))
    if length(s) = 0 then return def_val end if
    if equal(s, "1") or equal(s, "true") or equal(s, "yes") or equal(s, "on") or equal(s, "ja") then
        return 1
    elsif equal(s, "0") or equal(s, "false") or equal(s, "no") or equal(s, "off") or equal(s, "nein") then
        return 0
    end if
    return def_val
end function

--**
-- Liest eine Pflichtvariable und bricht mit klarer Fehlermeldung ab, falls sie fehlt oder leer ist.
public function require(sequence key)
    sequence val = get(key, "")
    if length(val) = 0 then
        printf(2, "[ENV] Fehlende Pflicht-Umgebungsvariable: %s\n", {key})
        abort(1)
    end if
    return val
end function

--**
-- Gibt alle aktuell im `.env`-Store geladenen `{key, value}`-Paare zurück.
public function all()
    return env_store
end function
