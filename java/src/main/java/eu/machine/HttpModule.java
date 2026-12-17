package eu.machine;

import eu.Sequence;
import eu.VM;
import eu.Value;

import javax.net.ssl.*;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.*;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.KeyFactory;
import java.security.KeyStore;
import java.security.PrivateKey;
import java.security.SecureRandom;
import java.security.cert.Certificate;
import java.security.cert.CertificateFactory;
import java.security.spec.PKCS8EncodedKeySpec;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Base64;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicLong;

/**
 * HTTP/HTTPS client, TLS server, and virtual-thread worker fork module (IDs 200..206).
 */
public final class HttpModule implements MachineModule {

    private static final int[] IDS = {200, 201, 202, 203, 204, 205, 206, 410, 411, 412, 413, 414};
    private static final String WS_MAGIC_GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";

    private static final class WsConnInstance {
        final Socket socket;
        final InputStream in;
        final OutputStream out;
        final boolean isClient;

        WsConnInstance(Socket socket, InputStream in, OutputStream out, boolean isClient) {
            this.socket = socket;
            this.in = in;
            this.out = out;
            this.isClient = isClient;
        }
    }

    private static final class HttpServerInstance {
        final ServerSocket serverSocket;
        final SSLContext sslContext;
        final boolean isTls;

        HttpServerInstance(ServerSocket serverSocket, SSLContext sslContext, boolean isTls) {
            this.serverSocket = serverSocket;
            this.sslContext = sslContext;
            this.isTls = isTls;
        }
    }

    private static final class HttpConnInstance {
        final Socket socket;
        final InputStream in;
        final OutputStream out;

        HttpConnInstance(Socket socket, InputStream in, OutputStream out) {
            this.socket = socket;
            this.in = in;
            this.out = out;
        }
    }

    private final Map<Long, HttpServerInstance> httpServers = new ConcurrentHashMap<>();
    private final Map<Long, HttpConnInstance> httpConns = new ConcurrentHashMap<>();
    private final Map<Long, WsConnInstance> wsConns = new ConcurrentHashMap<>();
    private final AtomicLong nextHttpId = new AtomicLong(1);
    private final Map<Long, Thread> workerThreads = new ConcurrentHashMap<>();
    private final AtomicLong nextWorkerPid = new AtomicLong(1000);

    @Override
    public int[] handledIds() {
        return IDS;
    }

    @Override
    public Value execute(int funcId, Value arg, VM vm, int destAbsReg) {
        Value[] outRes = { Value.fromInt(0) };
        dispatch(funcId, arg, outRes, vm, destAbsReg);
        return outRes[0];
    }

    private void dispatch(int funcId, Value arg, Value[] outRes, VM vm, int destAbsReg) {
        switch (funcId) {
            case 200 -> { // M_HTTP_REQUEST
                outRes[0] = execHttpRequest(arg);
                return;
            }
            case 201 -> { // M_HTTP_SERVER_NEW
                outRes[0] = execHttpServerNew(arg);
                return;
            }
            case 202 -> { // M_HTTP_SERVER_ACCEPT
                outRes[0] = execHttpServerAccept(arg);
                return;
            }
            case 203 -> { // M_HTTP_SERVER_REPLY
                outRes[0] = execHttpServerReply(arg);
                return;
            }
            case 204 -> { // M_HTTP_SERVER_CLOSE
                outRes[0] = execHttpServerClose(arg);
                return;
            }
            case 205 -> { // M_HTTP_FORK: spawn background worker virtual thread with cloned VM state
                System.out.flush();
                System.err.flush();
                long pid = nextWorkerPid.getAndIncrement();
                Thread t = vm.spawnForkedWorker(pid, destAbsReg);
                workerThreads.put(pid, t);
                outRes[0] = Value.fromInt(pid);
                return;
            }
            case 206 -> { // M_HTTP_KILL_WAIT: `{pid, sig}`
                if (arg.isSeq() && arg.asSeq().size() >= 2) {
                    long pid = arg.asSeq().get(0).toIntCoerce();
                    int sig = (int) arg.asSeq().get(1).toIntCoerce();
                    Thread t = workerThreads.remove(pid);
                    if (t != null) {
                        if (sig > 0) {
                            t.interrupt();
                        }
                        try {
                            t.join(1500);
                        } catch (InterruptedException e) {
                            Thread.currentThread().interrupt();
                        }
                        outRes[0] = Value.fromInt(1);
                        return;
                    }
                }
                outRes[0] = Value.fromInt(0);
                return;
            }
            case 410 -> { // M_WS_ACCEPT
                outRes[0] = execWsAccept(arg);
                return;
            }
            case 411 -> { // M_WS_CONNECT
                outRes[0] = execWsConnect(arg);
                return;
            }
            case 412 -> { // M_WS_SEND
                outRes[0] = execWsSend(arg);
                return;
            }
            case 413 -> { // M_WS_RECV
                outRes[0] = execWsRecv(arg);
                return;
            }
            case 414 -> { // M_WS_CLOSE
                outRes[0] = execWsClose(arg);
                return;
            }

            default -> {}
        }
    }

