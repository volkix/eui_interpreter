package eu;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sun.net.httpserver.Headers;
import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;
import com.sun.net.httpserver.HttpsConfigurator;
import com.sun.net.httpserver.HttpsParameters;
import com.sun.net.httpserver.HttpsServer;
import eu.Bytecode.Program;
import eu.Bytecode.RoutineProto;

import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.PBEKeySpec;
import javax.net.ssl.ExtendedSSLSession;
import javax.net.ssl.KeyManager;
import javax.net.ssl.KeyManagerFactory;
import javax.net.ssl.SNIHostName;
import javax.net.ssl.SNIServerName;
import javax.net.ssl.SSLContext;
import javax.net.ssl.SSLEngine;
import javax.net.ssl.SSLParameters;
import javax.net.ssl.SSLSession;
import javax.net.ssl.StandardConstants;
import javax.net.ssl.TrustManager;
import javax.net.ssl.X509ExtendedKeyManager;
import javax.net.ssl.X509ExtendedTrustManager;
import java.io.BufferedWriter;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.Socket;
import java.net.URI;
import java.net.URLDecoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.net.http.HttpTimeoutException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.nio.file.StandardOpenOption;
import java.nio.file.attribute.FileTime;
import java.security.KeyFactory;
import java.security.KeyStore;
import java.security.MessageDigest;
import java.security.Principal;
import java.security.PrivateKey;
import java.security.SecureRandom;
import java.security.cert.Certificate;
import java.security.cert.CertificateFactory;
import java.security.cert.X509Certificate;
import java.security.spec.KeySpec;
import java.security.spec.PKCS8EncodedKeySpec;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.time.ZonedDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Base64;
import java.util.Collection;
import java.util.Comparator;
import java.util.HexFormat;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ConcurrentLinkedQueue;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicLong;
import java.util.zip.GZIPOutputStream;

/**
 * Standalone Production-Ready Hybrid HTTP/HTTPS + Static + On-the-Fly ESP Web Server for Euphorix.
 *
 * <p>Features:
 * <ul>
 *   <li>High-speed static file streaming in Java 25 (Loom Virtual Threads, ETag/304, HEAD, Range/206, gzip).</li>
 *   <li>In-process pooled Euphorix VM bridge executing {@code std/esp.e} (Hot-Reload + Full JSP Mode).</li>
 *   <li>Zero-downtime TLS certificate hot-reload (PEM fullchain, PKCS#12/JKS, auto self-signed dev cert).</li>
 *   <li>Multi-domain Virtual Hosts (Host header routing + TLS SNI per-domain certificates).</li>
 *   <li>Reverse-Proxy rules ({@code proxies}) with X-Forwarded-* headers and 502/504 handling.</li>
 *   <li>HTTP Basic Auth ({@code auth}) supporting PBKDF2-HMAC-SHA256 ({@code std/auth.e} compatible), SHA-256, or plaintext.</li>
 *   <li>Per-IP Token-Bucket Rate-Limiting ({@code rate_limit}, HTTP 429) and CIDR IP Allow/Deny ACLs ({@code access}).</li>
 *   <li>Size-based rotating access log files ({@code access_log_file}).</li>
 * </ul>
 */
public final class HttpdServer {

    private static final ObjectMapper JSON = new ObjectMapper();
    private static final DateTimeFormatter HTTP_DATE = DateTimeFormatter.RFC_1123_DATE_TIME;
    private static final DateTimeFormatter LOG_DATE =
            DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss").withZone(ZoneOffset.systemDefault());

    private static final int DEFAULT_MAX_REQUEST_BODY_BYTES = 16 * 1024 * 1024; // 16 MB
    private static final int MAX_ESP_WORKERS = 32;

    private static final Set<String> BLOCKED_EXTENSIONS = Set.of(
            ".e", ".ex", ".exb", ".pem", ".key", ".p12", ".pfx", ".jks", ".aot",
            ".db", ".sqlite", ".sqlite3", ".sqlite-wal", ".sqlite-shm",
            ".sql", ".log", ".bak", ".env", ".swp"
    );

    private static final Set<String> BLOCKED_BASENAMES = Set.of(
            "httpd.json", "eu.cfg", "pom.xml", "makefile"
    );

    // Hop-by-hop + JDK HttpClient restricted request headers
    private static final Set<String> PROXY_SKIP_REQ_HEADERS = Set.of(
            "connection", "keep-alive", "proxy-authenticate", "proxy-authorization",
            "te", "trailer", "transfer-encoding", "upgrade",
            "host", "content-length", "expect"
    );

    private static final Set<String> PROXY_SKIP_RESP_HEADERS = Set.of(
            "connection", "keep-alive", "proxy-authenticate", "proxy-authorization",
            "te", "trailer", "transfer-encoding", "upgrade", "content-length"
    );

