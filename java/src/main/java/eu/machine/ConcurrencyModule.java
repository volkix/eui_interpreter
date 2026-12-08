package eu.machine;

import eu.Sequence;
import eu.VM;
import eu.Value;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.concurrent.BlockingQueue;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.LinkedBlockingQueue;
import java.util.concurrent.SynchronousQueue;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicLong;

/**
 * Java 25 Virtual Threads, Async/Await Futures, and Go-style CSP Channels module (IDs 320..327, 330..337).
 */
public final class ConcurrencyModule implements MachineModule {

    private static final int[] IDS = {
        320, 321, 322, 323, 324, 325, 326, 327,
        330, 331, 332, 333, 334, 335, 336, 337
    };

    private final Map<Long, Thread> virtualThreads = new ConcurrentHashMap<>();
    private final AtomicLong nextThreadId = new AtomicLong(1);
    private final Map<Long, CompletableFuture<Value>> asyncJobs = new ConcurrentHashMap<>();
    private final AtomicLong nextJobId = new AtomicLong(1);
    private final Map<Long, BlockingQueue<Value>> channels = new ConcurrentHashMap<>();
    private final Map<Long, AtomicBoolean> channelClosed = new ConcurrentHashMap<>();
    private final AtomicLong nextChannelId = new AtomicLong(1);

    @Override
    public int[] handledIds() {
        return IDS;
    }

    @Override
    public Value execute(int funcId, Value arg, VM vm, int destAbsReg) {
        Value[] outRes = { Value.fromInt(0) };
        dispatch(funcId, arg, outRes, vm);
        return outRes[0];
    }

