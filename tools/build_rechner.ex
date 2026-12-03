-- =============================================================================
-- Euphorix Finanzsuite – Rechner- & Wissens-Generator (100% Pure Euphorix)
--
-- Liest die Rohdaten aus tools/finanz_pipeline/data/*.html mittels eines
-- echten Tokenizing-HTML-Parsers ein und erzeugt:
--   1. Schlanke, mobile-freundliche, eigenständige Rechner-Masken in
--      html/rechner/*.html (ohne erklärende Fließtexte, ohne Heydorn-Altlasten)
--   2. Zentrale Wissens- & Erläuterungsdatenbank in html/rechner/wissen.json
--   3. Bereinigten Rechner-Katalog in tools/calculators.json
--
-- Ausführen: ./euphorix tools/build_rechner.ex
-- =============================================================================

include std/io.e as io
include std/filesys.e as fs
include std/text.e as text
include std/search.e as search
include std/sort.e as sort
include std/regex.e as re

constant DATA_DIR   = "tools/finanz_pipeline/data"
constant OUTPUT_DIR = "html/rechner"
constant WISSEN_OUT = "html/rechner/wissen.json"
constant KATALOG_OUT = "tools/calculators.json"

-- Token-Typen für den HTML-Tokenizer
constant
    TOK_TEXT   = 1,
    TOK_OPEN   = 2,
    TOK_CLOSE  = 3,
    TOK_SCRIPT = 4

-- =============================================================================
-- Hilfsfunktionen: Zeichen, HTML-Entities, Textbereinigung, JSON-Escaping
-- =============================================================================

function is_space(integer c)
    return c = ' ' or c = '\t' or c = '\n' or c = '\r'
end function

function is_name_char(integer c)
    return (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z') or
           (c >= '0' and c <= '9') or c = '-' or c = '_' or c = ':'
end function

function collapse_ws(sequence s)
    sequence out = ""
    integer in_ws = 0
    for i = 1 to length(s) do
        integer c = s[i]
        if is_space(c) then
            if not in_ws and length(out) > 0 then
                out &= ' '
                in_ws = 1
            end if
        else
            out &= c
            in_ws = 0
        end if
    end for
    if length(out) > 0 and out[$] = ' ' then
        out = out[1..$-1]
    end if
    return out
end function

function decode_entities(sequence s)
    sequence r = s
    sequence map_ent = {
        {"&nbsp;",   " "},
        {"&#160;",   " "},
        {"&auml;",   "ä"}, {"&ouml;", "ö"}, {"&uuml;", "ü"},
        {"&Auml;",   "Ä"}, {"&Ouml;", "Ö"}, {"&Uuml;", "Ü"},
        {"&szlig;",  "ß"},
        {"&euro;",   "€"}, {"&#8364;", "€"},
        {"&quot;",   "\""}, {"&#34;", "\""},
        {"&apos;",   "'"}, {"&#39;", "'"},
        {"&lt;",     "<"}, {"&gt;", ">"},
        {"&sect;",   "§"},
        {"&ndash;",  "–"}, {"&mdash;", "—"},
        {"&bdquo;",  "„"}, {"&ldquo;", "“"},
        {"&lsquo;",  "‘"}, {"&rsquo;", "’"},
        {"&hellip;", "…"},
        {"&sup2;",   "²"}, {"&sup3;", "³"},
        {"&deg;",    "°"}, {"&times;", "×"},
        {"&minus;",  "−"}, {"&plusmn;", "±"},
        {"&bull;",   "•"}, {"&middot;", "·"},
        {"&amp;",    "&"}
    }
    for i = 1 to length(map_ent) do
        if search:match(map_ent[i][1], r) then
            r = search:match_replace(map_ent[i][1], r, map_ent[i][2])
        end if
    end for
    return r
end function

function escape_html(sequence s)
    sequence r = s
    r = search:match_replace("&", r, "&amp;")
    r = search:match_replace("<", r, "&lt;")
    r = search:match_replace(">", r, "&gt;")
    r = search:match_replace("\"", r, "&quot;")
    return r
end function

function json_escape(sequence s)
    sequence out = "\""
    for i = 1 to length(s) do
        integer c = s[i]
        if c = '"' then
            out &= "\\\""
        elsif c = '\\' then
            out &= "\\\\"
        elsif c = '\n' then
            out &= "\\n"
        elsif c = '\r' then
            -- ignorieren
        elsif c = '\t' then
            out &= "\\t"
        elsif c < 32 then
            out &= " "
        else
            out &= c
        end if
    end for
    out &= "\""
    return out
end function

function sanitize_neutral_text(sequence s)
    sequence r = collapse_ws(decode_entities(s))
    -- Fremdreferenzen und Ich-Form aus Alttexten neutralisieren
    sequence reps = {
        {"n-heydorn.de", ""},
        {"Heydorn-Finanzrechner", "Finanzportal"},
        {"Heydorn-Rechner", "Rechner"},
        {"Dipl.-Ing. Norbert Heydorn", "Euphorix"},
        {"Norbert Heydorn", "Euphorix"},
        {"Heydorn", "Euphorix"},
        {"meinen Sparrechner", "den Sparrechner"},
        {"meinem Sparrechner", "dem Sparrechner"},
        {"meinen Zinsrechner", "den Zinsrechner"},
        {"meinem Zinsrechner", "dem Zinsrechner"},
        {"meinen Rechner", "den Rechner"},
        {"meinem Rechner", "dem Rechner"},
        {"meine Rechner", "die Rechner"},
        {"mein Rechner", "dieser Rechner"},
        {"auf meiner Seite", "im Finanzportal"},
        {"meiner Seite", "diesem Portal"},
        {"auf dieser Webseite", "im Finanzportal"},
        {"euphorix.org", "Euphorix Finanzportal"},
        {"  ", " "}
    }
    for i = 1 to length(reps) do
        if search:match(reps[i][1], r) then
            r = search:match_replace(reps[i][1], r, reps[i][2])
        end if
    end for
    return text:trim(r)
end function

function ends_with(sequence s, sequence suf)
    if length(s) < length(suf) then return 0 end if
    return equal(s[$-length(suf)+1..$], suf)
end function

function starts_with(sequence s, sequence pre)
    if length(s) < length(pre) then return 0 end if
    return equal(s[1..length(pre)], pre)
end function

-- =============================================================================
-- Echter Tokenizing-HTML-Parser (kein fragiles Regex-Slicing!)
-- =============================================================================

function parse_attributes(sequence attr_str)
    sequence attrs = {}
    integer n = length(attr_str)
    integer i = 1
    while i <= n do
        while i <= n and (is_space(attr_str[i]) or attr_str[i] = '/') do
            i += 1
        end while
        if i > n then exit end if

        integer name_start = i
        while i <= n and not is_space(attr_str[i]) and attr_str[i] != '=' and attr_str[i] != '/' do
            i += 1
        end while
        sequence aname = text:lower(attr_str[name_start..i-1])
        if length(aname) = 0 then
            i += 1
            continue
        end if

        while i <= n and is_space(attr_str[i]) do i += 1 end while

        sequence aval = ""
        if i <= n and attr_str[i] = '=' then
            i += 1
            while i <= n and is_space(attr_str[i]) do i += 1 end while
            if i <= n and (attr_str[i] = '"' or attr_str[i] = '\'') then
                integer q = attr_str[i]
                i += 1
                integer vstart = i
                while i <= n and attr_str[i] != q do
                    i += 1
                end while
                aval = attr_str[vstart..i-1]
                if i <= n then i += 1 end if
            else
                integer vstart = i
                while i <= n and not is_space(attr_str[i]) do
                    i += 1
                end while
                aval = attr_str[vstart..i-1]
            end if
        else
            aval = aname -- Boolean-Attribut wie checked, readonly, selected
        end if

        attrs = append(attrs, {aname, aval})
    end while
    return attrs
end function

function get_attr(sequence attrs, sequence key, sequence def_val = "")
    sequence k = text:lower(key)
    for i = 1 to length(attrs) do
        if equal(attrs[i][1], k) then
            return attrs[i][2]
        end if
    end for
    return def_val
end function

function has_attr(sequence attrs, sequence key)
    sequence k = text:lower(key)
    for i = 1 to length(attrs) do
        if equal(attrs[i][1], k) then
            return 1
        end if
    end for
    return 0
end function

function tokenize_html(sequence html)
    sequence tokens = {}
    integer n = length(html)
    integer i = 1
    integer text_start = 1

    while i <= n do
        integer lt = find('<', html, i)
        if lt = 0 then
            if text_start <= n then
                tokens = append(tokens, {TOK_TEXT, html[text_start..n], {}})
            end if
            exit
        end if

        if lt > text_start then
            tokens = append(tokens, {TOK_TEXT, html[text_start..lt-1], {}})
        end if

        -- Nur echtes Tag starten, wenn nach '<' ein Buchstabe, '/', '!' oder '?' folgt
        if lt + 1 <= n then
            integer nxt = html[lt+1]
            integer is_tag_start = (nxt = '/' or nxt = '!' or nxt = '?' or
                                    (nxt >= 'a' and nxt <= 'z') or (nxt >= 'A' and nxt <= 'Z'))
            if not is_tag_start then
                tokens = append(tokens, {TOK_TEXT, "<", {}})
                i = lt + 1
                text_start = i
                continue
            end if
        end if

        -- HTML-Kommentar <!-- ... -->
        if lt + 3 <= n and equal(html[lt..lt+3], "<!--") then
            integer cend = search:match("-->", html, lt + 4)
            if cend = 0 then
                exit
            end if
            i = cend + 3
            text_start = i
            continue
        end if

        -- DOCTYPE / Processing Instruction
        if lt + 1 <= n and (html[lt+1] = '!' or html[lt+1] = '?') then
            integer gt = find('>', html, lt + 2)
            if gt = 0 then exit end if
            i = gt + 1
            text_start = i
            continue
        end if

        -- Tag-Ende suchen (Strings in Attributen berücksichtigen, aber kaputte Quotes wie value=0"> abfangen)
        integer j = lt + 1
        integer in_q = 0
        integer q_nl = 0
        integer prev_non_ws = 0
        while j <= n do
            integer ch = html[j]
            if in_q != 0 then
                if ch = in_q then
                    in_q = 0
                    q_nl = 0
                elsif ch = '\n' then
                    q_nl = 1
                elsif ch = '>' and (q_nl or j - lt > 240) then
                    exit
                end if
            else
                if (ch = '"' or ch = '\'') and prev_non_ws = '=' then
                    in_q = ch
                    q_nl = 0
                elsif ch = '>' then
                    exit
                end if
            end if
            if not is_space(ch) then
                prev_non_ws = ch
            end if
            j += 1
        end while

        if j > n then exit end if

        sequence raw_tag = text:trim(html[lt+1..j-1])
        i = j + 1
        text_start = i

        if length(raw_tag) = 0 then continue end if

        integer is_close = 0
        integer p = 1
        if raw_tag[1] = '/' then
            is_close = 1
            p = 2
            while p <= length(raw_tag) and is_space(raw_tag[p]) do p += 1 end while
        end if

        integer name_start = p
        while p <= length(raw_tag) and is_name_char(raw_tag[p]) do
            p += 1
        end while
        sequence tag_name = text:lower(raw_tag[name_start..p-1])
        if length(tag_name) = 0 then continue end if

        if is_close then
            tokens = append(tokens, {TOK_CLOSE, tag_name, {}})
        else
            sequence attrs = {}
            if p <= length(raw_tag) then
                attrs = parse_attributes(raw_tag[p..$])
            end if

            if equal(tag_name, "script") then
                -- Bis </script> als rohen Script-Block einlesen
                sequence lower_rest = text:lower(html[i..n])
                integer sc_end = search:match("</script", lower_rest)
                if sc_end > 0 then
                    sequence inner_js = html[i..i+sc_end-2]
                    integer close_gt = find('>', html, i + sc_end + 7)
                    if close_gt > 0 then
                        i = close_gt + 1
                    else
                        i = n + 1
                    end if
                    text_start = i
                    tokens = append(tokens, {TOK_SCRIPT, inner_js, attrs})
                else
                    tokens = append(tokens, {TOK_SCRIPT, "", attrs})
                end if
            elsif equal(tag_name, "style") then
                sequence lower_rest = text:lower(html[i..n])
                integer st_end = search:match("</style", lower_rest)
                if st_end > 0 then
                    integer close_gt = find('>', html, i + st_end + 6)
                    if close_gt > 0 then
                        i = close_gt + 1
                    else
                        i = n + 1
                    end if
                    text_start = i
                end if
            else
                tokens = append(tokens, {TOK_OPEN, tag_name, attrs})
            end if
        end if
    end while

    return tokens
end function

-- =============================================================================
-- Kategorisierung & Einheiten-/Label-Erkennung
-- =============================================================================

function classify_category(sequence fname, sequence title)
    sequence s = text:lower(fname & " " & title)
    if search:match("kredit", s) or search:match("hypo", s) or search:match("leas", s) or
       search:match("finanz", s) or search:match("umschuld", s) or search:match("dispo", s) or
       search:match("darlehen", s) or search:match("annuit", s) then
        return "Kredite & Finanzierung"
    elsif search:match("zins", s) or search:match("spar", s) or search:match("barwert", s) or
          search:match("rendite", s) or search:match("inflation", s) or search:match("tagesgeld", s) or
          search:match("entnahme", s) or search:match("abzins", s) or search:match("frugal", s) or
          search:match("depot", s) or search:match("kapital", s) then
        return "Zinsen & Geldanlage"
    elsif search:match("steuer", s) or search:match("soli", s) or search:match("abfind", s) or
          search:match("progress", s) or search:match("afa", s) or search:match("pendler", s) or
          search:match("haushaltsnah", s) or search:match("zumutbar", s) or search:match("erbschaft", s) or
          search:match("mehrwert", s) or search:match("spenden", s) then
        return "Steuern & Abgaben"
    elsif search:match("gehalt", s) or search:match("lohn", s) or search:match("arbeit", s) or
          search:match("kurzarbeit", s) or search:match("gleitzone", s) or search:match("teilzeit", s) or
          search:match("firmenwagen", s) or search:match("urlaub", s) or search:match("zeitwert", s) or
          search:match("beamte", s) or search:match("krankengeld", s) or search:match("uebergangsgeld", s) or
          search:match("verletztengeld", s) or search:match("krankenvers", s) or search:match("brutto", s) then
        return "Gehalt & Arbeit"
    elsif search:match("rente", s) or search:match("pension", s) or search:match("riester", s) or
          search:match("ruerup", s) or search:match("bav", s) or search:match("altersvors", s) or
          search:match("niessbrauch", s) then
        return "Rente & Vorsorge"
    elsif search:match("unterhalt", s) or search:match("elterngeld", s) or search:match("kinder", s) or
          search:match("buerger", s) or search:match("grundsicher", s) or search:match("pflege", s) or
          search:match("mutter", s) or search:match("scheidung", s) or search:match("pfaend", s) or
          search:match("zuzahl", s) or search:match("haushalt", s) or search:match("wohngeld", s) or
          search:match("bafoeg", s) then
        return "Familie & Soziales"
    elsif search:match("miete", s) or search:match("immobilie", s) or search:match("waerme", s) or
          search:match("solar", s) or search:match("strom", s) or search:match("auto", s) or
          search:match("benzin", s) or search:match("klima", s) or search:match("notar", s) or
          search:match("grundbuch", s) or search:match("nebenkosten", s) or search:match("vermiet", s) or
          search:match("fahrrad", s) then
        return "Wohnen, Auto & Energie"
    end if
    return "Recht & Sonstiges"
end function

function normalize_unit(sequence raw)
    sequence u = text:trim(collapse_ws(decode_entities(raw)))
    if length(u) = 0 or length(u) > 16 then return "" end if
    sequence low = text:lower(u)
    sequence valid_units = {
        "€", "euro", "%", "prozent",
        "jahr", "jahre", "jahren",
        "monat", "monate", "monaten", "mtl.",
        "tag", "tage", "tagen",
        "std", "std.", "stunden", "stunde",
        "stunden / woche", "stunden/woche", "std./woche", "std/woche",
        "pro woche", "pro monat", "pro jahr",
        "km", "kwh", "kwp", "ct", "cent", "ct/kwh", "cent/kwh",
        "m²", "qm", "liter", "l", "ep", "punkte", "€/monat", "€/jahr", "€/std", "€/m²"
    }
    for i = 1 to length(valid_units) do
        if equal(low, valid_units[i]) then
            if equal(low, "euro") then return "€" end if
            if equal(low, "prozent") then return "%" end if
            if equal(low, "stunden / woche") or equal(low, "stunden/woche") then return "Std./Woche" end if
            return u
        end if
    end for
    -- Häufige Präfix-Treffer wie "€/Monat" oder "€ / Monat"
    if starts_with(u, "€") and length(u) <= 10 then return u end if
    if starts_with(u, "%") and length(u) <= 8 then return u end if
    return ""
end function

function looks_numeric_field(sequence val, sequence unit, sequence nm)
    sequence low_nm = text:lower(nm)
    if length(unit) > 0 then return 1 end if
    if search:match("datum", low_nm) or search:match("name", low_nm) or search:match("text", low_nm) then
        return 0
    end if
    sequence v = text:trim(val)
    if length(v) = 0 then return 1 end if
    integer has_digit = 0
    for i = 1 to length(v) do
        integer c = v[i]
        if c >= '0' and c <= '9' then
            has_digit = 1
        elsif c != ',' and c != '.' and c != '-' and c != '+' and c != ' ' and c != '%' then
            return 0
        end if
    end for
    return has_digit
end function

function is_word_char(integer c)
    return (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z') or (c >= '0' and c <= '9') or c = '_'
end function

function has_word(sequence needle, sequence hay)
    integer nlen = length(needle)
    integer hlen = length(hay)
    if nlen = 0 or nlen > hlen then return 0 end if
    integer pos = 1
    while pos <= hlen - nlen + 1 do
        integer found = search:match(needle, hay, pos)
        if found = 0 then return 0 end if
        integer left_ok = 1
        if found > 1 then
            left_ok = not is_word_char(hay[found - 1])
        end if
        integer right_ok = 1
        if found + nlen <= hlen then
            right_ok = not is_word_char(hay[found + nlen])
        end if
        if left_ok and right_ok then
            return 1
        end if
        pos = found + 1
    end while
    return 0
end function

-- Bestimmt die exakte Anzahl Nachkommastellen (nk) für vsnuminput.js:
-- Wenn keine Nachkommastellen erforderlich sind (z.B. Monate, Jahre, Tage, km,
-- kWh, Anzahl, Alter, Laufzeit, ganze Freibeträge), wird nk = 0 gesetzt.
function detect_nk(sequence raw_val, sequence unit, sequence nm, sequence lbl)
    sequence v = text:trim(search:match_replace("%", search:match_replace("€", raw_val, ""), ""))
    sequence low_u = text:lower(text:trim(unit))
    sequence low_k = text:lower(nm & " " & lbl)

    -- 1. Explizite Nachkommastellen im Standardwert erkennen (z.B. "3,00" -> 2, "26.375" -> 3, "38,0" -> 1)
    integer cpos = find(',', v)
    if cpos > 0 then
        integer dec_digits = 0
        for i = cpos + 1 to length(v) do
            if v[i] >= '0' and v[i] <= '9' then
                dec_digits += 1
            end if
        end for
        if dec_digits > 0 and dec_digits <= 4 then
            return dec_digits
        end if
    end if

    -- Englischer Dezimalpunkt im Rohwert (z.B. "26.375" oder "4.5" – nicht "10.000")
    integer dpos = find('.', v)
    if dpos > 0 then
        integer dec_digits = 0
        integer dots = 0
        for i = 1 to length(v) do
            if v[i] = '.' then dots += 1 end if
        end for
        if dots = 1 then
            for i = dpos + 1 to length(v) do
                if v[i] >= '0' and v[i] <= '9' then
                    dec_digits += 1
                end if
            end for
            -- z.B. "26.375" (2 Stellen vor Punkt) oder "4.5" (1-2 Stellen nach Punkt)
            if dec_digits > 0 and dec_digits <= 4 then
                if dec_digits != 3 or (dpos <= 3 and not equal(v[dpos+1..$], "000")) then
                    return dec_digits
                end if
            end if
        end if
    end if

    -- 2. Eindeutig ganzzahlige Einheiten -> nk = 0
    if equal(low_u, "jahr") or equal(low_u, "jahre") or equal(low_u, "jahren") or
       equal(low_u, "monat") or equal(low_u, "monate") or equal(low_u, "monaten") or
       equal(low_u, "tag") or equal(low_u, "tage") or equal(low_u, "tagen") or
       equal(low_u, "km") or equal(low_u, "kwh") or equal(low_u, "m²") or equal(low_u, "qm") or
       equal(low_u, "std") or equal(low_u, "std.") or equal(low_u, "stunden") or
       equal(low_u, "std./woche") or equal(low_u, "liter") or equal(low_u, "minuten") then
        return 0
    end if

    -- 3. Prozent- & Euro-Beträge -> Standard 2 Nachkommastellen
    --    (Ausnahme: explizite ganze Steuer-/Sparer-Freibeträge ohne Nachkommastellen)
    if equal(low_u, "%") or equal(low_u, "€") or starts_with(low_u, "€") or starts_with(low_u, "%") or
       equal(low_u, "ct") or equal(low_u, "cent") or starts_with(low_u, "ct/") or starts_with(low_u, "cent/") then
        if (search:match("pauschbetrag", low_k) or search:match("freibetrag", low_k)) and
           not search:match("betriebsrente", low_k) and not search:match("rente", low_k) then
            return 0
        end if
        return 2
    end if

    -- 4. Eindeutig ganzzahlige Feldnamen / Labels (wortbasiert, damit z.B. "Jahresbrutto",
    --    "Anzahlung", "Kindergeld", "Altersrente" NICHT fälschlich auf nk=0 fallen!)
    if search:match("laufzeit", low_k) or search:match("zeitraum", low_k) or
       search:match("berufsjahre", low_k) or search:match("spardauer", low_k) or
       search:match("entnahmedauer", low_k) or search:match("geburtsjahr", low_k) or
       search:match("entfernung", low_k) or search:match("kilometer", low_k) or
       search:match("verbrauch", low_k) or search:match("personen", low_k) or
       search:match("wochenstunden", low_k) or search:match("pause", low_k) or
       search:match("pauschbetrag", low_k) or search:match("freibetrag", low_k) or
       has_word("monate", low_k) or has_word("jahre", low_k) or has_word("tage", low_k) or
       has_word("stunden", low_k) or has_word("anzahl", low_k) or has_word("alter", low_k) or
       has_word("kinder", low_k) or has_word("dauer", low_k) or has_word("perioden", low_k) or
       has_word("kzeit", low_k) or has_word("wast1", low_k) or has_word("wast2", low_k) then
        return 0
    end if

    -- 5. Sonstige Dezimal- & Geldbetrags-Schlüsselwörter -> nk = 2
    if search:match("zins", low_k) or search:match("satz", low_k) or search:match("faktor", low_k) or
       search:match("rendite", low_k) or search:match("betrag", low_k) or search:match("preis", low_k) or
       search:match("lohn", low_k) or search:match("gehalt", low_k) or search:match("rate", low_k) or
       search:match("miete", low_k) or search:match("kosten", low_k) or search:match("steuer", low_k) or
       search:match("punkte", low_k) or search:match("jaz", low_k) or
       search:match("brutto", low_k) or search:match("netto", low_k) or search:match("einkommen", low_k) or
       search:match("kapital", low_k) or search:match("vermögen", low_k) or search:match("vermoegen", low_k) or
       search:match("zahlung", low_k) or search:match("verzicht", low_k) or search:match("anspruch", low_k) or
       search:match("kindergeld", low_k) or search:match("kigeld", low_k) or search:match("rente", low_k) or
       search:match("beitrag", low_k) or search:match("darlehen", low_k) or search:match("kredit", low_k) or
       search:match("summe", low_k) or has_word("kn", low_k) or has_word("k0", low_k) then
        return 2
    end if

    -- Standard für übrige ganzzahlige Felder: nk = 0
    return 0
end function

-- Konvertiert Rohwerte (z.B. "26.375", "2,9 % ") in saubere deutsche Eingabe für vsnuminput
function normalize_de_default(sequence raw_val, integer nk)
    sequence v = text:trim(search:match_replace("%", search:match_replace("€", raw_val, ""), ""))
    if length(v) = 0 then return "" end if
    -- Wenn kein Komma vorhanden, aber ein einzelner Dezimalpunkt (z.B. "26.375" mit nk=3), zu Komma wandeln
    if find(',', v) = 0 and nk > 0 then
        integer dpos = find('.', v)
        if dpos > 0 then
            integer dots = 0
            for i = 1 to length(v) do
                if v[i] = '.' then dots += 1 end if
            end for
            if dots = 1 and (length(v) - dpos) <= nk then
                v[dpos] = ','
            end if
        end if
    end if
    return v
end function

function clean_event_handler(sequence js_code)
    sequence r = text:trim(js_code)
    if length(r) = 0 then return "" end if
    -- Entferne überflüssige clear_ausgabe() Aufrufe, da wir live rechnen
    r = search:match_replace("clear_ausgabe();", r, "")
    r = search:match_replace("clear_ausgabe()", r, "")
    r = search:match_replace("clear_ergebnis();", r, "")
    r = search:match_replace("clear_ergebnis()", r, "")
    r = text:trim(r)
    if equal(r, ";") then return "" end if
    return r
end function

function clean_label(sequence raw)
    sequence lbl = collapse_ws(decode_entities(raw))
    -- Führende/abschließende Doppelpunkte und Leerzeichen entfernen
    while length(lbl) > 0 and (lbl[$] = ':' or lbl[$] = ' ' or lbl[$] = '*') do
        lbl = lbl[1..$-1]
    end while
    while length(lbl) > 0 and (lbl[1] = ':' or lbl[1] = ' ') do
        lbl = lbl[2..$]
    end while
    -- Führende Abschnittsüberschriften aus Altmappen entfernen
    sequence prefixes = {
        "Ihre Angaben ", "Ihr Ergebnis ", "Ergebnisse ", "Eingaben ", "Ausgabe "
    }
    for i = 1 to length(prefixes) do
        if starts_with(lbl, prefixes[i]) then
            lbl = text:trim(lbl[length(prefixes[i])+1..$])
        end if
    end for
    sequence low = text:lower(lbl)
    if equal(low, "ihre angaben") or equal(low, "ihr ergebnis") or
       equal(low, "ergebnis") or equal(low, "ergebnisse") or
       equal(low, "eingaben") or equal(low, "ausgabe") or
       equal(low, "berechnen") or length(lbl) < 2 then
        return ""
    end if
    return lbl
end function

function humanize_name(sequence nm)
    sequence r = search:match_replace("_", nm, " ")
    if length(r) > 0 and r[1] >= 'a' and r[1] <= 'z' then
        r[1] = r[1] - 32
    end if
    return r
end function

-- =============================================================================
-- Lookahead für Einheiten (stoppt strikt an Feld-/Zeilengrenzen!)
-- =============================================================================

function find_unit_after(sequence tokens, integer idx)
    integer limit = idx + 8
    if limit > length(tokens) then limit = length(tokens) end if
    for k = idx + 1 to limit do
        integer tt = tokens[k][1]
        sequence val = tokens[k][2]
        if tt = TOK_OPEN then
            if equal(val, "input") or equal(val, "select") or equal(val, "br") or
               equal(val, "div") or equal(val, "p") or equal(val, "tr") or equal(val, "table") then
                exit
            end if
        elsif tt = TOK_CLOSE then
            if equal(val, "tr") or equal(val, "div") or equal(val, "p") or equal(val, "table") then
                exit
            end if
        elsif tt = TOK_TEXT then
            sequence u = normalize_unit(val)
            if length(u) > 0 then
                return {u, k}
            end if
            sequence clean_t = text:trim(collapse_ws(decode_entities(val)))
            if length(clean_t) > 0 then
                -- Wenn nicht-leerer Text folgt, der keine Einheit ist, abbrechen
                exit
            end if
        end if
    end for
    return {"", 0}
end function

-- =============================================================================
-- Zentrale Wissens-Extraktion (<div id="text"> & <div id="kopftext">)
-- =============================================================================

function extract_knowledge(sequence tokens, sequence calc_id, sequence fname, sequence title, sequence cat, sequence meta_desc)
    sequence summary = sanitize_neutral_text(meta_desc)
    sequence sections = {}
    sequence related = {}

    integer in_kopf = 0
    integer kopf_depth = 0
    sequence kopf_buf = ""

    integer in_text = 0
    integer text_depth = 0
    integer in_heading = 0
    sequence heading_buf = ""
    integer in_li = 0
    sequence li_buf = ""
    integer in_a = 0
    sequence a_href = ""
    sequence a_buf = ""

    sequence cur_heading = ""
    sequence cur_paras = {}
    sequence cur_bullets = {}
    sequence cur_p_buf = ""
    integer skip_related_section = 0

    for i = 1 to length(tokens) do
        integer tt = tokens[i][1]
        sequence tval = tokens[i][2]
        sequence tattrs = tokens[i][3]

        if tt = TOK_OPEN and equal(tval, "div") then
            sequence did = text:lower(get_attr(tattrs, "id"))
            if equal(did, "kopftext") then
                in_kopf = 1
                kopf_depth = 1
                continue
            elsif equal(did, "text") and not in_text then
                in_text = 1
                text_depth = 1
                continue
            elsif equal(did, "fuss") or equal(did, "feld_unten") or equal(did, "unten") then
                if in_text then
                    in_text = 0
                end if
                continue
            end if
            if in_kopf then kopf_depth += 1 end if
            if in_text then text_depth += 1 end if
        elsif tt = TOK_CLOSE and equal(tval, "div") then
            if in_kopf then
                kopf_depth -= 1
                if kopf_depth <= 0 then in_kopf = 0 end if
            end if
            if in_text then
                text_depth -= 1
                if text_depth <= 0 then in_text = 0 end if
            end if
            continue
        end if

        if in_kopf and tt = TOK_TEXT then
            kopf_buf &= " " & tval
        end if

        if not in_text then continue end if

        if tt = TOK_OPEN then
            if equal(tval, "h2") or equal(tval, "h3") then
                -- Vorherigen Absatz & Abschnitt abschließen
                sequence clean_p = sanitize_neutral_text(cur_p_buf)
                if length(clean_p) > 20 and not skip_related_section then
                    cur_paras = append(cur_paras, clean_p)
                end if
                cur_p_buf = ""
                if (length(cur_paras) > 0 or length(cur_bullets) > 0) and not skip_related_section then
                    sections = append(sections, {cur_heading, cur_paras, cur_bullets})
                end if
                cur_heading = ""
                cur_paras = {}
                cur_bullets = {}
                in_heading = 1
                heading_buf = ""
            elsif equal(tval, "p") or equal(tval, "br") then
                if not in_li then
                    sequence clean_p = sanitize_neutral_text(cur_p_buf)
                    if length(clean_p) > 20 and not skip_related_section then
                        cur_paras = append(cur_paras, clean_p)
                    end if
                    cur_p_buf = ""
                else
                    li_buf &= " "
                end if
            elsif equal(tval, "li") then
                sequence clean_p = sanitize_neutral_text(cur_p_buf)
                if length(clean_p) > 20 and not skip_related_section then
                    cur_paras = append(cur_paras, clean_p)
                end if
                cur_p_buf = ""
                in_li = 1
                li_buf = ""
            elsif equal(tval, "a") then
                a_href = get_attr(tattrs, "href")
                in_a = 1
                a_buf = ""
            end if
        elsif tt = TOK_CLOSE then
            if (equal(tval, "h2") or equal(tval, "h3")) and in_heading then
                in_heading = 0
                cur_heading = sanitize_neutral_text(heading_buf)
                sequence low_h = text:lower(cur_heading)
                if search:match("weitere rechner", low_h) or search:match("ähnliche rechner", low_h) or
                   search:match("verwandte rechner", low_h) or search:match("hinweis", low_h) and search:match("haftung", low_h) then
                    skip_related_section = 1
                else
                    skip_related_section = 0
                end if
            elsif equal(tval, "p") and not in_li then
                sequence clean_p = sanitize_neutral_text(cur_p_buf)
                if length(clean_p) > 20 and not skip_related_section then
                    cur_paras = append(cur_paras, clean_p)
                end if
                cur_p_buf = ""
            elsif equal(tval, "li") and in_li then
                in_li = 0
                sequence clean_li = sanitize_neutral_text(li_buf)
                if length(clean_li) > 10 and not skip_related_section then
                    cur_bullets = append(cur_bullets, clean_li)
                end if
                li_buf = ""
            elsif equal(tval, "a") and in_a then
                in_a = 0
                sequence clean_a = sanitize_neutral_text(a_buf)
                -- Lokale Rechner-Links als verwandte Rechner merken
                if ends_with(a_href, ".html") and not search:match("://", a_href) and
                   not search:match("/", a_href) and not equal(a_href, fname) and
                   not equal(a_href, "sitemap.html") and not equal(a_href, "impressum.html") and
                   not equal(a_href, "datenschutz.html") and not equal(a_href, "index.html") and
                   length(clean_a) > 2 then
                    integer dup = 0
                    for r = 1 to length(related) do
                        if equal(related[r][1], a_href) then dup = 1 exit end if
                    end for
                    if not dup and length(related) < 6 then
                        related = append(related, {a_href, clean_a})
                    end if
                end if
            end if
        elsif tt = TOK_TEXT then
            if in_heading then
                heading_buf &= tval
            elsif in_li then
                li_buf &= tval
            else
                cur_p_buf &= tval
            end if
            if in_a then
                a_buf &= tval
            end if
        end if
    end for

    -- Letzten Abschnitt sichern
    sequence tail_p = sanitize_neutral_text(cur_p_buf)
    if length(tail_p) > 20 and not skip_related_section then
        cur_paras = append(cur_paras, tail_p)
    end if
    if (length(cur_paras) > 0 or length(cur_bullets) > 0) and not skip_related_section then
        sections = append(sections, {cur_heading, cur_paras, cur_bullets})
    end if

    if length(summary) < 10 then
        summary = sanitize_neutral_text(kopf_buf)
    end if
    if length(summary) < 10 and length(sections) > 0 and length(sections[1][2]) > 0 then
        summary = sections[1][2][1]
    end if

    return {calc_id, fname, title, cat, summary, sections, related}
end function

-- =============================================================================
-- JS-Bereinigung (entfernt auslesen()-Duplikat, sichert Proxy-Zugriffe)
-- =============================================================================

re:regex RE_AUSLESEN = re:new(`function\s+auslesen\s*\([^)]*\)\s*\{[^}]*\}`, re:CASELESS)
re:regex RE_DOC_BRACKET = re:new(`document\.([a-zA-Z0-9_]+)\[([^\]]+)\]`)
re:regex RE_PF_FORMVAL = re:new(`parseFloat\s*\(\s*(document\.[a-zA-Z0-9_]+\.[a-zA-Z0-9_]+\.value)\s*\)`)
re:regex RE_H_URL = re:new(`https?://(?:www\.)?n-heydorn\.de/[^\s"']+`, re:CASELESS)
re:regex RE_H_NAME = re:new(`(?:Dipl\.-Ing\.\s+)?Norbert\s+Heydorn`, re:CASELESS)

function sanitize_js_block(sequence js)
    sequence s = js
    s = re:find_replace(RE_AUSLESEN, s, "")
    s = search:match_replace("<!--", s, "//")
    s = search:match_replace("-->", s, "//")
    s = re:find_replace(RE_DOC_BRACKET, s, `safeFormElem(document.\1, \2)`)
    s = re:find_replace(RE_PF_FORMVAL, s, `auslesen(\1)`)
    s = re:find_replace(RE_H_URL, s, "#")
    s = re:find_replace(RE_H_NAME, s, "Euphorix")
    return s
end function

-- =============================================================================
-- Schlankes, eigenständiges HTML-Template (ohne Fließtexte in der Maske)
-- =============================================================================

function render_calculator_page(sequence title, sequence cat, sequence form_name,
                                sequence calc_id, sequence primary_calc_fn,
                                sequence inputs_html, sequence outputs_html, sequence raw_js)
    sequence p = ""
    p &= "<!DOCTYPE html>\n"
    p &= "<html lang=\"de\">\n"
    p &= "<head>\n"
    p &= "  <meta charset=\"UTF-8\">\n"
    p &= "  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\n"
    p &= sprintf("  <title>%s – Euphorix Finanzsuite</title>\n", {escape_html(title)})
    p &= "  <link rel=\"stylesheet\" href=\"calc-ui.css\">\n"
    p &= "</head>\n"
    p &= "<body>\n"
    p &= "  <div class=\"fx-shell\">\n"
    p &= "    <header class=\"fx-topbar\">\n"
    p &= "      <div class=\"fx-topbar-left\">\n"
    p &= sprintf("        <span class=\"fx-cat-tag\">%s</span>\n", {escape_html(cat)})
    p &= sprintf("        <h1 class=\"fx-title\">%s</h1>\n", {escape_html(title)})
    p &= "      </div>\n"
    p &= "      <div class=\"fx-topbar-actions\">\n"
    p &= "        <button type=\"button\" class=\"fx-icon-btn\" onclick=\"EuphorixCalc.reset()\" title=\"Zurücksetzen\" aria-label=\"Zurücksetzen\">↺ <span class=\"fx-btn-text\">Reset</span></button>\n"
    p &= "        <button type=\"button\" class=\"fx-icon-btn fx-help-btn\" onclick=\"EuphorixCalc.openHelp()\" title=\"Erläuterungen öffnen\" aria-label=\"Erläuterungen öffnen\">? <span class=\"fx-btn-text\">Hilfe</span></button>\n"
    p &= "      </div>\n"
    p &= "    </header>\n\n"
    p &= sprintf("    <form name=\"%s\" id=\"%s\" action=\"\" onsubmit=\"EuphorixCalc.trigger(); return false;\">\n", {escape_html(form_name), escape_html(form_name)})
    p &= "      <div class=\"fx-grid\">\n"
    p &= "        <section class=\"fx-card\">\n"
    p &= "          <div class=\"fx-section-head\"><span>Eingaben</span></div>\n"
    p &= inputs_html
    p &= "          <button type=\"button\" class=\"fx-btn-primary\" onclick=\"EuphorixCalc.trigger()\">Berechnen</button>\n"
    p &= "        </section>\n\n"
    p &= "        <section class=\"fx-card fx-card-results\" id=\"fx_results_card\">\n"
    p &= "          <div class=\"fx-section-head\"><span>Ergebnis</span><span>Live</span></div>\n"
    p &= "          <div class=\"fx-kpi\">\n"
    p &= "            <div class=\"fx-kpi-label\" id=\"kpi_primary_lbl\">Hauptergebnis</div>\n"
    p &= "            <div class=\"fx-kpi-value\" id=\"kpi_primary_val\">—</div>\n"
    p &= "            <div class=\"fx-kpi-sub\">Automatische Aktualisierung bei Eingabe</div>\n"
    p &= "          </div>\n"
    p &= "          <div class=\"fx-result-list\">\n"
    p &= outputs_html
    p &= "          </div>\n"
    p &= "        </section>\n"
    p &= "      </div>\n"
    p &= "    </form>\n"
    p &= "  </div>\n\n"
    p &= "  <!-- Mobile Sticky-Ergebnisleiste -->\n"
    p &= "  <div class=\"fx-mobile-bar\">\n"
    p &= "    <div class=\"fx-mobile-bar-info\">\n"
    p &= "      <span class=\"fx-mobile-bar-lbl\" id=\"mob_kpi_lbl\">Ergebnis</span>\n"
    p &= "      <span class=\"fx-mobile-bar-val\" id=\"mob_kpi_val\">—</span>\n"
    p &= "    </div>\n"
    p &= "    <button type=\"button\" class=\"fx-mobile-bar-btn\" onclick=\"EuphorixCalc.scrollToResults()\">Ergebnisse ↓</button>\n"
    p &= "  </div>\n\n"
    p &= "  <!-- Zentraler Hilfe-Drawer (Inhalt aus wissen.json) -->\n"
    p &= "  <div class=\"fx-drawer-backdrop\" id=\"fx_drawer_backdrop\" onclick=\"EuphorixCalc.closeHelp()\"></div>\n"
    p &= "  <aside class=\"fx-drawer\" id=\"fx_drawer\" aria-label=\"Erläuterungen\">\n"
    p &= "    <div class=\"fx-drawer-head\">\n"
    p &= "      <h2 id=\"fx_drawer_title\">Erläuterungen</h2>\n"
    p &= "      <button type=\"button\" class=\"fx-icon-btn\" onclick=\"EuphorixCalc.closeHelp()\" aria-label=\"Schließen\">✕</button>\n"
    p &= "    </div>\n"
    p &= "    <div class=\"fx-drawer-body\" id=\"fx_drawer_body\"></div>\n"
    p &= "  </aside>\n\n"
    p &= "  <script src=\"calc-runtime.js\"></script>\n"
    p &= "  <script type=\"module\" src=\"calc-vsnum-bridge.js\"></script>\n"
    p &= "  <script>\n"
    p &= raw_js & "\n"
    p &= "    document.addEventListener('DOMContentLoaded', function() {\n"
    p &= sprintf("      EuphorixCalc.init({ formName: %s, calcId: %s, primaryFn: %s });\n",
                 {json_escape(form_name), json_escape(calc_id), json_escape(primary_calc_fn)})
    p &= "    });\n"
    p &= "  </script>\n"
    p &= "</body>\n"
    p &= "</html>\n"
    return p
end function

-- =============================================================================
-- Einzelnen Rechner verarbeiten
-- =============================================================================

function process_calculator(sequence filename)
    sequence src_path = DATA_DIR & "/" & filename
    object raw_obj = io:read_file(src_path)
    if not sequence(raw_obj) then
        return 0
    end if
    sequence html = raw_obj
    sequence tokens = tokenize_html(html)

    sequence calc_id = filename[1..$-5] -- ohne ".html"

    -- 1. Titel, Meta-Description und Skripte aus Tokens sammeln
    sequence title = ""
    sequence meta_desc = ""
    sequence raw_js = ""
    integer in_h1 = 0
    sequence h1_buf = ""

    integer form_start = 0
    integer form_end = 0
    sequence form_name = ""

    for i = 1 to length(tokens) do
        integer tt = tokens[i][1]
        sequence tval = tokens[i][2]
        sequence tattrs = tokens[i][3]

        if tt = TOK_OPEN then
            if equal(tval, "meta") and equal(text:lower(get_attr(tattrs, "name")), "description") then
                meta_desc = get_attr(tattrs, "content")
            elsif equal(tval, "h1") and length(title) = 0 then
                in_h1 = 1
                h1_buf = ""
            elsif equal(tval, "form") and form_start = 0 then
                sequence fnm = get_attr(tattrs, "name")
                if length(fnm) > 0 then
                    form_name = fnm
                    form_start = i
                end if
            end if
        elsif tt = TOK_CLOSE then
            if equal(tval, "h1") and in_h1 then
                in_h1 = 0
                title = sanitize_neutral_text(h1_buf)
            elsif equal(tval, "form") and form_start > 0 and form_end = 0 then
                form_end = i
            end if
        elsif tt = TOK_TEXT and in_h1 then
            h1_buf &= tval
        elsif tt = TOK_SCRIPT then
            if not has_attr(tattrs, "src") and search:match("function", tval) then
                raw_js &= "\n" & sanitize_js_block(tval)
            end if
        end if
    end for

    if length(title) = 0 then
        title = humanize_name(calc_id)
    end if
    sequence cat = classify_category(filename, title)

    -- 2. Zentrale Wissensdaten extrahieren (für ALLE Dateien, inkl. reine Infoseiten)
    sequence knowledge = extract_knowledge(tokens, calc_id, filename, title, cat, meta_desc)

    -- Wenn kein Formular vorhanden ist (z. B. beitragsbemessungsgrenzen.html), nur Wissen speichern
    if form_start = 0 then
        return {0, knowledge}
    end if
    if form_end = 0 then
        form_end = length(tokens) + 1
    end if

    -- 3. Formular-Tokens sauber in Eingaben & Ausgaben übersetzen
    sequence inputs_html = ""
    sequence outputs_html = ""
    sequence current_section = "input"
    sequence primary_calc_fn = ""

    sequence pending_label = ""
    sequence open_containers = {} -- Stack von {tag_name, section, emitted_flag}
    sequence used_input_ids = {}  -- Verhindert doppelte HTML-IDs bei mehrfachen Feldern gleichen Namens
    integer consumed_unit_idx = 0
    integer has_afa_table = 0
    integer has_tilg_table = 0

    integer idx = form_start + 1
    while idx < form_end do
        integer tt = tokens[idx][1]
        sequence tval = tokens[idx][2]
        sequence tattrs = tokens[idx][3]

        -- Schon verbrauchten Einheits-Token überspringen
        if idx = consumed_unit_idx then
            idx += 1
            continue
        end if

        if tt = TOK_SCRIPT then
            idx += 1
            continue
        end if

        -- Dynamische Tabellen erkennen
        if tt = TOK_OPEN and equal(tval, "tbody") then
            sequence tbid = text:lower(get_attr(tattrs, "id"))
            if equal(tbid, "afatabelle") then has_afa_table = 1 end if
            if equal(tbid, "tilgungsplan") then has_tilg_table = 1 end if
            idx += 1
            continue
        end if

        -- Container-Divs (inkl. rechner_eingabefeld / rechner_ausgabefeld und Konditional-Container)
        if tt = TOK_OPEN and (equal(tval, "div") or equal(tval, "tr") or equal(tval, "table")) then
            sequence cls = text:lower(get_attr(tattrs, "class"))
            sequence did = get_attr(tattrs, "id")
            sequence low_id = text:lower(did)
            sequence sty = text:lower(get_attr(tattrs, "style"))

            if equal(tval, "div") and search:match("rechner_eingabefeld", cls) then
                current_section = "input"
                pending_label = ""
                open_containers = append(open_containers, {"div", current_section, 0})
                idx += 1
                continue
            elsif equal(tval, "div") and search:match("rechner_ausgabefeld", cls) then
                current_section = "output"
                pending_label = ""
                open_containers = append(open_containers, {"div", current_section, 0})
                idx += 1
                continue
            end if

            -- Layout-Wrapper ignorieren, aber funktionale IDs (z. B. detail, steuertext1, eingabe_pkv, akb_e, fw) behalten!
            integer is_layout_div = (
                length(did) = 0 or
                equal(low_id, "container") or equal(low_id, "feld_oben") or
                equal(low_id, "feld_zentral") or equal(low_id, "feld_mitte") or
                equal(low_id, "feld_unten") or equal(low_id, "kopftext") or
                equal(low_id, "rechner_container") or equal(low_id, "rechner") or
                equal(low_id, "text") or equal(low_id, "unten") or equal(low_id, "fuss")
            )

            if not is_layout_div then
                -- Nur display:none übernehmen, KEINE Heydorn-Inline-Paddings/Borders!
                sequence clean_style = ""
                if search:match("display:none", search:match_replace(" ", sty, "")) then
                    clean_style = ` style="display:none"`
                end if
                sequence div_html = sprintf(`<div id="%s" class="fx-cond-group"%s>` & "\n", {escape_html(did), clean_style})
                if equal(current_section, "output") then
                    outputs_html &= div_html
                else
                    inputs_html &= div_html
                end if
                open_containers = append(open_containers, {tval, current_section, 1})
                pending_label = ""
            elsif equal(tval, "div") or equal(tval, "tr") or equal(tval, "table") then
                open_containers = append(open_containers, {tval, current_section, 0})
            end if
            idx += 1
            continue

        elsif tt = TOK_CLOSE and (equal(tval, "div") or equal(tval, "tr") or equal(tval, "table")) then
            if length(open_containers) > 0 then
                -- Passenden offenen Container schließen
                for s = length(open_containers) to 1 by -1 do
                    if equal(open_containers[s][1], tval) then
                        if open_containers[s][3] = 1 then
                            if equal(open_containers[s][2], "output") then
                                outputs_html &= "</div>\n"
                            else
                                inputs_html &= "</div>\n"
                            end if
                        end if
                        open_containers = open_containers[1..s-1] & open_containers[s+1..$]
                        exit
                    end if
                end for
            end if
            idx += 1
            continue
        end if

        -- <select> komplett als Einheit parsen (Option-Texte leaken NIEMALS nach außen!)
        if tt = TOK_OPEN and equal(tval, "select") then
            sequence nm = get_attr(tattrs, "name", "select_field")
            sequence sid = get_attr(tattrs, "id", nm)
            -- Bei <select> funktionale Handler (auch clear_ergebnis, pkv_einstellen etc.) erhalten!
            sequence onch = text:trim(get_attr(tattrs, "onchange"))
            sequence oncl = text:trim(get_attr(tattrs, "onclick"))
            sequence lbl = clean_label(pending_label)
            pending_label = ""

            sequence opts_html = ""
            integer k = idx + 1
            while k < form_end do
                integer ktt = tokens[k][1]
                sequence kval = tokens[k][2]
                sequence kattrs = tokens[k][3]
                if ktt = TOK_CLOSE and equal(kval, "select") then
                    exit
                elsif ktt = TOK_OPEN and equal(kval, "optgroup") then
                    sequence og_lbl = decode_entities(get_attr(kattrs, "label"))
                    opts_html &= sprintf(`<optgroup label="%s">`, {escape_html(og_lbl)})
                elsif ktt = TOK_CLOSE and equal(kval, "optgroup") then
                    opts_html &= "</optgroup>"
                elsif ktt = TOK_OPEN and equal(kval, "option") then
                    sequence oval = get_attr(kattrs, "value")
                    integer has_oval = has_attr(kattrs, "value")
                    integer is_sel = has_attr(kattrs, "selected")
                    sequence otext = ""
                    integer m = k + 1
                    while m < form_end do
                        if tokens[m][1] = TOK_TEXT then
                            otext &= tokens[m][2]
                        elsif tokens[m][1] = TOK_CLOSE and equal(tokens[m][2], "option") then
                            exit
                        elsif tokens[m][1] = TOK_OPEN and (equal(tokens[m][2], "option") or equal(tokens[m][2], "optgroup")) then
                            m -= 1
                            exit
                        elsif tokens[m][1] = TOK_CLOSE and equal(tokens[m][2], "select") then
                            m -= 1
                            exit
                        end if
                        m += 1
                    end while
                    k = m
                    otext = text:trim(collapse_ws(decode_entities(otext)))
                    if not has_oval then oval = otext end if
                    sequence sel_attr = ""
                    if is_sel then sel_attr = " selected" end if
                    opts_html &= sprintf(`<option value="%s"%s>%s</option>`, {escape_html(oval), sel_attr, escape_html(otext)})
                end if
                k += 1
            end while
            idx = k + 1

            if length(lbl) = 0 then
                if equal(text:lower(nm), "jm") or (search:match("Jahre", opts_html) and search:match("Monate", opts_html)) then
                    lbl = "Zeitraum-Einheit"
                else
                    lbl = humanize_name(nm)
                end if
            end if

            sequence ev_attrs = ""
            if length(onch) > 0 then ev_attrs &= sprintf(` onchange="%s"`, {escape_html(onch)}) end if
            if length(oncl) > 0 then ev_attrs &= sprintf(` onclick="%s"`, {escape_html(oncl)}) end if

            sequence sel_chunk = sprintf(
                `            <div class="fx-field">` & "\n" &
                `              <label class="fx-label" for="%s">%s</label>` & "\n" &
                `              <div class="fx-control">` & "\n" &
                `                <select name="%s" id="%s"%s>%s</select>` & "\n" &
                `              </div>` & "\n" &
                `            </div>` & "\n",
                {escape_html(sid), escape_html(lbl), escape_html(nm), escape_html(sid), ev_attrs, opts_html}
            )
            inputs_html &= sel_chunk
            continue
        end if

        -- <input> sauber nach Typ klassifizieren
        if tt = TOK_OPEN and equal(tval, "input") then
            sequence itype = text:lower(get_attr(tattrs, "type", "text"))
            sequence nm = get_attr(tattrs, "name")
            sequence iid = get_attr(tattrs, "id", nm)
            sequence ival = decode_entities(get_attr(tattrs, "value"))
            sequence icls = text:lower(get_attr(tattrs, "class"))
            sequence raw_oc = get_attr(tattrs, "onclick")
            sequence oncl = clean_event_handler(raw_oc)
            sequence onch = clean_event_handler(get_attr(tattrs, "onchange"))

            if equal(itype, "hidden") then
                inputs_html &= sprintf(`<input type="hidden" name="%s" id="%s" value="%s">` & "\n",
                                       {escape_html(nm), escape_html(iid), escape_html(ival)})
                idx += 1
                continue
            end if

            if equal(itype, "button") or equal(itype, "submit") or equal(itype, "reset") or equal(icls, "button") then
                sequence low_nm = text:lower(nm)
                sequence low_oc = text:lower(raw_oc)

                -- Primäre Berechnungsfunktion merken
                if length(primary_calc_fn) = 0 and (search:match("berech", low_oc) or search:match("rech", low_oc)) then
                    -- Funktionsnamen vor '(' extrahieren
                    integer lp = find('(', raw_oc)
                    if lp > 1 then
                        primary_calc_fn = text:trim(raw_oc[1..lp-1])
                    end if
                end if

                if search:match("detail", low_nm) or search:match("detail", low_oc) then
                    sequence btxt = ival
                    if length(btxt) = 0 then btxt = "Details einblenden" end if
                    outputs_html &= sprintf(
                        `            <button type="button" class="fx-btn-detail" id="%s" name="%s" onclick="%s">%s</button>` & "\n",
                        {escape_html(iid), escape_html(nm), escape_html(oncl), escape_html(btxt)}
                    )
                elsif search:match("modus(", low_oc) or equal(low_nm, "einfach") or equal(low_nm, "erweitert") or
                      search:match("zaehler(", low_oc) or search:match("anzeigen(", low_oc) then
                    sequence btxt = ival
                    if length(btxt) = 0 then btxt = humanize_name(nm) end if
                    inputs_html &= sprintf(
                        `            <button type="button" class="fx-btn-secondary" id="%s" name="%s" onclick="%s">%s</button>` & "\n",
                        {escape_html(iid), escape_html(nm), escape_html(oncl), escape_html(btxt)}
                    )
                end if
                pending_label = ""
                idx += 1
                continue
            end if

            -- Label + Einheit ermitteln
            sequence lbl = clean_label(pending_label)
            pending_label = ""

            -- Bei Checkbox/Radio steht das Label oft direkt NACH dem <input>
            if (equal(itype, "checkbox") or equal(itype, "radio")) and length(lbl) = 0 then
                sequence after_buf = ""
                integer k = idx + 1
                while k < form_end and k <= idx + 5 do
                    if tokens[k][1] = TOK_TEXT then
                        after_buf &= " " & tokens[k][2]
                        consumed_unit_idx = k
                    elsif tokens[k][1] = TOK_OPEN and (equal(tokens[k][2], "input") or equal(tokens[k][2], "select") or equal(tokens[k][2], "br") or equal(tokens[k][2], "div")) then
                        exit
                    elsif tokens[k][1] = TOK_CLOSE and (equal(tokens[k][2], "tr") or equal(tokens[k][2], "div") or equal(tokens[k][2], "td") or equal(tokens[k][2], "label")) then
                        exit
                    end if
                    k += 1
                end while
                lbl = clean_label(after_buf)
            end if

            if length(lbl) = 0 then lbl = humanize_name(nm) end if

            sequence unit = ""
            if not equal(itype, "checkbox") and not equal(itype, "radio") then
                sequence u_res = find_unit_after(tokens, idx)
                unit = u_res[1]
                if u_res[2] > 0 then
                    consumed_unit_idx = u_res[2]
                end if
            end if

            -- Prüfen ob Eingabe oder Ausgabe (readonly)
            integer is_def_input  = (search:match("td1", icls) or search:match("eingabe", icls) or search:match("clear_", text:lower(raw_oc)))
            integer is_def_output = (has_attr(tattrs, "readonly") or search:match("ausgabe", icls))

            integer is_readonly = 0
            if is_def_input and not is_def_output then
                is_readonly = 0
            elsif is_def_output then
                is_readonly = 1
            elsif equal(current_section, "output") then
                is_readonly = 1
            end if

            sequence ev_attrs = ""
            if equal(itype, "checkbox") or equal(itype, "radio") then
                sequence raw_ch = text:trim(get_attr(tattrs, "onchange"))
                if length(text:trim(raw_oc)) > 0 then ev_attrs &= sprintf(` onclick="%s"`, {escape_html(text:trim(raw_oc))}) end if
                if length(raw_ch) > 0 then ev_attrs &= sprintf(` onchange="%s"`, {escape_html(raw_ch)}) end if
            else
                if length(oncl) > 0 then ev_attrs &= sprintf(` onclick="%s"`, {escape_html(oncl)}) end if
                if length(onch) > 0 then ev_attrs &= sprintf(` onchange="%s"`, {escape_html(onch)}) end if
            end if

            -- Eindeutige HTML-ID sicherstellen (name bleibt unverändert für form[name][i]-Zugriffe)
            if length(iid) > 0 then
                sequence base_id = iid
                integer dup_idx = 1
                while find(iid, used_input_ids) > 0 do
                    dup_idx += 1
                    iid = sprintf("%s_%d", {base_id, dup_idx})
                end while
                used_input_ids = append(used_input_ids, iid)
            end if

            if is_readonly then
                sequence unit_span = ""
                if length(unit) > 0 then
                    unit_span = sprintf(`<span class="fx-result-unit">%s</span>`, {escape_html(unit)})
                end if
                outputs_html &= sprintf(
                    `            <div class="fx-result-row">` & "\n" &
                    `              <label class="fx-result-label" for="%s">%s</label>` & "\n" &
                    `              <div class="fx-result-value">` & "\n" &
                    `                <input type="text" class="fx-result-input" name="%s" id="%s" value="%s" readonly>` & "\n" &
                    `                %s` & "\n" &
                    `              </div>` & "\n" &
                    `            </div>` & "\n",
                    {escape_html(iid), escape_html(lbl), escape_html(nm), escape_html(iid), escape_html(ival), unit_span}
                )
            elsif equal(itype, "checkbox") or equal(itype, "radio") then
                sequence chk = ""
                if has_attr(tattrs, "checked") then chk = " checked" end if
                inputs_html &= sprintf(
                    `            <div class="fx-choice">` & "\n" &
                    `              <label class="fx-choice-label">` & "\n" &
                    `                <input type="%s" name="%s" id="%s" value="%s"%s%s>` & "\n" &
                    `                <span>%s</span>` & "\n" &
                    `              </label>` & "\n" &
                    `            </div>` & "\n",
                    {itype, escape_html(nm), escape_html(iid), escape_html(ival), chk, ev_attrs, escape_html(lbl)}
                )
            else
                sequence unit_html = ""
                if length(unit) > 0 then
                    unit_html = sprintf(`<span class="fx-unit">%s</span>`, {escape_html(unit)})
                end if
                sequence num_attrs = ""
                sequence init_val = ival
                if looks_numeric_field(ival, unit, nm) then
                    integer nk = detect_nk(ival, unit, nm, lbl)
                    init_val = normalize_de_default(ival, nk)
                    sequence imode = "decimal"
                    if nk = 0 then imode = "numeric" end if
                    num_attrs = sprintf(` class="vs-number" data-vs-num="1" data-nk="%d" data-default-val="%s" inputmode="%s"`,
                                        {nk, escape_html(init_val), imode})
                end if
                inputs_html &= sprintf(
                    `            <div class="fx-field">` & "\n" &
                    `              <label class="fx-label" for="%s">%s</label>` & "\n" &
                    `              <div class="fx-control">` & "\n" &
                    `                <input type="text" name="%s" id="%s" value="%s"%s autocomplete="off"%s>` & "\n" &
                    `                %s` & "\n" &
                    `              </div>` & "\n" &
                    `            </div>` & "\n",
                    {escape_html(iid), escape_html(lbl), escape_html(nm), escape_html(iid), escape_html(init_val), num_attrs, ev_attrs, unit_html}
                )
            end if

            idx += 1
            continue
        end if

        -- Text-Tokens als potenzielles Label fürs nächste Feld sammeln
        if tt = TOK_TEXT then
            sequence tclean = collapse_ws(decode_entities(tval))
            if length(tclean) > 0 then
                -- Ignoriere reine Einheiten oder Überschriften-Rauschen
                if length(normalize_unit(tclean)) = 0 then
                    if length(pending_label) > 0 then
                        pending_label &= " " & tclean
                    else
                        pending_label = tclean
                    end if
                    -- Überlange Label-Ketten kappen (letzte 90 Zeichen reichen immer)
                    if length(pending_label) > 95 then
                        pending_label = tclean
                    end if
                end if
            end if
        elsif tt = TOK_OPEN and (equal(tval, "h1") or equal(tval, "h2") or equal(tval, "h3")) then
            pending_label = ""
        end if

        idx += 1
    end while

    -- Eventuell noch offene Konditional-Container sauber schließen
    for s = length(open_containers) to 1 by -1 do
        if open_containers[s][3] = 1 then
            if equal(open_containers[s][2], "output") then
                outputs_html &= "</div>\n"
            else
                inputs_html &= "</div>\n"
            end if
        end if
    end for

    -- Dynamische Tabellen (AfA / Tilgungsplan) responsiv einbinden
    if has_afa_table then
        outputs_html &=
            `            <div class="fx-table-wrap">` & "\n" &
            `              <table class="fx-table">` & "\n" &
            `                <tbody id="afatabelle">` & "\n" &
            `                  <tr><td>Jahr</td><td>Abschreibung</td><td>Restwert</td></tr>` & "\n" &
            `                </tbody>` & "\n" &
            `              </table>` & "\n" &
            `            </div>` & "\n"
    end if
    if has_tilg_table then
        outputs_html &=
            `            <div class="fx-table-wrap">` & "\n" &
            `              <table class="fx-table">` & "\n" &
            `                <tbody id="tilgungsplan">` & "\n" &
            `                  <tr><td>Jahr</td><td>Zinsen</td><td>Tilgung</td><td>Restschuld</td></tr>` & "\n" &
            `                </tbody>` & "\n" &
            `              </table>` & "\n" &
            `            </div>` & "\n"
    end if

    if length(outputs_html) = 0 then
        outputs_html =
            `            <div class="fx-result-row">` & "\n" &
            `              <label class="fx-result-label" for="ergebnis">Ergebnis</label>` & "\n" &
            `              <div class="fx-result-value">` & "\n" &
            `                <input type="text" class="fx-result-input" name="ergebnis" id="ergebnis" value="" readonly>` & "\n" &
            `              </div>` & "\n" &
            `            </div>` & "\n"
    end if

    -- 4. Schlankes, eigenständiges, mobile-freundliches HTML erzeugen (OHNE Fließtexte!)
    sequence page_html = render_calculator_page(title, cat, form_name, calc_id, primary_calc_fn, inputs_html, outputs_html, raw_js)

    sequence out_path = OUTPUT_DIR & "/" & filename
    io:write_file(out_path, page_html)
    return {1, knowledge}
end function

-- =============================================================================
-- JSON-Serialisierung für wissen.json & tools/calculators.json
-- =============================================================================

function serialize_wissen(sequence entries)
    sequence out = "{\n  \"version\": \"2.0\",\n  \"calculators\": [\n"
    for i = 1 to length(entries) do
        sequence e = entries[i]
        -- {calc_id, fname, title, cat, summary, sections, related}
        out &= "    {\n"
        out &= "      \"id\": " & json_escape(e[1]) & ",\n"
        out &= "      \"filename\": " & json_escape(e[2]) & ",\n"
        out &= "      \"title\": " & json_escape(e[3]) & ",\n"
        out &= "      \"category\": " & json_escape(e[4]) & ",\n"
        out &= "      \"summary\": " & json_escape(e[5]) & ",\n"

        -- sections
        out &= "      \"sections\": ["
        sequence secs = e[6]
        for s = 1 to length(secs) do
            if s > 1 then out &= "," end if
            out &= "\n        {\n"
            out &= "          \"heading\": " & json_escape(secs[s][1]) & ",\n"
            out &= "          \"paragraphs\": ["
            for p = 1 to length(secs[s][2]) do
                if p > 1 then out &= ", " end if
                out &= json_escape(secs[s][2][p])
            end for
            out &= "],\n"
            out &= "          \"bullets\": ["
            for b = 1 to length(secs[s][3]) do
                if b > 1 then out &= ", " end if
                out &= json_escape(secs[s][3][b])
            end for
            out &= "]\n        }"
        end for
        if length(secs) > 0 then out &= "\n      " end if
        out &= "],\n"

        -- related
        out &= "      \"related\": ["
        sequence rels = e[7]
        for r = 1 to length(rels) do
            if r > 1 then out &= ", " end if
            out &= "{\"file\": " & json_escape(rels[r][1]) & ", \"label\": " & json_escape(rels[r][2]) & "}"
        end for
        out &= "]\n"

        out &= "    }"
        if i < length(entries) then out &= "," end if
        out &= "\n"
    end for
    out &= "  ]\n}\n"
    return out
end function

function serialize_katalog(sequence calc_entries)
    sequence out = "[\n"
    for i = 1 to length(calc_entries) do
        sequence e = calc_entries[i]
        out &= "  {\n"
        out &= "    \"id\": " & json_escape(e[1]) & ",\n"
        out &= "    \"filename\": " & json_escape(e[2]) & ",\n"
        out &= "    \"title\": " & json_escape(e[3]) & ",\n"
        out &= "    \"category\": " & json_escape(e[4]) & ",\n"
        out &= "    \"description\": " & json_escape(e[5]) & "\n"
        out &= "  }"
        if i < length(calc_entries) then out &= "," end if
        out &= "\n"
    end for
    out &= "]\n"
    return out
end function

-- =============================================================================
-- Hauptprogramm
-- =============================================================================

procedure main()
    puts(1, "=====================================================================\n")
    puts(1, "  Euphorix Finanzsuite – Rechner- & Wissens-Generator (Pure Euphorix)\n")
    puts(1, "=====================================================================\n\n")

    object entries = fs:dir(DATA_DIR)
    if not sequence(entries) then
        printf(2, "Fehler: Verzeichnis '%s' nicht gefunden.\n", {DATA_DIR})
        abort(1)
    end if

    sequence html_files = {}
    for i = 1 to length(entries) do
        sequence nm = entries[i][fs:D_NAME]
        if ends_with(nm, ".html") then
            html_files = append(html_files, nm)
        end if
    end for
    html_files = sort:sort(html_files)

    sequence wissen_entries = {}
    sequence katalog_entries = {}
    integer gen_count = 0

    for i = 1 to length(html_files) do
        sequence fn = html_files[i]
        object res = process_calculator(fn)
        if sequence(res) then
            integer built = res[1]
            sequence know = res[2]
            wissen_entries = append(wissen_entries, know)
            if built then
                gen_count += 1
                katalog_entries = append(katalog_entries, know)
            end if
        end if
    end for

    -- Zentrale Wissensdatenbank & Katalog schreiben
    io:write_file(WISSEN_OUT, serialize_wissen(wissen_entries))
    io:write_file(KATALOG_OUT, serialize_katalog(katalog_entries))

    printf(1, "  [OK] %d eigenständige, mobile-freundliche Rechner erzeugt -> %s/\n", {gen_count, OUTPUT_DIR})
    printf(1, "  [OK] %d zentrale Wissenseinträge ausgelagert          -> %s\n", {length(wissen_entries), WISSEN_OUT})
    printf(1, "  [OK] %d Katalog-Einträge aktualisiert                 -> %s\n", {length(katalog_entries), KATALOG_OUT})
    puts(1, "\nFertig! Keine erklärenden Texte mehr in den Masken.\n")
end procedure

main()