    private static final Map<String, String> MIME_TYPES = Map.ofEntries(
            Map.entry(".html", "text/html; charset=utf-8"),
            Map.entry(".htm",  "text/html; charset=utf-8"),
            Map.entry(".esp",  "text/html; charset=utf-8"),
            Map.entry(".css",  "text/css; charset=utf-8"),
            Map.entry(".js",   "application/javascript; charset=utf-8"),
            Map.entry(".mjs",  "application/javascript; charset=utf-8"),
            Map.entry(".json", "application/json; charset=utf-8"),
            Map.entry(".xml",  "application/xml; charset=utf-8"),
            Map.entry(".svg",  "image/svg+xml"),
            Map.entry(".txt",  "text/plain; charset=utf-8"),
            Map.entry(".md",   "text/markdown; charset=utf-8"),
            Map.entry(".csv",  "text/csv; charset=utf-8"),
            Map.entry(".png",  "image/png"),
            Map.entry(".jpg",  "image/jpeg"),
            Map.entry(".jpeg", "image/jpeg"),
            Map.entry(".gif",  "image/gif"),
            Map.entry(".webp", "image/webp"),
            Map.entry(".avif", "image/avif"),
            Map.entry(".ico",  "image/x-icon"),
            Map.entry(".woff", "font/woff"),
            Map.entry(".woff2","font/woff2"),
            Map.entry(".ttf",  "font/ttf"),
            Map.entry(".otf",  "font/otf"),
            Map.entry(".pdf",  "application/pdf"),
            Map.entry(".zip",  "application/zip"),
            Map.entry(".gz",   "application/gzip"),
            Map.entry(".wasm", "application/wasm"),
            Map.entry(".mp3",  "audio/mpeg"),
            Map.entry(".mp4",  "video/mp4"),
            Map.entry(".webm", "video/webm"),
            Map.entry(".xlsx", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
    );

    private static final Set<String> GZIPPABLE_PREFIXES = Set.of(
            "text/", "application/javascript", "application/json",
            "application/xml", "image/svg+xml"
    );

    // =========================================================================
    // Configuration Model (httpd.json + CLI overrides)
    // =========================================================================

    public static final class TlsConfig {
        public String cert = "";
        public String key = "";
        public String keystore = "";
        public String keystorePassword = "";
        public boolean selfSigned = false;
        public String selfSignedDir = ".httpd_tls";
        public String selfSignedHosts = "localhost,127.0.0.1";
        public int reloadIntervalSeconds = 10;

        public boolean isConfigured() {
            return selfSigned
                    || (!cert.isBlank() && !key.isBlank())
                    || !keystore.isBlank();
        }
    }

    public static final class ProxyRule {
        public String prefix = "/";
        public String target = "";
        public boolean stripPrefix = false;
        public boolean verifySsl = true;
        public int timeoutMs = 30000;
    }

    public static final class AuthRule {
        public String prefix = "/";
        public String realm = "Euphorix Protected";
        public Map<String, String> users = new LinkedHashMap<>();
    }

    public static final class RateLimitConfig {
        public boolean enabled = false;
        public double requestsPerSecond = 30.0;
        public int burst = 60;
        public boolean trustProxyHeaders = false;
    }

    public static final class IpAccessRule {
        public String prefix = "/";
        public List<String> allow = new ArrayList<>();
        public List<String> deny = new ArrayList<>();
    }

    public static final class AccessConfig {
        public List<String> allow = new ArrayList<>();
        public List<String> deny = new ArrayList<>();
        public List<IpAccessRule> paths = new ArrayList<>();
        public boolean trustProxyHeaders = false;
    }

    public static final class VHostConfig {
        public String domain = "";
        public String root = "";
        public TlsConfig tls = new TlsConfig();
        public List<String> indexFiles = new ArrayList<>();
        public List<ProxyRule> proxies = new ArrayList<>();
        public List<AuthRule> auth = new ArrayList<>();
    }

    public static final class Config {
        public String host = "127.0.0.1";
        public String root = ".";
        public int httpPort = 8080;
        public int httpsPort = 0;
        public boolean redirectHttps = false;

        public TlsConfig tls = new TlsConfig();

        // Static / Routing
        public List<String> indexFiles = new ArrayList<>(List.of("index.esp", "index.html", "index.htm"));
        public boolean cleanEspUrls = true;
        public boolean directoryListing = false;
        public boolean gzip = true;
        public int gzipMinBytes = 1024;
        public String cacheControl = "public, max-age=3600";

        // ESP
        public boolean espEnabled = true;
        public boolean espDevErrors = true;
        public String espCacheDir = ".esp_cache";
        public String espEuphorixBin = "";
        public List<String> includeDirs = new ArrayList<>();

        // Custom Error Pages (relative to webroot)
        public String errorPage404 = "";
        public String errorPage500 = "";

        // Response Headers
        public Map<String, String> headers = new LinkedHashMap<>(Map.of(
                "X-Content-Type-Options", "nosniff",
                "X-Frame-Options", "SAMEORIGIN",
                "Referrer-Policy", "strict-origin-when-cross-origin"
        ));

        // Production lighttpd-grade features
        public List<ProxyRule> proxies = new ArrayList<>();
        public List<AuthRule> auth = new ArrayList<>();
        public RateLimitConfig rateLimit = new RateLimitConfig();
        public AccessConfig access = new AccessConfig();
        public Map<String, VHostConfig> vhosts = new LinkedHashMap<>();

        // Logging
        public boolean accessLog = true;
        public String accessLogFile = "";
        public int accessLogMaxMb = 20;
        public int accessLogBackups = 5;

        // Hardening, Observability & ACME HTTP-01
        public int maxRequestBodyMb = 16;
        public int gracefulShutdownSec = 5;
        public boolean metricsEnabled = true;
        public String healthEndpoint = "/healthz";
        public String metricsEndpoint = "/metrics";
        public String acmeChallengeDir = "";

        public Path configBaseDir = Path.of(".").toAbsolutePath().normalize();

        public boolean hasAnyTlsConfigured() {
            if (tls.isConfigured()) return true;
            for (VHostConfig vh : vhosts.values()) {
                if (vh.tls != null && vh.tls.isConfigured()) return true;
            }
            return false;
        }
    }

    // =========================================================================
    // Zero-Downtime Reloadable TLS + SNI KeyManager
    // =========================================================================

    private static final class CertSource {
        final String label;
        final Path certPem;
        final Path keyPem;
        final Path keystorePath;
        final String keystorePassword;

        volatile X509ExtendedKeyManager delegate;
        volatile String realAlias;
        volatile String lastModSig = "";
        volatile long lastCheckMs = 0;

        CertSource(String label, Path certPem, Path keyPem, Path keystorePath, String keystorePassword) {
            this.label = label;
            this.certPem = certPem;
            this.keyPem = keyPem;
            this.keystorePath = keystorePath;
            this.keystorePassword = keystorePassword;
        }

        synchronized void loadInitial() throws Exception {
            reloadNow();
            this.lastCheckMs = System.currentTimeMillis();
        }

        void maybeReload(long intervalMs) {
            long now = System.currentTimeMillis();
            if (now - lastCheckMs < intervalMs) return;
            synchronized (this) {
                if (now - lastCheckMs < intervalMs) return;
                lastCheckMs = now;
                try {
                    String sig = computeModSignature();
                    if (!sig.equals(lastModSig)) {
                        reloadNow();
                        System.out.println("[HTTPD] TLS-Zertifikat neu geladen (Zero-Downtime): " + label);
                    }
                } catch (Exception e) {
                    System.err.println("[HTTPD] Warnung: TLS-Reload fehlgeschlagen für " + label
                            + " (behalte aktives Zertifikat): " + e.getMessage());
                }
            }
        }

        private String computeModSignature() throws IOException {
            if (keystorePath != null) {
                return Files.getLastModifiedTime(keystorePath).toMillis() + ":" + Files.size(keystorePath);
            }
            return Files.getLastModifiedTime(certPem).toMillis() + ":" + Files.size(certPem)
                    + "|" + Files.getLastModifiedTime(keyPem).toMillis() + ":" + Files.size(keyPem);
        }

        private void reloadNow() throws Exception {
            KeyStore ks;
            char[] pw;
            if (keystorePath != null) {
                pw = keystorePassword != null ? keystorePassword.toCharArray() : new char[0];
                String type = keystorePath.toString().toLowerCase(Locale.ROOT).endsWith(".jks") ? "JKS" : "PKCS12";
                ks = KeyStore.getInstance(type);
                try (InputStream is = Files.newInputStream(keystorePath)) {
                    ks.load(is, pw);
                }
            } else {
                ks = loadKeyStoreFromPem(certPem, keyPem);
                pw = new char[0];
            }

            KeyManagerFactory kmf = KeyManagerFactory.getInstance(KeyManagerFactory.getDefaultAlgorithm());
            kmf.init(ks, pw);
            X509ExtendedKeyManager km = null;
            for (KeyManager m : kmf.getKeyManagers()) {
                if (m instanceof X509ExtendedKeyManager xkm) {
                    km = xkm;
                    break;
                }
            }
            if (km == null) {
                throw new IOException("Kein X509ExtendedKeyManager verfügbar für " + label);
            }
            String alias = null;
            var aliases = ks.aliases();
            while (aliases.hasMoreElements()) {
                String a = aliases.nextElement();
                if (ks.isKeyEntry(a)) {
                    alias = a;
                    break;
                }
            }
            if (alias == null) {
                throw new IOException("Kein Private-Key-Eintrag im KeyStore für " + label);
            }
            this.delegate = km;
            this.realAlias = alias;
            this.lastModSig = computeModSignature();
        }
    }

    private static final class ReloadableSniKeyManager extends X509ExtendedKeyManager {
        private static final String DEFAULT_KEY = "__default__";
        private final CertSource defaultSource;
        private final Map<String, CertSource> sniSources;
        private final long reloadIntervalMs;

        ReloadableSniKeyManager(CertSource defaultSource, Map<String, CertSource> sniSources, long reloadIntervalMs) {
            this.defaultSource = defaultSource;
            this.sniSources = sniSources;
            this.reloadIntervalMs = Math.max(200L, reloadIntervalMs);
        }

        private CertSource resolveSource(String key) {
            if (key == null || DEFAULT_KEY.equals(key)) return defaultSource;
            CertSource exact = sniSources.get(key);
            if (exact != null) return exact;
            return defaultSource;
        }

        private String matchSniKey(String sniHost) {
            if (sniHost == null || sniHost.isBlank() || sniSources.isEmpty()) return DEFAULT_KEY;
            String lower = sniHost.toLowerCase(Locale.ROOT);
            if (sniSources.containsKey(lower)) return lower;
            int dot = lower.indexOf('.');
            if (dot > 0) {
                String wild = "*" + lower.substring(dot);
                if (sniSources.containsKey(wild)) return wild;
            }
            return DEFAULT_KEY;
        }

        private static String extractSniHost(SSLSession session) {
            if (session instanceof ExtendedSSLSession ext) {
                for (SNIServerName name : ext.getRequestedServerNames()) {
                    if (name.getType() == StandardConstants.SNI_HOST_NAME && name instanceof SNIHostName sni) {
                        return sni.getAsciiName();
                    }
                }
            }
            return null;
        }

        @Override
        public String chooseEngineServerAlias(String keyType, Principal[] issuers, SSLEngine engine) {
            String sniHost = engine != null ? extractSniHost(engine.getHandshakeSession()) : null;
            String key = matchSniKey(sniHost);
            CertSource src = resolveSource(key);
            src.maybeReload(reloadIntervalMs);
            String chosen = src.delegate.chooseEngineServerAlias(keyType, issuers, engine);
            if (chosen == null) return null;
            return key + "|" + chosen;
        }

        @Override
        public String chooseServerAlias(String keyType, Principal[] issuers, Socket socket) {
            defaultSource.maybeReload(reloadIntervalMs);
            String chosen = defaultSource.delegate.chooseServerAlias(keyType, issuers, socket);
            if (chosen == null) return null;
            return DEFAULT_KEY + "|" + chosen;
        }

        @Override
        public X509Certificate[] getCertificateChain(String alias) {
            int sep = alias != null ? alias.indexOf('|') : -1;
            if (sep > 0) {
                CertSource src = resolveSource(alias.substring(0, sep));
                return src.delegate.getCertificateChain(alias.substring(sep + 1));
            }
            return defaultSource.delegate.getCertificateChain(alias);
        }

        @Override
        public PrivateKey getPrivateKey(String alias) {
            int sep = alias != null ? alias.indexOf('|') : -1;
            if (sep > 0) {
                CertSource src = resolveSource(alias.substring(0, sep));
                return src.delegate.getPrivateKey(alias.substring(sep + 1));
            }
            return defaultSource.delegate.getPrivateKey(alias);
        }

        @Override
        public String[] getServerAliases(String keyType, Principal[] issuers) {
            return defaultSource.delegate.getServerAliases(keyType, issuers);
        }

        @Override
        public String[] getClientAliases(String keyType, Principal[] issuers) {
            return new String[0];
        }

        @Override
        public String chooseClientAlias(String[] keyType, Principal[] issuers, Socket socket) {
            return null;
        }
    }

    // =========================================================================
    // Token-Bucket Rate Limiter (Per Client IP)
    // =========================================================================

    private static final class RateBucket {
        double tokens;
        long lastRefillNs;

        RateBucket(double burst, long nowNs) {
            this.tokens = burst;
            this.lastRefillNs = nowNs;
        }

        synchronized int tryConsume(double rps, int burst, long nowNs) {
            double elapsedSec = Math.max(0.0, (nowNs - lastRefillNs) / 1_000_000_000.0);
            tokens = Math.min(burst, tokens + elapsedSec * rps);
            lastRefillNs = nowNs;
            if (tokens >= 1.0) {
                tokens -= 1.0;
                return (int) Math.floor(tokens);
            }
            return -1;
        }
    }

    // =========================================================================
    // IP / CIDR Matcher (IPv4 & IPv6)
    // =========================================================================

    private static final class CidrMatcher {
        private final byte[] networkBytes;
        private final int prefixBits;

        CidrMatcher(String spec) throws IOException {
            String trimmed = spec.trim();
            int slash = trimmed.indexOf('/');
            String ipPart = slash >= 0 ? trimmed.substring(0, slash).trim() : trimmed;
            byte[] addr = InetAddress.getByName(ipPart).getAddress();
            this.networkBytes = addr;
            this.prefixBits = slash >= 0 ? Integer.parseInt(trimmed.substring(slash + 1).trim()) : (addr.length * 8);
        }

        boolean matches(byte[] candidate) {
            if (candidate == null || candidate.length != networkBytes.length) return false;
            int fullBytes = prefixBits / 8;
            int remBits = prefixBits % 8;
            for (int i = 0; i < fullBytes; i++) {
                if (candidate[i] != networkBytes[i]) return false;
            }
            if (remBits > 0) {
                int mask = (0xFF << (8 - remBits)) & 0xFF;
                if ((candidate[fullBytes] & mask) != (networkBytes[fullBytes] & mask)) return false;
            }
            return true;
        }
    }

    private static final class CompiledIpRule {
        final String prefix;
        final List<CidrMatcher> allow;
        final List<CidrMatcher> deny;

        CompiledIpRule(String prefix, List<String> allowSpecs, List<String> denySpecs) throws IOException {
            this.prefix = prefix;
            this.allow = new ArrayList<>();
            this.deny = new ArrayList<>();
            for (String s : allowSpecs) if (s != null && !s.isBlank()) allow.add(new CidrMatcher(s));
            for (String s : denySpecs) if (s != null && !s.isBlank()) deny.add(new CidrMatcher(s));
        }

        boolean isAllowed(byte[] clientBytes) {
            for (CidrMatcher m : deny) {
                if (m.matches(clientBytes)) return false;
            }
            if (!allow.isEmpty()) {
                for (CidrMatcher m : allow) {
                    if (m.matches(clientBytes)) return true;
                }
                return false;
            }
            return true;
        }
    }

    // =========================================================================
    // Rotating Access Log Writer
    // =========================================================================

    private static final class RotatingLogWriter {
        private final Path logPath;
        private final long maxBytes;
        private final int maxBackups;
        private BufferedWriter writer;
        private long currentSize;

        RotatingLogWriter(Path logPath, long maxBytes, int maxBackups) throws IOException {
            this.logPath = logPath.toAbsolutePath().normalize();
            this.maxBytes = Math.max(1024L, maxBytes);
            this.maxBackups = Math.max(1, maxBackups);
            if (this.logPath.getParent() != null) {
                Files.createDirectories(this.logPath.getParent());
            }
            open();
        }

        private void open() throws IOException {
            this.currentSize = Files.exists(logPath) ? Files.size(logPath) : 0L;
            this.writer = Files.newBufferedWriter(logPath, StandardCharsets.UTF_8,
                    StandardOpenOption.CREATE, StandardOpenOption.APPEND);
        }

        synchronized void writeLine(String line) {
            try {
                byte[] bytes = (line + "\n").getBytes(StandardCharsets.UTF_8);
                if (currentSize + bytes.length > maxBytes) {
                    rotate();
                }
                writer.write(line);
                writer.newLine();
                writer.flush();
                currentSize += bytes.length;
            } catch (IOException ignored) {}
        }

        private void rotate() throws IOException {
            if (writer != null) {
                writer.close();
                writer = null;
            }
            for (int i = maxBackups; i >= 1; i--) {
                Path src = (i == 1) ? logPath : Path.of(logPath.toString() + "." + (i - 1));
                Path dst = Path.of(logPath.toString() + "." + i);
                if (Files.exists(src)) {
                    Files.move(src, dst, StandardCopyOption.REPLACE_EXISTING);
                }
            }
            open();
        }

        synchronized void close() {
            if (writer != null) {
                try { writer.close(); } catch (IOException ignored) {}
                writer = null;
            }
        }
    }

    // =========================================================================
    // In-Process Pooled ESP VM Bridge
    // =========================================================================

    private static final String ESP_BRIDGE_SOURCE = """
            include std/esp.e as esp

            public function render_esp_request(sequence filepath, sequence ctx, sequence cache_dir, sequence euphorix_bin, integer dev_errors, integer init_status)
                esp:reset_response()
                esp:set_status(init_status)
                esp:set_cache_dir(cache_dir)
                if length(euphorix_bin) > 0 then
                    esp:set_euphorix_bin(euphorix_bin)
                end if
                esp:set_dev_errors(dev_errors)
                sequence html = esp:render_file(filepath, ctx)
                sequence err  = esp:get_last_error()
                return {html, err, esp:get_response_meta()}
            end function

            public function transpile_esp_inproc(sequence filepath)
                return esp:transpile_inproc(filepath)
            end function
            """;

    private static final class EspWorker {
        final VM vm;
        final int renderRid;
        final int transpileRid;

        EspWorker(VM vm, int renderRid, int transpileRid) {
            this.vm = vm;
            this.renderRid = renderRid;
            this.transpileRid = transpileRid;
        }
    }

    private static final class CompiledEspPage {
        final boolean isJsp;
        final List<Path> watchedFiles;
        final String mtimeSig;
        final Program program;
        final int renderRid;
        final String layoutFile;
        final String cachedSource;
        final ConcurrentLinkedQueue<VM> vmPool = new ConcurrentLinkedQueue<>();

        CompiledEspPage(boolean isJsp, List<Path> watchedFiles, String mtimeSig,
                        Program program, int renderRid, String layoutFile, String cachedSource) {
            this.isJsp = isJsp;
            this.watchedFiles = watchedFiles;
            this.mtimeSig = mtimeSig;
            this.program = program;
            this.renderRid = renderRid;
            this.layoutFile = layoutFile;
            this.cachedSource = cachedSource;
        }

        boolean matchesDisk() {
            return mtimeSig.equals(computeFilesSig(watchedFiles));
        }
    }

    private static String computeFilesSig(List<Path> files) {
        StringBuilder sb = new StringBuilder(64);
        for (Path p : files) {
            try {
                sb.append(Files.getLastModifiedTime(p).toMillis())
                  .append(':')
                  .append(Files.size(p))
                  .append(';');
            } catch (IOException e) {
                sb.append("missing;");
            }
        }
        return sb.toString();
    }

    private static final class ResolvedVHost {
        final String domain;
        final Path webroot;
        final List<String> indexFiles;
        final List<ProxyRule> proxies;
        final List<AuthRule> authRules;

        ResolvedVHost(String domain, Path webroot, List<String> indexFiles,
                      List<ProxyRule> proxies, List<AuthRule> authRules) {
            this.domain = domain;
            this.webroot = webroot;
            this.indexFiles = indexFiles;
            this.proxies = proxies;
            this.authRules = authRules;
        }
    }

    private final Config cfg;
    private final Path defaultWebroot;
    private final Path espCacheDir;
    private final String resolvedEuphorixBin;
    private final Program espBridgeProgram;
    private final int espRenderRid;
    private final int espTranspileRid;
    private final ConcurrentLinkedQueue<EspWorker> espPool = new ConcurrentLinkedQueue<>();
    private final ConcurrentHashMap<Path, CompiledEspPage> compiledJspCache = new ConcurrentHashMap<>();

    private final Map<String, ResolvedVHost> resolvedVHosts = new LinkedHashMap<>();
    private final CompiledIpRule globalIpRule;
    private final List<CompiledIpRule> pathIpRules = new ArrayList<>();
    private final ConcurrentHashMap<String, RateBucket> rateBuckets = new ConcurrentHashMap<>();
    private final HttpClient proxyClientStrict;
    private final HttpClient proxyClientInsecure;
    private final RotatingLogWriter logWriter;
    private final Path acmeChallengePath;
    private final long maxRequestBodyBytes;
    private final long serverStartMs = System.currentTimeMillis();

    // Atomic Observability Metrics
    private final AtomicLong metricTotalRequests = new AtomicLong();
    private final AtomicInteger metricActiveRequests = new AtomicInteger();
    private final AtomicLong metricStatus2xx = new AtomicLong();
    private final AtomicLong metricStatus3xx = new AtomicLong();
    private final AtomicLong metricStatus4xx = new AtomicLong();
    private final AtomicLong metricStatus5xx = new AtomicLong();
    private final AtomicLong metricBytesSent = new AtomicLong();
    private final AtomicLong metricRateLimited = new AtomicLong();
    private final AtomicLong metricEspExecutions = new AtomicLong();

    private HttpServer httpServer;
    private HttpsServer httpsServer;
    private ExecutorService executor;

    public HttpdServer(Config cfg) throws Exception {
        this.cfg = cfg;
        this.defaultWebroot = resolveConfigPath(cfg.root).toAbsolutePath().normalize();
        if (!Files.exists(defaultWebroot) || !Files.isDirectory(defaultWebroot)) {
            throw new IOException("Webroot-Verzeichnis existiert nicht: " + defaultWebroot);
        }
        this.espCacheDir = resolveConfigPath(cfg.espCacheDir).toAbsolutePath().normalize();
        String baseBin = resolveEuphorixBin(cfg.espEuphorixBin);
        StringBuilder binWithInc = new StringBuilder(baseBin);
        for (String inc : cfg.includeDirs) {
            if (inc != null && !inc.isBlank()) {
                binWithInc.append(" -i \"").append(resolveConfigPath(inc).toAbsolutePath().normalize()).append("\"");
            }
        }
        this.resolvedEuphorixBin = binWithInc.toString();

        // Compile IP ACL rules
        this.globalIpRule = new CompiledIpRule("/", cfg.access.allow, cfg.access.deny);
        for (IpAccessRule r : cfg.access.paths) {
            this.pathIpRules.add(new CompiledIpRule(r.prefix, r.allow, r.deny));
        }

        // Resolve Virtual Hosts
        for (Map.Entry<String, VHostConfig> e : cfg.vhosts.entrySet()) {
            String dom = e.getKey().toLowerCase(Locale.ROOT).trim();
            VHostConfig vh = e.getValue();
            Path vhRoot = (vh.root != null && !vh.root.isBlank())
                    ? resolveConfigPath(vh.root).toAbsolutePath().normalize()
                    : defaultWebroot;
            if (!Files.exists(vhRoot) || !Files.isDirectory(vhRoot)) {
                throw new IOException("VHost-Webroot existiert nicht für '" + dom + "': " + vhRoot);
            }
            List<String> idx = !vh.indexFiles.isEmpty() ? vh.indexFiles : cfg.indexFiles;
            List<ProxyRule> pr = new ArrayList<>(vh.proxies);
            pr.addAll(cfg.proxies);
            List<AuthRule> ar = new ArrayList<>(vh.auth);
            ar.addAll(cfg.auth);
            resolvedVHosts.put(dom, new ResolvedVHost(dom, vhRoot, idx, pr, ar));
        }

        // Shared Reverse-Proxy HttpClients
        this.proxyClientStrict = HttpClient.newBuilder()
                .version(HttpClient.Version.HTTP_1_1)
                .followRedirects(HttpClient.Redirect.NEVER)
                .connectTimeout(Duration.ofSeconds(10))
                .build();
        this.proxyClientInsecure = HttpClient.newBuilder()
                .version(HttpClient.Version.HTTP_1_1)
                .followRedirects(HttpClient.Redirect.NEVER)
                .connectTimeout(Duration.ofSeconds(10))
                .sslContext(createTrustAllClientSslContext())
                .build();

        // Optional rotating log file
        if (cfg.accessLogFile != null && !cfg.accessLogFile.isBlank()) {
            Path lp = resolveConfigPath(cfg.accessLogFile);
            long maxBytes = Math.max(1L, cfg.accessLogMaxMb) * 1024L * 1024L;
            this.logWriter = new RotatingLogWriter(lp, maxBytes, cfg.accessLogBackups);
        } else {
            this.logWriter = null;
        }
        this.maxRequestBodyBytes = Math.max(1L, cfg.maxRequestBodyMb) * 1024L * 1024L;
        this.acmeChallengePath = (cfg.acmeChallengeDir != null && !cfg.acmeChallengeDir.isBlank())
                ? resolveConfigPath(cfg.acmeChallengeDir).toAbsolutePath().normalize()
                : null;

        // Compile in-process ESP bridge once
        if (cfg.espEnabled) {
            Compiler compiler = new Compiler(ESP_BRIDGE_SOURCE, "<httpd-esp-bridge>");
            for (String inc : cfg.includeDirs) {
                if (inc != null && !inc.isBlank()) {
                    compiler.addIncludeDir(resolveConfigPath(inc).toString());
                }
            }
            Program prog = new Program();
            if (!compiler.compile(prog)) {
                throw new IOException("Fehler beim Kompilieren der ESP-Bridge: " + compiler.errorMessage());
            }
            int rid = -1;
            int trid = -1;
            for (int i = 1; i < prog.routines.size(); i++) {
                RoutineProto rp = prog.routines.get(i);
                if ("render_esp_request".equals(rp.name)) {
                    rid = i;
                } else if ("transpile_esp_inproc".equals(rp.name)) {
                    trid = i;
                }
            }
            if (rid < 1 || trid < 1) {
                throw new IOException("Interne ESP-Bridge-Routinen nicht gefunden");
            }
            this.espBridgeProgram = prog;
            this.espRenderRid = rid;
            this.espTranspileRid = trid;
            espPool.offer(createEspWorker());
        } else {
            this.espBridgeProgram = null;
            this.espRenderRid = -1;
            this.espTranspileRid = -1;
        }
    }

    private Path resolveConfigPath(String p) {
        Path path = Path.of(p);
        if (path.isAbsolute()) return path;
        return cfg.configBaseDir.resolve(path).normalize();
    }

    private static String resolveEuphorixBin(String configured) {
        if (configured != null && !configured.isBlank()) {
            return configured;
        }
        try {
            var cs = HttpdServer.class.getProtectionDomain().getCodeSource();
            if (cs != null && cs.getLocation() != null) {
                Path loc = Path.of(cs.getLocation().toURI()).toAbsolutePath().normalize();
                if (Files.isRegularFile(loc) && loc.toString().endsWith(".jar")) {
                    String javaExe = ProcessHandle.current().info().command()
                            .orElse(Path.of(System.getProperty("java.home"), "bin", "java").toString());
                    StringBuilder cmd = new StringBuilder();
                    cmd.append("\"").append(javaExe).append("\"");
                    cmd.append(" --enable-native-access=ALL-UNNAMED -Dfile.encoding=UTF-8");
                    Path aot = loc.getParent().resolve("euphorix.aot");
                    if (System.getenv("EUPHORIX_NO_AOT") == null
                            && Files.isRegularFile(aot)
                            && Files.getLastModifiedTime(aot).compareTo(Files.getLastModifiedTime(loc)) >= 0) {
                        cmd.append(" -XX:AOTCache=\"").append(aot).append("\"");
                    }
                    cmd.append(" -jar \"").append(loc).append("\"");
                    return cmd.toString();
                }
            }
        } catch (Exception ignored) {}
        return "./euphorix";
    }

    private EspWorker createEspWorker() throws IOException {
        VM vm = new VM();
        if (!vm.execute(espBridgeProgram)) {
            throw new IOException("ESP-Worker Initialisierung fehlgeschlagen: " + vm.error());
        }
        return new EspWorker(vm, espRenderRid, espTranspileRid);
    }

    private CompiledEspPage getOrCompileEspPage(Path espFile) throws IOException {
        CompiledEspPage existing = compiledJspCache.get(espFile);
        if (existing != null && existing.matchesDisk()) {
            return existing;
        }
        EspWorker worker = espPool.poll();
        boolean healthy = false;
        try {
            if (worker == null) worker = createEspWorker();
            Value res = worker.vm.invokeRoutine(worker.transpileRid, List.of(Value.fromString(espFile.toString())));
            healthy = true;
            if (!res.isSeq() || res.asSeq().size() < 5) {
                return null;
            }
            Sequence rs = res.asSeq();
            boolean isJsp = rs.get(0).toIntCoerce() != 0;
            String euCode = rs.get(1).toUtf8String();
            List<Path> deps = new ArrayList<>();
            if (rs.get(2).isSeq()) {
                Sequence ds = rs.get(2).asSeq();
                for (int i = 0; i < ds.size(); i++) {
                    String dp = ds.get(i).toUtf8String();
                    if (!dp.isBlank()) deps.add(Path.of(dp).toAbsolutePath().normalize());
                }
            }
            if (deps.isEmpty()) deps.add(espFile);
            String layoutFile = rs.get(3).toUtf8String();
            String err = rs.get(4).toUtf8String();
            if (!err.isEmpty()) {
                throw new IOException(err);
            }
            String sig = computeFilesSig(deps);

            if (!isJsp) {
                String srcContent = null;
                if (deps.size() == 1 && (layoutFile == null || layoutFile.isBlank())) {
                    try { srcContent = Files.readString(espFile, StandardCharsets.UTF_8); } catch (IOException ignored) {}
                }
                CompiledEspPage nonJsp = new CompiledEspPage(false, deps, sig, null, -1, layoutFile, srcContent);
                compiledJspCache.put(espFile, nonJsp);
                return nonJsp;
            }

            // Compile full-Euphorix JSP page ONCE in-process into Bytecode.Program!
            Compiler compiler = new Compiler(euCode, espFile.toString());
            for (String inc : cfg.includeDirs) {
                if (inc != null && !inc.isBlank()) {
                    compiler.addIncludeDir(resolveConfigPath(inc).toString());
                }
            }
            Program pageProg = new Program();
            if (!compiler.compile(pageProg)) {
                throw new IOException(compiler.errorMessage());
            }
            int renderRid = -1;
            for (int i = 1; i < pageProg.routines.size(); i++) {
                if ("__esp_render_inproc".equals(pageProg.routines.get(i).name)) {
                    renderRid = i;
                    break;
                }
            }
            if (renderRid < 1) {
                throw new IOException("Interne ESP-Render-Routine nicht gefunden in " + espFile.getFileName());
            }

            CompiledEspPage compiled = new CompiledEspPage(true, deps, sig, pageProg, renderRid, layoutFile, null);
            compiledJspCache.put(espFile, compiled);
            return compiled;
        } finally {
            if (healthy && worker != null && espPool.size() < MAX_ESP_WORKERS) {
                espPool.offer(worker);
            }
        }
    }

    // =========================================================================
    // Lifecycle: start / stop
    // =========================================================================

    public void start() throws Exception {
        if (cfg.httpPort <= 0 && cfg.httpsPort <= 0) {
            throw new IllegalArgumentException("Mindestens http_port oder https_port muss > 0 sein.");
        }
        if (cfg.httpsPort > 0 && !cfg.hasAnyTlsConfigured()) {
            throw new IllegalArgumentException(
                    "HTTPS auf Port " + cfg.httpsPort + " aktiviert, aber kein Zertifikat konfiguriert " +
                    "(--cert/--key, --keystore oder --self-signed).");
        }

        executor = Executors.newVirtualThreadPerTaskExecutor();

        if (cfg.httpPort > 0) {
            httpServer = HttpServer.create(new InetSocketAddress(cfg.host, cfg.httpPort), 256);
            httpServer.setExecutor(executor);
            httpServer.createContext("/", ex -> handleExchange(ex, false));
            httpServer.start();
        }

        if (cfg.httpsPort > 0) {
            SSLContext sslCtx = buildReloadableSslContext();
            httpsServer = HttpsServer.create(new InetSocketAddress(cfg.host, cfg.httpsPort), 256);
            httpsServer.setHttpsConfigurator(new HttpsConfigurator(sslCtx) {
                @Override
                public void configure(HttpsParameters params) {
                    SSLParameters sslParams = sslCtx.getDefaultSSLParameters();
                    params.setSSLParameters(sslParams);
                }
            });
            httpsServer.setExecutor(executor);
            httpsServer.createContext("/", ex -> handleExchange(ex, true));
            httpsServer.start();
        }
    }

    public void stop() {
        int delay = Math.max(0, cfg.gracefulShutdownSec);
        if (httpServer != null) {
            httpServer.stop(delay);
            httpServer = null;
        }
        if (httpsServer != null) {
            httpsServer.stop(delay);
            httpsServer = null;
        }
        if (executor != null) {
            executor.shutdown();
            try {
                if (!executor.awaitTermination(Math.max(1, delay), TimeUnit.SECONDS)) {
                    executor.shutdownNow();
                }
            } catch (InterruptedException e) {
                executor.shutdownNow();
                Thread.currentThread().interrupt();
            }
            executor = null;
        }
        if (logWriter != null) {
            logWriter.close();
        }
    }

    public int getBoundHttpPort() {
        return httpServer != null ? httpServer.getAddress().getPort() : 0;
    }

    public int getBoundHttpsPort() {
        return httpsServer != null ? httpsServer.getAddress().getPort() : 0;
    }

    // =========================================================================
    // TLS Context Creation (Reloadable KeyManager + SNI + PEM/Keystore/SelfSigned)
    // =========================================================================

    private CertSource buildCertSource(String label, TlsConfig tls) throws Exception {
        if (!tls.keystore.isBlank()) {
            Path ksPath = resolveConfigPath(tls.keystore);
            CertSource src = new CertSource(label + " (" + ksPath.getFileName() + ")", null, null, ksPath, tls.keystorePassword);
            src.loadInitial();
            return src;
        }
        if (!tls.cert.isBlank() && !tls.key.isBlank()) {
            Path certPath = resolveConfigPath(tls.cert);
            Path keyPath = resolveConfigPath(tls.key);
            CertSource src = new CertSource(label + " (" + certPath.getFileName() + ")", certPath, keyPath, null, "");
            src.loadInitial();
            return src;
        }
        if (tls.selfSigned) {
            Path tlsDir = resolveConfigPath(tls.selfSignedDir);
            Path p12Path = ensureSelfSignedKeystore(tlsDir, tls.selfSignedHosts);
            CertSource src = new CertSource(label + " (self-signed)", null, null, p12Path, "euphorix-dev");
            src.loadInitial();
            return src;
        }
        return null;
    }

    private SSLContext buildReloadableSslContext() throws Exception {
        Map<String, CertSource> sniMap = new LinkedHashMap<>();
        for (Map.Entry<String, VHostConfig> e : cfg.vhosts.entrySet()) {
            String dom = e.getKey().toLowerCase(Locale.ROOT).trim();
            TlsConfig vhTls = e.getValue().tls;
            if (vhTls != null && vhTls.isConfigured()) {
                sniMap.put(dom, buildCertSource("vhost:" + dom, vhTls));
            }
        }

        CertSource defaultSrc = cfg.tls.isConfigured() ? buildCertSource("default", cfg.tls) : null;
        if (defaultSrc == null && !sniMap.isEmpty()) {
            defaultSrc = sniMap.values().iterator().next();
        }
        if (defaultSrc == null) {
            throw new IllegalStateException("Keine gültige TLS-Konfiguration gefunden.");
        }

        long reloadMs = Math.max(1, cfg.tls.reloadIntervalSeconds) * 1000L;
        ReloadableSniKeyManager km = new ReloadableSniKeyManager(defaultSrc, sniMap, reloadMs);
        SSLContext ctx = SSLContext.getInstance("TLS");
        ctx.init(new KeyManager[]{km}, null, new SecureRandom());
        return ctx;
    }

    private static SSLContext createTrustAllClientSslContext() throws Exception {
        TrustManager[] tm = new TrustManager[]{
                new X509ExtendedTrustManager() {
                    @Override public void checkClientTrusted(X509Certificate[] c, String a, Socket s) {}
                    @Override public void checkServerTrusted(X509Certificate[] c, String a, Socket s) {}
                    @Override public void checkClientTrusted(X509Certificate[] c, String a, SSLEngine e) {}
                    @Override public void checkServerTrusted(X509Certificate[] c, String a, SSLEngine e) {}
                    @Override public void checkClientTrusted(X509Certificate[] c, String a) {}
                    @Override public void checkServerTrusted(X509Certificate[] c, String a) {}
                    @Override public X509Certificate[] getAcceptedIssuers() { return new X509Certificate[0]; }
                }
        };
        SSLContext ctx = SSLContext.getInstance("TLS");
        ctx.init(null, tm, new SecureRandom());
        return ctx;
    }

    private static KeyStore loadKeyStoreFromPem(Path certPemPath, Path keyPemPath) throws Exception {
        Certificate[] chain;
        try (InputStream cis = Files.newInputStream(certPemPath)) {
            Collection<? extends Certificate> certs =
                    CertificateFactory.getInstance("X.509").generateCertificates(cis);
            if (certs.isEmpty()) {
                throw new IOException("Keine X.509-Zertifikate in " + certPemPath);
            }
            chain = certs.toArray(new Certificate[0]);
        }

        String keyPem = Files.readString(keyPemPath, StandardCharsets.US_ASCII);
        String b64 = keyPem
                .replaceAll("-----BEGIN [A-Z0-9 ]+-----", "")
                .replaceAll("-----END [A-Z0-9 ]+-----", "")
                .replaceAll("\\s+", "");
        byte[] der = Base64.getDecoder().decode(b64);
        if (keyPem.contains("BEGIN RSA PRIVATE KEY")) {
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
            throw new IOException("Nicht unterstütztes Private-Key-Format in " + keyPemPath);
        }

        KeyStore ks = KeyStore.getInstance("PKCS12");
        ks.load(null, null);
        ks.setKeyEntry("server", privKey, new char[0], chain);
        return ks;
    }

    private static Path ensureSelfSignedKeystore(Path tlsDir, String hostsCsv) throws Exception {
        Files.createDirectories(tlsDir);
        Path p12 = tlsDir.resolve("dev-selfsigned.p12");
        if (Files.isRegularFile(p12) && Files.size(p12) > 0) {
            return p12;
        }

        StringBuilder san = new StringBuilder();
        String cn = "localhost";
        if (hostsCsv != null && !hostsCsv.isBlank()) {
            for (String raw : hostsCsv.split(",")) {
                String h = raw.trim();
                if (h.isEmpty()) continue;
                if (san.length() == 0) cn = h;
                else san.append(',');
                if (h.matches("^[0-9.]+$") || h.contains(":")) {
                    san.append("IP:").append(h);
                } else {
                    san.append("DNS:").append(h);
                }
            }
        }
        if (san.length() == 0) {
            san.append("DNS:localhost,IP:127.0.0.1");
        }

        Path jdkKeytool = Path.of(System.getProperty("java.home"), "bin", "keytool");
        String keytoolCmd = Files.isExecutable(jdkKeytool) ? jdkKeytool.toString() : "keytool";

        if (runExternal(List.of(
                keytoolCmd, "-genkeypair", "-noprompt",
                "-alias", "euphorix-dev",
                "-keyalg", "RSA", "-keysize", "2048",
                "-sigalg", "SHA256withRSA",
                "-validity", "365",
                "-dname", "CN=" + cn + ", O=Euphorix Dev",
                "-ext", "SAN=" + san,
                "-storetype", "PKCS12",
                "-keystore", p12.toString(),
                "-storepass", "euphorix-dev",
                "-keypass", "euphorix-dev"
        ))) {
            return p12;
        }

        Path crt = tlsDir.resolve("dev-selfsigned.crt");
        Path key = tlsDir.resolve("dev-selfsigned.key");
        boolean ok1 = runExternal(List.of(
                "openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes",
                "-keyout", key.toString(),
                "-out", crt.toString(),
                "-days", "365",
                "-subj", "/CN=" + cn + "/O=Euphorix Dev",
                "-addext", "subjectAltName=" + san
        ));
        boolean ok2 = ok1 && runExternal(List.of(
                "openssl", "pkcs12", "-export",
                "-in", crt.toString(),
                "-inkey", key.toString(),
                "-out", p12.toString(),
                "-name", "euphorix-dev",
                "-passout", "pass:euphorix-dev"
        ));
        Files.deleteIfExists(crt);
        Files.deleteIfExists(key);
        if (ok2 && Files.isRegularFile(p12)) {
            return p12;
        }

        throw new IOException("Konnte kein Self-Signed-Zertifikat erzeugen (weder 'keytool' noch 'openssl' verfügbar).");
    }

    private static boolean runExternal(List<String> cmd) {
        try {
            Process p = new ProcessBuilder(cmd).redirectErrorStream(true).start();
            try (InputStream is = p.getInputStream()) {
                is.readAllBytes();
            }
            return p.waitFor() == 0;
        } catch (Exception e) {
            return false;
        }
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
            bos.write((len >> 8) & 0xff);
            bos.write(len & 0xff);
        }
        bos.write(content, 0, len);
        return bos.toByteArray();
    }

