package eu.machine;

import eu.Sequence;
import eu.Value;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Native Java fast-path evaluator for standard In-Process Euphorix Server Pages (ESP).
 * Handles static text, <%= ... %> / <%- ... %> / <?= ... ?> / <?- ... ?>, comments,
 * if/elsif/else, for, foreach, while, assignments, dot-access, arithmetic, comparisons,
 * and built-in ESP helpers (eur, num, pct, now, upper, lower, trim, len, empty, default).
 *
 * Returns null if a template uses directives (<%@ ... %>), declarations (<%! ... %>),
 * custom registered functions, or full-Euphorix syntax so callers seamlessly fall back
 * to the Euphorix interpreter/compiler.
 */
public final class EspFastRenderer {

    private static final int MAX_CACHE = 512;
    private static final ConcurrentHashMap<String, List<Node>> AST_CACHE = new ConcurrentHashMap<>();
    private static final DateTimeFormatter NOW_FMT = DateTimeFormatter.ofPattern("dd.MM.yyyy HH:mm:ss");

    private static final int T_TEXT = 1;
    private static final int T_CODE = 2;
    private static final int T_EXPR_ESC = 3;
    private static final int T_EXPR_RAW = 4;

    private record Tok(int type, String content) {}

    private sealed interface Node permits TextNode, ExprNode, AssignNode, IfNode, ForNode, ForeachNode, WhileNode {}
    private record TextNode(String text) implements Node {}
    private record ExprNode(String expr, boolean escape) implements Node {}
    private record AssignNode(String varName, String op, String expr) implements Node {}
    private record Branch(String cond, List<Node> body) {}
    private record IfNode(List<Branch> branches, List<Node> elseBody) implements Node {}
    private record ForNode(String varName, String startExpr, String endExpr, String stepExpr, List<Node> body) implements Node {}
    private record ForeachNode(String varName, String listExpr, List<Node> body) implements Node {}
    private record WhileNode(String condExpr, List<Node> body) implements Node {}

    private static final class UnsupportedFastPath extends RuntimeException {
        UnsupportedFastPath() { super(null, null, false, false); }
    }

    public static String escapeHtml(String s) {
        if (s == null || s.isEmpty()) return "";
        int n = s.length();
        int first = -1;
        for (int i = 0; i < n; i++) {
            char c = s.charAt(i);
            if (c == '&' || c == '<' || c == '>' || c == '"' || c == '\'') {
                first = i;
                break;
            }
        }
        if (first < 0) return s;
        StringBuilder sb = new StringBuilder(n + 16);
        sb.append(s, 0, first);
        for (int i = first; i < n; i++) {
            char c = s.charAt(i);
            switch (c) {
                case '&' -> sb.append("&amp;");
                case '<' -> sb.append("&lt;");
                case '>' -> sb.append("&gt;");
                case '"' -> sb.append("&quot;");
                case '\'' -> sb.append("&#39;");
                default -> sb.append(c);
            }
        }
        return sb.toString();
    }

    public static String formatNumDe(double val, int nk) {
        if (nk < 0) nk = 0;
        if (nk > 8) nk = 8;
        boolean neg = val < 0;
        double absV = neg ? -val : val;
        if (Double.isNaN(absV) || Double.isInfinite(absV)) return "0,00";
        String fmt = String.format(Locale.US, "%." + nk + "f", absV);
        int dot = fmt.indexOf('.');
        String intPart = (dot >= 0) ? fmt.substring(0, dot) : fmt;
        String decPart = (dot >= 0) ? fmt.substring(dot + 1) : "";

        StringBuilder sb = new StringBuilder(intPart.length() + nk + 6);
        if (neg && !fmt.equals("0") && !fmt.matches("0\\.0+")) sb.append('-');
        int len = intPart.length();
        int firstGroup = len % 3;
        if (firstGroup == 0) firstGroup = 3;
        sb.append(intPart, 0, firstGroup);
        for (int i = firstGroup; i < len; i += 3) {
            sb.append('.');
            sb.append(intPart, i, i + 3);
        }
        if (nk > 0) {
            sb.append(',');
            sb.append(decPart);
        }
        return sb.toString();
    }

