package eu.machine;

import eu.Sequence;
import eu.VM;
import eu.Value;

import javax.net.ssl.SSLContext;
import javax.net.ssl.SSLSocket;
import javax.net.ssl.SSLSocketFactory;
import java.io.BufferedReader;
import java.io.BufferedWriter;
import java.io.IOException;
import java.io.InputStreamReader;
import java.io.OutputStreamWriter;
import java.net.InetSocketAddress;
import java.net.Socket;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.ZonedDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Base64;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

/**
 * Pure-JDK SMTP / STARTTLS / SMTPS Mail Client machine module (ID 400).
 * Zero external dependencies: supports plain SMTP, STARTTLS (587), implicit TLS/SMTPS (465),
 * AUTH PLAIN / AUTH LOGIN, UTF-8 MIME text/html multipart, and Base64 file attachments.
 */
public final class MailModule implements MachineModule {

    private static final int[] IDS = {400};

    @Override
    public int[] handledIds() {
        return IDS;
    }

    @Override
    public Value execute(int funcId, Value arg, VM vm, int destAbsReg) {
        if (funcId == 400) {
            return execMailSend(arg);
        }
        return Value.fromInt(0);
    }

    /**
     * Arg tuple:
     * {host, port, user, pass, tls_mode("none"|"starttls"|"ssl"), timeout_ms,
     *  from, to_list, cc_list, bcc_list, reply_to, subject, text_body, html_body, attachments}
     * Returns {ok (1|0), message}
     */
    private Value execMailSend(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 15) {
            return makeResult(0, "Ungültige Parameter für mail:send()");
        }
        Sequence s = arg.asSeq();
        String host      = s.get(0).toUtf8String().trim();
        int port         = (int) s.get(1).toIntCoerce();
        String user      = s.get(2).toUtf8String();
        String pass      = s.get(3).toUtf8String();
        String tlsMode   = s.get(4).toUtf8String().trim().toLowerCase(Locale.ROOT);
        int timeoutMs    = Math.max(1000, (int) s.get(5).toIntCoerce());
        String from      = s.get(6).toUtf8String().trim();
        List<String> to  = toStringList(s.get(7));
        List<String> cc  = toStringList(s.get(8));
        List<String> bcc = toStringList(s.get(9));
        String replyTo   = s.get(10).toUtf8String().trim();
        String subject   = s.get(11).toUtf8String();
        String textBody  = s.get(12).toUtf8String();
        String htmlBody  = s.get(13).toUtf8String();
        List<String[]> attachments = parseAttachments(s.get(14));

        if (host.isEmpty() || port <= 0) {
            return makeResult(0, "SMTP Host oder Port fehlt");
        }
        if (from.isEmpty()) {
            return makeResult(0, "Absender (from) fehlt");
        }
        List<String> allRecipients = new ArrayList<>();
        allRecipients.addAll(to);
        allRecipients.addAll(cc);
        allRecipients.addAll(bcc);
        if (allRecipients.isEmpty()) {
            return makeResult(0, "Mindestens ein Empfänger (to/cc/bcc) erforderlich");
        }

