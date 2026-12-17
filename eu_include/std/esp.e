--****
-- == Euphorix Server Pages (std/esp.e) – On-the-Fly JSP/PHP-Style Template Engine
--
-- Ermöglicht das direkte Mischen von HTML und Euphorix-Code wie in JSP oder PHP –
-- komplett ohne Vorab-Build, on-the-fly beim Aufruf gerendert!
--
-- === Unterstützte Template-Syntax
-- * `<%-- Kommentar --%>`              – Kommentar (wird nicht ausgegeben)
-- * `<%= ausdruck %>` / `<?= ... ?>`   – HTML-escapte Ausgabe (XSS-sicher)
-- * `<%- ausdruck %>` / `<?- ... ?>`   – Rohe HTML-Ausgabe (z. B. für `vsui:numinput(...)`)
-- * `<% code %>` / `<?eu code ?>`      – Euphorix-Code direkt im HTML (`if/elsif/else/end if`,
--                                        `for i = 1 to n do`, `foreach x in liste do`,
--                                        `while ... do`, Variablen, Ausdrücke, Funktionsaufrufe)
-- * `<%@ include "partial.esp" %>`     – Bindet Teil-Templates on-the-fly ein
-- * `<%@ layout "layouts/base.esp" %>` – Wickelt die Seite in ein Master-Layout (`<%- body %>`)
-- * `<%@ page include="finanz/kredit.e, std/vsui.e as vsui" %>` & `<%! ... %>`
--                                      – Vollständiger Euphorix-JSP-Modus (beliebiger
--                                        Euphorix-Code, Includes, eigene Funktionen; automatisch
--                                        on-the-fly transpiliert & bei Dateiänderung neu geladen)
--
-- === Schnellstart
-- <eucode>
-- include std/esp.e as esp
-- sequence html = esp:render_file("views/kredit.esp", {
--     {"title", "Kreditrechner"},
--     {"summe", 50000.0},
--     {"rate",  932.15}
-- })
-- </eucode>

namespace esp

include std/io.e as io
include std/text.e as text
include std/search.e as search
include std/filesys.e as fs
include std/math.e as math
include std/get.e as get
include std/datetime.e as dt
include std/http.e as http
include std/pipeio.e as pipeio
include std/hash.e as hash
include std/auth.e as auth

-- =============================================================================
-- 1. Konstanten & Globaler Zustand
-- =============================================================================

constant
    T_TEXT      = 1,
    T_EXPR_ESC  = 2,
    T_EXPR_RAW  = 3,
    T_CODE      = 4,
    T_DECL      = 5,
    T_DIRECTIVE = 6

constant
    N_TEXT      = 1,
    N_ESC       = 2,
    N_RAW       = 3,
    N_STMT      = 4,
    N_IF        = 5,
    N_FOR_RANGE = 6,
    N_FOR_EACH  = 7,
    N_WHILE     = 8

constant
    ET_EOF    = 0,
    ET_NUM    = 1,
    ET_STR    = 2,
    ET_IDENT  = 3,
    ET_OP     = 4,
    ET_PUNC   = 5

constant MAX_INCLUDE_DEPTH = 16
constant MAX_LOOP_ITERS    = 100000

-- Registrierte benutzerdefinierte Euphorix-Funktionen: { {name, rid}, ... }
sequence custom_funcs = {}

-- Konfigurierbare Laufzeitoptionen
sequence esp_cache_dir   = ".esp_cache"
sequence esp_euphorix_bin = "./euphorix"
integer  esp_dev_errors  = 1

-- Aktive Verzeichnis-Routen für esp:serve_dir: { {srv_id, prefix, views_dir, ctx_rid}, ... }
sequence esp_dir_routes = {}

-- Letzter Fehler (falls render/exec fehlschlägt)
sequence last_error = ""

-- Per-Request HTTP-Response-Metadaten (Status, Content-Type, Header/Cookies/Redirect)
integer  esp_resp_status       = 200
sequence esp_resp_content_type = "text/html; charset=utf-8"
sequence esp_resp_headers      = {}

--**
-- Setzt die HTTP-Response-Metadaten für den nächsten ESP-Request auf Standardwerte zurück.
public procedure reset_response()
    esp_resp_status       = 200
    esp_resp_content_type = "text/html; charset=utf-8"
    esp_resp_headers      = {}
end procedure

--**
-- Setzt den HTTP-Statuscode der ESP-Antwort (z. B. 201, 302, 400, 404).
public procedure set_status(integer code)
    if code >= 100 and code <= 599 then
        esp_resp_status = code
    end if
end procedure

--**
-- Setzt den Content-Type der ESP-Antwort (z. B. `"application/json; charset=utf-8"`).
public procedure set_content_type(sequence ctype)
    if length(ctype) > 0 then
        esp_resp_content_type = ctype
    end if
end procedure

--**
-- Fügt einen HTTP-Antwort-Header hinzu (z. B. `set_header("X-App", "Euphorix")`).
public procedure set_header(sequence name, sequence val)
    if length(name) > 0 then
        esp_resp_headers = append(esp_resp_headers, {name, val})
    end if
end procedure

--**
-- Setzt ein HTTP-Cookie per `Set-Cookie`-Header.
public procedure set_cookie(sequence name, sequence val, integer max_age = -1,
                            sequence path = "/", integer http_only = 1,
                            integer secure = 0, sequence same_site = "Lax")
    sequence hdr = name & "=" & val & "; Path=" & path
    if max_age >= 0 then
        hdr &= sprintf("; Max-Age=%d", {max_age})
    end if
    if http_only then
        hdr &= "; HttpOnly"
    end if
    if secure then
        hdr &= "; Secure"
    end if
    if length(same_site) > 0 then
        hdr &= "; SameSite=" & same_site
    end if
    esp_resp_headers = append(esp_resp_headers, {"Set-Cookie", hdr})
end procedure

--**
-- Löscht ein HTTP-Cookie (setzt `Max-Age=0`).
public procedure delete_cookie(sequence name, sequence path = "/")
    set_cookie(name, "", 0, path, 1, 0, "Lax")
end procedure

--**
-- Sendet einen HTTP-Redirect (`302 Found` oder z. B. `301` / `303`) über den `Location`-Header.
public procedure redirect(sequence url, integer status = 302)
    esp_resp_status = status
    esp_resp_headers = append(esp_resp_headers, {"Location", url})
end procedure

--**
-- Liefert die aktuellen HTTP-Response-Metadaten als `{status, content_type, headers}`.
public function get_response_meta()
    return {esp_resp_status, esp_resp_content_type, esp_resp_headers}
end function

--**
-- Serialisiert die aktuellen Response-Metadaten als Euphoria-Literal (für JSP-Subprozesse).
public function encode_response_meta()
    return to_eu_literal({esp_resp_status, esp_resp_content_type, esp_resp_headers})
end function

--**
-- Erzeugt ein kryptographisch signiertes CSRF-Token (HS256 mit Zufalls-Nonce, optionaler
-- Session-Bindung und Ablaufzeit in Sekunden).
public function csrf_token(sequence secret, sequence session_id = "", integer ttl_secs = 3600)
    sequence nonce = auth:random_token(16)
    sequence payload = "{\"n\":\"" & nonce & "\",\"sid\":\"" & session_id & "\"}"
    return auth:create_jwt(payload, secret, ttl_secs)
end function

--**
-- Erzeugt ein verstecktes HTML-Formularfeld `<input type="hidden" name="_csrf" value="...">`.
public function csrf_field(sequence token, sequence field_name = "_csrf")
    return "<input type=\"hidden\" name=\"" & escape_html(field_name) &
           "\" value=\"" & escape_html(token) & "\">"
end function

--**
-- Prüft ein eingereichtes CSRF-Token kryptographisch (Signatur, Ablaufzeit und optionale
-- Session-Bindung). Gibt `1` bei gültigem Token, sonst `0` zurück.
public function verify_csrf(sequence token, sequence secret, sequence session_id = "")
    if length(token) = 0 or length(secret) = 0 then
        return 0
    end if
    sequence vr = auth:verify_jwt(token, secret)
    if not vr[1] then
        return 0
    end if
    sequence expected = "\"sid\":\"" & session_id & "\""
    if match(expected, vr[2]) > 0 then
        return 1
    end if
    return 0
end function

-- =============================================================================
-- 2. Hilfsfunktionen (Strings, HTML-Escaping, DIN 5008, Kontext, Query-Parser)
-- =============================================================================

--**
-- Gibt die letzte aufgetretene Fehlerbeschreibung der Template-Engine zurück (leer `""`, falls fehlerfrei).
public function get_last_error()
    return last_error
end function

--**
-- Setzt das Cache-Verzeichnis für on-the-fly transpilierte Voll-Euphorix-Templates (Standard: `.esp_cache`).
public procedure set_cache_dir(sequence dir_path)
    esp_cache_dir = dir_path
end procedure

--**
-- Setzt den Pfad zum Euphorix-Interpreter für den Voll-Euphorix-JSP-Modus (Standard: `./euphorix`).
public procedure set_euphorix_bin(sequence bin_path)
    esp_euphorix_bin = bin_path
end procedure

--**
-- Aktiviert (`1`) oder deaktiviert (`0`) ausführliche HTML-Fehlerseiten bei `esp:http_response()` / `esp:serve_dir()`.
public procedure set_dev_errors(integer enabled)
    esp_dev_errors = enabled
end procedure

--**
-- Registriert eine Euphorix-Funktion `function my_fn(sequence args)` unter `name`,
-- sodass sie direkt in ESP-Templates aufgerufen werden kann (z. B. `<%= my_fn(a, b) %>`).
public procedure register_func(sequence name, integer rid)
    for i = 1 to length(custom_funcs) do
        if equal(custom_funcs[i][1], name) then
            custom_funcs[i][2] = rid
            return
        end if
    end for
    custom_funcs = append(custom_funcs, {name, rid})
end procedure

--**
-- Prüft, ob `x` eine gültige Zeichenkette (Sequenz aus Unicode-Codepoints) ist.
public function is_string(object x)
    if atom(x) then return 0 end if
    for i = 1 to length(x) do
        if sequence(x[i]) then return 0 end if
        if x[i] < 0 or x[i] > #10FFFF then return 0 end if
        if floor(x[i]) != x[i] then return 0 end if
    end for
    return 1
end function

--**
-- Wandelt ein beliebiges Euphorix-Objekt (Integer, Atom, String, Sequenz) in eine lesbare Zeichenkette um.
public function to_str(object x)
    if atom(x) then
        if floor(x) = x and x >= -9007199254740992.0 and x <= 9007199254740992.0 then
            return sprintf("%.0f", {x})
        end if
        return sprintf("%g", {x})
    end if
    if is_string(x) then
        return x
    end if
    sequence res = "{"
    for i = 1 to length(x) do
        if i > 1 then res &= ", " end if
        res &= to_str(x[i])
    end for
    return res & "}"
end function