    /**
     * Renders template string with ctx (`{{key, val}, ...}`).
     * Returns null if template requires full Euphorix evaluator/transpiler.
     */
    public static String renderFast(String tpl, Value ctxVal) {
        if (tpl == null) return "";
        try {
            List<Node> ast = AST_CACHE.get(tpl);
            if (ast == null) {
                List<Tok> toks = tokenize(tpl);
                if (toks == null) return null;
                List<Tok> flat = flattenCodeTokens(toks);
                int[] pos = {0};
                ast = parseBlock(flat, pos, Set.of());
                if (pos[0] < flat.size()) return null;
                if (AST_CACHE.size() >= MAX_CACHE) AST_CACHE.clear();
                AST_CACHE.put(tpl, ast);
            }
            Map<String, Object> env = buildEnv(ctxVal);
            StringBuilder out = new StringBuilder(Math.max(256, tpl.length() * 2));
            execNodes(ast, env, out);
            return out.toString();
        } catch (UnsupportedFastPath e) {
            return null;
        } catch (Exception e) {
            return null;
        }
    }

    private static Map<String, Object> buildEnv(Value ctxVal) {
        Map<String, Object> env = new HashMap<>(32);
        if (ctxVal != null && ctxVal.isSeq()) {
            Sequence s = ctxVal.asSeq();
            for (int i = 0; i < s.length(); i++) {
                Value pair = s.get(i);
                if (pair.isSeq() && pair.asSeq().length() >= 2) {
                    String k = pair.asSeq().get(0).toUtf8String();
                    env.put(k, fromEuValue(pair.asSeq().get(1)));
                }
            }
        }
        return env;
    }

    private static Object fromEuValue(Value v) {
        if (v == null || v.isNone()) return "";
        if (v.isInt()) return Double.valueOf(v.asInt());
        if (v.isF64()) return Double.valueOf(v.asF64Raw());
        if (v.isSeq()) {
            Sequence s = v.asSeq();
            int n = s.length();
            if (n == 0) return "";
            boolean isStr = true;
            for (int i = 0; i < n; i++) {
                Value e = s.get(i);
                if (!e.isInt()) { isStr = false; break; }
                long c = e.asInt();
                if (c < 0 || c > 255) { isStr = false; break; }
            }
            if (isStr) return v.toUtf8String();
            List<Object> list = new ArrayList<>(n);
            for (int i = 0; i < n; i++) list.add(fromEuValue(s.get(i)));
            return list;
        }
        return "";
    }

    // -------------------------------------------------------------------------
    // Tokenizer
    // -------------------------------------------------------------------------

