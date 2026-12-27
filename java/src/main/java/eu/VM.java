package eu;

import eu.Bytecode.BuiltinId;
import eu.Bytecode.Instr;
import eu.Bytecode.Op;
import eu.Bytecode.Program;
import eu.Bytecode.RoutineProto;
import eu.machine.CollectionsModule;
import eu.machine.ConcurrencyModule;
import eu.machine.CryptoModule;
import eu.machine.FileSystemModule;
import eu.machine.HttpModule;
import eu.machine.JavaInteropModule;
import eu.machine.JsonModule;
import eu.machine.MachineModule;
import eu.machine.OfficeModule;
import eu.machine.PgSqlModule;
import eu.machine.RegexModule;
import eu.machine.SocketModule;
import eu.machine.SqliteModule;
import eu.machine.StdAccelModule;
import eu.machine.Utf8Module;
import eu.machine.XmlModule;

import java.io.*;
import java.net.InetAddress;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.*;

/**
 * Register-based Virtual Machine for Euphorix on JDK 25 (executing OpenEuphoria syntax).
 */
public final class VM {
    public static final int REGISTER_STACK_SIZE = 65536;
    public static final int MAX_CALL_FRAMES = 2048;

    private static final class VmAbortException extends RuntimeException {
        final int exitCode;
        VmAbortException(int exitCode) {
            super(null, null, true, false);
            this.exitCode = exitCode;
        }
    }

    private static final class VmThrowException extends RuntimeException {
        final Value thrown;
        VmThrowException(Value thrown) {
            super(null, null, true, false);
            this.thrown = thrown != null ? thrown : Value.NONE;
        }
    }

    private static final class TryHandler {
        int frameDepth;
        int catchIp;
        int catchAbsReg;

        void set(int frameDepth, int catchIp, int catchAbsReg) {
            this.frameDepth = frameDepth;
            this.catchIp = catchIp;
            this.catchAbsReg = catchAbsReg;
        }
    }

    public static final class ProfileStats {
        public final String routineName;
        public final String file;
        public long calls;
        public long selfNanos;
        public long totalNanos;
        int activeDepth;

        ProfileStats(String routineName, String file) {
            this.routineName = routineName;
            this.file = file;
        }
    }

    public static final class CallFrame {
        public RoutineProto routine;
        public int[] code;
        public int ip;
        public int baseReg;
        public int callerRetReg;
        public long enterNanos;
        public long childNanos;

        public CallFrame(RoutineProto routine, int ip, int baseReg, int callerRetReg) {
            this.routine = routine;
            this.code = (routine != null) ? routine.fastCode() : null;
            this.ip = ip;
            this.baseReg = baseReg;
            this.callerRetReg = callerRetReg;
        }

        public CallFrame copy() {
            return new CallFrame(routine, ip, baseReg, callerRetReg);
        }
    }

    public enum TaskState { READY, SUSPENDED, TERMINATED }

    public static final class TaskInfo {
        public long id;
        public long routineId = -1;
        public Value args = Value.EMPTY_SEQ;
        public Value schedule = Value.fromInt(0);
        public TaskState state = TaskState.SUSPENDED;
        public boolean started = false;
        public final ArrayList<CallFrame> frames = new ArrayList<>();
        public Value[] regs = null;
    }

    private static final int OP_LOAD_K          = 0;
    private static final int OP_LOAD_IMM        = 1;
    private static final int OP_LOAD_NONE       = 2;
    private static final int OP_MOVE            = 3;
    private static final int OP_GET_GLOBAL      = 4;
    private static final int OP_SET_GLOBAL      = 5;
    private static final int OP_TAKE_GLOBAL     = 6;
    private static final int OP_CHECK_TYPE      = 7;
    private static final int OP_ADD             = 8;
    private static final int OP_SUB             = 9;
    private static final int OP_MUL             = 10;
    private static final int OP_DIV             = 11;
    private static final int OP_CONCAT          = 12;
    private static final int OP_EQ              = 13;
    private static final int OP_NEQ             = 14;
    private static final int OP_LT              = 15;
    private static final int OP_LE              = 16;
    private static final int OP_GT              = 17;
    private static final int OP_GE              = 18;
    private static final int OP_AND             = 19;
    private static final int OP_OR              = 20;
    private static final int OP_XOR             = 21;
    private static final int OP_NEG             = 22;
    private static final int OP_NOT             = 23;
    private static final int OP_EQUAL_OBJ       = 24;
    private static final int OP_NEW_SEQ         = 25;
    private static final int OP_LEN             = 26;
    private static final int OP_GET_IDX         = 27;
    private static final int OP_SET_IDX         = 28;
    private static final int OP_GET_SLICE       = 29;
    private static final int OP_SET_SLICE       = 30;
    private static final int OP_JMP             = 31;
    private static final int OP_JMP_FALSE       = 32;
    private static final int OP_JMP_TRUE        = 33;
    private static final int OP_JMP_IF_NOT_NONE = 34;
    private static final int OP_FOR_PREP        = 35;
    private static final int OP_FOR_LOOP        = 36;
    private static final int OP_CALL            = 37;
    private static final int OP_BUILTIN         = 38;
    private static final int OP_PRINT_Q         = 39;
    private static final int OP_RETURN          = 40;
    private static final int OP_HALT            = 41;
    private static final int OP_PUSH_TRY        = 42;
    private static final int OP_POP_TRY         = 43;
    private static final int BID_FIND           = BuiltinId.Find.ordinal();
    private static final int OP_THROW           = 44;

    private Program prog;
    private Value[] fastConstants;
    private RoutineProto[] fastRoutines;
    private VarType[] fastGlobalTypes;
    private final String[] errBox = new String[1];

    // Unboxed parallel register bank: zero heap boxing for int48 & f64!
    private byte[]   regKind;
    private long[]   regInt;
    private double[] regF64;
    private Value[]  regSeq;

    private Value[] globals;
    private final CallFrame[] frameStack = new CallFrame[MAX_CALL_FRAMES];
    private int frameDepth = 0;
    private final TryHandler[] tryStack = new TryHandler[MAX_CALL_FRAMES];
    private int tryDepth = 0;
    private boolean profilingEnabled = false;
    private boolean tracingEnabled = false;
    private boolean profileReportPrinted = false;
    private final Map<RoutineProto, ProfileStats> profileStats = new LinkedHashMap<>();
    private final Map<String, List<String>> sourceLineCache = new HashMap<>();
    private String errorMsg = "";
    private String crashMsg = "";
    private final long startTimeNanos;
    private final Random rng;
    private boolean isForkedChild = false;

    // Shared or per-VM runtime tables
    private final Map<Long, RandomAccessFile> openFiles;
    private final Map<Long, java.nio.channels.FileLock> fileLocks;
    private final AtomicLong nextFileHandle;
    private final Map<Long, List<Integer>> atomCleanups;
    // Pure-Java managed virtual memory blocks for allocate/free/peek/poke (zero FFM/native calls)
    private final NavigableMap<Long, byte[]> memBlocks;
    private final AtomicLong nextVirtAddr;

    private final Map<String, String> envOverrides;
    private final Set<String> envUnset;


    // Modular O(1) machine_func / machine_proc dispatch table (shared across forked workers & virtual threads)
    private static final int MAX_MACHINE_ID = 512;
    private final MachineModule[] machineModules;
    private Value lastReturnValue = Value.NONE;

    private final Map<Long, TaskInfo> tasks = new ConcurrentHashMap<>();
    private final List<Long> taskIdsOrder = new ArrayList<>();
    private long nextTaskId = 1;
    private long currentTaskId = 0;
    private volatile Path currentWorkingDir;

    public Path resolvePath(String pStr) {
        if (pStr == null || pStr.isEmpty()) return currentWorkingDir;
        Path p = Path.of(pStr);
        if (p.isAbsolute()) return p.normalize();
        return currentWorkingDir.resolve(p).normalize();
    }


    public Map<Long, RandomAccessFile> getOpenFiles() { return openFiles; }
    public Map<Long, java.nio.channels.FileLock> getFileLocks() { return fileLocks; }
    public Path getCurrentWorkingDir() { return currentWorkingDir; }
    public void setCurrentWorkingDir(Path dir) { this.currentWorkingDir = dir; }

    public void registerMachineModule(MachineModule module) {
        for (int id : module.handledIds()) {
            if (id >= 0 && id < MAX_MACHINE_ID) {
                machineModules[id] = module;
            }
        }
    }

    private void registerDefaultMachineModules() {
        registerMachineModule(new FileSystemModule());
        registerMachineModule(new RegexModule());
        registerMachineModule(new SocketModule());
        registerMachineModule(new HttpModule());
        registerMachineModule(new JsonModule());
        registerMachineModule(new XmlModule());
        registerMachineModule(new Utf8Module());
        try {
            registerMachineModule(new SqliteModule());
        } catch (LinkageError ignored) {}
        try {
            registerMachineModule(new PgSqlModule());
        } catch (LinkageError ignored) {}
        registerMachineModule(new JavaInteropModule());
        registerMachineModule(new ConcurrencyModule());
        registerMachineModule(new OfficeModule());
        registerMachineModule(new CryptoModule());
        registerMachineModule(new CollectionsModule());
        registerMachineModule(new StdAccelModule());
        registerMachineModule(new eu.machine.MailModule());
        // Discover any optional external MachineModule plugins via ServiceLoader
        for (MachineModule ext : ServiceLoader.load(MachineModule.class)) {
            registerMachineModule(ext);
        }
    }

    public Thread spawnForkedWorker(long pid, int destAbsReg) {
        VM childVm = new VM(this, destAbsReg);
        return Thread.ofVirtual().name("eui-worker-" + pid).start(childVm::resumeExecution);
    }

    public VM() {
        this.regKind = new byte[REGISTER_STACK_SIZE];
        this.regInt = new long[REGISTER_STACK_SIZE];
        this.regF64 = new double[REGISTER_STACK_SIZE];
        this.regSeq = new Value[REGISTER_STACK_SIZE];
        this.globals = new Value[0];
        this.startTimeNanos = System.nanoTime();
        this.rng = new Random(123456789L);

        this.openFiles = new ConcurrentHashMap<>();
        this.fileLocks = new ConcurrentHashMap<>();
        this.nextFileHandle = new AtomicLong(3);
        this.atomCleanups = new ConcurrentHashMap<>();
        this.memBlocks = new ConcurrentSkipListMap<>();
        this.nextVirtAddr = new AtomicLong(0x1000_0000L);

        this.envOverrides = new ConcurrentHashMap<>();
        this.envUnset = ConcurrentHashMap.newKeySet();

        this.machineModules = new MachineModule[MAX_MACHINE_ID];
        registerDefaultMachineModules();
        this.currentWorkingDir = Path.of(System.getProperty("user.dir", ".")).toAbsolutePath().normalize();
    }

    private VM(VM parent, int childResultAbsReg) {
        this.prog = parent.prog;
        this.fastConstants = parent.fastConstants;
        this.fastRoutines = parent.fastRoutines;
        this.fastGlobalTypes = parent.fastGlobalTypes;
        this.startTimeNanos = parent.startTimeNanos;
        this.rng = new Random(123456789L ^ System.nanoTime());
        this.isForkedChild = true;
        this.crashMsg = parent.crashMsg;

        // Deep-copy globals & registers so child thread has independent Sequence refCounts
        this.globals = new Value[parent.globals.length];
        for (int i = 0; i < parent.globals.length; i++) {
            Value copy = deepCopyValue(parent.globals[i]);
            copy.retain();
            this.globals[i] = copy;
        }

        this.regKind = new byte[REGISTER_STACK_SIZE];
        this.regInt = new long[REGISTER_STACK_SIZE];
        this.regF64 = new double[REGISTER_STACK_SIZE];
        this.regSeq = new Value[REGISTER_STACK_SIZE];
        int maxActiveReg = childResultAbsReg + 1;
        if (parent.frameDepth > 0) {
            CallFrame top = parent.frameStack[parent.frameDepth - 1];
            maxActiveReg = Math.max(maxActiveReg, top.baseReg + top.routine.maxRegs + 4);
        }
        maxActiveReg = Math.min(maxActiveReg, REGISTER_STACK_SIZE);
        for (int i = 0; i < maxActiveReg; i++) {
            byte k = parent.regKind[i];
            if (k == Value.KIND_INT) {
                this.regKind[i] = Value.KIND_INT;
                this.regInt[i] = parent.regInt[i];
            } else if (k == Value.KIND_F64) {
                this.regKind[i] = Value.KIND_F64;
                this.regF64[i] = parent.regF64[i];
            } else if (k == Value.KIND_SEQ) {
                Value copy = deepCopyValue(parent.regSeq[i]);
                copy.retain();
                this.regKind[i] = Value.KIND_SEQ;
                this.regSeq[i] = copy;
            }
        }
        setRegInt(childResultAbsReg, 0L);

        for (int i = 0; i < parent.frameDepth; i++) {
            CallFrame cf = parent.frameStack[i];
            pushFrame(cf.routine, cf.ip, cf.baseReg, cf.callerRetReg);
        }

        // Share I/O and resource tables with parent
        this.openFiles = parent.openFiles;
        this.fileLocks = parent.fileLocks;
        this.nextFileHandle = parent.nextFileHandle;
        this.atomCleanups = parent.atomCleanups;
        this.memBlocks = parent.memBlocks;
        this.nextVirtAddr = parent.nextVirtAddr;
        this.envOverrides = parent.envOverrides;
        this.envUnset = parent.envUnset;
        this.machineModules = parent.machineModules;
        this.currentWorkingDir = parent.currentWorkingDir;
    }

    private VM(VM parent, RoutineProto routine) {
        this(parent, routine, false);
    }

    private VM(VM parent, RoutineProto routine, boolean isolatedGlobals) {
        this.prog = parent.prog;
        this.fastConstants = parent.fastConstants;
        this.fastRoutines = parent.fastRoutines;
        this.fastGlobalTypes = parent.fastGlobalTypes;
        this.startTimeNanos = parent.startTimeNanos;
        this.rng = parent.rng;
        this.isForkedChild = isolatedGlobals;
        this.crashMsg = parent.crashMsg;

        if (isolatedGlobals) {
            this.globals = new Value[parent.globals.length];
            for (int i = 0; i < parent.globals.length; i++) {
                Value copy = deepCopyValue(parent.globals[i]);
                copy.retain();
                this.globals[i] = copy;
            }
        } else {
            // Share globals directly with parent so GUI callbacks can read/write global variables!
            this.globals = parent.globals;
        }

        this.regKind = new byte[REGISTER_STACK_SIZE];
        this.regInt = new long[REGISTER_STACK_SIZE];
        this.regF64 = new double[REGISTER_STACK_SIZE];
        this.regSeq = new Value[REGISTER_STACK_SIZE];

        // Share I/O and resource tables with parent
        this.openFiles = parent.openFiles;
        this.fileLocks = parent.fileLocks;
        this.nextFileHandle = parent.nextFileHandle;
        this.atomCleanups = parent.atomCleanups;
        this.memBlocks = parent.memBlocks;
        this.nextVirtAddr = parent.nextVirtAddr;
        this.envOverrides = parent.envOverrides;
        this.envUnset = parent.envUnset;
        this.machineModules = parent.machineModules;
        this.currentWorkingDir = parent.currentWorkingDir;
    }


    public synchronized Value invokeRoutine(int rid, List<Value> args) {
        this.errorMsg = "";
        if (rid < 1 || rid >= prog.routines.size()) return Value.fromInt(0);
        RoutineProto target = prog.routines.get(rid);
        VM cbVm = new VM(this, target);
        int base = 0;
        int passCount = Math.min(target.arity, args != null ? args.size() : 0);
        for (int i = 0; i < passCount; i++) {
            cbVm.setReg(base + i, args.get(i));
        }
        for (int i = passCount; i < target.arity; i++) {
            cbVm.setReg(base + i, Value.NONE);
        }
        cbVm.frameDepth = 0;
        cbVm.pushFrame(target, 0, base, 0);
        try {
            boolean ok = cbVm.runLoop();
            if (!ok || !cbVm.errorMsg.isEmpty()) {
                this.errorMsg = !cbVm.errorMsg.isEmpty() ? cbVm.errorMsg : "Laufzeitfehler in Routine " + target.name;
                return Value.NONE;
            }
            Value ret = cbVm.lastReturnValue;
            if (ret == null || ret.isNone()) ret = cbVm.getReg(0);
            return ret != null && !ret.isNone() ? ret : Value.fromInt(0);
        } catch (VmAbortException ab) {
            System.exit(ab.exitCode);
            return Value.fromInt(ab.exitCode);
        } catch (Throwable t) {
            this.errorMsg = (t.getMessage() != null && !t.getMessage().isEmpty()) ? t.getMessage() : t.toString();
            return Value.NONE;
        }
    }

    public Value runRoutineDirectly(int rid, List<Value> args) {
        if (rid < 0 || rid >= prog.routines.size()) return Value.fromInt(0);
        RoutineProto target = prog.routines.get(rid);
        VM threadVm = new VM(this, target, true);
        int base = 0;
        int passCount = Math.min(target.arity, args != null ? args.size() : 0);
        for (int i = 0; i < passCount; i++) {
            threadVm.setReg(base + i, deepCopyValue(args.get(i)));
        }
        for (int i = passCount; i < target.arity; i++) {
            threadVm.setReg(base + i, Value.NONE);
        }
        threadVm.frameDepth = 0;
        threadVm.pushFrame(target, 0, base, 0);
        try {
            threadVm.runLoop();
            Value ret = threadVm.lastReturnValue;
            if (ret == null || ret.isNone()) ret = threadVm.getReg(0);
            return (ret != null && !ret.isNone()) ? ret : Value.fromInt(0);
        } catch (VmAbortException ab) {
            return Value.fromInt(ab.exitCode);
        } catch (Throwable t) {
            return Value.fromInt(0);
        }
    }