--**
-- Maskiert HTML-Sonderzeichen (`&`, `<`, `>`, `"`, `'`) zum Schutz gegen XSS.
public function escape_html(sequence s)
    sequence res = ""
    for i = 1 to length(s) do
        integer c = s[i]
        if c = '&' then
            res &= "&amp;"
        elsif c = '<' then
            res &= "&lt;"
        elsif c = '>' then
            res &= "&gt;"
        elsif c = '"' then
            res &= "&quot;"
        elsif c = '\'' then
            res &= "&#39;"
        else
            res &= c
        end if
    end for
    return res
end function

--**
-- Formatiert eine Zahl nach DIN 5008 mit Tausenderpunkten und Dezimalkomma (z. B. `12.667,70`).
public function format_num_de(atom val, integer nk = 2)
    if nk < 0 then nk = 0 end if
    if nk > 8 then nk = 8 end if
    sequence sign = ""
    atom abs_v = val
    if abs_v < 0 then
        sign = "-"
        abs_v = -abs_v
    end if
    sequence fmt = sprintf("%%.%df", {nk})
    sequence raw = sprintf(fmt, {abs_v})
    integer dot_pos = find('.', raw)
    sequence int_part = raw
    sequence dec_part = ""
    if dot_pos > 0 then
        int_part = raw[1..dot_pos-1]
        dec_part = "," & raw[dot_pos+1..$]
    end if
    sequence grouped = ""
    integer cnt = 0
    for i = length(int_part) to 1 by -1 do
        if cnt > 0 and remainder(cnt, 3) = 0 then
            grouped = '.' & grouped
        end if
        grouped = int_part[i] & grouped
        cnt += 1
    end for
    return sign & grouped & dec_part
end function

--**
-- Parst eine deutsche (DIN 5008, z. B. `"12.667,70"`) oder englische Zahl fehlertolerant in ein `atom`.
public function parse_num_de(object v, atom def_val = 0.0)
    if atom(v) then return v end if
    if not is_string(v) then return def_val end if
    sequence s = text:trim(v)
    if length(s) = 0 then return def_val end if
    sequence clean = ""
    integer has_comma = (find(',', s) > 0)
    for i = 1 to length(s) do
        integer c = s[i]
        if (c >= '0' and c <= '9') or c = '-' or c = '+' then
            clean &= c
        elsif c = ',' then
            clean &= '.'
        elsif c = '.' then
            if not has_comma then
                clean &= '.'
            end if
        end if
    end for
    if length(clean) = 0 then return def_val end if
    object r = get:value(clean)
    if sequence(r) and length(r) = 2 and r[1] = get:GET_SUCCESS and atom(r[2]) then
        return r[2]
    end if
    return def_val
end function

function is_assoc_list(object x)
    if atom(x) then return 0 end if
    if length(x) = 0 then return 1 end if
    for i = 1 to length(x) do
        if atom(x[i]) or length(x[i]) != 2 then return 0 end if
        if not is_string(x[i][1]) then return 0 end if
    end for
    return 1
end function

--**
-- Liest einen Schlüssel aus einem ESP-Kontext `{{"key", val}, ...}` (mit Standardwert `def_val`).
public function ctx_get(sequence ctx, sequence key, object def_val = "")
    for i = length(ctx) to 1 by -1 do
        if sequence(ctx[i]) and length(ctx[i]) >= 2 and equal(ctx[i][1], key) then
            return ctx[i][2]
        end if
    end for
    return def_val
end function

--**
-- Prüft, ob ein Schlüssel im ESP-Kontext vorhanden ist (`1` oder `0`).
public function ctx_has(sequence ctx, sequence key)
    for i = length(ctx) to 1 by -1 do
        if sequence(ctx[i]) and length(ctx[i]) >= 2 and equal(ctx[i][1], key) then
            return 1
        end if
    end for
    return 0
end function

--**
-- Setzt oder aktualisiert einen Schlüssel-Wert-Eintrag im ESP-Kontext und liefert den aktualisierten Kontext zurück.
public function ctx_set(sequence ctx, sequence key, object val)
    for i = 1 to length(ctx) do
        if sequence(ctx[i]) and length(ctx[i]) >= 2 and equal(ctx[i][1], key) then
            ctx[i][2] = val
            return ctx
        end if
    end for
    return append(ctx, {key, val})
end function

function hex_digit_val(integer c)
    if c >= '0' and c <= '9' then return c - '0' end if
    if c >= 'a' and c <= 'f' then return c - 'a' + 10 end if
    if c >= 'A' and c <= 'F' then return c - 'A' + 10 end if
    return -1
end function

--**
-- Dekodiert URL-kodierte Zeichenfolgen (`+` -> Leerzeichen, `%XX` -> Byte).
public function url_decode(sequence s)
    sequence res = ""
    integer i = 1
    integer n = length(s)
    while i <= n do
        integer c = s[i]
        if c = '+' then
            res &= ' '
            i += 1
        elsif c = '%' and i + 2 <= n then
            integer h1 = hex_digit_val(s[i+1])
            integer h2 = hex_digit_val(s[i+2])
            if h1 >= 0 and h2 >= 0 then
                res &= (h1 * 16 + h2)
                i += 3
            else
                res &= c
                i += 1
            end if
        else
            res &= c
            i += 1
        end if
    end while
    return res
end function

--**
-- Parst einen HTTP-Query-String (z. B. `"summe=75000&name=Max+Mustermann"`) in eine Kontext-Liste `{{"key", "val"}, ...}`.
public function parse_query(sequence query_str)
    sequence res = {}
    sequence q = text:trim(query_str)
    if length(q) = 0 then return res end if
    if q[1] = '?' then q = q[2..$] end if
    integer start_i = 1
    integer n = length(q)
    while start_i <= n do
        integer amp = find('&', q, start_i)
        sequence part
        if amp = 0 then
            part = q[start_i..$]
            start_i = n + 1
        else
            part = q[start_i..amp-1]
            start_i = amp + 1
        end if
        if length(part) > 0 then
            integer eq = find('=', part)
            if eq > 0 then
                sequence k = url_decode(part[1..eq-1])
                sequence v = url_decode(part[eq+1..$])
                res = ctx_set(res, k, v)
            else
                res = ctx_set(res, url_decode(part), "1")
            end if
        end if
    end while
    return res
end function

function is_truthy(object v)
    if atom(v) then
        return v != 0
    end if
    return length(v) > 0
end function

function starts_at(sequence s, integer pos, sequence pat)
    integer plen = length(pat)
    if pos + plen - 1 > length(s) then return 0 end if
    return equal(s[pos..pos+plen-1], pat)
end function

function count_newlines(sequence s)
    integer cnt = 0
    for i = 1 to length(s) do
        if s[i] = '\n' then cnt += 1 end if
    end for
    return cnt
end function

function resolve_rel_path(sequence base_dir, sequence rel_path)
    if length(rel_path) = 0 then return "" end if
    if rel_path[1] = '/' then return rel_path end if
    if length(base_dir) = 0 or equal(base_dir, ".") then
        return rel_path
    end if
    if base_dir[$] = '/' then
        return base_dir & rel_path
    end if
    return base_dir & "/" & rel_path
end function

-- =============================================================================
-- 3. Template-Tokenizer (JSP <% ... %> und PHP <?eu ... ?>)
-- =============================================================================

-- Findet das schließende Tag (`%>` oder `?>`) unter Beachtung von String-Literalen und `--`-Kommentaren
function find_close_tag(sequence src, integer start_pos, sequence close_pat)
    integer n = length(src)
    integer clen = length(close_pat)
    integer i = start_pos
    integer in_str = 0
    integer in_comment = 0

    while i <= n - clen + 1 do
        integer c = src[i]
        if in_comment then
            if c = '\n' then
                in_comment = 0
            elsif equal(src[i..i+clen-1], close_pat) then
                return i
            end if
            i += 1
        elsif in_str != 0 then
            if c = '\\' and in_str != '`' then
                i += 2
            elsif c = in_str then
                in_str = 0
                i += 1
            else
                i += 1
            end if
        else
            if equal(src[i..i+clen-1], close_pat) then
                return i
            elsif c = '"' or c = '\'' or c = '`' then
                in_str = c
                i += 1
            elsif c = '-' and i + 1 <= n and src[i+1] = '-' then
                in_comment = 1
                i += 2
            else
                i += 1
            end if
        end if
    end while
    return 0
end function

-- Zerlegt ein ESP-Template in Tokens: { {type, content, line}, ... }
function tokenize_template(sequence src)
    sequence tokens = {}
    integer n = length(src)
    integer i = 1
    integer line = 1
    integer text_start = 1
    integer text_line = 1

    while i <= n do
        integer is_jsp = 0
        if src[i] = '<' and i + 1 <= n and src[i+1] = '%' then
            is_jsp = 1
        end if
        integer is_php = 0
        integer open_len = 0
        sequence close_pat = "%>"
        integer tag_type = T_CODE

        if is_jsp then
            if starts_at(src, i, "<%--") then
                -- Kommentar <%-- ... --%>
                if i > text_start then
                    tokens = append(tokens, {T_TEXT, src[text_start..i-1], text_line})
                end if
                integer cend = search:match("--%>", src, i + 4)
                if cend = 0 then
                    last_error = sprintf("Nicht geschlossener Kommentar <%-- in Zeile %d", {line})
                    return {}
                end if
                line += count_newlines(src[i..cend+3])
                i = cend + 4
                text_start = i
                text_line = line
                continue
            elsif starts_at(src, i, "<%=") then
                tag_type = T_EXPR_ESC
                open_len = 3
            elsif starts_at(src, i, "<%-") then
                tag_type = T_EXPR_RAW
                open_len = 3
            elsif starts_at(src, i, "<%@") then
                tag_type = T_DIRECTIVE
                open_len = 3
            elsif starts_at(src, i, "<%!") then
                tag_type = T_DECL
                open_len = 3
            else
                tag_type = T_CODE
                open_len = 2
            end if
        elsif src[i] = '<' and i + 2 <= n and src[i+1] = '?' then
            if starts_at(src, i, "<?eu") and (i + 4 > n or src[i+4] = ' ' or src[i+4] = '\t' or src[i+4] = '\n' or src[i+4] = '\r') then
                is_php = 1
                tag_type = T_CODE
                open_len = 4
                close_pat = "?>"
            elsif starts_at(src, i, "<?=") then
                is_php = 1
                tag_type = T_EXPR_ESC
                open_len = 3
                close_pat = "?>"
            elsif starts_at(src, i, "<?-") then
                is_php = 1
                tag_type = T_EXPR_RAW
                open_len = 3
                close_pat = "?>"
            end if
        end if

        if is_jsp or is_php then
            -- Bisherigen HTML-Text sichern
            if i > text_start then
                tokens = append(tokens, {T_TEXT, src[text_start..i-1], text_line})
            end if

            integer code_start = i + open_len
            integer close_pos = find_close_tag(src, code_start, close_pat)
            if close_pos = 0 then
                last_error = sprintf("Nicht geschlossenes Template-Tag in Zeile %d", {line})
                return {}
            end if

            integer trim_after = 0
            integer code_end = close_pos - 1
            if code_end >= code_start and src[code_end] = '-' and (tag_type = T_CODE or tag_type = T_DIRECTIVE or tag_type = T_DECL) then
                trim_after = 1
                code_end -= 1
            end if

            sequence content = ""
            if code_end >= code_start then
                content = src[code_start..code_end]
            end if

            integer tag_line = line
            line += count_newlines(src[i..close_pos + length(close_pat) - 1])
            tokens = append(tokens, {tag_type, text:trim(content), tag_line})

            i = close_pos + length(close_pat)

            -- Sauberes Whitespace-Trimming: Ein einzelner Zeilenumbruch direkt nach
            -- reinen Steuer-/Direktiven-Tags wird entfernt (wie JSP trimDirectiveWhitespaces)
            if tag_type = T_CODE or tag_type = T_DIRECTIVE or tag_type = T_DECL or trim_after then
                if i <= n and src[i] = '\r' then i += 1 end if
                if i <= n and src[i] = '\n' then
                    i += 1
                    line += 1
                end if
            end if

            text_start = i
            text_line = line
        else
            if src[i] = '\n' then line += 1 end if
            i += 1
        end if
    end while

    if text_start <= n then
        tokens = append(tokens, {T_TEXT, src[text_start..n], text_line})
    end if
    return tokens