    // =========================================================================
    // Password Hashing & Basic Auth (Compatible with std/auth.e PBKDF2)
    // =========================================================================

    public static String hashPasswordPbkdf2(String password) throws Exception {
        String salt = HexFormat.of().formatHex(SecureRandom.getSeed(16));
        int iterations = 65536;
        KeySpec spec = new PBEKeySpec(password.toCharArray(), salt.getBytes(StandardCharsets.UTF_8), iterations, 256);
        SecretKeyFactory skf = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256");
        byte[] hash = skf.generateSecret(spec).getEncoded();
        return "pbkdf2$" + iterations + "$" + salt + "$" + HexFormat.of().formatHex(hash);
    }

    public static boolean verifyPassword(String password, String stored) {
        if (password == null || stored == null) return false;
        try {
            if (stored.startsWith("pbkdf2$")) {
                String[] parts = stored.split("\\$");
                if (parts.length != 4) return false;
                int iterations = Integer.parseInt(parts[1]);
                String salt = parts[2];
                byte[] expected = HexFormat.of().parseHex(parts[3]);
                KeySpec spec = new PBEKeySpec(password.toCharArray(), salt.getBytes(StandardCharsets.UTF_8), iterations, expected.length * 8);
                SecretKeyFactory skf = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256");
                byte[] actual = skf.generateSecret(spec).getEncoded();
                return MessageDigest.isEqual(expected, actual);
            }
            if (stored.startsWith("sha256:")) {
                byte[] expected = HexFormat.of().parseHex(stored.substring(7).trim());
                byte[] actual = MessageDigest.getInstance("SHA-256").digest(password.getBytes(StandardCharsets.UTF_8));
                return MessageDigest.isEqual(expected, actual);
            }
            return MessageDigest.isEqual(
                    password.getBytes(StandardCharsets.UTF_8),
                    stored.getBytes(StandardCharsets.UTF_8)
            );
        } catch (Exception e) {
            return false;
        }
    }

    // =========================================================================
    // Request Handling Pipeline
    // =========================================================================

