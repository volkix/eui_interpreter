-- =============================================================================
-- Euphorix Tutorial - Kapitel 16: Produktions-Suite (Env, Logging, Migration, Mail)
-- Behandelte Module: std/env.e, std/log.e, std/migrate.e, std/mail.e
-- Ausführen mit: ./euphorix tutorial/16_produktion_und_betrieb.ex
-- =============================================================================

include std/env.e as env
include std/log.e as log
include std/migrate.e as migrate
include std/mail.e as mail
include std/sqlite.e as sqlite
include std/io.e as io
include std/filesys.e as fs

puts(1, "=====================================================================\n")
puts(1, "  KAPITEL 16: Produktions-Suite (.env, Logging, Migrationen & Mail)\n")
puts(1, "=====================================================================\n\n")

-- -----------------------------------------------------------------------------
-- 1. std/env.e - .env-Konfigurationsloader (12-Factor-App-kompatibel)
-- Echte OS-Umgebungsvariablen haben standardmäßig Vorrang vor der .env-Datei.
-- -----------------------------------------------------------------------------
puts(1, "--- 1. std/env.e ---\n")
sequence env_file = "/tmp/tutorial_app.env"
io:write_file(env_file,
    "# Beispiel-Konfiguration\n" &
    "APP_NAME=\"Euphorix ERP\"\n" &
    "HTTP_PORT=8080\n" &
    "DEBUG_MODE=true\n" &
    "export MAX_WORKERS=16 # Inline-Kommentar erlaubt\n"
)

env:clear()
integer geladen = env:load(env_file)
printf(1, ".env geladen: %d Einträge | APP_NAME='%s' | PORT=%d | DEBUG=%d | WORKERS=%d\n\n", {
    geladen,
    env:get("APP_NAME"),
    env:get_int("HTTP_PORT", 80),
    env:get_bool("DEBUG_MODE", 0),
    env:get_int("MAX_WORKERS", 4)
})
fs:delete_file(env_file)


-- -----------------------------------------------------------------------------
-- 2. std/log.e - Strukturiertes Text- & JSON-Logging mit Datei-Rotation
-- Ideal für Produktivbetrieb, Journald, ELK-Stack oder Grafana Loki.
-- -----------------------------------------------------------------------------
puts(1, "--- 2. std/log.e ---\n")
sequence log_file = "/tmp/tutorial_app.log"
fs:delete_file(log_file)

log:set_name("billing-service")
log:set_level(log:INFO)
log:set_file(log_file, 1024 * 1024, 3)

-- Menschenlesbarer Text-Modus
log:set_format("text")
log:info("Service gestartet", {{"port", 8080}, {"env", "prod"}})

-- Strukturierter JSON-Modus für Log-Aggregatoren
log:set_format("json")
log:info("Rechnung verbucht", {{"rechnungs_nr", "RE-2026-042"}, {"betrag", 1490.50}})

printf(1, "Logdatei geschrieben: %d Bytes -> bereinigt.\n\n", {fs:file_length(log_file)})
log:set_file("", 1048576, 1)
fs:delete_file(log_file)


-- -----------------------------------------------------------------------------
-- 3. std/migrate.e - Transaktionale Datenbank-Schema-Migrationen
-- Protokolliert Versionen inkl. Prüfsumme in `_schema_migrations`.
-- Funktioniert identisch für SQLite ("sqlite") und PostgreSQL ("pgsql").
-- -----------------------------------------------------------------------------
puts(1, "--- 3. std/migrate.e ---\n")
integer db = sqlite:open(":memory:")

sequence migrations = {
    {"001", "create_kunden",
        "CREATE TABLE kunden (id INTEGER PRIMARY KEY, firma TEXT NOT NULL, aktiv INTEGER DEFAULT 1);"},
    {"002", "add_email_index",
        "ALTER TABLE kunden ADD COLUMN email TEXT; CREATE INDEX idx_kunden_firma ON kunden(firma);"}
}

sequence m1 = migrate:apply_list("sqlite", db, migrations)
sequence m2 = migrate:apply_list("sqlite", db, migrations) -- Idempotent: 0 neue Migrationen!
sequence verlauf = migrate:status("sqlite", db)

printf(1, "1. Lauf: ok=%d, angewendet=%d | 2. Lauf (idempotent): ok=%d, angewendet=%d\n", {
    m1[migrate:RES_OK], m1[migrate:RES_APPLIED],
    m2[migrate:RES_OK], m2[migrate:RES_APPLIED]
})
for i = 1 to length(verlauf) do
    printf(1, "  Version %s (%s) | Checksum=%s | Zeit=%s\n", {
        verlauf[i][1], verlauf[i][2], verlauf[i][3], verlauf[i][4]
    })
end for
sqlite:close(db)
puts(1, "\n")


-- -----------------------------------------------------------------------------
-- 4. std/mail.e - Reiner JDK-25-SMTP-Client (STARTTLS, SMTPS & Anhänge)
-- Keine externen Bibliotheken nötig: Text-, HTML- & Multipart-Mails inkl. PDFs.
-- -----------------------------------------------------------------------------
puts(1, "--- 4. std/mail.e ---\n")
sequence smtp_cfg = mail:config(
    "smtp.beispiel.de",     -- SMTP-Host
    587,                    -- Port (587 = STARTTLS, 465 = SMTPS)
    "noreply@beispiel.de",  -- Benutzername
    "geheim",               -- Passwort (in Produktion aus env:get("SMTP_PASS"))
    "starttls",             -- TLS-Modus: "starttls" | "smtps" | "none"
    "Euphorix ERP <noreply@beispiel.de>",
    15000                   -- Timeout in ms
)

printf(1, "SMTP-Konfiguration bereit: Host=%s | Port=%d | TLS=%s\n", {
    smtp_cfg[mail:CFG_HOST], smtp_cfg[mail:CFG_PORT], smtp_cfg[mail:CFG_TLS]
})
puts(1, "Versand-Aufruf in Produktion:\n")
puts(1, "  mail:send(smtp_cfg, \"kunde@firma.de\", \"Rechnung #42\", \"Text...\",\n")
puts(1, "            {{\"html\", \"<h1>Rechnung</h1>\"}, {\"attachments\", {\"rechnung.pdf\"}}})\n")