        Socket sock = null;
        try {
            if ("ssl".equals(tlsMode) || "smtps".equals(tlsMode) || "tls".equals(tlsMode)) {
                SSLSocketFactory sf = SSLContext.getDefault().getSocketFactory();
                SSLSocket ssl = (SSLSocket) sf.createSocket();
                ssl.connect(new InetSocketAddress(host, port), timeoutMs);
                ssl.setSoTimeout(timeoutMs);
                ssl.startHandshake();
                sock = ssl;
            } else {
                Socket raw = new Socket();
                raw.connect(new InetSocketAddress(host, port), timeoutMs);
                raw.setSoTimeout(timeoutMs);
                sock = raw;
            }

            BufferedReader in = new BufferedReader(new InputStreamReader(sock.getInputStream(), StandardCharsets.UTF_8));
            BufferedWriter out = new BufferedWriter(new OutputStreamWriter(sock.getOutputStream(), StandardCharsets.UTF_8));

            SmtpReply banner = readReply(in);
            if (banner.code != 220) {
                return makeResult(0, "SMTP Banner-Fehler: " + banner.raw);
            }

            SmtpReply ehlo = sendCmd(in, out, "EHLO euphorix.local");
            if (ehlo.code != 250) {
                SmtpReply helo = sendCmd(in, out, "HELO euphorix.local");
                if (helo.code != 250) {
                    return makeResult(0, "SMTP EHLO/HELO fehlgeschlagen: " + helo.raw);
                }
            }

            if ("starttls".equals(tlsMode)) {
                SmtpReply stls = sendCmd(in, out, "STARTTLS");
                if (stls.code != 220) {
                    return makeResult(0, "SMTP STARTTLS fehlgeschlagen: " + stls.raw);
                }
                SSLSocketFactory sf = SSLContext.getDefault().getSocketFactory();
                SSLSocket ssl = (SSLSocket) sf.createSocket(sock, host, port, true);
                ssl.setSoTimeout(timeoutMs);
                ssl.startHandshake();
                sock = ssl;
                in = new BufferedReader(new InputStreamReader(sock.getInputStream(), StandardCharsets.UTF_8));
                out = new BufferedWriter(new OutputStreamWriter(sock.getOutputStream(), StandardCharsets.UTF_8));
                ehlo = sendCmd(in, out, "EHLO euphorix.local");
                if (ehlo.code != 250) {
                    return makeResult(0, "SMTP EHLO nach STARTTLS fehlgeschlagen: " + ehlo.raw);
                }
            }

            if (!user.isEmpty()) {
                String authPlain = Base64.getEncoder().encodeToString(("\0" + user + "\0" + pass).getBytes(StandardCharsets.UTF_8));
                SmtpReply authRes = sendCmd(in, out, "AUTH PLAIN " + authPlain);
                if (authRes.code != 235) {
                    // Fallback to AUTH LOGIN
                    SmtpReply l1 = sendCmd(in, out, "AUTH LOGIN");
                    if (l1.code != 334) {
                        return makeResult(0, "SMTP AUTH fehlgeschlagen: " + authRes.raw);
                    }
                    SmtpReply l2 = sendCmd(in, out, Base64.getEncoder().encodeToString(user.getBytes(StandardCharsets.UTF_8)));
                    if (l2.code != 334) {
                        return makeResult(0, "SMTP AUTH LOGIN User fehlgeschlagen: " + l2.raw);
                    }
                    SmtpReply l3 = sendCmd(in, out, Base64.getEncoder().encodeToString(pass.getBytes(StandardCharsets.UTF_8)));
                    if (l3.code != 235) {
                        return makeResult(0, "SMTP AUTH LOGIN Passwort fehlgeschlagen: " + l3.raw);
                    }
                }
            }

            SmtpReply mf = sendCmd(in, out, "MAIL FROM:<" + extractEmailAddr(from) + ">");
            if (mf.code != 250) {
                return makeResult(0, "SMTP MAIL FROM abgelehnt: " + mf.raw);
            }

            for (String rcpt : allRecipients) {
                SmtpReply rt = sendCmd(in, out, "RCPT TO:<" + extractEmailAddr(rcpt) + ">");
                if (rt.code != 250 && rt.code != 251) {
                    return makeResult(0, "SMTP RCPT TO (" + rcpt + ") abgelehnt: " + rt.raw);
                }
            }

            SmtpReply dr = sendCmd(in, out, "DATA");
            if (dr.code != 354) {
                return makeResult(0, "SMTP DATA abgelehnt: " + dr.raw);
            }

            String mime = buildMimeMessage(from, to, cc, replyTo, subject, textBody, htmlBody, attachments);
            // Dot-stuffing per RFC 5321
            String[] lines = mime.split("\r?\n", -1);
            for (String line : lines) {
                if (line.startsWith(".")) {
                    out.write('.');
                }
                out.write(line);
                out.write("\r\n");
            }
            out.write(".\r\n");
            out.flush();

            SmtpReply done = readReply(in);
            if (done.code != 250) {
                return makeResult(0, "SMTP DATA-Abschluss fehlgeschlagen: " + done.raw);
            }

            try { sendCmd(in, out, "QUIT"); } catch (Exception ignored) {}
            return makeResult(1, "OK");
        } catch (Exception e) {
            return makeResult(0, e.getClass().getSimpleName() + ": " + e.getMessage());
        } finally {
            if (sock != null) {
                try { sock.close(); } catch (IOException ignored) {}
            }
        }
    }

    private record SmtpReply(int code, String raw) {}

    private static SmtpReply sendCmd(BufferedReader in, BufferedWriter out, String cmd) throws IOException {
        out.write(cmd);
        out.write("\r\n");
        out.flush();
        return readReply(in);
    }

    private static SmtpReply readReply(BufferedReader in) throws IOException {
        StringBuilder sb = new StringBuilder();
        int code = -1;
        String line;
        while ((line = in.readLine()) != null) {
            if (sb.length() > 0) sb.append('\n');
            sb.append(line);
            if (line.length() >= 3) {
                try { code = Integer.parseInt(line.substring(0, 3)); } catch (NumberFormatException ignored) {}
            }
            if (line.length() < 4 || line.charAt(3) != '-') {
                break;
            }
        }
        return new SmtpReply(code, sb.toString());
    }

    private static String buildMimeMessage(String from, List<String> to, List<String> cc, String replyTo,
                                           String subject, String textBody, String htmlBody,
                                           List<String[]> attachments) throws IOException {
        StringBuilder sb = new StringBuilder(1024);
        String msgId = "<" + UUID.randomUUID() + "@euphorix.local>";
        sb.append("Date: ").append(DateTimeFormatter.RFC_1123_DATE_TIME.format(ZonedDateTime.now())).append("\r\n");
        sb.append("Message-ID: ").append(msgId).append("\r\n");
        sb.append("From: ").append(from).append("\r\n");
        if (!to.isEmpty()) sb.append("To: ").append(String.join(", ", to)).append("\r\n");
        if (!cc.isEmpty()) sb.append("Cc: ").append(String.join(", ", cc)).append("\r\n");
        if (!replyTo.isEmpty()) sb.append("Reply-To: ").append(replyTo).append("\r\n");
        sb.append("Subject: ").append(encodeHeaderUtf8(subject)).append("\r\n");
        sb.append("MIME-Version: 1.0\r\n");
        sb.append("X-Mailer: Euphorix Mail 1.0\r\n");

        boolean hasHtml = htmlBody != null && !htmlBody.isEmpty();
        boolean hasText = textBody != null && !textBody.isEmpty();
        boolean hasAtt  = !attachments.isEmpty();

        if (!hasAtt) {
            appendBodyPart(sb, hasText ? textBody : "", hasHtml ? htmlBody : "");
        } else {
            String mixBoundary = "====EuphorixMix_" + UUID.randomUUID().toString().replace("-", "") + "====";
            sb.append("Content-Type: multipart/mixed; boundary=\"").append(mixBoundary).append("\"\r\n\r\n");
            sb.append("--").append(mixBoundary).append("\r\n");
            appendBodyPart(sb, hasText ? textBody : "", hasHtml ? htmlBody : "");
            sb.append("\r\n");

            for (String[] att : attachments) {
                Path p = Path.of(att[0]);
                String fname = (att[1] != null && !att[1].isEmpty()) ? att[1] : p.getFileName().toString();
                String ctype = (att[2] != null && !att[2].isEmpty()) ? att[2] : guessAttachmentMime(fname);
                byte[] data = Files.readAllBytes(p);
                String b64 = Base64.getMimeEncoder(76, new byte[]{'\r', '\n'}).encodeToString(data);

                sb.append("--").append(mixBoundary).append("\r\n");
                sb.append("Content-Type: ").append(ctype).append("; name=\"").append(fname).append("\"\r\n");
                sb.append("Content-Disposition: attachment; filename=\"").append(fname).append("\"\r\n");
                sb.append("Content-Transfer-Encoding: base64\r\n\r\n");
                sb.append(b64).append("\r\n");
            }
            sb.append("--").append(mixBoundary).append("--\r\n");
        }
        return sb.toString();
    }

    private static void appendBodyPart(StringBuilder sb, String textBody, String htmlBody) {
        if (!htmlBody.isEmpty() && !textBody.isEmpty()) {
            String altBoundary = "====EuphorixAlt_" + UUID.randomUUID().toString().replace("-", "") + "====";
            sb.append("Content-Type: multipart/alternative; boundary=\"").append(altBoundary).append("\"\r\n\r\n");
            sb.append("--").append(altBoundary).append("\r\n");
            sb.append("Content-Type: text/plain; charset=UTF-8\r\n");
            sb.append("Content-Transfer-Encoding: base64\r\n\r\n");
            sb.append(Base64.getMimeEncoder(76, new byte[]{'\r', '\n'}).encodeToString(textBody.getBytes(StandardCharsets.UTF_8))).append("\r\n");
            sb.append("--").append(altBoundary).append("\r\n");
            sb.append("Content-Type: text/html; charset=UTF-8\r\n");
            sb.append("Content-Transfer-Encoding: base64\r\n\r\n");
            sb.append(Base64.getMimeEncoder(76, new byte[]{'\r', '\n'}).encodeToString(htmlBody.getBytes(StandardCharsets.UTF_8))).append("\r\n");
            sb.append("--").append(altBoundary).append("--\r\n");
        } else if (!htmlBody.isEmpty()) {
            sb.append("Content-Type: text/html; charset=UTF-8\r\n");
            sb.append("Content-Transfer-Encoding: base64\r\n\r\n");
            sb.append(Base64.getMimeEncoder(76, new byte[]{'\r', '\n'}).encodeToString(htmlBody.getBytes(StandardCharsets.UTF_8))).append("\r\n");
        } else {
            sb.append("Content-Type: text/plain; charset=UTF-8\r\n");
            sb.append("Content-Transfer-Encoding: base64\r\n\r\n");
            sb.append(Base64.getMimeEncoder(76, new byte[]{'\r', '\n'}).encodeToString(textBody.getBytes(StandardCharsets.UTF_8))).append("\r\n");
        }
    }

    private static String encodeHeaderUtf8(String s) {
        if (s == null) return "";
        boolean ascii = true;
        for (int i = 0; i < s.length(); i++) {
            if (s.charAt(i) > 127 || s.charAt(i) < 32) { ascii = false; break; }
        }
        if (ascii) return s;
        return "=?UTF-8?B?" + Base64.getEncoder().encodeToString(s.getBytes(StandardCharsets.UTF_8)) + "?=";
    }

    private static String extractEmailAddr(String raw) {
        int lt = raw.indexOf('<');
        int gt = raw.indexOf('>');
        if (lt >= 0 && gt > lt) {
            return raw.substring(lt + 1, gt).trim();
        }
        return raw.trim();
    }

    private static String guessAttachmentMime(String fname) {
        String low = fname.toLowerCase(Locale.ROOT);
        if (low.endsWith(".pdf")) return "application/pdf";
        if (low.endsWith(".txt")) return "text/plain; charset=utf-8";
        if (low.endsWith(".csv")) return "text/csv; charset=utf-8";
        if (low.endsWith(".json")) return "application/json; charset=utf-8";
        if (low.endsWith(".xml")) return "application/xml; charset=utf-8";
        if (low.endsWith(".png")) return "image/png";
        if (low.endsWith(".jpg") || low.endsWith(".jpeg")) return "image/jpeg";
        if (low.endsWith(".zip")) return "application/zip";
        if (low.endsWith(".xlsx")) return "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";
        return "application/octet-stream";
    }

    private static List<String> toStringList(Value v) {
        List<String> out = new ArrayList<>();
        if (v == null || !v.isSeq()) return out;
        Sequence seq = v.asSeq();
        if (seq.isEmpty()) return out;
        // Single string vs sequence of strings
        if (seq.get(0).isAtom()) {
            String s = v.toUtf8String().trim();
            if (!s.isEmpty()) out.add(s);
        } else {
            for (int i = 0; i < seq.size(); i++) {
                String s = seq.get(i).toUtf8String().trim();
                if (!s.isEmpty()) out.add(s);
            }
        }
        return out;
    }

    private static List<String[]> parseAttachments(Value v) {
        List<String[]> out = new ArrayList<>();
        if (v == null || !v.isSeq()) return out;
        Sequence seq = v.asSeq();
        for (int i = 0; i < seq.size(); i++) {
            Value item = seq.get(i);
            if (!item.isSeq() || item.asSeq().isEmpty()) continue;
            if (item.asSeq().get(0).isAtom()) {
                out.add(new String[]{item.toUtf8String(), "", ""});
            } else {
                Sequence pair = item.asSeq();
                String path = pair.get(0).toUtf8String();
                String name = pair.size() >= 2 ? pair.get(1).toUtf8String() : "";
                String mime = pair.size() >= 3 ? pair.get(2).toUtf8String() : "";
                out.add(new String[]{path, name, mime});
            }
        }
        return out;
    }

    private static Value makeResult(int ok, String msg) {
        Sequence res = new Sequence(2);
        res.add(Value.fromInt(ok));
        res.add(Value.fromString(msg != null ? msg : ""));
        return Value.fromSeq(res);
    }
}