    private void dispatch(int funcId, Value arg, Value[] outRes, VM vm) {
        switch (funcId) {
            case 320 -> { // M_THREAD_SPAWN: {rid, args}
                if (!arg.isSeq() || arg.asSeq().size() == 0) {
                    outRes[0] = Value.fromInt(0);
                    return;
                }
                Sequence s = arg.asSeq();
                int rid = (int) s.get(0).toIntCoerce();
                List<Value> argsList = new ArrayList<>();
                if (s.size() > 1 && s.get(1).isSeq()) {
                    Sequence as = s.get(1).asSeq();
                    for (int i = 0; i < as.size(); i++) argsList.add(as.get(i));
                }
                long tid = nextThreadId.getAndIncrement();
                Thread t = Thread.ofVirtual().name("eui-vthread-" + tid).start(() -> {
                    vm.runRoutineDirectly(rid, argsList);
                });
                virtualThreads.put(tid, t);
                outRes[0] = Value.fromInt(tid);
                return;
            }
            case 321 -> { // M_THREAD_ASYNC: {rid, args}
                if (!arg.isSeq() || arg.asSeq().size() == 0) {
                    outRes[0] = Value.fromInt(0);
                    return;
                }
                Sequence s = arg.asSeq();
                int rid = (int) s.get(0).toIntCoerce();
                List<Value> argsList = new ArrayList<>();
                if (s.size() > 1 && s.get(1).isSeq()) {
                    Sequence as = s.get(1).asSeq();
                    for (int i = 0; i < as.size(); i++) argsList.add(as.get(i));
                }
                long jobId = nextJobId.getAndIncrement();
                CompletableFuture<Value> future = new CompletableFuture<>();
                asyncJobs.put(jobId, future);
                Thread.ofVirtual().name("eui-async-" + jobId).start(() -> {
                    try {
                        Value res = vm.runRoutineDirectly(rid, argsList);
                        future.complete(res != null ? res : Value.fromInt(0));
                    } catch (Throwable thr) {
                        future.complete(Value.fromInt(0));
                    }
                });
                outRes[0] = Value.fromInt(jobId);
                return;
            }
            case 322 -> { // M_THREAD_AWAIT: {jobId, timeout} or jobId
                long jobId = arg.isSeq() && arg.asSeq().size() > 0 ? arg.asSeq().get(0).toIntCoerce() : arg.toIntCoerce();
                double timeoutSec = (arg.isSeq() && arg.asSeq().size() > 1) ? arg.asSeq().get(1).asDouble() : -1.0;
                CompletableFuture<Value> future = asyncJobs.get(jobId);
                if (future == null) {
                    outRes[0] = Value.fromInt(-1);
                    return;
                }
                try {
                    Value res;
                    if (timeoutSec < 0) {
                        res = future.get();
                    } else {
                        long millis = (long) (timeoutSec * 1000.0);
                        res = future.get(millis, TimeUnit.MILLISECONDS);
                    }
                    outRes[0] = res != null ? res : Value.fromInt(0);
                } catch (TimeoutException te) {
                    outRes[0] = Value.fromString("TIMEOUT");
                } catch (Exception ex) {
                    outRes[0] = Value.fromInt(-1);
                }
                return;
            }
            case 323 -> { // M_THREAD_IS_DONE: jobId
                long jobId = arg.toIntCoerce();
                CompletableFuture<Value> future = asyncJobs.get(jobId);
                outRes[0] = Value.fromInt((future != null && future.isDone()) ? 1 : 0);
                return;
            }
            case 324 -> { // M_THREAD_JOIN: {tid, timeout} or tid
                long tid = arg.isSeq() && arg.asSeq().size() > 0 ? arg.asSeq().get(0).toIntCoerce() : arg.toIntCoerce();
                double timeoutSec = (arg.isSeq() && arg.asSeq().size() > 1) ? arg.asSeq().get(1).asDouble() : 0.0;
                Thread t = virtualThreads.get(tid);
                if (t == null) {
                    outRes[0] = Value.fromInt(0);
                    return;
                }
                try {
                    if (timeoutSec <= 0) {
                        t.join();
                    } else {
                        t.join((long)(timeoutSec * 1000.0));
                    }
                    outRes[0] = Value.fromInt(t.isAlive() ? 0 : 1);
                } catch (InterruptedException e) {
                    outRes[0] = Value.fromInt(0);
                }
                return;
            }
            case 325 -> { // M_THREAD_SLEEP: seconds
                double sec = arg.asDouble();
                long millis = (long)(sec * 1000.0);
                if (millis > 0) {
                    try {
                        Thread.sleep(millis);
                    } catch (InterruptedException ignored) {}
                }
                outRes[0] = Value.fromInt(0);
                return;
            }
            case 326 -> { // M_THREAD_CURRENT: dummy
                outRes[0] = Value.fromInt(Thread.currentThread().threadId());
                return;
            }
            case 327 -> { // M_THREAD_CANCEL: id
                long id = arg.toIntCoerce();
                CompletableFuture<Value> future = asyncJobs.remove(id);
                if (future != null) {
                    future.cancel(true);
                }
                Thread t = virtualThreads.remove(id);
                if (t != null) {
                    t.interrupt();
                }
                outRes[0] = Value.fromInt(1);
                return;
            }

            // =========================================================================
            // GO-STYLE CHANNELS / CSP (330..337)
            // =========================================================================
            case 330 -> { // M_CHANNEL_NEW: capacity
                int cap = (int) arg.toIntCoerce();
                long cid = nextChannelId.getAndIncrement();
                BlockingQueue<Value> q = (cap <= 0) ? new SynchronousQueue<>() : new LinkedBlockingQueue<>(cap);
                channels.put(cid, q);
                channelClosed.put(cid, new AtomicBoolean(false));
                outRes[0] = Value.fromInt(cid);
                return;
            }
            case 331 -> { // M_CHANNEL_SEND: {cid, val, timeout}
                if (!arg.isSeq() || arg.asSeq().size() < 2) {
                    outRes[0] = Value.fromInt(-1);
                    return;
                }
                Sequence s = arg.asSeq();
                long cid = s.get(0).toIntCoerce();
                Value val = s.get(1);
                double timeoutSec = s.size() > 2 ? s.get(2).asDouble() : -1.0;
                BlockingQueue<Value> q = channels.get(cid);
                AtomicBoolean closed = channelClosed.get(cid);
                if (q == null || closed == null || closed.get()) {
                    outRes[0] = Value.fromInt(-1);
                    return;
                }
                Value toSend = VM.deepCopyValue(val);
                toSend.retain();
                boolean ok = false;
                try {
                    if (timeoutSec < 0) {
                        q.put(toSend);
                        ok = true;
                    } else {
                        ok = q.offer(toSend, (long)(timeoutSec * 1000.0), TimeUnit.MILLISECONDS);
                    }
                } catch (InterruptedException e) {
                    ok = false;
                }
                outRes[0] = Value.fromInt(ok ? 1 : 0);
                return;
            }
            case 332 -> { // M_CHANNEL_RECEIVE: {cid, timeout} or cid
                long cid = arg.isSeq() && arg.asSeq().size() > 0 ? arg.asSeq().get(0).toIntCoerce() : arg.toIntCoerce();
                double timeoutSec = (arg.isSeq() && arg.asSeq().size() > 1) ? arg.asSeq().get(1).asDouble() : -1.0;
                BlockingQueue<Value> q = channels.get(cid);
                AtomicBoolean closed = channelClosed.get(cid);
                Sequence res = new Sequence(2);
                if (q == null) {
                    res.setElement(0, Value.fromInt(-1));
                    res.setElement(1, Value.fromInt(0));
                    outRes[0] = Value.fromSeq(res);
                    return;
                }
                try {
                    Value received = null;
                    if (timeoutSec < 0) {
                        while (received == null) {
                            if (closed.get() && q.isEmpty()) break;
                            received = q.poll(50, TimeUnit.MILLISECONDS);
                        }
                    } else {
                        received = q.poll((long)(timeoutSec * 1000.0), TimeUnit.MILLISECONDS);
                    }
                    if (received != null) {
                        res.setElement(0, Value.fromInt(1)); // OK
                        res.setElement(1, received);
                    } else if (closed.get() && q.isEmpty()) {
                        res.setElement(0, Value.fromInt(-1)); // CLOSED
                        res.setElement(1, Value.fromInt(0));
                    } else {
                        res.setElement(0, Value.fromInt(0)); // TIMEOUT
                        res.setElement(1, Value.fromInt(0));
                    }
                } catch (InterruptedException e) {
                    res.setElement(0, Value.fromInt(0));
                    res.setElement(1, Value.fromInt(0));
                }
                outRes[0] = Value.fromSeq(res);
                return;
            }
            case 333 -> { // M_CHANNEL_TRY_SEND: {cid, val}
                if (!arg.isSeq() || arg.asSeq().size() < 2) {
                    outRes[0] = Value.fromInt(-1);
                    return;
                }
                Sequence s = arg.asSeq();
                long cid = s.get(0).toIntCoerce();
                Value val = s.get(1);
                BlockingQueue<Value> q = channels.get(cid);
                AtomicBoolean closed = channelClosed.get(cid);
                if (q == null || closed == null || closed.get()) {
                    outRes[0] = Value.fromInt(-1);
                    return;
                }
                Value toSend = VM.deepCopyValue(val);
                toSend.retain();
                boolean ok = q.offer(toSend);
                outRes[0] = Value.fromInt(ok ? 1 : 0);
                return;
            }
            case 334 -> { // M_CHANNEL_TRY_RECEIVE: cid
                long cid = arg.toIntCoerce();
                BlockingQueue<Value> q = channels.get(cid);
                AtomicBoolean closed = channelClosed.get(cid);
                Sequence res = new Sequence(2);
                if (q == null) {
                    res.setElement(0, Value.fromInt(-1));
                    res.setElement(1, Value.fromInt(0));
                    outRes[0] = Value.fromSeq(res);
                    return;
                }
                Value received = q.poll();
                if (received != null) {
                    res.setElement(0, Value.fromInt(1));
                    res.setElement(1, received);
                } else if (closed.get() && q.isEmpty()) {
                    res.setElement(0, Value.fromInt(-1));
                    res.setElement(1, Value.fromInt(0));
                } else {
                    res.setElement(0, Value.fromInt(0));
                    res.setElement(1, Value.fromInt(0));
                }
                outRes[0] = Value.fromSeq(res);
                return;
            }
            case 335 -> { // M_CHANNEL_CLOSE: cid
                long cid = arg.toIntCoerce();
                AtomicBoolean closed = channelClosed.get(cid);
                if (closed != null) closed.set(true);
                outRes[0] = Value.fromInt(1);
                return;
            }
            case 336 -> { // M_CHANNEL_SIZE: cid
                long cid = arg.toIntCoerce();
                BlockingQueue<Value> q = channels.get(cid);
                outRes[0] = Value.fromInt(q != null ? q.size() : 0);
                return;
            }
            case 337 -> { // M_CHANNEL_IS_CLOSED: cid
                long cid = arg.toIntCoerce();
                AtomicBoolean closed = channelClosed.get(cid);
                outRes[0] = Value.fromInt((closed != null && closed.get()) ? 1 : 0);
                return;
            }


            default -> {}
        }
    }
}