    private static List<Tok> tokenize(String src) {
        List<Tok> toks = new ArrayList<>();
        int n = src.length();
        int i = 0;
        int textStart = 0;
        while (i < n) {
            boolean isJsp = (src.charAt(i) == '<' && i + 1 < n && src.charAt(i + 1) == '%');
            boolean isPhp = (!isJsp && src.charAt(i) == '<' && i + 1 < n && src.charAt(i + 1) == '?');
            if (!isJsp && !isPhp) { i++; continue; }

            int openLen = 0;
            int tagType = T_CODE;
            String closePat = "%>";

            if (isJsp) {
                if (src.startsWith("<%--", i)) {
                    if (i > textStart) toks.add(new Tok(T_TEXT, src.substring(textStart, i)));
                    int cend = src.indexOf("--%>", i + 4);
                    if (cend < 0) return null;
                    i = cend + 4;
                    textStart = i;
                    continue;
                } else if (src.startsWith("<%@", i) || src.startsWith("<%!", i)) {
                    return null; // Directives / declarations -> full path
                } else if (src.startsWith("<%=", i)) {
                    tagType = T_EXPR_ESC; openLen = 3;
                } else if (src.startsWith("<%-", i)) {
                    tagType = T_EXPR_RAW; openLen = 3;
                } else {
                    tagType = T_CODE; openLen = 2;
                }
            } else {
                closePat = "?>";
                if (src.startsWith("<?eu", i) && (i + 4 >= n || Character.isWhitespace(src.charAt(i + 4)))) {
                    tagType = T_CODE; openLen = 4;
                } else if (src.startsWith("<?=", i)) {
                    tagType = T_EXPR_ESC; openLen = 3;
                } else if (src.startsWith("<?-", i)) {
                    tagType = T_EXPR_RAW; openLen = 3;
                } else {
                    i++; continue;
                }
            }

            if (i > textStart) toks.add(new Tok(T_TEXT, src.substring(textStart, i)));
            int codeStart = i + openLen;
            int closePos = findCloseTag(src, codeStart, closePat);
            if (closePos < 0) return null;

            boolean trimAfter = false;
            int codeEnd = closePos;
            if (tagType == T_CODE && codeEnd > codeStart && src.charAt(codeEnd - 1) == '-') {
                trimAfter = true;
                codeEnd--;
            }
            String content = src.substring(codeStart, codeEnd).trim();
            if (tagType == T_CODE) {
                String low = content.toLowerCase(Locale.ROOT);
                if (low.startsWith("include ") || low.contains("\ninclude ")
                        || low.startsWith("function ") || low.contains("\nfunction ")
                        || low.startsWith("procedure ") || low.contains("\nprocedure ")
                        || low.startsWith("switch ") || low.contains("\nswitch ")) {
                    return null;
                }
            }
            toks.add(new Tok(tagType, content));
            i = closePos + closePat.length();
            if (trimAfter && i < n) {
                if (src.charAt(i) == '\r' && i + 1 < n && src.charAt(i + 1) == '\n') i += 2;
                else if (src.charAt(i) == '\n') i++;
            }
            textStart = i;
        }
        if (textStart < n) toks.add(new Tok(T_TEXT, src.substring(textStart)));
        return toks;
    }

    private static int findCloseTag(String src, int start, String pat) {
        int n = src.length();
        char inQuote = 0;
        for (int i = start; i <= n - pat.length(); i++) {
            char c = src.charAt(i);
            if (inQuote != 0) {
                if (c == '\\' && i + 1 < n) { i++; continue; }
                if (c == inQuote) inQuote = 0;
            } else {
                if (c == '"' || c == '\'') { inQuote = c; continue; }
                if (src.startsWith(pat, i)) return i;
            }
        }
        return -1;
    }

    private static List<Tok> flattenCodeTokens(List<Tok> toks) {
        List<Tok> out = new ArrayList<>(toks.size());
        for (Tok t : toks) {
            if (t.type != T_CODE) { out.add(t); continue; }
            for (String rawLine : t.content.split("\n")) {
                String ln = stripComment(rawLine).trim();
                if (!ln.isEmpty()) out.add(new Tok(T_CODE, ln));
            }
        }
        return out;
    }

    private static String stripComment(String line) {
        char q = 0;
        for (int i = 0; i < line.length(); i++) {
            char c = line.charAt(i);
            if (q != 0) {
                if (c == '\\' && i + 1 < line.length()) { i++; continue; }
                if (c == q) q = 0;
            } else {
                if (c == '"' || c == '\'') q = c;
                else if (c == '-' && i + 1 < line.length() && line.charAt(i + 1) == '-') {
                    return line.substring(0, i);
                }
            }
        }
        return line;
    }

    // -------------------------------------------------------------------------
    // Block Parser
    // -------------------------------------------------------------------------

