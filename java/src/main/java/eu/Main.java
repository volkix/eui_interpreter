package eu;

import eu.Bytecode.Program;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

/**
 * CLI Entry Point & REPL for the Euphorix Virtual Machine (OpenEuphoria syntax) ({@code euphorix}).
 */
public final class Main {

    private static boolean runSource(String src, String filePath, boolean dumpBytecode, boolean benchmarkTime,
                                     boolean profileMode, List<String> cliArgs, List<String> includeDirs, List<String> defines) {
        long t0 = System.nanoTime();
        Compiler compiler = new Compiler(src, filePath);
        for (String dir : includeDirs) {
            compiler.addIncludeDir(dir);
        }
        for (String def : defines) {
            compiler.defineSymbol(def);
        }

        Program prog = new Program();
        prog.cliArgs.addAll(cliArgs);
        if (!compiler.compile(prog)) {
            System.err.println(compiler.errorMessage());
            return false;
        }
        long t1 = System.nanoTime();

        if (dumpBytecode) {
            prog.disassemble(System.out);
        }

        VM vm = new VM();
        if (profileMode) {
            vm.setProfilingEnabled(true);
        }
        boolean ok = vm.execute(prog);
        long t2 = System.nanoTime();

        if (benchmarkTime) {
            double compileMs = (t1 - t0) / 1_000_000.0;
            double execMs = (t2 - t1) / 1_000_000.0;
            double totalMs = (t2 - t0) / 1_000_000.0;
            System.err.printf("[TIME-INTERPRETER] Lexer & Compiler: %.2f ms | VM-Ausführung: %.2f ms | Gesamt: %.2f ms%n",
                    compileMs, execMs, totalMs);
        }

        if (!ok && !vm.error().isEmpty()) {
            System.err.println(vm.error());
        }
        return ok;
    }

    private static boolean runBytecode(Path path, boolean dumpBytecode, boolean benchmarkTime,
                                       boolean profileMode, List<String> cliArgs) {
        long t0 = System.nanoTime();
        Program prog;
        try {
            prog = Program.load(path);
        } catch (IOException e) {
            System.err.println("Fehler beim Laden der Bytecode-Datei: " + e.getMessage());
            return false;
        }
        long t1 = System.nanoTime();
        prog.cliArgs.addAll(cliArgs);

        if (dumpBytecode) {
            prog.disassemble(System.out);
        }

        VM vm = new VM();
        if (profileMode) {
            vm.setProfilingEnabled(true);
        }
        boolean ok = vm.execute(prog);
        long t2 = System.nanoTime();

        if (benchmarkTime) {
            double loadMs = (t1 - t0) / 1_000_000.0;
            double execMs = (t2 - t1) / 1_000_000.0;
            double totalMs = (t2 - t0) / 1_000_000.0;
            System.err.printf("[TIME-BYTECODE] Bytecode-Laden: %.2f ms | VM-Ausführung: %.2f ms | Gesamt: %.2f ms%n",
                    loadMs, execMs, totalMs);
        }

        if (!ok && !vm.error().isEmpty()) {
            System.err.println(vm.error());
        }
        return ok;
    }

    private static boolean compileToBytecode(String src, String srcPath, String outPath,
                                             List<String> includeDirs, List<String> defines, boolean dumpBytecode) {
        Compiler compiler = new Compiler(src, srcPath);
        for (String dir : includeDirs) {
            compiler.addIncludeDir(dir);
        }
        for (String def : defines) {
            compiler.defineSymbol(def);
        }

        Program prog = new Program();
        if (!compiler.compile(prog)) {
            System.err.println(compiler.errorMessage());
            return false;
        }

        if (dumpBytecode) {
            prog.disassemble(System.out);
        }

        Path out = Path.of(outPath);
        try {
            prog.save(out);
            long sz = Files.size(out);
            System.out.printf("[BYTECODE] Kompiliert: %s -> %s (%d Bytes, %d Konstanten, %d Routinen)%n",
                    srcPath, outPath, sz, prog.constants.size(), prog.routines.size());
            return true;
        } catch (IOException e) {
            System.err.println("Fehler beim Speichern der Bytecode-Datei: " + e.getMessage());
            return false;
        }
    }

    private static final String BOUND_PAYLOAD_MARKER = "\n__EUPHORIX_BOUND_PAYLOAD__\n";