    private static SSLContext createTrustAllSslContext() throws Exception {
        TrustManager[] trustAll = new TrustManager[]{
            new X509ExtendedTrustManager() {
                @Override public void checkClientTrusted(java.security.cert.X509Certificate[] c, String a, Socket s) {}
                @Override public void checkServerTrusted(java.security.cert.X509Certificate[] c, String a, Socket s) {}
                @Override public void checkClientTrusted(java.security.cert.X509Certificate[] c, String a, SSLEngine e) {}
                @Override public void checkServerTrusted(java.security.cert.X509Certificate[] c, String a, SSLEngine e) {}
                @Override public void checkClientTrusted(java.security.cert.X509Certificate[] c, String a) {}
                @Override public void checkServerTrusted(java.security.cert.X509Certificate[] c, String a) {}
                @Override public java.security.cert.X509Certificate[] getAcceptedIssuers() {
                    return new java.security.cert.X509Certificate[0];
                }
            }
        };
        SSLContext ctx = SSLContext.getInstance("TLS");
        ctx.init(null, trustAll, new SecureRandom());
        return ctx;
    }

    private Value execHttpRequest(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 4) {
            return Value.fromInt(-1);
        }
        Sequence reqArgs = arg.asSeq();
        String method = reqArgs.get(0).toUtf8String();
        String url = reqArgs.get(1).toUtf8String();
        byte[] reqBody = reqArgs.get(2).toRawBytes();
        Sequence customHdrs = reqArgs.get(3).isSeq() ? reqArgs.get(3).asSeq() : null;
        long timeoutMs = (reqArgs.size() >= 5) ? reqArgs.get(4).toIntCoerce() : 10000L;
        boolean verifySsl = (reqArgs.size() >= 6) ? (reqArgs.get(5).toIntCoerce() != 0) : true;
        boolean followRedirects = (reqArgs.size() >= 7) ? (reqArgs.get(6).toIntCoerce() != 0) : true;