    private static List<Node> parseBlock(List<Tok> toks, int[] pos, Set<String> stopKeywords) {
        List<Node> nodes = new ArrayList<>();
        while (pos[0] < toks.size()) {
            Tok t = toks.get(pos[0]);
            if (t.type == T_TEXT) {
                nodes.add(new TextNode(t.content));
                pos[0]++;
            } else if (t.type == T_EXPR_ESC) {
                nodes.add(new ExprNode(t.content, true));
                pos[0]++;
            } else if (t.type == T_EXPR_RAW) {
                nodes.add(new ExprNode(t.content, false));
                pos[0]++;
            } else {
                String stmt = t.content;
                String low = stmt.toLowerCase(Locale.ROOT);
                for (String stop : stopKeywords) {
                    if (low.equals(stop) || low.startsWith(stop + " ")) {
                        return nodes;
                    }
                }
                if (low.startsWith("if ") && low.endsWith(" then")) {
                    pos[0]++;
                    List<Branch> branches = new ArrayList<>();
                    String cond = stmt.substring(3, stmt.length() - 5).trim();
                    List<Node> body = parseBlock(toks, pos, Set.of("elsif", "else", "end if"));
                    branches.add(new Branch(cond, body));
                    List<Node> elseBody = List.of();
                    while (pos[0] < toks.size()) {
                        String kw = toks.get(pos[0]).content.trim();
                        String kwLow = kw.toLowerCase(Locale.ROOT);
                        if (kwLow.startsWith("elsif ") && kwLow.endsWith(" then")) {
                            pos[0]++;
                            String eCond = kw.substring(6, kw.length() - 5).trim();
                            branches.add(new Branch(eCond, parseBlock(toks, pos, Set.of("elsif", "else", "end if"))));
                        } else if (kwLow.equals("else")) {
                            pos[0]++;
                            elseBody = parseBlock(toks, pos, Set.of("end if"));
                        } else if (kwLow.equals("end if")) {
                            pos[0]++;
                            break;
                        } else {
                            throw new UnsupportedFastPath();
                        }
                    }
                    nodes.add(new IfNode(branches, elseBody));
                } else if (low.startsWith("for ") && low.endsWith(" do")) {
                    pos[0]++;
                    String hdr = stmt.substring(4, stmt.length() - 3).trim();
                    int eq = hdr.indexOf('=');
                    if (eq <= 0) throw new UnsupportedFastPath();
                    String varName = hdr.substring(0, eq).trim();
                    String rest = hdr.substring(eq + 1).trim();
                    int toIdx = indexOfWord(rest, "to");
                    if (toIdx < 0) throw new UnsupportedFastPath();
                    String startE = rest.substring(0, toIdx).trim();
                    String afterTo = rest.substring(toIdx + 2).trim();
                    int byIdx = indexOfWord(afterTo, "by");
                    String endE = (byIdx >= 0) ? afterTo.substring(0, byIdx).trim() : afterTo;
                    String stepE = (byIdx >= 0) ? afterTo.substring(byIdx + 2).trim() : null;
                    List<Node> body = parseBlock(toks, pos, Set.of("end for"));
                    if (pos[0] >= toks.size() || !toks.get(pos[0]).content.trim().equalsIgnoreCase("end for")) {
                        throw new UnsupportedFastPath();
                    }
                    pos[0]++;
                    nodes.add(new ForNode(varName, startE, endE, stepE, body));
                } else if (low.startsWith("foreach ") && low.endsWith(" do")) {
                    pos[0]++;
                    String hdr = stmt.substring(8, stmt.length() - 3).trim();
                    int inIdx = indexOfWord(hdr, "in");
                    if (inIdx <= 0) throw new UnsupportedFastPath();
                    String varName = hdr.substring(0, inIdx).trim();
                    String listE = hdr.substring(inIdx + 2).trim();
                    List<Node> body = parseBlock(toks, pos, Set.of("end foreach"));
                    if (pos[0] >= toks.size() || !toks.get(pos[0]).content.trim().equalsIgnoreCase("end foreach")) {
                        throw new UnsupportedFastPath();
                    }
                    pos[0]++;
                    nodes.add(new ForeachNode(varName, listE, body));
                } else if (low.startsWith("while ") && low.endsWith(" do")) {
                    pos[0]++;
                    String condE = stmt.substring(6, stmt.length() - 3).trim();
                    List<Node> body = parseBlock(toks, pos, Set.of("end while"));
                    if (pos[0] >= toks.size() || !toks.get(pos[0]).content.trim().equalsIgnoreCase("end while")) {
                        throw new UnsupportedFastPath();
                    }
                    pos[0]++;
                    nodes.add(new WhileNode(condE, body));
                } else {
                    // Assignment: optional type keyword + ident (= | += | -= | &=) expr
                    String s = stmt;
                    for (String pfx : new String[]{"integer ", "atom ", "sequence ", "object ", "constant "}) {
                        if (s.toLowerCase(Locale.ROOT).startsWith(pfx)) {
                            s = s.substring(pfx.length()).trim();
                            break;
                        }
                    }
                    AssignNode an = parseAssignment(s);
                    if (an == null) throw new UnsupportedFastPath();
                    nodes.add(an);
                    pos[0]++;
                }
            }
        }
        return nodes;
    }

