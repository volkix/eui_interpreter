package eu.machine;

import eu.Sequence;
import eu.VM;
import eu.Value;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicLong;

/**
 * Embedded SQLite 3 JDBC machine module (IDs 230..234).
 */
public final class SqliteModule implements MachineModule {

    private static final int[] IDS = {230, 231, 232, 233, 234};

    static {
        try {
            Class.forName("org.sqlite.JDBC");
        } catch (ClassNotFoundException ignored) {}
    }

    private static final class SqliteInstance {
        final Connection conn;
        volatile long lastInsertId;
        volatile long lastChanges;

        SqliteInstance(Connection conn) {
            this.conn = conn;
        }
    }

    private final Map<Long, SqliteInstance> sqliteDbs = new ConcurrentHashMap<>();
    private final AtomicLong nextSqliteId = new AtomicLong(1);
    private volatile String lastSqliteError = "";

    @Override
    public int[] handledIds() {
        return IDS;
    }

    @Override
    public Value execute(int funcId, Value arg, VM vm, int destAbsReg) {
        return switch (funcId) {
            case 230 -> execSqliteOpen(arg);
            case 231 -> execSqliteClose(arg);
            case 232 -> execSqliteCall(arg, false);
            case 233 -> execSqliteCall(arg, true);
            case 234 -> execSqliteInfo(arg);
            default -> Value.fromInt(0);
        };
    }

    private Value execSqliteOpen(Value arg) {
        String path = arg.isSeq() ? arg.toUtf8String() : ":memory:";
        if (path.isEmpty()) path = ":memory:";
        try {
            Connection conn = DriverManager.getConnection("jdbc:sqlite:" + path);
            lastSqliteError = "";
            long dbId = nextSqliteId.getAndIncrement();
            sqliteDbs.put(dbId, new SqliteInstance(conn));
            return Value.fromInt(dbId);
        } catch (SQLException e) {
            lastSqliteError = e.getMessage() != null ? e.getMessage() : "SQLite open failed";
            return Value.fromInt(-1);
        }
    }

    private Value execSqliteClose(Value arg) {
        long dbId = (arg.isSeq() && arg.asSeq().size() > 0)
            ? arg.asSeq().get(0).toIntCoerce()
            : arg.toIntCoerce();
        SqliteInstance inst = sqliteDbs.remove(dbId);
        if (inst != null) {
            try { inst.conn.close(); } catch (SQLException ignored) {}
            return Value.fromInt(1);
        }
        return Value.fromInt(0);
    }

    private static List<String> splitSqlStatements(String sql) {
        List<String> list = new ArrayList<>();
        StringBuilder cur = new StringBuilder();
        boolean inSQuote = false;
        boolean inDQuote = false;
        for (int i = 0; i < sql.length(); i++) {
            char c = sql.charAt(i);
            if (c == '\'' && !inDQuote) {
                inSQuote = !inSQuote;
                cur.append(c);
            } else if (c == '"' && !inSQuote) {
                inDQuote = !inDQuote;
                cur.append(c);
            } else if (c == ';' && !inSQuote && !inDQuote) {
                String trimmed = cur.toString().trim();
                if (!trimmed.isEmpty()) list.add(trimmed);
                cur.setLength(0);
            } else {
                cur.append(c);
            }
        }
        String tail = cur.toString().trim();
        if (!tail.isEmpty()) list.add(tail);
        return list;
    }

    private Value makeSqliteError(boolean isQuery, String msg) {
        lastSqliteError = msg != null ? msg : "SQLite Error";
        if (isQuery) {
            Sequence r = new Sequence(3);
            r.setElement(0, Value.fromInt(0));
            r.setElement(1, Value.fromString(lastSqliteError));
            r.setElement(2, Value.emptySeq());
            return Value.fromSeq(r);
        }
        return Value.fromInt(0);
    }

    private static void bindJdbcParameters(PreparedStatement pstmt, Sequence params) throws SQLException {
        if (params == null) return;
        for (int i = 0; i < params.size(); i++) {
            int idx = i + 1;
            Value pv = params.get(i);
            if (pv.isInt()) {
                pstmt.setLong(idx, pv.asInt());
            } else if (pv.isF64()) {
                pstmt.setDouble(idx, pv.asF64());
            } else if (pv.isSeq()) {
                Sequence ps = pv.asSeq();
                if ((ps.size() == 1 && ps.get(0).isInt() && ps.get(0).asInt() == 0) ||
                    (ps.size() == 2 && ps.get(0).isInt() && ps.get(0).asInt() == JsonModule.JSON_TAG_NULL)) {
                    pstmt.setNull(idx, Types.NULL);
                } else if (ps.size() == 2 && ps.get(0).isInt() && ps.get(0).asInt() == JsonModule.JSON_TAG_STRING) {
                    pstmt.setString(idx, ps.get(1).toUtf8String());
                } else {
                    pstmt.setString(idx, pv.toUtf8String());
                }
            } else {
                pstmt.setNull(idx, Types.NULL);
            }
        }
    }

