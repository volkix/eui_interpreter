package eu.machine;

import eu.Sequence;
import eu.VM;
import eu.Value;

import java.io.ByteArrayOutputStream;
import java.nio.ByteBuffer;
import java.nio.CharBuffer;
import java.nio.charset.CharacterCodingException;
import java.nio.charset.CharsetDecoder;
import java.nio.charset.CodingErrorAction;
import java.nio.charset.StandardCharsets;
import java.util.Locale;

/**
 * UTF-8 Unicode processing machine module (IDs 240..247).
 */
public final class Utf8Module implements MachineModule {

    private static final int[] IDS = {240, 241, 242, 243, 244, 245, 246, 247};

    @Override
    public int[] handledIds() {
        return IDS;
    }

    @Override
    public Value execute(int funcId, Value arg, VM vm, int destAbsReg) {
        return switch (funcId) {
            case 240 -> execUtf8Valid(arg.toRawBytes());
            case 241 -> execUtf8Len(arg.toRawBytes());
            case 242 -> {
                if (!arg.isSeq() || arg.asSeq().size() < 3) {
                    yield Value.emptySeq();
                }
                yield execUtf8Slice(
                    arg.asSeq().get(0).toRawBytes(),
                    arg.asSeq().get(1).toIntCoerce(),
                    arg.asSeq().get(2).toIntCoerce()
                );
            }
            case 243 -> execUtf8ToCodepoints(arg.toRawBytes());
            case 244 -> execUtf8FromCodepoints(arg);
            case 245 -> execUtf8Case(arg.toRawBytes(), true);
            case 246 -> execUtf8Case(arg.toRawBytes(), false);
            case 247 -> {
                if (!arg.isSeq() || arg.asSeq().size() < 2) {
                    yield Value.fromInt(0);
                }
                long start = (arg.asSeq().size() >= 3) ? arg.asSeq().get(2).toIntCoerce() : 1L;
                yield execUtf8Find(
                    arg.asSeq().get(0).toRawBytes(),
                    arg.asSeq().get(1).toRawBytes(),
                    start
                );
            }
            default -> Value.fromInt(0);
        };
    }

    // =========================================================================
    // 3. UTF-8 Unicode Engine (M_UTF8_* = 240..247)
    // =========================================================================

    public static Value execUtf8Valid(byte[] rawBytes) {
        if (rawBytes == null || rawBytes.length == 0) {
            return Value.ONE;
        }
        CharsetDecoder decoder = StandardCharsets.UTF_8.newDecoder()
                .onMalformedInput(CodingErrorAction.REPORT)
                .onUnmappableCharacter(CodingErrorAction.REPORT);
        try {
            decoder.decode(ByteBuffer.wrap(rawBytes));
            return Value.ONE;
        } catch (CharacterCodingException e) {
            return Value.ZERO;
        }
    }

    public static Value execUtf8Len(byte[] rawBytes) {
        if (rawBytes == null || rawBytes.length == 0) {
            return Value.ZERO;
        }
        CharsetDecoder decoder = StandardCharsets.UTF_8.newDecoder()
                .onMalformedInput(CodingErrorAction.REPORT)
                .onUnmappableCharacter(CodingErrorAction.REPORT);
        try {
            CharBuffer cb = decoder.decode(ByteBuffer.wrap(rawBytes));
            String s = cb.toString();
            return Value.fromInt(s.codePointCount(0, s.length()));
        } catch (CharacterCodingException e) {
            int count = 0;
            for (byte b : rawBytes) {
                if ((b & 0xC0) != 0x80) count++;
            }
            return Value.fromInt(count);
        }
    }