    private static AssignNode parseAssignment(String s) {
        int i = 0;
        while (i < s.length() && (Character.isLetterOrDigit(s.charAt(i)) || s.charAt(i) == '_')) i++;
        if (i == 0) return null;
        String varName = s.substring(0, i);
        String rest = s.substring(i).trim();
        for (String op : new String[]{"+=", "-=", "&=", "="}) {
            if (rest.startsWith(op) && !(op.equals("=") && rest.startsWith("=="))) {
                return new AssignNode(varName, op, rest.substring(op.length()).trim());
            }
        }
        return null;
    }

    private static int indexOfWord(String s, String word) {
        String low = s.toLowerCase(Locale.ROOT);
        int wlen = word.length();
        int depth = 0;
        char q = 0;
        for (int i = 0; i <= low.length() - wlen; i++) {
            char c = low.charAt(i);
            if (q != 0) { if (c == q) q = 0; continue; }
            if (c == '"' || c == '\'') { q = c; continue; }
            if (c == '(' || c == '[') depth++;
            else if (c == ')' || c == ']') depth--;
            else if (depth == 0 && low.startsWith(word, i)) {
                boolean leftOk = (i == 0 || Character.isWhitespace(low.charAt(i - 1)));
                boolean rightOk = (i + wlen >= low.length() || Character.isWhitespace(low.charAt(i + wlen)));
                if (leftOk && rightOk) return i;
            }
        }
        return -1;
    }

    // -------------------------------------------------------------------------
    // Executor
    // -------------------------------------------------------------------------

    private static void execNodes(List<Node> nodes, Map<String, Object> env, StringBuilder out) {
        for (Node n : nodes) {
            switch (n) {
                case TextNode tn -> out.append(tn.text);
                case ExprNode en -> {
                    Object val = evalExpr(en.expr, env);
                    String str = toDisplayString(val);
                    out.append(en.escape ? escapeHtml(str) : str);
                }
                case AssignNode an -> {
                    Object rhs = evalExpr(an.expr, env);
                    switch (an.op) {
                        case "=" -> env.put(an.varName, rhs);
                        case "+=" -> env.put(an.varName, toNum(env.get(an.varName)) + toNum(rhs));
                        case "-=" -> env.put(an.varName, toNum(env.get(an.varName)) - toNum(rhs));
                        case "&=" -> env.put(an.varName, toDisplayString(env.get(an.varName)) + toDisplayString(rhs));
                        default -> throw new UnsupportedFastPath();
                    }
                }
                case IfNode in -> {
                    boolean matched = false;
                    for (Branch b : in.branches) {
                        if (isTruthy(evalExpr(b.cond, env))) {
                            execNodes(b.body, env, out);
                            matched = true;
                            break;
                        }
                    }
                    if (!matched && !in.elseBody.isEmpty()) {
                        execNodes(in.elseBody, env, out);
                    }
                }
                case ForNode fn -> {
                    double cur = toNum(evalExpr(fn.startExpr, env));
                    double end = toNum(evalExpr(fn.endExpr, env));
                    double step = (fn.stepExpr != null) ? toNum(evalExpr(fn.stepExpr, env)) : 1.0;
                    if (step == 0) throw new UnsupportedFastPath();
                    int guard = 0;
                    while ((step > 0 ? cur <= end : cur >= end) && ++guard <= 100_000) {
                        env.put(fn.varName, cur);
                        execNodes(fn.body, env, out);
                        cur += step;
                    }
                }
                case ForeachNode fe -> {
                    Object lv = evalExpr(fe.listExpr, env);
                    if (lv instanceof List<?> list) {
                        int total = list.size();
                        for (int idx = 0; idx < total; idx++) {
                            env.put(fe.varName, list.get(idx));
                            env.put(fe.varName + "_index", (double) (idx + 1));
                            env.put(fe.varName + "_first", (idx == 0) ? 1.0 : 0.0);
                            env.put(fe.varName + "_last", (idx == total - 1) ? 1.0 : 0.0);
                            env.put(fe.varName + "_count", (double) total);
                            execNodes(fe.body, env, out);
                        }
                    }
                }
                case WhileNode wn -> {
                    int guard = 0;
                    while (isTruthy(evalExpr(wn.condExpr, env)) && ++guard <= 100_000) {
                        execNodes(wn.body, env, out);
                    }
                }
            }
        }
    }

