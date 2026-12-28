package eu.machine;

import eu.Sequence;
import eu.VM;
import eu.Value;

import java.io.ByteArrayOutputStream;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Base64;
import java.util.List;

/**
 * Native Java Accelerator Module for Euphorix standard library hot paths (IDs 380..398):
 * - Base64 encode/decode (std/base64.e)
 * - Sorting & Merging (std/sort.e)
 * - Binary OE4 Serialization / Deserialization (std/serialize.e)
 * - Search & Replace (std/search.e: find_all, match_all, match_replace, binary_search)
 * - Sequence Hot Paths (std/sequence.e: split, join, reverse)
 * - Text Hot Paths (std/text.e: trim_head, trim_tail, trim, lower, upper)
 */
public final class StdAccelModule implements MachineModule {

    private static final int[] IDS = {
        380, 381,
        382, 383, 384,
        385, 386,
        387, 388, 389, 390,
        391, 392, 393,
        394, 395, 396, 397, 398,
        422, 423, 424,
        425, 426,
        427, 428, 429,
        430, 431
    };

    // OE4 serialize format tags
    private static final int I2B  = 249;
    private static final int I3B  = 250;
    private static final int I4B  = 251;
    private static final int F4B  = 252;
    private static final int F8B  = 253;
    private static final int S1B  = 254;
    private static final int S4B  = 255;
    private static final int I8B  = 0;
    private static final int F10B = 1;

    private static final long MIN1B = -9L;
    private static final long MAX1B = 237L;
    private static final long MIN2B = -32768L;
    private static final long MAX2B =  32767L;
    private static final long MIN3B = -8388608L;
    private static final long MAX3B =  8388607L;
    private static final long MIN4B = -2147483648L;
    private static final long MAX4B =  2147483647L;

    @Override
    public int[] handledIds() {
        return IDS;
    }

    @Override
    public Value execute(int funcId, Value arg, VM vm, int destAbsReg) {
        return switch (funcId) {
            // Base64
            case 380 -> execBase64Encode(arg);
            case 381 -> execBase64Decode(arg);
            // Sort
            case 382 -> execSort(arg);
            case 383 -> execSortColumns(arg);
            case 384 -> execSortMerge(arg);
            // Serialize
            case 385 -> execSerialize(arg);
            case 386 -> execDeserialize(arg);
            // Search
            case 387 -> execFindAll(arg);
            case 388 -> execMatchAll(arg);
            case 389 -> execMatchReplace(arg);
            case 390 -> execBinarySearch(arg);
            // Sequence
            case 391 -> execSeqSplit(arg);
            case 392 -> execSeqJoin(arg);
            case 393 -> execSeqReverse(arg);
            // Text
            case 394 -> execTrimHead(arg);
            case 395 -> execTrimTail(arg);
            case 396 -> execTrim(arg);
            case 397 -> execLower(arg);
            case 398 -> execUpper(arg);
            // HTML / ESP Fast-Path
            case 422 -> execHtmlEscape(arg);
            case 423 -> execFormatNumDe(arg);
            case 424 -> execEspRenderFast(arg);
            // RAG Vector Acceleration
            case 425 -> execCosineSim(arg);
            case 426 -> execRagBatchSim(arg);
            // Math & Stats Batch Acceleration
            case 427 -> execMathSum(arg);
            case 428 -> execMathMinMax(arg);
            case 429 -> execStatsCompute(arg);
            // VSTUI Cell Renderer & std/get.e Fast Number Parser
            case 430 -> execVstuiRenderCells(arg);
            case 431 -> execGetValueFast(arg);
            default -> Value.ZERO;
        };
    }

    // =========================================================================
    // BASE64 (380..381)
    // =========================================================================

    private static Value execBase64Encode(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 1) return Value.emptySeq();
        Sequence args = arg.asSeq();
        Value inVal = args.get(0);
        int wrapCol = (args.length() >= 2 && args.get(1).isAtom()) ? (int) args.get(1).toIntCoerce() : 0;
        if (!inVal.isSeq()) return Value.emptySeq();

        byte[] raw = inVal.toRawBytes();
        byte[] encoded = Base64.getEncoder().encode(raw);
        if (wrapCol <= 0 || encoded.length <= wrapCol) {
            return Value.fromRawBytes(encoded);
        }

