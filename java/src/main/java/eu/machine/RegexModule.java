package eu.machine;

import eu.Sequence;
import eu.VM;
import eu.Value;

import java.lang.foreign.MemorySegment;
import java.lang.foreign.ValueLayout;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * PCRE-compatible regular expression machine module (IDs 68, 70, 71, 95, 97).
 */
public final class RegexModule implements MachineModule {

    private static final int[] IDS = {68, 70, 71, 95, 97};

    private static final class CompiledRegex {
        final String rawPattern;
        final Pattern pattern;
        final int groupCount;

        CompiledRegex(String rawPattern, Pattern pattern) {
            this.rawPattern = rawPattern;
            this.pattern = pattern;
            this.groupCount = pattern.matcher("").groupCount();
        }
    }

    private final List<CompiledRegex> compiledRegexes = Collections.synchronizedList(new ArrayList<>());
    private volatile String lastRegexError = "";

    @Override
    public int[] handledIds() {
        return IDS;
    }

    @Override
    public Value execute(int funcId, Value arg, VM vm, int destAbsReg) {
        Value[] outRes = { Value.fromInt(0) };
        dispatch(funcId, arg, outRes);
        return outRes[0];
    }

    private void dispatch(int funcId, Value arg, Value[] outRes) {
        switch (funcId) {
            case 68 -> { // M_PCRE_COMPILE: `{pattern, options}`
                if (!arg.isSeq() || arg.asSeq().size() < 2) {
                    outRes[0] = Value.fromInt(0);
                    return;
                }
                String rawPat = arg.asSeq().get(0).toUtf8String();
                String translated = translatePosixRegex(rawPat);
                long opts = arg.asSeq().get(1).toIntCoerce();
                int flags = 0;
                if ((opts & 1) != 0) flags |= Pattern.CASE_INSENSITIVE;
                if ((opts & 2) != 0) flags |= Pattern.MULTILINE;
                if ((opts & 4) != 0) flags |= Pattern.DOTALL;
                if ((opts & 8) != 0) flags |= Pattern.COMMENTS;
                try {
                    Pattern pat = Pattern.compile(translated, flags);
                    lastRegexError = "";
                    CompiledRegex cr = new CompiledRegex(translated, pat);
                    compiledRegexes.add(cr);
                    int reId = compiledRegexes.size() - 1;
                    Value seqV = Value.fromString(translated);
                    seqV.asSeq().regexId = reId;
                    outRes[0] = seqV;
                } catch (Exception e) {
                    lastRegexError = e.getMessage() != null ? e.getMessage() : "Regex compile error";
                    outRes[0] = Value.fromInt(0);
                }
                return;
            }
            case 70 -> { // M_PCRE_EXEC: `{re, haystack_or_ptr, str_len, options, start_from, size}`
                if (!arg.isSeq() || arg.asSeq().size() < 6) {
                    outRes[0] = Value.fromInt(-1);
                    return;
                }
                Sequence s = arg.asSeq();
                if (!s.get(0).isSeq()) {
                    outRes[0] = Value.fromInt(-4); // ERROR_BADMAGIC
                    return;
                }
                int reId = s.get(0).asSeq().regexId;
                if (reId < 0 || reId >= compiledRegexes.size()) {
                    outRes[0] = Value.fromInt(-4);
                    return;
                }
                CompiledRegex cr = compiledRegexes.get(reId);

                byte[] subjectBytes;
                if (s.get(1).isSeq()) {
                    subjectBytes = s.get(1).toRawBytes();
                } else {
                    long addr = s.get(1).toIntCoerce();
                    int len = (int) Math.max(0L, s.get(2).toIntCoerce());
                    if (addr == 0) {
                        outRes[0] = Value.fromInt(-1);
                        return;
                    }
                    subjectBytes = MemorySegment.ofAddress(addr).reinterpret(len).toArray(ValueLayout.JAVA_BYTE);
                }

                int startFrom = (int) Math.max(1L, s.get(4).toIntCoerce()) - 1;
                if (startFrom > subjectBytes.length) {
                    outRes[0] = Value.fromInt(-1);
                    return;
                }

                // Use ISO_8859_1 1:1 byte-to-char mapping so byte offsets match 1-based Euphoria indices
                String hayIso = new String(subjectBytes, StandardCharsets.ISO_8859_1);
                Matcher m = cr.pattern.matcher(hayIso);
                if (!m.find(startFrom)) {
                    outRes[0] = Value.fromInt(-1);
                    return;
                }
                int nmatch = m.groupCount() + 1;
                Sequence matches = new Sequence(nmatch);
                for (int i = 0; i < nmatch; i++) {
                    Sequence pair = new Sequence(2);
                    int st = m.start(i);
                    int en = m.end(i);
                    if (st >= 0) {
                        pair.setElement(0, Value.fromInt(st + 1));
                        pair.setElement(1, Value.fromInt(en));
                    } else {
                        pair.setElement(0, Value.fromInt(0));
                        pair.setElement(1, Value.fromInt(0));
                    }
                    matches.setElement(i, Value.fromSeq(pair));
                }
                outRes[0] = Value.fromSeq(matches);
                return;
            }
            case 71 -> { // M_PCRE_REPLACE: `{re, subject, replacement, options, start_from, limit}`
                if (!arg.isSeq() || arg.asSeq().size() < 6) {
                    outRes[0] = Value.fromInt(0);
                    return;
                }
                Sequence s = arg.asSeq();
                if (!s.get(0).isSeq()) {
                    outRes[0] = Value.fromInt(0);
                    return;
                }
                int reId = s.get(0).asSeq().regexId;
                if (reId < 0 || reId >= compiledRegexes.size()) {
                    outRes[0] = Value.fromInt(0);
                    return;
                }
                CompiledRegex cr = compiledRegexes.get(reId);
                String str = new String(s.get(1).toRawBytes(), StandardCharsets.ISO_8859_1);
                String rep = new String(s.get(2).toRawBytes(), StandardCharsets.ISO_8859_1);
                int pos = (int) Math.max(1L, s.get(4).toIntCoerce()) - 1;
                long limit = s.get(5).toIntCoerce();
                if (limit <= 0) limit = Long.MAX_VALUE;

                StringBuilder out = new StringBuilder(str.length() + 16);
                out.append(str, 0, Math.min(pos, str.length()));
                Matcher m = cr.pattern.matcher(str);

                while (pos <= str.length() && limit > 0) {
                    if (!m.find(pos)) break;
                    out.append(str, pos, m.start());
                    int nmatch = m.groupCount() + 1;
                    for (int ri = 0; ri < rep.length(); ri++) {
                        char c = rep.charAt(ri);
                        if (c == '\\' && ri + 1 < rep.length()) {
                            char nc = rep.charAt(++ri);
                            if (nc >= '0' && nc <= '9') {
                                int g = nc - '0';
                                if (g < nmatch && m.start(g) >= 0) {
                                    out.append(str, m.start(g), m.end(g));
                                }
                            } else if (nc == 'n') out.append('\n');
                            else if (nc == 'r') out.append('\r');
                            else if (nc == 't') out.append('\t');
                            else out.append(nc);
                        } else {
                            out.append(c);
                        }
                    }
                    int nextPos = m.end();
                    if (nextPos == pos) {
                        if (pos < str.length()) out.append(str.charAt(pos));
                        pos++;
                    } else {
                        pos = nextPos;
                    }
                    limit--;
                }
                if (pos < str.length()) {
                    out.append(str.substring(pos));
                }
                outRes[0] = Value.fromRawBytes(out.toString().getBytes(StandardCharsets.ISO_8859_1));
                return;
            }
            case 95 -> { // M_PCRE_ERROR_MESSAGE
                if (lastRegexError.isEmpty()) {
                    outRes[0] = Value.fromInt(0);
                } else {
                    outRes[0] = Value.fromString(lastRegexError);
                }
                return;
            }
            case 97 -> { // M_PCRE_GET_OVECTOR_SIZE
                if (arg.isSeq() && arg.asSeq().size() > 0 && arg.asSeq().get(0).isSeq()) {
                    int reId = arg.asSeq().get(0).asSeq().regexId;
                    if (reId >= 0 && reId < compiledRegexes.size()) {
                        outRes[0] = Value.fromInt(compiledRegexes.get(reId).groupCount);
                        return;
                    }
                }
                outRes[0] = Value.fromInt(0);
                return;
            }

            default -> {}
        }
    }

    private static String translatePosixRegex(String rawPat) {
        StringBuilder sb = new StringBuilder(rawPat.length() + 8);
        for (int i = 0; i < rawPat.length(); i++) {
            char c = rawPat.charAt(i);
            if (c == '[' && i + 1 < rawPat.length()) {
                // Convert POSIX character classes like [[:space:]] to \p{Space} if needed
                if (rawPat.startsWith("[:space:]", i + 1)) {
                    sb.append("[\\s");
                    i += 9;
                    continue;
                }
                if (rawPat.startsWith("[:digit:]", i + 1)) {
                    sb.append("[0-9");
                    i += 9;
                    continue;
                }
                if (rawPat.startsWith("[:alpha:]", i + 1)) {
                    sb.append("[A-Za-z");
                    i += 9;
                    continue;
                }
                if (rawPat.startsWith("[:alnum:]", i + 1)) {
                    sb.append("[A-Za-z0-9");
                    i += 9;
                    continue;
                }
            }
            sb.append(c);
        }
        return sb.toString();
    }

}