    // -------------------------------------------------------------------------
    // Recursive-Descent Expression Evaluator
    // -------------------------------------------------------------------------

    private static Object evalExpr(String expr, Map<String, Object> env) {
        ExprParser p = new ExprParser(expr, env);
        Object val = p.parseOr();
        p.skipWs();
        if (p.pos < p.len) throw new UnsupportedFastPath();
        return val;
    }

    private static final class ExprParser {
        final String s;
        final int len;
        final Map<String, Object> env;
        int pos = 0;

        ExprParser(String s, Map<String, Object> env) {
            this.s = s;
            this.len = s.length();
            this.env = env;
        }

        void skipWs() {
            while (pos < len && Character.isWhitespace(s.charAt(pos))) pos++;
        }

        boolean matchWord(String w) {
            skipWs();
            int wl = w.length();
            if (pos + wl > len) return false;
            if (!s.regionMatches(true, pos, w, 0, wl)) return false;
            if (pos + wl < len && (Character.isLetterOrDigit(s.charAt(pos + wl)) || s.charAt(pos + wl) == '_')) return false;
            pos += wl;
            return true;
        }

        boolean matchOp(String op) {
            skipWs();
            if (s.startsWith(op, pos)) {
                pos += op.length();
                return true;
            }
            return false;
        }

        Object parseOr() {
            Object left = parseAnd();
            while (matchWord("or")) {
                Object right = parseAnd();
                left = (isTruthy(left) || isTruthy(right)) ? 1.0 : 0.0;
            }
            return left;
        }

        Object parseAnd() {
            Object left = parseCmp();
            while (matchWord("and")) {
                Object right = parseCmp();
                left = (isTruthy(left) && isTruthy(right)) ? 1.0 : 0.0;
            }
            return left;
        }

        Object parseCmp() {
            Object left = parseConcat();
            skipWs();
            if (matchOp("<=")) return cmp(left, parseConcat()) <= 0 ? 1.0 : 0.0;
            if (matchOp(">=")) return cmp(left, parseConcat()) >= 0 ? 1.0 : 0.0;
            if (matchOp("!=")) return !eqVal(left, parseConcat()) ? 1.0 : 0.0;
            if (matchOp("==")) return eqVal(left, parseConcat()) ? 1.0 : 0.0;
            if (matchOp("=")) return eqVal(left, parseConcat()) ? 1.0 : 0.0;
            if (matchOp("<")) return cmp(left, parseConcat()) < 0 ? 1.0 : 0.0;
            if (matchOp(">")) return cmp(left, parseConcat()) > 0 ? 1.0 : 0.0;
            return left;
        }

        Object parseConcat() {
            Object left = parseAdd();
            while (matchOp("&")) {
                Object right = parseAdd();
                left = toDisplayString(left) + toDisplayString(right);
            }
            return left;
        }

        Object parseAdd() {
            Object left = parseMul();
            while (true) {
                skipWs();
                if (matchOp("+")) left = toNum(left) + toNum(parseMul());
                else if (matchOp("-")) left = toNum(left) - toNum(parseMul());
                else break;
            }
            return left;
        }

        Object parseMul() {
            Object left = parseUnary();
            while (true) {
                skipWs();
                if (matchOp("*")) left = toNum(left) * toNum(parseUnary());
                else if (matchOp("/")) {
                    double d = toNum(parseUnary());
                    left = (d == 0.0) ? 0.0 : toNum(left) / d;
                } else break;
            }
            return left;
        }

        Object parseUnary() {
            if (matchWord("not")) return isTruthy(parseUnary()) ? 0.0 : 1.0;
            if (matchOp("-")) return -toNum(parseUnary());
            if (matchOp("+")) return toNum(parseUnary());
            return parsePostfix();
        }