    private void handleExchange(HttpExchange ex, boolean isHttps) {
        long startNs = System.nanoTime();
        int status = 500;
        long bytesSent = 0;
        String method = ex.getRequestMethod();
        String rawPath = ex.getRequestURI().getRawPath();
        String rawQuery = ex.getRequestURI().getRawQuery();
        String remoteIp = ex.getRemoteAddress() != null && ex.getRemoteAddress().getAddress() != null
                ? ex.getRemoteAddress().getAddress().getHostAddress()
                : "127.0.0.1";
        String clientIp = resolveClientIp(ex, remoteIp, cfg.rateLimit.trustProxyHeaders || cfg.access.trustProxyHeaders);
        String hostHeader = ex.getRequestHeaders().getFirst("Host");
        String requestHost = stripPort(hostHeader != null ? hostHeader : cfg.host).toLowerCase(Locale.ROOT);

        metricTotalRequests.incrementAndGet();
        metricActiveRequests.incrementAndGet();
        try {
            applyDefaultHeaders(ex.getResponseHeaders(), isHttps);

            // 0. ACME HTTP-01 Challenge Endpoint (/.well-known/acme-challenge/<token>)
            if (acmeChallengePath != null && rawPath != null
                    && rawPath.startsWith("/.well-known/acme-challenge/")) {
                ResultMeta meta = serveAcmeChallenge(ex, rawPath.substring("/.well-known/acme-challenge/".length()), method);
                status = meta.status;
                bytesSent = meta.bytes;
                return;
            }

            // 0b. Built-in Health & Prometheus Metrics Endpoints
            if (cfg.metricsEnabled && rawPath != null) {
                if (!cfg.healthEndpoint.isBlank() && rawPath.equals(cfg.healthEndpoint)) {
                    ResultMeta meta = serveHealthz(ex, method);
                    status = meta.status;
                    bytesSent = meta.bytes;
                    return;
                }
                if (!cfg.metricsEndpoint.isBlank() && rawPath.equals(cfg.metricsEndpoint)) {
                    ResultMeta meta = servePrometheusMetrics(ex, method);
                    status = meta.status;
                    bytesSent = meta.bytes;
                    return;
                }
            }

            // 1. Global IP Access Control (CIDR Allow/Deny)
            byte[] clientIpBytes = parseIpBytes(clientIp);
            if (!globalIpRule.isAllowed(clientIpBytes)) {
                status = 403;
                bytesSent = sendSimpleHtml(ex, 403, "403 Forbidden", "Zugriff für diese IP-Adresse verweigert.", method);
                return;
            }

            // 2. Per-IP Token-Bucket Rate Limiting
            if (cfg.rateLimit.enabled && cfg.rateLimit.requestsPerSecond > 0) {
                int remaining = checkRateLimit(clientIp);
                ex.getResponseHeaders().set("X-RateLimit-Limit", Integer.toString(cfg.rateLimit.burst));
                if (remaining < 0) {
                    metricRateLimited.incrementAndGet();
                    ex.getResponseHeaders().set("X-RateLimit-Remaining", "0");
                    ex.getResponseHeaders().set("Retry-After", "1");
                    status = 429;
                    bytesSent = sendSimpleHtml(ex, 429, "429 Too Many Requests",
                            "Zu viele Anfragen. Bitte kurz warten und erneut versuchen.", method);
                    return;
                }
                ex.getResponseHeaders().set("X-RateLimit-Remaining", Integer.toString(remaining));
            }

            // 3. Optional HTTP -> HTTPS 301 Redirect
            if (!isHttps && cfg.redirectHttps && cfg.httpsPort > 0) {
                String portPart = (cfg.httpsPort == 443) ? "" : (":" + cfg.httpsPort);
                String targetUrl = "https://" + requestHost + portPart + (rawPath != null ? rawPath : "/")
                        + (rawQuery != null && !rawQuery.isEmpty() ? "?" + rawQuery : "");
                ex.getResponseHeaders().set("Location", targetUrl);
                status = 301;
                ex.sendResponseHeaders(301, -1);
                return;
            }

            // 4. Decode URL path
            String decodedPath;
            try {
                decodedPath = decodePath(rawPath != null ? rawPath : "/");
            } catch (IllegalArgumentException bad) {
                status = 400;
                bytesSent = sendSimpleHtml(ex, 400, "400 Bad Request", "Ungültiger URL-Pfad.", method);
                return;
            }

            // 5. Path-specific IP ACL rules
            for (CompiledIpRule pr : pathIpRules) {
                if (matchesPrefix(decodedPath, pr.prefix) && !pr.isAllowed(clientIpBytes)) {
                    status = 403;
                    bytesSent = sendSimpleHtml(ex, 403, "403 Forbidden", "Zugriff auf diesen Bereich für diese IP verweigert.", method);
                    return;
                }
            }

            // 6. Resolve Virtual Host (default or domain-matched)
            ResolvedVHost vhost = resolveVHost(requestHost);
            Path webroot = vhost.webroot;

            // 7. Basic Auth check (longest matching prefix)
            String authUser = "";
            AuthRule matchedAuth = findBestAuthRule(decodedPath, vhost.authRules);
            if (matchedAuth != null) {
                String verified = authenticateBasic(ex, matchedAuth);
                if (verified == null) {
                    ex.getResponseHeaders().set("WWW-Authenticate",
                            "Basic realm=\"" + matchedAuth.realm.replace("\"", "") + "\", charset=\"UTF-8\"");
                    status = 401;
                    bytesSent = sendSimpleHtml(ex, 401, "401 Unauthorized", "Authentifizierung erforderlich.", method);
                    return;
                }
                authUser = verified;
            }

            // 8. Reverse-Proxy dispatch (longest matching prefix)
            ProxyRule matchedProxy = findBestProxyRule(decodedPath, vhost.proxies);
            if (matchedProxy != null) {
                ResultMeta meta = handleReverseProxy(ex, matchedProxy, decodedPath, rawQuery, clientIp, hostHeader, isHttps);
                status = meta.status;
                bytesSent = meta.bytes;
                return;
            }

            // 9. Strict Path-Traversal & dotfile/_partial guard for filesystem serving
            if (isUnsafeRequestPath(decodedPath)) {
                status = 403;
                bytesSent = sendSimpleHtml(ex, 403, "403 Forbidden", "Zugriff verweigert.", method);
                return;
            }

            // 10. Resolve filesystem target inside webroot
            String relPath = decodedPath.startsWith("/") ? decodedPath.substring(1) : decodedPath;
            Path target = webroot.resolve(relPath).normalize();
            if (!target.startsWith(webroot)) {
                status = 403;
                bytesSent = sendSimpleHtml(ex, 403, "403 Forbidden", "Pfadzugriff außerhalb des Webroot verweigert.", method);
                return;
            }

            // 11. Directory resolution -> trailing slash redirect + index_files + optional listing
            if (Files.isDirectory(target)) {
                if (!decodedPath.endsWith("/")) {
                    String redirectTo = decodedPath + "/"
                            + (rawQuery != null && !rawQuery.isEmpty() ? "?" + rawQuery : "");
                    ex.getResponseHeaders().set("Location", redirectTo);
                    status = 301;
                    ex.sendResponseHeaders(301, -1);
                    return;
                }
                Path indexFound = null;
                for (String idx : vhost.indexFiles) {
                    Path candidate = target.resolve(idx).normalize();
                    if (candidate.startsWith(webroot) && Files.isRegularFile(candidate)) {
                        indexFound = candidate;
                        break;
                    }
                }
                if (indexFound != null) {
                    target = indexFound;
                } else if (cfg.directoryListing) {
                    status = 200;
                    bytesSent = sendDirectoryListing(ex, decodedPath, target, method);
                    return;
                } else {
                    status = 404;
                    bytesSent = sendErrorPage(ex, webroot, 404, decodedPath, "Datei oder Indexseite nicht gefunden.", method, isHttps, authUser);
                    return;
                }
            }

            // 12. Clean ESP URLs: /rechner -> /rechner.esp if /rechner doesn't exist
            if (!Files.exists(target) && cfg.espEnabled && cfg.cleanEspUrls
                    && !decodedPath.endsWith("/") && !decodedPath.toLowerCase(Locale.ROOT).endsWith(".esp")) {
                Path espCandidate = Path.of(target.toString() + ".esp").normalize();
                if (espCandidate.startsWith(webroot) && Files.isRegularFile(espCandidate)) {
                    target = espCandidate;
                }
            }

            // Block sensitive filenames/extensions even if nonexistent (avoid existence oracle)
            if (isBlockedFile(target)) {
                status = 403;
                bytesSent = sendSimpleHtml(ex, 403, "403 Forbidden", "Zugriff auf diese Datei ist gesperrt.", method);
                return;
            }

            if (!Files.exists(target) || !Files.isRegularFile(target)) {
                status = 404;
                bytesSent = sendErrorPage(ex, webroot, 404, decodedPath, "Seite nicht gefunden: " + decodedPath, method, isHttps, authUser);
                return;
            }

            // 13. Dispatch: Dynamic ESP vs High-Speed Static File
            String lowerName = target.getFileName().toString().toLowerCase(Locale.ROOT);
            if (lowerName.endsWith(".esp")) {
                if (!cfg.espEnabled) {
                    status = 403;
                    bytesSent = sendSimpleHtml(ex, 403, "403 Forbidden", "ESP-Ausführung ist deaktiviert.", method);
                    return;
                }
                metricEspExecutions.incrementAndGet();
                ResultMeta meta = serveEspPage(ex, target, decodedPath, rawQuery, clientIp, isHttps, authUser, 200);
                status = meta.status;
                bytesSent = meta.bytes;
            } else {
                ResultMeta meta = serveStaticFile(ex, target, method);
                status = meta.status;
                bytesSent = meta.bytes;
            }
        } catch (Throwable t) {
            try {
                status = 500;
                String details = cfg.espDevErrors ? (t.getClass().getSimpleName() + ": " + t.getMessage()) : "Interner Serverfehler.";
                bytesSent = sendErrorPage(ex, defaultWebroot, 500, rawPath != null ? rawPath : "/", details, method, isHttps, "");
            } catch (IOException ignored) {}
        } finally {
            metricActiveRequests.decrementAndGet();
            metricBytesSent.addAndGet(Math.max(0L, bytesSent));
            if (status >= 200 && status < 300) metricStatus2xx.incrementAndGet();
            else if (status >= 300 && status < 400) metricStatus3xx.incrementAndGet();
            else if (status >= 400 && status < 500) metricStatus4xx.incrementAndGet();
            else if (status >= 500) metricStatus5xx.incrementAndGet();
            ex.close();
            if (cfg.accessLog || logWriter != null) {
                double ms = (System.nanoTime() - startNs) / 1_000_000.0;
                String proto = isHttps ? "HTTPS" : "HTTP ";
                String line = String.format(Locale.US, "[%s] %s %s %-4s %s%s -> %d (%d B, %.1f ms)",
                        LOG_DATE.format(Instant.now()), proto, clientIp, method,
                        requestHost.isEmpty() ? "" : ("[" + requestHost + "] "),
                        (rawPath != null ? rawPath : "/") + (rawQuery != null ? "?" + rawQuery : ""),
                        status, bytesSent, ms);
                if (cfg.accessLog) {
                    System.out.println(line);
                }
                if (logWriter != null) {
                    logWriter.writeLine(line);
                }
            }
        }
    }

    private record ResultMeta(int status, long bytes) {}

    private ResolvedVHost resolveVHost(String requestHost) {
        if (!resolvedVHosts.isEmpty() && requestHost != null && !requestHost.isEmpty()) {
            ResolvedVHost exact = resolvedVHosts.get(requestHost);
            if (exact != null) return exact;
            int dot = requestHost.indexOf('.');
            if (dot > 0) {
                ResolvedVHost wild = resolvedVHosts.get("*" + requestHost.substring(dot));
                if (wild != null) return wild;
            }
        }
        return new ResolvedVHost("default", defaultWebroot, cfg.indexFiles, cfg.proxies, cfg.auth);
    }

    private int checkRateLimit(String clientIp) {
        long nowNs = System.nanoTime();
        if (rateBuckets.size() > 4096) {
            long staleCutoff = nowNs - 120_000_000_000L; // 2 min idle
            rateBuckets.entrySet().removeIf(e -> e.getValue().lastRefillNs < staleCutoff);
        }
        RateBucket bucket = rateBuckets.computeIfAbsent(clientIp,
                k -> new RateBucket(cfg.rateLimit.burst, nowNs));
        return bucket.tryConsume(cfg.rateLimit.requestsPerSecond, cfg.rateLimit.burst, nowNs);
    }

    private static AuthRule findBestAuthRule(String path, List<AuthRule> rules) {
        AuthRule best = null;
        for (AuthRule r : rules) {
            if (matchesPrefix(path, r.prefix)) {
                if (best == null || r.prefix.length() > best.prefix.length()) {
                    best = r;
                }
            }
        }
        return best;
    }

    private static String authenticateBasic(HttpExchange ex, AuthRule rule) {
        String hdr = ex.getRequestHeaders().getFirst("Authorization");
        if (hdr == null || !hdr.regionMatches(true, 0, "Basic ", 0, 6)) {
            return null;
        }
        try {
            byte[] decoded = Base64.getDecoder().decode(hdr.substring(6).trim());
            String pair = new String(decoded, StandardCharsets.UTF_8);
            int colon = pair.indexOf(':');
            if (colon < 0) return null;
            String user = pair.substring(0, colon);
            String pass = pair.substring(colon + 1);
            String stored = rule.users.get(user);
            if (stored == null) return null;
            return verifyPassword(pass, stored) ? user : null;
        } catch (IllegalArgumentException e) {
            return null;
        }
    }

    private static ProxyRule findBestProxyRule(String path, List<ProxyRule> rules) {
        ProxyRule best = null;
        for (ProxyRule r : rules) {
            if (r.target != null && !r.target.isBlank() && matchesPrefix(path, r.prefix)) {
                if (best == null || r.prefix.length() > best.prefix.length()) {
                    best = r;
                }
            }
        }
        return best;
    }

    private static boolean matchesPrefix(String path, String prefix) {
        if (prefix == null || prefix.isEmpty() || "/".equals(prefix)) return true;
        String cleanPrefix = prefix.endsWith("/") ? prefix.substring(0, prefix.length() - 1) : prefix;
        if (path.equals(cleanPrefix)) return true;
        return path.startsWith(cleanPrefix + "/");
    }

    // =========================================================================
    // Reverse Proxy Engine (java.net.http.HttpClient)
    // =========================================================================

    private ResultMeta handleReverseProxy(HttpExchange ex, ProxyRule rule, String decodedPath,
                                          String rawQuery, String clientIp, String hostHeader,
                                          boolean isHttps) throws IOException {
        String method = ex.getRequestMethod();
        String forwardPath = decodedPath;
        if (rule.stripPrefix && !"/".equals(rule.prefix)) {
            String cleanPrefix = rule.prefix.endsWith("/") ? rule.prefix.substring(0, rule.prefix.length() - 1) : rule.prefix;
            if (forwardPath.startsWith(cleanPrefix)) {
                forwardPath = forwardPath.substring(cleanPrefix.length());
                if (forwardPath.isEmpty()) forwardPath = "/";
            }
        }
        String baseTarget = rule.target.endsWith("/") ? rule.target.substring(0, rule.target.length() - 1) : rule.target;
        String fullUrl = baseTarget + forwardPath + (rawQuery != null && !rawQuery.isEmpty() ? "?" + rawQuery : "");

        byte[] reqBody = readLimitedBody(ex.getRequestBody());
        HttpRequest.BodyPublisher publisher = (reqBody.length > 0)
                ? HttpRequest.BodyPublishers.ofByteArray(reqBody)
                : HttpRequest.BodyPublishers.noBody();

        HttpRequest.Builder rb = HttpRequest.newBuilder()
                .uri(URI.create(fullUrl))
                .timeout(Duration.ofMillis(Math.max(1000, rule.timeoutMs)))
                .method(method, publisher);

        for (Map.Entry<String, List<String>> e : ex.getRequestHeaders().entrySet()) {
            String k = e.getKey();
            if (k == null || PROXY_SKIP_REQ_HEADERS.contains(k.toLowerCase(Locale.ROOT))) continue;
            for (String v : e.getValue()) {
                try {
                    rb.header(k, v);
                } catch (IllegalArgumentException ignored) {}
            }
        }

        String existingXff = ex.getRequestHeaders().getFirst("X-Forwarded-For");
        rb.setHeader("X-Forwarded-For", existingXff != null && !existingXff.isBlank() ? (existingXff + ", " + clientIp) : clientIp);
        rb.setHeader("X-Real-IP", clientIp);
        rb.setHeader("X-Forwarded-Proto", isHttps ? "https" : "http");
        if (hostHeader != null && !hostHeader.isBlank()) {
            rb.setHeader("X-Forwarded-Host", hostHeader);
        }

        HttpClient client = rule.verifySsl ? proxyClientStrict : proxyClientInsecure;
        try {
            HttpResponse<InputStream> resp = client.send(rb.build(), HttpResponse.BodyHandlers.ofInputStream());
            try (InputStream upstreamIn = resp.body()) {
                Headers outHeaders = ex.getResponseHeaders();
                long upstreamContentLen = -1;
                for (Map.Entry<String, List<String>> e : resp.headers().map().entrySet()) {
                    String k = e.getKey();
                    if (k == null || k.startsWith(":")) continue;
                    String kl = k.toLowerCase(Locale.ROOT);
                    if ("content-length".equals(kl) && !e.getValue().isEmpty()) {
                        try { upstreamContentLen = Long.parseLong(e.getValue().get(0).trim()); } catch (NumberFormatException ignored) {}
                        continue;
                    }
                    if (PROXY_SKIP_RESP_HEADERS.contains(kl)) continue;
                    for (String v : e.getValue()) {
                        outHeaders.add(k, v);
                    }
                }
                int st = resp.statusCode();
                if ("HEAD".equalsIgnoreCase(method) || st == 204 || st == 304) {
                    if (upstreamContentLen >= 0) outHeaders.set("Content-Length", Long.toString(upstreamContentLen));
                    ex.sendResponseHeaders(st, -1);
                    return new ResultMeta(st, 0);
                }
                // Stream directly (chunked when Content-Length unknown -> instant SSE & LLM streaming!)
                long respLen = (upstreamContentLen > 0) ? upstreamContentLen : 0L;
                ex.sendResponseHeaders(st, respLen);
                long totalCopied = 0;
                if (upstreamIn != null) {
                    try (OutputStream os = ex.getResponseBody()) {
                        byte[] buf = new byte[8192];
                        int n;
                        while ((n = upstreamIn.read(buf)) >= 0) {
                            if (n > 0) {
                                os.write(buf, 0, n);
                                os.flush();
                                totalCopied += n;
                            }
                        }
                    }
                }
                return new ResultMeta(st, totalCopied);
            }
        } catch (HttpTimeoutException te) {
            long sent = sendSimpleHtml(ex, 504, "504 Gateway Timeout",
                    "Upstream-Backend antwortet nicht rechtzeitig: " + rule.target, method);
            return new ResultMeta(504, sent);
        } catch (Exception e) {
            String msg = cfg.espDevErrors
                    ? ("Upstream-Backend nicht erreichbar (" + rule.target + "): " + e.getMessage())
                    : "Upstream-Backend nicht erreichbar.";
            long sent = sendSimpleHtml(ex, 502, "502 Bad Gateway", msg, method);
            return new ResultMeta(502, sent);
        }
    }

    private void applyDefaultHeaders(Headers h, boolean isHttps) {
        h.set("Server", "Euphorix-HTTPD/1.2 (Java 25 Loom)");
        for (Map.Entry<String, String> e : cfg.headers.entrySet()) {
            h.set(e.getKey(), e.getValue());
        }
        if (isHttps && cfg.redirectHttps) {
            h.set("Strict-Transport-Security", "max-age=31536000; includeSubDomains");
        }
    }

    // =========================================================================
    // Static File Engine (ETag/304, HEAD, Range/206, Gzip)
    // =========================================================================

