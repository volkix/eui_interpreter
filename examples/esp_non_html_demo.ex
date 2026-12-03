-- =============================================================================
-- Euphorix Server Pages (std/esp.e) – Nicht-HTML-Templating-Beispiele
--
-- Zeigt, wie std/esp.e universell für beliebige Textformate genutzt wird:
--   1. Automatisierte Rechnungs-E-Mail (Plain-Text mit Schleifen & DIN 5008)
--   2. Infrastruktur-Konfiguration (Nginx VirtualHost-Config on-the-fly)
--   3. Inline-Markdown-Report (ohne externe Datei)
--
-- Ausführen mit: ./euphorix examples/esp_non_html_demo.ex
-- =============================================================================

include std/esp.e as esp

puts(1, "========================================================================\n")
puts(1, "  1. Plain-Text Rechnungs-E-Mail (demo/views/rechnung_mail.esp)\n")
puts(1, "========================================================================\n")

sequence mail_ctx = {
    {"rechnung_nr", "RE-2026-0412"},
    {"firma", "VS-IT Solutions GmbH"},
    {"mwst_satz", 19.0},
    {"kunde", {
        {"anrede", "Herr"},
        {"name", "Dr. Max Mustermann"}
    }},
    {"positionen", {
        {{"titel", "Euphorix Enterprise Lizenz"},   {"menge", 2}, {"einzelpreis", 450.00}},
        {{"titel", "ESP Template-Workshop (Tag)"},  {"menge", 1}, {"einzelpreis", 890.00}},
        {{"titel", "Support & Wartung (Quartal)"},  {"menge", 1}, {"einzelpreis", 249.50}}
    }}
}

sequence mail_text = esp:render_file("demo/views/rechnung_mail.esp", mail_ctx)
puts(1, mail_text & "\n")

puts(1, "========================================================================\n")
puts(1, "  2. Nginx-Konfiguration on-the-fly (demo/views/nginx_vhost.esp)\n")
puts(1, "========================================================================\n")

sequence nginx_ctx = {
    {"app_name",   "finanzportal"},
    {"domain",     "finanz.example.de"},
    {"enable_tls", 1},
    {"max_body",   "50M"},
    {"upstreams", {
        {{"host", "127.0.0.1"}, {"port", 9090}, {"weight", 3}},
        {{"host", "127.0.0.1"}, {"port", 9091}, {"weight", 2}}
    }}
}

sequence nginx_conf = esp:render_file("demo/views/nginx_vhost.esp", nginx_ctx)
puts(1, nginx_conf & "\n")

puts(1, "========================================================================\n")
puts(1, "  3. Inline-Markdown-Report (direkt aus String gerendert)\n")
puts(1, "========================================================================\n")

sequence md_tpl = `# Systembericht: <%- system %> (<%- date_de() %>)

| Dienst | Status | Antwortzeit |
| --- | --- | ---: |
<% foreach svc in dienste do -%>
| <%- svc.name %> | <%- iff(svc.ok, "OK", "FEHLER") %> | <%- num(svc.ms, 1) %> ms |
<% end foreach -%>
`

sequence md_out = esp:render(md_tpl, {
    {"system", "Euphorix Cluster EU-1"},
    {"dienste", {
        {{"name", "HTTP / ESP Engine"}, {"ok", 1}, {"ms", 1.4}},
        {{"name", "SQLite FTS5 RAG"},   {"ok", 1}, {"ms", 4.8}},
        {{"name", "PostgreSQL Pool"},   {"ok", 1}, {"ms", 2.1}}
    }}
})
puts(1, md_out & "\n")