        Object parsePostfix() {
            Object val = parsePrimary();
            while (true) {
                skipWs();
                if (pos < len && s.charAt(pos) == '.') {
                    pos++;
                    String field = readIdent();
                    if (field.isEmpty()) throw new UnsupportedFastPath();
                    val = lookupField(val, field);
                } else if (pos < len && s.charAt(pos) == '[') {
                    pos++;
                    Object idx = parseOr();
                    skipWs();
                    if (pos >= len || s.charAt(pos) != ']') throw new UnsupportedFastPath();
                    pos++;
                    int i1 = (int) Math.floor(toNum(idx)) - 1;
                    if (val instanceof List<?> l && i1 >= 0 && i1 < l.size()) {
                        val = l.get(i1);
                    } else if (val instanceof String st && i1 >= 0 && i1 < st.length()) {
                        val = Double.valueOf(st.charAt(i1));
                    } else {
                        val = "";
                    }
                } else break;
            }
            return val;
        }

        Object parsePrimary() {
            skipWs();
            if (pos >= len) throw new UnsupportedFastPath();
            char c = s.charAt(pos);
            if (c == '(') {
                pos++;
                Object v = parseOr();
                skipWs();
                if (pos >= len || s.charAt(pos) != ')') throw new UnsupportedFastPath();
                pos++;
                return v;
            }
            if (c == '"' || c == '\'') {
                return readString(c);
            }
            if (Character.isDigit(c)) {
                return readNumber();
            }
            if (Character.isLetter(c) || c == '_') {
                String ident = readIdent();
                skipWs();
                if (pos < len && s.charAt(pos) == '(') {
                    pos++;
                    List<Object> args = new ArrayList<>();
                    skipWs();
                    if (pos < len && s.charAt(pos) != ')') {
                        args.add(parseOr());
                        skipWs();
                        while (pos < len && s.charAt(pos) == ',') {
                            pos++;
                            args.add(parseOr());
                            skipWs();
                        }
                    }
                    if (pos >= len || s.charAt(pos) != ')') throw new UnsupportedFastPath();
                    pos++;
                    return callBuiltin(ident.toLowerCase(Locale.ROOT), args);
                }
                if (ident.equalsIgnoreCase("true")) return 1.0;
                if (ident.equalsIgnoreCase("false")) return 0.0;
                return env.getOrDefault(ident, "");
            }
            throw new UnsupportedFastPath();
        }

        String readIdent() {
            int start = pos;
            while (pos < len && (Character.isLetterOrDigit(s.charAt(pos)) || s.charAt(pos) == '_')) pos++;
            return s.substring(start, pos);
        }

        String readString(char q) {
            pos++; // skip quote
            StringBuilder sb = new StringBuilder();
            while (pos < len) {
                char c = s.charAt(pos++);
                if (c == '\\' && pos < len) {
                    char nx = s.charAt(pos++);
                    switch (nx) {
                        case 'n' -> sb.append('\n');
                        case 'r' -> sb.append('\r');
                        case 't' -> sb.append('\t');
                        default -> sb.append(nx);
                    }
                } else if (c == q) {
                    return sb.toString();
                } else {
                    sb.append(c);
                }
            }
            throw new UnsupportedFastPath();
        }

        Double readNumber() {
            int start = pos;
            while (pos < len && Character.isDigit(s.charAt(pos))) pos++;
            if (pos < len && s.charAt(pos) == '.') {
                pos++;
                while (pos < len && Character.isDigit(s.charAt(pos))) pos++;
            }
            return Double.parseDouble(s.substring(start, pos));
        }