end function

-- =============================================================================
-- 4. Direktiven-Hilfsfunktionen (`include`, `layout`, `page`)
-- =============================================================================

function extract_quoted_arg(sequence s)
    integer q1 = find('"', s)
    integer qc = '"'
    if q1 = 0 then
        q1 = find('\'', s)
        qc = '\''
    end if
    if q1 = 0 then return "" end if
    integer q2 = find(qc, s, q1 + 1)
    if q2 = 0 then return "" end if
    return s[q1+1..q2-1]
end function

function parse_directive(sequence content)
    sequence c = text:trim(content)
    sequence low = text:lower(c)
    if search:begins("include", low) then
        return {"include", extract_quoted_arg(c)}
    elsif search:begins("layout", low) then
        return {"layout", extract_quoted_arg(c)}
    elsif search:begins("page", low) then
        return {"page", c[5..$]}
    end if
    return {"unknown", c}
end function

-- Prüft, ob das Template den vollen Euphorix-JSP-Transpiler benötigt
function needs_full_euphorix(sequence tokens)
    for i = 1 to length(tokens) do
        integer tt = tokens[i][1]
        sequence val = tokens[i][2]
        if tt = T_DECL then
            return 1
        elsif tt = T_DIRECTIVE then
            sequence d = parse_directive(val)
            if equal(d[1], "page") then
                return 1
            end if
        elsif tt = T_CODE then
            sequence low = text:lower(val)
            if search:begins("include ", low) or search:match("\ninclude ", low) or
               search:begins("function ", low) or search:match("\nfunction ", low) or
               search:begins("procedure ", low) or search:match("\nprocedure ", low) or
               search:begins("switch ", low) or search:match("\nswitch ", low) then
                return 1
            end if
        end if
    end for
    return 0
end function

-- Löst `<%@ include "..." %>` rekursiv auf und extrahiert optionales `<%@ layout "..." %>`
function expand_includes(sequence tokens, sequence base_dir, integer depth)
    if depth > MAX_INCLUDE_DEPTH then
        last_error = "Maximale Include-Verschachtelungstiefe überschritten (zyklisches Include?)"
        return {{}, ""}
    end if

    sequence out_tokens = {}
    sequence layout_file = ""

    for i = 1 to length(tokens) do
        if tokens[i][1] = T_DIRECTIVE then
            sequence d = parse_directive(tokens[i][2])
            if equal(d[1], "include") then
                sequence inc_path = resolve_rel_path(base_dir, d[2])
                object inc_src = io:read_file(inc_path)
                if not sequence(inc_src) then
                    last_error = sprintf("Include-Datei nicht gefunden: %s (Zeile %d)", {inc_path, tokens[i][3]})
                    return {{}, ""}
                end if
                sequence inc_tokens = tokenize_template(inc_src)
                if length(last_error) > 0 then return {{}, ""} end if
                sequence inc_dir = fs:dirname(inc_path)
                sequence exp = expand_includes(inc_tokens, inc_dir, depth + 1)
                if length(last_error) > 0 then return {{}, ""} end if
                out_tokens &= exp[1]
            elsif equal(d[1], "layout") then
                layout_file = resolve_rel_path(base_dir, d[2])
            else
                out_tokens = append(out_tokens, tokens[i])
            end if
        else
            out_tokens = append(out_tokens, tokens[i])
        end if
    end for

    return {out_tokens, layout_file}
end function

-- =============================================================================
-- 5. In-Process Euphorix-Ausdrucks-Lexer & Parser (Sub-Millisekunden-Engine)
-- =============================================================================

