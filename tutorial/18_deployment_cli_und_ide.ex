-- =============================================================================
-- Euphorix Tutorial - Kapitel 18: CLI, Bytecode-Schutz, Standalone & IDE/LSP
-- Behandelt: --compile, --bind, euphorix-rt, build_standalone.sh, AOT & LSP 3.17
-- Ausführen mit: ./euphorix tutorial/18_deployment_cli_und_ide.ex
-- =============================================================================

include std/io.e as io
include std/filesys.e as fs

puts(1, "=====================================================================\n")
puts(1, "  KAPITEL 18: Deployment, Bytecode-Schutz (.exb), Standalone & IDE\n")
puts(1, "=====================================================================\n\n")

-- -----------------------------------------------------------------------------
-- 1. Live-Demo: AOT-Bytecode kompilieren (--compile) & mit Micro-Runtime starten
-- Schützt geistiges Eigentum (kein Quellcode, kein Compiler im Produktivpaket).
-- -----------------------------------------------------------------------------
puts(1, "--- 1. AOT-Bytecode (.exb) & Micro-Runtime (euphorix-rt) ---\n")
sequence src_file = "/tmp/tutorial_aot_hello.ex"
sequence exb_file = "/tmp/tutorial_aot_hello.exb"

io:write_file(src_file,
    "sequence wer = \"Euphorix Micro-Runtime\"\n" &
    "printf(1, \"  [EXB] Hallo aus vorkompiliertem Bytecode (%s)!\\n\", {wer})\n"
)

integer rc_comp = system_exec(sprintf("./euphorix --compile %s -o %s >/dev/null 2>&1", {src_file, exb_file}), 2)
printf(1, "Kompilierung (--compile): Exit=%d | Bytecode-Größe=%d Bytes\n", {
    rc_comp, fs:file_length(exb_file)
})

-- Ausführung über dedizierte Micro-Runtime (ohne Compiler!)
sequence rt_cmd
if fs:file_exists("./euphorix-rt") then
    rt_cmd = "./euphorix-rt " & exb_file
else
    rt_cmd = "./euphorix " & exb_file
end if
integer rc_run = system_exec(rt_cmd, 2)
printf(1, "Ausführung über Micro-Runtime: Exit=%d\n\n", {rc_run})

fs:delete_file(src_file)
fs:delete_file(exb_file)


-- -----------------------------------------------------------------------------
-- 2. Die 3 Auslieferungs-Stufen im Vergleich (wichtig für Deployment!)
-- -----------------------------------------------------------------------------
puts(1, "--- 2. Auslieferungs-Stufen: --compile vs. --bind vs. Standalone ---\n")
puts(1, "  1) ./euphorix --compile app.ex -o app.exb\n")
puts(1, "     -> Plattformunabhängiger Bytecode; benötigt Java 25 + euphorix-rt.\n")
puts(1, "  2) ./euphorix --bind app.ex -o meine_app\n")
puts(1, "     -> Ausführbare Einzeldatei (Bytecode + Runtime-JAR gebündelt),\n")
puts(1, "        benötigt weiterhin ein installiertes Java 25 auf dem Zielsystem.\n")
puts(1, "  3) ./tools/build_standalone.sh --app app.ex -o meine_app-standalone\n")
puts(1, "     -> Autarkes ~42 MB Single-Binary INKL. eigenem Minimal-JRE (jlink)\n")
puts(1, "        und JDK 25 Project Leyden AOT-Cache – KEIN Java auf dem Ziel nötig!\n\n")


-- -----------------------------------------------------------------------------
-- 3. IDE-Integration (LSP 3.17 für VS Code & Apache NetBeans)
-- Dynamische Indizierung ALLER Ordner in eu_include/ (std/, finanz/, eigene).
-- -----------------------------------------------------------------------------
puts(1, "--- 3. IDE & Language Server Protocol (LSP 3.17) ---\n")
puts(1, "  VS Code Extension bauen & installieren:\n")
puts(1, "    ./tools/install_vscode_ext.sh\n")
puts(1, "  Apache NetBeans LSP einrichten & neues Projekt anlegen:\n")
puts(1, "    ./tools/setup_netbeans_lsp.sh\n")
puts(1, "    ./tools/new_netbeans_project.sh /pfad/mein_projekt\n")
puts(1, "  LSP manuell per Stdio starten (z. B. für Neovim / Helix / Zed):\n")
puts(1, "    ./euphorix --lsp\n")