        Object callBuiltin(String fn, List<Object> args) {
            return switch (fn) {
                case "eur" -> formatNumDe(args.isEmpty() ? 0.0 : toNum(args.get(0)), 2) + " €";
                case "num" -> {
                    double v = args.isEmpty() ? 0.0 : toNum(args.get(0));
                    int nk = (args.size() >= 2) ? (int) Math.floor(toNum(args.get(1))) : 2;
                    yield formatNumDe(v, nk);
                }
                case "pct" -> {
                    double v = args.isEmpty() ? 0.0 : toNum(args.get(0));
                    int nk = (args.size() >= 2) ? (int) Math.floor(toNum(args.get(1))) : 2;
                    yield formatNumDe(v, nk) + " %";
                }
                case "now" -> LocalDateTime.now().format(NOW_FMT);
                case "upper" -> args.isEmpty() ? "" : toDisplayString(args.get(0)).toUpperCase(Locale.ROOT);
                case "lower" -> args.isEmpty() ? "" : toDisplayString(args.get(0)).toLowerCase(Locale.ROOT);
                case "trim" -> args.isEmpty() ? "" : toDisplayString(args.get(0)).trim();
                case "escape_html", "esc" -> args.isEmpty() ? "" : escapeHtml(toDisplayString(args.get(0)));
                case "len", "length" -> {
                    if (args.isEmpty()) yield 0.0;
                    Object a = args.get(0);
                    if (a instanceof String st) yield (double) st.length();
                    if (a instanceof List<?> l) yield (double) l.size();
                    yield 0.0;
                }
                case "empty" -> {
                    if (args.isEmpty()) yield 1.0;
                    Object a = args.get(0);
                    if (a == null) yield 1.0;
                    if (a instanceof String st) yield st.isEmpty() ? 1.0 : 0.0;
                    if (a instanceof List<?> l) yield l.isEmpty() ? 1.0 : 0.0;
                    yield 0.0;
                }
                case "default" -> {
                    if (args.isEmpty()) yield "";
                    Object a = args.get(0);
                    boolean isEmpty = (a == null) || (a instanceof String st && st.isEmpty()) || (a instanceof List<?> l && l.isEmpty());
                    yield isEmpty ? (args.size() >= 2 ? args.get(1) : "") : a;
                }
                case "floor" -> args.isEmpty() ? 0.0 : Math.floor(toNum(args.get(0)));
                case "ceil" -> args.isEmpty() ? 0.0 : Math.ceil(toNum(args.get(0)));
                case "abs" -> args.isEmpty() ? 0.0 : Math.abs(toNum(args.get(0)));
                case "round" -> {
                    double v = args.isEmpty() ? 0.0 : toNum(args.get(0));
                    int nk = (args.size() >= 2) ? (int) Math.floor(toNum(args.get(1))) : 0;
                    double p = Math.pow(10, nk);
                    yield Math.rint(v * p) / p;
                }
                case "int" -> args.isEmpty() ? 0.0 : (double) (long) toNum(args.get(0));
                case "str" -> args.isEmpty() ? "" : toDisplayString(args.get(0));
                default -> throw new UnsupportedFastPath();
            };
        }
    }

    private static Object lookupField(Object obj, String field) {
        if (obj instanceof List<?> list) {
            for (Object item : list) {
                if (item instanceof List<?> pair && pair.size() >= 2 && field.equals(toDisplayString(pair.get(0)))) {
                    return pair.get(1);
                }
            }
        }
        return "";
    }

    private static boolean isTruthy(Object o) {
        if (o == null) return false;
        if (o instanceof Double d) return d != 0.0;
        if (o instanceof String s) return !s.isEmpty();
        if (o instanceof List<?> l) return !l.isEmpty();
        return false;
    }

    private static double toNum(Object o) {
        if (o instanceof Double d) return d;
        if (o instanceof String s) {
            try { return Double.parseDouble(s.trim().replace(',', '.')); }
            catch (NumberFormatException ignored) { return 0.0; }
        }
        return 0.0;
    }

    private static boolean eqVal(Object a, Object b) {
        if (a instanceof Double da && b instanceof Double db) return da.doubleValue() == db.doubleValue();
        return toDisplayString(a).equals(toDisplayString(b));
    }

    private static int cmp(Object a, Object b) {
        if (a instanceof Double da && b instanceof Double db) return Double.compare(da, db);
        return toDisplayString(a).compareTo(toDisplayString(b));
    }

    private static String toDisplayString(Object o) {
        if (o == null) return "";
        if (o instanceof String s) return s;
        if (o instanceof Double d) {
            if (d == Math.floor(d) && !Double.isInfinite(d) && Math.abs(d) < 1e15) {
                return Long.toString((long) d.doubleValue());
            }
            return Value.formatG(d);
        }
        return o.toString();
    }
}