    private static boolean bindToExecutable(String src, String srcPath, String outPath,
                                            List<String> includeDirs, List<String> defines) {
        Compiler compiler = new Compiler(src, srcPath);
        for (String dir : includeDirs) {
            compiler.addIncludeDir(dir);
        }
        for (String def : defines) {
            compiler.defineSymbol(def);
        }

        Program prog = new Program();
        if (!compiler.compile(prog)) {
            System.err.println(compiler.errorMessage());
            return false;
        }

        Path out = Path.of(outPath);
        try (java.io.ByteArrayOutputStream baos = new java.io.ByteArrayOutputStream()) {
            prog.save(baos);
            byte[] bytecode = baos.toByteArray();

            String stub = """
                #!/bin/sh
                # Euphorix Bound Executable Stub (Self-Executing Bytecode)
                SELF="$0"
                if command -v euphorix-rt >/dev/null 2>&1; then
                    exec euphorix-rt --run-bound "$SELF" "$@"
                elif command -v runtime >/dev/null 2>&1; then
                    exec runtime --run-bound "$SELF" "$@"
                elif command -v euphorix >/dev/null 2>&1; then
                    exec euphorix --run-bound "$SELF" "$@"
                fi
                DIR="$(cd "$(dirname "$0")" && pwd)"
                if [ -x "$DIR/euphorix-rt" ]; then
                    exec "$DIR/euphorix-rt" --run-bound "$SELF" "$@"
                elif [ -f "$DIR/runtime.jar" ]; then
                    exec java -jar "$DIR/runtime.jar" --run-bound "$SELF" "$@"
                elif [ -f "$DIR/euphorix-rt.jar" ]; then
                    exec java -jar "$DIR/euphorix-rt.jar" --run-bound "$SELF" "$@"
                elif [ -x "$DIR/euphorix" ]; then
                    exec "$DIR/euphorix" --run-bound "$SELF" "$@"
                elif [ -f "$DIR/euphorix.jar" ]; then
                    exec java -jar "$DIR/euphorix.jar" --run-bound "$SELF" "$@"
                elif [ -f "$HOME/.cache/euphorix/java25-runtime/runtime.jar" ]; then
                    exec java -jar "$HOME/.cache/euphorix/java25-runtime/runtime.jar" --run-bound "$SELF" "$@"
                elif [ -f "$HOME/.cache/euphorix/java25-runtime/euphorix.jar" ]; then
                    exec java -jar "$HOME/.cache/euphorix/java25-runtime/euphorix.jar" --run-bound "$SELF" "$@"
                elif [ -x "/home/volkix/prj/intpret/euphorix-rt" ]; then
                    exec "/home/volkix/prj/intpret/euphorix-rt" --run-bound "$SELF" "$@"
                elif [ -x "/home/volkix/prj/intpret/euphorix" ]; then
                    exec "/home/volkix/prj/intpret/euphorix" --run-bound "$SELF" "$@"
                fi
                echo "Fehler: Euphorix-Laufzeitumgebung ('euphorix-rt', 'runtime.jar' oder 'euphorix') nicht im Pfad gefunden!" >&2
                exit 127
                __EUPHORIX_BOUND_PAYLOAD__
                """;

            try (java.io.FileOutputStream fos = new java.io.FileOutputStream(out.toFile())) {
                fos.write(stub.getBytes(StandardCharsets.UTF_8));
                fos.write(bytecode);
            }
            out.toFile().setExecutable(true, false);
            long sz = Files.size(out);
            System.out.printf("[BIND] Ausführbare Binärdatei erstellt: %s (%d Bytes)%n", outPath, sz);
            return true;
        } catch (IOException e) {
            System.err.println("Fehler beim Erstellen der gebundenen Binärdatei: " + e.getMessage());
            return false;
        }
    }