    private ResultMeta serveStaticFile(HttpExchange ex, Path file, String method) throws IOException {
        if (!"GET".equalsIgnoreCase(method) && !"HEAD".equalsIgnoreCase(method)) {
            ex.getResponseHeaders().set("Allow", "GET, HEAD");
            long sent = sendSimpleHtml(ex, 405, "405 Method Not Allowed",
                    "Statische Dateien unterstützen nur GET und HEAD.", method);
            return new ResultMeta(405, sent);
        }

        long size = Files.size(file);
        FileTime mtime = Files.getLastModifiedTime(file);
        long mtimeSec = mtime.toInstant().getEpochSecond();
        String etag = "\"" + size + "-" + mtimeSec + "\"";
        String lastModStr = HTTP_DATE.format(ZonedDateTime.ofInstant(Instant.ofEpochSecond(mtimeSec), ZoneOffset.UTC));
        String contentType = detectMimeType(file);

        Headers respHeaders = ex.getResponseHeaders();
        respHeaders.set("Content-Type", contentType);
        respHeaders.set("ETag", etag);
        respHeaders.set("Last-Modified", lastModStr);
        respHeaders.set("Accept-Ranges", "bytes");
        if (cfg.cacheControl != null && !cfg.cacheControl.isBlank()) {
            respHeaders.set("Cache-Control", cfg.cacheControl);
        }

        String inm = ex.getRequestHeaders().getFirst("If-None-Match");
        if (inm != null && (inm.equals(etag) || inm.equals("*"))) {
            ex.sendResponseHeaders(304, -1);
            return new ResultMeta(304, 0);
        }
        String ims = ex.getRequestHeaders().getFirst("If-Modified-Since");
        if (ims != null && inm == null) {
            try {
                Instant imsInstant = ZonedDateTime.parse(ims, HTTP_DATE).toInstant();
                if (mtimeSec <= imsInstant.getEpochSecond()) {
                    ex.sendResponseHeaders(304, -1);
                    return new ResultMeta(304, 0);
                }
            } catch (Exception ignored) {}
        }

        String rangeHeader = ex.getRequestHeaders().getFirst("Range");
        if (rangeHeader != null && rangeHeader.startsWith("bytes=") && size > 0) {
            String spec = rangeHeader.substring(6).trim();
            int comma = spec.indexOf(',');
            if (comma >= 0) spec = spec.substring(0, comma).trim();
            int dash = spec.indexOf('-');
            if (dash >= 0) {
                try {
                    String sStart = spec.substring(0, dash).trim();
                    String sEnd = spec.substring(dash + 1).trim();
                    long start;
                    long end;
                    if (sStart.isEmpty()) {
                        long suffix = Long.parseLong(sEnd);
                        start = Math.max(0, size - suffix);
                        end = size - 1;
                    } else {
                        start = Long.parseLong(sStart);
                        end = sEnd.isEmpty() ? size - 1 : Math.min(Long.parseLong(sEnd), size - 1);
                    }
                    if (start >= 0 && start <= end && end < size) {
                        long rangeLen = end - start + 1;
                        respHeaders.set("Content-Range", "bytes " + start + "-" + end + "/" + size);
                        if ("HEAD".equalsIgnoreCase(method)) {
                            respHeaders.set("Content-Length", Long.toString(rangeLen));
                            ex.sendResponseHeaders(206, -1);
                            return new ResultMeta(206, 0);
                        }
                        ex.sendResponseHeaders(206, rangeLen);
                        try (InputStream is = Files.newInputStream(file);
                             OutputStream os = ex.getResponseBody()) {
                            long skipped = is.skip(start);
                            while (skipped < start) {
                                long more = is.skip(start - skipped);
                                if (more <= 0) break;
                                skipped += more;
                            }
                            byte[] buf = new byte[16384];
                            long rem = rangeLen;
                            while (rem > 0) {
                                int n = is.read(buf, 0, (int) Math.min(buf.length, rem));
                                if (n < 0) break;
                                os.write(buf, 0, n);
                                rem -= n;
                            }
                        }
                        return new ResultMeta(206, rangeLen);
                    }
                } catch (NumberFormatException ignored) {}
            }
        }

        String acceptEnc = ex.getRequestHeaders().getFirst("Accept-Encoding");
        boolean useGzip = cfg.gzip
                && size >= cfg.gzipMinBytes
                && size <= 8 * 1024 * 1024
                && acceptEnc != null && acceptEnc.toLowerCase(Locale.ROOT).contains("gzip")
                && isGzippable(contentType);

        if (useGzip) {
            respHeaders.set("Vary", "Accept-Encoding");
            byte[] raw = Files.readAllBytes(file);
            byte[] compressed = gzipBytes(raw);
            respHeaders.set("Content-Encoding", "gzip");
            if ("HEAD".equalsIgnoreCase(method)) {
                respHeaders.set("Content-Length", Integer.toString(compressed.length));
                ex.sendResponseHeaders(200, -1);
                return new ResultMeta(200, 0);
            }
            ex.sendResponseHeaders(200, compressed.length);
            try (OutputStream os = ex.getResponseBody()) {
                os.write(compressed);
            }
            return new ResultMeta(200, compressed.length);
        }

        if ("HEAD".equalsIgnoreCase(method)) {
            respHeaders.set("Content-Length", Long.toString(size));
            ex.sendResponseHeaders(200, -1);
            return new ResultMeta(200, 0);
        }

        ex.sendResponseHeaders(200, size);
        try (InputStream is = Files.newInputStream(file);
             OutputStream os = ex.getResponseBody()) {
            is.transferTo(os);
        }
        return new ResultMeta(200, size);
    }

    // =========================================================================
    // Dynamic ESP Rendering (Pooled In-Process Euphorix VM -> std/esp.e)
    // =========================================================================

    private record UploadedFile(String fieldName, String filename, String contentType, long size, Path tempPath) {}

    private ResultMeta serveEspPage(HttpExchange ex, Path espFile, String decodedPath,
                                    String rawQuery, String clientIp, boolean isHttps,
                                    String authUser, int defaultStatus) throws IOException {
        String method = ex.getRequestMethod();
        byte[] bodyBytes = readLimitedBody(ex.getRequestBody());
        String reqContentType = ex.getRequestHeaders().getFirst("Content-Type");

        Map<String, String> queryMap = parseUrlEncoded(rawQuery);
        Map<String, String> formMap = new LinkedHashMap<>();
        List<UploadedFile> uploadedFiles = new ArrayList<>();
        String bodyStr = "";

        if (reqContentType != null && reqContentType.toLowerCase(Locale.ROOT).startsWith("multipart/form-data")) {
            String boundary = extractMultipartBoundary(reqContentType);
            if (boundary != null && !boundary.isEmpty()) {
                parseMultipartBody(bodyBytes, boundary, formMap, uploadedFiles);
            }
        } else {
            bodyStr = new String(bodyBytes, StandardCharsets.UTF_8);
            if (reqContentType != null && reqContentType.toLowerCase(Locale.ROOT).contains("application/x-www-form-urlencoded")) {
                formMap.putAll(parseUrlEncoded(bodyStr));
            }
        }

        Map<String, String> headersMap = new LinkedHashMap<>();
        for (Map.Entry<String, List<String>> e : ex.getRequestHeaders().entrySet()) {
            if (!e.getValue().isEmpty()) {
                headersMap.put(e.getKey().toLowerCase(Locale.ROOT), String.join(", ", e.getValue()));
            }
        }
        Map<String, String> cookiesMap = parseCookies(headersMap.get("cookie"));

        Sequence ctxSeq = new Sequence(24);
        Map<String, Boolean> topKeys = new LinkedHashMap<>();
        addCtx(ctxSeq, topKeys, "method", Value.fromString(method));
        addCtx(ctxSeq, topKeys, "path", Value.fromString(decodedPath));
        addCtx(ctxSeq, topKeys, "query_raw", Value.fromString(rawQuery != null ? rawQuery : ""));
        addCtx(ctxSeq, topKeys, "query", mapToEuAssoc(queryMap));
        addCtx(ctxSeq, topKeys, "form", mapToEuAssoc(formMap));
        addCtx(ctxSeq, topKeys, "files", uploadedFilesToEuAssoc(uploadedFiles));
        addCtx(ctxSeq, topKeys, "body", Value.fromString(bodyStr));
        addCtx(ctxSeq, topKeys, "headers", mapToEuAssoc(headersMap));
        addCtx(ctxSeq, topKeys, "cookies", mapToEuAssoc(cookiesMap));
        addCtx(ctxSeq, topKeys, "client_ip", Value.fromString(clientIp));
        addCtx(ctxSeq, topKeys, "is_https", Value.fromInt(isHttps ? 1 : 0));
        addCtx(ctxSeq, topKeys, "scheme", Value.fromString(isHttps ? "https" : "http"));
        addCtx(ctxSeq, topKeys, "host", Value.fromString(headersMap.getOrDefault("host", cfg.host)));
        addCtx(ctxSeq, topKeys, "auth_user", Value.fromString(authUser != null ? authUser : ""));

        for (Map.Entry<String, String> e : queryMap.entrySet()) {
            if (!topKeys.containsKey(e.getKey())) {
                addCtx(ctxSeq, topKeys, e.getKey(), Value.fromString(e.getValue()));
            }
        }
        for (Map.Entry<String, String> e : formMap.entrySet()) {
            if (!topKeys.containsKey(e.getKey())) {
                addCtx(ctxSeq, topKeys, e.getKey(), Value.fromString(e.getValue()));
            }
        }

        Value ctxVal = Value.fromSeq(ctxSeq);
        String renderedHtml = "";
        byte[] renderedRawBytes = null;
        String espErr = "";
        int finalStatus = defaultStatus;
        String finalContentType = "text/html; charset=utf-8";
        List<String[]> espHeaders = new ArrayList<>();

        try {
            // Fast path: In-Process Compiled Bytecode Cache for Full-Euphorix JSP pages (50-100x faster!)
            CompiledEspPage cachedPage = getOrCompileEspPage(espFile);
            if (cachedPage != null && cachedPage.isJsp) {
                VM pageVm = cachedPage.vmPool.poll();
                boolean pageVmHealthy = false;
                try {
                    if (pageVm == null) {
                        pageVm = new VM();
                        if (!pageVm.execute(cachedPage.program)) {
                            throw new IOException("ESP-Seiten-Initialisierung fehlgeschlagen: " + pageVm.error());
                        }
                    }
                    Value res = pageVm.invokeRoutine(cachedPage.renderRid, List.of(ctxVal, Value.fromInt(defaultStatus)));
                    if (pageVm.error().isEmpty() && res != null && res.isSeq() && res.asSeq().size() >= 2) {
                        Value bodyVal = res.asSeq().get(0);
                        renderedHtml = bodyVal.toUtf8String();
                        Value metaVal = res.asSeq().get(1);
                        if (metaVal.isSeq()) {
                            Sequence meta = metaVal.asSeq();
                            if (meta.size() >= 1) {
                                int st = (int) meta.get(0).toIntCoerce();
                                if (st >= 100 && st <= 599) finalStatus = st;
                            }
                            if (meta.size() >= 2) {
                                String ct = meta.get(1).toUtf8String();
                                if (!ct.isBlank()) finalContentType = ct;
                            }
                            if (meta.size() >= 3 && meta.get(2).isSeq()) {
                                Sequence hdrSeq = meta.get(2).asSeq();
                                for (int hi = 0; hi < hdrSeq.size(); hi++) {
                                    if (hdrSeq.get(hi).isSeq() && hdrSeq.get(hi).asSeq().size() >= 2) {
                                        String hk = hdrSeq.get(hi).asSeq().get(0).toUtf8String();
                                        String hv = hdrSeq.get(hi).asSeq().get(1).toUtf8String();
                                        if (!hk.isBlank()) espHeaders.add(new String[]{hk, hv});
                                    }
                                }
                            }
                        }
                        if (isBinaryContentType(finalContentType)) {
                            renderedRawBytes = bodyVal.toRawBytes();
                        }
                        pageVmHealthy = true;
                    } else {
                        espErr = !pageVm.error().isEmpty() ? pageVm.error() : "Unerwarteter Rückgabewert der kompilierten ESP-Seite.";
                    }
                } finally {
                    if (pageVmHealthy && pageVm != null && cachedPage.vmPool.size() < 16) {
                        cachedPage.vmPool.offer(pageVm);
                    }
                }

                // Apply optional Master Layout (<%@ layout "..." %>) if present
                if (espErr.isEmpty() && cachedPage.layoutFile != null && !cachedPage.layoutFile.isBlank()) {
                    addCtx(ctxSeq, topKeys, "body", Value.fromString(renderedHtml));
                    Value layoutCtx = Value.fromSeq(ctxSeq);
                    EspWorker lw = espPool.poll();
                    boolean lwOk = false;
                    try {
                        if (lw == null) lw = createEspWorker();
                        Value lres = lw.vm.invokeRoutine(lw.renderRid, List.of(
                                Value.fromString(cachedPage.layoutFile),
                                layoutCtx,
                                Value.fromString(espCacheDir.toString()),
                                Value.fromString(resolvedEuphorixBin),
                                Value.fromInt(cfg.espDevErrors ? 1 : 0),
                                Value.fromInt(finalStatus)
                        ));
                        if (lres.isSeq() && lres.asSeq().size() >= 2) {
                            renderedHtml = lres.asSeq().get(0).toUtf8String();
                            espErr = lres.asSeq().get(1).toUtf8String();
                            lwOk = true;
                        }
                    } finally {
                        if (lwOk && lw != null && espPool.size() < MAX_ESP_WORKERS) espPool.offer(lw);
                    }
                }
            } else {
                // Fast-path: render standard In-Process ESP directly in Java (zero VM overhead!)
                String fastRendered = (cachedPage != null && cachedPage.cachedSource != null)
                        ? eu.machine.EspFastRenderer.renderFast(cachedPage.cachedSource, ctxVal)
                        : null;
                if (fastRendered != null) {
                    renderedHtml = fastRendered;
                    espErr = "";
                } else {
                // Standard In-Process ESP Template Engine (supports custom registered functions, includes & layouts)
                EspWorker worker = espPool.poll();
                boolean workerHealthy = false;
                try {
                    if (worker == null) worker = createEspWorker();
                    Value res = worker.vm.invokeRoutine(worker.renderRid, List.of(
                            Value.fromString(espFile.toString()),
                            ctxVal,
                            Value.fromString(espCacheDir.toString()),
                            Value.fromString(resolvedEuphorixBin),
                            Value.fromInt(cfg.espDevErrors ? 1 : 0),
                            Value.fromInt(defaultStatus)
                    ));
                    if (res.isSeq() && res.asSeq().size() >= 2) {
                        renderedHtml = res.asSeq().get(0).toUtf8String();
                        espErr = res.asSeq().get(1).toUtf8String();
                        if (res.asSeq().size() >= 3 && res.asSeq().get(2).isSeq()) {
                            Sequence meta = res.asSeq().get(2).asSeq();
                            if (meta.size() >= 1) {
                                int st = (int) meta.get(0).toIntCoerce();
                                if (st >= 100 && st <= 599) finalStatus = st;
                            }
                            if (meta.size() >= 2) {
                                String ct = meta.get(1).toUtf8String();
                                if (!ct.isBlank()) finalContentType = ct;
                            }
                            if (meta.size() >= 3 && meta.get(2).isSeq()) {
                                Sequence hdrSeq = meta.get(2).asSeq();
                                for (int hi = 0; hi < hdrSeq.size(); hi++) {
                                    if (hdrSeq.get(hi).isSeq() && hdrSeq.get(hi).asSeq().size() >= 2) {
                                        String hk = hdrSeq.get(hi).asSeq().get(0).toUtf8String();
                                        String hv = hdrSeq.get(hi).asSeq().get(1).toUtf8String();
                                        if (!hk.isBlank()) espHeaders.add(new String[]{hk, hv});
                                    }
                                }
                            }
                        }
                        workerHealthy = true;
                    } else {
                        espErr = "Unerwarteter Rückgabewert der ESP-Engine.";
                    }
                } finally {
                    if (workerHealthy && worker != null && espPool.size() < MAX_ESP_WORKERS) {
                        espPool.offer(worker);
                    }
                }
                }
            }
        } catch (Throwable t) {
            espErr = t.getClass().getSimpleName() + ": " + t.getMessage();
        } finally {
            // Clean up any temp upload files not moved by the ESP page
            for (UploadedFile uf : uploadedFiles) {
                try { Files.deleteIfExists(uf.tempPath); } catch (IOException ignored) {}
            }
        }

        if (!espErr.isEmpty()) {
            String errBody = cfg.espDevErrors
                    ? buildDevErrorHtml("ESP Template-Fehler: " + espFile.getFileName(), espErr)
                    : buildSimpleErrorHtml("500 Internal Server Error", "Interner Serverfehler bei der ESP-Ausführung.");
            byte[] out = errBody.getBytes(StandardCharsets.UTF_8);
            ex.getResponseHeaders().set("Content-Type", "text/html; charset=utf-8");
            ex.getResponseHeaders().set("Cache-Control", "no-store");
            if ("HEAD".equalsIgnoreCase(method)) {
                ex.getResponseHeaders().set("Content-Length", Integer.toString(out.length));
                ex.sendResponseHeaders(500, -1);
                return new ResultMeta(500, 0);
            }
            ex.sendResponseHeaders(500, out.length);
            try (OutputStream os = ex.getResponseBody()) {
                os.write(out);
            }
            return new ResultMeta(500, out.length);
        }

        byte[] out = (renderedRawBytes != null) ? renderedRawBytes : renderedHtml.getBytes(StandardCharsets.UTF_8);
        Headers rh = ex.getResponseHeaders();
        rh.set("Content-Type", finalContentType);
        rh.set("Cache-Control", "no-store");
        for (String[] kv : espHeaders) {
            if ("set-cookie".equalsIgnoreCase(kv[0])) {
                rh.add(kv[0], kv[1]);
            } else {
                rh.set(kv[0], kv[1]);
            }
        }

        if ("HEAD".equalsIgnoreCase(method) || finalStatus == 204 || finalStatus == 304) {
            if (out.length > 0) rh.set("Content-Length", Integer.toString(out.length));
            ex.sendResponseHeaders(finalStatus, -1);
            return new ResultMeta(finalStatus, 0);
        }

        // Redirects with empty body -> fast header-only response
        if (finalStatus >= 300 && finalStatus < 400 && out.length == 0) {
            ex.sendResponseHeaders(finalStatus, -1);
            return new ResultMeta(finalStatus, 0);
        }

        String acceptEnc = ex.getRequestHeaders().getFirst("Accept-Encoding");
        if (cfg.gzip && out.length >= cfg.gzipMinBytes && isGzippable(finalContentType)
                && acceptEnc != null && acceptEnc.toLowerCase(Locale.ROOT).contains("gzip")) {
            byte[] gz = gzipBytes(out);
            rh.set("Content-Encoding", "gzip");
            rh.set("Vary", "Accept-Encoding");
            ex.sendResponseHeaders(finalStatus, gz.length);
            try (OutputStream os = ex.getResponseBody()) {
                os.write(gz);
            }
            return new ResultMeta(finalStatus, gz.length);
        }

        ex.sendResponseHeaders(finalStatus, out.length);
        try (OutputStream os = ex.getResponseBody()) {
            os.write(out);
        }
        return new ResultMeta(finalStatus, out.length);
    }

