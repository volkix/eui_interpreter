package eu.machine;

import eu.Sequence;
import eu.VM;
import eu.Value;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicLong;

/**
 * Native Java-backed Maps (Hash Tables) and Stacks/Queues (FIFO/FILO) machine module (IDs 350..376).
 * Replaces the legacy pseudo-memory (eumem.e) implementation with thread-safe, O(1) Java collections.
 */
public final class CollectionsModule implements MachineModule {

    private static final int[] IDS = {
        350, 351, 352, 353, 354, 355, 356, 357, 358, 359, 360, 361, 362, 363, 364,
        365, 366, 367, 368, 369, 370, 371, 372, 373, 374, 375, 376
    };

    private static final int STACK_FIFO = 1;
    private static final int STACK_FILO = 2;

    private final AtomicLong nextHandle = new AtomicLong(1);
    private final ConcurrentHashMap<Long, ManagedMap> maps = new ConcurrentHashMap<>();
    private final ConcurrentHashMap<Long, ManagedStack> stacks = new ConcurrentHashMap<>();

    @Override
    public int[] handledIds() {
        return IDS;
    }

    @Override
    public Value execute(int funcId, Value arg, VM vm, int destAbsReg) {
        return switch (funcId) {
            // --- Maps (350..364) ---
            case 350 -> execMapNew(arg);
            case 351 -> execMapFree(arg);
            case 352 -> execMapValid(arg);
            case 353 -> execMapHas(arg);
            case 354 -> execMapGet(arg);
            case 355 -> execMapPut(arg);
            case 356 -> execMapRemove(arg);
            case 357 -> execMapClear(arg);
            case 358 -> execMapSize(arg);
            case 359 -> execMapKeys(arg);
            case 360 -> execMapValues(arg);
            case 361 -> execMapPairs(arg);
            case 362 -> execMapClone(arg);
            case 363 -> execMapRehash(arg);
            case 364 -> execMapStats(arg);

            // --- Stacks (365..376) ---
            case 365 -> execStackNew(arg);
            case 366 -> execStackFree(arg);
            case 367 -> execStackValid(arg);
            case 368 -> execStackSize(arg);
            case 369 -> execStackPush(arg);
            case 370 -> execStackPop(arg);
            case 371 -> execStackAt(arg);
            case 372 -> execStackPeekEnd(arg);
            case 373 -> execStackSet(arg);
            case 374 -> execStackSwap(arg);
            case 375 -> execStackDup(arg);
            case 376 -> execStackClear(arg);
            default -> Value.ZERO;
        };
    }

    // =========================================================================
    // CANONICAL EUPHORIA KEY WRAPPER
    // =========================================================================

    private static final class EuKey {
        final Value value;
        final int hash;

        EuKey(Value value) {
            this.value = value;
            this.hash = canonicalHash(value);
        }

        private static int canonicalHash(Value v) {
            if (v.isInt()) {
                return Long.hashCode(v.asInt());
            }
            if (v.isF64()) {
                double d = v.asF64Raw();
                if (d == 0.0) {
                    return Long.hashCode(0L);
                }
                if (!Double.isNaN(d) && !Double.isInfinite(d)
                        && d >= (double) Value.INT48_MIN && d <= (double) Value.INT48_MAX
                        && Math.floor(d) == d) {
                    return Long.hashCode((long) d);
                }
                return Double.hashCode(d);
            }
            if (v.isSeq()) {
                Sequence s = v.asSeq();
                int h = 1;
                int n = s.length();
                for (int i = 0; i < n; i++) {
                    h = 31 * h + canonicalHash(s.get(i));
                }
                return h;
            }
            return 0;
        }

        @Override
        public int hashCode() {
            return hash;
        }

        @Override
        public boolean equals(Object obj) {
            if (this == obj) return true;
            if (!(obj instanceof EuKey other)) return false;
            if (this.hash != other.hash) return false;
            return Value.equal(this.value, other.value);
        }
    }

    // =========================================================================
    // MANAGED MAP
    // =========================================================================

    private static final class ManagedMap {
        LinkedHashMap<EuKey, Value> entries;
        int capacity;

        ManagedMap(int initialCapacity) {
            int cap = nextPowerOfTwo(Math.max(16, initialCapacity));
            this.capacity = cap;
            this.entries = new LinkedHashMap<>(cap, 0.75f);
        }