    private static boolean runBoundExecutable(String boundFile, boolean dumpBytecode, boolean benchmarkTime, List<String> cliArgs) {
        Path p = Path.of(boundFile);
        if (!Files.isRegularFile(p)) {
            System.err.println("Fehler: Gebundene Datei nicht gefunden: " + boundFile);
            return false;
        }
        long t0 = System.nanoTime();
        byte[] markerBytes = BOUND_PAYLOAD_MARKER.getBytes(StandardCharsets.UTF_8);
        try {
            byte[] all = Files.readAllBytes(p);
            int offset = -1;
            for (int i = 0; i <= all.length - markerBytes.length; i++) {
                boolean match = true;
                for (int j = 0; j < markerBytes.length; j++) {
                    if (all[i + j] != markerBytes[j]) {
                        match = false;
                        break;
                    }
                }
                if (match) {
                    offset = i + markerBytes.length;
                    break;
                }
            }
            if (offset < 0) {
                System.err.println("Fehler: Kein Euphorix-Bytecode-Payload in '" + boundFile + "' gefunden.");
                return false;
            }

            java.io.ByteArrayInputStream bais = new java.io.ByteArrayInputStream(all, offset, all.length - offset);
            Program prog = Program.load(bais);
            long t1 = System.nanoTime();
            prog.cliArgs.addAll(cliArgs);

            if (dumpBytecode) {
                prog.disassemble(System.out);
            }

            VM vm = new VM();
            boolean ok = vm.execute(prog);
            long t2 = System.nanoTime();

            if (benchmarkTime) {
                double loadMs = (t1 - t0) / 1_000_000.0;
                double execMs = (t2 - t1) / 1_000_000.0;
                double totalMs = (t2 - t0) / 1_000_000.0;
                System.err.printf("[TIME-BOUND] Payload-Load: %.2f ms | VM-Ausführung: %.2f ms | Gesamt: %.2f ms%n",
                        loadMs, execMs, totalMs);
            }

            if (!ok && !vm.error().isEmpty()) {
                System.err.println(vm.error());
            }
            return ok;
        } catch (IOException e) {
            System.err.println("Fehler beim Ausführen der gebundenen Datei: " + e.getMessage());
            return false;
        }
    }

    private static void runRepl(boolean dumpBytecode, List<String> includeDirs, List<String> defines) {
        System.out.println("Euphorix 1.2.1 (Java 25 VM für OpenEuphoria-Syntax)");
        System.out.println("Tippe Euphoria-Anweisungen ein (oder 'exit' zum Beenden):");

        try (BufferedReader reader = new BufferedReader(new InputStreamReader(System.in, StandardCharsets.UTF_8))) {
            for (;;) {
                System.out.print("euphorix> ");
                System.out.flush();
                String line = reader.readLine();
                if (line == null) {
                    System.out.println();
                    break;
                }
                if (line.equals("exit") || line.equals("quit")) {
                    break;
                }
                if (line.isBlank()) continue;

                runSource(line, "<repl>", dumpBytecode, false, false, List.of("euphorix", "<repl>"), includeDirs, defines);
            }
        } catch (IOException ignored) {}
    }

