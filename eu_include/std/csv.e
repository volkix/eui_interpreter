--****
-- == RFC 4180 CSV Engine for Euphorix (std/csv.e)
--
-- High-performance CSV parser and serializer with support for custom delimiters
-- (comma, semicolon, tab), quoted strings, embedded newlines, and UTF-8 encoding.
--

namespace csv

include std/io.e as io
include std/text.e as text

--**
-- Format a single value as a valid CSV field (escaping quotes and commas).
public function format_field(object val, integer delimiter = ',', integer quote_all = 0)
    sequence s = ""
    if atom(val) then
        s = sprintf("%g", val)
    elsif sequence(val) then
        -- Check if flat string
        integer is_str = 1
        for i = 1 to length(val) do
            if not integer(val[i]) then
                is_str = 0
                exit
            end if
        end for
        if is_str then
            s = val
        else
            s = sprintf("%s", {val})
        end if
    end if

    integer needs_quotes = quote_all
    for i = 1 to length(s) do
        integer c = s[i]
        if c = delimiter or c = '"' or c = '\r' or c = '\n' then
            needs_quotes = 1
            exit
        end if
    end for

    if not needs_quotes then
        return s
    end if

    sequence out = "\""
    for i = 1 to length(s) do
        integer c = s[i]
        if c = '"' then
            out &= "\"\""
        else
            out &= c
        end if
    end for
    out &= "\""
    return out
end function

--**
-- Convert headers and rows sequences to a CSV string.
public function to_csv(sequence headers, sequence rows, integer delimiter = ',', integer quote_all = 0)
    return machine_func(420, {headers, rows, delimiter, quote_all})
end function

--**
-- Parse a CSV text into a sequence of rows: `{ {col1, col2, ...}, ... }`.
public function parse(sequence csv_text, integer delimiter = ',')
    return machine_func(421, {csv_text, delimiter})
end function

--**
-- Write headers and rows to a CSV file.
-- Returns `1` on success, `0` on error.
public function write_file(sequence filepath, sequence headers, sequence rows, integer delimiter = ',', integer quote_all = 0)
    sequence text_data = to_csv(headers, rows, delimiter, quote_all)
    integer fn = open(filepath, "wb")
    if fn < 0 then
        return 0
    end if
    puts(fn, text_data)
    close(fn)
    return 1
end function

--**
-- Read a CSV file and return `{headers, rows}`.
-- If `has_header = 0`, `headers` will be empty and all rows will be in `rows`.
public function read_file(sequence filepath, integer delimiter = ',', integer has_header = 1)
    integer fn = open(filepath, "rb")
    if fn < 0 then
        return {{}, {}}
    end if

    sequence content = ""
    object line = gets(fn)
    while sequence(line) do
        content &= line
        line = gets(fn)
    end while
    close(fn)

    -- Strip UTF-8 BOM if present
    if length(content) >= 3 and content[1] = #EF and content[2] = #BB and content[3] = #BF then
        content = content[4..$]
    end if

    sequence all_rows = parse(content, delimiter)
    if length(all_rows) = 0 then
        return {{}, {}}
    end if

    if has_header then
        sequence headers = all_rows[1]
        sequence data_rows = all_rows[2..$]
        return {headers, data_rows}
    else
        return {{}, all_rows}
    end if
end function