        private ManagedMap(LinkedHashMap<EuKey, Value> copiedEntries, int capacity) {
            this.entries = copiedEntries;
            this.capacity = capacity;
        }

        synchronized boolean has(Value key) {
            return entries.containsKey(new EuKey(key));
        }

        synchronized Value get(Value key, Value defaultVal) {
            Value found = entries.get(new EuKey(key));
            return found != null ? found.deepCopy() : defaultVal;
        }

        synchronized void put(Value key, Value val) {
            EuKey k = new EuKey(key.deepCopy());
            Value v = val.deepCopy();
            entries.put(k, v);
            int sz = entries.size();
            if (sz > (capacity * 3) / 4) {
                capacity = nextPowerOfTwo(Math.max(capacity * 2, sz * 2));
            }
        }

        synchronized boolean remove(Value key) {
            return entries.remove(new EuKey(key)) != null;
        }

        synchronized void clear() {
            entries.clear();
        }

        synchronized int size() {
            return entries.size();
        }

        synchronized Value keys(boolean sorted) {
            int n = entries.size();
            if (!sorted) {
                Sequence seq = new Sequence(n);
                for (EuKey k : entries.keySet()) {
                    seq.add(k.value.deepCopy());
                }
                return Value.fromSeq(seq);
            }
            List<Value> list = new ArrayList<>(n);
            for (EuKey k : entries.keySet()) {
                list.add(k.value.deepCopy());
            }
            list.sort(Value::compare);
            Sequence seq = new Sequence(n);
            for (Value v : list) {
                seq.add(v);
            }
            return Value.fromSeq(seq);
        }

        synchronized Value values() {
            int n = entries.size();
            Sequence seq = new Sequence(n);
            for (Value v : entries.values()) {
                seq.add(v.deepCopy());
            }
            return Value.fromSeq(seq);
        }

        synchronized Value pairs(boolean sorted) {
            int n = entries.size();
            if (!sorted) {
                Sequence seq = new Sequence(n);
                for (Map.Entry<EuKey, Value> e : entries.entrySet()) {
                    Sequence pair = new Sequence(2);
                    pair.add(e.getKey().value.deepCopy());
                    pair.add(e.getValue().deepCopy());
                    seq.add(Value.fromSeq(pair));
                }
                return Value.fromSeq(seq);
            }
            List<Map.Entry<EuKey, Value>> list = new ArrayList<>(entries.entrySet());
            list.sort((a, b) -> Value.compare(a.getKey().value, b.getKey().value));
            Sequence seq = new Sequence(n);
            for (Map.Entry<EuKey, Value> e : list) {
                Sequence pair = new Sequence(2);
                pair.add(e.getKey().value.deepCopy());
                pair.add(e.getValue().deepCopy());
                seq.add(Value.fromSeq(pair));
            }
            return Value.fromSeq(seq);
        }

        synchronized ManagedMap copy() {
            LinkedHashMap<EuKey, Value> dup = new LinkedHashMap<>(Math.max(16, capacity), 0.75f);
            for (Map.Entry<EuKey, Value> e : entries.entrySet()) {
                dup.put(new EuKey(e.getKey().value.deepCopy()), e.getValue().deepCopy());
            }
            return new ManagedMap(dup, capacity);
        }

        synchronized void rehash(int requestedSize) {
            int sz = entries.size();
            int newCap;
            if (requestedSize <= 0) {
                newCap = nextPowerOfTwo(Math.max(16, sz * 2));
            } else {
                newCap = Math.max(16, Math.max(requestedSize, sz));
                if (newCap == capacity) {
                    newCap = nextPowerOfTwo(newCap + 1);
                }
            }
            LinkedHashMap<EuKey, Value> rebuilt = new LinkedHashMap<>(Math.min(newCap, 1 << 20), 0.75f);
            rebuilt.putAll(entries);
            this.entries = rebuilt;
            this.capacity = newCap;
        }