    private static String extractMultipartBoundary(String contentType) {
        for (String part : contentType.split(";")) {
            String t = part.trim();
            if (t.regionMatches(true, 0, "boundary=", 0, 9)) {
                String b = t.substring(9).trim();
                if (b.startsWith("\"") && b.endsWith("\"") && b.length() >= 2) {
                    b = b.substring(1, b.length() - 1);
                }
                return b;
            }
        }
        return null;
    }

    private void parseMultipartBody(byte[] body, String boundary,
                                    Map<String, String> formMap,
                                    List<UploadedFile> filesOut) throws IOException {
        byte[] delim = ("--" + boundary).getBytes(StandardCharsets.ISO_8859_1);
        byte[] crlfcrlf = new byte[]{'\r', '\n', '\r', '\n'};
        int pos = indexOfBytes(body, delim, 0);
        if (pos < 0) return;

        Path uploadDir = espCacheDir.resolve("uploads");
        while (pos >= 0) {
            pos += delim.length;
            if (pos + 2 <= body.length && body[pos] == '-' && body[pos + 1] == '-') {
                break; // closing boundary --boundary--
            }
            if (pos + 2 <= body.length && body[pos] == '\r' && body[pos + 1] == '\n') {
                pos += 2;
            } else if (pos < body.length && body[pos] == '\n') {
                pos += 1;
            }

            int nextBoundary = indexOfBytes(body, delim, pos);
            if (nextBoundary < 0) break;

            int partEnd = nextBoundary;
            if (partEnd >= 2 && body[partEnd - 2] == '\r' && body[partEnd - 1] == '\n') {
                partEnd -= 2;
            } else if (partEnd >= 1 && body[partEnd - 1] == '\n') {
                partEnd -= 1;
            }

            int hdrEnd = indexOfBytes(body, crlfcrlf, pos);
            if (hdrEnd < 0 || hdrEnd >= partEnd) {
                pos = nextBoundary;
                continue;
            }

            String hdrBlock = new String(body, pos, hdrEnd - pos, StandardCharsets.UTF_8);
            int contentStart = hdrEnd + 4;
            int contentLen = Math.max(0, partEnd - contentStart);

            String fieldName = null;
            String fileName = null;
            String partContentType = "application/octet-stream";

            for (String line : hdrBlock.split("\r?\n")) {
                int colon = line.indexOf(':');
                if (colon <= 0) continue;
                String hk = line.substring(0, colon).trim().toLowerCase(Locale.ROOT);
                String hv = line.substring(colon + 1).trim();
                if ("content-disposition".equals(hk)) {
                    for (String attr : hv.split(";")) {
                        String at = attr.trim();
                        if (at.regionMatches(true, 0, "name=", 0, 5)) {
                            fieldName = unquote(at.substring(5));
                        } else if (at.regionMatches(true, 0, "filename=", 0, 9)) {
                            fileName = unquote(at.substring(9));
                        }
                    }
                } else if ("content-type".equals(hk)) {
                    partContentType = hv;
                }
            }

            if (fieldName != null && !fieldName.isEmpty()) {
                if (fileName != null) {
                    String safeName = Path.of(fileName.replace('\\', '/')).getFileName().toString();
                    Files.createDirectories(uploadDir);
                    Path tmp = Files.createTempFile(uploadDir, "up_", "_" + safeName.replaceAll("[^A-Za-z0-9._-]", "_"));
                    try (OutputStream fos = Files.newOutputStream(tmp)) {
                        fos.write(body, contentStart, contentLen);
                    }
                    filesOut.add(new UploadedFile(fieldName, safeName, partContentType, contentLen, tmp));
                } else {
                    String val = new String(body, contentStart, contentLen, StandardCharsets.UTF_8);
                    formMap.put(fieldName, val);
                }
            }
            pos = nextBoundary;
        }
    }

    private static String unquote(String s) {
        String t = s.trim();
        if (t.startsWith("\"") && t.endsWith("\"") && t.length() >= 2) {
            return t.substring(1, t.length() - 1);
        }
        return t;
    }

    private static int indexOfBytes(byte[] haystack, byte[] needle, int fromIndex) {
        outer:
        for (int i = Math.max(0, fromIndex); i <= haystack.length - needle.length; i++) {
            for (int j = 0; j < needle.length; j++) {
                if (haystack[i + j] != needle[j]) continue outer;
            }
            return i;
        }
        return -1;
    }

    private static Value uploadedFilesToEuAssoc(List<UploadedFile> files) {
        Sequence list = new Sequence(files.size());
        for (UploadedFile f : files) {
            Sequence info = new Sequence(4);
            Sequence p1 = new Sequence(2); p1.add(Value.fromString("filename")); p1.add(Value.fromString(f.filename)); info.add(Value.fromSeq(p1));
            Sequence p2 = new Sequence(2); p2.add(Value.fromString("content_type")); p2.add(Value.fromString(f.contentType)); info.add(Value.fromSeq(p2));
            Sequence p3 = new Sequence(2); p3.add(Value.fromString("size")); p3.add(Value.fromInt(f.size)); info.add(Value.fromSeq(p3));
            Sequence p4 = new Sequence(2); p4.add(Value.fromString("temp_path")); p4.add(Value.fromString(f.tempPath.toString())); info.add(Value.fromSeq(p4));

            Sequence entry = new Sequence(2);
            entry.add(Value.fromString(f.fieldName));
            entry.add(Value.fromSeq(info));
            list.add(Value.fromSeq(entry));
        }
        return Value.fromSeq(list);
    }

    // =========================================================================
    // Error Pages & Directory Listing
    // =========================================================================

    private long sendErrorPage(HttpExchange ex, Path webroot, int status, String reqPath, String message,
                               String method, boolean isHttps, String authUser) throws IOException {
        String customRel = (status == 404) ? cfg.errorPage404 : (status == 500 ? cfg.errorPage500 : "");
        if (customRel != null && !customRel.isBlank()) {
            Path customPath = webroot.resolve(customRel.startsWith("/") ? customRel.substring(1) : customRel).normalize();
            if (customPath.startsWith(webroot) && Files.isRegularFile(customPath)) {
                if (customPath.toString().toLowerCase(Locale.ROOT).endsWith(".esp") && cfg.espEnabled) {
                    ResultMeta m = serveEspPage(ex, customPath, reqPath, "", "local", isHttps, authUser, status);
                    return m.bytes;
                }
                byte[] data = Files.readAllBytes(customPath);
                ex.getResponseHeaders().set("Content-Type", detectMimeType(customPath));
                ex.getResponseHeaders().set("Cache-Control", "no-store");
                if ("HEAD".equalsIgnoreCase(method)) {
                    ex.getResponseHeaders().set("Content-Length", Integer.toString(data.length));
                    ex.sendResponseHeaders(status, -1);
                    return 0;
                }
                ex.sendResponseHeaders(status, data.length);
                try (OutputStream os = ex.getResponseBody()) {
                    os.write(data);
                }
                return data.length;
            }
        }
        String title = status + " " + (status == 404 ? "Not Found" : "Internal Server Error");
        return sendSimpleHtml(ex, status, title, message, method);
    }

    private long sendSimpleHtml(HttpExchange ex, int status, String title, String message, String method) throws IOException {
        byte[] data = buildSimpleErrorHtml(title, message).getBytes(StandardCharsets.UTF_8);
        ex.getResponseHeaders().set("Content-Type", "text/html; charset=utf-8");
        ex.getResponseHeaders().set("Cache-Control", "no-store");
        if ("HEAD".equalsIgnoreCase(method)) {
            ex.getResponseHeaders().set("Content-Length", Integer.toString(data.length));
            ex.sendResponseHeaders(status, -1);
            return 0;
        }
        ex.sendResponseHeaders(status, data.length);
        try (OutputStream os = ex.getResponseBody()) {
            os.write(data);
        }
        return data.length;
    }

    private long sendDirectoryListing(HttpExchange ex, String decodedPath, Path dir, String method) throws IOException {
        StringBuilder sb = new StringBuilder();
        sb.append("<!DOCTYPE html><html lang=\"de\"><head><meta charset=\"UTF-8\">")
          .append("<title>Index of ").append(escapeHtml(decodedPath)).append("</title>")
          .append("<style>body{font-family:system-ui,sans-serif;background:#0f172a;color:#e2e8f0;padding:32px;}")
          .append("a{color:#38bdf8;text-decoration:none;}a:hover{text-decoration:underline;}")
          .append("table{border-collapse:collapse;width:100%;max-width:860px;}td,th{padding:8px 12px;border-bottom:1px solid #334155;text-align:left;}")
          .append("</style></head><body><h1>Index of ").append(escapeHtml(decodedPath)).append("</h1><table>")
          .append("<tr><th>Name</th><th>Größe</th></tr>");
        if (!"/".equals(decodedPath)) {
            sb.append("<tr><td><a href=\"../\">../</a></td><td>-</td></tr>");
        }
        List<Path> entries;
        try (var stream = Files.list(dir)) {
            entries = stream.sorted(Comparator.comparing(p -> p.getFileName().toString().toLowerCase(Locale.ROOT))).toList();
        }
        for (Path p : entries) {
            String name = p.getFileName().toString();
            if (name.startsWith(".") || name.startsWith("_") || isBlockedFile(p)) continue;
            boolean isDir = Files.isDirectory(p);
            String label = isDir ? name + "/" : name;
            String sz = isDir ? "-" : (Files.size(p) + " B");
            sb.append("<tr><td><a href=\"").append(escapeHtml(label)).append("\">")
              .append(escapeHtml(label)).append("</a></td><td>").append(sz).append("</td></tr>");
        }
        sb.append("</table></body></html>");
        byte[] data = sb.toString().getBytes(StandardCharsets.UTF_8);
        ex.getResponseHeaders().set("Content-Type", "text/html; charset=utf-8");
        ex.getResponseHeaders().set("Cache-Control", "no-store");
        if ("HEAD".equalsIgnoreCase(method)) {
            ex.getResponseHeaders().set("Content-Length", Integer.toString(data.length));
            ex.sendResponseHeaders(200, -1);
            return 0;
        }
        ex.sendResponseHeaders(200, data.length);
        try (OutputStream os = ex.getResponseBody()) {
            os.write(data);
        }
        return data.length;
    }

    // =========================================================================
    // Utility Helpers
    // =========================================================================

    private static String stripPort(String host) {
        if (host == null) return "";
        String h = host.trim();
        if (h.startsWith("[")) {
            int end = h.indexOf(']');
            return end > 0 ? h.substring(0, end + 1) : h;
        }
        int colon = h.lastIndexOf(':');
        return colon > 0 ? h.substring(0, colon) : h;
    }

    private static String resolveClientIp(HttpExchange ex, String remoteIp, boolean trustProxy) {
        if (trustProxy) {
            String xff = ex.getRequestHeaders().getFirst("X-Forwarded-For");
            if (xff != null && !xff.isBlank()) {
                int comma = xff.indexOf(',');
                return (comma >= 0 ? xff.substring(0, comma) : xff).trim();
            }
            String xri = ex.getRequestHeaders().getFirst("X-Real-IP");
            if (xri != null && !xri.isBlank()) {
                return xri.trim();
            }
        }
        return remoteIp;
    }

    private static byte[] parseIpBytes(String ip) {
        try {
            return InetAddress.getByName(ip).getAddress();
        } catch (Exception e) {
            return null;
        }
    }

    private static void addCtx(Sequence entries, Map<String, Boolean> keys, String k, Value v) {
        Sequence pair = new Sequence(2);
        pair.add(Value.fromString(k));
        pair.add(v);
        entries.add(Value.fromSeq(pair));
        keys.put(k, Boolean.TRUE);
    }

    private static Value mapToEuAssoc(Map<String, String> map) {
        Sequence items = new Sequence(map.size());
        for (Map.Entry<String, String> e : map.entrySet()) {
            Sequence pair = new Sequence(2);
            pair.add(Value.fromString(e.getKey()));
            pair.add(Value.fromString(e.getValue()));
            items.add(Value.fromSeq(pair));
        }
        return Value.fromSeq(items);
    }

    private static Map<String, String> parseUrlEncoded(String raw) {
        Map<String, String> map = new LinkedHashMap<>();
        if (raw == null || raw.isEmpty()) return map;
        for (String pair : raw.split("&")) {
            if (pair.isEmpty()) continue;
            int eq = pair.indexOf('=');
            String k = eq >= 0 ? pair.substring(0, eq) : pair;
            String v = eq >= 0 ? pair.substring(eq + 1) : "";
            try {
                k = URLDecoder.decode(k, StandardCharsets.UTF_8);
                v = URLDecoder.decode(v, StandardCharsets.UTF_8);
            } catch (IllegalArgumentException ignored) {}
            map.put(k, v);
        }
        return map;
    }

    private static Map<String, String> parseCookies(String header) {
        Map<String, String> map = new LinkedHashMap<>();
        if (header == null || header.isBlank()) return map;
        for (String part : header.split(";")) {
            int eq = part.indexOf('=');
            if (eq > 0) {
                map.put(part.substring(0, eq).trim(), part.substring(eq + 1).trim());
            }
        }
        return map;
    }

    private ResultMeta serveHealthz(HttpExchange ex, String method) throws IOException {
        long uptimeSec = Math.max(0L, (System.currentTimeMillis() - serverStartMs) / 1000L);
        String body = String.format(Locale.ROOT,
                "{\"status\":\"ok\",\"uptime_sec\":%d,\"active_requests\":%d,\"total_requests\":%d}\n",
                uptimeSec, metricActiveRequests.get(), metricTotalRequests.get());
        byte[] bytes = body.getBytes(StandardCharsets.UTF_8);
        ex.getResponseHeaders().set("Content-Type", "application/json; charset=utf-8");
        ex.getResponseHeaders().set("Cache-Control", "no-store");
        if ("HEAD".equalsIgnoreCase(method)) {
            ex.sendResponseHeaders(200, -1);
            return new ResultMeta(200, 0);
        }
        ex.sendResponseHeaders(200, bytes.length);
        try (OutputStream os = ex.getResponseBody()) {
            os.write(bytes);
        }
        return new ResultMeta(200, bytes.length);
    }