        int numBreaks = (encoded.length - 1) / wrapCol;
        byte[] wrapped = new byte[encoded.length + numBreaks * 2];
        int outPos = 0;
        for (int i = 0; i < encoded.length; i += wrapCol) {
            if (i > 0) {
                wrapped[outPos++] = '\r';
                wrapped[outPos++] = '\n';
            }
            int chunk = Math.min(wrapCol, encoded.length - i);
            System.arraycopy(encoded, i, wrapped, outPos, chunk);
            outPos += chunk;
        }
        return Value.fromRawBytes(wrapped, 0, outPos);
    }

    private static Value execBase64Decode(Value arg) {
        if (!arg.isSeq()) return Value.fromInt(-1);
        Sequence inSeq = arg.asSeq();
        int n = inSeq.length();
        // Strip "\r\n" pairs and validate byte range 0..255
        byte[] cleaned = new byte[n];
        int len = 0;
        for (int i = 0; i < n; i++) {
            Value v = inSeq.get(i);
            if (!v.isAtom()) return Value.fromInt(-1);
            long c = v.toIntCoerce();
            if (c < 0 || c > 255) return Value.fromInt(-1);
            if (c == '\r' && i + 1 < n) {
                Value next = inSeq.get(i + 1);
                if (next.isAtom() && next.toIntCoerce() == '\n') {
                    i++;
                    continue;
                }
            }
            cleaned[len++] = (byte) c;
        }

        if ((len & 3) != 0) return Value.fromInt(-1);
        if (len == 0) return Value.emptySeq();

        int padCount = 0;
        while (padCount < len && cleaned[len - 1 - padCount] == '=') {
            padCount++;
        }
        if (padCount > 2) return Value.fromInt(-1);

        try {
            byte[] slice = (len == cleaned.length) ? cleaned : Arrays.copyOf(cleaned, len);
            byte[] decoded = Base64.getDecoder().decode(slice);
            return Value.fromRawBytes(decoded);
        } catch (IllegalArgumentException e) {
            return Value.fromInt(-1);
        }
    }

    // =========================================================================
    // SORT & MERGE (382..384)
    // =========================================================================

    private static Value execSort(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 1) return Value.emptySeq();
        Sequence args = arg.asSeq();
        Value xVal = args.get(0);
        if (!xVal.isSeq()) return xVal;
        int order = (args.length() >= 2 && args.get(1).isAtom()) ? (int) args.get(1).toIntCoerce() : 1;

        Sequence src = xVal.asSeq();
        int n = src.length();
        if (n <= 1) {
            return Value.fromSeq(new Sequence(src));
        }

        Value[] arr = new Value[n];
        for (int i = 0; i < n; i++) arr[i] = src.get(i);

        if (order >= 0) {
            Arrays.sort(arr, Value::compare);
        } else {
            Arrays.sort(arr, (a, b) -> Value.compare(b, a));
        }

        Sequence out = new Sequence(n);
        for (int i = 0; i < n; i++) out.add(arr[i]);
        return Value.fromSeq(out);
    }

    private static Value execSortColumns(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) return Value.emptySeq();
        Sequence args = arg.asSeq();
        if (!args.get(0).isSeq() || !args.get(1).isSeq()) return args.get(0);

        Sequence src = args.get(0).asSeq();
        Sequence colSeq = args.get(1).asSeq();
        int n = src.length();
        if (n <= 1 || colSeq.length() == 0) {
            return Value.fromSeq(new Sequence(src));
        }

        int m = colSeq.length();
        int[] cols = new int[m];
        int[] signs = new int[m];
        for (int i = 0; i < m; i++) {
            int c = (int) colSeq.get(i).toIntCoerce();
            if (c < 0) {
                signs[i] = -1;
                cols[i] = -c;
            } else {
                signs[i] = 1;
                cols[i] = c;
            }
        }

        Value[] arr = new Value[n];
        for (int i = 0; i < n; i++) arr[i] = src.get(i);

        Arrays.sort(arr, (va, vb) -> {
            Sequence sa = va.isSeq() ? va.asSeq() : null;
            Sequence sb = vb.isSeq() ? vb.asSeq() : null;
            int la = sa != null ? sa.length() : 0;
            int lb = sb != null ? sb.length() : 0;
            for (int i = 0; i < m; i++) {
                int col = cols[i];
                int sign = signs[i];
                if (col <= la) {
                    if (col <= lb) {
                        int cmp = Value.compare(sa.get(col - 1), sb.get(col - 1));
                        if (cmp != 0) return sign * cmp;
                    } else {
                        return sign * -1;
                    }
                } else {
                    if (col <= lb) {
                        return sign;
                    } else {
                        return 0;
                    }
                }
            }
            return 0;
        });

        Sequence out = new Sequence(n);
        for (int i = 0; i < n; i++) out.add(arr[i]);
        return Value.fromSeq(out);
    }

    private static Value execSortMerge(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) return Value.emptySeq();
        Sequence args = arg.asSeq();
        if (!args.get(0).isSeq() || !args.get(1).isSeq()) return Value.emptySeq();

        Sequence a = args.get(0).asSeq();
        Sequence b = args.get(1).asSeq();
        int la = a.length();
        int lb = b.length();
        Sequence out = new Sequence(la + lb);
        int i = 0, j = 0;
        while (i < la && j < lb) {
            Value va = a.get(i);
            Value vb = b.get(j);
            if (Value.compare(va, vb) <= 0) {
                out.add(va);
                i++;
            } else {
                out.add(vb);
                j++;
            }
        }
        while (i < la) out.add(a.get(i++));
        while (j < lb) out.add(b.get(j++));
        return Value.fromSeq(out);
    }

    // =========================================================================
    // OE4 SERIALIZE / DESERIALIZE (385..386)
    // =========================================================================

    private static Value execSerialize(Value arg) {
        ByteArrayOutputStream baos = new ByteArrayOutputStream(64);
        writeSerialized(arg, baos);
        return Value.fromRawBytes(baos.toByteArray());
    }

    private static void writeSerialized(Value v, ByteArrayOutputStream out) {
        if (v.isEuphoriaInteger()) {
            long x = v.toIntCoerce();
            if (x >= MIN1B && x <= MAX1B) {
                out.write((int) (x - MIN1B));
            } else if (x >= MIN2B && x <= MAX2B) {
                long u = x - MIN2B;
                out.write(I2B);
                out.write((int) (u & 0xFF));
                out.write((int) ((u >>> 8) & 0xFF));
            } else if (x >= MIN3B && x <= MAX3B) {
                long u = x - MIN3B;
                out.write(I3B);
                out.write((int) (u & 0xFF));
                out.write((int) ((u >>> 8) & 0xFF));
                out.write((int) ((u >>> 16) & 0xFF));
            } else if (x >= MIN4B && x <= MAX4B) {
                long u = x - MIN4B;
                out.write(I4B);
                out.write((int) (u & 0xFF));
                out.write((int) ((u >>> 8) & 0xFF));
                out.write((int) ((u >>> 16) & 0xFF));
                out.write((int) ((u >>> 24) & 0xFF));
            } else {
                // 64-bit integer: S4B, I8B, 0, 0, 0, 8 bytes little-endian
                out.write(S4B);
                out.write(I8B);
                out.write(0);
                out.write(0);
                out.write(0);
                for (int i = 0; i < 8; i++) {
                    out.write((int) ((x >>> (i * 8)) & 0xFF));
                }
            }
        } else if (v.isAtom()) {
            double d = v.asF64();
            float f = (float) d;
            if ((double) f == d) {
                int bits = Float.floatToRawIntBits(f);
                out.write(F4B);
                out.write(bits & 0xFF);
                out.write((bits >>> 8) & 0xFF);
                out.write((bits >>> 16) & 0xFF);
                out.write((bits >>> 24) & 0xFF);
            } else {
                long bits = Double.doubleToRawLongBits(d);
                out.write(F8B);
                for (int i = 0; i < 8; i++) {
                    out.write((int) ((bits >>> (i * 8)) & 0xFF));
                }
            }
        } else if (v.isSeq()) {
            Sequence s = v.asSeq();
            int len = s.length();
            if (len <= 255) {
                out.write(S1B);
                out.write(len);
            } else {
                out.write(S4B);
                out.write(len & 0xFF);
                out.write((len >>> 8) & 0xFF);
                out.write((len >>> 16) & 0xFF);
                out.write((len >>> 24) & 0xFF);
            }
            for (int i = 0; i < len; i++) {
                writeSerialized(s.get(i), out);
            }
        }
    }

    private static Value execDeserialize(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) return Value.emptySeq();
        Sequence args = arg.asSeq();
        if (!args.get(0).isSeq()) return Value.emptySeq();

        Sequence sdata = args.get(0).asSeq();
        int pos1 = (int) args.get(1).toIntCoerce();
        int[] posRef = new int[]{pos1 - 1}; // 0-based cursor
        try {
            Value obj = readSerialized(sdata, posRef);
            if (obj == null) return Value.emptySeq(); // signals fallback (e.g., F10B)
            Sequence res = new Sequence(2);
            res.add(obj);
            res.add(Value.fromInt(posRef[0] + 1)); // back to 1-based
            return Value.fromSeq(res);
        } catch (IndexOutOfBoundsException e) {
            return Value.emptySeq();
        }
    }

    private static int readU8(Sequence sdata, int[] pos) {
        return (int) (sdata.get(pos[0]++).toIntCoerce() & 0xFFL);
    }

    private static long readU32LE(Sequence sdata, int[] pos) {
        long b0 = readU8(sdata, pos);
        long b1 = readU8(sdata, pos);
        long b2 = readU8(sdata, pos);
        long b3 = readU8(sdata, pos);
        return b0 | (b1 << 8) | (b2 << 16) | (b3 << 24);
    }

    private static long readI64LE(Sequence sdata, int[] pos) {
        long v = 0;
        for (int i = 0; i < 8; i++) {
            v |= ((long) readU8(sdata, pos)) << (i * 8);
        }
        return v;
    }

    private static Value readSerialized(Sequence sdata, int[] pos) {
        int c = readU8(sdata, pos);
        if (c < I2B) {
            return Value.fromInt(c + MIN1B);
        }
        return switch (c) {
            case I2B -> {
                long b0 = readU8(sdata, pos);
                long b1 = readU8(sdata, pos);
                yield Value.fromInt(b0 + (b1 << 8) + MIN2B);
            }
            case I3B -> {
                long b0 = readU8(sdata, pos);
                long b1 = readU8(sdata, pos);
                long b2 = readU8(sdata, pos);
                yield Value.fromInt(b0 + (b1 << 8) + (b2 << 16) + MIN3B);
            }
            case I4B -> {
                long u = readU32LE(sdata, pos);
                yield Value.fromInt(u + MIN4B);
            }
            case F4B -> {
                int bits = (int) readU32LE(sdata, pos);
                yield Value.fromF64(Float.intBitsToFloat(bits));
            }
            case F8B -> {
                long bits = readI64LE(sdata, pos);
                yield Value.fromF64(Double.longBitsToDouble(bits));
            }
            case S1B -> {
                int len = readU8(sdata, pos);
                yield readSequenceElements(sdata, pos, len);
            }
            case S4B -> {
                long len = readU32LE(sdata, pos);
                if (len < 256) {
                    if (len == I8B) {
                        yield Value.fromInt(readI64LE(sdata, pos));
                    } else if (len == F10B) {
                        yield null; // fall back to Euphoria float80_to_atom
                    } else {
                        yield null;
                    }
                }
                yield readSequenceElements(sdata, pos, (int) len);
            }
            default -> null;
        };
    }

    private static Value readSequenceElements(Sequence sdata, int[] pos, int len) {
        Sequence s = new Sequence(len);
        for (int i = 0; i < len; i++) {
            int c = readU8(sdata, pos);
            if (c < I2B) {
                s.add(Value.fromInt(c + MIN1B));
            } else {
                pos[0]--;
                Value elem = readSerialized(sdata, pos);
                if (elem == null) return null;
                s.add(elem);
            }
        }
        return Value.fromSeq(s);
    }

    // =========================================================================
    // SEARCH & REPLACE (387..390)
    // =========================================================================

    private static Value execFindAll(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 3) return Value.emptySeq();
        Sequence args = arg.asSeq();
        Value needle = args.get(0);
        if (!args.get(1).isSeq()) return Value.emptySeq();
        Sequence hay = args.get(1).asSeq();
        int start = (int) args.get(2).toIntCoerce();
        if (start < 1) start = 1;
        int n = hay.length();
        Sequence out = new Sequence();
        for (int i = start - 1; i < n; i++) {
            if (Value.equal(hay.get(i), needle)) {
                out.add(Value.fromInt(i + 1));
            }
        }
        return Value.fromSeq(out);
    }

    private static int matchSubseq(Sequence needle, Sequence hay, int fromZeroBased) {
        int nLen = needle.length();
        int hLen = hay.length();
        int limit = hLen - nLen;
        if (fromZeroBased > limit) return -1;
        Value first = needle.get(0);
        for (int i = fromZeroBased; i <= limit; i++) {
            if (Value.equal(hay.get(i), first)) {
                boolean ok = true;
                for (int j = 1; j < nLen; j++) {
                    if (!Value.equal(hay.get(i + j), needle.get(j))) {
                        ok = false;
                        break;
                    }
                }
                if (ok) return i;
            }
        }
        return -1;
    }

    private static Value execMatchAll(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 3) return Value.emptySeq();
        Sequence args = arg.asSeq();
        if (!args.get(0).isSeq() || !args.get(1).isSeq()) return Value.emptySeq();
        Sequence needle = args.get(0).asSeq();
        Sequence hay = args.get(1).asSeq();
        int nLen = needle.length();
        if (nLen == 0) return Value.emptySeq();
        int start = (int) args.get(2).toIntCoerce();
        if (start < 1) start = 1;

        Sequence out = new Sequence();
        int pos = start - 1;
        while (true) {
            int found = matchSubseq(needle, hay, pos);
            if (found < 0) break;
            out.add(Value.fromInt(found + 1));
            pos = found + nLen;
        }
        return Value.fromSeq(out);
    }

    private static Value execMatchReplace(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 4) return Value.emptySeq();
        Sequence args = arg.asSeq();
        Value needleVal = args.get(0);
        Value hayVal = args.get(1);
        Value replVal = args.get(2);
        int max = (int) args.get(3).toIntCoerce();

        if (!hayVal.isSeq()) return hayVal;
        if (max < 0) return hayVal;

        Sequence hay = hayVal.asSeq();
        int hLen = hay.length();
        if (hLen == 0) return hayVal;

        Sequence needle;
        if (needleVal.isSeq()) {
            needle = needleVal.asSeq();
        } else {
            needle = new Sequence(1);
            needle.add(needleVal);
        }
        int nLen = needle.length();
        if (nLen == 0) return hayVal; // caller guards empty needle

        Sequence repl;
        if (replVal.isSeq()) {
            repl = replVal.asSeq();
        } else {
            repl = new Sequence(1);
            repl.add(replVal);
        }
        int rLen = repl.length();

        int remaining = (max == 0) ? Integer.MAX_VALUE : max;
        int firstHit = matchSubseq(needle, hay, 0);
        if (firstHit < 0) {
            return hayVal; // zero-copy fast path when needle not found!
        }

        Sequence out = new Sequence(hLen);
        int cursor = 0;
        int hit = firstHit;
        while (hit >= 0 && remaining > 0) {
            for (int i = cursor; i < hit; i++) {
                out.add(hay.get(i));
            }
            for (int j = 0; j < rLen; j++) {
                out.add(repl.get(j));
            }
            cursor = hit + nLen;
            remaining--;
            if (remaining > 0) {
                hit = matchSubseq(needle, hay, cursor);
            } else {
                break;
            }
        }
        for (int i = cursor; i < hLen; i++) {
            out.add(hay.get(i));
        }
        return Value.fromSeq(out);
    }

    private static Value execBinarySearch(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 4) return Value.fromInt(-1);
        Sequence args = arg.asSeq();
        Value needle = args.get(0);
        if (!args.get(1).isSeq()) return Value.fromInt(-1);
        Sequence hay = args.get(1).asSeq();
        int startPoint = (int) args.get(2).toIntCoerce();
        int endPoint = (int) args.get(3).toIntCoerce();

        int n = hay.length();
        int lo = startPoint;
        int hi = (endPoint <= 0) ? (n + endPoint) : endPoint;
        if (lo < 1) lo = 1;
        if (lo > hi && n > 0) hi = n;
        int mid = startPoint;
        int c = 0;
        while (lo <= hi) {
            mid = (lo + hi) >>> 1;
            c = Value.compare(needle, hay.get(mid - 1));
            if (c < 0) {
                hi = mid - 1;
            } else if (c > 0) {
                lo = mid + 1;
            } else {
                return Value.fromInt(mid);
            }
        }
        if (c > 0) mid++;
        return Value.fromInt(-mid);
    }

    // =========================================================================
    // SEQUENCE HOT PATHS (391..393)
    // =========================================================================

    private static Sequence sliceSeq(Sequence s, int fromIncl, int toExcl) {
        int len = Math.max(0, toExcl - fromIncl);
        Sequence out = new Sequence(len);
        for (int i = fromIncl; i < toExcl; i++) {
            out.add(s.get(i));
        }
        return out;
    }

    private static Value execSeqSplit(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 4) return Value.emptySeq();
        Sequence args = arg.asSeq();
        if (!args.get(0).isSeq()) return Value.emptySeq();

        Sequence st = args.get(0).asSeq();
        Value delim = args.get(1);
        boolean noEmpty = args.get(2).toIntCoerce() != 0;
        int limit = (int) args.get(3).toIntCoerce();

        int n = st.length();
        if (n == 0) return Value.emptySeq();

        if (delim.isSeq() && delim.asSeq().length() == 0) {
            Sequence out = new Sequence(n);
            int rem = limit;
            for (int i = 0; i < n; i++) {
                Sequence single = new Sequence(1);
                single.add(st.get(i));
                out.add(Value.fromSeq(single));
                rem--;
                if (rem == 0) {
                    out.add(Value.fromSeq(sliceSeq(st, i + 1, n)));
                    break;
                }
            }
            return Value.fromSeq(out);
        }

        List<Sequence> parts = new ArrayList<>();
        int start = 0;
        int rem = limit;

        if (delim.isSeq()) {
            Sequence dSeq = delim.asSeq();
            int dLen = dSeq.length();
            while (start < n) {
                int pos = matchSubseq(dSeq, st, start);
                if (pos < 0) break;
                parts.add(sliceSeq(st, start, pos));
                start = pos + dLen;
                rem--;
                if (rem == 0) break;
            }
        } else {
            while (start < n) {
                int pos = -1;
                for (int i = start; i < n; i++) {
                    if (Value.equal(st.get(i), delim)) {
                        pos = i;
                        break;
                    }
                }
                if (pos < 0) break;
                parts.add(sliceSeq(st, start, pos));
                start = pos + 1;
                rem--;
                if (rem == 0) break;
            }
        }
        parts.add(sliceSeq(st, start, n));

        Sequence out = new Sequence(parts.size());
        for (Sequence p : parts) {
            if (!noEmpty || p.length() != 0) {
                out.add(Value.fromSeq(p));
            }
        }
        return Value.fromSeq(out);
    }

    private static Value execSeqJoin(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) return Value.emptySeq();
        Sequence args = arg.asSeq();
        if (!args.get(0).isSeq()) return Value.emptySeq();
        Sequence items = args.get(0).asSeq();
        Value delim = args.get(1);

        int count = items.length();
        if (count == 0) return Value.emptySeq();

        boolean delimIsSeq = delim.isSeq();
        Sequence delimSeq = delimIsSeq ? delim.asSeq() : null;
        int dLen = delimIsSeq ? delimSeq.length() : 1;

        long totalLen = (long) (count - 1) * dLen;
        for (int i = 0; i < count; i++) {
            Value it = items.get(i);
            totalLen += it.isSeq() ? it.asSeq().length() : 1;
        }

        Sequence out = new Sequence((int) Math.min(totalLen, Integer.MAX_VALUE));
        for (int i = 0; i < count; i++) {
            if (i > 0) {
                if (delimIsSeq) {
                    for (int d = 0; d < dLen; d++) out.add(delimSeq.get(d));
                } else {
                    out.add(delim);
                }
            }
            Value it = items.get(i);
            if (it.isSeq()) {
                Sequence s = it.asSeq();
                int sl = s.length();
                for (int j = 0; j < sl; j++) out.add(s.get(j));
            } else {
                out.add(it);
            }
        }
        return Value.fromSeq(out);
    }

    private static Value execSeqReverse(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 3) return Value.emptySeq();
        Sequence args = arg.asSeq();
        Value target = args.get(0);
        if (!target.isSeq()) return target;

        Sequence s = target.asSeq();
        int n = s.length();
        if (n < 2) return target;

        int pFrom = (int) args.get(1).toIntCoerce();
        int pTo = (int) args.get(2).toIntCoerce();
        if (pFrom < 1) pFrom = 1;
        if (pTo < 1) pTo = n + pTo;
        if (pTo < pFrom || pFrom >= n) return target;
        if (pTo > n) pTo = n;

        Sequence out = new Sequence(n);
        int from0 = pFrom - 1;
        int to0 = pTo - 1;
        for (int i = 0; i < from0; i++) out.add(s.get(i));
        for (int i = to0; i >= from0; i--) out.add(s.get(i));
        for (int i = to0 + 1; i < n; i++) out.add(s.get(i));
        return Value.fromSeq(out);
    }

    // =========================================================================
    // TEXT HOT PATHS (394..398)
    // =========================================================================

    private static boolean inSet(Value elem, Value what) {
        if (!what.isSeq()) {
            return Value.equal(elem, what);
        }
        Sequence ws = what.asSeq();
        int wn = ws.length();
        for (int i = 0; i < wn; i++) {
            if (Value.equal(elem, ws.get(i))) return true;
        }
        return false;
    }

    private static Value execTrimHead(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 3) return Value.emptySeq();
        Sequence args = arg.asSeq();
        if (!args.get(0).isSeq()) return Value.emptySeq();
        Sequence src = args.get(0).asSeq();
        Value what = args.get(1);
        boolean retIndex = args.get(2).toIntCoerce() != 0;

        int n = src.length();
        int lpos = 0;
        while (lpos < n && inSet(src.get(lpos), what)) {
            lpos++;
        }
        if (retIndex) {
            return Value.fromInt(lpos + 1);
        }
        if (lpos == 0) return args.get(0);
        return Value.fromSeq(sliceSeq(src, lpos, n));
    }

    private static Value execTrimTail(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 3) return Value.emptySeq();
        Sequence args = arg.asSeq();
        if (!args.get(0).isSeq()) return Value.emptySeq();
        Sequence src = args.get(0).asSeq();
        Value what = args.get(1);
        boolean retIndex = args.get(2).toIntCoerce() != 0;

        int n = src.length();
        int rpos = n;
        while (rpos > 0 && inSet(src.get(rpos - 1), what)) {
            rpos--;
        }
        if (retIndex) {
            return Value.fromInt(rpos);
        }
        if (rpos == n) return args.get(0);
        return Value.fromSeq(sliceSeq(src, 0, rpos));
    }

    private static Value execTrim(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 3) return Value.emptySeq();
        Sequence args = arg.asSeq();
        if (!args.get(0).isSeq()) return Value.emptySeq();
        Sequence src = args.get(0).asSeq();
        Value what = args.get(1);
        boolean retIndex = args.get(2).toIntCoerce() != 0;

        int n = src.length();
        int lpos = 1; // 1-based to match exact OE4 ret_index semantics
        while (lpos <= n && inSet(src.get(lpos - 1), what)) {
            lpos++;
        }
        int rpos = n;
        while (rpos > lpos && inSet(src.get(rpos - 1), what)) {
            rpos--;
        }
        if (retIndex) {
            Sequence pair = new Sequence(2);
            pair.add(Value.fromInt(lpos));
            pair.add(Value.fromInt(rpos));
            return Value.fromSeq(pair);
        }
        if (lpos == 1 && rpos == n) return args.get(0);
        if (lpos > n) return Value.emptySeq();
        return Value.fromSeq(sliceSeq(src, lpos - 1, rpos));
    }

    private static Value execLower(Value v) {
        if (v.isInt()) {
            long c = v.asInt();
            return (c >= 'A' && c <= 'Z') ? Value.fromInt(c + 32) : v;
        }
        if (v.isF64()) {
            double d = v.asF64Raw();
            return (d >= 65.0 && d <= 90.0) ? Value.fromF64(d + 32.0) : v;
        }
        if (v.isSeq()) {
            Sequence s = v.asSeq();
            int n = s.length();
            Sequence out = new Sequence(n);
            for (int i = 0; i < n; i++) {
                out.add(execLower(s.get(i)));
            }
            return Value.fromSeq(out);
        }
        return v;
    }

    private static Value execUpper(Value v) {
        if (v.isInt()) {
            long c = v.asInt();
            return (c >= 'a' && c <= 'z') ? Value.fromInt(c - 32) : v;
        }
        if (v.isF64()) {
            double d = v.asF64Raw();
            return (d >= 97.0 && d <= 122.0) ? Value.fromF64(d - 32.0) : v;
        }
        if (v.isSeq()) {
            Sequence s = v.asSeq();
            int n = s.length();
            Sequence out = new Sequence(n);
            for (int i = 0; i < n; i++) {
                out.add(execUpper(s.get(i)));
            }
            return Value.fromSeq(out);
        }
        return v;
    }

    // =========================================================================
    // HTML / ESP FAST-PATH (422..424)
    // =========================================================================

    private static Value execHtmlEscape(Value arg) {
        if (!arg.isSeq()) return Value.emptySeq();
        String s = arg.toUtf8String();
        String esc = EspFastRenderer.escapeHtml(s);
        return (esc == s) ? arg : Value.fromString(esc);
    }

    private static Value execFormatNumDe(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 1) return Value.fromString("0,00");
        Sequence args = arg.asSeq();
        double val = args.get(0).isAtom() ? args.get(0).asDouble() : 0.0;
        int nk = (args.length() >= 2 && args.get(1).isAtom()) ? (int) args.get(1).toIntCoerce() : 2;
        return Value.fromString(EspFastRenderer.formatNumDe(val, nk));
    }

    /** 424: {tpl_str, ctx_seq} -> {1, rendered_html} or {0, ""} if fallback required */
    private static Value execEspRenderFast(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) {
            Sequence f = new Sequence(2); f.add(Value.ZERO); f.add(Value.emptySeq()); return Value.fromSeq(f);
        }
        Sequence args = arg.asSeq();
        String tpl = args.get(0).toUtf8String();
        String html = EspFastRenderer.renderFast(tpl, args.get(1));
        Sequence res = new Sequence(2);
        if (html != null) {
            res.add(Value.ONE);
            res.add(Value.fromString(html));
        } else {
            res.add(Value.ZERO);
            res.add(Value.emptySeq());
        }
        return Value.fromSeq(res);
    }

    // =========================================================================
    // RAG VECTOR ACCELERATION (425..426)
    // =========================================================================

    /** 425: {vec_a, vec_b} -> cosine similarity double */
    private static Value execCosineSim(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) return Value.fromF64(0.0);
        Value va = arg.asSeq().get(0);
        Value vb = arg.asSeq().get(1);
        if (!va.isSeq() || !vb.isSeq()) return Value.fromF64(0.0);
        Sequence sa = va.asSeq();
        Sequence sb = vb.asSeq();
        int n = sa.length();
        if (n == 0 || n != sb.length()) return Value.fromF64(0.0);
        double dot = 0.0, na = 0.0, nb = 0.0;
        for (int i = 0; i < n; i++) {
            double x = sa.get(i).asDouble();
            double y = sb.get(i).asDouble();
            dot += x * y;
            na += x * x;
            nb += y * y;
        }
        if (na <= 0.0 || nb <= 0.0) return Value.fromF64(0.0);
        return Value.fromF64(dot / (Math.sqrt(na) * Math.sqrt(nb)));
    }

    /** 426: {query_vec, {emb_json_1, emb_json_2, ...}} -> {sim_1, sim_2, ...} */
    private static Value execRagBatchSim(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) return Value.emptySeq();
        Value qv = arg.asSeq().get(0);
        Value ev = arg.asSeq().get(1);
        if (!qv.isSeq() || !ev.isSeq()) return Value.emptySeq();
        Sequence qs = qv.asSeq();
        Sequence es = ev.asSeq();
        int dim = qs.length();
        int count = es.length();
        Sequence out = new Sequence(count);
        if (dim == 0) {
            for (int i = 0; i < count; i++) out.add(Value.fromF64(0.0));
            return Value.fromSeq(out);
        }
        double[] qArr = new double[dim];
        double qNormSq = 0.0;
        for (int i = 0; i < dim; i++) {
            double d = qs.get(i).asDouble();
            qArr[i] = d;
            qNormSq += d * d;
        }
        if (qNormSq <= 0.0) {
            for (int i = 0; i < count; i++) out.add(Value.fromF64(0.0));
            return Value.fromSeq(out);
        }
        double qNorm = Math.sqrt(qNormSq);

        for (int i = 0; i < count; i++) {
            Value rowEmb = es.get(i);
            if (!rowEmb.isSeq()) { out.add(Value.fromF64(0.0)); continue; }
            String json = rowEmb.toUtf8String();
            if (json.length() <= 2) { out.add(Value.fromF64(0.0)); continue; }
            double sim = parseJsonVectorCosine(json, qArr, qNorm);
            out.add(Value.fromF64(sim > 0.0 ? sim : 0.0));
        }
        return Value.fromSeq(out);
    }

    private static double parseJsonVectorCosine(String json, double[] qArr, double qNorm) {
        int dim = qArr.length;
        int n = json.length();
        int idx = 0;
        int i = 0;
        double dot = 0.0, normSq = 0.0;
        while (i < n && idx < dim) {
            char c = json.charAt(i);
            if ((c >= '0' && c <= '9') || c == '-' || c == '+') {
                int start = i++;
                while (i < n) {
                    char ch = json.charAt(i);
                    if ((ch >= '0' && ch <= '9') || ch == '.' || ch == 'e' || ch == 'E' || ch == '+' || ch == '-') i++;
                    else break;
                }
                double v;
                try { v = Double.parseDouble(json.substring(start, i)); }
                catch (NumberFormatException ex) { return 0.0; }
                dot += qArr[idx] * v;
                normSq += v * v;
                idx++;
            } else {
                i++;
            }
        }
        if (idx != dim || normSq <= 0.0) return 0.0;
        return dot / (qNorm * Math.sqrt(normSq));
    }

    // =========================================================================
    // MATH & STATS BATCH ACCELERATION (427..429)
    // =========================================================================

    private static double sumRecursive(Value v) {
        if (v.isInt()) return (double) v.asInt();
        if (v.isF64()) return v.asF64Raw();
        if (v.isSeq()) {
            Sequence s = v.asSeq();
            double acc = 0.0;
            int n = s.length();
            for (int i = 0; i < n; i++) {
                Value e = s.get(i);
                if (e.isInt()) acc += e.asInt();
                else if (e.isF64()) acc += e.asF64Raw();
                else if (e.isSeq()) acc += sumRecursive(e);
            }
            return acc;
        }
        return 0.0;
    }

    /** 427: recursive/flat sum over any object */
    private static Value execMathSum(Value arg) {
        double s = sumRecursive(arg);
        long ls = (long) s;
        if (s == (double) ls && ls >= Value.INT48_MIN && ls <= Value.INT48_MAX) {
            return Value.fromInt(ls);
        }
        return Value.fromF64(s);
    }

    private static double minMaxRecursive(Value v, boolean isMax) {
        if (v.isInt()) return (double) v.asInt();
        if (v.isF64()) return v.asF64Raw();
        if (v.isSeq()) {
            Sequence s = v.asSeq();
            double best = isMax ? Double.NEGATIVE_INFINITY : Double.POSITIVE_INFINITY;
            int n = s.length();
            for (int i = 0; i < n; i++) {
                Value e = s.get(i);
                double cur = e.isInt() ? (double) e.asInt()
                        : e.isF64() ? e.asF64Raw()
                        : minMaxRecursive(e, isMax);
                if (isMax ? (cur > best) : (cur < best)) best = cur;
            }
            return best;
        }
        return isMax ? Double.NEGATIVE_INFINITY : Double.POSITIVE_INFINITY;
    }

    /** 428: {data, is_max} -> min or max atom */
    private static Value execMathMinMax(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) return Value.ZERO;
        Value data = arg.asSeq().get(0);
        boolean isMax = arg.asSeq().get(1).toIntCoerce() != 0;
        double r = minMaxRecursive(data, isMax);
        if (!Double.isInfinite(r) && !Double.isNaN(r)) {
            long lr = (long) r;
            if (r == (double) lr && lr >= Value.INT48_MIN && lr <= Value.INT48_MAX) {
                return Value.fromInt(lr);
            }
        }
        return Value.fromF64(r);
    }

    /**
     * 429: {flat_num_seq, op, pop_type} -> {1, result} or {0} if non-flat fallback needed.
     * op: 1=sum, 2=average, 3=stdev (pop_type: 1=ST_SAMPLE, else population), 4=median
     */
    private static Value execStatsCompute(Value arg) {
        Sequence fail = new Sequence(1); fail.add(Value.ZERO);
        if (!arg.isSeq() || arg.asSeq().length() < 2) return Value.fromSeq(fail);
        Value dv = arg.asSeq().get(0);
        if (!dv.isSeq()) return Value.fromSeq(fail);
        Sequence s = dv.asSeq();
        int n = s.length();
        int op = (int) arg.asSeq().get(1).toIntCoerce();
        int popType = (arg.asSeq().length() >= 3) ? (int) arg.asSeq().get(2).toIntCoerce() : 1;

        if (n == 0) {
            Sequence out = new Sequence(2);
            out.add(Value.ONE);
            out.add(op == 1 ? Value.ZERO : Value.emptySeq());
            return Value.fromSeq(out);
        }

        double[] arr = new double[n];
        double sum = 0.0;
        for (int i = 0; i < n; i++) {
            Value e = s.get(i);
            if (e.isInt()) {
                double d = e.asInt();
                arr[i] = d;
                sum += d;
            } else if (e.isF64()) {
                double d = e.asF64Raw();
                arr[i] = d;
                sum += d;
            } else {
                return Value.fromSeq(fail); // non-atom element -> fallback to massage()
            }
        }

        double resVal;
        switch (op) {
            case 1 -> resVal = sum;
            case 2 -> resVal = sum / n;
            case 3 -> {
                if (n == 1) { resVal = 0.0; break; }
                double mean = sum / n;
                double sq = 0.0;
                for (int i = 0; i < n; i++) {
                    double diff = arr[i] - mean;
                    sq += diff * diff;
                }
                int denom = (popType == 1) ? (n - 1) : n;
                resVal = Math.sqrt(sq / denom);
            }
            case 4 -> {
                if (n < 3) {
                    resVal = arr[0];
                } else {
                    Arrays.sort(arr);
                    resVal = arr[(n + 1) / 2 - 1];
                }
            }
            default -> { return Value.fromSeq(fail); }
        }

        Sequence out = new Sequence(2);
        out.add(Value.ONE);
        out.add(Value.fromF64(resVal));
        return Value.fromSeq(out);
    }

    // =========================================================================
    // VSTUI CELL RENDERER (430)
    // =========================================================================

    /** 430: {cells, w, h} -> rendered HTML lines string */
    private static Value execVstuiRenderCells(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 3) return Value.emptySeq();
        Sequence args = arg.asSeq();
        if (!args.get(0).isSeq()) return Value.emptySeq();
        Sequence cells = args.get(0).asSeq();
        int w = (int) args.get(1).toIntCoerce();
        int h = (int) args.get(2).toIntCoerce();

        StringBuilder html = new StringBuilder(Math.max(4096, w * h * 8));
        StringBuilder runText = new StringBuilder(w);

        for (int y = 0; y < h && y < cells.length(); y++) {
            html.append("<div class=\"vstui-line\">");
            Value rowVal = cells.get(y);
            if (!rowVal.isSeq()) { html.append("</div>"); continue; }
            Sequence row = rowVal.asSeq();
            int x = 0;
            while (x < w && x < row.length()) {
                Sequence c = row.get(x).asSeq();
                String fg = c.get(1).toUtf8String();
                String bg = c.get(2).toUtf8String();
                String act = c.get(3).toUtf8String();

                runText.setLength(0);
                runText.append(c.get(0).toUtf8String());
                int nextX = x + 1;
                while (nextX < w && nextX < row.length()) {
                    Sequence nc = row.get(nextX).asSeq();
                    if (fg.equals(nc.get(1).toUtf8String())
                            && bg.equals(nc.get(2).toUtf8String())
                            && act.equals(nc.get(3).toUtf8String())) {
                        runText.append(nc.get(0).toUtf8String());
                        nextX++;
                    } else {
                        break;
                    }
                }

                String rt = runText.toString();
                if (act.startsWith("input:")) {
                    String fid = act.substring(6);
                    int chLen = rt.codePointCount(0, rt.length());
                    html.append("<input type=\"text\" class=\"vstui-input\" id=\"").append(fid)
                        .append("\" name=\"").append(fid).append("\" value=\"").append(EspFastRenderer.escapeHtml(rt.trim()))
                        .append("\" style=\"width:").append(chLen).append("ch; color:").append(fg)
                        .append("; background-color:").append(bg).append(";\" autocomplete=\"off\" spellcheck=\"false\" />");
                } else if (act.startsWith("numinput:")) {
                    String fid = act.substring(9);
                    int chLen = rt.codePointCount(0, rt.length());
                    html.append("<input type=\"text\" class=\"vstui-input vstui-numinput\" id=\"").append(fid)
                        .append("\" name=\"").append(fid).append("\" value=\"").append(EspFastRenderer.escapeHtml(rt.trim()))
                        .append("\" style=\"width:").append(chLen).append("ch; color:").append(fg)
                        .append("; background-color:").append(bg).append(";\" autocomplete=\"off\" spellcheck=\"false\" />");
                } else if (act.startsWith("dateinput:") || act.startsWith("timeinput:")) {
                    String fid = act.substring(10);
                    int chLen = rt.codePointCount(0, rt.length());
                    html.append("<input type=\"text\" class=\"vstui-input\" id=\"").append(fid)
                        .append("\" name=\"").append(fid).append("\" value=\"").append(EspFastRenderer.escapeHtml(rt.trim()))
                        .append("\" style=\"width:").append(chLen).append("ch; color:").append(fg)
                        .append("; background-color:").append(bg).append(";\" autocomplete=\"off\" spellcheck=\"false\" />");
                } else if (act.startsWith("combo:")) {
                    String fid = act.substring(6);
                    int chLen = rt.codePointCount(0, rt.length());
                    html.append("<input type=\"text\" class=\"vstui-input vstui-combo\" id=\"").append(fid)
                        .append("\" name=\"").append(fid).append("\" value=\"").append(EspFastRenderer.escapeHtml(rt.trim()))
                        .append("\" style=\"width:").append(chLen).append("ch; color:").append(fg)
                        .append("; background-color:").append(bg).append(";\" onclick=\"sendTuiAction('combo_cycle_")
                        .append(fid).append("')\" autocomplete=\"off\" spellcheck=\"false\" readonly />");
                } else if (act.startsWith("open_date:")) {
                    String fid = act.substring(10);
                    html.append("<span class=\"vstui-cell vstui-interactive\" style=\"color:").append(fg)
                        .append("; background-color:").append(bg)
                        .append("; cursor:pointer;\" onclick=\"sendTuiAction('open_date_").append(fid)
                        .append("')\" title=\"📅 Datum auswählen\"> 📅</span>");
                } else {
                    String safe = EspFastRenderer.escapeHtml(rt);
                    if (!act.isEmpty()) {
                        html.append("<span class=\"vstui-cell vstui-interactive\" style=\"color:").append(fg)
                            .append("; background-color:").append(bg)
                            .append(";\" data-action=\"").append(act)
                            .append("\" onclick=\"sendTuiAction('").append(act).append("')\">")
                            .append(safe).append("</span>");
                    } else {
                        html.append("<span class=\"vstui-cell\" style=\"color:").append(fg)
                            .append("; background-color:").append(bg).append(";\">")
                            .append(safe).append("</span>");
                    }
                }
                x = nextX;
            }
            html.append("</div>");
        }
        return Value.fromString(html.toString());
    }

    // =========================================================================
    // STD/GET.E FAST NUMBER PARSER (431)
    // =========================================================================

    /**
     * 431: {str, start_1based, is_long} -> {1, {GET_SUCCESS, num [, chars_read, leading_ws]}} or {0} fallback.
     * Handles standard decimal/float/scientific numbers (with optional leading whitespace and +/- sign).
     * Complex constructs (comments, sequences, hex, underscores, quotes) fall back to pure Euphorix std/get.e.
     */
    private static Value execGetValueFast(Value arg) {
        Sequence fail = new Sequence(1); fail.add(Value.ZERO);
        if (!arg.isSeq() || arg.asSeq().length() < 3) return Value.fromSeq(fail);
        Value sv = arg.asSeq().get(0);
        if (!sv.isSeq()) return Value.fromSeq(fail);
        String s = sv.toUtf8String();
        int start1 = (int) arg.asSeq().get(1).toIntCoerce();
        boolean isLong = arg.asSeq().get(2).toIntCoerce() != 0;
        int n = s.length();
        int startIdx = Math.max(0, start1 - 1);
        if (startIdx >= n) return Value.fromSeq(fail);

        int i = startIdx;
        while (i < n) {
            char c = s.charAt(i);
            if (c == ' ' || c == '\t' || c == '\n' || c == '\r') i++;
            else break;
        }
        int leadingWs = i - startIdx;
        if (i >= n) return Value.fromSeq(fail);

        int numStart = i;
        char first = s.charAt(i);
        if (first == '+' || first == '-') {
            // Avoid interfering with "--" comments
            if (first == '-' && i + 1 < n && s.charAt(i + 1) == '-') return Value.fromSeq(fail);
            i++;
            if (i >= n) return Value.fromSeq(fail);
        }

        int digitsBefore = 0;
        while (i < n) {
            char c = s.charAt(i);
            if (c >= '0' && c <= '9') { digitsBefore++; i++; }
            else if (c == '_') return Value.fromSeq(fail);
            else break;
        }
        boolean isFloat = false;
        int digitsAfter = 0;
        if (i < n && s.charAt(i) == '.') {
            isFloat = true;
            i++;
            while (i < n) {
                char c = s.charAt(i);
                if (c >= '0' && c <= '9') { digitsAfter++; i++; }
                else if (c == '_') return Value.fromSeq(fail);
                else break;
            }
        }
        if (digitsBefore == 0 && digitsAfter == 0) return Value.fromSeq(fail);
        if (i < n && (s.charAt(i) == 'e' || s.charAt(i) == 'E')) {
            isFloat = true;
            i++;
            if (i < n && (s.charAt(i) == '+' || s.charAt(i) == '-')) i++;
            int expDigits = 0;
            while (i < n && s.charAt(i) >= '0' && s.charAt(i) <= '9') { expDigits++; i++; }
            if (expDigits == 0) return Value.fromSeq(fail);
        }
        // Check that next character isn't an illegal trailing char (like '.' or letter) -> fallback handles GET_FAIL
        if (i < n) {
            char next = s.charAt(i);
            if (next != ' ' && next != '\t' && next != '\n' && next != '\r' && next != ',' && next != '}' && next != ';') {
                return Value.fromSeq(fail);
            }
        }

        String numStr = s.substring(numStart, i);
        Value parsed;
        try {
            if (!isFloat) {
                long lv = Long.parseLong(numStr);
                if (lv >= Value.INT48_MIN && lv <= Value.INT48_MAX) parsed = Value.fromInt(lv);
                else parsed = Value.fromF64((double) lv);
            } else {
                double dv = Double.parseDouble(numStr);
                parsed = Value.fromF64(dv);
            }
        } catch (NumberFormatException ex) {
            return Value.fromSeq(fail);
        }

        int charsRead = i - startIdx;
        Sequence inner = new Sequence(isLong ? 4 : 2);
        inner.add(Value.ZERO); // GET_SUCCESS = 0
        inner.add(parsed);
        if (isLong) {
            inner.add(Value.fromInt(charsRead));
            inner.add(Value.fromInt(leadingWs));
        }
        Sequence res = new Sequence(2);
        res.add(Value.ONE);
        res.add(Value.fromSeq(inner));
        return Value.fromSeq(res);
    }
}