    private static void updateSqliteChangesAndRowId(SqliteInstance inst) {
        try (Statement st = inst.conn.createStatement();
             ResultSet rs = st.executeQuery("SELECT last_insert_rowid(), changes()")) {
            if (rs.next()) {
                inst.lastInsertId = rs.getLong(1);
                inst.lastChanges = rs.getLong(2);
            }
        } catch (SQLException ignored) {}
    }

    private Value execSqliteCall(Value arg, boolean isQuery) {
        if (!arg.isSeq() || arg.asSeq().size() < 2) {
            return makeSqliteError(isQuery, "Ungültige Argumente für SQLite-Aufruf");
        }
        Sequence s = arg.asSeq();
        long dbId = s.get(0).toIntCoerce();
        String sql = s.get(1).toUtf8String();
        Sequence params = (s.size() >= 3 && s.get(2).isSeq()) ? s.get(2).asSeq() : null;

        SqliteInstance inst = sqliteDbs.get(dbId);
        if (inst == null || inst.conn == null) {
            return makeSqliteError(isQuery, "Ungültiges SQLite Datenbank-Handle");
        }

        synchronized (inst) {
            if (!isQuery && (params == null || params.size() == 0)) {
                try (Statement st = inst.conn.createStatement()) {
                    for (String stmtSql : splitSqlStatements(sql)) {
                        st.execute(stmtSql);
                    }
                    updateSqliteChangesAndRowId(inst);
                    lastSqliteError = "";
                    return Value.fromInt(1);
                } catch (SQLException e) {
                    return makeSqliteError(false, e.getMessage());
                }
            }

            try (PreparedStatement pstmt = inst.conn.prepareStatement(sql)) {
                bindJdbcParameters(pstmt, params);
                if (!isQuery) {
                    pstmt.execute();
                    updateSqliteChangesAndRowId(inst);
                    lastSqliteError = "";
                    return Value.fromInt(1);
                }

                boolean hasRs = pstmt.execute();
                if (!hasRs) {
                    updateSqliteChangesAndRowId(inst);
                    lastSqliteError = "";
                    Sequence res = new Sequence(3);
                    res.setElement(0, Value.fromInt(1));
                    res.setElement(1, Value.emptySeq());
                    res.setElement(2, Value.emptySeq());
                    return Value.fromSeq(res);
                }

                try (ResultSet rs = pstmt.getResultSet()) {
                    ResultSetMetaData meta = rs.getMetaData();
                    int colCount = meta.getColumnCount();
                    Sequence colNames = new Sequence(colCount);
                    for (int c = 1; c <= colCount; c++) {
                        String cname = meta.getColumnLabel(c);
                        if (cname == null || cname.isEmpty()) cname = meta.getColumnName(c);
                        colNames.setElement(c - 1, Value.fromString(cname != null ? cname : ""));
                    }

                    Sequence rows = new Sequence();
                    while (rs.next()) {
                        Sequence row = new Sequence(colCount);
                        for (int c = 1; c <= colCount; c++) {
                            Object obj = rs.getObject(c);
                            Value cell;
                            if (obj == null) {
                                Sequence nullTag = new Sequence(2);
                                nullTag.setElement(0, Value.fromInt(JsonModule.JSON_TAG_NULL));
                                nullTag.setElement(1, Value.fromInt(0));
                                cell = Value.fromSeq(nullTag);
                            } else if (obj instanceof Integer || obj instanceof Long || obj instanceof Short || obj instanceof Byte) {
                                cell = Value.fromInt(((Number) obj).longValue());
                            } else if (obj instanceof Double || obj instanceof Float) {
                                cell = Value.fromF64(((Number) obj).doubleValue());
                            } else if (obj instanceof byte[] bytes) {
                                cell = Value.fromRawBytes(bytes);
                            } else {
                                cell = Value.fromString(obj.toString());
                            }
                            row.setElement(c - 1, cell);
                        }
                        rows.addElement(Value.fromSeq(row));
                    }

                    lastSqliteError = "";
                    Sequence res = new Sequence(3);
                    res.setElement(0, Value.fromInt(1));
                    res.setElement(1, Value.fromSeq(colNames));
                    res.setElement(2, Value.fromSeq(rows));
                    return Value.fromSeq(res);
                }
            } catch (SQLException e) {
                return makeSqliteError(isQuery, e.getMessage());
            }
        }
    }

    private Value execSqliteInfo(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 2) {
            return Value.fromInt(0);
        }
        long dbId = arg.asSeq().get(0).toIntCoerce();
        long kind = arg.asSeq().get(1).toIntCoerce();
        if (kind == 3) {
            return Value.fromString(lastSqliteError);
        }
        SqliteInstance inst = sqliteDbs.get(dbId);
        if (inst == null || inst.conn == null) {
            return Value.fromInt(-1);
        }
        if (kind == 1) {
            return Value.fromInt(inst.lastInsertId);
        } else if (kind == 2) {
            return Value.fromInt(inst.lastChanges);
        }
        return Value.fromString(lastSqliteError);
    }

    // -------------------------------------------------------------------------
    // PostgreSQL Engine via PgJDBC + Built-in v3 Wire Protocol (250..255)
    // -------------------------------------------------------------------------

}