    public static void main(String[] args) {
        boolean dumpBytecode = false;
        boolean watchMode = false;
        boolean compileMode = false;
        boolean bindMode = false;
        boolean benchmarkTime = false;
        String runBoundFile = null;
        String outFile = null;
        String filename = null;
        String evalCode = null;
        boolean profileMode = false;
        List<String> includeDirs = new ArrayList<>();
        List<String> defines = new ArrayList<>();
        List<String> scriptArgs = new ArrayList<>();

        String selfExe = System.getProperty("eui.bin");
        if (selfExe == null || selfExe.isBlank()) {
            try {
                var cs = Main.class.getProtectionDomain().getCodeSource();
                if (cs != null && cs.getLocation() != null) {
                    Path jarDir = Path.of(cs.getLocation().toURI()).getParent();
                    if (jarDir != null) {
                        if (Files.exists(jarDir.resolve("euphorix"))) {
                            selfExe = jarDir.resolve("euphorix").toAbsolutePath().toString();
                        } else if (Files.exists(jarDir.resolve("eui-java"))) {
                            selfExe = jarDir.resolve("eui-java").toAbsolutePath().toString();
                        }
                    }
                }
            } catch (Exception ignored) {}
            if (selfExe == null || selfExe.isBlank()) {
                if (Files.exists(Path.of("euphorix"))) {
                    selfExe = "./euphorix";
                } else if (Files.exists(Path.of("eui-java"))) {
                    selfExe = "./eui-java";
                } else {
                    selfExe = "euphorix";
                }
            }
        }
        scriptArgs.add(selfExe);

        String euinc = System.getenv("EUPHORIX_INC");
        if (euinc == null || euinc.isBlank()) {
            euinc = System.getenv("EUINC");
        }
        if (euinc != null && !euinc.isBlank()) {
            for (String p : euinc.split(java.util.regex.Pattern.quote(java.io.File.pathSeparator))) {
                if (!p.isBlank()) includeDirs.add(p.trim());
            }
        }

        for (int i = 0; i < args.length; i++) {
            String arg = args[i];
            if (arg.equals("-batch") || arg.equals("--batch")) {
                continue;
            } else if (arg.equals("-w") || arg.equals("--watch")) {
                watchMode = true;
                continue;
            } else if (arg.equals("-t") || arg.equals("--time")) {
                benchmarkTime = true;
                continue;
            } else if (arg.equals("--profile") || arg.equals("-profile")) {
                profileMode = true;
                continue;
            } else if (arg.equals("--test") || arg.equals("-test")) {
                String[] subArgs = java.util.Arrays.copyOfRange(args, i + 1, args.length);
                int code = runTestRunner(subArgs, selfExe, includeDirs, defines);
                System.exit(code);
            } else if (arg.equals("-b") || arg.equals("--compile")) {
                compileMode = true;
                continue;
            } else if (arg.equals("--bind")) {
                bindMode = true;
                continue;
            } else if (arg.equals("--run-bound") && i + 1 < args.length) {
                runBoundFile = args[++i];
                continue;
            } else if (arg.equals("-o") && i + 1 < args.length) {
                outFile = args[++i];
                continue;
            } else if (arg.startsWith("-o=")) {
                outFile = arg.substring(3);
                continue;
            } else if (arg.equals("-v") || arg.equals("--version")) {
                System.out.println("Euphorix 1.2.1 (Java 25 VM / OpenEuphoria 4.x Syntax)");
                System.exit(0);
            } else if (arg.equals("--lsp") || arg.equals("-lsp")) {
                LspServer.runStdio();
                System.exit(0);
            } else if (arg.equals("--serve") || arg.equals("--httpd")) {
                String[] subArgs = java.util.Arrays.copyOfRange(args, i + 1, args.length);
                int code = HttpdServer.runCli(subArgs, includeDirs);
                System.exit(code);
            } else if (arg.equals("--crud-gen") || arg.equals("--generate-crud")) {
                String[] subArgs = java.util.Arrays.copyOfRange(args, i + 1, args.length);
                int code = CrudGenerator.runCli(subArgs);
                System.exit(code);
            } else if (arg.equals("--disasm") || arg.equals("-disasm")) {
                dumpBytecode = true;
            } else if (arg.equals("-e") && i + 1 < args.length) {
                evalCode = args[++i];
            } else if (arg.equals("-c") && i + 1 < args.length) {
                loadCfgFile(args[++i], includeDirs, defines);
            } else if (arg.startsWith("-c=")) {
                loadCfgFile(arg.substring(3), includeDirs, defines);
            } else if ((arg.equals("-i") || arg.equals("-I")) && i + 1 < args.length) {
                includeDirs.add(args[++i]);
            } else if (arg.startsWith("-i=") || arg.startsWith("-I=")) {
                includeDirs.add(arg.substring(3));
            } else if (arg.startsWith("-d=") || arg.startsWith("-D=")) {
                defines.add(arg.substring(3));
            } else if ((arg.equals("-d") || arg.equals("-D")) && i + 1 < args.length) {
                defines.add(args[++i]);
            } else if ((arg.startsWith("-D") || arg.startsWith("-d")) && arg.length() > 2) {
                defines.add(arg.substring(2));
            } else if (arg.equals("-h") || arg.equals("--help")) {
                System.out.println("Verwendung: euphorix [Optionen] [datei.ex|.exb [args...]]");
                System.out.println("            euphorix                      (startet interaktive REPL)");
                System.out.println("Optionen:");
                System.out.println("  -b, --compile             Kompiliert Euphoria-Quellcode (.ex) in Standalone-Bytecode (.exb)");
                System.out.println("  --bind                    Bündelt Bytecode + Shell-Stub in direkt ausführbare Datei (ohne JRE; benötigt euphorix-rt/Java 25)");
                System.out.println("  --run-bound <bin>         Führt ein gebundenes Binär-Executable direkt aus");
                System.out.println("  -o <datei>                Ausgabedateiname für --compile oder --bind");
                System.out.println("  -t, --time                Misst Parse/Compile- vs. VM-Ausführungszeit (Benchmark)");
                System.out.println("  --profile                 Aktiviert den VM-Profiler (Aufrufzahlen & Laufzeiten pro Routine)");
                System.out.println("  --test [pfade...]         Führt Tests parallel per Virtual Threads aus (--test --help für Details)");
                System.out.println("  --disasm                  Gibt Bytecode-Instruktionen disassembliert im Klartext aus");
                System.out.println("  --lsp                     Startet den Language Server Protocol (LSP) Dienst (für NetBeans/VSCode)");
                System.out.println("  --serve, --httpd [...]    Startet den Hybrid HTTP/HTTPS- & ESP-Webserver (--serve --help für Details)");
                System.out.println("  --crud-gen <schema>       Generiert eine kaskadierende CRUD-Webanwendung (--crud-gen --help für Details)");
                System.out.println("  -w, --watch               Auto-Reload bei Änderungen der Quelldateien");
                System.out.println("  -i, -I <dir>              Fügt ein Verzeichnis zu den Include-Pfaden hinzu");
                System.out.println("  -D, -d <TAG>              Definiert ein Präprozessor-Symbol (ifdef)");
                System.out.println("  -c <eu.cfg>               Lädt Include-Pfade (-i) & Defines (-D) aus einer Konfigurationsdatei");
                System.out.println("  -e \"code\"                 Führt einen Euphoria-Code-Schnipsel direkt aus");
                System.out.println("  -batch, --batch           OpenEuphoria-Kompatibilitätsflag (Batch-Modus)");
                System.out.println("  -v, --version             Zeigt die Euphorix-Version an");
                System.out.println("  -h, --help                Zeigt diese Hilfe an");
                System.out.println("Umgebungsvariablen: EUPHORIX_INC / EUINC, EUPHORIX_NO_AOT=1, EUPHORIX_INSECURE_TLS=1");
                System.exit(0);
            } else if (filename == null) {
                filename = arg;
                scriptArgs.add(filename);
            } else {
                scriptArgs.add(arg);
            }
        }

        if (runBoundFile != null) {
            boolean ok = runBoundExecutable(runBoundFile, dumpBytecode, benchmarkTime, scriptArgs);
            System.exit(ok ? 0 : 1);
        }

        if (evalCode != null) {
            scriptArgs.add("-e");
            boolean ok = runSource(evalCode, "<eval>", dumpBytecode, benchmarkTime, profileMode, scriptArgs, includeDirs, defines);
            System.exit(ok ? 0 : 1);
        }

        if (filename == null) {
            runRepl(dumpBytecode, includeDirs, defines);
            System.exit(0);
        }

        Path path = Path.of(filename);
        if (!Files.isRegularFile(path)) {
            System.err.printf("Fehler: Datei '%s' konnte nicht geöffnet werden.%n", filename);
            System.exit(1);
        }

        // 1. Direct bytecode execution (.exb or MAGIC file)
        if (!compileMode && !bindMode && (filename.toLowerCase().endsWith(".exb") || Program.isBytecodeFile(path))) {
            boolean ok = runBytecode(path, dumpBytecode, benchmarkTime, profileMode, scriptArgs);
            System.exit(ok ? 0 : 1);
        }

        String source;
        try {
            try {
                source = Files.readString(path, StandardCharsets.UTF_8);
            } catch (java.nio.charset.MalformedInputException mie) {
                source = Files.readString(path, StandardCharsets.ISO_8859_1);
            }
        } catch (IOException e) {
            System.err.printf("Fehler: Datei '%s' konnte nicht geöffnet werden.%n", filename);
            System.exit(1);
            return;
        }

        // 2. Compile-only mode (Save to .exb)
        if (compileMode) {
            String targetOut = outFile;
            if (targetOut == null || targetOut.isBlank()) {
                int dotIdx = filename.lastIndexOf('.');
                targetOut = (dotIdx > 0 ? filename.substring(0, dotIdx) : filename) + ".exb";
            }
            boolean ok = compileToBytecode(source, filename, targetOut, includeDirs, defines, dumpBytecode);
            System.exit(ok ? 0 : 1);
        }

        // 3. Bind mode (Create executable binary with attached payload)
        if (bindMode) {
            String targetOut = outFile;
            if (targetOut == null || targetOut.isBlank()) {
                int dotIdx = filename.lastIndexOf('.');
                targetOut = (dotIdx > 0 ? filename.substring(0, dotIdx) : filename);
            }
            boolean ok = bindToExecutable(source, filename, targetOut, includeDirs, defines);
            System.exit(ok ? 0 : 1);
        }

        // 4. Normal run
        if (watchMode) {
            runWatchLoop(filename, dumpBytecode, scriptArgs, includeDirs, defines);
            System.exit(0);
        }

        boolean ok = runSource(source, filename, dumpBytecode, benchmarkTime, profileMode, scriptArgs, includeDirs, defines);
        System.exit(ok ? 0 : 1);
    }

