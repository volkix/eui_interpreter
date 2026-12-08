package eu.machine;

import eu.Sequence;
import eu.VM;
import eu.Value;

import java.io.IOException;
import java.net.*;
import java.nio.ByteBuffer;
import java.nio.channels.DatagramChannel;
import java.nio.channels.SelectableChannel;
import java.nio.channels.SelectionKey;
import java.nio.channels.Selector;
import java.nio.channels.ServerSocketChannel;
import java.nio.channels.SocketChannel;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicLong;

/**
 * BSD-compatible TCP/UDP socket & DNS machine module (IDs 4, 77..94, 96).
 */
public final class SocketModule implements MachineModule {

    private static final int[] IDS = {
        4, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 96
    };

    private static final class ManagedSocket {
        final long id;
        final int family;
        final int sockType;
        SocketChannel tcpClient;
        ServerSocketChannel tcpServer;
        DatagramChannel udpChan;
        boolean reuseAddr = false;
        final Map<Integer, Integer> options = new HashMap<>();

        ManagedSocket(long id, int family, int sockType) {
            this.id = id;
            this.family = family;
            this.sockType = sockType;
        }

        SelectableChannel selectableChannel() {
            if (tcpServer != null) return tcpServer;
            if (tcpClient != null) return tcpClient;
            if (udpChan != null) return udpChan;
            return null;
        }

        void closeQuietly() {
            try { if (tcpClient != null) tcpClient.close(); } catch (IOException ignored) {}
            try { if (tcpServer != null) tcpServer.close(); } catch (IOException ignored) {}
            try { if (udpChan != null) udpChan.close(); } catch (IOException ignored) {}
        }
    }

