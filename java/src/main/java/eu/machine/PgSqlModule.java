package eu.machine;

import eu.Sequence;
import eu.VM;
import eu.Value;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.ServerSocket;
import java.net.Socket;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.SQLWarning;
import java.sql.Statement;
import java.sql.Types;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Properties;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicLong;

/**
 * PostgreSQL JDBC + native Wire Protocol v3 + Embedded PostgreSQL machine module
 * (IDs 250..255, 401..408).
 */
public final class PgSqlModule implements MachineModule {

    private static final int[] IDS = {250, 251, 252, 253, 254, 255, 401, 402, 403, 404, 405, 406, 407, 408};

    static {
        try {
            Class.forName("org.postgresql.Driver");
        } catch (ClassNotFoundException ignored) {}
    }

    private static final class PgConnInstance {
        Connection jdbcConn;
        Socket wireSocket;
        InputStream wireIn;
        OutputStream wireOut;
        int serverVer = 160000;
        long lastAffectedRows = 0;
        final List<String> lastNotices = new ArrayList<>();

        boolean isValid() {
            return jdbcConn != null || wireSocket != null;
        }

        void closeQuietly() {
            if (jdbcConn != null) {
                try { jdbcConn.close(); } catch (SQLException ignored) {}
                jdbcConn = null;
            }
            if (wireSocket != null) {
                try {
                    wireOut.write(new byte[]{'X', 0, 0, 0, 4});
                    wireOut.flush();
                } catch (IOException ignored) {}
                try { wireSocket.close(); } catch (IOException ignored) {}
                wireSocket = null;
            }
        }
    }

    private static final class PgPoolInstance {
        final String connStr;
        final int maxSize;
        final java.util.concurrent.BlockingQueue<Long> idle = new java.util.concurrent.LinkedBlockingQueue<>();
        final java.util.concurrent.atomic.AtomicInteger totalCreated = new java.util.concurrent.atomic.AtomicInteger(0);
        volatile boolean closed = false;

        PgPoolInstance(String connStr, int maxSize) {
            this.connStr = connStr;
            this.maxSize = Math.max(1, maxSize);
        }
    }

    private static final class EmbeddedPgServer {
        final long id;
        final Path binDir;
        final Path dataDir;
        final int port;
        final String user;
        final String dbName;
        final String conninfo;
        volatile boolean running;

        EmbeddedPgServer(long id, Path binDir, Path dataDir, int port, String user, String dbName) {
            this.id = id;
            this.binDir = binDir;
            this.dataDir = dataDir;
            this.port = port;
            this.user = user;
            this.dbName = dbName;
            this.conninfo = String.format("postgresql://%s@127.0.0.1:%d/%s", user, port, dbName);
            this.running = true;
        }
    }

    private static final Map<Long, EmbeddedPgServer> embeddedById = new ConcurrentHashMap<>();
    private static final Map<String, EmbeddedPgServer> embeddedByDir = new ConcurrentHashMap<>();
    private static final AtomicLong nextEmbeddedId = new AtomicLong(1);
    private static final AtomicBoolean shutdownHookRegistered = new AtomicBoolean(false);

    private final Map<Long, PgConnInstance> pgDbs = new ConcurrentHashMap<>();
    private final Map<Long, PgPoolInstance> pgPools = new ConcurrentHashMap<>();
    private final AtomicLong nextPgId = new AtomicLong(1);
    private final AtomicLong nextPoolId = new AtomicLong(1);
    private volatile String lastPgError = "";

    @Override
    public int[] handledIds() {
        return IDS;
    }

    @Override
    public Value execute(int funcId, Value arg, VM vm, int destAbsReg) {
        return switch (funcId) {
            case 250 -> execPgOpen(arg);
            case 251 -> execPgClose(arg);
            case 252 -> execPgCall(arg, false);
            case 253 -> execPgCall(arg, true);
            case 254 -> execPgInfo(arg);
            case 255 -> execPgEscape(arg);
            case 401 -> execPgPoolOpen(arg);
            case 402 -> execPgPoolAcquire(arg);
            case 403 -> execPgPoolRelease(arg);
            case 404 -> execPgPoolClose(arg);
            case 405 -> execPgEmbeddedStart(arg);
            case 406 -> execPgEmbeddedStop(arg);
            case 407 -> execPgEmbeddedInfo(arg);
            case 408 -> execPgNotices(arg);
            default -> Value.fromInt(0);
        };
    }