function is_ident_start(integer c)
    return (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z') or c = '_'
end function

function is_ident_char(integer c)
    return is_ident_start(c) or (c >= '0' and c <= '9') or c = ':'
end function

function lex_expr(sequence src)
    sequence toks = {}
    integer n = length(src)
    integer i = 1

    while i <= n do
        integer c = src[i]
        if c = ' ' or c = '\t' or c = '\r' or c = '\n' then
            i += 1
        elsif c = '-' and i + 1 <= n and src[i+1] = '-' then
            -- Zeilenkommentar bis Zeilenende überspringen
            while i <= n and src[i] != '\n' do i += 1 end while
        elsif c >= '0' and c <= '9' then
            integer s = i
            integer has_dot = 0
            while i <= n do
                if src[i] >= '0' and src[i] <= '9' then
                    i += 1
                elsif src[i] = '.' and not has_dot then
                    -- Achtung: `..` ist Slice-Operator, kein Dezimalpunkt!
                    if i + 1 <= n and src[i+1] = '.' then
                        exit
                    end if
                    has_dot = 1
                    i += 1
                else
                    exit
                end if
            end while
            object nv = get:value(src[s..i-1])
            atom val = 0
            if sequence(nv) and length(nv) = 2 and nv[1] = get:GET_SUCCESS and atom(nv[2]) then
                val = nv[2]
            end if
            toks = append(toks, {ET_NUM, val})
        elsif c = '"' or c = '\'' then
            integer q = c
            i += 1
            sequence buf = ""
            while i <= n and src[i] != q do
                if src[i] = '\\' and i + 1 <= n then
                    integer nx = src[i+1]
                    if nx = 'n' then buf &= '\n'
                    elsif nx = 'r' then buf &= '\r'
                    elsif nx = 't' then buf &= '\t'
                    elsif nx = '"' then buf &= '"'
                    elsif nx = '\'' then buf &= '\''
                    elsif nx = '\\' then buf &= '\\'
                    else buf &= nx
                    end if
                    i += 2
                else
                    buf &= src[i]
                    i += 1
                end if
            end while
            if i <= n and src[i] = q then i += 1 end if
            toks = append(toks, {ET_STR, buf})
        elsif c = '`' then
            i += 1
            sequence buf = ""
            while i <= n and src[i] != '`' do
                buf &= src[i]
                i += 1
            end while
            if i <= n and src[i] = '`' then i += 1 end if
            toks = append(toks, {ET_STR, buf})
        elsif is_ident_start(c) then
            integer s = i
            while i <= n and is_ident_char(src[i]) do i += 1 end while
            toks = append(toks, {ET_IDENT, src[s..i-1]})
        elsif i + 1 <= n and (
            equal(src[i..i+1], "!=") or equal(src[i..i+1], "<=") or
            equal(src[i..i+1], ">=") or equal(src[i..i+1], "==") or
            equal(src[i..i+1], "..") or equal(src[i..i+1], "+=") or
            equal(src[i..i+1], "-=") or equal(src[i..i+1], "*=") or
            equal(src[i..i+1], "/=") or equal(src[i..i+1], "&=")
        ) then
            toks = append(toks, {ET_OP, src[i..i+1]})
            i += 2
        elsif find(c, "+-*/&=<>") > 0 then
            toks = append(toks, {ET_OP, {c}})
            i += 1
        elsif find(c, "()[]{},.;$") > 0 then
            toks = append(toks, {ET_PUNC, {c}})
            i += 1
        else
            i += 1
        end if
    end while

    toks = append(toks, {ET_EOF, ""})
    return toks
end function

-- Vorwärts-Referenz über routine_id für rekursiven Ausdrucks-Parser
integer rid_parse_expr = -1

-- Eingebaute + registrierte Funktionen im Template aufrufen
function call_template_func(sequence fn_name, sequence args, sequence env)
    -- 1. Zuerst benutzerdefinierte registrierte Funktionen prüfen
    for i = 1 to length(custom_funcs) do
        if equal(custom_funcs[i][1], fn_name) then
            return call_func(custom_funcs[i][2], {args})
        end if
    end for

    sequence low = text:lower(fn_name)
    integer argc = length(args)

    if equal(low, "length") or equal(low, "len") then
        if argc >= 1 and sequence(args[1]) then return length(args[1]) end if
        return 0
    elsif equal(low, "sprintf") then
        if argc >= 2 and is_string(args[1]) then
            if sequence(args[2]) and not is_string(args[2]) then
                return sprintf(args[1], args[2])
            else
                return sprintf(args[1], {args[2]})
            end if
        elsif argc = 1 and is_string(args[1]) then
            return args[1]
        end if
        return ""
    elsif equal(low, "eur") then
        atom v = 0
        if argc >= 1 then v = parse_num_de(args[1], 0.0) end if
        return format_num_de(v, 2) & " €"
    elsif equal(low, "num") or equal(low, "format_num_de") then
        atom v = 0
        integer nk = 2
        if argc >= 1 then v = parse_num_de(args[1], 0.0) end if
        if argc >= 2 and atom(args[2]) then nk = floor(args[2]) end if
        return format_num_de(v, nk)
    elsif equal(low, "pct") then
        atom v = 0
        integer nk = 2
        if argc >= 1 then v = parse_num_de(args[1], 0.0) end if
        if argc >= 2 and atom(args[2]) then nk = floor(args[2]) end if
        return format_num_de(v, nk) & " %"
    elsif equal(low, "parse_num") then
        atom def_v = 0
        if argc >= 2 and atom(args[2]) then def_v = args[2] end if
        if argc >= 1 then return parse_num_de(args[1], def_v) end if
        return def_v
    elsif equal(low, "upper") then
        if argc >= 1 then return text:upper(to_str(args[1])) end if
        return ""
    elsif equal(low, "lower") then
        if argc >= 1 then return text:lower(to_str(args[1])) end if
        return ""
    elsif equal(low, "trim") then
        if argc >= 1 then return text:trim(to_str(args[1])) end if
        return ""
    elsif equal(low, "escape_html") or equal(low, "esc") then
        if argc >= 1 then return escape_html(to_str(args[1])) end if
        return ""
    elsif equal(low, "iff") then
        if argc >= 3 then
            if is_truthy(args[1]) then return args[2] else return args[3] end if
        end if
        return ""
    elsif equal(low, "default") then
        if argc >= 2 then
            if is_truthy(args[1]) then return args[1] else return args[2] end if
        end if
        return ""
    elsif equal(low, "floor") then
        if argc >= 1 and atom(args[1]) then return floor(args[1]) end if
        return 0
    elsif equal(low, "ceil") then
        if argc >= 1 and atom(args[1]) then return math:ceil(args[1]) end if
        return 0
    elsif equal(low, "round") then
        if argc >= 1 and atom(args[1]) then
            integer prec = 0
            if argc >= 2 and atom(args[2]) then prec = floor(args[2]) end if
            if prec <= 0 then
                return floor(args[1] + 0.5)
            else
                atom f = power(10, prec)
                return floor(args[1] * f + 0.5) / f
            end if
        end if
        return 0
    elsif equal(low, "abs") then
        if argc >= 1 and atom(args[1]) then
            if args[1] < 0 then return -args[1] else return args[1] end if
        end if
        return 0
    elsif equal(low, "min") then
        if argc >= 2 and atom(args[1]) and atom(args[2]) then
            if args[1] < args[2] then return args[1] else return args[2] end if
        end if
        return 0
    elsif equal(low, "max") then
        if argc >= 2 and atom(args[1]) and atom(args[2]) then
            if args[1] > args[2] then return args[1] else return args[2] end if
        end if
        return 0
    elsif equal(low, "remainder") or equal(low, "mod") then
        if argc >= 2 and atom(args[1]) and atom(args[2]) and args[2] != 0 then
            return remainder(args[1], args[2])
        end if
        return 0
    elsif equal(low, "equal") then
        if argc >= 2 then return equal(args[1], args[2]) end if
        return 0
    elsif equal(low, "find") then
        if argc >= 2 and sequence(args[2]) then return find(args[1], args[2]) end if
        return 0
    elsif equal(low, "match") then
        if argc >= 2 and sequence(args[1]) and sequence(args[2]) then
            return search:match(args[1], args[2])
        end if
        return 0
    elsif equal(low, "replace") then
        if argc >= 3 then
            return search:match_replace(to_str(args[2]), to_str(args[1]), to_str(args[3]))
        end if
        return ""
    elsif equal(low, "append") then
        if argc >= 2 and sequence(args[1]) then return append(args[1], args[2]) end if
        return {}
    elsif equal(low, "join") then
        if argc >= 1 and sequence(args[1]) then
            sequence sep = ", "
            if argc >= 2 then sep = to_str(args[2]) end if
            sequence out = ""
            for i = 1 to length(args[1]) do
                if i > 1 then out &= sep end if
                out &= to_str(args[1][i])
            end for
            return out
        end if
        return ""
    elsif equal(low, "atom") then
        if argc >= 1 then return atom(args[1]) end if
        return 0
    elsif equal(low, "integer") then
        if argc >= 1 then return integer(args[1]) end if
        return 0
    elsif equal(low, "sequence") then
        if argc >= 1 then return sequence(args[1]) end if
        return 0
    elsif equal(low, "empty") then
        if argc >= 1 then return not is_truthy(args[1]) end if
        return 1
    elsif equal(low, "has") then
        if argc >= 2 and sequence(args[1]) then
            return ctx_has(args[1], to_str(args[2]))
        elsif argc = 1 then
            return ctx_has(env, to_str(args[1]))
        end if
        return 0
    elsif equal(low, "get") then
        if argc >= 2 and sequence(args[1]) then
            object def_v = ""
            if argc >= 3 then def_v = args[3] end if
            return ctx_get(args[1], to_str(args[2]), def_v)
        elsif argc >= 1 then
            object def_v = ""
            if argc >= 2 then def_v = args[2] end if
            return ctx_get(env, to_str(args[1]), def_v)
        end if
        return ""
    elsif equal(low, "to_str") or equal(low, "str") then
        if argc >= 1 then return to_str(args[1]) end if
        return ""
    elsif equal(low, "date_de") then
        dt:datetime d = dt:now()
        return sprintf("%02d.%02d.%04d", {d[dt:DAY], d[dt:MONTH], d[dt:YEAR]})
    elsif equal(low, "now") then
        dt:datetime d = dt:now()
        return sprintf("%02d.%02d.%04d %02d:%02d:%02d",
                       {d[dt:DAY], d[dt:MONTH], d[dt:YEAR], d[dt:HOUR], d[dt:MINUTE], d[dt:SECOND]})
    elsif equal(low, "set_status") then
        if argc >= 1 and atom(args[1]) then set_status(floor(args[1])) end if
        return ""
    elsif equal(low, "set_content_type") then
        if argc >= 1 then set_content_type(to_str(args[1])) end if
        return ""
    elsif equal(low, "set_header") then
        if argc >= 2 then set_header(to_str(args[1]), to_str(args[2])) end if
        return ""
    elsif equal(low, "set_cookie") then
        if argc >= 2 then
            integer ma = -1
            sequence pth = "/"
            integer ho = 1
            integer sc = 0
            sequence ss = "Lax"
            if argc >= 3 and atom(args[3]) then ma = floor(args[3]) end if
            if argc >= 4 then pth = to_str(args[4]) end if
            if argc >= 5 and atom(args[5]) then ho = floor(args[5]) end if
            if argc >= 6 and atom(args[6]) then sc = floor(args[6]) end if
            if argc >= 7 then ss = to_str(args[7]) end if
            set_cookie(to_str(args[1]), to_str(args[2]), ma, pth, ho, sc, ss)
        end if
        return ""
    elsif equal(low, "delete_cookie") then
        if argc >= 1 then
            sequence pth = "/"
            if argc >= 2 then pth = to_str(args[2]) end if
            delete_cookie(to_str(args[1]), pth)
        end if
        return ""
    elsif equal(low, "redirect") then
        if argc >= 1 then
            integer st = 302
            if argc >= 2 and atom(args[2]) then st = floor(args[2]) end if
            redirect(to_str(args[1]), st)
        end if
        return ""
    end if

    last_error = sprintf("Unbekannte Template-Funktion: '%s'", {fn_name})
    return ""
end function

-- Parser-Ergebnis ist immer `{wert, naechster_index}`
function parse_primary(sequence toks, integer p, sequence env, integer cur_len)
    integer tt = toks[p][1]
    object tv = toks[p][2]

    if tt = ET_NUM then
        return {tv, p + 1}
    elsif tt = ET_STR then
        return {tv, p + 1}
    elsif tt = ET_PUNC and equal(tv, "$") then
        return {cur_len, p + 1}
    elsif tt = ET_PUNC and equal(tv, "(") then
        sequence r = call_func(rid_parse_expr, {toks, p + 1, env, cur_len})
        integer np = r[2]
        if toks[np][1] = ET_PUNC and equal(toks[np][2], ")") then
            np += 1
        end if
        return {r[1], np}
    elsif tt = ET_PUNC and equal(tv, "{") then
        sequence items = {}
        integer np = p + 1
        while not (toks[np][1] = ET_EOF or (toks[np][1] = ET_PUNC and equal(toks[np][2], "}"))) do
            sequence r = call_func(rid_parse_expr, {toks, np, env, cur_len})
            items = append(items, r[1])
            np = r[2]
            if toks[np][1] = ET_PUNC and equal(toks[np][2], ",") then
                np += 1
            else
                exit
            end if
        end while
        if toks[np][1] = ET_PUNC and equal(toks[np][2], "}") then
            np += 1
        end if
        return {items, np}
    elsif tt = ET_IDENT then
        if equal(tv, "true") then
            return {1, p + 1}
        elsif equal(tv, "false") then
            return {0, p + 1}
        end if
        -- Funktionsaufruf: ident(...)
        if toks[p+1][1] = ET_PUNC and equal(toks[p+1][2], "(") then
            sequence args = {}
            integer np = p + 2
            while not (toks[np][1] = ET_EOF or (toks[np][1] = ET_PUNC and equal(toks[np][2], ")"))) do
                sequence r = call_func(rid_parse_expr, {toks, np, env, cur_len})
                args = append(args, r[1])
                np = r[2]
                if toks[np][1] = ET_PUNC and equal(toks[np][2], ",") then
                    np += 1
                else
                    exit
                end if
            end while
            if toks[np][1] = ET_PUNC and equal(toks[np][2], ")") then
                np += 1
            end if
            object fv = call_template_func(tv, args, env)
            return {fv, np}
        end if
        -- Variable aus env nachschlagen
        return {ctx_get(env, tv, ""), p + 1}
    end if

    return {"", p}
end function

function parse_postfix(sequence toks, integer p, sequence env, integer cur_len)
    sequence r = parse_primary(toks, p, env, cur_len)
    object val = r[1]
    integer np = r[2]

    while 1 do
        if toks[np][1] = ET_PUNC and equal(toks[np][2], ".") then
            -- Property-Zugriff: obj.key
            if toks[np+1][1] = ET_IDENT then
                sequence key = toks[np+1][2]
                if sequence(val) then
                    val = ctx_get(val, key, "")
                else
                    val = ""
                end if
                np += 2
            else
                exit
            end if
        elsif toks[np][1] = ET_PUNC and equal(toks[np][2], "[") then
            integer seq_len = 0
            if sequence(val) then seq_len = length(val) end if
            sequence idx_r = call_func(rid_parse_expr, {toks, np + 1, env, seq_len})
            object idx1 = idx_r[1]
            np = idx_r[2]

            if toks[np][1] = ET_OP and equal(toks[np][2], "..") then
                -- Slice: s[a..b]
                sequence idx2_r = call_func(rid_parse_expr, {toks, np + 1, env, seq_len})
                object idx2 = idx2_r[1]
                np = idx2_r[2]
                if toks[np][1] = ET_PUNC and equal(toks[np][2], "]") then np += 1 end if
                if sequence(val) and atom(idx1) and atom(idx2) then
                    integer a = floor(idx1)
                    integer b = floor(idx2)
                    if a < 1 then a = 1 end if
                    if b > length(val) then b = length(val) end if
                    if a <= b then
                        val = val[a..b]
                    else
                        val = {}
                    end if
                else
                    val = {}
                end if
            else
                if toks[np][1] = ET_PUNC and equal(toks[np][2], "]") then np += 1 end if
                if sequence(val) then
                    if atom(idx1) then
                        integer ii = floor(idx1)
                        if ii >= 1 and ii <= length(val) then
                            val = val[ii]
                        else
                            val = ""
                        end if
                    elsif is_string(idx1) then
                        val = ctx_get(val, idx1, "")
                    else
                        val = ""
                    end if
                else
                    val = ""
                end if
            end if
        else
            exit
        end if
    end while

    return {val, np}
end function

function parse_unary(sequence toks, integer p, sequence env, integer cur_len)
    if toks[p][1] = ET_OP and equal(toks[p][2], "-") then
        sequence r = parse_unary(toks, p + 1, env, cur_len)
        if atom(r[1]) then return {-r[1], r[2]} end if
        return {0, r[2]}
    elsif toks[p][1] = ET_OP and equal(toks[p][2], "+") then
        return parse_unary(toks, p + 1, env, cur_len)
    elsif toks[p][1] = ET_IDENT and equal(toks[p][2], "not") then
        sequence r = parse_unary(toks, p + 1, env, cur_len)
        return {not is_truthy(r[1]), r[2]}
    end if
    return parse_postfix(toks, p, env, cur_len)
end function

function parse_mul(sequence toks, integer p, sequence env, integer cur_len)
    sequence r = parse_unary(toks, p, env, cur_len)
    object left = r[1]
    integer np = r[2]

    while (toks[np][1] = ET_OP and (equal(toks[np][2], "*") or equal(toks[np][2], "/"))) or
          (toks[np][1] = ET_IDENT and equal(toks[np][2], "mod")) do
        sequence op = toks[np][2]
        sequence r2 = parse_unary(toks, np + 1, env, cur_len)
        atom a = parse_num_de(left, 0.0)
        atom b = parse_num_de(r2[1], 0.0)
        if equal(op, "*") then
            left = a * b
        elsif equal(op, "/") then
            if b != 0 then left = a / b else left = 0 end if
        else
            if b != 0 then left = remainder(a, b) else left = 0 end if
        end if
        np = r2[2]
    end while
    return {left, np}
end function

function parse_add(sequence toks, integer p, sequence env, integer cur_len)
    sequence r = parse_mul(toks, p, env, cur_len)
    object left = r[1]
    integer np = r[2]

    while toks[np][1] = ET_OP and (equal(toks[np][2], "+") or equal(toks[np][2], "-")) do
        sequence op = toks[np][2]
        sequence r2 = parse_mul(toks, np + 1, env, cur_len)
        atom a = parse_num_de(left, 0.0)
        atom b = parse_num_de(r2[1], 0.0)
        if equal(op, "+") then left = a + b else left = a - b end if
        np = r2[2]
    end while
    return {left, np}
end function

function parse_concat(sequence toks, integer p, sequence env, integer cur_len)
    sequence r = parse_add(toks, p, env, cur_len)
    object left = r[1]
    integer np = r[2]

    while toks[np][1] = ET_OP and equal(toks[np][2], "&") do
        sequence r2 = parse_add(toks, np + 1, env, cur_len)
        if sequence(left) and not is_string(left) and sequence(r2[1]) and not is_string(r2[1]) then
            left = left & r2[1]
        else
            left = to_str(left) & to_str(r2[1])
        end if
        np = r2[2]
    end while
    return {left, np}
end function

function parse_cmp(sequence toks, integer p, sequence env, integer cur_len)
    sequence r = parse_concat(toks, p, env, cur_len)
    object left = r[1]
    integer np = r[2]

    while toks[np][1] = ET_OP and (
        equal(toks[np][2], "=") or equal(toks[np][2], "==") or
        equal(toks[np][2], "!=") or equal(toks[np][2], "<") or
        equal(toks[np][2], "<=") or equal(toks[np][2], ">") or
        equal(toks[np][2], ">=")
    ) do
        sequence op = toks[np][2]
        sequence r2 = parse_concat(toks, np + 1, env, cur_len)
        object right = r2[1]
        if equal(op, "=") or equal(op, "==") then
            left = equal(left, right)
        elsif equal(op, "!=") then
            left = not equal(left, right)
        else
            integer c = compare(left, right)
            if equal(op, "<") then left = (c < 0)
            elsif equal(op, "<=") then left = (c <= 0)
            elsif equal(op, ">") then left = (c > 0)
            elsif equal(op, ">=") then left = (c >= 0)
            end if
        end if
        np = r2[2]
    end while
    return {left, np}
end function

function parse_and(sequence toks, integer p, sequence env, integer cur_len)
    sequence r = parse_cmp(toks, p, env, cur_len)
    object left = r[1]
    integer np = r[2]

    while toks[np][1] = ET_IDENT and equal(toks[np][2], "and") do
        sequence r2 = parse_cmp(toks, np + 1, env, cur_len)
        left = (is_truthy(left) and is_truthy(r2[1]))
        np = r2[2]
    end while
    return {left, np}
end function

function parse_or(sequence toks, integer p, sequence env, integer cur_len)
    sequence r = parse_and(toks, p, env, cur_len)
    object left = r[1]
    integer np = r[2]

    while toks[np][1] = ET_IDENT and equal(toks[np][2], "or") do
        sequence r2 = parse_and(toks, np + 1, env, cur_len)
        left = (is_truthy(left) or is_truthy(r2[1]))
        np = r2[2]
    end while
    return {left, np}
end function

rid_parse_expr = routine_id("parse_or")

function eval_expr(sequence expr_str, sequence env)
    sequence toks = lex_expr(expr_str)
    if length(toks) <= 1 then return "" end if
    sequence r = parse_or(toks, 1, env, 0)
    return r[1]
end function

-- =============================================================================
-- 6. In-Process AST-Builder & Interpreter für Steuerstrukturen
-- =============================================================================

-- Zerlegt einen `<% ... %>`-Block in einzelne Statements (Zeilen / `;`),
-- unter Beachtung von String-Literalen und `--`-Kommentaren
function split_code_statements(sequence code)
    sequence stmts = {}
    integer n = length(code)
    integer i = 1
    integer s = 1
    integer in_str = 0
    integer paren = 0

    while i <= n do
        integer c = code[i]
        if in_str != 0 then
            if c = '\\' and in_str != '`' then
                i += 2
            elsif c = in_str then
                in_str = 0
                i += 1
            else
                i += 1
            end if
        else
            if c = '"' or c = '\'' or c = '`' then
                in_str = c
                i += 1
            elsif c = '-' and i + 1 <= n and code[i+1] = '-' then
                -- Kommentar bis Zeilenende abschneiden
                sequence chunk = text:trim(code[s..i-1])
                if length(chunk) > 0 then stmts = append(stmts, chunk) end if
                while i <= n and code[i] != '\n' do i += 1 end while
                if i <= n then i += 1 end if
                s = i
            elsif c = '(' or c = '[' or c = '{' then
                paren += 1
                i += 1
            elsif c = ')' or c = ']' or c = '}' then
                if paren > 0 then paren -= 1 end if
                i += 1
            elsif (c = '\n' or c = ';') and paren = 0 then
                sequence chunk = text:trim(code[s..i-1])
                if length(chunk) > 0 then stmts = append(stmts, chunk) end if
                i += 1
                s = i
            else
                i += 1
            end if
        end if
    end while

    if s <= n then
        sequence tail = text:trim(code[s..n])
        if length(tail) > 0 then stmts = append(stmts, tail) end if
    end if
    return stmts
end function

-- Flacht Tokens so ab, dass jedes Statement in `<% ... %>` als eigenes T_CODE-Token erscheint
function flatten_code_tokens(sequence tokens)
    sequence flat = {}
    for i = 1 to length(tokens) do
        if tokens[i][1] = T_CODE then
            sequence stmts = split_code_statements(tokens[i][2])
            for k = 1 to length(stmts) do
                flat = append(flat, {T_CODE, stmts[k], tokens[i][3]})
            end for
        else
            flat = append(flat, tokens[i])
        end if
    end for
    return flat
end function

function strip_trailing_kw(sequence s, sequence kw)
    sequence t = text:trim(s)
    integer klen = length(kw)
    if length(t) >= klen and equal(text:lower(t[$-klen+1..$]), kw) then
        if length(t) = klen or t[$-klen] = ' ' or t[$-klen] = '\t' or t[$-klen] = ')' then
            return text:trim(t[1..$-klen])
        end if
    end if
    return t
end function

-- Parst einen Block bis zu einem Stop-Schlüsselwort (`end if`, `elsif`, `else`, `end for`, `end foreach`, `end while`)
-- Gibt `{nodes, next_idx, stop_kind, stop_text}` zurück
function parse_block(sequence toks, integer idx)
    sequence nodes = {}
    integer n = length(toks)

    while idx <= n do
        integer tt = toks[idx][1]
        sequence tv = toks[idx][2]
        integer tl = toks[idx][3]

        if tt = T_TEXT then
            nodes = append(nodes, {N_TEXT, tv, tl})
            idx += 1
        elsif tt = T_EXPR_ESC then
            nodes = append(nodes, {N_ESC, tv, tl})
            idx += 1
        elsif tt = T_EXPR_RAW then
            nodes = append(nodes, {N_RAW, tv, tl})
            idx += 1
        elsif tt = T_CODE then
            sequence low = text:lower(text:trim(tv))

            -- Block-Ende oder Zweig-Übergang erkennen
            if equal(low, "end if") or equal(low, "endif") then
                return {nodes, idx + 1, "end_if", ""}
            elsif equal(low, "else") then
                return {nodes, idx + 1, "else", ""}
            elsif search:begins("elsif ", low) or search:begins("elseif ", low) then
                integer off = 7
                if search:begins("elseif ", low) then off = 8 end if
                sequence cond = strip_trailing_kw(tv[off..$], "then")
                return {nodes, idx + 1, "elsif", cond}
            elsif equal(low, "end for") or equal(low, "endfor") or equal(low, "end foreach") or equal(low, "endforeach") then
                return {nodes, idx + 1, "end_for", ""}
            elsif equal(low, "end while") or equal(low, "endwhile") then
                return {nodes, idx + 1, "end_while", ""}

            -- `if <cond> then`
            elsif search:begins("if ", low) then
                sequence cond = strip_trailing_kw(tv[4..$], "then")
                sequence branches = {}
                sequence else_body = {}
                integer cur = idx + 1
                sequence cur_cond = cond

                while 1 do
                    sequence sub = parse_block(toks, cur)
                    if length(last_error) > 0 then return {{}, n + 1, "err", ""} end if
                    branches = append(branches, {cur_cond, sub[1]})
                    cur = sub[2]
                    if equal(sub[3], "elsif") then
                        cur_cond = sub[4]
                    elsif equal(sub[3], "else") then
                        sequence esub = parse_block(toks, cur)
                        if length(last_error) > 0 then return {{}, n + 1, "err", ""} end if
                        else_body = esub[1]
                        cur = esub[2]
                        if not equal(esub[3], "end_if") then
                            last_error = sprintf("Fehlendes 'end if' für 'if' in Zeile %d", {tl})
                            return {{}, n + 1, "err", ""}
                        end if
                        exit
                    elsif equal(sub[3], "end_if") then
                        exit
                    else
                        last_error = sprintf("Fehlendes 'end if' für 'if' in Zeile %d", {tl})
                        return {{}, n + 1, "err", ""}
                    end if
                end while

                nodes = append(nodes, {N_IF, branches, else_body, tl})
                idx = cur

            -- `foreach item in list do` oder `for item in list do` oder `for i = a to b [by s] do`
            elsif search:begins("foreach ", low) or search:begins("for ", low) then
                integer off = 5
                if search:begins("foreach ", low) then off = 9 end if
                sequence hdr = strip_trailing_kw(tv[off..$], "do")
                sequence hdr_toks = lex_expr(hdr)

                if length(hdr_toks) >= 4 and hdr_toks[1][1] = ET_IDENT and
                   hdr_toks[2][1] = ET_IDENT and equal(text:lower(hdr_toks[2][2]), "in") then
                    -- For-Each-Schleife: `for item in list do`
                    sequence var_name = hdr_toks[1][2]
                    integer in_pos = search:match(" in ", text:lower(hdr))
                    sequence list_expr = text:trim(hdr[in_pos + 4..$])
                    sequence sub = parse_block(toks, idx + 1)
                    if length(last_error) > 0 then return {{}, n + 1, "err", ""} end if
                    if not equal(sub[3], "end_for") then
                        last_error = sprintf("Fehlendes 'end for' / 'end foreach' für Schleife in Zeile %d", {tl})
                        return {{}, n + 1, "err", ""}
                    end if
                    nodes = append(nodes, {N_FOR_EACH, var_name, list_expr, sub[1], tl})
                    idx = sub[2]
                else
                    -- Zählschleife: `for i = start to end [by step] do`
                    integer eq_pos = find('=', hdr)
                    integer to_pos = search:match(" to ", text:lower(hdr))
                    if eq_pos = 0 or to_pos = 0 or to_pos <= eq_pos then
                        last_error = sprintf("Ungültige for-Schleife in Zeile %d: %s", {tl, tv})
                        return {{}, n + 1, "err", ""}
                    end if
                    sequence var_name = text:trim(hdr[1..eq_pos-1])
                    sequence start_expr = text:trim(hdr[eq_pos+1..to_pos-1])
                    sequence rest = text:trim(hdr[to_pos+4..$])
                    sequence end_expr = rest
                    sequence step_expr = "1"
                    integer by_pos = search:match(" by ", text:lower(rest))
                    if by_pos > 0 then
                        end_expr = text:trim(rest[1..by_pos-1])
                        step_expr = text:trim(rest[by_pos+4..$])
                    end if
                    sequence sub = parse_block(toks, idx + 1)
                    if length(last_error) > 0 then return {{}, n + 1, "err", ""} end if
                    if not equal(sub[3], "end_for") then
                        last_error = sprintf("Fehlendes 'end for' für Schleife in Zeile %d", {tl})
                        return {{}, n + 1, "err", ""}
                    end if
                    nodes = append(nodes, {N_FOR_RANGE, var_name, start_expr, end_expr, step_expr, sub[1], tl})
                    idx = sub[2]
                end if

            -- `while <cond> do`
            elsif search:begins("while ", low) then
                sequence cond = strip_trailing_kw(tv[7..$], "do")
                sequence sub = parse_block(toks, idx + 1)
                if length(last_error) > 0 then return {{}, n + 1, "err", ""} end if
                if not equal(sub[3], "end_while") then
                    last_error = sprintf("Fehlendes 'end while' für Schleife in Zeile %d", {tl})
                    return {{}, n + 1, "err", ""}
                end if
                nodes = append(nodes, {N_WHILE, cond, sub[1], tl})
                idx = sub[2]

            else
                -- Normales Statement (Zuweisung, out(...), etc.)
                nodes = append(nodes, {N_STMT, tv, tl})
                idx += 1
            end if
        else
            idx += 1
        end if
    end while

    return {nodes, idx, "eof", ""}
end function

-- Führt ein einzelnes Statement aus und gibt `{output_str, updated_env}` zurück
function exec_stmt(sequence stmt, sequence env)
    sequence s = text:trim(stmt)
    if length(s) = 0 then return {"", env} end if

    sequence toks = lex_expr(s)
    if length(toks) <= 1 then return {"", env} end if

    integer p = 1
    -- Optionale Typdeklaration überspringen (`integer`, `atom`, `sequence`, `object`, `constant`)
    if toks[1][1] = ET_IDENT then
        sequence kw = text:lower(toks[1][2])
        if equal(kw, "integer") or equal(kw, "atom") or equal(kw, "sequence") or
           equal(kw, "object") or equal(kw, "constant") then
            p = 2
        end if
    end if

    -- Ausgabe-Statements: `out(...)`, `out_esc(...)`, `out_raw(...)`, `echo(...)`, `puts(1, ...)`
    if p = 1 and toks[1][1] = ET_IDENT and toks[2][1] = ET_PUNC and equal(toks[2][2], "(") then
        sequence fn = text:lower(toks[1][2])
        if equal(fn, "out") or equal(fn, "out_esc") or equal(fn, "echo") or equal(fn, "out_raw") or equal(fn, "puts") then
            sequence args = {}
            integer np = 3
            while not (toks[np][1] = ET_EOF or (toks[np][1] = ET_PUNC and equal(toks[np][2], ")"))) do
                sequence r = parse_or(toks, np, env, 0)
                args = append(args, r[1])
                np = r[2]
                if toks[np][1] = ET_PUNC and equal(toks[np][2], ",") then
                    np += 1
                else
                    exit
                end if
            end while
            if equal(fn, "puts") then
                if length(args) >= 2 then return {to_str(args[2]), env}
                elsif length(args) = 1 then return {to_str(args[1]), env}
                end if
                return {"", env}
            elsif equal(fn, "out_raw") then
                if length(args) >= 1 then return {to_str(args[1]), env} end if
                return {"", env}
            else
                if length(args) >= 1 then return {escape_html(to_str(args[1])), env} end if
                return {"", env}
            end if
        end if
    end if

    -- Zuweisungen: `var = expr`, `var += expr`, `var -= expr`, `var *= expr`, `var /= expr`, `var &= expr`
    if p <= length(toks) - 2 and toks[p][1] = ET_IDENT and toks[p+1][1] = ET_OP then
        sequence vname = toks[p][2]
        sequence op = toks[p+1][2]
        if equal(op, "=") or equal(op, "+=") or equal(op, "-=") or
           equal(op, "*=") or equal(op, "/=") or equal(op, "&=") then
            sequence rhs_r = parse_or(toks, p + 2, env, 0)
            object val = rhs_r[1]
            if equal(op, "=") then
                env = ctx_set(env, vname, val)
            elsif equal(op, "+=") then
                env = ctx_set(env, vname, parse_num_de(ctx_get(env, vname, 0), 0) + parse_num_de(val, 0))
            elsif equal(op, "-=") then
                env = ctx_set(env, vname, parse_num_de(ctx_get(env, vname, 0), 0) - parse_num_de(val, 0))
            elsif equal(op, "*=") then
                env = ctx_set(env, vname, parse_num_de(ctx_get(env, vname, 0), 0) * parse_num_de(val, 0))
            elsif equal(op, "/=") then
                atom d = parse_num_de(val, 0)
                if d != 0 then
                    env = ctx_set(env, vname, parse_num_de(ctx_get(env, vname, 0), 0) / d)
                end if
            elsif equal(op, "&=") then
                object cur = ctx_get(env, vname, "")
                if sequence(cur) and not is_string(cur) and sequence(val) and not is_string(val) then
                    env = ctx_set(env, vname, cur & val)
                else
                    env = ctx_set(env, vname, to_str(cur) & to_str(val))
                end if
            end if
            return {"", env}
        end if
    end if

    -- Deklaration ohne Initialisierung (`integer x`)
    if p = 2 and toks[2][1] = ET_IDENT and toks[3][1] = ET_EOF then
        env = ctx_set(env, toks[2][2], 0)
        return {"", env}
    end if

    -- Beliebiger Ausdruck (z. B. Funktionsaufruf für Seiteneffekt)
    object _ = eval_expr(s, env)
    return {"", env}
end function

-- Führt einen AST-Block aus und gibt `{rendered_html, updated_env}` zurück
function exec_nodes(sequence nodes, sequence env)
    sequence out = ""

    for i = 1 to length(nodes) do
        if length(last_error) > 0 then return {out, env} end if
        sequence nd = nodes[i]
        integer kind = nd[1]

        if kind = N_TEXT then
            out &= nd[2]
        elsif kind = N_ESC then
            object val = eval_expr(nd[2], env)
            out &= escape_html(to_str(val))
        elsif kind = N_RAW then
            object val = eval_expr(nd[2], env)
            out &= to_str(val)
        elsif kind = N_STMT then
            sequence sr = exec_stmt(nd[2], env)
            out &= sr[1]
            env = sr[2]
        elsif kind = N_IF then
            sequence branches = nd[2]
            sequence else_body = nd[3]
            integer matched = 0
            for b = 1 to length(branches) do
                if is_truthy(eval_expr(branches[b][1], env)) then
                    sequence br = exec_nodes(branches[b][2], env)
                    out &= br[1]
                    env = br[2]
                    matched = 1
                    exit
                end if
            end for
            if not matched and length(else_body) > 0 then
                sequence er = exec_nodes(else_body, env)
                out &= er[1]
                env = er[2]
            end if
        elsif kind = N_FOR_RANGE then
            sequence vname = nd[2]
            atom start_v = parse_num_de(eval_expr(nd[3], env), 1)
            atom end_v   = parse_num_de(eval_expr(nd[4], env), 0)
            atom step_v  = parse_num_de(eval_expr(nd[5], env), 1)
            sequence body = nd[6]
            if step_v = 0 then step_v = 1 end if
            atom cur_v = start_v
            integer guard = 0
            while ((step_v > 0 and cur_v <= end_v) or (step_v < 0 and cur_v >= end_v)) and guard < MAX_LOOP_ITERS do
                env = ctx_set(env, vname, cur_v)
                sequence br = exec_nodes(body, env)
                out &= br[1]
                env = br[2]
                cur_v += step_v
                guard += 1
            end while
        elsif kind = N_FOR_EACH then
            sequence vname = nd[2]
            object list_v = eval_expr(nd[3], env)
            sequence body = nd[4]
            if sequence(list_v) and not is_string(list_v) then
                integer total = length(list_v)
                env = ctx_set(env, vname & "_count", total)
                for k = 1 to total do
                    if k > MAX_LOOP_ITERS then exit end if
                    env = ctx_set(env, vname, list_v[k])
                    env = ctx_set(env, vname & "_index", k)
                    env = ctx_set(env, vname & "_first", k = 1)
                    env = ctx_set(env, vname & "_last", k = total)
                    sequence br = exec_nodes(body, env)
                    out &= br[1]
                    env = br[2]
                end for
            end if
        elsif kind = N_WHILE then
            sequence cond_expr = nd[2]
            sequence body = nd[3]
            integer guard = 0
            while is_truthy(eval_expr(cond_expr, env)) and guard < MAX_LOOP_ITERS do
                sequence br = exec_nodes(body, env)
                out &= br[1]
                env = br[2]
                guard += 1
            end while
        end if
    end for

    return {out, env}
end function

-- =============================================================================
-- 7. Vollständiger Euphorix-JSP-Transpiler (`esp:transpile`, `esp:exec`, `esp:exec_file`)
-- =============================================================================

function escape_eu_string(sequence s)
    sequence res = ""
    for i = 1 to length(s) do
        integer c = s[i]
        if c = '\\' then res &= "\\\\"
        elsif c = '"' then res &= "\\\""
        elsif c = '\n' then res &= "\\n"
        elsif c = '\r' then res &= "\\r"
        elsif c = '\t' then res &= "\\t"
        else res &= c
        end if
    end for
    return res
end function

function to_eu_literal(object x)
    if atom(x) then
        if floor(x) = x and x >= -9007199254740992.0 and x <= 9007199254740992.0 then
            return sprintf("%.0f", {x})
        end if
        return sprintf("%.15g", {x})
    end if
    if is_string(x) then
        return "\"" & escape_eu_string(x) & "\""
    end if
    sequence res = "{"
    for i = 1 to length(x) do
        if i > 1 then res &= "," end if
        res &= to_eu_literal(x[i])
    end for
    return res & "}"
end function

-- Parst `<%@ page include="finanz/kredit.e, std/vsui.e as vsui" %>`
function extract_page_includes(sequence page_args)
    sequence incs = {}
    integer pos = search:match("include", text:lower(page_args))
    if pos = 0 then return incs end if
    sequence val = extract_quoted_arg(page_args[pos..$])
    if length(val) = 0 then return incs end if

    integer s = 1
    integer n = length(val)
    while s <= n do
        integer cp = find(',', val, s)
        sequence part
        if cp = 0 then
            part = text:trim(val[s..$])
            s = n + 1
        else
            part = text:trim(val[s..cp-1])
            s = cp + 1
        end if
        if length(part) > 0 then
            incs = append(incs, part)
        end if
    end while
    return incs
end function

--**
-- Transpiliert eine `.esp`-Datei für die extrem schnelle In-Process-Bytecode-Ausführung
-- direkt im `HttpdServer` (ohne Subprozess-Start pro Request, mit vollem Hot-Reload).
-- Rückgabe: `{is_jsp (0|1), eu_code, dep_files, layout_file, error}`
public function transpile_inproc(sequence filepath)
    last_error = ""
    object src = io:read_file(filepath)
    if not sequence(src) then
        last_error = "ESP-Template nicht gefunden: " & filepath
        return {0, "", {filepath}, "", last_error}
    end if
    sequence base_dir = fs:dirname(filepath)
    sequence raw_tokens = tokenize_template(src)
    if length(last_error) > 0 then
        return {0, "", {filepath}, "", last_error}
    end if

    -- Alle inkludierten Partial-Dateien für Hot-Reload-Überwachung sammeln
    sequence dep_files = {filepath}
    for i = 1 to length(raw_tokens) do
        if raw_tokens[i][1] = T_DIRECTIVE then
            sequence d = parse_directive(raw_tokens[i][2])
            if equal(d[1], "include") or equal(d[1], "layout") then
                if length(d[2]) > 0 then
                    dep_files = append(dep_files, resolve_rel_path(base_dir, d[2]))
                end if
            end if
        end if
    end for

    sequence exp = expand_includes(raw_tokens, base_dir, 0)
    if length(last_error) > 0 then
        return {0, "", dep_files, "", last_error}
    end if
    sequence tokens = exp[1]
    sequence layout_file = exp[2]

    if not needs_full_euphorix(tokens) then
        return {0, "", dep_files, layout_file, ""}
    end if

    sequence page_includes = {}
    sequence decl_blocks = {}
    sequence body_lines = ""

    for i = 1 to length(tokens) do
        integer tt = tokens[i][1]
        sequence tv = tokens[i][2]
        if tt = T_DIRECTIVE then
            sequence d = parse_directive(tv)
            if equal(d[1], "page") then
                page_includes &= extract_page_includes(d[2])
            end if
        elsif tt = T_DECL then
            decl_blocks = append(decl_blocks, tv)
        elsif tt = T_TEXT then
            if length(tv) > 0 then
                body_lines &= "    esp_out(\"" & escape_eu_string(tv) & "\")\n"
            end if
        elsif tt = T_EXPR_ESC then
            if length(tv) > 0 then
                body_lines &= "    esp_out_esc(" & tv & ")\n"
            end if
        elsif tt = T_EXPR_RAW then
            if length(tv) > 0 then
                body_lines &= "    esp_out_raw(" & tv & ")\n"
            end if
        elsif tt = T_CODE then
            if length(tv) > 0 then
                body_lines &= tv & "\n"
            end if
        end if
    end for

    sequence code = "-- Automatisch in-process generiert von std/esp.e (Euphorix Server Pages)\n"
    code &= "include std/esp.e as esp\n"
    for i = 1 to length(page_includes) do
        code &= "include " & page_includes[i] & "\n"
    end for
    code &= "\n"
    code &= "sequence __esp_buf = \"\"\n"
    code &= "procedure esp_out(sequence s) __esp_buf &= s end procedure\n"
    code &= "procedure esp_out_raw(object x) __esp_buf &= esp:to_str(x) end procedure\n"
    code &= "procedure esp_out_esc(object x) __esp_buf &= esp:escape_html(esp:to_str(x)) end procedure\n"
    code &= "sequence ctx = {}\n"
    code &= "function esp_get(sequence k, object def = \"\") return esp:ctx_get(ctx, k, def) end function\n"
    code &= "function esp_num(sequence k, atom def = 0.0) return esp:parse_num_de(esp:ctx_get(ctx, k, def), def) end function\n"
    code &= "function esp_eur(atom v) return esp:format_num_de(v, 2) & \" €\" end function\n"
    code &= "function esp_fmt(atom v, integer nk = 2) return esp:format_num_de(v, nk) end function\n\n"

    for i = 1 to length(decl_blocks) do
        code &= decl_blocks[i] & "\n\n"
    end for

    code &= "public function __esp_render_inproc(sequence __in_ctx, integer __init_status)\n"
    code &= "    ctx = __in_ctx\n"
    code &= "    __esp_buf = \"\"\n"
    code &= "    esp:reset_response()\n"
    code &= "    esp:set_status(__init_status)\n"
    code &= body_lines
    code &= "    return {__esp_buf, esp:get_response_meta()}\n"
    code &= "end function\n"

    return {1, code, dep_files, layout_file, ""}
end function

--**
-- Transpiliert ein ESP-Template in vollständigen, ausführbaren Euphorix-Quellcode
-- (wie der JSP-Servlet-Compiler). Unterstützt 100 % der Euphorix-Sprache inkl.
-- `include`, eigenen Funktionen (`<%! ... %>`), `switch`, `vsui`, Datenbankzugriff etc.
public function transpile(sequence tpl, sequence base_dir = ".")
    last_error = ""
    sequence raw_tokens = tokenize_template(tpl)
    if length(last_error) > 0 then return "" end if

    sequence exp = expand_includes(raw_tokens, base_dir, 0)
    if length(last_error) > 0 then return "" end if
    sequence tokens = exp[1]

    sequence page_includes = {}
    sequence decl_blocks = {}
    sequence body_lines = ""

    for i = 1 to length(tokens) do
        integer tt = tokens[i][1]
        sequence tv = tokens[i][2]
        if tt = T_DIRECTIVE then
            sequence d = parse_directive(tv)
            if equal(d[1], "page") then
                page_includes &= extract_page_includes(d[2])
            end if
        elsif tt = T_DECL then
            decl_blocks = append(decl_blocks, tv)
        elsif tt = T_TEXT then
            if length(tv) > 0 then
                body_lines &= "esp_out(\"" & escape_eu_string(tv) & "\")\n"
            end if
        elsif tt = T_EXPR_ESC then
            if length(tv) > 0 then
                body_lines &= "esp_out_esc(" & tv & ")\n"
            end if
        elsif tt = T_EXPR_RAW then
            if length(tv) > 0 then
                body_lines &= "esp_out_raw(" & tv & ")\n"
            end if
        elsif tt = T_CODE then
            if length(tv) > 0 then
                body_lines &= tv & "\n"
            end if
        end if
    end for

    sequence code = "-- Automatisch on-the-fly generiert von std/esp.e (Euphorix Server Pages)\n"
    code &= "include std/io.e as __esp_io\n"
    code &= "include std/get.e as __esp_get\n"
    code &= "include std/esp.e as esp\n"
    for i = 1 to length(page_includes) do
        code &= "include " & page_includes[i] & "\n"
    end for
    code &= "\n"
    code &= "sequence __esp_buf = \"\"\n"
    code &= "procedure esp_out(sequence s) __esp_buf &= s end procedure\n"
    code &= "procedure esp_out_raw(object x) __esp_buf &= esp:to_str(x) end procedure\n"
    code &= "procedure esp_out_esc(object x) __esp_buf &= esp:escape_html(esp:to_str(x)) end procedure\n"
    code &= "sequence ctx = {}\n"
    code &= "sequence __esp_cmd = command_line()\n"
    code &= "if length(__esp_cmd) >= 3 then\n"
    code &= "    object __esp_raw_ctx = __esp_io:read_file(__esp_cmd[3])\n"
    code &= "    if sequence(__esp_raw_ctx) and length(__esp_raw_ctx) > 0 then\n"
    code &= "        sequence __esp_parsed = __esp_get:value(__esp_raw_ctx)\n"
    code &= "        if length(__esp_parsed) = 2 and __esp_parsed[1] = __esp_get:GET_SUCCESS and sequence(__esp_parsed[2]) then\n"
    code &= "            ctx = __esp_parsed[2]\n"
    code &= "        end if\n"
    code &= "    end if\n"
    code &= "end if\n"
    code &= "function esp_get(sequence k, object def = \"\") return esp:ctx_get(ctx, k, def) end function\n"
    code &= "function esp_num(sequence k, atom def = 0.0) return esp:parse_num_de(esp:ctx_get(ctx, k, def), def) end function\n"
    code &= "function esp_eur(atom v) return esp:format_num_de(v, 2) & \" €\" end function\n"
    code &= "function esp_fmt(atom v, integer nk = 2) return esp:format_num_de(v, nk) end function\n\n"

    for i = 1 to length(decl_blocks) do
        code &= decl_blocks[i] & "\n\n"
    end for

    code &= body_lines
    code &= "\nif length(__esp_cmd) >= 4 then\n"
    code &= "    __esp_io:write_file(__esp_cmd[4], esp:encode_response_meta())\n"
    code &= "end if\n"
    code &= "puts(1, __esp_buf)\n"
    return code
end function

function run_euphorix_script(sequence script_path, sequence ctx)
    if not fs:file_exists(esp_cache_dir) then
        fs:create_directory(esp_cache_dir)
    end if
    sequence uniq = sprintf("%08x_%06x", {hash:hash(script_path & to_str(time()), hash:ADLER32), rand(16777215)})
    sequence ctx_file  = esp_cache_dir & "/ctx_" & uniq & ".dat"
    sequence meta_file = esp_cache_dir & "/meta_" & uniq & ".dat"
    io:write_file(ctx_file, to_eu_literal(ctx))

    sequence cmd = sprintf("%s \"%s\" \"%s\" \"%s\"", {esp_euphorix_bin, script_path, ctx_file, meta_file})
    object proc = pipeio:exec(cmd)
    if atom(proc) then
        fs:delete_file(ctx_file)
        fs:delete_file(meta_file)
        last_error = "Konnte Euphorix-Laufzeit nicht starten: " & cmd
        return ""
    end if

    sequence out_buf = ""
    sequence err_buf = ""
    while 1 do
        sequence chunk = pipeio:read(proc[pipeio:STDOUT], 8192)
        if length(chunk) = 0 then exit end if
        out_buf &= chunk
    end while
    while 1 do
        sequence echunk = pipeio:read(proc[pipeio:STDERR], 4096)
        if length(echunk) = 0 then exit end if
        err_buf &= echunk
    end while

    pipeio:kill(proc)
    fs:delete_file(ctx_file)

    if fs:file_exists(meta_file) then
        object raw_meta = io:read_file(meta_file)
        fs:delete_file(meta_file)
        if sequence(raw_meta) and length(raw_meta) > 0 then
            sequence parsed = get:value(raw_meta)
            if length(parsed) = 2 and parsed[1] = get:GET_SUCCESS and sequence(parsed[2]) and length(parsed[2]) >= 3 then
                if atom(parsed[2][1]) then esp_resp_status = floor(parsed[2][1]) end if
                if sequence(parsed[2][2]) and length(parsed[2][2]) > 0 then esp_resp_content_type = parsed[2][2] end if
                if sequence(parsed[2][3]) then esp_resp_headers = parsed[2][3] end if
            end if
        end if
    end if

    if length(text:trim(err_buf)) > 0 and length(out_buf) = 0 then
        last_error = text:trim(err_buf)
        return ""
    end if
    return out_buf
end function

--**
-- Führt ein ESP-Template im vollen Euphorix-JSP-Modus on-the-fly aus.
public function exec(sequence tpl, sequence ctx = {}, sequence base_dir = ".")
    last_error = ""
    sequence eu_code = transpile(tpl, base_dir)
    if length(last_error) > 0 then return "" end if

    if not fs:file_exists(esp_cache_dir) then
        fs:create_directory(esp_cache_dir)
    end if
    sequence key = sprintf("%08x", {hash:hash(eu_code, hash:ADLER32)})
    sequence script_path = esp_cache_dir & "/inline_" & key & ".ex"
    if not fs:file_exists(script_path) then
        io:write_file(script_path, eu_code)
    end if
    return run_euphorix_script(script_path, ctx)
end function

--**
-- Führt eine `.esp`-Datei im vollen Euphorix-JSP-Modus on-the-fly aus.
-- Prüft bei jedem Aufruf den Zeitstempel: geänderte `.esp`-Dateien werden sofort neu transpiliert.
public function exec_file(sequence filepath, sequence ctx = {})
    last_error = ""
    object src = io:read_file(filepath)
    if not sequence(src) then
        last_error = "ESP-Template nicht gefunden: " & filepath
        return ""
    end if

    if not fs:file_exists(esp_cache_dir) then
        fs:create_directory(esp_cache_dir)
    end if

    sequence base_dir = fs:dirname(filepath)
    sequence eu_code = transpile(src, base_dir)
    if length(last_error) > 0 then return "" end if

    sequence key = sprintf("%08x_%08x", {hash:hash(filepath, hash:ADLER32), hash:hash(eu_code, hash:ADLER32)})
    sequence script_path = esp_cache_dir & "/page_" & key & ".ex"
    if not fs:file_exists(script_path) then
        io:write_file(script_path, eu_code)
    end if
    return run_euphorix_script(script_path, ctx)
end function

-- =============================================================================
-- 8. Öffentliche Render-API (On-the-Fly In-Process + Auto-Dispatch zu JSP-Modus)
-- =============================================================================

--**
-- Rendert ein ESP-Template aus einem String on-the-fly mit dem Kontext `ctx`.
-- * Standardmäßig ultra-schnell direkt im Prozess (keine Subprozesse).
-- * Nutzt das Template `<%@ page ... %>`, `<%! ... %>` oder `include ...`, wird automatisch
--   der vollständige Euphorix-JSP-Transpiler verwendet.
public function render(sequence tpl, sequence ctx = {}, sequence base_dir = ".")
    last_error = ""
    sequence raw_tokens = tokenize_template(tpl)
    if length(last_error) > 0 then return "" end if

    sequence exp = expand_includes(raw_tokens, base_dir, 0)
    if length(last_error) > 0 then return "" end if
    sequence tokens = exp[1]
    sequence layout_file = exp[2]

    sequence rendered = ""
    if needs_full_euphorix(tokens) then
        rendered = exec(tpl, ctx, base_dir)
        if length(last_error) > 0 then return "" end if
    else
        sequence flat = flatten_code_tokens(tokens)
        sequence parsed = parse_block(flat, 1)
        if length(last_error) > 0 then return "" end if
        sequence res = exec_nodes(parsed[1], ctx)
        if length(last_error) > 0 then return "" end if
        rendered = res[1]
        ctx = res[2]
    end if

    -- Optionales Master-Layout anwenden (`<%@ layout "layouts/base.esp" %>`)
    if length(layout_file) > 0 then
        sequence layout_ctx = ctx_set(ctx, "body", rendered)
        return render_file(layout_file, layout_ctx)
    end if

    return rendered
end function

--**
-- Liest eine `.esp`-Datei frisch von der Platte und rendert sie on-the-fly.
-- Änderungen an der `.esp`-Datei wirken sofort beim nächsten Aufruf – ohne Neustart!
public function render_file(sequence filepath, sequence ctx = {})
    last_error = ""
    object src = io:read_file(filepath)
    if not sequence(src) then
        last_error = "ESP-Template nicht gefunden: " & filepath
        return ""
    end if
    sequence base_dir = fs:dirname(filepath)
    return render(src, ctx, base_dir)
end function

-- =============================================================================
-- 9. HTTP-Server-Integration (`std/http.e`) – Live JSP/PHP-Dateiserver
-- =============================================================================

function render_error_page(sequence title, sequence details)
    sequence html = "<!DOCTYPE html><html lang=\"de\"><head><meta charset=\"UTF-8\">" &
        "<title>ESP Fehler</title><style>" &
        "body{font-family:system-ui,sans-serif;background:#0f172a;color:#f8fafc;padding:32px;}" &
        ".box{max-width:780px;margin:0 auto;background:#1e293b;border:1px solid #ef4444;border-radius:12px;padding:24px;}" &
        "h1{color:#f87171;margin-top:0;font-size:20px;}" &
        "pre{background:#0f172a;padding:14px;border-radius:8px;overflow:auto;color:#fca5a5;font-size:13px;}" &
        "</style></head><body><div class=\"box\"><h1>ESP Template-Fehler: " & escape_html(title) &
        "</h1><pre>" & escape_html(details) & "</pre></div></body></html>"
    return html
end function

--**
-- Rendert eine `.esp`-Datei on-the-fly und gibt direkt ein `http:response_html(...)`-Tupel zurück.
public function http_response(sequence filepath, sequence ctx = {}, integer status = 200)
    reset_response()
    esp_resp_status = status
    sequence html = render_file(filepath, ctx)
    if length(last_error) > 0 then
        if esp_dev_errors then
            return http:response_html(500, render_error_page(filepath, last_error))
        end if
        return http:response_html(500, "<h1>500 Internal Server Error</h1>")
    end if
    sequence hdrs = append(esp_resp_headers, {"Cache-Control", "no-store"})
    return http:response(esp_resp_status, html, esp_resp_content_type, hdrs)
end function

function handle_esp_dir_request(sequence req)
    sequence path = req[http:REQ_PATH]

    for i = 1 to length(esp_dir_routes) do
        sequence r = esp_dir_routes[i]
        sequence prefix = r[2]
        sequence views_dir = r[3]
        integer ctx_rid = r[4]

        integer match_ok = 0
        sequence rel = ""
        if equal(prefix, "/") then
            match_ok = 1
            rel = path[2..$]
        elsif equal(path, prefix) then
            match_ok = 1
            rel = "index.esp"
        elsif length(path) > length(prefix) and equal(path[1..length(prefix)], prefix) and path[length(prefix)+1] = '/' then
            match_ok = 1
            rel = path[length(prefix)+2..$]
        end if

        if match_ok then
            if length(rel) = 0 then rel = "index.esp" end if
            -- Path-Traversal-Schutz
            if search:match("..", rel) or find('\\', rel) > 0 or find(0, rel) > 0 then
                return http:response_html(403, "<h1>403 Forbidden</h1>")
            end if
            -- Standardendung .esp ergänzen, falls ohne Endung aufgerufen (z. B. /pages/kredit)
            sequence target = resolve_rel_path(views_dir, rel)
            if not fs:file_exists(target) and not search:ends(".esp", text:lower(rel)) then
                if fs:file_exists(target & ".esp") then
                    target = target & ".esp"
                end if
            end if
            if not fs:file_exists(target) then
                return http:response_html(404, "<h1>404 Not Found</h1><p>" & escape_html(path) & "</p>")
            end if

            sequence query_map = parse_query(req[http:REQ_QUERY])
            sequence ctx = {
                {"method",    req[http:REQ_METHOD]},
                {"path",      path},
                {"query_raw", req[http:REQ_QUERY]},
                {"query",     query_map},
                {"body",      req[http:REQ_BODY]},
                {"client_ip", req[http:REQ_CLIENT_IP]}
            }
            -- Query-Parameter zusätzlich komfortabel als Top-Level-Variablen bereitstellen
            for q = 1 to length(query_map) do
                if not ctx_has(ctx, query_map[q][1]) then
                    ctx = ctx_set(ctx, query_map[q][1], query_map[q][2])
                end if
            end for

            if ctx_rid >= 0 then
                ctx = call_func(ctx_rid, {req, ctx})
            end if
            return http_response(target, ctx)
        end if
    end for

    return http:response_html(404, "<h1>404 Not Found</h1>")
end function

--**
-- Registriert ein ganzes Verzeichnis mit `.esp`-Dateien auf einem `std/http.e`-Server
-- (genau wie JSP/Tomcat oder PHP). Jede `.esp`-Datei wird beim Aufruf live gerendert!
--
-- Beispiel:
-- <eucode>
-- integer srv = http:server_create("127.0.0.1", 8080)
-- esp:serve_dir(srv, "/pages", "demo/views")
-- http:serve_forever(srv)
-- </eucode>
public procedure serve_dir(integer srv_id, sequence url_prefix, sequence views_dir, integer ctx_builder_rid = -1)
    sequence p = url_prefix
    if length(p) > 1 and p[$] = '/' then p = p[1..$-1] end if
    esp_dir_routes = append(esp_dir_routes, {srv_id, p, views_dir, ctx_builder_rid})
    integer rid = routine_id("handle_esp_dir_request")
    if equal(p, "/") then
        http:route(srv_id, "*", "*", rid)
    else
        http:route(srv_id, "*", p, rid)
        http:route(srv_id, "*", p & "/*", rid)
    end if
end procedure