    private final Map<Long, ManagedSocket> openSockets = new ConcurrentHashMap<>();
    private final AtomicLong nextSocketId = new AtomicLong(100);
    private volatile int lastSockErrno = 0;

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
            case 4 -> { // M_SOCK_INFO
                long kind = arg.toIntCoerce();
                if (kind == 1) { // ESOCK_TYPE_AF: {AF_UNIX=1, AF_INET=2, AF_INET6=10, AF_APPLETALK=5, -9999, AF_UNSPEC=0}
                    Sequence seq = new Sequence(6);
                    seq.setElement(0, Value.fromInt(1));
                    seq.setElement(1, Value.fromInt(2));
                    seq.setElement(2, Value.fromInt(10));
                    seq.setElement(3, Value.fromInt(5));
                    seq.setElement(4, Value.fromInt(-9999));
                    seq.setElement(5, Value.fromInt(0));
                    outRes[0] = Value.fromSeq(seq);
                } else if (kind == 2) { // ESOCK_TYPE_TYPE: {SOCK_STREAM=1, SOCK_DGRAM=2, SOCK_RAW=3, SOCK_RDM=4, SOCK_SEQPACKET=5}
                    Sequence seq = new Sequence(5);
                    seq.setElement(0, Value.fromInt(1));
                    seq.setElement(1, Value.fromInt(2));
                    seq.setElement(2, Value.fromInt(3));
                    seq.setElement(3, Value.fromInt(4));
                    seq.setElement(4, Value.fromInt(5));
                    outRes[0] = Value.fromSeq(seq);
                } else if (kind == 3) { // ESOCK_TYPE_OPTION (59 entries)
                    Sequence seq = new Sequence(59, Value.fromInt(-9999));
                    seq.setElement(0, Value.fromInt(1));  // SOL_SOCKET
                    seq.setElement(1, Value.fromInt(1));  // SO_DEBUG
                    seq.setElement(2, Value.fromInt(30)); // SO_ACCEPTCONN
                    seq.setElement(3, Value.fromInt(2));  // SO_REUSEADDR
                    seq.setElement(4, Value.fromInt(9));  // SO_KEEPALIVE
                    seq.setElement(5, Value.fromInt(5));  // SO_DONTROUTE
                    seq.setElement(6, Value.fromInt(6));  // SO_BROADCAST
                    seq.setElement(7, Value.fromInt(13)); // SO_LINGER
                    seq.setElement(8, Value.fromInt(7));  // SO_SNDBUF
                    seq.setElement(9, Value.fromInt(8));  // SO_RCVBUF
                    seq.setElement(10, Value.fromInt(19)); // SO_SNDLOWAT
                    seq.setElement(11, Value.fromInt(18)); // SO_RCVLOWAT
                    seq.setElement(12, Value.fromInt(21)); // SO_SNDTIMEO
                    seq.setElement(13, Value.fromInt(20)); // SO_RCVTIMEO
                    seq.setElement(14, Value.fromInt(4));  // SO_ERROR
                    seq.setElement(15, Value.fromInt(3));  // SO_TYPE
                    seq.setElement(16, Value.fromInt(10)); // SO_OOBINLINE
                    outRes[0] = Value.fromSeq(seq);
                } else {
                    outRes[0] = Value.fromInt(-1);
                }
                return;
            }
            case 77 -> { // M_SOCK_GETSERVBYNAME
                if (!arg.isSeq() || arg.asSeq().size() == 0 || !arg.asSeq().get(0).isSeq()) {
                    outRes[0] = Value.fromInt(-15);
                    return;
                }
                Sequence s = arg.asSeq();
                String name = s.get(0).toUtf8String();
                String proto = (s.size() >= 2 && s.get(1).isSeq()) ? s.get(1).toUtf8String() : "tcp";
                int port = switch (name.toLowerCase(Locale.ROOT)) {
                    case "http" -> 80;
                    case "https" -> 443;
                    case "ssh" -> 22;
                    case "telnet" -> 23;
                    case "echo" -> 7;
                    case "ftp" -> 21;
                    case "smtp" -> 25;
                    case "domain", "dns" -> 53;
                    case "postgresql", "postgres" -> 5432;
                    default -> -1;
                };
                if (port < 0) {
                    outRes[0] = Value.fromInt(-28);
                    return;
                }
                Sequence res = new Sequence(3);
                res.setElement(0, Value.fromString(name));
                res.setElement(1, Value.fromString(proto.isEmpty() ? "tcp" : proto));
                res.setElement(2, Value.fromInt(port));
                outRes[0] = Value.fromSeq(res);
                return;
            }
            case 78 -> { // M_SOCK_GETSERVBYPORT
                if (!arg.isSeq() || arg.asSeq().size() == 0) {
                    outRes[0] = Value.fromInt(-15);
                    return;
                }
                Sequence s = arg.asSeq();
                int port = (int) s.get(0).toIntCoerce();
                String proto = (s.size() >= 2 && s.get(1).isSeq()) ? s.get(1).toUtf8String() : "tcp";
                String name = switch (port) {
                    case 80 -> "http";
                    case 443 -> "https";
                    case 22 -> "ssh";
                    case 23 -> "telnet";
                    case 7 -> "echo";
                    case 21 -> "ftp";
                    case 25 -> "smtp";
                    case 53 -> "domain";
                    case 5432 -> "postgresql";
                    default -> "";
                };
                if (name.isEmpty()) {
                    outRes[0] = Value.fromInt(-28);
                    return;
                }
                Sequence res = new Sequence(3);
                res.setElement(0, Value.fromString(name));
                res.setElement(1, Value.fromString(proto.isEmpty() ? "tcp" : proto));
                res.setElement(2, Value.fromInt(port));
                outRes[0] = Value.fromSeq(res);
                return;
            }
            case 79, 80 -> { // M_SOCK_GETHOSTBYNAME / M_SOCK_GETHOSTBYADDR
                if (!arg.isSeq() || arg.asSeq().size() == 0 || !arg.asSeq().get(0).isSeq()) {
                    outRes[0] = Value.fromInt(-11);
                    return;
                }
                String host = arg.asSeq().get(0).toUtf8String();
                try {
                    InetAddress[] addrs = InetAddress.getAllByName(host);
                    if (addrs == null || addrs.length == 0) {
                        outRes[0] = Value.fromInt(-12);
                        return;
                    }
                    String canon = addrs[0].getCanonicalHostName();
                    int addrType = (addrs[0] instanceof Inet6Address) ? 10 : 2;
                    Sequence ips = new Sequence();
                    Set<String> seen = new HashSet<>();
                    for (InetAddress ia : addrs) {
                        String ip = ia.getHostAddress();
                        if (seen.add(ip)) {
                            ips.addElement(Value.fromString(ip));
                        }
                    }
                    Sequence res = new Sequence(4);
                    res.setElement(0, Value.fromString(canon));
                    res.setElement(1, Value.emptySeq());
                    res.setElement(2, Value.fromSeq(ips));
                    res.setElement(3, Value.fromInt(addrType));
                    outRes[0] = Value.fromSeq(res);
                } catch (UnknownHostException e) {
                    outRes[0] = Value.fromInt(-12);
                }
                return;
            }
            case 81 -> { // M_SOCK_SOCKET: `{family, sock_type, protocol}` -> `{id, 0}`
                if (arg.isSeq() && arg.asSeq().size() >= 3) {
                    Sequence s = arg.asSeq();
                    int af = (int) s.get(0).toIntCoerce();
                    int type = (int) s.get(1).toIntCoerce();
                    long sockId = nextSocketId.getAndIncrement();
                    ManagedSocket ms = new ManagedSocket(sockId, af, type);
                    try {
                        ProtocolFamily pf = (af == 10) ? StandardProtocolFamily.INET6 : StandardProtocolFamily.INET;
                        if (type == 2) { // SOCK_DGRAM
                            ms.udpChan = DatagramChannel.open(pf);
                            ms.udpChan.configureBlocking(true);
                        } else { // SOCK_STREAM
                            ms.tcpClient = SocketChannel.open(pf);
                            ms.tcpClient.configureBlocking(true);
                        }
                        openSockets.put(sockId, ms);
                        Sequence res = new Sequence(2);
                        res.setElement(0, Value.fromInt(sockId));
                        res.setElement(1, Value.fromInt(0));
                        outRes[0] = Value.fromSeq(res);
                    } catch (IOException e) {
                        outRes[0] = Value.fromInt(-15);
                    }
                }
                return;
            }
            case 82 -> { // M_SOCK_CLOSE: `{sock}`
                if (arg.isSeq() && arg.asSeq().size() > 0 && arg.asSeq().get(0).isSeq()) {
                    long sockId = arg.asSeq().get(0).asSeq().get(0).toIntCoerce();
                    ManagedSocket ms = openSockets.remove(sockId);
                    if (ms != null) {
                        ms.closeQuietly();
                    }
                    outRes[0] = Value.fromInt(0);
                }
                return;
            }
            case 83 -> { // M_SOCK_SHUTDOWN: `{sock, method}`
                if (arg.isSeq() && arg.asSeq().size() >= 2 && arg.asSeq().get(0).isSeq()) {
                    long sockId = arg.asSeq().get(0).asSeq().get(0).toIntCoerce();
                    int how = (int) arg.asSeq().get(1).toIntCoerce();
                    ManagedSocket ms = openSockets.get(sockId);
                    if (ms != null && ms.tcpClient != null) {
                        try {
                            if (how == 0 || how == 2) ms.tcpClient.shutdownInput();
                            if (how == 1 || how == 2) ms.tcpClient.shutdownOutput();
                        } catch (IOException ignored) {}
                    }
                    outRes[0] = Value.fromInt(0);
                }
                return;
            }
            case 84 -> { // M_SOCK_CONNECT: `{sock, address_str, port}`
                if (!arg.isSeq() || arg.asSeq().size() < 3 || !arg.asSeq().get(0).isSeq()) {
                    outRes[0] = Value.fromInt(-15);
                    return;
                }
                Sequence s = arg.asSeq();
                long sockId = s.get(0).asSeq().get(0).toIntCoerce();
                String host = s.get(1).toUtf8String();
                int port = (int) s.get(2).toIntCoerce();
                ManagedSocket ms = openSockets.get(sockId);
                if (ms == null) {
                    outRes[0] = Value.fromInt(-32);
                    return;
                }
                try {
                    if (host.isEmpty()) host = (ms.family == 10) ? "::1" : "127.0.0.1";
                    InetSocketAddress isa = new InetSocketAddress(InetAddress.getByName(host), port);
                    if (ms.tcpClient != null) {
                        if (!ms.tcpClient.isOpen()) {
                            ProtocolFamily pf = (ms.family == 10) ? StandardProtocolFamily.INET6 : StandardProtocolFamily.INET;
                            ms.tcpClient = SocketChannel.open(pf);
                            ms.tcpClient.configureBlocking(true);
                        }
                        ms.tcpClient.connect(isa);
                    } else if (ms.udpChan != null) {
                        ms.udpChan.connect(isa);
                    }
                    outRes[0] = Value.fromInt(0);
                } catch (IOException e) {
                    try {
                        if (ms.tcpClient != null) {
                            ProtocolFamily pf = (ms.family == 10) ? StandardProtocolFamily.INET6 : StandardProtocolFamily.INET;
                            ms.tcpClient = SocketChannel.open(pf);
                            ms.tcpClient.configureBlocking(true);
                        }
                    } catch (IOException ignored) {}
                    outRes[0] = Value.fromInt(-8);
                }
                return;
            }
            case 85 -> { // M_SOCK_SEND: `{sock, data_seq, flags}`
                if (!arg.isSeq() || arg.asSeq().size() < 3 || !arg.asSeq().get(0).isSeq()) {
                    outRes[0] = Value.fromInt(-15);
                    return;
                }
                Sequence s = arg.asSeq();
                long sockId = s.get(0).asSeq().get(0).toIntCoerce();
                byte[] data = s.get(1).toRawBytes();
                ManagedSocket ms = openSockets.get(sockId);
                if (ms == null || ms.tcpClient == null) {
                    outRes[0] = Value.fromInt(-32);
                    return;
                }
                try {
                    ByteBuffer buf = ByteBuffer.wrap(data);
                    int total = 0;
                    while (buf.hasRemaining()) {
                        int n = ms.tcpClient.write(buf);
                        if (n <= 0) break;
                        total += n;
                    }
                    outRes[0] = Value.fromInt(total);
                } catch (IOException e) {
                    outRes[0] = Value.fromInt(-9);
                }
                return;
            }
            case 86 -> { // M_SOCK_RECV: `{sock, flags}`
                if (!arg.isSeq() || arg.asSeq().size() < 2 || !arg.asSeq().get(0).isSeq()) {
                    outRes[0] = Value.fromInt(-15);
                    return;
                }
                Sequence s = arg.asSeq();
                long sockId = s.get(0).asSeq().get(0).toIntCoerce();
                ManagedSocket ms = openSockets.get(sockId);
                if (ms == null || ms.tcpClient == null) {
                    outRes[0] = Value.fromInt(-32);
                    return;
                }
                try {
                    ByteBuffer buf = ByteBuffer.allocate(8192);
                    int got = ms.tcpClient.read(buf);
                    if (got < 0) {
                        outRes[0] = Value.emptySeq();
                    } else {
                        byte[] bytes = new byte[got];
                        buf.flip();
                        buf.get(bytes);
                        outRes[0] = Value.fromRawBytes(bytes);
                    }
                } catch (IOException e) {
                    outRes[0] = Value.fromInt(-9);
                }
                return;
            }
            case 87 -> { // M_SOCK_BIND: `{sock, address_str, port}`
                if (!arg.isSeq() || arg.asSeq().size() < 3 || !arg.asSeq().get(0).isSeq()) {
                    outRes[0] = Value.fromInt(-15);
                    return;
                }
                Sequence s = arg.asSeq();
                long sockId = s.get(0).asSeq().get(0).toIntCoerce();
                String host = s.get(1).toUtf8String();
                int port = (int) s.get(2).toIntCoerce();
                ManagedSocket ms = openSockets.get(sockId);
                if (ms == null) {
                    outRes[0] = Value.fromInt(-32);
                    return;
                }
                try {
                    if (host.isEmpty()) host = (ms.family == 10) ? "::" : "0.0.0.0";
                    InetSocketAddress isa = new InetSocketAddress(InetAddress.getByName(host), port);
                    if (ms.sockType == 2 && ms.udpChan != null) {
                        ms.udpChan.setOption(StandardSocketOptions.SO_REUSEADDR, ms.reuseAddr);
                        ms.udpChan.bind(isa);
                    } else {
                        if (ms.tcpClient != null) {
                            ms.tcpClient.close();
                            ms.tcpClient = null;
                        }
                        ProtocolFamily pf = (ms.family == 10) ? StandardProtocolFamily.INET6 : StandardProtocolFamily.INET;
                        ms.tcpServer = ServerSocketChannel.open(pf);
                        ms.tcpServer.configureBlocking(true);
                        ms.tcpServer.setOption(StandardSocketOptions.SO_REUSEADDR, ms.reuseAddr);
                        ms.tcpServer.bind(isa, 64);
                    }
                    outRes[0] = Value.fromInt(0);
                } catch (IOException e) {
                    outRes[0] = Value.fromInt(-2);
                }
                return;
            }
            case 88 -> { // M_SOCK_LISTEN: `{sock, backlog}`
                if (!arg.isSeq() || arg.asSeq().size() < 2 || !arg.asSeq().get(0).isSeq()) {
                    outRes[0] = Value.fromInt(-15);
                    return;
                }
                outRes[0] = Value.fromInt(0);
                return;
            }
            case 89 -> { // M_SOCK_ACCEPT: `{sock}` -> `{{client_id, 0}, client_ip_str}`
                if (!arg.isSeq() || arg.asSeq().size() == 0 || !arg.asSeq().get(0).isSeq()) {
                    outRes[0] = Value.fromInt(-15);
                    return;
                }
                long srvId = arg.asSeq().get(0).asSeq().get(0).toIntCoerce();
                ManagedSocket srvMs = openSockets.get(srvId);
                if (srvMs == null || srvMs.tcpServer == null) {
                    outRes[0] = Value.fromInt(-32);
                    return;
                }
                try {
                    SocketChannel clientChan = srvMs.tcpServer.accept();
                    if (clientChan == null) {
                        outRes[0] = Value.fromInt(-5);
                        return;
                    }
                    clientChan.configureBlocking(true);
                    long clientId = nextSocketId.getAndIncrement();
                    ManagedSocket cliMs = new ManagedSocket(clientId, srvMs.family, 1);
                    cliMs.tcpClient = clientChan;
                    openSockets.put(clientId, cliMs);

                    String clientIp = "127.0.0.1";
                    if (clientChan.getRemoteAddress() instanceof InetSocketAddress raddr && raddr.getAddress() != null) {
                        clientIp = formatIpAddress(raddr.getAddress());
                    }

                    Sequence clientSock = new Sequence(2);
                    clientSock.setElement(0, Value.fromInt(clientId));
                    clientSock.setElement(1, Value.fromInt(0));

                    Sequence res = new Sequence(2);
                    res.setElement(0, Value.fromSeq(clientSock));
                    res.setElement(1, Value.fromString(clientIp));
                    outRes[0] = Value.fromSeq(res);
                } catch (IOException e) {
                    outRes[0] = Value.fromInt(-15);
                }
                return;
            }
            case 90 -> { // M_SOCK_SETSOCKOPT: `{sock, level, optname, val}`
                if (!arg.isSeq() || arg.asSeq().size() < 4 || !arg.asSeq().get(0).isSeq()) {
                    outRes[0] = Value.fromInt(-15);
                    return;
                }
                Sequence s = arg.asSeq();
                long sockId = s.get(0).asSeq().get(0).toIntCoerce();
                int optname = (int) s.get(2).toIntCoerce();
                int optval = (int) s.get(3).toIntCoerce();
                ManagedSocket ms = openSockets.get(sockId);
                if (ms != null) {
                    ms.options.put(optname, optval);
                    ms.reuseAddr = (optval != 0);
                }
                outRes[0] = Value.fromInt(1);
                return;
            }
            case 91 -> { // M_SOCK_GETSOCKOPT: `{sock, level, optname}`
                if (!arg.isSeq() || arg.asSeq().size() < 3 || !arg.asSeq().get(0).isSeq()) {
                    outRes[0] = Value.fromInt(-15);
                    return;
                }
                Sequence s = arg.asSeq();
                long sockId = s.get(0).asSeq().get(0).toIntCoerce();
                int optname = (int) s.get(2).toIntCoerce();
                ManagedSocket ms = openSockets.get(sockId);
                if (ms != null) {
                    if (optname == 3) { // SO_TYPE
                        outRes[0] = Value.fromInt(ms.sockType);
                    } else {
                        outRes[0] = Value.fromInt(ms.options.getOrDefault(optname, 0));
                    }
                } else {
                    outRes[0] = Value.fromInt(0);
                }
                return;
            }
            case 92 -> { // M_SOCK_SELECT: `{read_socks, write_socks, err_socks, all_socks, timeout_usec, timeout_sec}`
                if (!arg.isSeq() || arg.asSeq().size() < 6) {
                    outRes[0] = Value.fromInt(-15);
                    return;
                }
                Sequence s = arg.asSeq();
                Sequence rList = s.get(0).isSeq() ? s.get(0).asSeq() : null;
                Sequence wList = s.get(1).isSeq() ? s.get(1).asSeq() : null;
                Sequence aList = s.get(3).isSeq() ? s.get(3).asSeq() : null;
                long usec = s.get(4).toIntCoerce();
                long sec = s.get(5).toIntCoerce();
                long timeoutMs = Math.max(1L, sec * 1000L + usec / 1000L);

                if (aList == null || aList.size() == 0) {
                    outRes[0] = Value.emptySeq();
                    return;
                }

                // Wait slightly if needed so loopback connections become ready
                try { Thread.sleep(Math.min(10L, timeoutMs)); } catch (InterruptedException ignored) {}

                Sequence res = new Sequence(aList.size());
                for (int i = 0; i < aList.size(); i++) {
                    Value sockVal = aList.get(i);
                    long id = sockVal.isSeq() && sockVal.asSeq().size() > 0 ? sockVal.asSeq().get(0).toIntCoerce() : -1;
                    boolean wantRead = listContainsSocket(rList, id);
                    boolean wantWrite = listContainsSocket(wList, id);

                    Sequence item = new Sequence(4);
                    item.setElement(0, sockVal);
                    item.setElement(1, Value.fromInt(wantRead ? 1 : 0));
                    item.setElement(2, Value.fromInt(wantWrite ? 1 : 0));
                    item.setElement(3, Value.fromInt(0));
                    res.setElement(i, Value.fromSeq(item));
                }
                outRes[0] = Value.fromSeq(res);
                return;
            }
            case 93 -> { // M_SOCK_SENDTO: `{sock, data, flags, address_str, port}`
                if (!arg.isSeq() || arg.asSeq().size() < 5 || !arg.asSeq().get(0).isSeq()) {
                    outRes[0] = Value.fromInt(-15);
                    return;
                }
                Sequence s = arg.asSeq();
                long sockId = s.get(0).asSeq().get(0).toIntCoerce();
                byte[] data = s.get(1).toRawBytes();
                String host = s.get(3).toUtf8String();
                int port = (int) s.get(4).toIntCoerce();
                ManagedSocket ms = openSockets.get(sockId);
                if (ms == null || ms.udpChan == null) {
                    outRes[0] = Value.fromInt(-32);
                    return;
                }
                try {
                    if (host.isEmpty()) host = (ms.family == 10) ? "::1" : "127.0.0.1";
                    InetSocketAddress target = new InetSocketAddress(InetAddress.getByName(host), port);
                    int sent = ms.udpChan.send(ByteBuffer.wrap(data), target);
                    outRes[0] = Value.fromInt(sent);
                } catch (IOException e) {
                    outRes[0] = Value.fromInt(-15);
                }
                return;
            }
            case 94 -> { // M_SOCK_RECVFROM: `{sock, flags}` -> `{client_ip, client_port, data}`
                if (!arg.isSeq() || arg.asSeq().size() < 2 || !arg.asSeq().get(0).isSeq()) {
                    outRes[0] = Value.fromInt(-15);
                    return;
                }
                Sequence s = arg.asSeq();
                long sockId = s.get(0).asSeq().get(0).toIntCoerce();
                ManagedSocket ms = openSockets.get(sockId);
                if (ms == null || ms.udpChan == null) {
                    outRes[0] = Value.fromInt(-32);
                    return;
                }
                try {
                    ByteBuffer buf = ByteBuffer.allocate(8192);
                    SocketAddress sa = ms.udpChan.receive(buf);
                    if (!(sa instanceof InetSocketAddress isa)) {
                        outRes[0] = Value.fromInt(-15);
                        return;
                    }
                    buf.flip();
                    byte[] bytes = new byte[buf.remaining()];
                    buf.get(bytes);
                    String peerIp = formatIpAddress(isa.getAddress());
                    Sequence res = new Sequence(3);
                    res.setElement(0, Value.fromString(peerIp));
                    res.setElement(1, Value.fromInt(isa.getPort()));
                    res.setElement(2, Value.fromRawBytes(bytes));
                    outRes[0] = Value.fromSeq(res);
                } catch (IOException e) {
                    outRes[0] = Value.fromInt(-15);
                }
                return;
            }
            case 96 -> { // M_SOCK_ERROR_CODE
                outRes[0] = Value.fromInt(lastSockErrno);
                return;
            }

            default -> {}
        }
    }

    private static boolean listContainsSocket(Sequence list, long targetId) {
        if (list == null) return false;
        for (int i = 0; i < list.size(); i++) {
            Value item = list.get(i);
            if (item.isSeq() && item.asSeq().size() > 0 && item.asSeq().get(0).toIntCoerce() == targetId) {
                return true;
            }
        }
        return false;
    }

    public static String formatIpAddress(InetAddress addr) {
        if (addr == null) return "127.0.0.1";
        if (addr instanceof Inet6Address) {
            byte[] b = addr.getAddress();
            boolean isLoopback = true;
            for (int i = 0; i < 15; i++) {
                if (b[i] != 0) { isLoopback = false; break; }
            }
            if (isLoopback && b[15] == 1) {
                return "::1";
            }
        }
        String ip = addr.getHostAddress();
        int pct = ip.indexOf('%');
        return pct >= 0 ? ip.substring(0, pct) : ip;
    }

    // -------------------------------------------------------------------------
    // HTTP / HTTPS Client & Server (200..204)
    // -------------------------------------------------------------------------

}