        synchronized Value stats() {
            int sz = entries.size();
            Sequence s = new Sequence(7);
            s.add(Value.fromInt(capacity));         // NUM_ENTRIES (bucket table capacity)
            s.add(Value.fromInt(sz));               // NUM_IN_USE
            s.add(Value.fromInt(sz));               // NUM_BUCKETS
            s.add(Value.fromInt(sz > 0 ? 1 : 0));   // LARGEST_BUCKET
            s.add(Value.fromInt(sz > 0 ? 1 : 0));   // SMALLEST_BUCKET
            s.add(Value.fromInt(sz > 0 ? 1 : 0));   // AVERAGE_BUCKET
            s.add(Value.ZERO);                      // STDEV_BUCKET
            return Value.fromSeq(s);
        }
    }

    private static int nextPowerOfTwo(int n) {
        if (n <= 16) return 16;
        if (n >= (1 << 24)) return 1 << 24;
        int p = Integer.highestOneBit(n - 1) << 1;
        return p > 0 ? p : (1 << 24);
    }

    // =========================================================================
    // MANAGED STACK (O(1) CIRCULAR DEQUE WITH RANDOM ACCESS)
    // =========================================================================

    private static final class ManagedStack {
        final int stackType;
        private Value[] buf;
        private int head;
        private int size;

        ManagedStack(int stackType) {
            this.stackType = (stackType == STACK_FIFO) ? STACK_FIFO : STACK_FILO;
            this.buf = new Value[16];
            this.head = 0;
            this.size = 0;
        }

        private void grow() {
            int oldCap = buf.length;
            int newCap = oldCap << 1;
            Value[] next = new Value[newCap];
            int mask = oldCap - 1;
            for (int i = 0; i < size; i++) {
                next[i] = buf[(head + i) & mask];
            }
            buf = next;
            head = 0;
        }

        private void addLast(Value v) {
            if (size == buf.length) grow();
            buf[(head + size) & (buf.length - 1)] = v;
            size++;
        }

        private void addFirst(Value v) {
            if (size == buf.length) grow();
            head = (head - 1) & (buf.length - 1);
            buf[head] = v;
            size++;
        }

        private Value getRaw(int pos) {
            return buf[(head + pos) & (buf.length - 1)];
        }

        private void setRaw(int pos, Value v) {
            buf[(head + pos) & (buf.length - 1)] = v;
        }

        private Value removeRaw(int pos) {
            int mask = buf.length - 1;
            Value res = buf[(head + pos) & mask];
            if (pos == size - 1) {
                buf[(head + size - 1) & mask] = null;
                size--;
            } else if (pos == 0) {
                buf[head] = null;
                head = (head + 1) & mask;
                size--;
            } else {
                for (int k = pos; k < size - 1; k++) {
                    buf[(head + k) & mask] = buf[(head + k + 1) & mask];
                }
                buf[(head + size - 1) & mask] = null;
                size--;
            }
            return res;
        }

        synchronized int size() {
            return size;
        }

        synchronized void push(Value val) {
            Value copy = val.deepCopy();
            if (stackType == STACK_FIFO) {
                addFirst(copy);
            } else {
                addLast(copy);
            }
        }

        synchronized Value pop(int idx) {
            if (size == 0) return errResult(-1);
            if (idx < 1 || idx > size) return errResult(-2);
            int pos = size - idx;
            Value removed = removeRaw(pos);
            return okResult(removed.deepCopy());
        }

        synchronized Value at(int idx) {
            int pos = (idx <= 0) ? -idx : (size - idx);
            if (pos < 0 || pos >= size) {
                return errResult(size == 0 ? -1 : -2);
            }
            return okResult(getRaw(pos).deepCopy());
        }

        synchronized Value peekEnd(int idx) {
            if (size == 0) return errResult(-1);
            if (idx < 1 || idx > size) return errResult(-2);
            int pos = idx - 1;
            return okResult(getRaw(pos).deepCopy());
        }

        synchronized boolean set(int idx, Value val) {
            int pos = (idx <= 0) ? -idx : (size - idx);
            if (pos < 0 || pos >= size) return false;
            setRaw(pos, val.deepCopy());
            return true;
        }

        synchronized boolean swap() {
            if (size < 2) return false;
            Value a = getRaw(size - 1);
            Value b = getRaw(size - 2);
            setRaw(size - 1, b);
            setRaw(size - 2, a);
            return true;
        }

        synchronized boolean dup() {
            if (size == 0) return false;
            addLast(getRaw(size - 1).deepCopy());
            return true;
        }

        synchronized void clear() {
            Arrays.fill(buf, null);
            head = 0;
            size = 0;
        }
    }

