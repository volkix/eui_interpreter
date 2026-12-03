include std/unittest.e
include std/esp.e as esp
include std/io.e as io
include std/filesys.e as fs
include finanz/kredit.e

set_test_verbosity(TEST_SHOW_ALL)

-- 1. Basis-Interpolation & XSS-Escaping vs. Raw-Output
sequence r1 = esp:render("<p>Hallo <%= name %>!</p><%- badge %>", {
    {"name", "<script>alert(1)</script>"},
    {"badge", "<b>OK</b>"}
})
test_equal("XSS auto-escaping & raw output",
    "<p>Hallo &lt;script&gt;alert(1)&lt;/script&gt;!</p><b>OK</b>", r1)

-- 2. PHP-Syntax (<?eu ... ?>, <?= ... ?>, <?- ... ?>) & Kommentare <%-- ... --%>
sequence r2 = esp:render("<%-- geheim --%><?eu integer x = 6 * 7 ?>Wert=<?= x ?>/<?- raw ?>", {
    {"raw", "<i>42</i>"}
})
test_equal("PHP syntax and comments", "Wert=42/<i>42</i>", r2)

-- 3. if / elsif / else / end if
sequence tpl_if = "<% if score >= 90 then %>A<% elsif score >= 70 then %>B<% else %>C<% end if %>"
test_equal("if branch A", "A", esp:render(tpl_if, {{"score", 95}}))
test_equal("elsif branch B", "B", esp:render(tpl_if, {{"score", 75}}))
test_equal("else branch C", "C", esp:render(tpl_if, {{"score", 40}}))

-- 4. for-Zählschleife mit Schrittweite & while-Schleife
sequence r4 = esp:render("<% for i = 1 to 5 by 2 do %><%= i %>;<% end for %>", {})
test_equal("for loop with step", "1;3;5;", r4)

sequence r4b = esp:render("<% integer s = 0; integer k = 1; while k <= 4 do; s += k; k += 1; end while %><%= s %>", {})
test_equal("while loop sum", "10", r4b)

-- 5. foreach über Sequenz von Assoziativ-Einträgen + Property-Zugriff + Metavariablen
sequence items = {
    {{"name", "Kredit"}, {"betrag", 1250.5}},
    {{"name", "Sparplan"}, {"betrag", 250.0}}
}
sequence r5 = esp:render("<% foreach it in items do %><%= it_index %>:<%= it.name %>=<%= eur(it.betrag) %><% if not it_last then %>|<% end if %><% end foreach %>", {
    {"items", items}
})
test_equal("foreach with dot access and DIN 5008 eur()",
    "1:Kredit=1.250,50 €|2:Sparplan=250,00 €", r5)

-- 6. Benutzerdefinierte Euphorix-Funktionen (register_func)
function tpl_calc_kredit(sequence args)
    return calc_kredit(esp:parse_num_de(args[1], 0), floor(esp:parse_num_de(args[2], 12)), esp:parse_num_de(args[3], 0), 1)
end function
esp:register_func("calc_kredit", routine_id("tpl_calc_kredit"))

sequence r6 = esp:render("<% sequence kr = calc_kredit(50000, 60, 4.5) %><%= eur(kr[1]) %>", {})
test_equal("custom registered function calc_kredit", "932,15 €", r6)

-- 7. Datei-Rendering mit Layout + Includes (demo/views/index.esp)
sequence r7 = esp:render_file("demo/views/index.esp", {
    {"summe", "50000"},
    {"zins", "4,5"},
    {"jahre", "5"}
})
test_equal("render_file index.esp no error", "", esp:get_last_error())
test_true("index.esp has layout title", match("<title>ESP Kreditrechner", r7) > 0)
test_true("index.esp has DIN 5008 rate", match("932,15 €", r7) > 0)
test_true("index.esp includes kpi_card partial", match("Monatliche Rate", r7) > 0)
test_true("index.esp renders Jahr 5 row", match("Jahr 5", r7) > 0)

-- 8. Voll-Euphorix JSP-Modus (demo/views/kredit_jsp.esp mit <%@ page include="..." %> & <%! ... %>)
sequence r8 = esp:render_file("demo/views/kredit_jsp.esp", {
    {"summe", "100000"},
    {"zins", "4,0"},
    {"monate", "120"}
})
test_equal("render_file kredit_jsp.esp no error", "", esp:get_last_error())
test_true("kredit_jsp.esp uses layout", match("<!DOCTYPE html>", r8) > 0)
test_true("kredit_jsp.esp formats Darlehen", match("100.000,00 €", r8) > 0)
test_true("kredit_jsp.esp calls <%! %> helper", match("Entspannte Belastung", r8) > 0)

-- 9. On-the-Fly Hot-Reload (Datei ändern -> sofort neues Ergebnis)
sequence tmp_esp = ".esp_cache/hot_reload_test.esp"
if not fs:file_exists(".esp_cache") then fs:create_directory(".esp_cache") end if
io:write_file(tmp_esp, "<h1>Version 1: <%= v %></h1>")
test_equal("hot reload v1", "<h1>Version 1: A</h1>", esp:render_file(tmp_esp, {{"v", "A"}}))
io:write_file(tmp_esp, "<h1>Version 2: <%= v %></h1>")
test_equal("hot reload v2", "<h1>Version 2: B</h1>", esp:render_file(tmp_esp, {{"v", "B"}}))
fs:delete_file(tmp_esp)

-- 10. URL-Query-Parser
sequence qp = esp:parse_query("summe=75000&name=Volker+Schulte&note=100%25")
test_equal("parse_query summe", "75000", esp:ctx_get(qp, "summe", ""))
test_equal("parse_query plus decode", "Volker Schulte", esp:ctx_get(qp, "name", ""))
test_equal("parse_query pct decode", "100%", esp:ctx_get(qp, "note", ""))

test_report()
