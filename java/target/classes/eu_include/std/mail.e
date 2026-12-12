--****
-- == E-Mail / SMTP Client mit STARTTLS, SMTPS & Anhängen (std/mail.e)
--
-- Reiner JDK-25-SMTP-Client ohne externe Abhängigkeiten:
-- * Unterstützt Plain SMTP, STARTTLS (Port 587) und implizites TLS/SMTPS (Port 465)
-- * AUTH PLAIN & AUTH LOGIN
-- * UTF-8 Subject-Encoding, Text-, HTML- und Multipart-Alternative-Mails
-- * Beliebige Dateianhänge (PDF, CSV, XLSX, Bilder etc.) per Base64-MIME
--

namespace mail

constant M_MAIL_SEND = 400

public constant
    CFG_HOST      = 1,
    CFG_PORT      = 2,
    CFG_USER      = 3,
    CFG_PASS      = 4,
    CFG_TLS       = 5,
    CFG_FROM      = 6,
    CFG_TIMEOUT   = 7

public constant
    RES_OK  = 1,
    RES_MSG = 2

--**
-- Erstellt eine SMTP-Konfiguration.
-- `tls_mode`: `"starttls"` (Standard, Port 587), `"ssl"` / `"smtps"` (Port 465) oder `"none"` (lokaler Relay).
public function config(sequence host, integer port = 587, sequence user = "",
                       sequence pass = "", sequence tls_mode = "starttls",
                       sequence default_from = "", integer timeout_ms = 15000)
    return {host, port, user, pass, tls_mode, default_from, timeout_ms}
end function

function opt_get(sequence opts, sequence key, object def_val)
    for i = 1 to length(opts) do
        if sequence(opts[i]) and length(opts[i]) >= 2 and equal(opts[i][1], key) then
            return opts[i][2]
        end if
    end for
    return def_val
end function

--**
-- Sendet eine E-Mail über den konfigurierten SMTP-Server.
-- * `to_addrs`: einzelner String (`"kunde@example.de"`) oder Liste von Empfängern.
-- * `opts`: optionale Key-Value-Liste `{{"from", ...}, {"html", ...}, {"cc", ...}, {"bcc", ...}, {"reply_to", ...}, {"attachments", {"bericht.pdf"}}}`.
--
-- Rückgabe: `{ok (1|0), message}`
public function send(sequence cfg, sequence to_addrs, sequence subject, sequence text_body, sequence opts = {})
    sequence from_addr   = opt_get(opts, "from", cfg[CFG_FROM])
    sequence html_body   = opt_get(opts, "html", "")
    sequence cc_addrs    = opt_get(opts, "cc", {})
    sequence bcc_addrs   = opt_get(opts, "bcc", {})
    sequence reply_to    = opt_get(opts, "reply_to", "")
    sequence attachments = opt_get(opts, "attachments", {})

    if length(from_addr) = 0 and length(cfg[CFG_USER]) > 0 then
        from_addr = cfg[CFG_USER]
    end if

    return machine_func(M_MAIL_SEND, {
        cfg[CFG_HOST],
        cfg[CFG_PORT],
        cfg[CFG_USER],
        cfg[CFG_PASS],
        cfg[CFG_TLS],
        cfg[CFG_TIMEOUT],
        from_addr,
        to_addrs,
        cc_addrs,
        bcc_addrs,
        reply_to,
        subject,
        text_body,
        html_body,
        attachments
    })
end function

--**
-- Kurzform für HTML-E-Mails (optional mit Plaintext-Fallback und Anhängen).
public function send_html(sequence cfg, sequence to_addrs, sequence subject,
                          sequence html_body, sequence text_fallback = "",
                          sequence attachments = {}, sequence from_addr = "")
    sequence opts = {{"html", html_body}, {"attachments", attachments}}
    if length(from_addr) > 0 then
        opts = append(opts, {"from", from_addr})
    end if
    return send(cfg, to_addrs, subject, text_fallback, opts)
end function