    private Value execPgPoolOpen(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 1) return Value.fromInt(0);
        String connStr = arg.asSeq().get(0).toUtf8String();
        int maxSize = (arg.asSeq().size() >= 2) ? (int) arg.asSeq().get(1).toIntCoerce() : 10;
        long poolId = nextPoolId.getAndIncrement();
        pgPools.put(poolId, new PgPoolInstance(connStr, maxSize));
        return Value.fromInt(poolId);
    }

    private Value execPgPoolAcquire(Value arg) {
        long poolId = arg.isSeq() && arg.asSeq().size() >= 1 ? arg.asSeq().get(0).toIntCoerce() : arg.toIntCoerce();
        long timeoutMs = arg.isSeq() && arg.asSeq().size() >= 2 ? arg.asSeq().get(1).toIntCoerce() : 5000L;
        PgPoolInstance pool = pgPools.get(poolId);
        if (pool == null || pool.closed) {
            lastPgError = "Invalid or closed PostgreSQL pool";
            return Value.fromInt(0);
        }
        // Try idle connection first (validate JDBC liveness)
        Long idleId;
        while ((idleId = pool.idle.poll()) != null) {
            PgConnInstance inst = pgDbs.get(idleId);
            if (inst != null && inst.isValid()) {
                try {
                    if (inst.jdbcConn == null || inst.jdbcConn.isValid(2)) {
                        return Value.fromInt(idleId);
                    }
                } catch (SQLException ignored) {}
                pgDbs.remove(idleId);
                inst.closeQuietly();
            }
            pool.totalCreated.decrementAndGet();
        }
        // Create new connection if under maxSize
        if (pool.totalCreated.incrementAndGet() <= pool.maxSize) {
            Value opened = execPgOpen(Value.fromString(pool.connStr));
            if (opened.toIntCoerce() > 0) {
                return opened;
            }
            pool.totalCreated.decrementAndGet();
            return Value.fromInt(0);
        }
        pool.totalCreated.decrementAndGet();
        // Wait for an idle connection to be returned
        try {
            Long waited = pool.idle.poll(Math.max(100L, timeoutMs), java.util.concurrent.TimeUnit.MILLISECONDS);
            return Value.fromInt(waited != null ? waited : 0);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            return Value.fromInt(0);
        }
    }

    private Value execPgPoolRelease(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 2) return Value.fromInt(0);
        long poolId = arg.asSeq().get(0).toIntCoerce();
        long connId = arg.asSeq().get(1).toIntCoerce();
        PgPoolInstance pool = pgPools.get(poolId);
        PgConnInstance inst = pgDbs.get(connId);
        if (pool == null || pool.closed || inst == null || !inst.isValid()) {
            if (inst != null) {
                pgDbs.remove(connId);
                inst.closeQuietly();
            }
            return Value.fromInt(0);
        }
        pool.idle.offer(connId);
        return Value.fromInt(1);
    }

    private Value execPgPoolClose(Value arg) {
        long poolId = arg.toIntCoerce();
        PgPoolInstance pool = pgPools.remove(poolId);
        if (pool == null) return Value.fromInt(0);
        pool.closed = true;
        Long id;
        while ((id = pool.idle.poll()) != null) {
            PgConnInstance inst = pgDbs.remove(id);
            if (inst != null) inst.closeQuietly();
        }
        return Value.fromInt(1);
    }

    private static final class PgConnParams {
        String host = "127.0.0.1";
        int port = 5432;
        String user = "postgres";
        String pass = "";
        String dbname = "postgres";
    }

    private static PgConnParams parsePgConninfo(String conninfo) {
        PgConnParams p = new PgConnParams();
        if (conninfo.startsWith("postgresql://") || conninfo.startsWith("postgres://")) {
            int schemeEnd = conninfo.indexOf("://") + 3;
            String rest = conninfo.substring(schemeEnd);
            int slash = rest.indexOf('/');
            String authHost = (slash >= 0) ? rest.substring(0, slash) : rest;
            if (slash >= 0 && slash + 1 < rest.length()) {
                String dbPart = rest.substring(slash + 1);
                int q = dbPart.indexOf('?');
                p.dbname = (q >= 0) ? dbPart.substring(0, q) : dbPart;
            }
            int at = authHost.indexOf('@');
            String hostPort = (at >= 0) ? authHost.substring(at + 1) : authHost;
            if (at >= 0) {
                String up = authHost.substring(0, at);
                int col = up.indexOf(':');
                if (col >= 0) {
                    p.user = up.substring(0, col);
                    p.pass = up.substring(col + 1);
                } else {
                    p.user = up;
                }
            }
            int pcol = hostPort.indexOf(':');
            if (pcol >= 0) {
                p.host = hostPort.substring(0, pcol);
                try { p.port = Integer.parseInt(hostPort.substring(pcol + 1)); } catch (NumberFormatException ignored) {}
            } else if (!hostPort.isEmpty()) {
                p.host = hostPort;
            }
            return p;
        }

        int pos = 0;
        int n = conninfo.length();
        while (pos < n) {
            while (pos < n && Character.isWhitespace(conninfo.charAt(pos))) pos++;
            if (pos >= n) break;
            int eq = conninfo.indexOf('=', pos);
            if (eq < 0) break;
            String key = conninfo.substring(pos, eq).trim();
            pos = eq + 1;
            StringBuilder val = new StringBuilder();
            if (pos < n && conninfo.charAt(pos) == '\'') {
                pos++;
                while (pos < n && conninfo.charAt(pos) != '\'') {
                    val.append(conninfo.charAt(pos++));
                }
                if (pos < n) pos++;
            } else {
                while (pos < n && !Character.isWhitespace(conninfo.charAt(pos))) {
                    val.append(conninfo.charAt(pos++));
                }
            }
            String v = val.toString();
            switch (key) {
                case "host", "hostaddr" -> p.host = v;
                case "port" -> { try { p.port = Integer.parseInt(v); } catch (NumberFormatException ignored) {} }
                case "user" -> p.user = v;
                case "password" -> p.pass = v;
                case "dbname" -> p.dbname = v;
            }
        }
        return p;
    }

    private static String translatePgPlaceholders(String sql) {
        StringBuilder out = new StringBuilder(sql.length() + 16);
        boolean inSQuote = false;
        boolean inDQuote = false;
        int paramIdx = 1;
        for (int i = 0; i < sql.length(); i++) {
            char c = sql.charAt(i);
            if (c == '\'' && !inDQuote) {
                inSQuote = !inSQuote;
                out.append(c);
            } else if (c == '"' && !inSQuote) {
                inDQuote = !inDQuote;
                out.append(c);
            } else if (c == '?' && !inSQuote && !inDQuote) {
                out.append('$').append(paramIdx++);
            } else {
                out.append(c);
            }
        }
        return out.toString();
    }

    private static String pgEscapeSqlLiteral(String sv) {
        StringBuilder out = new StringBuilder(sv.length() + 4);
        out.append('\'');
        for (int i = 0; i < sv.length(); i++) {
            char c = sv.charAt(i);
            if (c == '\'') out.append("''");
            else out.append(c);
        }
        out.append('\'');
        return out.toString();
    }

    private static String pgEscapeSqlIdent(String sv) {
        StringBuilder out = new StringBuilder(sv.length() + 4);
        out.append('"');
        for (int i = 0; i < sv.length(); i++) {
            char c = sv.charAt(i);
            if (c == '"') out.append("\"\"");
            else out.append(c);
        }
        out.append('"');
        return out.toString();
    }

    private static String substitutePgParamsForWire(String rawSql, Sequence params) {
        if (params == null || params.size() == 0) {
            return rawSql;
        }
        String sql = translatePgPlaceholders(rawSql);
        String[] rendered = new String[params.size()];
        for (int i = 0; i < params.size(); i++) {
            Value pv = params.get(i);
            if (pv.isInt()) {
                rendered[i] = Long.toString(pv.asInt());
            } else if (pv.isF64()) {
                rendered[i] = Double.toString(pv.asF64());
            } else if (pv.isSeq()) {
                Sequence ps = pv.asSeq();
                if ((ps.size() == 1 && ps.get(0).isInt() && ps.get(0).asInt() == 0) ||
                    (ps.size() == 2 && ps.get(0).isInt() && ps.get(0).asInt() == JsonModule.JSON_TAG_NULL)) {
                    rendered[i] = "NULL";
                } else if (ps.size() == 2 && ps.get(0).isInt() && ps.get(0).asInt() == JsonModule.JSON_TAG_STRING) {
                    rendered[i] = pgEscapeSqlLiteral(ps.get(1).toUtf8String());
                } else {
                    rendered[i] = pgEscapeSqlLiteral(pv.toUtf8String());
                }
            } else {
                rendered[i] = "NULL";
            }
        }

        StringBuilder out = new StringBuilder(sql.length() + 32);
        boolean inSQuote = false;
        boolean inDQuote = false;
        for (int i = 0; i < sql.length(); i++) {
            char c = sql.charAt(i);
            if (c == '\'' && !inDQuote) {
                inSQuote = !inSQuote;
                out.append(c);
            } else if (c == '"' && !inSQuote) {
                inDQuote = !inDQuote;
                out.append(c);
            } else if (c == '$' && !inSQuote && !inDQuote && i + 1 < sql.length() && Character.isDigit(sql.charAt(i + 1))) {
                int j = i + 1;
                int idx = 0;
                while (j < sql.length() && Character.isDigit(sql.charAt(j))) {
                    idx = idx * 10 + (sql.charAt(j) - '0');
                    j++;
                }
                if (idx >= 1 && idx <= rendered.length) {
                    out.append(rendered[idx - 1]);
                    i = j - 1;
                } else {
                    out.append(c);
                }
            } else {
                out.append(c);
            }
        }
        return out.toString();
    }

    private static void writeBe32(ByteArrayOutputStream bos, int v) {
        bos.write((v >>> 24) & 0xFF);
        bos.write((v >>> 16) & 0xFF);
        bos.write((v >>> 8) & 0xFF);
        bos.write(v & 0xFF);
    }

    private static int readBe32(byte[] b, int off) {
        return ((b[off] & 0xFF) << 24)
             | ((b[off + 1] & 0xFF) << 16)
             | ((b[off + 2] & 0xFF) << 8)
             | (b[off + 3] & 0xFF);
    }

    private static int readBe16(byte[] b, int off) {
        return ((b[off] & 0xFF) << 8) | (b[off + 1] & 0xFF);
    }

    private static boolean readExact(InputStream in, byte[] buf, int len) throws IOException {
        int got = 0;
        while (got < len) {
            int n = in.read(buf, got, len - got);
            if (n <= 0) return false;
            got += n;
        }
        return true;
    }

    private Value execPgOpen(Value arg) {
        String conninfo = arg.isSeq() ? arg.toUtf8String() : "";
        PgConnParams cp = parsePgConninfo(conninfo);
        PgConnInstance inst = new PgConnInstance();

        // Try v3 Wire Protocol first (supports mock server in 06_postgresql_datenbank.ex and trust/cleartext auth),
        // and transparently upgrade to PgJDBC (org.postgresql.Driver) if SCRAM-SHA-256 / MD5 / TLS is requested!
        boolean tryJdbcFallback = conninfo.startsWith("jdbc:postgresql:");
        if (!tryJdbcFallback) {
            try {
                Socket sock = new Socket(InetAddress.getByName(cp.host), cp.port);
                sock.setSoTimeout(10000);
                InputStream in = sock.getInputStream();
                OutputStream out = sock.getOutputStream();

                ByteArrayOutputStream body = new ByteArrayOutputStream(128);
                writeBe32(body, 196608); // v3.0
                body.write("user\0".getBytes(StandardCharsets.UTF_8));
                body.write(cp.user.getBytes(StandardCharsets.UTF_8));
                body.write(0);
                body.write("database\0".getBytes(StandardCharsets.UTF_8));
                body.write(cp.dbname.getBytes(StandardCharsets.UTF_8));
                body.write(0);
                body.write("client_encoding\0UTF8\0".getBytes(StandardCharsets.UTF_8));
                body.write(0);

                byte[] bodyBytes = body.toByteArray();
                ByteArrayOutputStream pkt = new ByteArrayOutputStream(bodyBytes.length + 4);
                writeBe32(pkt, bodyBytes.length + 4);
                pkt.write(bodyBytes);
                out.write(pkt.toByteArray());
                out.flush();

                byte[] hdr = new byte[5];
                for (;;) {
                    if (!readExact(in, hdr, 5)) {
                        sock.close();
                        lastPgError = "PostgreSQL Server hat die Verbindung während des Handshakes geschlossen";
                        return Value.fromInt(0);
                    }
                    char type = (char) (hdr[0] & 0xFF);
                    int msgLen = readBe32(hdr, 1);
                    byte[] payload = new byte[Math.max(0, msgLen - 4)];
                    if (payload.length > 0 && !readExact(in, payload, payload.length)) {
                        sock.close();
                        lastPgError = "Unvollständige Antwort vom PostgreSQL Server";
                        return Value.fromInt(0);
                    }
                    if (type == 'R') {
                        int authCode = (payload.length >= 4) ? readBe32(payload, 0) : 99;
                        if (authCode == 0) {
                            continue;
                        } else if (authCode == 3) {
                            byte[] pwBytes = cp.pass.getBytes(StandardCharsets.UTF_8);
                            ByteArrayOutputStream pwPkt = new ByteArrayOutputStream(pwBytes.length + 6);
                            pwPkt.write('p');
                            writeBe32(pwPkt, 4 + pwBytes.length + 1);
                            pwPkt.write(pwBytes);
                            pwPkt.write(0);
                            out.write(pwPkt.toByteArray());
                            out.flush();
                        } else {
                            // SCRAM-SHA-256 (10) or MD5 (5) -> use PostgreSQL JDBC driver!
                            sock.close();
                            tryJdbcFallback = true;
                            break;
                        }
                    } else if (type == 'S') {
                        int z1 = 0;
                        while (z1 < payload.length && payload[z1] != 0) z1++;
                        if (z1 + 1 < payload.length) {
                            String pkey = new String(payload, 0, z1, StandardCharsets.UTF_8);
                            int z2 = z1 + 1;
                            while (z2 < payload.length && payload[z2] != 0) z2++;
                            String pval = new String(payload, z1 + 1, z2 - (z1 + 1), StandardCharsets.UTF_8).trim();
                            if ("server_version_num".equals(pkey)) {
                                try { inst.serverVer = Integer.parseInt(pval); } catch (NumberFormatException ignored) {}
                            } else if ("server_version".equals(pkey)) {
                                String[] vparts = pval.split("[^0-9]+");
                                if (vparts.length >= 1 && !vparts[0].isEmpty()) {
                                    try {
                                        int maj = Integer.parseInt(vparts[0]);
                                        int min = (vparts.length >= 2 && !vparts[1].isEmpty()) ? Integer.parseInt(vparts[1]) : 0;
                                        inst.serverVer = maj * 10000 + min;
                                    } catch (NumberFormatException ignored) {}
                                }
                            }
                        }
                    } else if (type == 'E') {
                        sock.close();
                        lastPgError = extractPgErrorMessage(payload);
                        return Value.fromInt(0);
                    } else if (type == 'Z') {
                        inst.wireSocket = sock;
                        inst.wireIn = in;
                        inst.wireOut = out;
                        lastPgError = "";
                        long dbId = nextPgId.getAndIncrement();
                        pgDbs.put(dbId, inst);
                        return Value.fromInt(dbId);
                    }
                }
            } catch (IOException e) {
                lastPgError = e.getMessage() != null ? e.getMessage() : "PostgreSQL Verbindungsfehler";
                return Value.fromInt(0);
            }
        }

        if (tryJdbcFallback) {
            try {
                String jdbcUrl = conninfo.startsWith("jdbc:postgresql:")
                    ? conninfo
                    : String.format("jdbc:postgresql://%s:%d/%s", cp.host, cp.port, cp.dbname);
                Properties props = new Properties();
                props.setProperty("user", cp.user);
                props.setProperty("password", cp.pass);
                props.setProperty("preferQueryMode", "simple");
                Connection conn = DriverManager.getConnection(jdbcUrl, props);
                inst.jdbcConn = conn;
                lastPgError = "";
                long dbId = nextPgId.getAndIncrement();
                pgDbs.put(dbId, inst);
                return Value.fromInt(dbId);
            } catch (SQLException e) {
                lastPgError = e.getMessage() != null ? e.getMessage() : "PostgreSQL JDBC Verbindungsfehler";
                return Value.fromInt(0);
            }
        }
        return Value.fromInt(0);
    }

    private static String extractPgErrorMessage(byte[] payload) {
        String code = null;
        String msg = null;
        String where = null;
        int pos = 0;
        while (pos < payload.length && payload[pos] != 0) {
            char ftype = (char) (payload[pos++] & 0xFF);
            int end = pos;
            while (end < payload.length && payload[end] != 0) end++;
            String val = new String(payload, pos, end - pos, StandardCharsets.UTF_8);
            if (ftype == 'C') code = val;
            else if (ftype == 'M') msg = val;
            else if (ftype == 'W') where = val;
            pos = end + 1;
        }
        if (msg == null) return "PostgreSQL SQL-Fehler";
        StringBuilder sb = new StringBuilder();
        if (code != null && !code.isEmpty()) sb.append(code).append(": ");
        sb.append(msg);
        if (where != null && !where.isEmpty()) sb.append(" [").append(where).append("]");
        return sb.toString();
    }

    private static String extractPgNoticeMessage(byte[] payload) {
        int pos = 0;
        while (pos < payload.length && payload[pos] != 0) {
            char ftype = (char) (payload[pos++] & 0xFF);
            int end = pos;
            while (end < payload.length && payload[end] != 0) end++;
            if (ftype == 'M') {
                return new String(payload, pos, end - pos, StandardCharsets.UTF_8);
            }
            pos = end + 1;
        }
        return null;
    }

    private Value execPgClose(Value arg) {
        long dbId = (arg.isSeq() && arg.asSeq().size() > 0)
            ? arg.asSeq().get(0).toIntCoerce()
            : arg.toIntCoerce();
        PgConnInstance inst = pgDbs.remove(dbId);
        if (inst != null) {
            inst.closeQuietly();
            return Value.fromInt(1);
        }
        return Value.fromInt(0);
    }

    private Value makePgError(boolean isQuery, String msg) {
        lastPgError = msg != null ? msg : "PostgreSQL Error";
        if (isQuery) {
            Sequence r = new Sequence(3);
            r.setElement(0, Value.fromInt(0));
            r.setElement(1, Value.fromString(lastPgError));
            r.setElement(2, Value.emptySeq());
            return Value.fromSeq(r);
        }
        return Value.fromInt(0);
    }

    private Value execPgCall(Value arg, boolean isQuery) {
        if (!arg.isSeq() || arg.asSeq().size() < 2) {
            return makePgError(isQuery, "Ungültige Argumente für PostgreSQL-Aufruf");
        }
        Sequence s = arg.asSeq();
        long dbId = s.get(0).toIntCoerce();
        String rawSql = s.get(1).toUtf8String();
        Sequence params = (s.size() >= 3 && s.get(2).isSeq()) ? s.get(2).asSeq() : null;

        PgConnInstance inst = pgDbs.get(dbId);
        if (inst == null || !inst.isValid()) {
            return makePgError(isQuery, "Ungültiges PostgreSQL Datenbank-Handle");
        }

        String finalSql = substitutePgParamsForWire(rawSql, params);
        if (inst.wireSocket != null) {
            return execPgWireQuery(inst, finalSql, isQuery);
        }

        // PgJDBC execution path
        inst.lastNotices.clear();
        try (Statement st = inst.jdbcConn.createStatement()) {
            boolean hasRs = st.execute(finalSql);
            for (SQLWarning w = st.getWarnings(); w != null; w = w.getNextWarning()) {
                if (w.getMessage() != null) inst.lastNotices.add(w.getMessage());
            }
            int updateCnt = st.getUpdateCount();
            inst.lastAffectedRows = Math.max(0, updateCnt);
            lastPgError = "";
            if (!isQuery) {
                return Value.fromInt(1);
            }
            if (!hasRs) {
                Sequence outSeq = new Sequence(3);
                outSeq.setElement(0, Value.fromInt(1));
                outSeq.setElement(1, Value.emptySeq());
                outSeq.setElement(2, Value.emptySeq());
                return Value.fromSeq(outSeq);
            }
            try (ResultSet rs = st.getResultSet()) {
                ResultSetMetaData meta = rs.getMetaData();
                int ncols = meta.getColumnCount();
                Sequence colNames = new Sequence(ncols);
                for (int c = 1; c <= ncols; c++) {
                    colNames.setElement(c - 1, Value.fromString(meta.getColumnLabel(c)));
                }
                Sequence rows = new Sequence();
                while (rs.next()) {
                    Sequence row = new Sequence(ncols);
                    for (int c = 1; c <= ncols; c++) {
                        Object obj = rs.getObject(c);
                        Value cell;
                        if (obj == null) {
                            Sequence nullTag = new Sequence(2);
                            nullTag.setElement(0, Value.fromInt(JsonModule.JSON_TAG_NULL));
                            nullTag.setElement(1, Value.fromInt(0));
                            cell = Value.fromSeq(nullTag);
                        } else if (obj instanceof Boolean b) {
                            cell = Value.fromInt(b ? 1 : 0);
                        } else if (obj instanceof Integer || obj instanceof Long || obj instanceof Short) {
                            cell = Value.fromInt(((Number) obj).longValue());
                        } else if (obj instanceof Number num) {
                            cell = Value.fromF64(num.doubleValue());
                        } else {
                            cell = Value.fromString(obj.toString());
                        }
                        row.setElement(c - 1, cell);
                    }
                    rows.addElement(Value.fromSeq(row));
                }
                Sequence outSeq = new Sequence(3);
                outSeq.setElement(0, Value.fromInt(1));
                outSeq.setElement(1, Value.fromSeq(colNames));
                outSeq.setElement(2, Value.fromSeq(rows));
                return Value.fromSeq(outSeq);
            }
        } catch (SQLException e) {
            return makePgError(isQuery, e.getMessage());
        }
    }

    private Value execPgWireQuery(PgConnInstance inst, String sql, boolean isQuery) {
        try {
            byte[] sqlBytes = sql.getBytes(StandardCharsets.UTF_8);
            ByteArrayOutputStream qpkt = new ByteArrayOutputStream(sqlBytes.length + 6);
            qpkt.write('Q');
            writeBe32(qpkt, 4 + sqlBytes.length + 1);
            qpkt.write(sqlBytes);
            qpkt.write(0);
            inst.wireOut.write(qpkt.toByteArray());
            inst.wireOut.flush();

            Sequence outCols = new Sequence();
            Sequence outRows = new Sequence();
            long affected = 0;
            List<Integer> colOids = new ArrayList<>();
            boolean hadError = false;
            String errMsg = "";
            byte[] hdr = new byte[5];
            inst.lastNotices.clear();

            for (;;) {
                if (!readExact(inst.wireIn, hdr, 5)) {
                    return makePgError(isQuery, "Verbindungsabbruch beim Lesen der PostgreSQL-Antwort");
                }
                char type = (char) (hdr[0] & 0xFF);
                int msgLen = readBe32(hdr, 1);
                byte[] payload = new byte[Math.max(0, msgLen - 4)];
                if (payload.length > 0 && !readExact(inst.wireIn, payload, payload.length)) {
                    return makePgError(isQuery, "Unvollständiges Antwortpaket vom PostgreSQL Server");
                }

                if (type == 'T') {
                    if (payload.length >= 2) {
                        int ncols = readBe16(payload, 0);
                        outCols = new Sequence();
                        colOids.clear();
                        int pos = 2;
                        for (int c = 0; c < ncols && pos < payload.length; c++) {
                            int end = pos;
                            while (end < payload.length && payload[end] != 0) end++;
                            if (end >= payload.length) break;
                            String cname = new String(payload, pos, end - pos, StandardCharsets.UTF_8);
                            pos = end + 1;
                            int oid = 25;
                            if (pos + 18 <= payload.length) {
                                oid = readBe32(payload, pos + 6);
                                pos += 18;
                            }
                            outCols.addElement(Value.fromString(cname));
                            colOids.add(oid);
                        }
                    }
                } else if (type == 'D') {
                    if (payload.length >= 2) {
                        int ncols = readBe16(payload, 0);
                        Sequence row = new Sequence(ncols);
                        int pos = 2;
                        for (int c = 0; c < ncols; c++) {
                            if (pos + 4 > payload.length) break;
                            int clen = readBe32(payload, pos);
                            pos += 4;
                            if (clen < 0) {
                                Sequence nullTag = new Sequence(2);
                                nullTag.setElement(0, Value.fromInt(JsonModule.JSON_TAG_NULL));
                                nullTag.setElement(1, Value.fromInt(0));
                                row.setElement(c, Value.fromSeq(nullTag));
                            } else {
                                byte[] valBytes = new byte[0];
                                if (pos + clen <= payload.length) {
                                    valBytes = Arrays.copyOfRange(payload, pos, pos + clen);
                                    pos += clen;
                                }
                                String valStr = new String(valBytes, StandardCharsets.UTF_8);
                                int oid = (c < colOids.size()) ? colOids.get(c) : 25;
                                if (oid == 16) {
                                    boolean b = !valStr.isEmpty() && (valStr.charAt(0) == 't' || valStr.charAt(0) == '1');
                                    row.setElement(c, Value.fromInt(b ? 1 : 0));
                                } else if (oid == 20 || oid == 21 || oid == 23 || oid == 26) {
                                    long iv = 0;
                                    try { iv = Long.parseLong(valStr.trim()); } catch (NumberFormatException ignored) {}
                                    row.setElement(c, Value.fromInt(iv));
                                } else if (oid == 700 || oid == 701 || oid == 1700) {
                                    double dv = 0.0;
                                    try { dv = Double.parseDouble(valStr.trim()); } catch (NumberFormatException ignored) {}
                                    row.setElement(c, Value.fromF64(dv));
                                } else {
                                    row.setElement(c, Value.fromRawBytes(valBytes));
                                }
                            }
                        }
                        outRows.addElement(Value.fromSeq(row));
                    }
                } else if (type == 'C') {
                    int end = 0;
                    while (end < payload.length && payload[end] != 0) end++;
                    String tag = new String(payload, 0, end, StandardCharsets.UTF_8);
                    int lastSp = tag.lastIndexOf(' ');
                    if (lastSp >= 0 && lastSp + 1 < tag.length() && Character.isDigit(tag.charAt(lastSp + 1))) {
                        try { affected = Long.parseLong(tag.substring(lastSp + 1).trim()); } catch (NumberFormatException ignored) {}
                    }
                } else if (type == 'N') {
                    String nmsg = extractPgNoticeMessage(payload);
                    if (nmsg != null) inst.lastNotices.add(nmsg);
                } else if (type == 'E') {
                    hadError = true;
                    errMsg = extractPgErrorMessage(payload);
                } else if (type == 'Z') {
                    break;
                }
            }

            if (hadError) {
                return makePgError(isQuery, errMsg);
            }
            inst.lastAffectedRows = affected;
            lastPgError = "";
            if (!isQuery) {
                return Value.fromInt(1);
            }
            Sequence outSeq = new Sequence(3);
            outSeq.setElement(0, Value.fromInt(1));
            outSeq.setElement(1, Value.fromSeq(outCols));
            outSeq.setElement(2, Value.fromSeq(outRows));
            return Value.fromSeq(outSeq);
        } catch (IOException e) {
            return makePgError(isQuery, e.getMessage());
        }
    }

    private Value execPgInfo(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 2) {
            return Value.fromInt(0);
        }
        long dbId = arg.asSeq().get(0).toIntCoerce();
        long kind = arg.asSeq().get(1).toIntCoerce();
        if (kind == 4) {
            return Value.fromInt(1);
        }
        if (kind == 3) {
            return Value.fromString(lastPgError);
        }
        PgConnInstance inst = pgDbs.get(dbId);
        if (inst == null || !inst.isValid()) {
            return Value.fromInt(-1);
        }
        if (kind == 1) {
            return Value.fromInt(inst.lastAffectedRows);
        } else if (kind == 2) {
            return Value.fromInt(inst.serverVer);
        }
        return Value.fromInt(0);
    }

    private Value execPgEscape(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 3) {
            return Value.emptySeq();
        }
        String txt = arg.asSeq().get(1).toUtf8String();
        boolean isIdent = (arg.asSeq().get(2).toIntCoerce() != 0);
        return Value.fromString(isIdent ? pgEscapeSqlIdent(txt) : pgEscapeSqlLiteral(txt));
    }

    // =========================================================================
    // Embedded PostgreSQL Manager (permanent data directory, Linux + Windows + macOS)
    // =========================================================================

    private static boolean isWindows() {
        return System.getProperty("os.name", "").toLowerCase(Locale.ROOT).contains("win");
    }

    private static String platformSubdir() {
        String os = System.getProperty("os.name", "").toLowerCase(Locale.ROOT);
        String arch = System.getProperty("os.arch", "").toLowerCase(Locale.ROOT);
        String osTag = os.contains("win") ? "windows" : (os.contains("mac") || os.contains("darwin") ? "macos" : "linux");
        String archTag = (arch.contains("aarch64") || arch.contains("arm64")) ? "arm64" : "x64";
        return osTag + "-" + archTag;
    }

    private static String pgExeName(String base) {
        return isWindows() ? base + ".exe" : base;
    }

    private static boolean hasPgBinaries(Path dir) {
        if (dir == null || !Files.isDirectory(dir)) return false;
        return Files.exists(dir.resolve(pgExeName("pg_ctl")))
            && Files.exists(dir.resolve(pgExeName("initdb")))
            && Files.exists(dir.resolve(pgExeName("postgres")));
    }

    private static Path resolveJarDir() {
        try {
            Path loc = Paths.get(PgSqlModule.class.getProtectionDomain().getCodeSource().getLocation().toURI());
            return Files.isDirectory(loc) ? loc : loc.getParent();
        } catch (Exception ignored) {
            return null;
        }
    }

    private static Path resolvePgBinDir(String explicitBinDir) {
        if (explicitBinDir != null && !explicitBinDir.isBlank()) {
            Path p = Paths.get(explicitBinDir).toAbsolutePath().normalize();
            if (hasPgBinaries(p)) return p;
            if (hasPgBinaries(p.resolve("bin"))) return p.resolve("bin");
            return null;
        }
        String envBin = System.getenv("EUPHORIX_PG_BIN");
        if (envBin != null && !envBin.isBlank()) {
            Path p = Paths.get(envBin).toAbsolutePath().normalize();
            if (hasPgBinaries(p)) return p;
            if (hasPgBinaries(p.resolve("bin"))) return p.resolve("bin");
        }
        String plat = platformSubdir();
        List<Path> bases = new ArrayList<>();
        bases.add(Paths.get("").toAbsolutePath().normalize());
        Path jarDir = resolveJarDir();
        if (jarDir != null) {
            bases.add(jarDir);
            if (jarDir.getParent() != null) bases.add(jarDir.getParent());
        }
        for (Path base : bases) {
            Path[] candidates = {
                base.resolve("vendor").resolve("pgsql").resolve(plat).resolve("bin"),
                base.resolve("vendor").resolve("pgsql").resolve("bin"),
                base.resolve("pgsql").resolve(plat).resolve("bin"),
                base.resolve("pgsql").resolve("bin")
            };
            for (Path c : candidates) {
                if (hasPgBinaries(c)) return c.toAbsolutePath().normalize();
            }
        }
        return null;
    }

    private static int findFreePort() throws IOException {
        try (ServerSocket ss = new ServerSocket(0, 1, InetAddress.getByName("127.0.0.1"))) {
            return ss.getLocalPort();
        }
    }

    private static String runProcessCapture(List<String> cmd, Path binDir) throws IOException, InterruptedException {
        ProcessBuilder pb = new ProcessBuilder(cmd);
        pb.redirectErrorStream(true);
        Path libDir = binDir.getParent() != null ? binDir.getParent().resolve("lib") : null;
        if (libDir != null && Files.isDirectory(libDir)) {
            if (!isWindows()) {
                String ldKey = System.getProperty("os.name", "").toLowerCase(Locale.ROOT).contains("mac")
                    ? "DYLD_LIBRARY_PATH" : "LD_LIBRARY_PATH";
                String cur = pb.environment().getOrDefault(ldKey, "");
                pb.environment().put(ldKey, cur.isEmpty() ? libDir.toString() : libDir + File.pathSeparator + cur);
            } else {
                String cur = pb.environment().getOrDefault("PATH", "");
                pb.environment().put("PATH", libDir + File.pathSeparator + cur);
            }
        }
        Process p = pb.start();
        byte[] outBytes = p.getInputStream().readAllBytes();
        int exit = p.waitFor();
        String output = new String(outBytes, StandardCharsets.UTF_8).trim();
        if (exit != 0) {
            throw new IOException("Exit " + exit + ": " + output);
        }
        return output;
    }

    private static boolean stopEmbeddedServer(EmbeddedPgServer srv) {
        if (srv == null) return false;
        srv.running = false;
        embeddedById.remove(srv.id);
        embeddedByDir.remove(srv.dataDir.toString());
        if (!Files.exists(srv.dataDir.resolve("postmaster.pid"))) {
            return true;
        }
        try {
            List<String> cmd = List.of(
                srv.binDir.resolve(pgExeName("pg_ctl")).toString(),
                "-D", srv.dataDir.toString(),
                "-m", "fast",
                "-w",
                "stop"
            );
            runProcessCapture(cmd, srv.binDir);
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    private static void ensureShutdownHook() {
        if (shutdownHookRegistered.compareAndSet(false, true)) {
            Runtime.getRuntime().addShutdownHook(new Thread(() -> {
                for (EmbeddedPgServer srv : new ArrayList<>(embeddedById.values())) {
                    stopEmbeddedServer(srv);
                }
            }, "euphorix-embedded-pg-shutdown"));
        }
    }

    private Value makeEmbeddedError(String msg) {
        lastPgError = msg != null ? msg : "Embedded PostgreSQL Fehler";
        Sequence out = new Sequence(5);
        out.setElement(0, Value.fromInt(0));
        out.setElement(1, Value.fromInt(0));
        out.setElement(2, Value.fromInt(0));
        out.setElement(3, Value.fromString(lastPgError));
        out.setElement(4, Value.emptySeq());
        return Value.fromSeq(out);
    }

    private Value execPgEmbeddedStart(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 1) {
            return makeEmbeddedError("embedded_start erwartet mindestens {data_dir}");
        }
        Sequence s = arg.asSeq();
        String dataDirStr = s.get(0).toUtf8String().trim();
        if (dataDirStr.isEmpty()) {
            return makeEmbeddedError("data_dir darf nicht leer sein");
        }
        int reqPort = (s.size() >= 2) ? (int) s.get(1).toIntCoerce() : 54329;
        String dbName = (s.size() >= 3 && !s.get(2).toUtf8String().isBlank()) ? s.get(2).toUtf8String().trim() : "postgres";
        String user = (s.size() >= 4 && !s.get(3).toUtf8String().isBlank()) ? s.get(3).toUtf8String().trim() : "postgres";
        String explicitBin = (s.size() >= 5) ? s.get(4).toUtf8String().trim() : "";

        Path dataDir = Paths.get(dataDirStr).toAbsolutePath().normalize();
        String dirKey = dataDir.toString();

        // Reuse already running instance for the same permanent data directory!
        EmbeddedPgServer existing = embeddedByDir.get(dirKey);
        if (existing != null && existing.running) {
            Sequence out = new Sequence(5);
            out.setElement(0, Value.fromInt(1));
            out.setElement(1, Value.fromInt(existing.id));
            out.setElement(2, Value.fromInt(existing.port));
            out.setElement(3, Value.fromString(existing.conninfo));
            out.setElement(4, Value.fromString(existing.dataDir.toString()));
            return Value.fromSeq(out);
        }

        Path binDir = resolvePgBinDir(explicitBin);
        if (binDir == null) {
            return makeEmbeddedError("PostgreSQL-Binaries (pg_ctl/initdb/postgres) nicht gefunden. Erwartet in vendor/pgsql/bin oder vendor/pgsql/" + platformSubdir() + "/bin");
        }

        try {
            Files.createDirectories(dataDir);
            int port = (reqPort <= 0) ? findFreePort() : reqPort;

            // 1. Initialize permanent data directory ONLY if PG_VERSION does not exist yet
            if (!Files.exists(dataDir.resolve("PG_VERSION"))) {
                List<String> initCmd = List.of(
                    binDir.resolve(pgExeName("initdb")).toString(),
                    "-D", dataDir.toString(),
                    "-U", user,
                    "--auth=trust",
                    "-E", "UTF8",
                    "--no-locale"
                );
                runProcessCapture(initCmd, binDir);
            }

            // 2. Start PostgreSQL cleanly via pg_ctl -w start (works identically on Linux, Windows, macOS)
            String pgOpts = isWindows()
                ? String.format("-h 127.0.0.1 -p %d", port)
                : String.format("-h 127.0.0.1 -p %d -k \"%s\"", port, dataDir.toString());

            List<String> startCmd = List.of(
                binDir.resolve(pgExeName("pg_ctl")).toString(),
                "-D", dataDir.toString(),
                "-l", dataDir.resolve("postgres.log").toString(),
                "-o", pgOpts,
                "-w",
                "start"
            );
            runProcessCapture(startCmd, binDir);

            // 3. Auto-create custom database if dbName != "postgres" and not yet created
            if (!"postgres".equals(dbName)) {
                Value adminConn = execPgOpen(Value.fromString(
                    String.format("postgresql://%s@127.0.0.1:%d/postgres", user, port)));
                long adminId = adminConn.toIntCoerce();
                if (adminId > 0) {
                    try {
                        Sequence checkArg = new Sequence(3);
                        checkArg.setElement(0, Value.fromInt(adminId));
                        checkArg.setElement(1, Value.fromString("SELECT 1 FROM pg_database WHERE datname = $1;"));
                        Sequence pList = new Sequence(1);
                        pList.setElement(0, Value.fromString(dbName));
                        checkArg.setElement(2, Value.fromSeq(pList));
                        Value qRes = execPgCall(Value.fromSeq(checkArg), true);
                        boolean exists = qRes.isSeq() && qRes.asSeq().size() >= 3
                            && qRes.asSeq().get(0).toIntCoerce() == 1
                            && qRes.asSeq().get(2).isSeq()
                            && qRes.asSeq().get(2).asSeq().size() > 0;
                        if (!exists) {
                            Sequence createArg = new Sequence(2);
                            createArg.setElement(0, Value.fromInt(adminId));
                            createArg.setElement(1, Value.fromString("CREATE DATABASE " + pgEscapeSqlIdent(dbName) + ";"));
                            execPgCall(Value.fromSeq(createArg), false);
                        }
                    } finally {
                        execPgClose(Value.fromInt(adminId));
                    }
                }
            }

            ensureShutdownHook();
            long srvId = nextEmbeddedId.getAndIncrement();
            EmbeddedPgServer srv = new EmbeddedPgServer(srvId, binDir, dataDir, port, user, dbName);
            embeddedById.put(srvId, srv);
            embeddedByDir.put(dirKey, srv);
            lastPgError = "";

            Sequence out = new Sequence(5);
            out.setElement(0, Value.fromInt(1));
            out.setElement(1, Value.fromInt(srv.id));
            out.setElement(2, Value.fromInt(srv.port));
            out.setElement(3, Value.fromString(srv.conninfo));
            out.setElement(4, Value.fromString(srv.dataDir.toString()));
            return Value.fromSeq(out);
        } catch (Exception e) {
            return makeEmbeddedError("Embedded PostgreSQL Start fehlgeschlagen: " + e.getMessage());
        }
    }

    private Value execPgEmbeddedStop(Value arg) {
        EmbeddedPgServer srv = null;
        if (arg.isSeq()) {
            String dirKey = Paths.get(arg.toUtf8String().trim()).toAbsolutePath().normalize().toString();
            srv = embeddedByDir.get(dirKey);
        } else {
            srv = embeddedById.get(arg.toIntCoerce());
        }
        if (srv == null) {
            return Value.fromInt(0);
        }
        return Value.fromInt(stopEmbeddedServer(srv) ? 1 : 0);
    }

    private Value execPgEmbeddedInfo(Value arg) {
        if (arg.isSeq()) {
            String binOverride = arg.toUtf8String().trim();
            return Value.fromInt(resolvePgBinDir(binOverride) != null ? 1 : 0);
        }
        long srvId = arg.toIntCoerce();
        if (srvId == 0) {
            return Value.fromInt(resolvePgBinDir("") != null ? 1 : 0);
        }
        EmbeddedPgServer srv = embeddedById.get(srvId);
        if (srv == null) {
            Sequence out = new Sequence(5);
            out.setElement(0, Value.fromInt(0));
            out.setElement(1, Value.fromInt(0));
            out.setElement(2, Value.emptySeq());
            out.setElement(3, Value.emptySeq());
            out.setElement(4, Value.emptySeq());
            return Value.fromSeq(out);
        }
        Sequence out = new Sequence(5);
        out.setElement(0, Value.fromInt(srv.running ? 1 : 0));
        out.setElement(1, Value.fromInt(srv.port));
        out.setElement(2, Value.fromString(srv.conninfo));
        out.setElement(3, Value.fromString(srv.dataDir.toString()));
        out.setElement(4, Value.fromString(srv.binDir.toString()));
        return Value.fromSeq(out);
    }

    private Value execPgNotices(Value arg) {
        long dbId = (arg.isSeq() && arg.asSeq().size() > 0)
            ? arg.asSeq().get(0).toIntCoerce()
            : arg.toIntCoerce();
        PgConnInstance inst = pgDbs.get(dbId);
        if (inst == null) return Value.emptySeq();
        Sequence out = new Sequence(inst.lastNotices.size());
        for (int i = 0; i < inst.lastNotices.size(); i++) {
            out.setElement(i, Value.fromString(inst.lastNotices.get(i)));
        }
        return Value.fromSeq(out);
    }


}
