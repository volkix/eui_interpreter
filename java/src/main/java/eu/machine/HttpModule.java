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

    private static final int[] IDS = {200, 201, 202, 203, 204, 205, 206};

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

        try {
            HttpClient.Builder cb = HttpClient.newBuilder()
                .version(HttpClient.Version.HTTP_1_1)
                .followRedirects(HttpClient.Redirect.NORMAL)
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

}
