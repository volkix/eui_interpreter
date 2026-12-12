--****
-- == Strukturiertes Logging mit JSON-Modus & Datei-Rotation (std/log.e)
--
-- Einheitliches Anwendungs-Logging für Euphorix:
-- * Log-Level: `DEBUG`, `INFO`, `WARN`, `ERROR`, `OFF`
-- * Ausgabeformate: `"text"` (menschenlesbar) und `"json"` (strukturiert für ELK/Loki)
-- * Optionale Ausgabe in rotierende Logdatei (`set_file(path, max_bytes, backups)`)
--

namespace log

include std/io.e as io
include std/filesys.e as fs
include std/datetime.e as dt
include std/text.e as text

public constant
    DEBUG = 10,
    INFO  = 20,
    WARN  = 30,
    ERROR = 40,
    OFF   = 99

integer  current_level   = INFO
sequence current_format  = "text" -- "text" oder "json"
integer  console_enabled = 1
sequence log_file_path   = ""
atom     log_max_bytes   = 10485760 -- 10 MB
integer  log_backups     = 5
sequence logger_name     = "app"

public procedure set_level(integer lvl)
    current_level = lvl
end procedure

public function get_level()
    return current_level
end function

public procedure set_format(sequence fmt)
    sequence low = text:lower(fmt)
    if equal(low, "json") then
        current_format = "json"
    else
        current_format = "text"
    end if
end procedure

public procedure set_name(sequence name)
    logger_name = name
end procedure

public procedure set_console(integer enabled)
    console_enabled = (enabled != 0)
end procedure

--**
-- Aktiviert Logging in eine Logdatei mit automatischer Größen-Rotation.
public procedure set_file(sequence filepath, atom max_bytes = 10485760, integer backups = 5)
    log_file_path = filepath
    if max_bytes < 256 then max_bytes = 256 end if
    if backups < 1 then backups = 1 end if
    log_max_bytes = max_bytes
    log_backups   = backups
    sequence dir = fs:dirname(filepath)
    if length(dir) > 0 and not equal(dir, ".") and not fs:file_exists(dir) then
        fs:create_directory(dir)
    end if
end procedure

function level_name(integer lvl)
    if lvl <= DEBUG then return "DEBUG"
    elsif lvl <= INFO then return "INFO"
    elsif lvl <= WARN then return "WARN"
    else return "ERROR"
    end if
end function

function val_to_str(object v)
    if sequence(v) then
        -- Prüfen ob druckbarer String
        integer is_str = 1
        for i = 1 to length(v) do
            if not integer(v[i]) or v[i] < 0 or v[i] > 1114111 then
                is_str = 0
                exit
            end if
        end for
        if is_str then return v end if
        return sprintf("%v", {v})
    elsif integer(v) then
        return sprintf("%d", {v})
    else
        return sprintf("%g", {v})
    end if
end function

function json_esc(sequence s)
    sequence out = ""
    for i = 1 to length(s) do
        integer c = s[i]
        if c = '"' then out &= "\\\""
        elsif c = '\\' then out &= "\\\\"
        elsif c = '\n' then out &= "\\n"
        elsif c = '\r' then out &= "\\r"
        elsif c = '\t' then out &= "\\t"
        else out = append(out, c)
        end if
    end for
    return out
end function

function format_timestamp()
    dt:datetime d = dt:now()
    return sprintf("%04d-%02d-%02dT%02d:%02d:%02d",
                   {d[dt:YEAR], d[dt:MONTH], d[dt:DAY], d[dt:HOUR], d[dt:MINUTE], d[dt:SECOND]})
end function

function format_entry(integer lvl, sequence msg, sequence fields)
    sequence ts  = format_timestamp()
    sequence lnm = level_name(lvl)

    if equal(current_format, "json") then
        sequence j = sprintf("{\"ts\":\"%s\",\"level\":\"%s\",\"logger\":\"%s\",\"msg\":\"%s\"",
                             {ts, lnm, json_esc(logger_name), json_esc(msg)})
        for i = 1 to length(fields) do
            if sequence(fields[i]) and length(fields[i]) >= 2 then
                sequence fk = val_to_str(fields[i][1])
                object   fv = fields[i][2]
                if atom(fv) then
                    j &= sprintf(",\"%s\":%s", {json_esc(fk), val_to_str(fv)})
                else
                    j &= sprintf(",\"%s\":\"%s\"", {json_esc(fk), json_esc(val_to_str(fv))})
                end if
            end if
        end for
        j &= "}"
        return j
    else
        sequence line = sprintf("[%s] %-5s [%s] %s", {ts, lnm, logger_name, msg})
        for i = 1 to length(fields) do
            if sequence(fields[i]) and length(fields[i]) >= 2 then
                line &= " " & val_to_str(fields[i][1]) & "=" & val_to_str(fields[i][2])
            end if
        end for
        return line
    end if
end function

procedure rotate_if_needed(integer add_len)
    if length(log_file_path) = 0 then return end if
    if not fs:file_exists(log_file_path) then return end if
    atom sz = fs:file_length(log_file_path)
    if sz + add_len <= log_max_bytes then return end if

    for i = log_backups to 1 by -1 do
        sequence dst = sprintf("%s.%d", {log_file_path, i})
        sequence src
        if i = 1 then
            src = log_file_path
        else
            src = sprintf("%s.%d", {log_file_path, i - 1})
        end if
        if fs:file_exists(src) then
            if fs:file_exists(dst) then
                fs:delete_file(dst)
            end if
            fs:move_file(src, dst, 1)
        end if
    end for
end procedure

--**
-- Schreibt einen Log-Eintrag mit beliebigem Level und optionalen strukturierten Feldern `{{k, v}, ...}`.
public procedure write_log(integer lvl, sequence msg, sequence fields = {})
    if lvl < current_level or current_level >= OFF then
        return
    end if
    sequence line = format_entry(lvl, msg, fields)
    if console_enabled then
        integer target_fd = 1
        if lvl >= WARN then target_fd = 2 end if
        puts(target_fd, line & "\n")
    end if
    if length(log_file_path) > 0 then
        rotate_if_needed(length(line) + 1)
        integer fn = open(log_file_path, "a")
        if fn != -1 then
            puts(fn, line & "\n")
            close(fn)
        end if
    end if
end procedure

public procedure debug(sequence msg, sequence fields = {})
    write_log(DEBUG, msg, fields)
end procedure

public procedure info(sequence msg, sequence fields = {})
    write_log(INFO, msg, fields)
end procedure

public procedure warn(sequence msg, sequence fields = {})
    write_log(WARN, msg, fields)
end procedure

public procedure error(sequence msg, sequence fields = {})
    write_log(ERROR, msg, fields)
end procedure