    private static void runWatchLoop(String filename, boolean dumpBytecode,
                                     List<String> scriptArgs, List<String> includeDirs, List<String> defines) {
        Path scriptPath = Path.of(filename).toAbsolutePath();
        Path watchDir = scriptPath.getParent();
        if (watchDir == null) watchDir = Path.of(".");

        System.out.println("[WATCH] Beobachte '" + filename + "' und Verzeichnis '" + watchDir + "' auf Änderungen...");
        System.out.println("[WATCH] Drücke Strg+C zum Beenden.");

        final Path finalWatchDir = watchDir;
        java.util.concurrent.atomic.AtomicReference<Thread> currentWorker = new java.util.concurrent.atomic.AtomicReference<>();
        java.util.concurrent.atomic.AtomicBoolean running = new java.util.concurrent.atomic.AtomicBoolean(true);

        Runtime.getRuntime().addShutdownHook(new Thread(() -> {
            running.set(false);
            Thread t = currentWorker.get();
            if (t != null) t.interrupt();
        }));

        java.util.function.Consumer<String> starter = (reason) -> {
            Thread old = currentWorker.getAndSet(null);
            if (old != null) {
                old.interrupt();
                try { old.join(1000); } catch (InterruptedException ignored) {}
            }
            if (reason != null) {
                System.out.println("\n[WATCH] " + reason + " -> Starte Anwendung neu...");
            }
            Thread worker = Thread.ofVirtual().name("watch-worker").start(() -> {
                try {
                    String source;
                    try {
                        source = Files.readString(scriptPath, StandardCharsets.UTF_8);
                    } catch (java.nio.charset.MalformedInputException mie) {
                        source = Files.readString(scriptPath, StandardCharsets.ISO_8859_1);
                    }
                    runSource(source, filename, dumpBytecode, false, false, scriptArgs, includeDirs, defines);
                } catch (Exception e) {
                    System.err.println("[WATCH] Ausführungsfehler: " + e.getMessage());
                }
            });
            currentWorker.set(worker);
        };

        starter.accept(null);

        java.util.Map<Path, Long> lastModified = getDirectorySnapshots(finalWatchDir);

        while (running.get()) {
            try {
                Thread.sleep(600);
            } catch (InterruptedException e) {
                break;
            }

            java.util.Map<Path, Long> current = getDirectorySnapshots(finalWatchDir);
            String changedFile = null;

            for (var entry : current.entrySet()) {
                Long oldTs = lastModified.get(entry.getKey());
                if (oldTs == null || !oldTs.equals(entry.getValue())) {
                    changedFile = entry.getKey().getFileName().toString();
                    break;
                }
            }
            if (changedFile == null) {
                for (var oldKey : lastModified.keySet()) {
                    if (!current.containsKey(oldKey)) {
                        changedFile = oldKey.getFileName().toString() + " (gelöscht)";
                        break;
                    }
                }
            }

            if (changedFile != null) {
                lastModified = current;
                starter.accept("Änderung erkannt in '" + changedFile + "'");
            }
        }
    }