    private ResultMeta servePrometheusMetrics(HttpExchange ex, String method) throws IOException {
        long uptimeSec = Math.max(0L, (System.currentTimeMillis() - serverStartMs) / 1000L);
        StringBuilder sb = new StringBuilder(512);
        sb.append("# HELP euphorix_httpd_uptime_seconds Server uptime in seconds.\n");
        sb.append("# TYPE euphorix_httpd_uptime_seconds gauge\n");
        sb.append("euphorix_httpd_uptime_seconds ").append(uptimeSec).append('\n');
        sb.append("# HELP euphorix_httpd_active_requests Currently active HTTP/HTTPS requests.\n");
        sb.append("# TYPE euphorix_httpd_active_requests gauge\n");
        sb.append("euphorix_httpd_active_requests ").append(metricActiveRequests.get()).append('\n');
        sb.append("# HELP euphorix_httpd_requests_total Total HTTP/HTTPS requests handled.\n");
        sb.append("# TYPE euphorix_httpd_requests_total counter\n");
        sb.append("euphorix_httpd_requests_total{status_class=\"2xx\"} ").append(metricStatus2xx.get()).append('\n');
        sb.append("euphorix_httpd_requests_total{status_class=\"3xx\"} ").append(metricStatus3xx.get()).append('\n');
        sb.append("euphorix_httpd_requests_total{status_class=\"4xx\"} ").append(metricStatus4xx.get()).append('\n');
        sb.append("euphorix_httpd_requests_total{status_class=\"5xx\"} ").append(metricStatus5xx.get()).append('\n');
        sb.append("# HELP euphorix_httpd_bytes_sent_total Total response bytes sent.\n");
        sb.append("# TYPE euphorix_httpd_bytes_sent_total counter\n");
        sb.append("euphorix_httpd_bytes_sent_total ").append(metricBytesSent.get()).append('\n');
        sb.append("# HELP euphorix_httpd_rate_limited_total Total requests rejected with HTTP 429.\n");
        sb.append("# TYPE euphorix_httpd_rate_limited_total counter\n");
        sb.append("euphorix_httpd_rate_limited_total ").append(metricRateLimited.get()).append('\n');
        sb.append("# HELP euphorix_httpd_esp_executions_total Total dynamic ESP page executions.\n");
        sb.append("# TYPE euphorix_httpd_esp_executions_total counter\n");
        sb.append("euphorix_httpd_esp_executions_total ").append(metricEspExecutions.get()).append('\n');

        byte[] bytes = sb.toString().getBytes(StandardCharsets.UTF_8);
        ex.getResponseHeaders().set("Content-Type", "text/plain; version=0.0.4; charset=utf-8");
        ex.getResponseHeaders().set("Cache-Control", "no-store");
        if ("HEAD".equalsIgnoreCase(method)) {
            ex.sendResponseHeaders(200, -1);
            return new ResultMeta(200, 0);
        }
        ex.sendResponseHeaders(200, bytes.length);
        try (OutputStream os = ex.getResponseBody()) {
            os.write(bytes);
        }
        return new ResultMeta(200, bytes.length);
    }

    private ResultMeta serveAcmeChallenge(HttpExchange ex, String token, String method) throws IOException {
        if (token == null || !token.matches("[A-Za-z0-9_-]{8,128}")) {
            long n = sendSimpleHtml(ex, 400, "400 Bad Request", "Ungültiges ACME-Challenge-Token.", method);
            return new ResultMeta(400, n);
        }
        Path challengeFile = acmeChallengePath.resolve(token).normalize();
        if (!challengeFile.startsWith(acmeChallengePath) || !Files.isRegularFile(challengeFile)) {
            long n = sendSimpleHtml(ex, 404, "404 Not Found", "ACME-Challenge nicht gefunden.", method);
            return new ResultMeta(404, n);
        }
        byte[] data = Files.readAllBytes(challengeFile);
        ex.getResponseHeaders().set("Content-Type", "text/plain; charset=utf-8");
        ex.getResponseHeaders().set("Cache-Control", "no-store");
        if ("HEAD".equalsIgnoreCase(method)) {
            ex.sendResponseHeaders(200, -1);
            return new ResultMeta(200, 0);
        }
        ex.sendResponseHeaders(200, data.length);
        try (OutputStream os = ex.getResponseBody()) {
            os.write(data);
        }
        return new ResultMeta(200, data.length);
    }

    private byte[] readLimitedBody(InputStream is) throws IOException {
        if (is == null) return new byte[0];
        long limit = this.maxRequestBodyBytes > 0 ? this.maxRequestBodyBytes : DEFAULT_MAX_REQUEST_BODY_BYTES;
        ByteArrayOutputStream bos = new ByteArrayOutputStream();
        byte[] buf = new byte[8192];
        long total = 0;
        int n;
        while ((n = is.read(buf)) >= 0) {
            total += n;
            if (total > limit) {
                throw new IOException("Request-Body überschreitet Limit von " + (limit / (1024L * 1024L)) + " MB");
            }
            bos.write(buf, 0, n);
        }
        return bos.toByteArray();
    }

    private static String decodePath(String rawPath) {
        if (rawPath.indexOf('%') < 0) return rawPath;
        String lower = rawPath.toLowerCase(Locale.ROOT);
        if (lower.contains("%00") || lower.contains("%5c")) {
            throw new IllegalArgumentException("Forbidden escape");
        }
        ByteArrayOutputStream out = new ByteArrayOutputStream(rawPath.length());
        for (int i = 0; i < rawPath.length(); i++) {
            char c = rawPath.charAt(i);
            if (c == '%' && i + 2 < rawPath.length()) {
                int hi = Character.digit(rawPath.charAt(i + 1), 16);
                int lo = Character.digit(rawPath.charAt(i + 2), 16);
                if (hi >= 0 && lo >= 0) {
                    out.write((hi << 4) | lo);
                    i += 2;
                    continue;
                }
            }
            out.write((byte) c);
        }
        return out.toString(StandardCharsets.UTF_8);
    }

    private static boolean isUnsafeRequestPath(String decodedPath) {
        if (decodedPath == null || decodedPath.isEmpty()) return true;
        if (decodedPath.indexOf('\0') >= 0 || decodedPath.indexOf('\\') >= 0) return true;
        for (String seg : decodedPath.split("/")) {
            if (seg.isEmpty()) continue;
            if ("..".equals(seg) || ".".equals(seg)) return true;
            if (seg.startsWith(".")) return true;
            if (seg.startsWith("_")) return true;
        }
        return false;
    }

    private static boolean isBlockedFile(Path file) {
        String name = file.getFileName().toString().toLowerCase(Locale.ROOT);
        if (name.startsWith(".") || name.startsWith("_")) return true;
        if (BLOCKED_BASENAMES.contains(name)) return true;
        int dot = name.lastIndexOf('.');
        if (dot >= 0 && BLOCKED_EXTENSIONS.contains(name.substring(dot))) {
            return true;
        }
        return false;
    }

    private static boolean isBinaryContentType(String ctype) {
        if (ctype == null || ctype.isBlank()) return false;
        String lc = ctype.toLowerCase(Locale.ROOT);
        if (lc.startsWith("text/")) return false;
        if (lc.contains("json") || lc.contains("xml") || lc.contains("javascript") || lc.contains("ecmascript") || lc.contains("csv")) {
            return false;
        }
        return true;
    }

    private static String detectMimeType(Path file) {
        String name = file.getFileName().toString().toLowerCase(Locale.ROOT);
        int dot = name.lastIndexOf('.');
        if (dot >= 0) {
            String mime = MIME_TYPES.get(name.substring(dot));
            if (mime != null) return mime;
        }
        try {
            String probed = Files.probeContentType(file);
            if (probed != null && !probed.isBlank()) return probed;
        } catch (IOException ignored) {}
        return "application/octet-stream";
    }

    private static boolean isGzippable(String contentType) {
        String lower = contentType.toLowerCase(Locale.ROOT);
        for (String prefix : GZIPPABLE_PREFIXES) {
            if (lower.startsWith(prefix)) return true;
        }
        return false;
    }

    private static byte[] gzipBytes(byte[] raw) throws IOException {
        ByteArrayOutputStream bos = new ByteArrayOutputStream(raw.length / 2);
        try (GZIPOutputStream gz = new GZIPOutputStream(bos)) {
            gz.write(raw);
        }
        return bos.toByteArray();
    }

    private static String escapeHtml(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;")
                .replace("'", "&#39;");
    }

    private static String buildSimpleErrorHtml(String title, String msg) {
        return "<!DOCTYPE html><html lang=\"de\"><head><meta charset=\"UTF-8\"><title>"
                + escapeHtml(title)
                + "</title><style>body{font-family:system-ui,sans-serif;background:#0f172a;color:#f8fafc;padding:40px;}"
                + ".box{max-width:680px;margin:0 auto;background:#1e293b;border:1px solid #334155;border-radius:12px;padding:24px;}"
                + "h1{margin-top:0;color:#38bdf8;font-size:22px;}</style></head><body><div class=\"box\"><h1>"
                + escapeHtml(title) + "</h1><p>" + escapeHtml(msg) + "</p></div></body></html>";
    }

    private static String buildDevErrorHtml(String title, String details) {
        return "<!DOCTYPE html><html lang=\"de\"><head><meta charset=\"UTF-8\"><title>"
                + escapeHtml(title)
                + "</title><style>body{font-family:system-ui,sans-serif;background:#0f172a;color:#f8fafc;padding:32px;}"
                + ".box{max-width:820px;margin:0 auto;background:#1e293b;border:1px solid #ef4444;border-radius:12px;padding:24px;}"
                + "h1{color:#f87171;margin-top:0;font-size:20px;}"
                + "pre{background:#0f172a;padding:14px;border-radius:8px;overflow:auto;color:#fca5a5;font-size:13px;}</style>"
                + "</head><body><div class=\"box\"><h1>" + escapeHtml(title)
                + "</h1><pre>" + escapeHtml(details) + "</pre></div></body></html>";
    }

    // =========================================================================
    // httpd.json Loader & CLI Parser
    // =========================================================================

    private static void parseTlsNode(JsonNode tls, TlsConfig out) {
        if (tls == null || !tls.isObject()) return;
        if (tls.has("cert")) out.cert = tls.get("cert").asText("");
        if (tls.has("key")) out.key = tls.get("key").asText("");
        if (tls.has("keystore")) out.keystore = tls.get("keystore").asText("");
        if (tls.has("keystore_password")) out.keystorePassword = tls.get("keystore_password").asText("");
        if (tls.has("self_signed")) out.selfSigned = tls.get("self_signed").asBoolean(out.selfSigned);
        if (tls.has("self_signed_dir")) out.selfSignedDir = tls.get("self_signed_dir").asText(out.selfSignedDir);
        if (tls.has("self_signed_hosts")) out.selfSignedHosts = tls.get("self_signed_hosts").asText(out.selfSignedHosts);
        if (tls.has("reload_interval_seconds")) out.reloadIntervalSeconds = tls.get("reload_interval_seconds").asInt(out.reloadIntervalSeconds);
    }

    private static void parseProxiesNode(JsonNode arr, List<ProxyRule> out) {
        if (arr == null || !arr.isArray()) return;
        for (JsonNode n : arr) {
            if (!n.isObject()) continue;
            ProxyRule r = new ProxyRule();
            if (n.has("prefix")) r.prefix = n.get("prefix").asText("/");
            if (n.has("target")) r.target = n.get("target").asText("");
            if (n.has("strip_prefix")) r.stripPrefix = n.get("strip_prefix").asBoolean(false);
            if (n.has("verify_ssl")) r.verifySsl = n.get("verify_ssl").asBoolean(true);
            if (n.has("timeout_ms")) r.timeoutMs = n.get("timeout_ms").asInt(30000);
            if (!r.target.isBlank()) out.add(r);
        }
    }

    private static void parseAuthNode(JsonNode arr, List<AuthRule> out) {
        if (arr == null || !arr.isArray()) return;
        for (JsonNode n : arr) {
            if (!n.isObject()) continue;
            AuthRule r = new AuthRule();
            if (n.has("prefix")) r.prefix = n.get("prefix").asText("/");
            if (n.has("realm")) r.realm = n.get("realm").asText("Euphorix Protected");
            if (n.has("users") && n.get("users").isObject()) {
                var it = n.get("users").fields();
                while (it.hasNext()) {
                    var e = it.next();
                    r.users.put(e.getKey(), e.getValue().asText(""));
                }
            }
            if (!r.users.isEmpty()) out.add(r);
        }
    }

    public static void loadJsonConfig(Path jsonFile, Config cfg) throws IOException {
        JsonNode root = JSON.readTree(Files.readString(jsonFile, StandardCharsets.UTF_8));
        cfg.configBaseDir = jsonFile.toAbsolutePath().normalize().getParent();

        if (root.has("host")) cfg.host = root.get("host").asText(cfg.host);
        if (root.has("root")) cfg.root = root.get("root").asText(cfg.root);
        if (root.has("port")) cfg.httpPort = root.get("port").asInt(cfg.httpPort);
        if (root.has("http_port")) cfg.httpPort = root.get("http_port").asInt(cfg.httpPort);
        if (root.has("https_port")) cfg.httpsPort = root.get("https_port").asInt(cfg.httpsPort);
        if (root.has("redirect_https")) cfg.redirectHttps = root.get("redirect_https").asBoolean(cfg.redirectHttps);

        // Flat TLS shorthands + nested "tls" object
        if (root.has("cert")) cfg.tls.cert = root.get("cert").asText("");
        if (root.has("key")) cfg.tls.key = root.get("key").asText("");
        if (root.has("keystore")) cfg.tls.keystore = root.get("keystore").asText("");
        if (root.has("keystore_password")) cfg.tls.keystorePassword = root.get("keystore_password").asText("");
        if (root.has("self_signed")) cfg.tls.selfSigned = root.get("self_signed").asBoolean(cfg.tls.selfSigned);
        parseTlsNode(root.get("tls"), cfg.tls);

        if (root.has("index_files") && root.get("index_files").isArray()) {
            cfg.indexFiles.clear();
            for (JsonNode n : root.get("index_files")) cfg.indexFiles.add(n.asText());
        }
        if (root.has("clean_esp_urls")) cfg.cleanEspUrls = root.get("clean_esp_urls").asBoolean(cfg.cleanEspUrls);
        if (root.has("directory_listing")) cfg.directoryListing = root.get("directory_listing").asBoolean(cfg.directoryListing);
        if (root.has("gzip")) cfg.gzip = root.get("gzip").asBoolean(cfg.gzip);
        if (root.has("gzip_min_bytes")) cfg.gzipMinBytes = root.get("gzip_min_bytes").asInt(cfg.gzipMinBytes);
        if (root.has("cache_control")) cfg.cacheControl = root.get("cache_control").asText(cfg.cacheControl);

        if (root.has("access_log")) cfg.accessLog = root.get("access_log").asBoolean(cfg.accessLog);
        if (root.has("access_log_file")) cfg.accessLogFile = root.get("access_log_file").asText("");
        if (root.has("access_log_max_mb")) cfg.accessLogMaxMb = root.get("access_log_max_mb").asInt(cfg.accessLogMaxMb);
        if (root.has("access_log_backups")) cfg.accessLogBackups = root.get("access_log_backups").asInt(cfg.accessLogBackups);
        if (root.has("max_request_body_mb")) cfg.maxRequestBodyMb = root.get("max_request_body_mb").asInt(cfg.maxRequestBodyMb);
        if (root.has("graceful_shutdown_sec")) cfg.gracefulShutdownSec = root.get("graceful_shutdown_sec").asInt(cfg.gracefulShutdownSec);
        if (root.has("metrics_enabled")) cfg.metricsEnabled = root.get("metrics_enabled").asBoolean(cfg.metricsEnabled);
        if (root.has("health_endpoint")) cfg.healthEndpoint = root.get("health_endpoint").asText(cfg.healthEndpoint);
        if (root.has("metrics_endpoint")) cfg.metricsEndpoint = root.get("metrics_endpoint").asText(cfg.metricsEndpoint);
        if (root.has("acme_challenge_dir")) cfg.acmeChallengeDir = root.get("acme_challenge_dir").asText("");

        if (root.has("esp") && root.get("esp").isObject()) {
            JsonNode esp = root.get("esp");
            if (esp.has("enabled")) cfg.espEnabled = esp.get("enabled").asBoolean(cfg.espEnabled);
            if (esp.has("dev_errors")) cfg.espDevErrors = esp.get("dev_errors").asBoolean(cfg.espDevErrors);
            if (esp.has("cache_dir")) cfg.espCacheDir = esp.get("cache_dir").asText(cfg.espCacheDir);
            if (esp.has("euphorix_bin")) cfg.espEuphorixBin = esp.get("euphorix_bin").asText(cfg.espEuphorixBin);
            if (esp.has("include_dirs") && esp.get("include_dirs").isArray()) {
                for (JsonNode n : esp.get("include_dirs")) cfg.includeDirs.add(n.asText());
            }
        }

        if (root.has("error_pages") && root.get("error_pages").isObject()) {
            JsonNode ep = root.get("error_pages");
            if (ep.has("404")) cfg.errorPage404 = ep.get("404").asText("");
            if (ep.has("500")) cfg.errorPage500 = ep.get("500").asText("");
        }

        if (root.has("headers") && root.get("headers").isObject()) {
            var it = root.get("headers").fields();
            while (it.hasNext()) {
                var e = it.next();
                if (e.getValue().isNull()) cfg.headers.remove(e.getKey());
                else cfg.headers.put(e.getKey(), e.getValue().asText());
            }
        }

        // Reverse proxies & Basic Auth
        parseProxiesNode(root.get("proxies"), cfg.proxies);
        parseAuthNode(root.get("auth"), cfg.auth);

        // Rate limiting
        if (root.has("rate_limit") && root.get("rate_limit").isObject()) {
            JsonNode rl = root.get("rate_limit");
            if (rl.has("enabled")) cfg.rateLimit.enabled = rl.get("enabled").asBoolean(false);
            if (rl.has("requests_per_second")) cfg.rateLimit.requestsPerSecond = rl.get("requests_per_second").asDouble(30.0);
            if (rl.has("burst")) cfg.rateLimit.burst = rl.get("burst").asInt(60);
            if (rl.has("trust_proxy_headers")) cfg.rateLimit.trustProxyHeaders = rl.get("trust_proxy_headers").asBoolean(false);
        }

        // IP Access Control (Allow / Deny / CIDR)
        if (root.has("access") && root.get("access").isObject()) {
            JsonNode ac = root.get("access");
            if (ac.has("trust_proxy_headers")) cfg.access.trustProxyHeaders = ac.get("trust_proxy_headers").asBoolean(false);
            if (ac.has("allow") && ac.get("allow").isArray()) {
                for (JsonNode n : ac.get("allow")) cfg.access.allow.add(n.asText());
            }
            if (ac.has("deny") && ac.get("deny").isArray()) {
                for (JsonNode n : ac.get("deny")) cfg.access.deny.add(n.asText());
            }
            if (ac.has("paths") && ac.get("paths").isArray()) {
                for (JsonNode pn : ac.get("paths")) {
                    if (!pn.isObject()) continue;
                    IpAccessRule r = new IpAccessRule();
                    if (pn.has("prefix")) r.prefix = pn.get("prefix").asText("/");
                    if (pn.has("allow") && pn.get("allow").isArray()) {
                        for (JsonNode n : pn.get("allow")) r.allow.add(n.asText());
                    }
                    if (pn.has("deny") && pn.get("deny").isArray()) {
                        for (JsonNode n : pn.get("deny")) r.deny.add(n.asText());
                    }
                    cfg.access.paths.add(r);
                }
            }
        }

        // Multi-domain Virtual Hosts (with optional per-domain SNI TLS)
        if (root.has("vhosts") && root.get("vhosts").isObject()) {
            var it = root.get("vhosts").fields();
            while (it.hasNext()) {
                var e = it.next();
                JsonNode vn = e.getValue();
                if (!vn.isObject()) continue;
                VHostConfig vh = new VHostConfig();
                vh.domain = e.getKey().toLowerCase(Locale.ROOT).trim();
                if (vn.has("root")) vh.root = vn.get("root").asText("");
                parseTlsNode(vn.get("tls"), vh.tls);
                if (vn.has("index_files") && vn.get("index_files").isArray()) {
                    for (JsonNode n : vn.get("index_files")) vh.indexFiles.add(n.asText());
                }
                parseProxiesNode(vn.get("proxies"), vh.proxies);
                parseAuthNode(vn.get("auth"), vh.auth);
                cfg.vhosts.put(vh.domain, vh);
            }
        }
    }