    public static Value deepCopyValue(Value v) {
        if (v == null || !v.isSeq()) {
            return v == null ? Value.NONE : v;
        }
        Sequence src = v.asSeq();
        int len = src.size();
        Sequence dst = new Sequence(len);
        dst.regexId = src.regexId;
        if (src.cleanupRids != null) {
            dst.cleanupRids = new ArrayList<>(src.cleanupRids);
        }
        for (int i = 0; i < len; i++) {
            dst.setElement(i, deepCopyValue(src.get(i)));
        }
        return Value.fromSeq(dst);
    }

    public String error() {
        return errorMsg;
    }

    public void setProfilingEnabled(boolean enabled) {
        this.profilingEnabled = enabled;
    }

    public boolean isProfilingEnabled() {
        return profilingEnabled;
    }

    public void setTracingEnabled(boolean enabled) {
        this.tracingEnabled = enabled;
    }

    public void printProfileReport(PrintStream out) {
        if (profileStats.isEmpty() || profileReportPrinted) return;
        profileReportPrinted = true;
        List<ProfileStats> rows = new ArrayList<>(profileStats.values());
        rows.sort((a, b) -> Long.compare(b.selfNanos, a.selfNanos));
        long totalSelf = 0L;
        for (ProfileStats ps : rows) totalSelf += ps.selfNanos;
        if (totalSelf <= 0) totalSelf = 1L;

        out.println("\n=== Euphorix VM Profiler Report ===");
        out.printf("%-34s %10s %12s %12s %8s  %s%n",
                "Routine", "Calls", "Self (ms)", "Total (ms)", "Self %", "Datei");
        out.println("----------------------------------------------------------------------------------------------");
        int limit = Math.min(rows.size(), 40);
        for (int i = 0; i < limit; i++) {
            ProfileStats ps = rows.get(i);
            double selfMs = ps.selfNanos / 1_000_000.0;
            double totMs = ps.totalNanos / 1_000_000.0;
            double pct = (ps.selfNanos * 100.0) / totalSelf;
            String fname = ps.file != null && !ps.file.isEmpty() ? Path.of(ps.file).getFileName().toString() : "";
            out.printf("%-34s %10d %12.3f %12.3f %7.1f%%  %s%n",
                    truncateName(ps.routineName, 34), ps.calls, selfMs, totMs, pct, fname);
        }
        out.printf("----------------------------------------------------------------------------------------------%n");
        out.printf("Gesamt: %d Routinen profiliert, %.3f ms gemessene Laufzeit.%n",
                rows.size(), totalSelf / 1_000_000.0);
    }

    private static String truncateName(String s, int max) {
        if (s == null) return "";
        return s.length() <= max ? s : s.substring(0, max - 3) + "...";
    }

    private void profileEnter(CallFrame cf) {
        long now = System.nanoTime();
        cf.enterNanos = now;
        cf.childNanos = 0L;
        if (cf.routine != null) {
            ProfileStats ps = profileStats.computeIfAbsent(cf.routine,
                    r -> new ProfileStats(r.ns != null && !r.ns.isEmpty() ? r.ns + ":" + r.name : r.name, r.file));
            ps.calls++;
            ps.activeDepth++;
        }
    }

    private void profileExit(CallFrame cf, CallFrame parent) {
        if (cf == null || cf.enterNanos == 0L) return;
        long elapsed = Math.max(0L, System.nanoTime() - cf.enterNanos);
        long self = Math.max(0L, elapsed - cf.childNanos);
        if (cf.routine != null) {
            ProfileStats ps = profileStats.get(cf.routine);
            if (ps != null) {
                ps.selfNanos += self;
                ps.activeDepth = Math.max(0, ps.activeDepth - 1);
                if (ps.activeDepth == 0) {
                    ps.totalNanos += elapsed;
                }
            }
        }
        if (parent != null) {
            parent.childNanos += elapsed;
        }
    }

    private CallFrame pushFrame(RoutineProto routine, int ip, int baseReg, int callerRetReg) {
        CallFrame cf = frameStack[frameDepth];
        if (cf == null) {
            cf = new CallFrame(routine, ip, baseReg, callerRetReg);
            frameStack[frameDepth] = cf;
        } else {
            cf.routine = routine;
            cf.code = routine.fastCode();
            cf.ip = ip;
            cf.baseReg = baseReg;
            cf.callerRetReg = callerRetReg;
            cf.enterNanos = 0L;
            cf.childNanos = 0L;
        }
        frameDepth++;
        if (profilingEnabled) {
            profileEnter(cf);
        }
        if (tracingEnabled && routine != null) {
            int ln = (!routine.lines.isEmpty()) ? routine.lines.get(0) : 0;
            System.err.printf("[TRACE] -> %s (%s:%d)%n", routine.name,
                    routine.file != null ? routine.file : "", ln);
        }
        return cf;
    }

    private Value getReg(int absIdx) {
        return switch (regKind[absIdx]) {
            case Value.KIND_INT -> Value.fromInt(regInt[absIdx]);
            case Value.KIND_F64 -> Value.fromF64(regF64[absIdx]);
            case Value.KIND_SEQ -> regSeq[absIdx];
            default -> Value.NONE;
        };
    }

    private void setRegInt(int absIdx, long v) {
        if (regKind[absIdx] == Value.KIND_SEQ) {
            regSeq[absIdx].release();
            regSeq[absIdx] = null;
        }
        if (((v << 16) >> 16) == v) {
            regKind[absIdx] = Value.KIND_INT;
            regInt[absIdx] = v;
        } else {
            regKind[absIdx] = Value.KIND_F64;
            regF64[absIdx] = (double) v;
        }
    }

    private void setRegF64(int absIdx, double d) {
        if (regKind[absIdx] == Value.KIND_SEQ) {
            regSeq[absIdx].release();
            regSeq[absIdx] = null;
        }
        regKind[absIdx] = Value.KIND_F64;
        regF64[absIdx] = d;
    }

    private void setReg(int absIdx, Value newVal) {
        if (newVal == null) {
            if (regKind[absIdx] == Value.KIND_SEQ) {
                regSeq[absIdx].release();
                regSeq[absIdx] = null;
            }
            regKind[absIdx] = Value.KIND_NONE;
            return;
        }
        byte nk = newVal.kind;
        if (nk == Value.KIND_INT) {
            if (regKind[absIdx] == Value.KIND_SEQ) {
                regSeq[absIdx].release();
                regSeq[absIdx] = null;
            }
            regKind[absIdx] = Value.KIND_INT;
            regInt[absIdx] = newVal.intVal;
        } else if (nk == Value.KIND_F64) {
            if (regKind[absIdx] == Value.KIND_SEQ) {
                regSeq[absIdx].release();
                regSeq[absIdx] = null;
            }
            regKind[absIdx] = Value.KIND_F64;
            regF64[absIdx] = newVal.floatVal;
        } else if (nk == Value.KIND_SEQ) {
            newVal.retain();
            if (regKind[absIdx] == Value.KIND_SEQ) {
                regSeq[absIdx].release();
            }
            regKind[absIdx] = Value.KIND_SEQ;
            regSeq[absIdx] = newVal;
        } else {
            if (regKind[absIdx] == Value.KIND_SEQ) {
                regSeq[absIdx].release();
                regSeq[absIdx] = null;
            }
            regKind[absIdx] = Value.KIND_NONE;
        }
    }

    private void setGlobal(int gidx, Value newVal) {
        if (newVal == null) newVal = Value.NONE;
        newVal.retain();
        Value old = globals[gidx];
        if (old != null) {
            old.release();
        }
        globals[gidx] = newVal;
    }

    private Sequence ensureUniqueReg(int absIdx) {
        Value v = regSeq[absIdx];
        Sequence s = v.seqVal;
        if (!s.immutable && s.refCount <= 1) {
            return s;
        }
        Sequence cloned = new Sequence(s);
        setReg(absIdx, Value.fromSeq(cloned));
        return cloned;
    }

    private String readSourceLine(String filePath, int lineNo) {
        if (filePath == null || filePath.isEmpty() || lineNo <= 0 || filePath.startsWith("<")) return null;
        List<String> lines = sourceLineCache.get(filePath);
        if (lines == null) {
            try {
                Path p = Path.of(filePath);
                if (Files.isRegularFile(p)) {
                    lines = Files.readAllLines(p, StandardCharsets.UTF_8);
                } else {
                    lines = Collections.emptyList();
                }
            } catch (Exception ignored) {
                lines = Collections.emptyList();
            }
            sourceLineCache.put(filePath, lines);
        }
        if (lineNo <= lines.size()) {
            return lines.get(lineNo - 1);
        }
        return null;
    }

    private String formatRuntimeErrorWithStack(CallFrame frame, String msg) {
        int line = 0;
        if (frame != null && frame.routine != null) {
            int idx = frame.ip - 1;
            if (idx >= 0 && idx < frame.routine.lines.size()) {
                line = frame.routine.lines.get(idx);
            }
        }
        String rname = (frame != null && frame.routine != null) ? frame.routine.name : "<vm>";
        StringBuilder sb = new StringBuilder();
        if (crashMsg != null && !crashMsg.isEmpty()) {
            sb.append(String.format("[Laufzeitfehler in %s, Zeile %d] %s (%s)", rname, line, crashMsg, msg));
        } else {
            sb.append(String.format("[Laufzeitfehler in %s, Zeile %d] %s", rname, line, msg));
        }

        // Append full call stack trace with filenames, line numbers, and source snippet
        if (frameDepth > 0) {
            sb.append("\nStacktrace:");
            for (int d = frameDepth - 1; d >= 0; d--) {
                CallFrame cf = frameStack[d];
                if (cf == null || cf.routine == null) continue;
                int cfLine = 0;
                int idx = cf.ip - 1;
                if (idx >= 0 && idx < cf.routine.lines.size()) {
                    cfLine = cf.routine.lines.get(idx);
                }
                String fn = (cf.routine.ns != null && !cf.routine.ns.isEmpty())
                        ? cf.routine.ns + ":" + cf.routine.name
                        : cf.routine.name;
                String file = (cf.routine.file != null && !cf.routine.file.isEmpty()) ? cf.routine.file : "<unknown>";
                sb.append(String.format("\n  at %s (%s:%d)", fn, file, cfLine));
                if (d == frameDepth - 1) {
                    String srcLine = readSourceLine(file, cfLine);
                    if (srcLine != null && !srcLine.isBlank()) {
                        sb.append("\n     > ").append(srcLine.trim());
                    }
                }
            }
        }
        return sb.toString();
    }

    private void runtimeError(CallFrame frame, String msg) {
        String fullMsg = formatRuntimeErrorWithStack(frame, msg);
        if (tryDepth > 0) {
            throw new VmThrowException(Value.fromString(fullMsg));
        }
        errorMsg = fullMsg;
    }

    private static String formatThrownValue(Value v) {
        if (v == null || v.isNone()) return "<none>";
        if (v.isSeq()) {
            String s = v.formatDebug();
            if (s.length() >= 2 && s.startsWith("\"") && s.endsWith("\"")) {
                return v.toUtf8String();
            }
            return s;
        }
        return v.formatDebug();
    }

    public boolean switchToNextTask() {
        if (taskIdsOrder.isEmpty()) return false;

        int curPos = 0;
        for (int i = 0; i < taskIdsOrder.size(); i++) {
            if (taskIdsOrder.get(i) == currentTaskId) {
                curPos = i;
                break;
            }
        }

        long nextTid = -1;
        int n = taskIdsOrder.size();
        for (int offset = 1; offset <= n; offset++) {
            int idx = (curPos + offset) % n;
            long tid = taskIdsOrder.get(idx);
            TaskInfo t = tasks.get(tid);
            if (t != null && t.state == TaskState.READY) {
                nextTid = tid;
                break;
            }
        }

        if (nextTid == -1) {
            return false;
        }
        if (nextTid == currentTaskId) {
            return true;
        }

        // Save current task state if it is still alive
        TaskInfo curTask = tasks.get(currentTaskId);
        if (curTask != null && curTask.state != TaskState.TERMINATED && frameDepth > 0) {
            curTask.frames.clear();
            for (int i = 0; i < frameDepth; i++) {
                curTask.frames.add(frameStack[i].copy());
            }
            if (curTask.regs != null) {
                for (int i = 0; i < REGISTER_STACK_SIZE; i++) {
                    if (curTask.regs[i] != null) curTask.regs[i].release();
                }
            }
            curTask.regs = new Value[REGISTER_STACK_SIZE];
            for (int i = 0; i < REGISTER_STACK_SIZE; i++) {
                Value rv = getReg(i);
                curTask.regs[i] = rv;
                rv.retain();
            }
        }

        currentTaskId = nextTid;
        TaskInfo nextTask = tasks.get(nextTid);
        if (!nextTask.started) {
            nextTask.started = true;
            for (int i = 0; i < REGISTER_STACK_SIZE; i++) {
                setReg(i, Value.NONE);
            }
            JavaInterop.setActiveVm(this);
            frameDepth = 0;
            RoutineProto target = prog.routines.get((int) nextTask.routineId);
            if (nextTask.args.isSeq()) {
                Sequence s = nextTask.args.asSeq();
                for (int i = 0; i < s.size() && i < target.arity; i++) {
                    setReg(i, s.get(i));
                }
            }
            pushFrame(target, 0, 0, 0);
        } else {
            JavaInterop.setActiveVm(this);
            frameDepth = 0;
            for (CallFrame cf : nextTask.frames) {
                pushFrame(cf.routine, cf.ip, cf.baseReg, cf.callerRetReg);
            }
            for (int i = 0; i < REGISTER_STACK_SIZE; i++) {
                setReg(i, nextTask.regs[i]);
            }
        }

        return true;
    }

    public boolean execute(Program prog) {
        this.prog = prog;
        this.errorMsg = "";
        this.fastConstants = prog.constants.toArray(new Value[0]);
        for (Value c : this.fastConstants) {
            if (c != null && c.kind == Value.KIND_SEQ && c.seqVal != null && !c.seqVal.immutable) {
                c.seqVal.markImmutable();
            }
        }
        this.fastRoutines = prog.routines.toArray(new RoutineProto[0]);
        int numGlobals = prog.globals.size();
        this.fastGlobalTypes = new VarType[numGlobals];
        for (int i = 0; i < numGlobals; i++) {
            this.fastGlobalTypes[i] = prog.globals.get(i).type;
        }

        tasks.clear();
        taskIdsOrder.clear();
        nextTaskId = 1;
        currentTaskId = 0;

        TaskInfo mainTask = new TaskInfo();
        mainTask.id = 0;
        mainTask.state = TaskState.READY;
        mainTask.started = true;
        tasks.put(0L, mainTask);
        taskIdsOrder.add(0L);

        if (this.globals.length < numGlobals) {
            Value[] nextGlobals = new Value[numGlobals];
            Arrays.fill(nextGlobals, Value.NONE);
            System.arraycopy(this.globals, 0, nextGlobals, 0, this.globals.length);
            this.globals = nextGlobals;
        }
        for (int i = 0; i < numGlobals; i++) {
            setGlobal(i, prog.globals.get(i).initialValue);
        }

        JavaInterop.setActiveVm(this);
        frameDepth = 0;
        tryDepth = 0;
        RoutineProto mainProto = prog.routines.get(0);
        pushFrame(mainProto, 0, 0, 0);

        try {
            boolean ok = runLoop();
            if (profilingEnabled) {
                while (frameDepth > 0) {
                    CallFrame top = frameStack[--frameDepth];
                    CallFrame parent = frameDepth > 0 ? frameStack[frameDepth - 1] : null;
                    profileExit(top, parent);
                }
                printProfileReport(System.err);
            }
            return ok;
        } catch (VmAbortException ab) {
            if (profilingEnabled) {
                while (frameDepth > 0) {
                    CallFrame top = frameStack[--frameDepth];
                    CallFrame parent = frameDepth > 0 ? frameStack[frameDepth - 1] : null;
                    profileExit(top, parent);
                }
                printProfileReport(System.err);
            }
            System.exit(ab.exitCode);
            return true;
        }
    }

    private void resumeExecution() {
        try {
            if (!runLoop() && !errorMsg.isEmpty()) {
                System.err.println(errorMsg);
            }
        } catch (VmAbortException ignored) {
            // Normal exit for forked background worker thread via abort(code)
        } catch (Throwable t) {
            if (!errorMsg.isEmpty()) {
                System.err.println(errorMsg);
            } else {
                System.err.println("Worker thread error: " + t.getMessage());
            }
        }
    }

    private void setRegBool(int absIdx, boolean b) {
        if (regKind[absIdx] == Value.KIND_SEQ) {
            regSeq[absIdx].release();
            regSeq[absIdx] = null;
        }
        regKind[absIdx] = Value.KIND_INT;
        regInt[absIdx] = b ? 1L : 0L;
    }