    private static java.util.Map<Path, Long> getDirectorySnapshots(Path dir) {
        java.util.Map<Path, Long> map = new java.util.HashMap<>();
        try {
            Files.walkFileTree(dir, java.util.Set.of(), 3, new java.nio.file.SimpleFileVisitor<Path>() {
                @Override
                public java.nio.file.FileVisitResult visitFile(Path file, java.nio.file.attribute.BasicFileAttributes attrs) {
                    String name = file.getFileName().toString().toLowerCase();
                    if (name.endsWith(".ex") || name.endsWith(".e") || name.endsWith(".html") || name.endsWith(".css") || name.endsWith(".js")) {
                        map.put(file, attrs.lastModifiedTime().toMillis());
                    }
                    return java.nio.file.FileVisitResult.CONTINUE;
                }

                @Override
                public java.nio.file.FileVisitResult visitFileFailed(Path file, IOException exc) {
                    return java.nio.file.FileVisitResult.SKIP_SUBTREE;
                }
            });
        } catch (Exception ignored) {}
        return map;
    }

    private static void loadCfgFile(String pathStr, List<String> includeDirs, List<String> defines) {
        Path p = Path.of(pathStr);
        if (!Files.exists(p)) return;
        try {
            for (String line : Files.readAllLines(p)) {
                line = line.trim();
                if (line.isEmpty() || line.startsWith("--")) continue;
                String[] tokens = line.split("\\s+");
                for (int i = 0; i < tokens.length; i++) {
                    String t = tokens[i];
                    if ((t.equals("-d") || t.equals("-D")) && i + 1 < tokens.length) {
                        defines.add(tokens[++i]);
                    } else if (t.startsWith("-d=") || t.startsWith("-D=")) {
                        defines.add(t.substring(3));
                    } else if ((t.startsWith("-D") || t.startsWith("-d")) && t.length() > 2) {
                        defines.add(t.substring(2));
                    } else if ((t.equals("-i") || t.equals("-I")) && i + 1 < tokens.length) {
                        includeDirs.add(tokens[++i]);
                    } else if (t.startsWith("-i=") || t.startsWith("-I=")) {
                        includeDirs.add(t.substring(3));
                    }
                }
            }
        } catch (IOException ignored) {}
    }