    private static Value okResult(Value val) {
        Sequence s = new Sequence(2);
        s.add(Value.ONE);
        s.add(val);
        return Value.fromSeq(s);
    }

    private static Value errResult(int code) {
        Sequence s = new Sequence(2);
        s.add(Value.ZERO);
        s.add(Value.fromInt(code));
        return Value.fromSeq(s);
    }

    private static long extractHandle(Value v) {
        if (!v.isAtom()) return -1L;
        if (v.isInt()) return v.asInt();
        double d = v.asF64Raw();
        if (Double.isNaN(d) || Double.isInfinite(d) || Math.floor(d) != d) return -1L;
        return (long) d;
    }

    // =========================================================================
    // MAP DISPATCH METHODS (350..364)
    // =========================================================================

    private Value execMapNew(Value arg) {
        int initialSize = arg.isAtom() ? (int) Math.max(8, Math.min(arg.toIntCoerce(), 1 << 20)) : 8;
        long h = nextHandle.getAndIncrement();
        maps.put(h, new ManagedMap(initialSize));
        return Value.fromInt(h);
    }

    private Value execMapFree(Value arg) {
        long h = extractHandle(arg);
        return Value.fromInt(h > 0 && maps.remove(h) != null ? 1 : 0);
    }

    private Value execMapValid(Value arg) {
        long h = extractHandle(arg);
        return Value.fromInt(h > 0 && maps.containsKey(h) ? 1 : 0);
    }