        try {
            HttpClient.Builder cb = HttpClient.newBuilder()
                .version(HttpClient.Version.HTTP_1_1)
                .followRedirects(followRedirects ? HttpClient.Redirect.NORMAL : HttpClient.Redirect.NEVER)
                .connectTimeout(Duration.ofMillis(timeoutMs > 0 ? timeoutMs : 10000L));
            if (!verifySsl) {
                cb.sslContext(createTrustAllSslContext());
            }
            HttpClient client = cb.build();

            HttpRequest.BodyPublisher bodyPub = (reqBody.length > 0 || "POST".equals(method) || "PUT".equals(method) || "PATCH".equals(method))
                ? HttpRequest.BodyPublishers.ofByteArray(reqBody)
                : HttpRequest.BodyPublishers.noBody();

            HttpRequest.Builder rb = HttpRequest.newBuilder()
                .uri(URI.create(url))
                .timeout(Duration.ofMillis(timeoutMs > 0 ? timeoutMs : 10000L))
                .method(method, bodyPub);

            boolean hasUserAgent = false;
            if (customHdrs != null) {
                for (int i = 0; i < customHdrs.size(); i++) {
                    Value h = customHdrs.get(i);
                    if (h.isSeq() && h.asSeq().size() >= 2) {
                        String k = h.asSeq().get(0).toUtf8String();
                        String v = h.asSeq().get(1).toUtf8String();
                        if ("user-agent".equalsIgnoreCase(k)) hasUserAgent = true;
                        rb.header(k, v);
                    }
                }
            }
            if (!hasUserAgent) {
                rb.header("User-Agent", "Euphoria-libcurl/4.1");
            }

            HttpResponse<byte[]> resp = client.send(rb.build(), HttpResponse.BodyHandlers.ofByteArray());
            Sequence respHdrs = new Sequence();
            for (Map.Entry<String, List<String>> entry : resp.headers().map().entrySet()) {
                String k = entry.getKey();
                if (k == null || k.startsWith(":")) continue;
                for (String v : entry.getValue()) {
                    Sequence kv = new Sequence(2);
                    kv.setElement(0, Value.fromString(k));
                    kv.setElement(1, Value.fromString(v));
                    respHdrs.addElement(Value.fromSeq(kv));
                }
            }

            Sequence res = new Sequence(3);
            res.setElement(0, Value.fromInt(resp.statusCode()));
            res.setElement(1, Value.fromRawBytes(resp.body()));
            res.setElement(2, Value.fromSeq(respHdrs));
            return Value.fromSeq(res);
        } catch (Exception e) {
            Sequence res = new Sequence(3);
            res.setElement(0, Value.fromInt(-7));
            String msg = e.getClass().getSimpleName() + ": " + (e.getMessage() != null ? e.getMessage() : "HTTP Request Error");
            res.setElement(1, Value.fromString(msg));
            res.setElement(2, Value.emptySeq());
            return Value.fromSeq(res);
        }
    }

    private static SSLContext createServerSslContextFromPem(String certPemPath, String keyPemPath) throws Exception {
        Certificate[] chain;
        try (InputStream cis = Files.newInputStream(Path.of(certPemPath))) {
            var certs = CertificateFactory.getInstance("X.509").generateCertificates(cis);
            if (certs.isEmpty()) {
                throw new IOException("No X.509 certificates found in " + certPemPath);
            }
            chain = certs.toArray(new Certificate[0]);
        }
        String keyPem = Files.readString(Path.of(keyPemPath), StandardCharsets.US_ASCII);
        String b64 = keyPem
            .replaceAll("-----BEGIN [A-Z0-9 ]+-----", "")
            .replaceAll("-----END [A-Z0-9 ]+-----", "")
            .replaceAll("\\s+", "");
        byte[] der = Base64.getDecoder().decode(b64);
        if (keyPem.contains("BEGIN RSA PRIVATE KEY")) {
            // Wrap PKCS#1 RSA private key in PKCS#8 PrivateKeyInfo
            der = wrapPkcs1ToPkcs8(der);
        }
        PKCS8EncodedKeySpec keySpec = new PKCS8EncodedKeySpec(der);
        PrivateKey privKey = null;
        for (String alg : List.of("RSA", "EC", "Ed25519", "EdDSA")) {
            try {
                privKey = KeyFactory.getInstance(alg).generatePrivate(keySpec);
                break;
            } catch (Exception ignored) {}
        }
        if (privKey == null) {
            throw new IOException("Unsupported private key format in " + keyPemPath);
        }

        KeyStore ks = KeyStore.getInstance(KeyStore.getDefaultType());
        ks.load(null, null);
        ks.setKeyEntry("server", privKey, new char[0], chain);

        KeyManagerFactory kmf = KeyManagerFactory.getInstance(KeyManagerFactory.getDefaultAlgorithm());
        kmf.init(ks, new char[0]);

        SSLContext sslCtx = SSLContext.getInstance("TLS");
        sslCtx.init(kmf.getKeyManagers(), null, new SecureRandom());
        return sslCtx;
    }

    private static byte[] wrapPkcs1ToPkcs8(byte[] pkcs1) {
        byte[] rsaOid = new byte[]{
            0x30, 0x0d, 0x06, 0x09, 0x2a, (byte) 0x86, 0x48, (byte) 0x86,
            (byte) 0xf7, 0x0d, 0x01, 0x01, 0x01, 0x05, 0x00
        };
        byte[] version = new byte[]{0x02, 0x01, 0x00};
        byte[] octetStr = encodeDerTagLength((byte) 0x04, pkcs1);
        byte[] body = new byte[version.length + rsaOid.length + octetStr.length];
        System.arraycopy(version, 0, body, 0, version.length);
        System.arraycopy(rsaOid, 0, body, version.length, rsaOid.length);
        System.arraycopy(octetStr, 0, body, version.length + rsaOid.length, octetStr.length);
        return encodeDerTagLength((byte) 0x30, body);
    }

    private static byte[] encodeDerTagLength(byte tag, byte[] content) {
        int len = content.length;
        ByteArrayOutputStream bos = new ByteArrayOutputStream(len + 8);
        bos.write(tag);
        if (len < 128) {
            bos.write(len);
        } else if (len < 256) {
            bos.write(0x81);
            bos.write(len);
        } else {
            bos.write(0x82);
            bos.write((len >>> 8) & 0xFF);
            bos.write(len & 0xFF);
        }
        bos.write(content, 0, len);
        return bos.toByteArray();
    }

    private Value execHttpServerNew(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 4) {
            return Value.fromInt(-1);
        }
        Sequence s = arg.asSeq();
        String host = s.get(0).toUtf8String();
        int port = (int) s.get(1).toIntCoerce();
        String certPem = s.get(2).toUtf8String();
        String keyPem = s.get(3).toUtf8String();

        SSLContext sslCtx = null;
        boolean isTls = !certPem.isEmpty() && !keyPem.isEmpty();
        if (isTls) {
            try {
                sslCtx = createServerSslContextFromPem(certPem, keyPem);
            } catch (Exception e) {
                return Value.fromInt(-6);
            }
        }

        try {
            if (host.isEmpty()) host = "0.0.0.0";
            ServerSocket ss = new ServerSocket();
            ss.setReuseAddress(true);
            ss.bind(new InetSocketAddress(InetAddress.getByName(host), port), 64);
            long srvId = nextHttpId.getAndIncrement();
            httpServers.put(srvId, new HttpServerInstance(ss, sslCtx, isTls));
            return Value.fromInt(srvId);
        } catch (IOException e) {
            return Value.fromInt(-4);
        }
    }

    private Value execHttpServerAccept(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 2) {
            return Value.fromInt(-1);
        }
        long srvId = arg.asSeq().get(0).toIntCoerce();
        int timeoutMs = (int) arg.asSeq().get(1).toIntCoerce();
        HttpServerInstance srv = httpServers.get(srvId);
        if (srv == null) {
            return Value.fromInt(-1);
        }

        Socket clientSock = null;
        int waited = 0;
        int step = Math.min(Math.max(10, timeoutMs), 100);
        while (waited < timeoutMs) {
            if (Thread.currentThread().isInterrupted() || srv.serverSocket.isClosed()) {
                return Value.fromInt(-1);
            }
            try {
                srv.serverSocket.setSoTimeout(step);
                clientSock = srv.serverSocket.accept();
                break;
            } catch (SocketTimeoutException ste) {
                waited += step;
            } catch (IOException e) {
                return Value.fromInt(-1);
            }
        }
        if (clientSock == null) {
            return Value.fromInt(0);
        }

        try {
            clientSock.setSoTimeout(5000);
            Socket activeSock = clientSock;
            if (srv.isTls && srv.sslContext != null) {
                SSLSocket sslSock = (SSLSocket) srv.sslContext.getSocketFactory().createSocket(
                    clientSock, clientSock.getInetAddress().getHostAddress(), clientSock.getPort(), true);
                sslSock.setUseClientMode(false);
                sslSock.startHandshake();
                activeSock = sslSock;
            }

            InputStream in = activeSock.getInputStream();
            OutputStream out = activeSock.getOutputStream();

            ByteArrayOutputStream rawReq = new ByteArrayOutputStream(1024);
            int hdrEnd = -1;
            int contentLength = 0;
            byte[] buf = new byte[8192];

            for (;;) {
                int n = in.read(buf);
                if (n <= 0) break;
                rawReq.write(buf, 0, n);
                byte[] cur = rawReq.toByteArray();
                if (hdrEnd < 0) {
                    hdrEnd = findDoubleCrlf(cur);
                    if (hdrEnd >= 0) {
                        String hdrBlock = new String(cur, 0, hdrEnd, StandardCharsets.ISO_8859_1);
                        for (String line : hdrBlock.split("\r\n")) {
                            int col = line.indexOf(':');
                            if (col > 0) {
                                String k = line.substring(0, col).trim();
                                if ("content-length".equalsIgnoreCase(k)) {
                                    try {
                                        contentLength = Math.max(0, Integer.parseInt(line.substring(col + 1).trim()));
                                    } catch (NumberFormatException ignored) {}
                                }
                            }
                        }
                    }
                }
                if (hdrEnd >= 0 && cur.length >= hdrEnd + 4 + contentLength) {
                    break;
                }
            }

            byte[] allBytes = rawReq.toByteArray();
            String hdrPart = (hdrEnd >= 0)
                ? new String(allBytes, 0, hdrEnd, StandardCharsets.UTF_8)
                : new String(allBytes, StandardCharsets.UTF_8);
            byte[] bodyBytes = (hdrEnd >= 0 && allBytes.length >= hdrEnd + 4)
                ? Arrays.copyOfRange(allBytes, hdrEnd + 4, Math.min(allBytes.length, hdrEnd + 4 + contentLength))
                : new byte[0];

            String method = "GET";
            String fullTarget = "/";
            int firstNl = hdrPart.indexOf("\r\n");
            String reqLine = (firstNl >= 0) ? hdrPart.substring(0, firstNl) : hdrPart;
            int sp1 = reqLine.indexOf(' ');
            if (sp1 >= 0) {
                method = reqLine.substring(0, sp1);
                int sp2 = reqLine.indexOf(' ', sp1 + 1);
                fullTarget = (sp2 >= 0) ? reqLine.substring(sp1 + 1, sp2) : reqLine.substring(sp1 + 1);
            }

            String path = fullTarget;
            String query = "";
            int qpos = fullTarget.indexOf('?');
            if (qpos >= 0) {
                path = fullTarget.substring(0, qpos);
                query = fullTarget.substring(qpos + 1);
            }

            Sequence hdrSeq = new Sequence();
            if (firstNl >= 0) {
                String[] lines = hdrPart.substring(firstNl + 2).split("\r\n");
                for (String line : lines) {
                    int col = line.indexOf(':');
                    if (col > 0) {
                        String k = line.substring(0, col);
                        String v = line.substring(col + 1).stripLeading();
                        Sequence kv = new Sequence(2);
                        kv.setElement(0, Value.fromString(k));
                        kv.setElement(1, Value.fromString(v));
                        hdrSeq.addElement(Value.fromSeq(kv));
                    }
                }
            }

            String clientIp = SocketModule.formatIpAddress(clientSock.getInetAddress());
            long connId = nextHttpId.getAndIncrement();
            httpConns.put(connId, new HttpConnInstance(activeSock, in, out));

            Sequence res = new Sequence(7);
            res.setElement(0, Value.fromInt(connId));
            res.setElement(1, Value.fromString(method));
            res.setElement(2, Value.fromString(path));
            res.setElement(3, Value.fromString(query));
            res.setElement(4, Value.fromRawBytes(bodyBytes));
            res.setElement(5, Value.fromSeq(hdrSeq));
            res.setElement(6, Value.fromString(clientIp));
            return Value.fromSeq(res);
        } catch (Exception e) {
            try { clientSock.close(); } catch (IOException ignored) {}
            return Value.fromInt(0);
        }
    }

    private static int findDoubleCrlf(byte[] b) {
        for (int i = 0; i + 3 < b.length; i++) {
            if (b[i] == '\r' && b[i + 1] == '\n' && b[i + 2] == '\r' && b[i + 3] == '\n') {
                return i;
            }
        }
        return -1;
    }

    private Value execHttpServerReply(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 4) {
            return Value.fromInt(-1);
        }
        Sequence s = arg.asSeq();
        long connId = s.get(0).toIntCoerce();
        int status = (int) s.get(1).toIntCoerce();
        byte[] body = s.get(2).toRawBytes();
        String ctype = s.get(3).toUtf8String();
        Sequence extra = (s.size() >= 5 && s.get(4).isSeq()) ? s.get(4).asSeq() : null;

        HttpConnInstance conn = httpConns.remove(connId);
        if (conn == null) {
            return Value.fromInt(-1);
        }

        String reason = switch (status) {
            case 201 -> "Created";
            case 204 -> "No Content";
            case 301 -> "Moved Permanently";
            case 302 -> "Found";
            case 400 -> "Bad Request";
            case 401 -> "Unauthorized";
            case 403 -> "Forbidden";
            case 404 -> "Not Found";
            case 500 -> "Internal Server Error";
            default  -> "OK";
        };

        StringBuilder wire = new StringBuilder(256);
        wire.append("HTTP/1.1 ").append(status).append(' ').append(reason).append("\r\n");
        wire.append("Content-Type: ").append(ctype.isEmpty() ? "text/plain; charset=utf-8" : ctype).append("\r\n");
        wire.append("Content-Length: ").append(body.length).append("\r\n");
        wire.append("Connection: close\r\n");
        if (extra != null) {
            for (int i = 0; i < extra.size(); i++) {
                Value h = extra.get(i);
                if (h.isSeq() && h.asSeq().size() >= 2) {
                    wire.append(h.asSeq().get(0).toUtf8String())
                        .append(": ")
                        .append(h.asSeq().get(1).toUtf8String())
                        .append("\r\n");
                }
            }
        }
        wire.append("\r\n");

        boolean ok = true;
        try {
            conn.out.write(wire.toString().getBytes(StandardCharsets.UTF_8));
            conn.out.write(body);
            conn.out.flush();
        } catch (IOException e) {
            ok = false;
        } finally {
            try { conn.socket.close(); } catch (IOException ignored) {}
        }
        return Value.fromInt(ok ? 1 : 0);
    }

    private Value execHttpServerClose(Value arg) {
        long srvId = (arg.isSeq() && arg.asSeq().size() > 0)
            ? arg.asSeq().get(0).toIntCoerce()
            : arg.toIntCoerce();
        HttpServerInstance srv = httpServers.remove(srvId);
        if (srv != null) {
            try { srv.serverSocket.close(); } catch (IOException ignored) {}
            return Value.fromInt(1);
        }
        return Value.fromInt(0);
    }

    // =========================================================================
    // RFC 6455 Native WebSocket Server & Client (IDs 410..414)
    // =========================================================================

    private static String computeWsAcceptKey(String secKey) throws Exception {
        java.security.MessageDigest sha1 = java.security.MessageDigest.getInstance("SHA-1");
        byte[] digest = sha1.digest((secKey.trim() + WS_MAGIC_GUID).getBytes(StandardCharsets.US_ASCII));
        return Base64.getEncoder().encodeToString(digest);
    }

    private Value execWsAccept(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 2) return Value.fromInt(-1);
        Sequence s = arg.asSeq();
        long connId = s.get(0).toIntCoerce();
        String secKey = s.get(1).toUtf8String();
        if (secKey.isBlank()) return Value.fromInt(-1);

        HttpConnInstance conn = httpConns.remove(connId);
        if (conn == null) return Value.fromInt(-1);

        try {
            String accept = computeWsAcceptKey(secKey);
            String resp = "HTTP/1.1 101 Switching Protocols\r\n"
                    + "Upgrade: websocket\r\n"
                    + "Connection: Upgrade\r\n"
                    + "Sec-WebSocket-Accept: " + accept + "\r\n\r\n";
            conn.out.write(resp.getBytes(StandardCharsets.US_ASCII));
            conn.out.flush();

            long wsId = nextHttpId.getAndIncrement();
            wsConns.put(wsId, new WsConnInstance(conn.socket, conn.in, conn.out, false));
            return Value.fromInt(wsId);
        } catch (Exception e) {
            try { conn.socket.close(); } catch (IOException ignored) {}
            return Value.fromInt(-1);
        }
    }

    private Value execWsConnect(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 1) return Value.fromInt(-1);
        Sequence s = arg.asSeq();
        String urlStr = s.get(0).toUtf8String();
        Sequence extraHdrs = (s.size() >= 2 && s.get(1).isSeq()) ? s.get(1).asSeq() : null;
        int timeoutMs = (s.size() >= 3) ? (int) s.get(2).toIntCoerce() : 10000;
        boolean verifySsl = (s.size() >= 4) ? (s.get(3).toIntCoerce() != 0) : true;

        try {
            URI uri = URI.create(urlStr);
            String scheme = uri.getScheme() != null ? uri.getScheme().toLowerCase() : "ws";
            boolean tls = "wss".equals(scheme) || "https".equals(scheme);
            String host = uri.getHost();
            int port = uri.getPort();
            if (port <= 0) port = tls ? 443 : 80;
            String path = (uri.getRawPath() == null || uri.getRawPath().isEmpty()) ? "/" : uri.getRawPath();
            if (uri.getRawQuery() != null && !uri.getRawQuery().isEmpty()) {
                path += "?" + uri.getRawQuery();
            }

            Socket sock;
            if (tls) {
                SSLContext sslCtx = verifySsl ? SSLContext.getDefault() : createTrustAllSslContext();
                SSLSocket sslSock = (SSLSocket) sslCtx.getSocketFactory().createSocket();
                sslSock.connect(new InetSocketAddress(host, port), timeoutMs > 0 ? timeoutMs : 10000);
                if (verifySsl) {
                    SSLParameters params = sslSock.getSSLParameters();
                    params.setEndpointIdentificationAlgorithm("HTTPS");
                    sslSock.setSSLParameters(params);
                }
                sslSock.startHandshake();
                sock = sslSock;
            } else {
                sock = new Socket();
                sock.connect(new InetSocketAddress(host, port), timeoutMs > 0 ? timeoutMs : 10000);
            }
            sock.setSoTimeout(timeoutMs > 0 ? timeoutMs : 10000);

            byte[] nonce = new byte[16];
            new SecureRandom().nextBytes(nonce);
            String secKey = Base64.getEncoder().encodeToString(nonce);
            String expectedAccept = computeWsAcceptKey(secKey);

            StringBuilder req = new StringBuilder();
            req.append("GET ").append(path).append(" HTTP/1.1\r\n");
            req.append("Host: ").append(host).append((port == 80 || port == 443) ? "" : (":" + port)).append("\r\n");
            req.append("Upgrade: websocket\r\n");
            req.append("Connection: Upgrade\r\n");
            req.append("Sec-WebSocket-Key: ").append(secKey).append("\r\n");
            req.append("Sec-WebSocket-Version: 13\r\n");
            if (extraHdrs != null) {
                for (int i = 0; i < extraHdrs.size(); i++) {
                    Value h = extraHdrs.get(i);
                    if (h.isSeq() && h.asSeq().size() >= 2) {
                        req.append(h.asSeq().get(0).toUtf8String()).append(": ")
                           .append(h.asSeq().get(1).toUtf8String()).append("\r\n");
                    }
                }
            }
            req.append("\r\n");

            OutputStream out = sock.getOutputStream();
            InputStream in = sock.getInputStream();
            out.write(req.toString().getBytes(StandardCharsets.US_ASCII));
            out.flush();

            // Read HTTP 101 response header byte-by-byte until \r\n\r\n (do not over-read WS frame bytes!)
            ByteArrayOutputStream hdrBuf = new ByteArrayOutputStream(256);
            int state = 0;
            while (state < 4) {
                int b = in.read();
                if (b < 0) {
                    sock.close();
                    return Value.fromInt(-1);
                }
                hdrBuf.write(b);
                if ((state == 0 && b == '\r') || (state == 1 && b == '\n')
                        || (state == 2 && b == '\r') || (state == 3 && b == '\n')) {
                    state++;
                } else {
                    state = (b == '\r') ? 1 : 0;
                }
                if (hdrBuf.size() > 16384) {
                    sock.close();
                    return Value.fromInt(-1);
                }
            }

            String hdrStr = hdrBuf.toString(StandardCharsets.US_ASCII);
            if (!hdrStr.startsWith("HTTP/1.1 101") && !hdrStr.startsWith("HTTP/1.0 101")) {
                sock.close();
                return Value.fromInt(-1);
            }
            boolean acceptOk = false;
            for (String line : hdrStr.split("\r\n")) {
                int col = line.indexOf(':');
                if (col > 0 && "sec-websocket-accept".equalsIgnoreCase(line.substring(0, col).trim())) {
                    acceptOk = expectedAccept.equals(line.substring(col + 1).trim());
                }
            }
            if (!acceptOk) {
                sock.close();
                return Value.fromInt(-1);
            }

            long wsId = nextHttpId.getAndIncrement();
            wsConns.put(wsId, new WsConnInstance(sock, in, out, true));
            return Value.fromInt(wsId);
        } catch (Exception e) {
            return Value.fromInt(-1);
        }
    }

    private static void writeWsFrame(WsConnInstance ws, int opcode, byte[] payload) throws IOException {
        synchronized (ws.out) {
            int b0 = 0x80 | (opcode & 0x0F); // FIN=1
            int len = payload.length;
            int maskBit = ws.isClient ? 0x80 : 0x00;

            ws.out.write(b0);
            if (len < 126) {
                ws.out.write(maskBit | len);
            } else if (len <= 0xFFFF) {
                ws.out.write(maskBit | 126);
                ws.out.write((len >>> 8) & 0xFF);
                ws.out.write(len & 0xFF);
            } else {
                ws.out.write(maskBit | 127);
                long l = len;
                for (int i = 7; i >= 0; i--) {
                    ws.out.write((int) ((l >>> (i * 8)) & 0xFF));
                }
            }

            if (ws.isClient) {
                byte[] mask = new byte[4];
                new SecureRandom().nextBytes(mask);
                ws.out.write(mask);
                byte[] masked = new byte[len];
                for (int i = 0; i < len; i++) {
                    masked[i] = (byte) (payload[i] ^ mask[i & 3]);
                }
                ws.out.write(masked);
            } else {
                ws.out.write(payload);
            }
            ws.out.flush();
        }
    }

    private static byte[] readExactBytes(InputStream in, int len) throws IOException {
        byte[] buf = new byte[len];
        int off = 0;
        while (off < len) {
            int n = in.read(buf, off, len - off);
            if (n < 0) throw new IOException("EOF");
            off += n;
        }
        return buf;
    }

    private Value execWsSend(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 2) return Value.fromInt(-1);
        Sequence s = arg.asSeq();
        long wsId = s.get(0).toIntCoerce();
        byte[] payload = s.get(1).toRawBytes();
        int opcode = (s.size() >= 3) ? (int) s.get(2).toIntCoerce() : 1;

        WsConnInstance ws = wsConns.get(wsId);
        if (ws == null) return Value.fromInt(-1);
        try {
            writeWsFrame(ws, opcode, payload);
            return Value.fromInt(1);
        } catch (IOException e) {
            return Value.fromInt(-1);
        }
    }

    private Value execWsRecv(Value arg) {
        if (!arg.isSeq() || arg.asSeq().size() < 1) return Value.fromInt(-1);
        Sequence s = arg.asSeq();
        long wsId = s.get(0).toIntCoerce();
        int timeoutMs = (s.size() >= 2) ? (int) s.get(1).toIntCoerce() : 30000;

        WsConnInstance ws = wsConns.get(wsId);
        if (ws == null) return Value.fromInt(-1);

        try {
            ws.socket.setSoTimeout(Math.max(0, timeoutMs));
            ByteArrayOutputStream assembled = new ByteArrayOutputStream();
            int messageOpcode = -1;

            for (;;) {
                int b0 = ws.in.read();
                if (b0 < 0) {
                    wsConns.remove(wsId);
                    try { ws.socket.close(); } catch (IOException ignored) {}
                    return Value.fromInt(0);
                }
                int b1 = ws.in.read();
                if (b1 < 0) {
                    wsConns.remove(wsId);
                    try { ws.socket.close(); } catch (IOException ignored) {}
                    return Value.fromInt(0);
                }

                boolean fin = (b0 & 0x80) != 0;
                int opcode = b0 & 0x0F;
                boolean masked = (b1 & 0x80) != 0;
                long len = b1 & 0x7F;
                if (len == 126) {
                    byte[] ext = readExactBytes(ws.in, 2);
                    len = ((ext[0] & 0xFF) << 8) | (ext[1] & 0xFF);
                } else if (len == 127) {
                    byte[] ext = readExactBytes(ws.in, 8);
                    len = 0;
                    for (int i = 0; i < 8; i++) len = (len << 8) | (ext[i] & 0xFF);
                }
                if (len > 32 * 1024 * 1024) {
                    throw new IOException("WebSocket frame exceeds 32 MB limit");
                }

                byte[] mask = masked ? readExactBytes(ws.in, 4) : null;
                byte[] payload = (len > 0) ? readExactBytes(ws.in, (int) len) : new byte[0];
                if (masked) {
                    for (int i = 0; i < payload.length; i++) {
                        payload[i] = (byte) (payload[i] ^ mask[i & 3]);
                    }
                }

                if (opcode == 0x8) { // Close
                    try { writeWsFrame(ws, 0x8, new byte[0]); } catch (IOException ignored) {}
                    wsConns.remove(wsId);
                    try { ws.socket.close(); } catch (IOException ignored) {}
                    return Value.fromInt(0);
                }
                if (opcode == 0x9) { // Ping -> auto Pong
                    writeWsFrame(ws, 0xA, payload);
                    continue;
                }
                if (opcode == 0xA) { // Pong -> return or continue
                    Sequence res = new Sequence(2);
                    res.setElement(0, Value.fromInt(0xA));
                    res.setElement(1, Value.fromRawBytes(payload));
                    return Value.fromSeq(res);
                }

                if (opcode != 0x0) {
                    messageOpcode = opcode;
                }
                assembled.write(payload);
                if (fin) {
                    Sequence res = new Sequence(2);
                    res.setElement(0, Value.fromInt(messageOpcode >= 0 ? messageOpcode : 1));
                    res.setElement(1, Value.fromRawBytes(assembled.toByteArray()));
                    return Value.fromSeq(res);
                }
            }
        } catch (SocketTimeoutException te) {
            return Value.fromInt(-2); // Timeout (connection still alive)
        } catch (IOException e) {
            wsConns.remove(wsId);
            try { ws.socket.close(); } catch (IOException ignored) {}
            return Value.fromInt(-1);
        }
    }

    private Value execWsClose(Value arg) {
        long wsId;
        int code = 1000;
        byte[] reasonBytes = new byte[0];
        if (arg.isSeq() && arg.asSeq().size() >= 1) {
            Sequence s = arg.asSeq();
            wsId = s.get(0).toIntCoerce();
            if (s.size() >= 2) code = (int) s.get(1).toIntCoerce();
            if (s.size() >= 3) reasonBytes = s.get(2).toRawBytes();
        } else {
            wsId = arg.toIntCoerce();
        }

        WsConnInstance ws = wsConns.remove(wsId);
        if (ws == null) return Value.fromInt(0);
        try {
            byte[] payload = new byte[2 + reasonBytes.length];
            payload[0] = (byte) ((code >>> 8) & 0xFF);
            payload[1] = (byte) (code & 0xFF);
            System.arraycopy(reasonBytes, 0, payload, 2, reasonBytes.length);
            writeWsFrame(ws, 0x8, payload);
        } catch (IOException ignored) {
        } finally {
            try { ws.socket.close(); } catch (IOException ignored) {}
        }
        return Value.fromInt(1);
    }

}