    // =========================================================================
    // Built-in Parallel Test Runner (--test)
    // =========================================================================

    private record TestResult(String name, boolean passed, int exitCode, long durationMs, String output) {}

    private static int runTestRunner(String[] subArgs, String selfExe, List<String> includeDirs, List<String> defines) {
        int maxJobs = Math.max(2, Runtime.getRuntime().availableProcessors());
        int timeoutSec = 90;
        String junitPath = null;
        boolean verbose = false;
        List<String> targets = new ArrayList<>();

        for (int i = 0; i < subArgs.length; i++) {
            String a = subArgs[i];
            if ((a.equals("-j") || a.equals("--jobs")) && i + 1 < subArgs.length) {
                try { maxJobs = Math.max(1, Integer.parseInt(subArgs[++i])); } catch (NumberFormatException ignored) {}
            } else if (a.equals("--timeout") && i + 1 < subArgs.length) {
                try { timeoutSec = Math.max(5, Integer.parseInt(subArgs[++i])); } catch (NumberFormatException ignored) {}
            } else if (a.equals("--junit") && i + 1 < subArgs.length) {
                junitPath = subArgs[++i];
            } else if (a.equals("-v") || a.equals("--verbose")) {
                verbose = true;
            } else if (a.equals("-h") || a.equals("--help")) {
                System.out.println("Verwendung: euphorix --test [optionen] [dateien_oder_verzeichnisse...]");
                System.out.println("Optionen:");
                System.out.println("  -j, --jobs <N>      Anzahl paralleler Test-Worker (Standard: CPU-Kerne)");
                System.out.println("  --timeout <sek>     Timeout pro Testdatei in Sekunden (Standard: 90)");
                System.out.println("  --junit <datei>     Schreibt Ergebnisse zusätzlich im JUnit-XML-Format");
                System.out.println("  -v, --verbose       Zeigt Ausgabe auch für bestandene Tests");
                return 0;
            } else {
                targets.add(a);
            }
        }

        if (targets.isEmpty()) {
            targets.add("tests");
        }

        List<Path> testFiles = new ArrayList<>();
        for (String t : targets) {
            Path p = Path.of(t);
            if (Files.isRegularFile(p)) {
                testFiles.add(p);
            } else if (Files.isDirectory(p)) {
                try (var stream = Files.list(p)) {
                    stream.filter(Files::isRegularFile)
                          .filter(f -> {
                              String n = f.getFileName().toString();
                              return n.startsWith("t_") && (n.endsWith(".e") || n.endsWith(".ex"));
                          })
                          .sorted()
                          .forEach(testFiles::add);
                } catch (IOException e) {
                    System.err.println("[TEST] Konnte Verzeichnis nicht lesen: " + t + " (" + e.getMessage() + ")");
                }
            } else {
                System.err.println("[TEST] Pfad nicht gefunden: " + t);
                return 1;
            }
        }

        if (testFiles.isEmpty()) {
            System.err.println("[TEST] Keine Testdateien gefunden.");
            return 1;
        }

        // Build subprocess launcher command
        String javaBin = Path.of(System.getProperty("java.home"), "bin", "java").toString();
        String jarPath = null;
        try {
            var cs = Main.class.getProtectionDomain().getCodeSource();
            if (cs != null && cs.getLocation() != null) {
                Path loc = Path.of(cs.getLocation().toURI());
                if (Files.isRegularFile(loc) && loc.toString().endsWith(".jar")) {
                    jarPath = loc.toAbsolutePath().toString();
                }
            }
        } catch (Exception ignored) {}

        final String finalJarPath = jarPath;
        final int finalTimeout = timeoutSec;
        final boolean finalVerbose = verbose;
        final java.util.concurrent.Semaphore sem = new java.util.concurrent.Semaphore(maxJobs);
        final TestResult[] results = new TestResult[testFiles.size()];
        long suiteStart = System.nanoTime();

        System.out.printf("=== Euphorix Parallel Test Runner (%d Tests, max %d parallel) ===%n",
                testFiles.size(), Math.min(maxJobs, testFiles.size()));

        try (var exec = java.util.concurrent.Executors.newVirtualThreadPerTaskExecutor()) {
            List<java.util.concurrent.Future<?>> futures = new ArrayList<>();
            for (int idx = 0; idx < testFiles.size(); idx++) {
                final int i = idx;
                final Path tf = testFiles.get(idx);
                futures.add(exec.submit(() -> {
                    try {
                        sem.acquire();
                        long t0 = System.nanoTime();
                        List<String> cmd = new ArrayList<>();
                        if (finalJarPath != null) {
                            cmd.add(javaBin);
                            cmd.add("--enable-native-access=ALL-UNNAMED");
                            cmd.add("-Dfile.encoding=UTF-8");
                            cmd.add("-jar");
                            cmd.add(finalJarPath);
                        } else {
                            cmd.add(selfExe);
                        }
                        for (String inc : includeDirs) {
                            cmd.add("-i");
                            cmd.add(inc);
                        }
                        for (String def : defines) {
                            cmd.add("-D");
                            cmd.add(def);
                        }
                        cmd.add(tf.toString());

                        ProcessBuilder pb = new ProcessBuilder(cmd);
                        pb.redirectErrorStream(true);
                        Process proc = pb.start();
                        String out = new String(proc.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
                        boolean finished = proc.waitFor(finalTimeout, java.util.concurrent.TimeUnit.SECONDS);
                        int rc;
                        if (!finished) {
                            proc.destroyForcibly();
                            rc = 124;
                            out = out + "\n[TIMEOUT nach " + finalTimeout + "s]";
                        } else {
                            rc = proc.exitValue();
                        }
                        long durMs = (System.nanoTime() - t0) / 1_000_000L;
                        boolean pass = (rc == 0);
                        results[i] = new TestResult(tf.toString(), pass, rc, durMs, out);
                        synchronized (System.out) {
                            System.out.printf("  [%s] %-42s (%5d ms)%n", pass ? "PASS" : "FAIL", tf.toString(), durMs);
                            if (!pass || finalVerbose) {
                                for (String line : out.split("\r?\n")) {
                                    if (!line.isEmpty()) System.out.println("         " + line);
                                }
                            }
                        }
                    } catch (Exception e) {
                        results[i] = new TestResult(tf.toString(), false, -1, 0, e.toString());
                    } finally {
                        sem.release();
                    }
                }));
            }
            for (var f : futures) {
                try { f.get(); } catch (Exception ignored) {}
            }
        }

        long suiteMs = (System.nanoTime() - suiteStart) / 1_000_000L;
        int passed = 0;
        int failed = 0;
        for (TestResult r : results) {
            if (r != null && r.passed()) passed++;
            else failed++;
        }

        System.out.println("------------------------------------------------------------------");
        System.out.printf("Ergebnis: %d bestanden, %d fehlgeschlagen, %d gesamt (%.2f s)%n",
                passed, failed, results.length, suiteMs / 1000.0);

        if (junitPath != null && !junitPath.isBlank()) {
            writeJUnitXml(Path.of(junitPath), results, suiteMs);
            System.out.println("[TEST] JUnit-XML geschrieben: " + junitPath);
        }

        return failed == 0 ? 0 : 1;
    }

    private static void writeJUnitXml(Path outPath, TestResult[] results, long suiteMs) {
        int failures = 0;
        for (TestResult r : results) if (r == null || !r.passed()) failures++;
        StringBuilder sb = new StringBuilder();
        sb.append("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n");
        sb.append(String.format(java.util.Locale.ROOT,
                "<testsuite name=\"Euphorix\" tests=\"%d\" failures=\"%d\" time=\"%.3f\">\n",
                results.length, failures, suiteMs / 1000.0));
        for (TestResult r : results) {
            if (r == null) continue;
            String name = escapeXmlAttr(r.name());
            sb.append(String.format(java.util.Locale.ROOT,
                    "  <testcase name=\"%s\" time=\"%.3f\"", name, r.durationMs() / 1000.0));
            if (r.passed()) {
                sb.append("/>\n");
            } else {
                sb.append(">\n    <failure message=\"Exit code ").append(r.exitCode()).append("\">")
                  .append(escapeXmlAttr(r.output()))
                  .append("</failure>\n  </testcase>\n");
            }
        }
        sb.append("</testsuite>\n");
        try {
            if (outPath.getParent() != null) Files.createDirectories(outPath.getParent());
            Files.writeString(outPath, sb.toString(), StandardCharsets.UTF_8);
        } catch (IOException e) {
            System.err.println("[TEST] Fehler beim Schreiben von JUnit-XML: " + e.getMessage());
        }
    }

    private static String escapeXmlAttr(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;")
                .replace("'", "&apos;");
    }
}