    public static String defaultConfigTemplate() {
        return """
                {
                  "host": "127.0.0.1",
                  "root": "./www",
                  "http_port": 8080,
                  "https_port": 8443,
                  "redirect_https": false,
                  "tls": {
                    "cert": "",
                    "key": "",
                    "keystore": "",
                    "keystore_password": "",
                    "self_signed": true,
                    "self_signed_dir": ".httpd_tls",
                    "self_signed_hosts": "localhost,127.0.0.1",
                    "reload_interval_seconds": 10
                  },
                  "index_files": ["index.esp", "index.html", "index.htm"],
                  "clean_esp_urls": true,
                  "directory_listing": false,
                  "gzip": true,
                  "gzip_min_bytes": 1024,
                  "cache_control": "public, max-age=3600",
                  "esp": {
                    "enabled": true,
                    "dev_errors": true,
                    "cache_dir": ".esp_cache",
                    "euphorix_bin": "",
                    "include_dirs": []
                  },
                  "proxies": [],
                  "auth": [],
                  "rate_limit": {
                    "enabled": false,
                    "requests_per_second": 30,
                    "burst": 60,
                    "trust_proxy_headers": false
                  },
                  "access": {
                    "allow": [],
                    "deny": [],
                    "paths": [],
                    "trust_proxy_headers": false
                  },
                  "vhosts": {},
                  "error_pages": {
                    "404": "",
                    "500": ""
                  },
                  "headers": {
                    "X-Content-Type-Options": "nosniff",
                    "X-Frame-Options": "SAMEORIGIN",
                    "Referrer-Policy": "strict-origin-when-cross-origin"
                  },
                  "access_log": true,
                  "access_log_file": "",
                  "access_log_max_mb": 20,
                  "access_log_backups": 5
                }
                """;
    }

    public static void printHelp() {
        System.out.println("Verwendung: euphorix --serve [webroot|httpd.json] [Optionen]");
        System.out.println("       oder: euphorix-httpd [webroot|httpd.json] [Optionen]");
        System.out.println();
        System.out.println("Eigenständiger Hybrid HTTP/HTTPS-Server (Java 25 Loom + Static + ESP + Reverse-Proxy + SNI)");
        System.out.println();
        System.out.println("Optionen:");
        System.out.println("  --config <datei>            Lädt Konfiguration aus httpd.json (CLI-Flags überschreiben JSON)");
        System.out.println("  --init-config [datei]       Erzeugt eine fertige Beispiel-httpd.json und beendet sich");
        System.out.println("  --hash-password <pw>        Erzeugt einen PBKDF2-Passwort-Hash für httpd.json Basic Auth");
        System.out.println("  --root <dir>                Webroot-Verzeichnis (Standard: .)");
        System.out.println("  --host <addr>               Bind-Adresse (Standard: 127.0.0.1)");
        System.out.println("  --port, --http-port <n>     HTTP-Port (0 = deaktiviert, Standard: 8080)");
        System.out.println("  --https-port <n>            HTTPS-Port (Standard: 8443 sobald TLS aktiv)");
        System.out.println("  --cert <fullchain.pem>      PEM-Zertifikat / Chain (automatisches Hot-Reload bei Änderung)");
        System.out.println("  --key <privkey.pem>         PEM Private Key (PKCS#8 RSA/EC/Ed25519 oder PKCS#1 RSA)");
        System.out.println("  --keystore <file.p12>       PKCS#12- oder JKS-Keystore (automatisches Hot-Reload)");
        System.out.println("  --keystore-password <pw>    Passwort für Keystore");
        System.out.println("  --self-signed               Erzeugt automatisch ein lokales Dev-Zertifikat für localhost");
        System.out.println("  --self-signed-dir <dir>     Zielverzeichnis für das erzeugte Self-Signed-Zertifikat");
        System.out.println("  --self-signed-hosts <list>  Zusätzliche Hostnamen/IPs (SAN) für Self-Signed-Zertifikat");
        System.out.println("  --tls-reload-sec <n>        Prüfintervall in Sekunden für TLS-Hot-Reload (Standard: 10)");
        System.out.println("  --redirect-https            Leitet HTTP automatisch per 301 auf HTTPS um (+ HSTS)");
        System.out.println("  --acme-dir <dir>            Verzeichnis für ACME HTTP-01 Challenges (/.well-known/acme-challenge/)");
        System.out.println("  --no-esp                    Deaktiviert ESP-Ausführung (reiner Static/Proxy-Server)");
        System.out.println("  --no-dev-errors             Verbirgt ESP-Fehlerdetails im Produktivbetrieb");
        System.out.println("  --dir-listing               Aktiviert Verzeichnisauflistung ohne Indexdatei");
        System.out.println("  --max-body-mb <n>           Maximale Request-Body-Größe in MB (Standard: 32)");
        System.out.println("  --no-metrics                Deaktiviert Prometheus /metrics Endpoint");
        System.out.println("  --log-file <datei>          Schreibt Access-Log in rotierende Logdatei");
        System.out.println("  --quiet                     Deaktiviert Access-Log-Ausgaben auf stdout");
        System.out.println("  -i, -I <dir>                Zusätzlicher Euphoria Include-Pfad für ESP");
    }

    public static int runCli(String[] args, List<String> inheritedIncludeDirs) {
        Config cfg = new Config();
        if (inheritedIncludeDirs != null) {
            cfg.includeDirs.addAll(inheritedIncludeDirs);
        }

        String configPath = null;
        String positional = null;
        for (int i = 0; i < args.length; i++) {
            String a = args[i];
            if ("-h".equals(a) || "--help".equals(a)) {
                printHelp();
                return 0;
            } else if ("--hash-password".equals(a)) {
                if (i + 1 >= args.length) {
                    System.err.println("Verwendung: euphorix-httpd --hash-password <passwort>");
                    return 1;
                }
                try {
                    System.out.println(hashPasswordPbkdf2(args[++i]));
                    return 0;
                } catch (Exception e) {
                    System.err.println("[HTTPD] Fehler beim Hashen: " + e.getMessage());
                    return 1;
                }
            } else if ("--init-config".equals(a)) {
                String out = (i + 1 < args.length && !args[i + 1].startsWith("-")) ? args[++i] : "httpd.json";
                try {
                    Path outPath = Path.of(out);
                    Files.writeString(outPath, defaultConfigTemplate(), StandardCharsets.UTF_8);
                    System.out.println("[HTTPD] Beispiel-Konfiguration erstellt: " + outPath.toAbsolutePath());
                    return 0;
                } catch (IOException e) {
                    System.err.println("[HTTPD] Fehler beim Schreiben von " + out + ": " + e.getMessage());
                    return 1;
                }
            } else if ("--config".equals(a) && i + 1 < args.length) {
                configPath = args[++i];
            } else if (a.startsWith("--config=")) {
                configPath = a.substring(9);
            } else if (a.startsWith("--") && i + 1 < args.length
                    && Set.of("--root", "--host", "--port", "--http-port", "--https-port",
                              "--cert", "--key", "--keystore", "--keystore-password",
                              "--self-signed-dir", "--self-signed-hosts", "--tls-reload-sec",
                              "--log-file", "--max-body-mb", "--acme-dir", "-i", "-I").contains(a)) {
                i++;
            } else if (!a.startsWith("-") && positional == null) {
                positional = a;
            }
        }

        Path resolvedConfig = null;
        if (configPath != null) {
            resolvedConfig = Path.of(configPath);
        } else if (positional != null && positional.toLowerCase(Locale.ROOT).endsWith(".json")) {
            resolvedConfig = Path.of(positional);
            positional = null;
        } else if (positional != null && Files.isRegularFile(Path.of(positional, "httpd.json"))) {
            resolvedConfig = Path.of(positional, "httpd.json");
        } else if (positional == null && Files.isRegularFile(Path.of("httpd.json"))) {
            resolvedConfig = Path.of("httpd.json");
        }

        if (resolvedConfig != null) {
            try {
                loadJsonConfig(resolvedConfig, cfg);
            } catch (IOException e) {
                System.err.println("[HTTPD] Konnte Konfiguration nicht laden (" + resolvedConfig + "): " + e.getMessage());
                return 1;
            }
        }
        if (positional != null) {
            cfg.root = Path.of(positional).toAbsolutePath().normalize().toString();
        }

        boolean explicitHttpsPort = false;
        for (int i = 0; i < args.length; i++) {
            String a = args[i];
            switch (a) {
                case "--config" -> i++;
                case "--root" -> { if (i + 1 < args.length) cfg.root = Path.of(args[++i]).toAbsolutePath().normalize().toString(); }
                case "--host" -> { if (i + 1 < args.length) cfg.host = args[++i]; }
                case "--port", "--http-port" -> { if (i + 1 < args.length) cfg.httpPort = Integer.parseInt(args[++i]); }
                case "--https-port" -> { if (i + 1 < args.length) { cfg.httpsPort = Integer.parseInt(args[++i]); explicitHttpsPort = true; } }
                case "--cert" -> { if (i + 1 < args.length) cfg.tls.cert = Path.of(args[++i]).toAbsolutePath().normalize().toString(); }
                case "--key" -> { if (i + 1 < args.length) cfg.tls.key = Path.of(args[++i]).toAbsolutePath().normalize().toString(); }
                case "--keystore" -> { if (i + 1 < args.length) cfg.tls.keystore = Path.of(args[++i]).toAbsolutePath().normalize().toString(); }
                case "--keystore-password" -> { if (i + 1 < args.length) cfg.tls.keystorePassword = args[++i]; }
                case "--self-signed" -> cfg.tls.selfSigned = true;
                case "--self-signed-dir" -> { if (i + 1 < args.length) cfg.tls.selfSignedDir = Path.of(args[++i]).toAbsolutePath().normalize().toString(); }
                case "--self-signed-hosts" -> { if (i + 1 < args.length) cfg.tls.selfSignedHosts = args[++i]; }
                case "--tls-reload-sec" -> { if (i + 1 < args.length) cfg.tls.reloadIntervalSeconds = Integer.parseInt(args[++i]); }
                case "--redirect-https" -> cfg.redirectHttps = true;
                case "--no-esp" -> cfg.espEnabled = false;
                case "--no-dev-errors" -> cfg.espDevErrors = false;
                case "--dir-listing" -> cfg.directoryListing = true;
                case "--log-file" -> { if (i + 1 < args.length) cfg.accessLogFile = Path.of(args[++i]).toAbsolutePath().normalize().toString(); }
                case "--max-body-mb" -> { if (i + 1 < args.length) cfg.maxRequestBodyMb = Integer.parseInt(args[++i]); }
                case "--acme-dir" -> { if (i + 1 < args.length) cfg.acmeChallengeDir = Path.of(args[++i]).toAbsolutePath().normalize().toString(); }
                case "--no-metrics" -> cfg.metricsEnabled = false;
                case "--quiet" -> cfg.accessLog = false;
                case "-i", "-I" -> { if (i + 1 < args.length) cfg.includeDirs.add(Path.of(args[++i]).toAbsolutePath().normalize().toString()); }
                default -> {
                    if (a.startsWith("--root=")) cfg.root = Path.of(a.substring(7)).toAbsolutePath().normalize().toString();
                    else if (a.startsWith("--host=")) cfg.host = a.substring(7);
                    else if (a.startsWith("--port=")) cfg.httpPort = Integer.parseInt(a.substring(7));
                    else if (a.startsWith("--http-port=")) cfg.httpPort = Integer.parseInt(a.substring(12));
                    else if (a.startsWith("--https-port=")) { cfg.httpsPort = Integer.parseInt(a.substring(13)); explicitHttpsPort = true; }
                    else if (a.startsWith("--cert=")) cfg.tls.cert = Path.of(a.substring(7)).toAbsolutePath().normalize().toString();
                    else if (a.startsWith("--key=")) cfg.tls.key = Path.of(a.substring(6)).toAbsolutePath().normalize().toString();
                    else if (a.startsWith("--keystore=")) cfg.tls.keystore = Path.of(a.substring(11)).toAbsolutePath().normalize().toString();
                    else if (a.startsWith("--keystore-password=")) cfg.tls.keystorePassword = a.substring(20);
                    else if (a.startsWith("--tls-reload-sec=")) cfg.tls.reloadIntervalSeconds = Integer.parseInt(a.substring(17));
                    else if (a.startsWith("--log-file=")) cfg.accessLogFile = Path.of(a.substring(11)).toAbsolutePath().normalize().toString();
                }
            }
        }

        if (cfg.hasAnyTlsConfigured() && cfg.httpsPort <= 0 && !explicitHttpsPort) {
            cfg.httpsPort = 8443;
        }

        try {
            HttpdServer server = new HttpdServer(cfg);
            server.start();

            System.out.println("=====================================================================");
            System.out.println("  Euphorix Hybrid HTTP/HTTPS + ESP Server (Java 25 Loom)");
            System.out.println("=====================================================================");
            System.out.println("  Webroot  : " + server.defaultWebroot);
            if (resolvedConfig != null) {
                System.out.println("  Config   : " + resolvedConfig.toAbsolutePath().normalize());
            }
            if (server.getBoundHttpPort() > 0) {
                String redir = (cfg.redirectHttps && server.getBoundHttpsPort() > 0) ? " (301 -> HTTPS)" : "";
                System.out.printf("  HTTP     : http://%s:%d/%s%n", cfg.host, server.getBoundHttpPort(), redir);
            }
            if (server.getBoundHttpsPort() > 0) {
                String tlsMode = !cfg.tls.keystore.isBlank() ? "Keystore" : (!cfg.tls.cert.isBlank() ? "PEM" : "Self-Signed Dev");
                System.out.printf("  HTTPS    : https://%s:%d/ (%s, Hot-Reload alle %ds)%n",
                        cfg.host, server.getBoundHttpsPort(), tlsMode, Math.max(1, cfg.tls.reloadIntervalSeconds));
            }
            System.out.println("  ESP      : " + (cfg.espEnabled ? "aktiv (On-the-Fly + Hot-Reload)" : "deaktiviert"));
            if (!cfg.vhosts.isEmpty()) {
                System.out.println("  VHosts   : " + String.join(", ", cfg.vhosts.keySet()));
            }
            if (!cfg.proxies.isEmpty()) {
                System.out.println("  Proxies  : " + cfg.proxies.size() + " Regel(n)");
            }
            if (!cfg.auth.isEmpty()) {
                System.out.println("  Auth     : " + cfg.auth.size() + " geschützte(r) Bereich(e)");
            }
            if (cfg.rateLimit.enabled) {
                System.out.printf(Locale.US, "  RateLimit: %.1f req/s (Burst %d)%n", cfg.rateLimit.requestsPerSecond, cfg.rateLimit.burst);
            }
            if (!cfg.accessLogFile.isBlank()) {
                System.out.println("  Logfile  : " + cfg.accessLogFile + " (max " + cfg.accessLogMaxMb + " MB x " + cfg.accessLogBackups + ")");
            }
            System.out.println("  Beenden  : Strg+C");
            System.out.println("=====================================================================");

            CountDownLatch latch = new CountDownLatch(1);
            Runtime.getRuntime().addShutdownHook(new Thread(() -> {
                System.out.println("\n[HTTPD] Stoppe Server...");
                server.stop();
                latch.countDown();
            }));
            latch.await();
            return 0;
        } catch (Exception e) {
            System.err.println("[HTTPD] Startfehler: " + e.getMessage());
            return 1;
        }
    }
}