    private void copyReg(int dst, int src) {
        final byte sk = regKind[src];
        if (sk == Value.KIND_INT) {
            if (regKind[dst] == Value.KIND_SEQ) { regSeq[dst].release(); regSeq[dst] = null; }
            regKind[dst] = Value.KIND_INT;
            regInt[dst] = regInt[src];
        } else if (sk == Value.KIND_F64) {
            if (regKind[dst] == Value.KIND_SEQ) { regSeq[dst].release(); regSeq[dst] = null; }
            regKind[dst] = Value.KIND_F64;
            regF64[dst] = regF64[src];
        } else if (sk == Value.KIND_SEQ) {
            final Value sv = regSeq[src];
            if (!sv.seqVal.immutable) sv.seqVal.refCount++;
            if (regKind[dst] == Value.KIND_SEQ) { regSeq[dst].release(); }
            regKind[dst] = Value.KIND_SEQ;
            regSeq[dst] = sv;
        } else {
            if (regKind[dst] == Value.KIND_SEQ) { regSeq[dst].release(); regSeq[dst] = null; }
            regKind[dst] = Value.KIND_NONE;
        }
    }

    private boolean execBinopSlow(int op, int ra, int rb, int rc, CallFrame frame, int ip) {
        final byte kb = regKind[rb], kc = regKind[rc];
        if ((kb == Value.KIND_INT || kb == Value.KIND_F64) && (kc == Value.KIND_INT || kc == Value.KIND_F64)) {
            final double da = (kb == Value.KIND_INT) ? (double) regInt[rb] : regF64[rb];
            final double db = (kc == Value.KIND_INT) ? (double) regInt[rc] : regF64[rc];
            switch (op) {
                case OP_ADD -> { setRegF64(ra, da + db); return true; }
                case OP_SUB -> { setRegF64(ra, da - db); return true; }
                case OP_MUL -> { setRegF64(ra, da * db); return true; }
                case OP_DIV -> {
                    if (db == 0.0) { frame.ip = ip; runtimeError(frame, "Division durch 0 (attempt to divide by 0)"); return false; }
                    setRegF64(ra, da / db); return true;
                }
                case OP_EQ  -> { setRegBool(ra, da == db); return true; }
                case OP_NEQ -> { setRegBool(ra, da != db); return true; }
                case OP_LT  -> { setRegBool(ra, da <  db); return true; }
                case OP_LE  -> { setRegBool(ra, da <= db); return true; }
                case OP_GT  -> { setRegBool(ra, da >  db); return true; }
                case OP_GE  -> { setRegBool(ra, da >= db); return true; }
                case OP_AND -> { setRegBool(ra, da != 0.0 && db != 0.0); return true; }
                case OP_OR  -> { setRegBool(ra, da != 0.0 || db != 0.0); return true; }
                case OP_XOR -> { setRegBool(ra, (da != 0.0) ^ (db != 0.0)); return true; }
            }
        }
        Value.BinOp bop = switch (op) {
            case OP_ADD -> Value.BinOp.Add;
            case OP_SUB -> Value.BinOp.Sub;
            case OP_MUL -> Value.BinOp.Mul;
            case OP_DIV -> Value.BinOp.Div;
            case OP_EQ  -> Value.BinOp.Eq;
            case OP_NEQ -> Value.BinOp.Neq;
            case OP_LT  -> Value.BinOp.Lt;
            case OP_LE  -> Value.BinOp.Le;
            case OP_GT  -> Value.BinOp.Gt;
            case OP_GE  -> Value.BinOp.Ge;
            case OP_AND -> Value.BinOp.And;
            case OP_OR  -> Value.BinOp.Or;
            case OP_XOR -> Value.BinOp.Xor;
            default     -> Value.BinOp.Add;
        };
        errBox[0] = null;
        Value res = Value.evalBinop(bop, getReg(rb), getReg(rc), errBox);
        if (errBox[0] != null) {
            frame.ip = ip;
            runtimeError(frame, errBox[0]);
            return false;
        }
        setReg(ra, res);
        return true;
    }

    private boolean execUnarySlow(int op, int ra, int rb, CallFrame frame, int ip) {
        final byte kb = regKind[rb];
        if (kb == Value.KIND_F64) {
            if (op == OP_NEG) setRegF64(ra, -regF64[rb]);
            else setRegBool(ra, regF64[rb] == 0.0);
            return true;
        }
        errBox[0] = null;
        Value res = Value.evalUnary(op == OP_NEG ? Value.UnaryOp.Neg : Value.UnaryOp.Not, getReg(rb), errBox);
        if (errBox[0] != null) {
            frame.ip = ip;
            runtimeError(frame, errBox[0]);
            return false;
        }
        setReg(ra, res);
        return true;
    }

    private boolean execGetSlice(int ra, int rb, int idxReg, CallFrame frame, int ip) {
        if (regKind[rb] != Value.KIND_SEQ) {
            frame.ip = ip;
            runtimeError(frame, "Slicing 's[a..b]' auf ein Atom angewendet");
            return false;
        }
        final Value startVal = getReg(idxReg);
        final Value endVal = getReg(idxReg + 1);
        if (!startVal.isAtom() || !endVal.isAtom()) {
            frame.ip = ip;
            runtimeError(frame, "Slice-Grenzen müssen Atome sein");
            return false;
        }
        final Sequence s = regSeq[rb].seqVal;
        final long a = startVal.toIntCoerce();
        final long b = endVal.toIntCoerce();
        final int len = s.len;
        if (a == b + 1 && a >= 1 && a <= len + 1) {
            setReg(ra, Value.emptySeq());
            return true;
        }
        if (a < 1 || b < a || b > len) {
            frame.ip = ip;
            runtimeError(frame, String.format("Slice [%d..%d] außerhalb des Bereichs 1..%d", a, b, len));
            return false;
        }
        final int sliceLen = (int) (b - a + 1);
        final Sequence out = new Sequence(sliceLen);
        final int start0 = (int) (a - 1);
        for (int i = 0; i < sliceLen; i++) {
            out.add(s.data[start0 + i]);
        }
        setReg(ra, Value.fromSeq(out));
        return true;
    }

    private boolean execSetSlice(int targetReg, int idxReg, int rc, CallFrame frame, int ip) {
        if (regKind[targetReg] != Value.KIND_SEQ) {
            frame.ip = ip;
            runtimeError(frame, "Slice-Zuweisung 's[a..b] = x' auf ein Atom angewendet");
            return false;
        }
        final Value startVal = getReg(idxReg);
        final Value endVal = getReg(idxReg + 1);
        final Value rhs = getReg(rc);
        final Sequence s = ensureUniqueReg(targetReg);
        final long a = startVal.toIntCoerce();
        final long b = endVal.toIntCoerce();
        final int len = s.len;
        if (a < 1 || b < a - 1 || b > len) {
            frame.ip = ip;
            runtimeError(frame, "Slice-Grenzen bei Zuweisung außerhalb des gültigen Bereichs");
            return false;
        }
        final int sliceLen = (int) (b - a + 1);
        if (rhs.isAtom()) {
            for (int i = 0; i < sliceLen; i++) {
                s.set((int) (a - 1) + i, rhs);
            }
        } else if (rhs.isSeq()) {
            s.replaceRange((int) (a - 1), (int) b, rhs.seqVal);
        }
        return true;
    }

    private boolean execCheckTypeBuiltin(int ra, int bx, CallFrame frame, int ip) {
        final byte k = regKind[ra];
        boolean okType;
        if (bx == 0) {
            okType = (k != Value.KIND_NONE);
        } else if (bx == 1) {
            okType = (k == Value.KIND_INT || k == Value.KIND_F64);
        } else if (bx == 2) {
            if (k == Value.KIND_INT) okType = true;
            else if (k == Value.KIND_F64) {
                double d = regF64[ra];
                okType = (Math.floor(d) == d && d >= (double) Value.INT48_MIN && d <= (double) Value.INT48_MAX);
            } else okType = false;
        } else {
            okType = (k == Value.KIND_SEQ);
        }
        if (!okType) {
            frame.ip = ip;
            VarType vt = VarType.fromCode(bx);
            runtimeError(frame, "Typfehler (type_check failure): Variable erwartet '" + vt.TypeName() + "'");
            return false;
        }
        return true;
    }

    private boolean execReturnToEmpty(byte rk, long ri, double rf, Value rs) {
        Value retVal = (rk == Value.KIND_INT) ? Value.fromInt(ri)
                     : (rk == Value.KIND_F64) ? Value.fromF64(rf)
                     : (rk == Value.KIND_SEQ) ? rs : Value.NONE;
        this.lastReturnValue = deepCopyValue(retVal);
        setReg(0, retVal);
        if (rk == Value.KIND_SEQ && rs != null) rs.release();
        if (currentTaskId != 0) {
            TaskInfo cur = tasks.get(currentTaskId);
            if (cur != null) {
                cur.state = TaskState.TERMINATED;
                cur.frames.clear();
                if (cur.regs != null) {
                    for (int i = 0; i < REGISTER_STACK_SIZE; i++) {
                        if (cur.regs[i] != null) cur.regs[i].release();
                    }
                    cur.regs = null;
                }
                if (cur.args != null) cur.args.release();
            }
            return switchToNextTask();
        }
        return false;
    }

