package eu.machine;

import eu.JavaInterop;
import eu.Sequence;
import eu.VM;
import eu.Value;

import java.util.ArrayList;
import java.util.List;

/**
 * Java Reflection Interop & Virtual-Thread Subprocess Pipe I/O module (IDs 300..315).
 */
public final class JavaInteropModule implements MachineModule {

    private static final int[] IDS = {
        300, 301, 302, 303, 304, 305, 306, 307, 308, 309,
        310, 311, 312, 313, 314, 315
    };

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
            case 300 -> { // M_JAVA_LOAD_JAR: jar_path
                String jarPath = arg.toUtf8String();
                boolean ok = JavaInterop.loadJar(jarPath);
                outRes[0] = Value.fromInt(ok ? 1 : 0);
                return;
            }
            case 301 -> { // M_JAVA_FIND_CLASS: class_name
                String className = arg.toUtf8String();
                outRes[0] = JavaInterop.findClass(className);
                return;
            }
            case 302 -> { // M_JAVA_NEW: {class_or_name, args}
                if (!arg.isSeq() || arg.asSeq().size() == 0) {
                    outRes[0] = Value.fromInt(0);
                    return;
                }
                Sequence s = arg.asSeq();
                Value clsV = s.get(0);
                Object clsOrName = clsV.isAtom() ? clsV.toIntCoerce() : clsV.toUtf8String();
                List<Value> argsList = new ArrayList<>();
                if (s.size() > 1 && s.get(1).isSeq()) {
                    Sequence as = s.get(1).asSeq();
                    for (int i = 0; i < as.size(); i++) argsList.add(as.get(i));
                }
                outRes[0] = JavaInterop.newObject(clsOrName, argsList);
                return;
            }
            case 303 -> { // M_JAVA_CALL_STATIC: {class_or_name, method_name, args}
                if (!arg.isSeq() || arg.asSeq().size() < 2) {
                    outRes[0] = Value.fromInt(0);
                    return;
                }
                Sequence s = arg.asSeq();
                Value clsV = s.get(0);
                Object clsOrName = clsV.isAtom() ? clsV.toIntCoerce() : clsV.toUtf8String();
                String mName = s.get(1).toUtf8String();
                List<Value> argsList = new ArrayList<>();
                if (s.size() > 2 && s.get(2).isSeq()) {
                    Sequence as = s.get(2).asSeq();
                    for (int i = 0; i < as.size(); i++) argsList.add(as.get(i));
                }
                outRes[0] = JavaInterop.callStatic(clsOrName, mName, argsList);
                return;
            }
            case 304 -> { // M_JAVA_CALL_METHOD: {obj_handle, method_name, args}
                if (!arg.isSeq() || arg.asSeq().size() < 2) {
                    outRes[0] = Value.fromInt(0);
                    return;
                }
                Sequence s = arg.asSeq();
                long objHandle = s.get(0).toIntCoerce();
                String mName = s.get(1).toUtf8String();
                List<Value> argsList = new ArrayList<>();
                if (s.size() > 2 && s.get(2).isSeq()) {
                    Sequence as = s.get(2).asSeq();
                    for (int i = 0; i < as.size(); i++) argsList.add(as.get(i));
                }
                outRes[0] = JavaInterop.callMethod(objHandle, mName, argsList);
                return;
            }
            case 305 -> { // M_JAVA_GET_FIELD: {target_or_class, field_name}
                if (!arg.isSeq() || arg.asSeq().size() < 2) {
                    outRes[0] = Value.fromInt(0);
                    return;
                }
                Sequence s = arg.asSeq();
                Value targetV = s.get(0);
                Object target = targetV.isAtom() ? targetV.toIntCoerce() : targetV.toUtf8String();
                String fName = s.get(1).toUtf8String();
                outRes[0] = JavaInterop.getField(target, fName);
                return;
            }
            case 306 -> { // M_JAVA_SET_FIELD: {target_or_class, field_name, value}
                if (!arg.isSeq() || arg.asSeq().size() < 3) {
                    outRes[0] = Value.fromInt(0);
                    return;
                }
                Sequence s = arg.asSeq();
                Value targetV = s.get(0);
                Object target = targetV.isAtom() ? targetV.toIntCoerce() : targetV.toUtf8String();
                String fName = s.get(1).toUtf8String();
                Value valV = s.get(2);
                boolean ok = JavaInterop.setField(target, fName, valV);
                outRes[0] = Value.fromInt(ok ? 1 : 0);
                return;
            }
            case 307 -> { // M_JAVA_TO_STRING: obj_handle
                long objHandle = arg.toIntCoerce();
                outRes[0] = JavaInterop.toStringVal(objHandle);
                return;
            }
            case 308 -> { // M_JAVA_CREATE_LISTENER: {iface_class_or_name, routine_id}
                if (!arg.isSeq() || arg.asSeq().size() < 2) {
                    outRes[0] = Value.fromInt(0);
                    return;
                }
                Sequence s = arg.asSeq();
                Value ifaceV = s.get(0);
                Object iface = ifaceV.isAtom() ? ifaceV.toIntCoerce() : ifaceV.toUtf8String();
                int rid = (int) s.get(1).toIntCoerce();
                outRes[0] = JavaInterop.createListener(iface, rid);
                return;
            }

            // =========================================================================
            // VIRTUAL-THREAD PROCESS & PIPE IO (310..314)
            // =========================================================================
            case 310 -> { // M_PIPE_EXEC: cmd
                String cmd = arg.toUtf8String();
                outRes[0] = JavaInterop.pipeExec(cmd);
                return;
            }
            case 311 -> { // M_PIPE_READ: {fd, count}
                if (!arg.isSeq() || arg.asSeq().size() < 2) {
                    outRes[0] = Value.emptySeq();
                    return;
                }
                Sequence s = arg.asSeq();
                long fd = s.get(0).toIntCoerce();
                int count = (int) s.get(1).toIntCoerce();
                outRes[0] = JavaInterop.pipeRead(fd, count);
                return;
            }
            case 312 -> { // M_PIPE_WRITE: {fd, data}
                if (!arg.isSeq() || arg.asSeq().size() < 2) {
                    outRes[0] = Value.fromInt(-1);
                    return;
                }
                Sequence s = arg.asSeq();
                long fd = s.get(0).toIntCoerce();
                Value dataV = s.get(1);
                outRes[0] = JavaInterop.pipeWrite(fd, dataV);
                return;
            }
            case 313 -> { // M_PIPE_CLOSE: fd
                long fd = arg.toIntCoerce();
                outRes[0] = JavaInterop.pipeClose(fd);
                return;
            }
            case 314 -> { // M_PIPE_KILL: {pid, sig} or pid
                long pid = arg.isSeq() && arg.asSeq().size() > 0 ? arg.asSeq().get(0).toIntCoerce() : arg.toIntCoerce();
                int sig = (arg.isSeq() && arg.asSeq().size() > 1) ? (int) arg.asSeq().get(1).toIntCoerce() : 15;
                JavaInterop.pipeKill(pid, sig);
                outRes[0] = Value.fromInt(0);
                return;
            }

            case 309 -> { // M_JAVA_FREE: obj_handle
                long objHandle = arg.toIntCoerce();
                outRes[0] = Value.fromInt(JavaInterop.freeObject(objHandle) ? 1 : 0);
                return;
            }
            case 315 -> { // M_JAVA_LAST_ERROR
                outRes[0] = Value.fromString(JavaInterop.getLastError());
                return;
            }
            default -> {}
        }
    }
}