    private Value execMapHas(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) return Value.ZERO;
        Sequence s = arg.asSeq();
        ManagedMap m = maps.get(extractHandle(s.get(0)));
        if (m == null) return Value.ZERO;
        return Value.fromInt(m.has(s.get(1)) ? 1 : 0);
    }

    private Value execMapGet(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) return Value.ZERO;
        Sequence s = arg.asSeq();
        Value defVal = s.length() >= 3 ? s.get(2) : Value.ZERO;
        ManagedMap m = maps.get(extractHandle(s.get(0)));
        if (m == null) return defVal;
        return m.get(s.get(1), defVal);
    }

    private Value execMapPut(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 3) return Value.ZERO;
        Sequence s = arg.asSeq();
        ManagedMap m = maps.get(extractHandle(s.get(0)));
        if (m == null) return Value.ZERO;
        m.put(s.get(1), s.get(2));
        return Value.ONE;
    }

    private Value execMapRemove(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) return Value.ZERO;
        Sequence s = arg.asSeq();
        ManagedMap m = maps.get(extractHandle(s.get(0)));
        if (m == null) return Value.ZERO;
        return Value.fromInt(m.remove(s.get(1)) ? 1 : 0);
    }

    private Value execMapClear(Value arg) {
        ManagedMap m = maps.get(extractHandle(arg));
        if (m == null) return Value.ZERO;
        m.clear();
        return Value.ONE;
    }

    private Value execMapSize(Value arg) {
        ManagedMap m = maps.get(extractHandle(arg));
        if (m == null) return Value.ZERO;
        return Value.fromInt(m.size());
    }

    private Value execMapKeys(Value arg) {
        long h;
        boolean sorted = false;
        if (arg.isSeq() && arg.asSeq().length() >= 1) {
            Sequence s = arg.asSeq();
            h = extractHandle(s.get(0));
            if (s.length() >= 2 && s.get(1).isAtom()) {
                sorted = s.get(1).toIntCoerce() != 0;
            }
        } else {
            h = extractHandle(arg);
        }
        ManagedMap m = maps.get(h);
        if (m == null) return Value.emptySeq();
        return m.keys(sorted);
    }

    private Value execMapValues(Value arg) {
        ManagedMap m = maps.get(extractHandle(arg));
        if (m == null) return Value.emptySeq();
        return m.values();
    }

    private Value execMapPairs(Value arg) {
        long h;
        boolean sorted = false;
        if (arg.isSeq() && arg.asSeq().length() >= 1) {
            Sequence s = arg.asSeq();
            h = extractHandle(s.get(0));
            if (s.length() >= 2 && s.get(1).isAtom()) {
                sorted = s.get(1).toIntCoerce() != 0;
            }
        } else {
            h = extractHandle(arg);
        }
        ManagedMap m = maps.get(h);
        if (m == null) return Value.emptySeq();
        return m.pairs(sorted);
    }

    private Value execMapClone(Value arg) {
        ManagedMap m = maps.get(extractHandle(arg));
        if (m == null) return Value.ZERO;
        long h = nextHandle.getAndIncrement();
        maps.put(h, m.copy());
        return Value.fromInt(h);
    }

    private Value execMapRehash(Value arg) {
        long h;
        int requestedSize = 0;
        if (arg.isSeq() && arg.asSeq().length() >= 1) {
            Sequence s = arg.asSeq();
            h = extractHandle(s.get(0));
            if (s.length() >= 2 && s.get(1).isAtom()) {
                requestedSize = (int) Math.max(0, Math.min(s.get(1).toIntCoerce(), 1 << 24));
            }
        } else {
            h = extractHandle(arg);
        }
        ManagedMap m = maps.get(h);
        if (m == null) return Value.ZERO;
        m.rehash(requestedSize);
        return Value.ONE;
    }

    private Value execMapStats(Value arg) {
        ManagedMap m = maps.get(extractHandle(arg));
        if (m == null) return Value.emptySeq();
        return m.stats();
    }

    // =========================================================================
    // STACK DISPATCH METHODS (365..376)
    // =========================================================================

    private Value execStackNew(Value arg) {
        int typ = arg.isAtom() ? (int) arg.toIntCoerce() : STACK_FILO;
        long h = nextHandle.getAndIncrement();
        stacks.put(h, new ManagedStack(typ));
        return Value.fromInt(h);
    }

    private Value execStackFree(Value arg) {
        long h = extractHandle(arg);
        return Value.fromInt(h > 0 && stacks.remove(h) != null ? 1 : 0);
    }

    private Value execStackValid(Value arg) {
        long h = extractHandle(arg);
        return Value.fromInt(h > 0 && stacks.containsKey(h) ? 1 : 0);
    }

    private Value execStackSize(Value arg) {
        ManagedStack st = stacks.get(extractHandle(arg));
        if (st == null) return Value.ZERO;
        return Value.fromInt(st.size());
    }

    private Value execStackPush(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) return Value.ZERO;
        Sequence s = arg.asSeq();
        ManagedStack st = stacks.get(extractHandle(s.get(0)));
        if (st == null) return Value.ZERO;
        st.push(s.get(1));
        return Value.ONE;
    }

    private Value execStackPop(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) return errResult(-2);
        Sequence s = arg.asSeq();
        ManagedStack st = stacks.get(extractHandle(s.get(0)));
        if (st == null) return errResult(-1);
        int idx = (int) s.get(1).toIntCoerce();
        return st.pop(idx);
    }

    private Value execStackAt(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) return errResult(-2);
        Sequence s = arg.asSeq();
        ManagedStack st = stacks.get(extractHandle(s.get(0)));
        if (st == null) return errResult(-1);
        int idx = (int) s.get(1).toIntCoerce();
        return st.at(idx);
    }

    private Value execStackPeekEnd(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 2) return errResult(-2);
        Sequence s = arg.asSeq();
        ManagedStack st = stacks.get(extractHandle(s.get(0)));
        if (st == null) return errResult(-1);
        int idx = (int) s.get(1).toIntCoerce();
        return st.peekEnd(idx);
    }

    private Value execStackSet(Value arg) {
        if (!arg.isSeq() || arg.asSeq().length() < 3) return Value.ZERO;
        Sequence s = arg.asSeq();
        ManagedStack st = stacks.get(extractHandle(s.get(0)));
        if (st == null) return Value.ZERO;
        int idx = (int) s.get(2).toIntCoerce();
        return Value.fromInt(st.set(idx, s.get(1)) ? 1 : 0);
    }

    private Value execStackSwap(Value arg) {
        ManagedStack st = stacks.get(extractHandle(arg));
        if (st == null) return Value.ZERO;
        return Value.fromInt(st.swap() ? 1 : 0);
    }

    private Value execStackDup(Value arg) {
        ManagedStack st = stacks.get(extractHandle(arg));
        if (st == null) return Value.ZERO;
        return Value.fromInt(st.dup() ? 1 : 0);
    }

    private Value execStackClear(Value arg) {
        ManagedStack st = stacks.get(extractHandle(arg));
        if (st == null) return Value.ZERO;
        st.clear();
        return Value.ONE;
    }
}
