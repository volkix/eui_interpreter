-- =============================================================================
-- Euphorix Server Pages (std/esp.e) – Live On-the-Fly Webserver Demo
--
-- Starten mit: ./euphorix demo/esp_demo.ex
-- Browser:     http://127.0.0.1:8095/
--              http://127.0.0.1:8095/index.esp?summe=75000&zins=3,8&jahre=10
--              http://127.0.0.1:8095/kredit_jsp.esp?summe=100000&zins=4,2&monate=120
--
-- Änderungen an Dateien in demo/views/*.esp wirken sofort bei F5 – ohne Neustart!
-- =============================================================================

include std/http.e as http
include std/esp.e as esp
include finanz/kredit.e as kredit

-- Beliebige Euphorix-Funktion für In-Process ESP-Templates registrieren
function tpl_calc_kredit(sequence args)
    atom summe = esp:parse_num_de(args[1], 50000.0)
    integer monate = floor(esp:parse_num_de(args[2], 60.0))
    atom zins = esp:parse_num_de(args[3], 4.5)
    integer art = 1
    
    if length(args) >= 4 then
        art = floor(esp:parse_num_de(args[4], 1.0))
    end if
    return kredit:calc_kredit(summe, monate, zins, art)
end function

esp:register_func("calc_kredit", routine_id("tpl_calc_kredit"))

integer port = 8095
integer srv = http:server_create("127.0.0.1", port)
if srv < 0 then
    printf(2, "Fehler: Konnte Server auf Port %d nicht starten.\n", {port})
    abort(1)
end if

-- Komplettes Verzeichnis on-the-fly wie JSP / PHP ausliefern
esp:serve_dir(srv, "/", "demo/views")

printf(1, "=====================================================================\n")
printf(1, "  Euphorix Server Pages (ESP) – Live On-the-Fly Server gestartet!\n")
printf(1, "  URL 1 (In-Process):  http://127.0.0.1:%d/index.esp\n", {port})
printf(1, "  URL 2 (JSP-Modus):   http://127.0.0.1:%d/kredit_jsp.esp\n", {port})
printf(1, "  Templates liegen in: demo/views/*.esp (Änderungen sofort aktiv!)\n")
printf(1, "=====================================================================\n")

http:serve_forever(srv)