    private boolean runLoop() {
        final byte[] rKind = this.regKind;
        final long[] rInt = this.regInt;
        final double[] rF64 = this.regF64;
        final Value[] rSeq = this.regSeq;
        final Value[] fastK = this.fastConstants;
        final RoutineProto[] fastR = this.fastRoutines;
        final VarType[] fastGT = this.fastGlobalTypes;
        final Value[] globs = this.globals;
        final CallFrame[] fStack = this.frameStack;

        CallFrame frame = fStack[frameDepth - 1];
        int base = frame.baseReg;
        int[] code = frame.code;
        int ip = frame.ip;

        outer:
        for (;;) {
            try {
                for (;;) {
                    final int ins = code[ip++];
                    switch (ins & 0xFF) {
                case OP_LOAD_K -> {
                    setReg(base + ((ins >>> 8) & 0xFF), fastK[(ins >>> 16) & 0xFFFF]);
                }
                case OP_LOAD_IMM -> {
                    final int dst = base + ((ins >>> 8) & 0xFF);
                    if (rKind[dst] == Value.KIND_SEQ) { rSeq[dst].release(); rSeq[dst] = null; }
                    rKind[dst] = Value.KIND_INT;
                    rInt[dst] = (short) (ins >>> 16);
                }
                case OP_LOAD_NONE -> {
                    final int dst = base + ((ins >>> 8) & 0xFF);
                    if (rKind[dst] == Value.KIND_SEQ) { rSeq[dst].release(); rSeq[dst] = null; }
                    rKind[dst] = Value.KIND_NONE;
                }
                case OP_MOVE -> {
                    copyReg(base + ((ins >>> 8) & 0xFF), base + ((ins >>> 16) & 0xFF));
                }
                case OP_GET_GLOBAL -> {
                    final int gidx = (ins >>> 16) & 0xFFFF;
                    final Value v = globs[gidx];
                    if (v.kind == Value.KIND_NONE) {
                        frame.ip = ip;
                        runtimeError(frame, "Globale Variable '" + prog.globals.get(gidx).name + "' hat noch keinen Wert");
                        return false;
                    }
                    setReg(base + ((ins >>> 8) & 0xFF), v);
                }
                case OP_SET_GLOBAL -> {
                    final int gidx = (ins >>> 16) & 0xFFFF;
                    final Value val = getReg(base + ((ins >>> 8) & 0xFF));
                    final VarType vt = fastGT[gidx];
                    if (!val.checkVarType(vt)) {
                        frame.ip = ip;
                        runtimeError(frame, "Typfehler (type_check failure): Globale Variable '" +
                            prog.globals.get(gidx).name + "' erwartet '" + vt.TypeName() + "'");
                        return false;
                    }
                    setGlobal(gidx, val);
                }
                case OP_TAKE_GLOBAL -> {
                    final int gidx = (ins >>> 16) & 0xFFFF;
                    final Value v = globs[gidx];
                    final int dst = base + ((ins >>> 8) & 0xFF);
                    if (rKind[dst] == Value.KIND_SEQ) { rSeq[dst].release(); rSeq[dst] = null; }
                    final byte vk = v.kind;
                    rKind[dst] = vk;
                    if (vk == Value.KIND_INT) rInt[dst] = v.intVal;
                    else if (vk == Value.KIND_F64) rF64[dst] = v.floatVal;
                    else if (vk == Value.KIND_SEQ) rSeq[dst] = v;
                    globs[gidx] = Value.NONE;
                }
                case OP_CHECK_TYPE -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int bx = (ins >>> 16) & 0xFFFF;
                    if (bx < 4) {
                        if (!execCheckTypeBuiltin(ra, bx, frame, ip)) return false;
                    } else {
                        final int customRid = bx - 4;
                        if (customRid > 0 && customRid < fastR.length) {
                            final RoutineProto tr = fastR[customRid];
                            final int newBase = base + frame.routine.maxRegs + 2;
                            copyReg(newBase, ra);
                            frame.ip = ip;
                            frame = pushFrame(tr, 0, newBase, newBase - 1);
                            base = newBase;
                            code = frame.code;
                            ip = 0;
                        }
                    }
                }
                case OP_ADD -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final int rc = base + ((ins >>> 24) & 0xFF);
                    if (rKind[rb] == Value.KIND_INT && rKind[rc] == Value.KIND_INT) {
                        final long sum = rInt[rb] + rInt[rc];
                        if (((sum << 16) >> 16) == sum) {
                            if (rKind[ra] == Value.KIND_SEQ) { rSeq[ra].release(); rSeq[ra] = null; }
                            rKind[ra] = Value.KIND_INT;
                            rInt[ra] = sum;
                        } else {
                            if (rKind[ra] == Value.KIND_SEQ) { rSeq[ra].release(); rSeq[ra] = null; }
                            rKind[ra] = Value.KIND_F64;
                            rF64[ra] = (double) sum;
                        }
                    } else if (!execBinopSlow(OP_ADD, ra, rb, rc, frame, ip)) {
                        return false;
                    }
                }
                case OP_SUB -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final int rc = base + ((ins >>> 24) & 0xFF);
                    if (rKind[rb] == Value.KIND_INT && rKind[rc] == Value.KIND_INT) {
                        final long diff = rInt[rb] - rInt[rc];
                        if (((diff << 16) >> 16) == diff) {
                            if (rKind[ra] == Value.KIND_SEQ) { rSeq[ra].release(); rSeq[ra] = null; }
                            rKind[ra] = Value.KIND_INT;
                            rInt[ra] = diff;
                        } else {
                            if (rKind[ra] == Value.KIND_SEQ) { rSeq[ra].release(); rSeq[ra] = null; }
                            rKind[ra] = Value.KIND_F64;
                            rF64[ra] = (double) diff;
                        }
                    } else if (!execBinopSlow(OP_SUB, ra, rb, rc, frame, ip)) {
                        return false;
                    }
                }
                case OP_MUL -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final int rc = base + ((ins >>> 24) & 0xFF);
                    if (rKind[rb] == Value.KIND_INT && rKind[rc] == Value.KIND_INT) {
                        final long a = rInt[rb], b = rInt[rc];
                        final long lo = a * b;
                        if (Math.multiplyHigh(a, b) == (lo >> 63) && ((lo << 16) >> 16) == lo) {
                            if (rKind[ra] == Value.KIND_SEQ) { rSeq[ra].release(); rSeq[ra] = null; }
                            rKind[ra] = Value.KIND_INT;
                            rInt[ra] = lo;
                        } else {
                            setRegF64(ra, (double) a * (double) b);
                        }
                    } else if (!execBinopSlow(OP_MUL, ra, rb, rc, frame, ip)) {
                        return false;
                    }
                }
                case OP_DIV -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final int rc = base + ((ins >>> 24) & 0xFF);
                    if (rKind[rb] == Value.KIND_INT && rKind[rc] == Value.KIND_INT) {
                        final long a = rInt[rb], b = rInt[rc];
                        if (b == 0L) { frame.ip = ip; runtimeError(frame, "Division durch 0 (attempt to divide by 0)"); return false; }
                        if (a % b == 0L) setRegInt(ra, a / b);
                        else setRegF64(ra, (double) a / (double) b);
                    } else if (!execBinopSlow(OP_DIV, ra, rb, rc, frame, ip)) {
                        return false;
                    }
                }
                case OP_CONCAT -> {
                    setReg(base + ((ins >>> 8) & 0xFF),
                        Value.evalConcat(getReg(base + ((ins >>> 16) & 0xFF)), getReg(base + ((ins >>> 24) & 0xFF))));
                }
                case OP_EQ -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final int rc = base + ((ins >>> 24) & 0xFF);
                    if (rKind[rb] == Value.KIND_INT && rKind[rc] == Value.KIND_INT) setRegBool(ra, rInt[rb] == rInt[rc]);
                    else if (!execBinopSlow(OP_EQ, ra, rb, rc, frame, ip)) return false;
                }
                case OP_NEQ -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final int rc = base + ((ins >>> 24) & 0xFF);
                    if (rKind[rb] == Value.KIND_INT && rKind[rc] == Value.KIND_INT) setRegBool(ra, rInt[rb] != rInt[rc]);
                    else if (!execBinopSlow(OP_NEQ, ra, rb, rc, frame, ip)) return false;
                }
                case OP_LT -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final int rc = base + ((ins >>> 24) & 0xFF);
                    if (rKind[rb] == Value.KIND_INT && rKind[rc] == Value.KIND_INT) setRegBool(ra, rInt[rb] < rInt[rc]);
                    else if (!execBinopSlow(OP_LT, ra, rb, rc, frame, ip)) return false;
                }
                case OP_LE -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final int rc = base + ((ins >>> 24) & 0xFF);
                    if (rKind[rb] == Value.KIND_INT && rKind[rc] == Value.KIND_INT) setRegBool(ra, rInt[rb] <= rInt[rc]);
                    else if (!execBinopSlow(OP_LE, ra, rb, rc, frame, ip)) return false;
                }
                case OP_GT -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final int rc = base + ((ins >>> 24) & 0xFF);
                    if (rKind[rb] == Value.KIND_INT && rKind[rc] == Value.KIND_INT) setRegBool(ra, rInt[rb] > rInt[rc]);
                    else if (!execBinopSlow(OP_GT, ra, rb, rc, frame, ip)) return false;
                }
                case OP_GE -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final int rc = base + ((ins >>> 24) & 0xFF);
                    if (rKind[rb] == Value.KIND_INT && rKind[rc] == Value.KIND_INT) setRegBool(ra, rInt[rb] >= rInt[rc]);
                    else if (!execBinopSlow(OP_GE, ra, rb, rc, frame, ip)) return false;
                }
                case OP_AND, OP_OR, OP_XOR -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final int rc = base + ((ins >>> 24) & 0xFF);
                    if (!execBinopSlow(ins & 0xFF, ra, rb, rc, frame, ip)) return false;
                }
                case OP_NEG -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    if (rKind[rb] == Value.KIND_INT) setRegInt(ra, -rInt[rb]);
                    else if (!execUnarySlow(OP_NEG, ra, rb, frame, ip)) return false;
                }
                case OP_NOT -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    if (rKind[rb] == Value.KIND_INT) setRegBool(ra, rInt[rb] == 0L);
                    else if (!execUnarySlow(OP_NOT, ra, rb, frame, ip)) return false;
                }
                case OP_EQUAL_OBJ -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final int rc = base + ((ins >>> 24) & 0xFF);
                    final boolean eq = (rKind[rb] == Value.KIND_INT && rKind[rc] == Value.KIND_INT)
                        ? (rInt[rb] == rInt[rc]) : Value.equal(getReg(rb), getReg(rc));
                    setRegBool(ra, eq);
                }
                case OP_NEW_SEQ -> {
                    final int start = (ins >>> 16) & 0xFF;
                    final int count = (ins >>> 24) & 0xFF;
                    final Sequence seq = new Sequence(count);
                    for (int i = 0; i < count; i++) seq.add(getReg(base + start + i));
                    setReg(base + ((ins >>> 8) & 0xFF), Value.fromSeq(seq));
                }
                case OP_LEN -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final byte kb = rKind[rb];
                    if (kb == Value.KIND_SEQ) setRegInt(ra, rSeq[rb].seqVal.len);
                    else if (kb == Value.KIND_INT || kb == Value.KIND_F64) setRegInt(ra, 1L);
                    else { frame.ip = ip; runtimeError(frame, "length() / '$' erfordert eine Sequenz oder ein Atom"); return false; }
                }
                case OP_GET_IDX -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final int rc = base + ((ins >>> 24) & 0xFF);
                    if (rKind[rb] != Value.KIND_SEQ) {
                        frame.ip = ip; runtimeError(frame, "Indizierung 's[i]' auf ein Atom angewendet (Sequenz erwartet)"); return false;
                    }
                    final byte ck = rKind[rc];
                    long idx;
                    if (ck == Value.KIND_INT) idx = rInt[rc];
                    else if (ck == Value.KIND_F64) idx = (long) Math.floor(rF64[rc]);
                    else { frame.ip = ip; runtimeError(frame, "Sequenz-Index muss ein Atom (Zahl) sein"); return false; }
                    final Sequence s = rSeq[rb].seqVal;
                    if (idx < 1 || idx > s.len) {
                        frame.ip = ip;
                        runtimeError(frame, String.format("Index %d außerhalb des gültigen Bereichs 1..%d (subscript out of bounds)", idx, s.len));
                        return false;
                    }
                    final Value elem = s.data[(int) idx - 1];
                    if (rKind[ra] == Value.KIND_SEQ) { rSeq[ra].release(); rSeq[ra] = null; }
                    final byte ek = elem.kind;
                    rKind[ra] = ek;
                    if (ek == Value.KIND_INT) {
                        rInt[ra] = elem.intVal;
                    } else if (ek == Value.KIND_F64) {
                        rF64[ra] = elem.floatVal;
                    } else if (ek == Value.KIND_SEQ) {
                        if (!elem.seqVal.immutable) elem.seqVal.refCount++;
                        rSeq[ra] = elem;
                    }
                }
                case OP_SET_IDX -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final int rb = base + ((ins >>> 16) & 0xFF);
                    final int rc = base + ((ins >>> 24) & 0xFF);
                    if (rKind[ra] != Value.KIND_SEQ) {
                        frame.ip = ip; runtimeError(frame, "Index-Zuweisung 's[i] = x' auf ein Atom angewendet"); return false;
                    }
                    final byte bk = rKind[rb];
                    long idx;
                    if (bk == Value.KIND_INT) idx = rInt[rb];
                    else if (bk == Value.KIND_F64) idx = (long) Math.floor(rF64[rb]);
                    else { frame.ip = ip; runtimeError(frame, "Sequenz-Index muss ein Atom (Zahl) sein"); return false; }
                    Sequence s = rSeq[ra].seqVal;
                    if (s.immutable || s.refCount > 1) s = ensureUniqueReg(ra);
                    if (idx < 1 || idx > s.len) {
                        frame.ip = ip;
                        runtimeError(frame, String.format("Index %d außerhalb des gültigen Bereichs 1..%d bei Zuweisung", idx, s.len));
                        return false;
                    }
                    final int pos = (int) idx - 1;
                    final byte ck = rKind[rc];
                    if (s.hasNestedSeq) {
                        final Value old = s.data[pos];
                        if (ck == Value.KIND_INT) {
                            final long val = rInt[rc];
                            s.data[pos] = (val == 0) ? Value.ZERO : (val == 1) ? Value.ONE : Value.fromInt(val);
                        } else if (ck == Value.KIND_F64) {
                            s.data[pos] = Value.fromF64(rF64[rc]);
                        } else if (ck == Value.KIND_SEQ) {
                            final Value rhs = rSeq[rc];
                            if (!rhs.seqVal.immutable) rhs.seqVal.refCount++;
                            s.data[pos] = rhs;
                        } else {
                            s.data[pos] = Value.NONE;
                        }
                        if (old != null && old.kind == Value.KIND_SEQ) old.release();
                    } else {
                        if (ck == Value.KIND_INT) {
                            final long val = rInt[rc];
                            s.data[pos] = (val == 0) ? Value.ZERO : (val == 1) ? Value.ONE : Value.fromInt(val);
                        } else if (ck == Value.KIND_F64) {
                            s.data[pos] = Value.fromF64(rF64[rc]);
                        } else if (ck == Value.KIND_SEQ) {
                            final Value rhs = rSeq[rc];
                            s.hasNestedSeq = true;
                            if (!rhs.seqVal.immutable) rhs.seqVal.refCount++;
                            s.data[pos] = rhs;
                        } else {
                            s.data[pos] = Value.NONE;
                        }
                    }
                }
                case OP_GET_SLICE -> {
                    if (!execGetSlice(base + ((ins >>> 8) & 0xFF), base + ((ins >>> 16) & 0xFF), base + ((ins >>> 24) & 0xFF), frame, ip)) {
                        return false;
                    }
                }
                case OP_SET_SLICE -> {
                    if (!execSetSlice(base + ((ins >>> 8) & 0xFF), base + ((ins >>> 16) & 0xFF), base + ((ins >>> 24) & 0xFF), frame, ip)) {
                        return false;
                    }
                }
                case OP_JMP -> {
                    ip += (short) (ins >>> 16);
                }
                case OP_JMP_FALSE -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final byte k = rKind[ra];
                    if (k == Value.KIND_INT) {
                        if (rInt[ra] == 0L) ip += (short) (ins >>> 16);
                    } else if (k == Value.KIND_F64) {
                        if (rF64[ra] == 0.0) ip += (short) (ins >>> 16);
                    } else {
                        frame.ip = ip;
                        runtimeError(frame, "Bedingung in 'if'/'while'/'until' muss ein Atom sein, keine Sequenz!");
                        return false;
                    }
                }
                case OP_JMP_TRUE -> {
                    final int ra = base + ((ins >>> 8) & 0xFF);
                    final byte k = rKind[ra];
                    if (k == Value.KIND_INT) {
                        if (rInt[ra] != 0L) ip += (short) (ins >>> 16);
                    } else if (k == Value.KIND_F64) {
                        if (rF64[ra] != 0.0) ip += (short) (ins >>> 16);
                    } else {
                        frame.ip = ip;
                        runtimeError(frame, "Bedingung muss ein Atom sein");
                        return false;
                    }
                }
                case OP_JMP_IF_NOT_NONE -> {
                    if (rKind[base + ((ins >>> 8) & 0xFF)] != Value.KIND_NONE) ip += (short) (ins >>> 16);
                }
                case OP_FOR_PREP -> {
                    final int r = base + ((ins >>> 8) & 0xFF);
                    final byte k0 = rKind[r], k1 = rKind[r + 1], k2 = rKind[r + 2];
                    if (k0 == Value.KIND_INT && k1 == Value.KIND_INT && k2 == Value.KIND_INT) {
                        final long cur = rInt[r], lim = rInt[r + 1], step = rInt[r + 2];
                        if ((step >= 0L && cur > lim) || (step < 0L && cur < lim)) ip += (short) (ins >>> 16);
                    } else if ((k0 == Value.KIND_INT || k0 == Value.KIND_F64) &&
                               (k1 == Value.KIND_INT || k1 == Value.KIND_F64) &&
                               (k2 == Value.KIND_INT || k2 == Value.KIND_F64)) {
                        final double cur = (k0 == Value.KIND_INT) ? (double) rInt[r] : rF64[r];
                        final double lim = (k1 == Value.KIND_INT) ? (double) rInt[r + 1] : rF64[r + 1];
                        final double step = (k2 == Value.KIND_INT) ? (double) rInt[r + 2] : rF64[r + 2];
                        if ((step >= 0.0 && cur > lim) || (step < 0.0 && cur < lim)) ip += (short) (ins >>> 16);
                    } else {
                        frame.ip = ip; runtimeError(frame, "'for'-Schleifengrenzen und Schrittweite müssen Atome sein"); return false;
                    }
                }
                case OP_FOR_LOOP -> {
                    final int r = base + ((ins >>> 8) & 0xFF);
                    if (rKind[r] == Value.KIND_INT && rKind[r + 1] == Value.KIND_INT && rKind[r + 2] == Value.KIND_INT) {
                        final long step = rInt[r + 2];
                        final long nextVal = rInt[r] + step;
                        if (((nextVal << 16) >> 16) == nextVal) rInt[r] = nextVal;
                        else { rKind[r] = Value.KIND_F64; rF64[r] = (double) nextVal; }
                        if ((step >= 0L && nextVal <= rInt[r + 1]) || (step < 0L && nextVal >= rInt[r + 1])) {
                            ip += (short) (ins >>> 16);
                        }
                    } else {
                        final double cur = (rKind[r] == Value.KIND_INT) ? (double) rInt[r] : rF64[r];
                        final double lim = (rKind[r + 1] == Value.KIND_INT) ? (double) rInt[r + 1] : rF64[r + 1];
                        final double step = (rKind[r + 2] == Value.KIND_INT) ? (double) rInt[r + 2] : rF64[r + 2];
                        final double nextVal = cur + step;
                        rKind[r] = Value.KIND_F64;
                        rF64[r] = nextVal;
                        if ((step >= 0.0 && nextVal <= lim) || (step < 0.0 && nextVal >= lim)) {
                            ip += (short) (ins >>> 16);
                        }
                    }
                }
                case OP_CALL -> {
                    final int dest = (ins >>> 8) & 0xFF;
                    final RoutineProto target = fastR[(ins >>> 16) & 0xFFFF];
                    final int newBase = base + frame.routine.maxRegs + 2;
                    if (newBase + target.maxRegs >= REGISTER_STACK_SIZE || frameDepth >= MAX_CALL_FRAMES) {
                        frame.ip = ip;
                        runtimeError(frame, "Stack-Überlauf (zu tiefe Rekursion)");
                        return false;
                    }
                    final int argBase = base + dest + 1;
                    final int arity = target.arity;
                    for (int i = 0; i < arity; i++) {
                        final int src = argBase + i;
                        final int dst = newBase + i;
                        final byte sk = rKind[src];
                        if (rKind[dst] == Value.KIND_SEQ) { rSeq[dst].release(); rSeq[dst] = null; }
                        rKind[dst] = sk;
                        if (sk == Value.KIND_INT) rInt[dst] = rInt[src];
                        else if (sk == Value.KIND_F64) rF64[dst] = rF64[src];
                        else if (sk == Value.KIND_SEQ) { rSeq[dst] = rSeq[src]; rSeq[src] = null; }
                        rKind[src] = Value.KIND_NONE;
                    }
                    frame.ip = ip;
                    frame = pushFrame(target, 0, newBase, base + dest);
                    base = newBase;
                    code = frame.code;
                    ip = 0;
                }
                case OP_BUILTIN -> {
                    final int dest = (ins >>> 8) & 0xFF;
                    final int bid = (ins >>> 16) & 0xFF;
                    final int argc = (ins >>> 24) & 0xFF;
                    if (bid == BID_FIND) {
                        if (!execBuiltinFind(base, dest, argc, frame, ip)) {
                            return false;
                        }
                        final int argStart = base + dest + 1;
                        for (int i = 0; i < argc; i++) {
                            final int ar = argStart + i;
                            if (rKind[ar] == Value.KIND_SEQ) { rSeq[ar].release(); rSeq[ar] = null; }
                            rKind[ar] = Value.KIND_NONE;
                        }
                        break;
                    }
                    final long savedTask = this.currentTaskId;
                    frame.ip = ip;
                    if (!execBuiltin(BuiltinId.VALUES[bid], base, dest, argc, frame)) {
                        return false;
                    }
                    if (this.currentTaskId == savedTask) {
                        final int argStart = base + dest + 1;
                        for (int i = 0; i < argc; i++) {
                            final int ar = argStart + i;
                            if (rKind[ar] == Value.KIND_SEQ) { rSeq[ar].release(); rSeq[ar] = null; }
                            rKind[ar] = Value.KIND_NONE;
                        }
                    }
                    frame = fStack[frameDepth - 1];
                    base = frame.baseReg;
                    code = frame.code;
                    ip = frame.ip;
                }
                case OP_PRINT_Q -> {
                    getReg(base + ((ins >>> 8) & 0xFF)).printPretty(System.out);
                    System.out.print('\n');
                    System.out.flush();
                }
                case OP_RETURN -> {
                    final boolean hasVal = (((ins >>> 16) & 0xFF) != 0);
                    final boolean wasTypeCheck = frame.routine.isType;
                    final String rname = frame.routine.name;
                    final int retReg = frame.callerRetReg;
                    final int oldBase = base;
                    final int endClear = oldBase + frame.routine.maxRegs;

                    byte rk = Value.KIND_INT;
                    long ri = 0L;
                    double rf = 0.0;
                    Value rs = null;
                    if (hasVal) {
                        final int src = base + ((ins >>> 8) & 0xFF);
                        rk = rKind[src];
                        if (rk == Value.KIND_INT) ri = rInt[src];
                        else if (rk == Value.KIND_F64) rf = rF64[src];
                        else if (rk == Value.KIND_SEQ) { rs = rSeq[src]; if (!rs.seqVal.immutable) rs.seqVal.refCount++; }
                    }

                    if (profilingEnabled) {
                        profileExit(frame, frameDepth > 1 ? fStack[frameDepth - 2] : null);
                    }
                    if (tracingEnabled && frame.routine != null) {
                        System.err.printf("[TRACE] <- %s%n", frame.routine.name);
                    }

                    final int oldDepth = frameDepth;
                    while (tryDepth > 0 && tryStack[tryDepth - 1].frameDepth >= oldDepth) {
                        tryDepth--;
                    }

                    frameDepth--;
                    for (int i = oldBase; i < endClear; i++) {
                        if (rKind[i] == Value.KIND_SEQ) { rSeq[i].release(); rSeq[i] = null; }
                        rKind[i] = Value.KIND_NONE;
                    }

                    if (frameDepth == 0) {
                        if (!execReturnToEmpty(rk, ri, rf, rs)) return true;
                        frame = fStack[frameDepth - 1];
                        base = frame.baseReg;
                        code = frame.code;
                        ip = frame.ip;
                        break;
                    }

                    frame = fStack[frameDepth - 1];
                    base = frame.baseReg;
                    code = frame.code;
                    ip = frame.ip;

                    if (wasTypeCheck && retReg == oldBase - 1) {
                        boolean truth = (rk == Value.KIND_INT) ? (ri != 0L) : (rk == Value.KIND_F64 && rf != 0.0);
                        if (rk == Value.KIND_SEQ && rs != null) rs.release();
                        if (!truth) {
                            runtimeError(frame, "Benutzerdefinierte Typprüfung fehlgeschlagen (type_check failure): '" + rname + "'");
                            return false;
                        }
                    } else {
                        if (rKind[retReg] == Value.KIND_SEQ) { rSeq[retReg].release(); rSeq[retReg] = null; }
                        rKind[retReg] = rk;
                        if (rk == Value.KIND_INT) rInt[retReg] = ri;
                        else if (rk == Value.KIND_F64) rF64[retReg] = rf;
                        else if (rk == Value.KIND_SEQ) rSeq[retReg] = rs;
                    }
                }
                case OP_HALT -> {
                    return true;
                }
                case OP_PUSH_TRY -> {
                    if (tryDepth >= MAX_CALL_FRAMES) {
                        frame.ip = ip;
                        runtimeError(frame, "Zu viele verschachtelte 'try'-Blöcke");
                        return false;
                    }
                    TryHandler th = tryStack[tryDepth];
                    if (th == null) {
                        th = new TryHandler();
                        tryStack[tryDepth] = th;
                    }
                    int catchAbsReg = base + ((ins >>> 8) & 0xFF);
                    int catchIp = ip + (short) (ins >>> 16);
                    th.set(frameDepth, catchIp, catchAbsReg);
                    tryDepth++;
                }
                case OP_POP_TRY -> {
                    if (tryDepth > 0) {
                        tryDepth--;
                    }
                }
                case OP_THROW -> {
                    frame.ip = ip;
                    Value thrownVal = getReg(base + ((ins >>> 8) & 0xFF));
                    throw new VmThrowException(deepCopyValue(thrownVal));
                }
                    }
                }
            } catch (VmThrowException ex) {
                if (tryDepth > 0) {
                    TryHandler th = tryStack[--tryDepth];
                    while (frameDepth > th.frameDepth) {
                        CallFrame unwound = fStack[frameDepth - 1];
                        if (profilingEnabled) {
                            profileExit(unwound, frameDepth > 1 ? fStack[frameDepth - 2] : null);
                        }
                        int oldBase = unwound.baseReg;
                        int endClear = oldBase + unwound.routine.maxRegs;
                        frameDepth--;
                        for (int i = oldBase; i < endClear; i++) {
                            if (rKind[i] == Value.KIND_SEQ) { rSeq[i].release(); rSeq[i] = null; }
                            rKind[i] = Value.KIND_NONE;
                        }
                    }
                    setReg(th.catchAbsReg, ex.thrown);
                    frame = fStack[frameDepth - 1];
                    base = frame.baseReg;
                    code = frame.code;
                    ip = th.catchIp;
                    frame.ip = ip;
                    errorMsg = "";
                    continue outer;
                } else {
                    errorMsg = formatRuntimeErrorWithStack(frame, "Unbehandelte Ausnahme: " + formatThrownValue(ex.thrown));
                    return false;
                }
            }
        }
    }

    private byte[] formatEuphoriaPrintf(String fmt, Value argsVal, CallFrame frame, boolean[] ok) {
        ok[0] = true;
        ByteArrayOutputStream out = new ByteArrayOutputStream(fmt.length() + 32);
        byte[] fmtBytes = fmt.getBytes(StandardCharsets.UTF_8);

        int[] argIdx = {0};
        java.util.function.Supplier<Value> getNextArg = () -> {
            if (argsVal.isSeq()) {
                Sequence s = argsVal.asSeq();
                if (argIdx[0] < s.size()) {
                    return s.get(argIdx[0]++);
                }
                return Value.fromInt(0);
            } else {
                if (argIdx[0] == 0) {
                    argIdx[0]++;
                    return argsVal;
                }
                return Value.fromInt(0);
            }
        };

        for (int i = 0; i < fmtBytes.length; i++) {
            byte b = fmtBytes[i];
            if (b != '%') {
                out.write(b);
                continue;
            }
            if (i + 1 < fmtBytes.length && fmtBytes[i + 1] == '%') {
                out.write('%');
                i++;
                continue;
            }

            int specStart = i;
            i++;
            while (i < fmtBytes.length && (fmtBytes[i] == '-' || fmtBytes[i] == '+' || fmtBytes[i] == '0' ||
                   fmtBytes[i] == '.' || (fmtBytes[i] >= '0' && fmtBytes[i] <= '9'))) {
                i++;
            }
            if (i >= fmtBytes.length) {
                runtimeError(frame, "Unvollständiger Format-Specifier in printf/sprintf");
                ok[0] = false;
                return new byte[0];
            }
            char conv = (char) (fmtBytes[i] & 0xFF);
            String subFmt = new String(fmtBytes, specStart, i - specStart + 1, StandardCharsets.US_ASCII);
            if (subFmt.indexOf('.') >= 0) {
                subFmt = subFmt.replaceAll("\\.([a-zA-Z])", ".0$1");
            }
            Value arg = getNextArg.get();

            switch (conv) {
                case 's' -> {
                    byte[] raw = arg.toRawBytes();
                    if ("%s".equals(subFmt)) {
                        out.write(raw, 0, raw.length);
                    } else {
                        String s = new String(raw, StandardCharsets.UTF_8);
                        byte[] formatted = String.format(Locale.ROOT, subFmt, s).getBytes(StandardCharsets.UTF_8);
                        out.write(formatted, 0, formatted.length);
                    }
                }
                case 'd', 'x', 'X', 'o' -> {
                    byte[] formatted = String.format(Locale.ROOT, subFmt, arg.toIntCoerce()).getBytes(StandardCharsets.US_ASCII);
                    out.write(formatted, 0, formatted.length);
                }
                case 'c' -> {
                    out.write((int) (arg.toIntCoerce() & 0xFF));
                }
                case 'f', 'e', 'E', 'g', 'G' -> {
                    String s;
                    if ("%g".equals(subFmt)) {
                        s = Value.formatG(arg.asF64());
                    } else if (conv == 'g' || conv == 'G') {
                        s = String.format(Locale.ROOT, subFmt, arg.asF64());
                        if (!subFmt.contains("#")) {
                            int eIdx = s.indexOf('e');
                            if (eIdx < 0) eIdx = s.indexOf('E');
                            String mantissa = eIdx >= 0 ? s.substring(0, eIdx) : s;
                            String exp = eIdx >= 0 ? s.substring(eIdx) : "";
                            if (mantissa.indexOf('.') >= 0) {
                                int end = mantissa.length();
                                while (end > 0 && mantissa.charAt(end - 1) == '0') end--;
                                if (end > 0 && mantissa.charAt(end - 1) == '.') end--;
                                mantissa = mantissa.substring(0, end);
                            }
                            s = mantissa + exp;
                        }
                    } else {
                        s = String.format(Locale.ROOT, subFmt, arg.asF64());
                    }
                    byte[] formatted = s.getBytes(StandardCharsets.US_ASCII);
                    out.write(formatted, 0, formatted.length);
                }
                default -> {
                    byte[] raw = subFmt.getBytes(StandardCharsets.UTF_8);
                    out.write(raw, 0, raw.length);
                }
            }
        }
        return out.toByteArray();
    }

    private static long computeEuphoriaHash(Value v, double algo) {
        if (v.isInt()) {
            long x = v.asInt();
            return (x * 2654435761L) & 0x3FFFFFFFL;
        }
        if (v.isF64()) {
            long x = v.rawBits();
            return (((x ^ (x >>> 32)) * 2654435761L)) & 0x3FFFFFFFL;
        }
        if (v.isSeq()) {
            Sequence s = v.asSeq();
            long h = 0x12345678L + s.size();
            for (int i = 0; i < s.size(); i++) {
                h = (h * 33L) ^ computeEuphoriaHash(s.get(i), algo);
            }
            return (algo == -6.0) ? (h & 0x3FFFFFFFL) : (h & 0xFFFFFFFFL);
        }
        return 0L;
    }

    private Value applyFloor(Value v) {
        if (v.isInt()) return v;
        if (v.isF64()) {
            double fl = Math.floor(v.asF64Raw());
            if (fl >= (double) Value.INT48_MIN && fl <= (double) Value.INT48_MAX) {
                return Value.fromInt((long) fl);
            }
            return Value.fromF64(fl);
        }
        Sequence s = v.asSeq();
        Sequence out = new Sequence(s.size());
        for (int i = 0; i < s.size(); i++) {
            out.setElement(i, applyFloor(s.get(i)));
        }
        return Value.fromSeq(out);
    }

    private Value applyMath(BuiltinId id, Value v) {
        if (v.isAtom()) {
            double x = v.asF64();
            return switch (id) {
                case Sqrt   -> Value.fromF64(Math.sqrt(x));
                case Sin    -> Value.fromF64(Math.sin(x));
                case Cos    -> Value.fromF64(Math.cos(x));
                case Tan    -> Value.fromF64(Math.tan(x));
                case Arctan -> Value.fromF64(Math.atan(x));
                case Log    -> Value.fromF64(Math.log(x));
                default     -> v;
            };
        }
        Sequence s = v.asSeq();
        Sequence out = new Sequence(s.size());
        for (int i = 0; i < s.size(); i++) {
            out.setElement(i, applyMath(id, s.get(i)));
        }
        return Value.fromSeq(out);
    }

    private Value applyRand(Value v) {
        if (v.isAtom()) {
            long m = Math.max(1L, v.toIntCoerce());
            long r = Long.remainderUnsigned(rng.nextLong(), m) + 1L;
            return Value.fromInt(r);
        }
        Sequence s = v.asSeq();
        Sequence out = new Sequence(s.size());
        for (int i = 0; i < s.size(); i++) {
            out.setElement(i, applyRand(s.get(i)));
        }
        return Value.fromSeq(out);
    }

    private boolean execBuiltin(BuiltinId id, int base, int dest, int argc, CallFrame frame) {
        int argsIdx = base + dest + 1;

        switch (id) {
            case Length -> {
                Value a0 = getReg(argsIdx);
                if (argc != 1 || (!a0.isSeq() && !a0.isAtom())) {
                    runtimeError(frame, "length(s) erwartet genau 1 Sequenz oder Atom");
                    return false;
                }
                setReg(base + dest, Value.fromInt(a0.isSeq() ? a0.asSeq().size() : 1));
                return true;
            }
            case Append -> {
                Value a0 = getReg(argsIdx);
                if (argc != 2 || !a0.isSeq()) {
                    runtimeError(frame, "append(seq, x) erwartet eine Sequenz als 1. Argument");
                    return false;
                }
                Value elem = getReg(argsIdx + 1);
                elem.retain();
                setReg(base + dest, a0);
                setReg(argsIdx, Value.NONE);
                Sequence s = ensureUniqueReg(base + dest);
                s.addElement(elem);
                elem.release();
                return true;
            }
            case Prepend -> {
                Value a0 = getReg(argsIdx);
                if (argc != 2 || !a0.isSeq()) {
                    runtimeError(frame, "prepend(seq, x) erwartet eine Sequenz als 1. Argument");
                    return false;
                }
                Value elem = getReg(argsIdx + 1);
                elem.retain();
                setReg(base + dest, a0);
                setReg(argsIdx, Value.NONE);
                Sequence s = ensureUniqueReg(base + dest);
                s.insertElement(0, elem);
                elem.release();
                return true;
            }
            case Repeat -> {
                Value a0 = getReg(argsIdx);
                Value a1 = getReg(argsIdx + 1);
                if (argc != 2 || !a1.isAtom()) {
                    runtimeError(frame, "repeat(item, count) erwartet Anzahl als 2. Argument");
                    return false;
                }
                long count = a1.toIntCoerce();
                if (count < 0) {
                    runtimeError(frame, "repeat() Anzahl darf nicht negativ sein");
                    return false;
                }
                Sequence seq = new Sequence((int) count, a0);
                setReg(base + dest, Value.fromSeq(seq));
                return true;
            }
            case Head -> {
                Value a0 = getReg(argsIdx);
                if (argc < 1 || argc > 2 || !a0.isSeq()) {
                    runtimeError(frame, "head(seq [, n]) erwartet eine Sequenz");
                    return false;
                }
                Sequence s = a0.asSeq();
                int n = (argc == 2 && !getReg(argsIdx + 1).isNone())
                    ? (int) Math.max(0L, getReg(argsIdx + 1).toIntCoerce())
                    : 1;
                n = Math.min(n, s.size());
                Sequence out = new Sequence(n);
                for (int i = 0; i < n; i++) out.setElement(i, s.get(i));
                setReg(base + dest, Value.fromSeq(out));
                return true;
            }
            case Tail -> {
                Value a0 = getReg(argsIdx);
                if (argc < 1 || argc > 2 || !a0.isSeq()) {
                    runtimeError(frame, "tail(seq [, n]) erwartet eine Sequenz");
                    return false;
                }
                Sequence s = a0.asSeq();
                int len = s.size();
                int n = (argc == 2 && !getReg(argsIdx + 1).isNone())
                    ? (int) Math.max(0L, getReg(argsIdx + 1).toIntCoerce())
                    : (len > 0 ? len - 1 : 0);
                n = Math.min(n, len);
                Sequence out = new Sequence(n);
                for (int i = 0; i < n; i++) out.setElement(i, s.get(len - n + i));
                setReg(base + dest, Value.fromSeq(out));
                return true;
            }
            case Remove -> {
                Value a0 = getReg(argsIdx);
                if (argc < 2 || argc > 3 || !a0.isSeq()) {
                    runtimeError(frame, "remove(seq, start [, stop]) erwartet eine Sequenz");
                    return false;
                }
                long start = getReg(argsIdx + 1).toIntCoerce();
                long stop = (argc == 3 && !getReg(argsIdx + 2).isNone()) ? getReg(argsIdx + 2).toIntCoerce() : start;
                setReg(base + dest, a0);
                setReg(argsIdx, Value.NONE);
                Sequence s = ensureUniqueReg(base + dest);
                int len = s.size();
                if (start <= len && stop >= 1 && stop >= start) {
                    int s0 = (int) Math.max(1L, start);
                    int s1 = (int) Math.min((long) len, stop);
                    s.removeRange(s0 - 1, s1);
                }
                return true;
            }
            case Replace -> {
                Value a0 = getReg(argsIdx);
                if (argc < 3 || argc > 4 || !a0.isSeq()) {
                    runtimeError(frame, "replace(target, replacement, start [, stop]) erwartet eine Sequenz");
                    return false;
                }
                Value repVal = getReg(argsIdx + 1);
                repVal.retain();
                long start = getReg(argsIdx + 2).toIntCoerce();
                long stop = (argc == 4 && !getReg(argsIdx + 3).isNone()) ? getReg(argsIdx + 3).toIntCoerce() : start;
                setReg(base + dest, a0);
                setReg(argsIdx, Value.NONE);
                Sequence s = ensureUniqueReg(base + dest);
                int len = s.size();
                int from0, to0;
                if (start > len) {
                    from0 = len;
                    to0 = len;
                } else if (stop < 0) {
                    from0 = 0;
                    to0 = 0;
                } else {
                    int s0 = (int) Math.max(1L, start);
                    int s1 = (int) Math.min((long) len, stop);
                    if (s1 < s0) s1 = s0 - 1;
                    from0 = s0 - 1;
                    to0 = s1;
                }
                if (repVal.isSeq()) {
                    s.replaceRange(from0, to0, repVal.asSeq());
                } else {
                    if (to0 > from0) s.removeRange(from0, to0);
                    s.insertElement(from0, repVal);
                }
                repVal.release();
                return true;
            }
            case Insert -> {
                Value a0 = getReg(argsIdx);
                if (argc != 3 || !a0.isSeq()) {
                    runtimeError(frame, "insert(seq, what, index) erwartet 3 Argumente");
                    return false;
                }
                Value what = getReg(argsIdx + 1);
                what.retain();
                long rawIdx = getReg(argsIdx + 2).toIntCoerce();
                setReg(base + dest, a0);
                setReg(argsIdx, Value.NONE);
                Sequence s = ensureUniqueReg(base + dest);
                int idx = (int) Math.clamp(rawIdx, 1L, (long) (s.size() + 1));
                s.insertElement(idx - 1, what);
                what.release();
                return true;
            }
            case Splice -> {
                Value a0 = getReg(argsIdx);
                if (argc != 3 || !a0.isSeq()) {
                    runtimeError(frame, "splice(seq, what, index) erwartet 3 Argumente");
                    return false;
                }
                Value what = getReg(argsIdx + 1);
                what.retain();
                long rawIdx = getReg(argsIdx + 2).toIntCoerce();
                setReg(base + dest, a0);
                setReg(argsIdx, Value.NONE);
                Sequence s = ensureUniqueReg(base + dest);
                int idx = (int) Math.clamp(rawIdx, 1L, (long) (s.size() + 1));
                if (what.isSeq()) {
                    s.insertAll(idx - 1, what.asSeq());
                } else {
                    s.insertElement(idx - 1, what);
                }
                what.release();
                return true;
            }
            case Compare -> {
                if (argc != 2) {
                    runtimeError(frame, "compare(a, b) erwartet 2 Argumente");
                    return false;
                }
                setReg(base + dest, Value.fromInt(Value.compare(getReg(argsIdx), getReg(argsIdx + 1))));
                return true;
            }
            case Equal -> {
                if (argc != 2) {
                    runtimeError(frame, "equal(a, b) erwartet 2 Argumente");
                    return false;
                }
                setReg(base + dest, Value.fromInt(Value.equal(getReg(argsIdx), getReg(argsIdx + 1)) ? 1 : 0));
                return true;
            }
            case Find -> {
                return execBuiltinFind(base, dest, argc, frame, frame.ip);
            }
            case Match -> {
                Value needleVal = getReg(argsIdx);
                Value hayVal = getReg(argsIdx + 1);
                if (argc < 2 || argc > 3 || !needleVal.isSeq() || !hayVal.isSeq()) {
                    runtimeError(frame, "match(needle, haystack [, start]) erwartet zwei Sequenzen");
                    return false;
                }
                Sequence needle = needleVal.asSeq();
                Sequence hay = hayVal.asSeq();
                if (needle.size() == 0 || needle.size() > hay.size()) {
                    setReg(base + dest, Value.fromInt(0));
                    return true;
                }
                int start = (argc == 3 && !getReg(argsIdx + 2).isNone())
                    ? (int) Math.max(1L, getReg(argsIdx + 2).toIntCoerce())
                    : 1;
                long found = 0;
                int limit = hay.size() - needle.size() + 1;
                for (int i = start; i <= limit; i++) {
                    boolean ok = true;
                    for (int j = 0; j < needle.size(); j++) {
                        if (!Value.equal(needle.get(j), hay.get(i - 1 + j))) {
                            ok = false;
                            break;
                        }
                    }
                    if (ok) {
                        found = i;
                        break;
                    }
                }
                setReg(base + dest, Value.fromInt(found));
                return true;
            }
            case Hash -> {
                if (argc != 2) {
                    runtimeError(frame, "hash(source, algo) erwartet 2 Argumente");
                    return false;
                }
                long h = computeEuphoriaHash(getReg(argsIdx), getReg(argsIdx + 1).asF64());
                setReg(base + dest, Value.fromInt(h));
                return true;
            }
            case Atom -> {
                setReg(base + dest, Value.fromInt(getReg(argsIdx).isAtom() ? 1 : 0));
                return true;
            }
            case Integer -> {
                setReg(base + dest, Value.fromInt(getReg(argsIdx).isEuphoriaInteger() ? 1 : 0));
                return true;
            }
            case Sequence -> {
                setReg(base + dest, Value.fromInt(getReg(argsIdx).isSeq() ? 1 : 0));
                return true;
            }
            case Object -> {
                Value a0 = getReg(argsIdx);
                if (a0.isNone()) setReg(base + dest, Value.fromInt(0));
                else if (a0.isEuphoriaInteger()) setReg(base + dest, Value.fromInt(1));
                else if (a0.isAtom()) setReg(base + dest, Value.fromInt(2));
                else setReg(base + dest, Value.fromInt(3));
                return true;
            }
            case Floor -> {
                if (argc != 1) {
                    runtimeError(frame, "floor(x) erwartet 1 Argument");
                    return false;
                }
                setReg(base + dest, applyFloor(getReg(argsIdx)));
                return true;
            }
            case Remainder, Power, AndBits, OrBits, XorBits -> {
                if (argc != 2) {
                    runtimeError(frame, "Funktion erwartet 2 Argumente");
                    return false;
                }
                Value.BinOp bop = switch (id) {
                    case Power   -> Value.BinOp.Power;
                    case AndBits -> Value.BinOp.AndBits;
                    case OrBits  -> Value.BinOp.OrBits;
                    case XorBits -> Value.BinOp.XorBits;
                    default      -> Value.BinOp.Remainder;
                };
                String[] err = new String[1];
                Value res = Value.evalBinop(bop, getReg(argsIdx), getReg(argsIdx + 1), err);
                if (err[0] != null) {
                    runtimeError(frame, err[0]);
                    return false;
                }
                setReg(base + dest, res);
                return true;
            }
            case NotBits -> {
                if (argc != 1) {
                    runtimeError(frame, "not_bits(a) erwartet 1 Argument");
                    return false;
                }
                String[] err = new String[1];
                Value res = Value.evalUnary(Value.UnaryOp.NotBits, getReg(argsIdx), err);
                if (err[0] != null) {
                    runtimeError(frame, err[0]);
                    return false;
                }
                setReg(base + dest, res);
                return true;
            }
            case Sqrt, Sin, Cos, Tan, Arctan, Log -> {
                if (argc != 1) {
                    runtimeError(frame, "Mathematische Funktion erwartet 1 Argument");
                    return false;
                }
                setReg(base + dest, applyMath(id, getReg(argsIdx)));
                return true;
            }
            case Rand -> {
                if (argc != 1) {
                    runtimeError(frame, "rand(max) erwartet 1 Argument");
                    return false;
                }
                setReg(base + dest, applyRand(getReg(argsIdx)));
                return true;
            }
            case Puts -> {
                if (argc != 2) {
                    runtimeError(frame, "puts(fn, text) erwartet 2 Argumente");
                    return false;
                }
                long handle = getReg(argsIdx).toIntCoerce();
                if (!writeCharsToHandle(handle, getReg(argsIdx + 1))) {
                    runtimeError(frame, "Ungültiges Datei-Handle in puts()");
                    return false;
                }
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            case Print -> {
                if (argc != 2) {
                    runtimeError(frame, "print(fn, x) erwartet 2 Argumente");
                    return false;
                }
                long handle = getReg(argsIdx).toIntCoerce();
                if (!writePrettyToHandle(handle, getReg(argsIdx + 1))) {
                    runtimeError(frame, "Ungültiges Datei-Handle in print()");
                    return false;
                }
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            case Printf -> {
                if (argc < 2 || argc > 3) {
                    runtimeError(frame, "printf(fn, fmt, args) erwartet 2 oder 3 Argumente");
                    return false;
                }
                long handle = getReg(argsIdx).toIntCoerce();
                String fmt = getReg(argsIdx + 1).toUtf8String();
                Value fmtArgs = (argc == 3) ? getReg(argsIdx + 2) : Value.emptySeq();
                boolean[] ok = new boolean[1];
                byte[] formatted = formatEuphoriaPrintf(fmt, fmtArgs, frame, ok);
                if (!ok[0]) return false;
                if (!writeRawBytesToHandle(handle, formatted)) {
                    runtimeError(frame, "Ungültiges Datei-Handle in printf()");
                    return false;
                }
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            case Sprintf -> {
                if (argc != 2) {
                    runtimeError(frame, "sprintf(fmt, args) erwartet 2 Argumente");
                    return false;
                }
                String fmt = getReg(argsIdx).toUtf8String();
                boolean[] ok = new boolean[1];
                byte[] formatted = formatEuphoriaPrintf(fmt, getReg(argsIdx + 1), frame, ok);
                if (!ok[0]) return false;
                setReg(base + dest, Value.fromRawBytes(formatted));
                return true;
            }
            case Open -> {
                if (argc < 2 || argc > 3) {
                    runtimeError(frame, "open(path, mode [, cleanup]) erwartet 2 oder 3 Argumente");
                    return false;
                }
                String path = getReg(argsIdx).toUtf8String();
                String mode = getReg(argsIdx + 1).toUtf8String();
                try {
                    File file = resolvePath(path).toFile();
                    String rafMode;
                    boolean truncate = false;
                    boolean append = false;
                    if (mode.startsWith("r") && !mode.contains("+")) {
                        if (!file.exists() || file.isDirectory()) {
                            setReg(base + dest, Value.fromInt(-1));
                            return true;
                        }
                        rafMode = file.canWrite() ? "rw" : "r";
                    } else if (mode.startsWith("w")) {
                        rafMode = "rw";
                        truncate = true;
                    } else if (mode.startsWith("a")) {
                        rafMode = "rw";
                        append = true;
                    } else if (mode.startsWith("u") || mode.contains("+")) {
                        if (!file.exists()) {
                            setReg(base + dest, Value.fromInt(-1));
                            return true;
                        }
                        rafMode = "rw";
                    } else {
                        rafMode = "r";
                    }
                    RandomAccessFile raf = new RandomAccessFile(file, rafMode);
                    if (truncate) {
                        raf.setLength(0);
                    } else if (append) {
                        raf.seek(raf.length());
                    }
                    long h = nextFileHandle.getAndIncrement();
                    openFiles.put(h, raf);
                    setReg(base + dest, Value.fromInt(h));
                } catch (IOException e) {
                    setReg(base + dest, Value.fromInt(-1));
                }
                return true;
            }
            case Close -> {
                if (argc != 1) {
                    runtimeError(frame, "close(fn) erwartet 1 Argument");
                    return false;
                }
                long h = getReg(argsIdx).toIntCoerce();
                java.nio.channels.FileLock fl = fileLocks.remove(h);
                if (fl != null) {
                    try { fl.release(); } catch (IOException ignored) {}
                }
                RandomAccessFile raf = openFiles.remove(h);
                if (raf != null) {
                    try { raf.close(); } catch (IOException ignored) {}
                }
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            case Getc -> {
                if (argc != 1) {
                    runtimeError(frame, "getc(fn) erwartet 1 Argument");
                    return false;
                }
                long h = getReg(argsIdx).toIntCoerce();
                try {
                    if (h == 0) {
                        int c = System.in.read();
                        setReg(base + dest, Value.fromInt(c < 0 ? -1 : c));
                    } else {
                        RandomAccessFile raf = openFiles.get(h);
                        if (raf == null) {
                            setReg(base + dest, Value.fromInt(-1));
                        } else {
                            int c = raf.read();
                            setReg(base + dest, Value.fromInt(c < 0 ? -1 : c));
                        }
                    }
                } catch (IOException e) {
                    setReg(base + dest, Value.fromInt(-1));
                }
                return true;
            }
            case Gets -> {
                if (argc != 1) {
                    runtimeError(frame, "gets(fn) erwartet 1 Argument");
                    return false;
                }
                long h = getReg(argsIdx).toIntCoerce();
                try {
                    ByteArrayOutputStream line = new ByteArrayOutputStream(64);
                    int c = -1;
                    if (h == 0) {
                        while ((c = System.in.read()) != -1) {
                            line.write(c);
                            if (c == '\n') break;
                        }
                    } else {
                        RandomAccessFile raf = openFiles.get(h);
                        if (raf == null) {
                            setReg(base + dest, Value.fromInt(-1));
                            return true;
                        }
                        while ((c = raf.read()) != -1) {
                            line.write(c);
                            if (c == '\n') break;
                        }
                    }
                    if (line.size() == 0 && c == -1) {
                        setReg(base + dest, Value.fromInt(-1));
                    } else {
                        byte[] bytes = line.toByteArray();
                        if (bytes.length > 0 && bytes[bytes.length - 1] != '\n') {
                            byte[] withNl = new byte[bytes.length + 1];
                            System.arraycopy(bytes, 0, withNl, 0, bytes.length);
                            withNl[bytes.length] = '\n';
                            bytes = withNl;
                        }
                        setReg(base + dest, Value.fromRawBytes(bytes));
                    }
                } catch (IOException e) {
                    setReg(base + dest, Value.fromInt(-1));
                }
                return true;
            }
            case GetKey -> {
                setReg(base + dest, Value.fromInt(-1));
                return true;
            }
            case Position -> {
                if (argc == 2) {
                    System.out.printf("\033[%d;%dH", getReg(argsIdx).toIntCoerce(), getReg(argsIdx + 1).toIntCoerce());
                    System.out.flush();
                }
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            case ClearScreen -> {
                System.out.print("\033[2J\033[H");
                System.out.flush();
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            default -> {
                return execBuiltinSystem(id, base, dest, argc, frame);
            }
        }
    }

    private boolean execBuiltinFind(int base, int dest, int argc, CallFrame frame, int ip) {
        final int argsIdx = base + dest + 1;
        if (argc < 2 || argc > 3 || regKind[argsIdx + 1] != Value.KIND_SEQ) {
            frame.ip = ip;
            runtimeError(frame, "find(needle, haystack [, start]) erwartet eine Sequenz als 2. Argument");
            return false;
        }
        final Sequence hay = regSeq[argsIdx + 1].seqVal;
        int start = 1;
        if (argc == 3) {
            final byte sk = regKind[argsIdx + 2];
            if (sk == Value.KIND_INT) {
                long sv = regInt[argsIdx + 2];
                start = (sv > 1L) ? (int) sv : 1;
            } else if (sk == Value.KIND_F64) {
                long sv = (long) Math.floor(regF64[argsIdx + 2]);
                start = (sv > 1L) ? (int) sv : 1;
            }
        }
        long found = 0;
        final Value[] data = hay.data;
        final int len = hay.len;
        final byte nk = regKind[argsIdx];
        if (nk == Value.KIND_INT) {
            final long target = regInt[argsIdx];
            for (int i = start - 1; i < len; i++) {
                final Value v = data[i];
                if (v.kind == Value.KIND_INT) {
                    if (v.intVal == target) {
                        found = i + 1;
                        break;
                    }
                } else if (v.kind == Value.KIND_F64) {
                    if (v.floatVal == (double) target) {
                        found = i + 1;
                        break;
                    }
                }
            }
        } else {
            final Value needle = getReg(argsIdx);
            for (int i = start - 1; i < len; i++) {
                if (Value.equal(needle, data[i])) {
                    found = i + 1;
                    break;
                }
            }
        }
        setRegInt(base + dest, found);
        return true;
    }

    private boolean execBuiltinSystem(BuiltinId id, int base, int dest, int argc, CallFrame frame) {
        int argsIdx = base + dest + 1;
        switch (id) {
            case Time -> {
                double elapsed = (System.nanoTime() - startTimeNanos) / 1_000_000_000.0;
                elapsed = Math.floor(elapsed * 100.0) / 100.0;
                setReg(base + dest, Value.fromF64(elapsed));
                return true;
            }
            case Date -> {
                ZonedDateTime now = ZonedDateTime.now();
                Sequence seq = new Sequence(8);
                seq.setElement(0, Value.fromInt(now.getYear() - 1900));
                seq.setElement(1, Value.fromInt(now.getMonthValue()));
                seq.setElement(2, Value.fromInt(now.getDayOfMonth()));
                seq.setElement(3, Value.fromInt(now.getHour()));
                seq.setElement(4, Value.fromInt(now.getMinute()));
                seq.setElement(5, Value.fromInt(now.getSecond()));
                // Sunday = 1 .. Saturday = 7 (matching C tm_wday + 1)
                int dow = (now.getDayOfWeek().getValue() % 7) + 1;
                seq.setElement(6, Value.fromInt(dow));
                seq.setElement(7, Value.fromInt(now.getDayOfYear()));
                setReg(base + dest, Value.fromSeq(seq));
                return true;
            }
            case Getenv -> {
                String varName = getReg(argsIdx).toUtf8String();
                String val;
                if (envUnset.contains(varName)) {
                    val = null;
                } else if (envOverrides.containsKey(varName)) {
                    val = envOverrides.get(varName);
                } else {
                    val = System.getenv(varName);
                }
                if (val == null) {
                    setReg(base + dest, Value.fromInt(-1));
                } else {
                    setReg(base + dest, Value.fromString(val));
                }
                return true;
            }
            case Platform -> {
                String osName = System.getProperty("os.name", "").toLowerCase();
                int plat = osName.contains("win") ? 2 : (osName.contains("mac") || osName.contains("darwin")) ? 5 : 3;
                setReg(base + dest, Value.fromInt(plat));
                return true;
            }
            case CommandLine -> {
                Sequence seq = new Sequence();
                if (prog.cliArgs.isEmpty()) {
                    seq.addElement(Value.fromString("eui"));
                    seq.addElement(Value.fromString("eui"));
                } else {
                    for (String s : prog.cliArgs) {
                        seq.addElement(Value.fromString(s));
                    }
                }
                setReg(base + dest, Value.fromSeq(seq));
                return true;
            }
            case System -> {
                String cmd = getReg(argsIdx).toUtf8String();
                runShellCommand(cmd);
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            case SystemExec -> {
                String cmd = getReg(argsIdx).toUtf8String();
                int rc = runShellCommand(cmd);
                setReg(base + dest, Value.fromInt(rc));
                return true;
            }
            case Abort -> {
                int code = (argc >= 1) ? (int) getReg(argsIdx).toIntCoerce() : 0;
                throw new VmAbortException(code);
            }
            case OptionSwitches, IncludePaths -> {
                setReg(base + dest, Value.emptySeq());
                return true;
            }
            case Warning -> {
                if (argc >= 1) {
                    System.err.println("[WARNUNG] " + getReg(argsIdx).toUtf8String());
                }
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            case Trace -> {
                long mode = (argc >= 1) ? getReg(argsIdx).toIntCoerce() : 0L;
                this.tracingEnabled = (mode != 0L);
                setReg(base + dest, Value.fromInt(this.tracingEnabled ? 1 : 0));
                return true;
            }
            case Profile -> {
                long mode = (argc >= 1) ? getReg(argsIdx).toIntCoerce() : 0L;
                this.profilingEnabled = (mode != 0L);
                setReg(base + dest, Value.fromInt(this.profilingEnabled ? 1 : 0));
                return true;
            }
            case RoutineId -> {
                Value a0 = getReg(argsIdx);
                if (argc != 1 || !a0.isSeq()) {
                    runtimeError(frame, "routine_id(name) erwartet einen String (Sequenz)");
                    return false;
                }
                String rname = a0.toUtf8String();
                int colon = rname.indexOf(':');
                String nsPart = (colon >= 0) ? rname.substring(0, colon) : "";
                String fnPart = (colon >= 0) ? rname.substring(colon + 1) : rname;

                long foundId = -1;
                for (int i = 1; i < prog.routines.size(); i++) {
                    RoutineProto rp = prog.routines.get(i);
                    if (rp.name.equals(fnPart) && (nsPart.isEmpty() || rp.ns.equals(nsPart))) {
                        foundId = i;
                        break;
                    }
                }
                setReg(base + dest, Value.fromInt(foundId));
                return true;
            }
            case CallFunc, CallProc -> {
                Value a0 = getReg(argsIdx);
                if (argc < 1 || argc > 2 || !a0.isAtom()) {
                    runtimeError(frame, "call_func/call_proc(id [, args_seq]) erwartet eine Routine-ID");
                    return false;
                }
                Value argSeqVal = (argc == 2 && !getReg(argsIdx + 1).isNone()) ? getReg(argsIdx + 1) : Value.emptySeq();
                if (!argSeqVal.isSeq()) {
                    runtimeError(frame, "call_func/call_proc erwartet eine Sequenz als 2. Argument");
                    return false;
                }
                long rid = a0.toIntCoerce();
                if (rid < 1 || rid >= prog.routines.size()) {
                    runtimeError(frame, "Ungültige Routine-ID in call_func/call_proc: " + rid);
                    return false;
                }
                RoutineProto target = prog.routines.get((int) rid);
                Sequence argSeq = argSeqVal.asSeq();
                int provided = argSeq.size();
                if (provided < target.minArity || provided > target.arity) {
                    runtimeError(frame, "Falsche Argumentanzahl bei dynamischem Aufruf von '" + target.name + "'");
                    return false;
                }
                int newBase = frame.baseReg + frame.routine.maxRegs + 2;
                if (newBase + target.maxRegs >= REGISTER_STACK_SIZE) {
                    runtimeError(frame, "Register-Stack-Überlauf in call_func/call_proc");
                    return false;
                }
                for (int i = 0; i < target.arity; i++) {
                    Value aval = (i < provided) ? argSeq.get(i) : Value.NONE;
                    setReg(newBase + i, aval);
                }
                int retReg = frame.baseReg + dest;
                pushFrame(target, 0, newBase, retReg);
                return true;
            }
            case DeleteRoutine -> {
                Value a0 = getReg(argsIdx);
                Value a1 = getReg(argsIdx + 1);
                if (argc != 2 || !a1.isAtom()) {
                    runtimeError(frame, "delete_routine(x, rid) erwartet 2 Argumente");
                    return false;
                }
                int rid = (int) a1.toIntCoerce();
                if (a0.isSeq()) {
                    Sequence s = a0.asSeq();
                    if (s.cleanupRids == null) s.cleanupRids = new ArrayList<>(2);
                    s.cleanupRids.add(rid);
                    setReg(base + dest, a0);
                } else if (a0.isAtom()) {
                    atomCleanups.computeIfAbsent(a0.toIntCoerce(), k -> Collections.synchronizedList(new ArrayList<>())).add(rid);
                    setReg(base + dest, a0);
                } else {
                    setReg(base + dest, a0);
                }
                return true;
            }
            case Delete -> {
                if (argc != 1) {
                    runtimeError(frame, "delete(x) erwartet 1 Argument");
                    return false;
                }
                Value a0 = getReg(argsIdx);
                int rid = -1;
                if (a0.isSeq()) {
                    List<Integer> rids = a0.asSeq().cleanupRids;
                    if (rids != null && !rids.isEmpty()) {
                        rid = rids.remove(rids.size() - 1);
                    }
                } else if (a0.isAtom()) {
                    List<Integer> rids = atomCleanups.get(a0.toIntCoerce());
                    if (rids != null && !rids.isEmpty()) {
                        rid = rids.remove(rids.size() - 1);
                    }
                }
                a0.retain();
                setReg(base + dest, Value.fromInt(0));
                if (rid >= 1 && rid < prog.routines.size()) {
                    RoutineProto target = prog.routines.get(rid);
                    int newBase = frame.baseReg + frame.routine.maxRegs + 2;
                    setReg(newBase, a0);
                    for (int i = 1; i < target.arity; i++) setReg(newBase + i, Value.NONE);
                    int retReg = frame.baseReg + dest;
                    pushFrame(target, 0, newBase, retReg);
                }
                a0.release();
                return true;
            }
            case MachineFunc, MachineProc -> {
                long fid = getReg(argsIdx).toIntCoerce();
                Value argV = (argc >= 2 && !getReg(argsIdx + 1).isNone()) ? getReg(argsIdx + 1) : Value.emptySeq();
                Value[] res = new Value[]{Value.fromInt(0)};
                if (!execMachine(fid, argV, res, frame, base + dest)) {
                    return false;
                }
                setReg(base + dest, res[0]);
                return true;
            }
            case Sizeof -> {
                long tc = getReg(argsIdx).toIntCoerce() & 0xFFFFFFFFL;
                long sz = 8;
                if (tc == 0x01000001L || tc == 0x02000001L || tc == 1) sz = 1;
                else if (tc == 0x01000002L || tc == 0x02000002L || tc == 2) sz = 2;
                else if (tc == 0x01000004L || tc == 0x02000004L || tc == 0x03000004L || tc == 4) sz = 4;
                setReg(base + dest, Value.fromInt(sz));
                return true;
            }
            case MemCopy -> {
                if (argc == 3) {
                    long dstAddr = getReg(argsIdx).toIntCoerce();
                    long srcAddr = getReg(argsIdx + 1).toIntCoerce();
                    int len = (int) Math.max(0L, getReg(argsIdx + 2).toIntCoerce());
                    if (dstAddr != 0 && srcAddr != 0 && len > 0) {
                        Map.Entry<Long, byte[]> dstEntry = memBlocks.floorEntry(dstAddr);
                        Map.Entry<Long, byte[]> srcEntry = memBlocks.floorEntry(srcAddr);
                        if (dstEntry != null && srcEntry != null) {
                            long dstOffL = dstAddr - dstEntry.getKey();
                            long srcOffL = srcAddr - srcEntry.getKey();
                            byte[] dstBuf = dstEntry.getValue();
                            byte[] srcBuf = srcEntry.getValue();
                            if (dstOffL >= 0 && srcOffL >= 0 && dstOffL < dstBuf.length && srcOffL < srcBuf.length) {
                                int dstOff = (int) dstOffL;
                                int srcOff = (int) srcOffL;
                                int copyLen = Math.min(len, Math.min(dstBuf.length - dstOff, srcBuf.length - srcOff));
                                if (copyLen > 0) {
                                    System.arraycopy(srcBuf, srcOff, dstBuf, dstOff, copyLen);
                                }
                            }
                        }
                    }
                }
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            case MemSet -> {
                if (argc == 3) {
                    long dstAddr = getReg(argsIdx).toIntCoerce();
                    byte byteV = (byte) (getReg(argsIdx + 1).toIntCoerce() & 0xFF);
                    int len = (int) Math.max(0L, getReg(argsIdx + 2).toIntCoerce());
                    if (dstAddr != 0 && len > 0) {
                        Map.Entry<Long, byte[]> dstEntry = memBlocks.floorEntry(dstAddr);
                        if (dstEntry != null) {
                            long dstOffL = dstAddr - dstEntry.getKey();
                            byte[] dstBuf = dstEntry.getValue();
                            if (dstOffL >= 0 && dstOffL < dstBuf.length) {
                                int dstOff = (int) dstOffL;
                                int fillLen = Math.min(len, dstBuf.length - dstOff);
                                if (fillLen > 0) {
                                    Arrays.fill(dstBuf, dstOff, dstOff + fillLen, byteV);
                                }
                            }
                        }
                    }
                }
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            case Peek, Peeks, Peek2s, Peek2u, Peek4s, Peek4u, Peek8s, Peek8u, PeekPointer -> {
                Value a0 = getReg(argsIdx);
                boolean isSeqArg = a0.isSeq();
                long addr = 0;
                int count = 1;
                if (isSeqArg) {
                    Sequence s = a0.asSeq();
                    if (s.size() >= 2) {
                        addr = s.get(0).toIntCoerce();
                        count = (int) Math.max(0L, s.get(1).toIntCoerce());
                    }
                } else {
                    addr = a0.toIntCoerce();
                }
                Map.Entry<Long, byte[]> entry = memBlocks.floorEntry(addr);
                byte[] buf = entry != null ? entry.getValue() : null;
                int baseOff = (entry != null) ? (int) (addr - entry.getKey()) : -1;

                if (!isSeqArg) {
                    setReg(base + dest, readVirtualMemory(buf, baseOff, id, 0));
                } else {
                    Sequence out = new Sequence(count);
                    for (int i = 0; i < count; i++) {
                        out.setElement(i, readVirtualMemory(buf, baseOff, id, i));
                    }
                    setReg(base + dest, Value.fromSeq(out));
                }
                return true;
            }
            case PeekString -> {
                long addr = getReg(argsIdx).toIntCoerce();
                if (addr == 0) {
                    setReg(base + dest, Value.emptySeq());
                } else {
                    Map.Entry<Long, byte[]> entry = memBlocks.floorEntry(addr);
                    if (entry == null) {
                        setReg(base + dest, Value.emptySeq());
                    } else {
                        byte[] buf = entry.getValue();
                        long offL = addr - entry.getKey();
                        if (offL < 0 || offL >= buf.length) {
                            setReg(base + dest, Value.emptySeq());
                        } else {
                            int start = (int) offL;
                            int end = start;
                            while (end < buf.length && buf[end] != 0) end++;
                            setReg(base + dest, Value.fromRawBytes(Arrays.copyOfRange(buf, start, end)));
                        }
                    }
                }
                return true;
            }
            case Poke, Poke2, Poke4, Poke8, PokePointer -> {
                long addr = getReg(argsIdx).toIntCoerce();
                Value val = getReg(argsIdx + 1);
                Map.Entry<Long, byte[]> entry = memBlocks.floorEntry(addr);
                if (entry != null) {
                    byte[] buf = entry.getValue();
                    int baseOff = (int) (addr - entry.getKey());
                    if (val.isAtom()) {
                        writeVirtualMemory(buf, baseOff, id, 0, valToU64(val));
                    } else if (val.isSeq()) {
                        Sequence s = val.asSeq();
                        for (int i = 0; i < s.size(); i++) {
                            writeVirtualMemory(buf, baseOff, id, i, valToU64(s.get(i)));
                        }
                    }
                }
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            case CFunc, CProc -> {
                runtimeError(frame, "Native C-FFI (c_func/c_proc) ist im reinen Java-Modus deaktiviert; nutzen Sie std/java.e + JAR.");
                return false;
            }
            case Call -> {
                long addr = getReg(argsIdx).toIntCoerce();
                if ((addr & 0xFF000000L) == 0xCB000000L) {
                    int cbRid = (int) (addr & 0x00FFFFFFL);
                    if (cbRid >= 0 && cbRid < prog.routines.size()) {
                        RoutineProto target = prog.routines.get(cbRid);
                        int newBase = frame.baseReg + frame.routine.maxRegs + 2;
                        if (newBase + target.maxRegs < REGISTER_STACK_SIZE) {
                            for (int i = 0; i < target.arity; ++i) {
                                setReg(newBase + i, Value.NONE);
                            }
                            int retReg = frame.baseReg + dest;
                            frame = pushFrame(target, 0, newBase, retReg);
                            return true;
                        }
                    }
                }
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            case TaskCreate -> {
                if (argc < 1) {
                    runtimeError(frame, "task_create(rid, args) erwartet mindestens ein Argument");
                    return false;
                }
                long rid = getReg(argsIdx).toIntCoerce();
                Value taskArgs = (argc > 1) ? getReg(argsIdx + 1) : Value.EMPTY_SEQ;
                long tid = nextTaskId++;
                TaskInfo t = new TaskInfo();
                t.id = tid;
                t.routineId = rid;
                t.args = taskArgs;
                t.args.retain();
                t.state = TaskState.SUSPENDED;
                tasks.put(tid, t);
                taskIdsOrder.add(tid);
                setReg(base + dest, Value.fromInt(tid));
                return true;
            }
            case TaskSchedule -> {
                if (argc >= 1) {
                    long tid = getReg(argsIdx).toIntCoerce();
                    TaskInfo t = tasks.get(tid);
                    if (t != null && t.state != TaskState.TERMINATED) {
                        t.state = TaskState.READY;
                        if (argc >= 2) t.schedule = getReg(argsIdx + 1);
                    }
                }
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            case TaskYield -> {
                setReg(base + dest, Value.fromInt(0));
                Thread.yield();
                switchToNextTask();
                return true;
            }
            case TaskSelf -> {
                setReg(base + dest, Value.fromInt(currentTaskId));
                return true;
            }
            case TaskStatus -> {
                if (argc >= 1) {
                    long tid = getReg(argsIdx).toIntCoerce();
                    TaskInfo t = tasks.get(tid);
                    if (t == null || t.state == TaskState.TERMINATED) {
                        setReg(base + dest, Value.fromInt(-1));
                    } else if (t.state == TaskState.SUSPENDED) {
                        setReg(base + dest, Value.fromInt(0));
                    } else {
                        setReg(base + dest, Value.fromInt(1));
                    }
                } else {
                    setReg(base + dest, Value.fromInt(-1));
                }
                return true;
            }
            case TaskList -> {
                List<Value> ids = new ArrayList<>();
                for (Long tid : taskIdsOrder) {
                    TaskInfo t = tasks.get(tid);
                    if (t != null && t.state != TaskState.TERMINATED) {
                        ids.add(Value.fromInt(tid));
                    }
                }
                Sequence s = new Sequence(ids.size(), Value.fromInt(0));
                for (int i = 0; i < ids.size(); i++) {
                    s.setElement(i, ids.get(i));
                }
                setReg(base + dest, Value.fromSeq(s));
                return true;
            }
            case TaskSuspend -> {
                if (argc >= 1) {
                    long tid = getReg(argsIdx).toIntCoerce();
                    TaskInfo t = tasks.get(tid);
                    if (t != null && t.state != TaskState.TERMINATED) {
                        t.state = TaskState.SUSPENDED;
                        if (tid == currentTaskId) {
                            setReg(base + dest, Value.fromInt(0));
                            switchToNextTask();
                            return true;
                        }
                    }
                }
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            case TaskClockStart -> {
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            case TaskClockStop -> {
                setReg(base + dest, Value.fromInt(0));
                return true;
            }
            default -> {
                return false;
            }
        }
    }

    public long allocVirtualMemory(long size) {
        int sz = (int) Math.max(1L, Math.min(size, 128L * 1024 * 1024));
        long stride = ((sz + 15L) & ~15L) + 16L;
        long base = nextVirtAddr.getAndAdd(stride);
        memBlocks.put(base, new byte[sz]);
        return base;
    }

    public void freeVirtualMemory(long addr) {
        if (addr != 0) {
            memBlocks.remove(addr);
        }
    }

    public byte[] readVirtualBytes(long addr, int len) {
        if (addr == 0 || len <= 0) return new byte[0];
        Map.Entry<Long, byte[]> entry = memBlocks.floorEntry(addr);
        if (entry == null) return new byte[0];
        byte[] buf = entry.getValue();
        long offL = addr - entry.getKey();
        if (offL < 0 || offL >= buf.length) return new byte[0];
        int off = (int) offL;
        int avail = Math.min(len, buf.length - off);
        byte[] out = new byte[len];
        System.arraycopy(buf, off, out, 0, avail);
        return out;
    }

    private static Value readVirtualMemory(byte[] buf, int baseOff, BuiltinId id, int index) {
        if (buf == null || baseOff < 0) return Value.fromInt(0);
        return switch (id) {
            case Peek -> {
                int o = baseOff + index;
                yield Value.fromInt((o >= 0 && o < buf.length) ? (buf[o] & 0xFFL) : 0L);
            }
            case Peeks -> {
                int o = baseOff + index;
                yield Value.fromInt((o >= 0 && o < buf.length) ? buf[o] : 0L);
            }
            case Peek2s -> {
                int o = baseOff + index * 2;
                if (o < 0 || o + 1 >= buf.length) yield Value.fromInt(0);
                short v = (short) ((buf[o] & 0xFF) | ((buf[o + 1] & 0xFF) << 8));
                yield Value.fromInt(v);
            }
            case Peek2u -> {
                int o = baseOff + index * 2;
                if (o < 0 || o + 1 >= buf.length) yield Value.fromInt(0);
                int v = (buf[o] & 0xFF) | ((buf[o + 1] & 0xFF) << 8);
                yield Value.fromInt(v & 0xFFFFL);
            }
            case Peek4s -> {
                int o = baseOff + index * 4;
                if (o < 0 || o + 3 >= buf.length) yield Value.fromInt(0);
                int v = (buf[o] & 0xFF)
                      | ((buf[o + 1] & 0xFF) << 8)
                      | ((buf[o + 2] & 0xFF) << 16)
                      | ((buf[o + 3] & 0xFF) << 24);
                yield Value.fromInt(v);
            }
            case Peek4u -> {
                int o = baseOff + index * 4;
                if (o < 0 || o + 3 >= buf.length) yield Value.fromInt(0);
                long v = (buf[o] & 0xFFL)
                       | ((buf[o + 1] & 0xFFL) << 8)
                       | ((buf[o + 2] & 0xFFL) << 16)
                       | ((buf[o + 3] & 0xFFL) << 24);
                yield Value.fromInt(v);
            }
            case Peek8u -> {
                int o = baseOff + index * 8;
                if (o < 0 || o + 7 >= buf.length) yield Value.fromInt(0);
                long v = readLe64(buf, o);
                if (v < 0) {
                    yield Value.fromFloat((double) (v & 0x7FFFFFFFFFFFFFFFL) + 0x1.0p63);
                }
                yield Value.fromInt(v);
            }
            default -> {
                int o = baseOff + index * 8;
                if (o < 0 || o + 7 >= buf.length) yield Value.fromInt(0);
                yield Value.fromInt(readLe64(buf, o));
            }
        };
    }

    private static long readLe64(byte[] buf, int o) {
        return (buf[o] & 0xFFL)
             | ((buf[o + 1] & 0xFFL) << 8)
             | ((buf[o + 2] & 0xFFL) << 16)
             | ((buf[o + 3] & 0xFFL) << 24)
             | ((buf[o + 4] & 0xFFL) << 32)
             | ((buf[o + 5] & 0xFFL) << 40)
             | ((buf[o + 6] & 0xFFL) << 48)
             | ((buf[o + 7] & 0xFFL) << 56);
    }

    private static long valToU64(Value v) {
        if (v.isInt()) return v.asInt();
        double d = v.asF64();
        if (d >= 0x1.0p63) {
            return (long) (d - 0x1.0p63) | 0x8000000000000000L;
        }
        return (long) d;
    }

    private static void writeVirtualMemory(byte[] buf, int baseOff, BuiltinId id, int index, long val) {
        if (buf == null || baseOff < 0) return;
        switch (id) {
            case Poke -> {
                int o = baseOff + index;
                if (o >= 0 && o < buf.length) buf[o] = (byte) (val & 0xFF);
            }
            case Poke2 -> {
                int o = baseOff + index * 2;
                if (o >= 0 && o + 1 < buf.length) {
                    buf[o]     = (byte) (val & 0xFF);
                    buf[o + 1] = (byte) ((val >>> 8) & 0xFF);
                }
            }
            case Poke4 -> {
                int o = baseOff + index * 4;
                if (o >= 0 && o + 3 < buf.length) {
                    buf[o]     = (byte) (val & 0xFF);
                    buf[o + 1] = (byte) ((val >>> 8) & 0xFF);
                    buf[o + 2] = (byte) ((val >>> 16) & 0xFF);
                    buf[o + 3] = (byte) ((val >>> 24) & 0xFF);
                }
            }
            default -> {
                int o = baseOff + index * 8;
                if (o >= 0 && o + 7 < buf.length) {
                    for (int b = 0; b < 8; b++) {
                        buf[o + b] = (byte) ((val >>> (b * 8)) & 0xFF);
                    }
                }
            }
        }
    }

    private boolean writeCharsToHandle(long handle, Value v) {
        try {
            if (handle == 1) {
                v.printChars(System.out);
                System.out.flush();
                return true;
            }
            if (handle == 2) {
                v.printChars(System.err);
                System.err.flush();
                return true;
            }
            RandomAccessFile raf = openFiles.get(handle);
            if (raf == null) return false;
            ByteArrayOutputStream bos = new ByteArrayOutputStream(64);
            v.printChars(bos);
            raf.write(bos.toByteArray());
            return true;
        } catch (IOException e) {
            return false;
        }
    }

    private boolean writePrettyToHandle(long handle, Value v) {
        if (handle == 1) {
            v.printPretty(System.out);
            System.out.flush();
            return true;
        }
        if (handle == 2) {
            v.printPretty(System.err);
            System.err.flush();
            return true;
        }
        RandomAccessFile raf = openFiles.get(handle);
        if (raf == null) return false;
        ByteArrayOutputStream bos = new ByteArrayOutputStream(64);
        PrintStream ps = new PrintStream(bos, true, StandardCharsets.UTF_8);
        v.printPretty(ps);
        ps.flush();
        try {
            raf.write(bos.toByteArray());
            return true;
        } catch (IOException e) {
            return false;
        }
    }

    private boolean writeRawBytesToHandle(long handle, byte[] bytes) {
        if (handle == 1) {
            System.out.write(bytes, 0, bytes.length);
            System.out.flush();
            return true;
        }
        if (handle == 2) {
            System.err.write(bytes, 0, bytes.length);
            System.err.flush();
            return true;
        }
        RandomAccessFile raf = openFiles.get(handle);
        if (raf == null) return false;
        try {
            raf.write(bytes);
            return true;
        } catch (IOException e) {
            return false;
        }
    }

    private int runShellCommand(String cmd) {
        try {
            boolean isWin = System.getProperty("os.name", "").toLowerCase().contains("win");
            ProcessBuilder pb = isWin
                ? new ProcessBuilder("cmd.exe", "/c", cmd)
                : new ProcessBuilder("/bin/sh", "-c", cmd);
            pb.inheritIO();
            Map<String, String> env = pb.environment();
            for (String u : envUnset) env.remove(u);
            env.putAll(envOverrides);
            Process p = pb.start();
            return p.waitFor();
        } catch (Exception e) {
            return -1;
        }
    }


    private boolean execMachine(long funcId, Value arg, Value[] outRes, CallFrame frame, int destAbsReg) {
        outRes[0] = Value.fromInt(0);
        if (funcId >= 0 && funcId < MAX_MACHINE_ID) {
            MachineModule mod = machineModules[(int) funcId];
            if (mod != null) {
                outRes[0] = mod.execute((int) funcId, arg, this, destAbsReg);
                return true;
            }
        }
        switch ((int) funcId) {
            case 6, 7, 8, 9, 10 -> {
                return true;
            }
            case 12 -> { // M_TEXTROWS
                outRes[0] = Value.fromInt(25);
                return true;
            }
            case 13 -> { // M_VIDEO_CONFIG
                Sequence seq = new Sequence(8, Value.fromInt(0));
                seq.setElement(0, Value.fromInt(1));
                seq.setElement(1, Value.fromInt(3));
                seq.setElement(2, Value.fromInt(25));
                seq.setElement(3, Value.fromInt(80));
                seq.setElement(7, Value.fromInt(1));
                outRes[0] = Value.fromSeq(seq);
                return true;
            }
            case 16 -> { // M_ALLOC (managed pure-Java heap buffer)
                long sz = Math.max(1L, arg.toIntCoerce());
                outRes[0] = Value.fromInt(allocVirtualMemory(sz));
                return true;
            }
            case 17 -> { // M_FREE
                freeVirtualMemory(arg.toIntCoerce());
                return true;
            }
            case 25 -> { // M_GET_POSITION
                Sequence seq = new Sequence(2);
                seq.setElement(0, Value.fromInt(1));
                seq.setElement(1, Value.fromInt(1));
                outRes[0] = Value.fromSeq(seq);
                return true;
            }
            case 26 -> { // M_WAIT_KEY
                try {
                    int c = System.in.read();
                    outRes[0] = Value.fromInt(c < 0 ? 27 : c);
                } catch (IOException e) {
                    outRes[0] = Value.fromInt(27);
                }
                return true;
            }
            case 33 -> { // M_NOW_GMT: returns {year, month, day, hour, min, sec}
                ZonedDateTime utc = Instant.now().atZone(java.time.ZoneOffset.UTC);
                Sequence s = new Sequence(6);
                s.setElement(0, Value.fromInt(utc.getYear()));
                s.setElement(1, Value.fromInt(utc.getMonthValue()));
                s.setElement(2, Value.fromInt(utc.getDayOfMonth()));
                s.setElement(3, Value.fromInt(utc.getHour()));
                s.setElement(4, Value.fromInt(utc.getMinute()));
                s.setElement(5, Value.fromInt(utc.getSecond()));
                outRes[0] = Value.fromSeq(s);
                return true;
            }
            case 35 -> { // M_SET_RAND
                if (arg.isAtom()) {
                    rng.setSeed(arg.toIntCoerce());
                } else if (arg.isSeq() && arg.asSeq().size() >= 2) {
                    long s1 = arg.asSeq().get(0).toIntCoerce();
                    long s2 = arg.asSeq().get(1).toIntCoerce();
                    rng.setSeed(s1 ^ (s2 << 32));
                }
                return true;
            }
            case 37 -> { // M_CRASH_MESSAGE
                crashMsg = arg.toUtf8String();
                return true;
            }
            case 46 -> { // M_A_TO_F64
                long bits = Double.doubleToRawLongBits(arg.asF64());
                Sequence seq = new Sequence(8);
                for (int i = 0; i < 8; i++) {
                    seq.setElement(i, Value.fromInt((bits >>> (i * 8)) & 0xFFL));
                }
                outRes[0] = Value.fromSeq(seq);
                return true;
            }
            case 47 -> { // M_F64_TO_A
                if (arg.isSeq() && arg.asSeq().size() >= 8) {
                    long bits = 0;
                    for (int i = 0; i < 8; i++) {
                        bits |= (arg.asSeq().get(i).toIntCoerce() & 0xFFL) << (i * 8);
                    }
                    outRes[0] = Value.fromF64(Double.longBitsToDouble(bits));
                }
                return true;
            }
            case 48 -> { // M_A_TO_F32
                int bits = Float.floatToRawIntBits((float) arg.asF64());
                Sequence seq = new Sequence(4);
                for (int i = 0; i < 4; i++) {
                    seq.setElement(i, Value.fromInt((bits >>> (i * 8)) & 0xFFL));
                }
                outRes[0] = Value.fromSeq(seq);
                return true;
            }
            case 49 -> { // M_F32_TO_A
                if (arg.isSeq() && arg.asSeq().size() >= 4) {
                    int bits = 0;
                    for (int i = 0; i < 4; i++) {
                        bits |= (int) (arg.asSeq().get(i).toIntCoerce() & 0xFFL) << (i * 8);
                    }
                    outRes[0] = Value.fromF64(Float.intBitsToFloat(bits));
                }
                return true;
            }
            case 50 -> { // M_OPEN_DLL: only .jar loading supported in pure Java mode
                String path = arg.toUtf8String();
                if (path.toLowerCase().endsWith(".jar")) {
                    boolean ok = JavaInterop.loadJar(path);
                    outRes[0] = Value.fromInt(ok ? 1 : 0);
                } else {
                    outRes[0] = Value.fromInt(0);
                }
                return true;
            }
            case 51, 56 -> { // M_DEFINE_C / M_DEFINE_VAR (disabled in pure Java mode)
                outRes[0] = Value.fromInt(-1);
                return true;
            }
            case 52 -> { // M_CALLBACK
                long rid = 0;
                if (arg.isAtom()) rid = arg.toIntCoerce();
                else if (arg.isSeq() && arg.asSeq().size() >= 2) rid = arg.asSeq().get(1).toIntCoerce();
                outRes[0] = Value.fromInt(0xCB000000L + rid);
                return true;
            }
            case 55 -> { // M_INSTANCE
                outRes[0] = Value.fromInt(ProcessHandle.current().pid());
                return true;
            }
            case 57, 66, 72 -> {
                outRes[0] = Value.fromInt(0);
                return true;
            }
            case 64 -> { // M_SLEEP
                double secs = arg.asF64();
                if (secs > 0.0) {
                    try {
                        Thread.sleep((long) (secs * 1000.0));
                    } catch (InterruptedException e) {
                        Thread.currentThread().interrupt();
                    }
                }
                return true;
            }
            case 67 -> { // M_CRASH
                runtimeError(frame, "crash(): " + arg.toUtf8String());
                return false;
            }
            case 73 -> { // M_SET_ENV: `{name, val, overwrite}` (pure Java overlay + ProcessBuilder)
                if (arg.isSeq() && arg.asSeq().size() >= 2) {
                    String k = arg.asSeq().get(0).toUtf8String();
                    String v = arg.asSeq().get(1).toUtf8String();
                    int ov = (arg.asSeq().size() >= 3) ? (int) arg.asSeq().get(2).toIntCoerce() : 1;
                    boolean exists = !envUnset.contains(k) && (envOverrides.containsKey(k) || System.getenv(k) != null);
                    if (ov != 0 || !exists) {
                        envUnset.remove(k);
                        envOverrides.put(k, v);
                    }
                    outRes[0] = Value.fromInt(1);
                }
                return true;
            }
            case 74 -> { // M_UNSET_ENV: `{name}` or `name` (pure Java overlay + ProcessBuilder)
                Value kVal = (arg.isSeq() && arg.asSeq().size() > 0 && arg.asSeq().get(0).isSeq())
                    ? arg.asSeq().get(0)
                    : arg;
                String k = kVal.toUtf8String();
                envOverrides.remove(k);
                envUnset.add(k);
                outRes[0] = Value.fromInt(1);
                return true;
            }
            case 75 -> { // M_EU_INFO
                Sequence seq = new Sequence(8);
                seq.setElement(0, Value.fromInt(4));
                seq.setElement(1, Value.fromInt(1));
                seq.setElement(2, Value.fromInt(0));
                seq.setElement(3, Value.fromString("release"));
                seq.setElement(4, Value.fromString("intpret-jdk25"));
                seq.setElement(5, Value.fromInt(1));
                seq.setElement(6, Value.fromString("2026-11-07"));
                seq.setElement(7, Value.fromF64(0.0));
                outRes[0] = Value.fromSeq(seq);
                return true;
            }
            case 76 -> { // M_UNAME
                Sequence seq = new Sequence(6);
                seq.setElement(0, Value.fromString("Linux"));
                String host = "localhost";
                try { host = InetAddress.getLocalHost().getHostName(); } catch (Exception ignored) {}
                seq.setElement(1, Value.fromString(host));
                seq.setElement(2, Value.fromString(System.getProperty("os.version", "6.0")));
                seq.setElement(3, Value.fromString("#1 SMP"));
                seq.setElement(4, Value.fromString(System.getProperty("os.arch", "x86_64")));
                seq.setElement(5, Value.fromString(""));
                outRes[0] = Value.fromSeq(seq);
                return true;
            }
            case 98 -> { // M_GET_RAND
                Sequence seq = new Sequence(2);
                long r = rng.nextLong();
                seq.setElement(0, Value.fromInt(r & 0xFFFFFFFFL));
                seq.setElement(1, Value.fromInt((r >>> 32) & 0xFFFFFFFFL));
                outRes[0] = Value.fromSeq(seq);
                return true;
            }
            case 99 -> { // M_HAS_CONSOLE
                outRes[0] = Value.fromInt(1);
                return true;
            }
            case 101 -> { // M_F80_TO_A
                if (arg.isSeq() && arg.asSeq().size() >= 10) {
                    byte[] bytes = new byte[10];
                    for (int i = 0; i < 10; i++) {
                        bytes[i] = (byte) (arg.asSeq().get(i).toIntCoerce() & 0xFF);
                    }
                    outRes[0] = Value.fromF64(f80ToDouble(bytes));
                } else {
                    outRes[0] = Value.fromF64(0.0);
                }
                return true;
            }
            case 102 -> { // M_INFINITY
                outRes[0] = Value.fromF64(Double.POSITIVE_INFINITY);
                return true;
            }
            case 103 -> { // M_CALL_STACK
                Sequence seq = new Sequence();
                for (int fi = 0; fi < frameDepth; fi++) {
                    CallFrame cf = frameStack[fi];
                    if (cf.routine != null) {
                        seq.addElement(Value.fromString(cf.routine.name));
                    }
                }
                outRes[0] = Value.fromSeq(seq);
                return true;
            }
            case 105 -> { // M_A_TO_F80
                byte[] bytes = doubleToF80(arg.asF64());
                Sequence seq = new Sequence(10);
                for (int i = 0; i < 10; i++) {
                    seq.setElement(i, Value.fromInt(bytes[i] & 0xFFL));
                }
                outRes[0] = Value.fromSeq(seq);
                return true;
            }
            case 106 -> { // M_MACHINE_INFO
                Sequence seq = new Sequence(2);
                seq.setElement(0, Value.fromString("X86_64"));
                seq.setElement(1, Value.fromInt(0));
                outRes[0] = Value.fromSeq(seq);
                return true;
            }
            default -> {
                return true;
            }
        }
    }

    private static double f80ToDouble(byte[] b) {
        long mantissa = 0;
        for (int i = 0; i < 8; i++) {
            mantissa |= ((long) (b[i] & 0xFF)) << (i * 8);
        }
        int exp = (b[8] & 0xFF) | ((b[9] & 0x7F) << 8);
        int sign = (b[9] & 0x80) != 0 ? -1 : 1;

        if (exp == 0 && mantissa == 0) {
            return sign < 0 ? -0.0 : 0.0;
        }
        if (exp == 0x7FFF) {
            if ((mantissa & 0x7FFFFFFFFFFFFFFFL) == 0) {
                return sign < 0 ? Double.NEGATIVE_INFINITY : Double.POSITIVE_INFINITY;
            }
            return Double.NaN;
        }

        double mDouble = (mantissa < 0) ? (mantissa >>> 1) * 2.0 + (mantissa & 1) : (double) mantissa;
        int trueExp = exp - 16383 - 63;
        return sign * Math.scalb(mDouble, trueExp);
    }

    private static byte[] doubleToF80(double d) {
        byte[] b = new byte[10];
        if (d == 0.0) {
            if (Double.doubleToRawLongBits(d) < 0) b[9] = (byte) 0x80;
            return b;
        }
        if (Double.isInfinite(d)) {
            b[9] = (byte) ((d < 0 ? 0x80 : 0) | 0x7F);
            b[8] = (byte) 0xFF;
            b[7] = (byte) 0x80;
            return b;
        }
        if (Double.isNaN(d)) {
            b[9] = (byte) 0x7F;
            b[8] = (byte) 0xFF;
            b[7] = (byte) 0xC0;
            return b;
        }
        long bits = Double.doubleToRawLongBits(d);
        boolean neg = (bits < 0);
        int dExp = (int) ((bits >>> 52) & 0x7FFL);
        long dMant = bits & 0xFFFFFFFFFFFFFL;

        int exp80;
        long mant80;
        if (dExp == 0) {
            int shift = Long.numberOfLeadingZeros(dMant) - 11;
            mant80 = (dMant << (shift + 11));
            exp80 = 16383 - 1022 - shift;
        } else {
            mant80 = 0x8000000000000000L | (dMant << 11);
            exp80 = dExp - 1023 + 16383;
        }

        for (int i = 0; i < 8; i++) {
            b[i] = (byte) ((mant80 >>> (i * 8)) & 0xFF);
        }
        b[8] = (byte) (exp80 & 0xFF);
        b[9] = (byte) (((exp80 >>> 8) & 0x7F) | (neg ? 0x80 : 0));
        return b;
    }
}