    public static Value execUtf8Slice(byte[] rawBytes, long startCp, long endCp) {
        if (startCp > endCp || rawBytes == null || rawBytes.length == 0) {
            return Value.emptySeq(0);
        }
        String s = new String(rawBytes, StandardCharsets.UTF_8);
        int totalLen = s.codePointCount(0, s.length());
        if (totalLen <= 0) {
            return Value.emptySeq(0);
        }
        int st = (int) Math.max(1L, startCp) - 1;
        int en = (int) Math.min((long) totalLen, endCp) - 1;
        if (st > en || st >= totalLen) {
            return Value.emptySeq(0);
        }
        int startCharIdx = s.offsetByCodePoints(0, st);
        int endCharIdx = s.offsetByCodePoints(0, en + 1);
        return Value.fromString(s.substring(startCharIdx, endCharIdx));
    }

    public static Value execUtf8ToCodepoints(byte[] rawBytes) {
        Sequence seq = new Sequence();
        if (rawBytes == null || rawBytes.length == 0) {
            return Value.fromSeq(seq);
        }
        String s = new String(rawBytes, StandardCharsets.UTF_8);
        s.codePoints().forEach(cp -> seq.add(Value.fromInt(cp)));
        return Value.fromSeq(seq);
    }

    private static void appendUtf8Cp(ByteArrayOutputStream out, int cp) {
        if (cp <= 0x7F) {
            out.write(cp);
        } else if (cp <= 0x7FF) {
            out.write(0xC0 | ((cp >> 6) & 0x1F));
            out.write(0x80 | (cp & 0x3F));
        } else if (cp <= 0xFFFF) {
            out.write(0xE0 | ((cp >> 12) & 0x0F));
            out.write(0x80 | ((cp >> 6) & 0x3F));
            out.write(0x80 | (cp & 0x3F));
        } else if (cp <= 0x10FFFF) {
            out.write(0xF0 | ((cp >> 18) & 0x07));
            out.write(0x80 | ((cp >> 12) & 0x3F));
            out.write(0x80 | ((cp >> 6) & 0x3F));
            out.write(0x80 | (cp & 0x3F));
        }
    }

    public static Value execUtf8FromCodepoints(Value cpSeq) {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        if (!cpSeq.isSeq()) {
            if (cpSeq.isAtom()) {
                appendUtf8Cp(out, (int) cpSeq.toIntCoerce());
            }
            return Value.fromRawBytes(out.toByteArray());
        }
        Sequence s = cpSeq.asSeq();
        for (int i = 0; i < s.length(); i++) {
            Value elem = s.get(i);
            if (elem.isAtom()) {
                appendUtf8Cp(out, (int) elem.toIntCoerce());
            }
        }
        return Value.fromRawBytes(out.toByteArray());
    }

    public static Value execUtf8Case(byte[] rawBytes, boolean toUpper) {
        if (rawBytes == null || rawBytes.length == 0) {
            return Value.emptySeq(0);
        }
        String s = new String(rawBytes, StandardCharsets.UTF_8);
        ByteArrayOutputStream out = new ByteArrayOutputStream(rawBytes.length);
        s.codePoints().forEach(cp -> {
            int conv = toUpper ? Character.toUpperCase(cp) : Character.toLowerCase(cp);
            appendUtf8Cp(out, conv);
        });
        return Value.fromRawBytes(out.toByteArray());
    }

    public static Value execUtf8Find(byte[] needleBytes, byte[] haystackBytes, long startCp) {
        if (needleBytes == null || needleBytes.length == 0 || haystackBytes == null || haystackBytes.length == 0) {
            return Value.ZERO;
        }
        String needle = new String(needleBytes, StandardCharsets.UTF_8);
        String haystack = new String(haystackBytes, StandardCharsets.UTF_8);
        int totalCp = haystack.codePointCount(0, haystack.length());
        int stIdx = (int) Math.max(1L, startCp) - 1;
        if (totalCp <= 0 || stIdx >= totalCp) {
            return Value.ZERO;
        }
        int charOffset = haystack.offsetByCodePoints(0, stIdx);
        int foundCharIdx = haystack.indexOf(needle, charOffset);
        if (foundCharIdx < 0) {
            return Value.ZERO;
        }
        int prefixCp = haystack.codePointCount(0, foundCharIdx);
        return Value.fromInt(prefixCp + 1);
    }



}
