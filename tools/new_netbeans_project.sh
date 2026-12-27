#!/usr/bin/env bash
# ==============================================================================
# Euphorix NetBeans Project Generator (Ant Free-Form Project)
# ==============================================================================
# Erzeugt ein fertiges Apache-NetBeans-Projekt für Euphorix (OpenEuphoria),
# sodass Projekte direkt über File -> Open Project geöffnet und per
#   - F6         : Hauptprogramm (src/main.ex) starten
#   - Shift + F6 : Aktuell geöffnete .ex/.e-Datei direkt starten
#   - F9         : Aktuelle Datei zu Bytecode (.exb) kompilieren
#   - Alt + F6   : Parallele Test-Suite (tests/) ausführen
# bedient werden können.
#
# Verwendung:
#   ./tools/new_netbeans_project.sh <projektname> [zielverzeichnis]
# ==============================================================================
set -e

if [ $# -lt 1 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    echo "Verwendung: $0 <projektname> [zielverzeichnis]"
    echo "Beispiel  : $0 mein_app ~/prj/mein_app"
    exit 0
fi

EUPHORIX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EUPHORIX_BIN="$EUPHORIX_DIR/euphorix"
PROJ_NAME="$1"
TARGET_DIR="${2:-$PWD/$PROJ_NAME}"

if [ -e "$TARGET_DIR" ]; then
    echo "Fehler: Zielverzeichnis existiert bereits: $TARGET_DIR" >&2
    exit 1
fi

mkdir -p "$TARGET_DIR/nbproject" "$TARGET_DIR/src" "$TARGET_DIR/tests"

# 1. build.xml (Ant-Targets für NetBeans F6 / Shift+F6 / F9 / Alt+F6)
cat <<EOF > "$TARGET_DIR/build.xml"
<?xml version="1.0" encoding="UTF-8"?>
<project name="$PROJ_NAME" default="run" basedir=".">
    <description>Apache NetBeans Integration für Euphorix-Projekt '$PROJ_NAME'</description>

    <property name="euphorix.bin" value="$EUPHORIX_BIN"/>

    <!-- F6: Hauptprogramm ausführen -->
    <target name="run" description="Startet src/main.ex mit Euphorix">
        <exec executable="\${euphorix.bin}" failonerror="true">
            <arg file="\${basedir}/src/main.ex"/>
        </exec>
    </target>

    <!-- Shift + F6: aktuell markierte .ex/.e-Datei ausführen -->
    <target name="run-single" description="Führt die aktuell ausgewählte Euphoria-Datei aus">
        <fail unless="file" message="Keine Datei ausgewählt! Bitte eine .ex- oder .e-Datei in src/ markieren."/>
        <exec executable="\${euphorix.bin}" failonerror="true">
            <arg file="\${basedir}/src/\${file}"/>
        </exec>
    </target>

    <!-- F9: aktuell markierte Datei zu Bytecode (.exb) kompilieren -->
    <target name="compile-single" description="Kompiliert die aktuelle Datei zu Bytecode (.exb)">
        <fail unless="file" message="Keine Datei ausgewählt! Bitte eine .ex- oder .e-Datei in src/ markieren."/>
        <exec executable="\${euphorix.bin}" failonerror="true">
            <arg value="--compile"/>
            <arg file="\${basedir}/src/\${file}"/>
        </exec>
    </target>

    <!-- Alt + F6: Test-Suite in tests/ ausführen -->
    <target name="test" description="Führt alle Tests in tests/ parallel aus">
        <exec executable="\${euphorix.bin}" failonerror="true">
            <arg value="--test"/>
            <arg file="\${basedir}/tests"/>
        </exec>
    </target>

    <!-- Optional: Hauptprogramm zu Bytecode (.exb) kompilieren (F11 / Build) -->
    <target name="build" description="Kompiliert src/main.ex nach build/main.exb">
        <mkdir dir="\${basedir}/build"/>
        <exec executable="\${euphorix.bin}" failonerror="true">
            <arg value="--compile"/>
            <arg file="\${basedir}/src/main.ex"/>
            <arg value="-o"/>
            <arg file="\${basedir}/build/main.exb"/>
        </exec>
    </target>

    <!-- Clean -->
    <target name="clean" description="Entfernt build/-Artefakte">
        <delete dir="\${basedir}/build"/>
    </target>
</project>
EOF

# 2. nbproject/project.xml (NetBeans Free-Form Project Descriptor)
cat <<EOF > "$TARGET_DIR/nbproject/project.xml"
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://www.netbeans.org/ns/project/1">
    <type>org.netbeans.modules.ant.freeform</type>
    <configuration>
        <general-data xmlns="http://www.netbeans.org/ns/freeform-project/1">
            <name>$PROJ_NAME</name>
            <folders>
                <source-folder>
                    <label>Quellcode (src)</label>
                    <location>src</location>
                </source-folder>
                <source-folder>
                    <label>Tests (tests)</label>
                    <location>tests</location>
                </source-folder>
            </folders>
            <ide-actions>
                <action name="build">
                    <target>build</target>
                </action>
                <action name="clean">
                    <target>clean</target>
                </action>
                <action name="run">
                    <target>run</target>
                </action>
                <action name="test">
                    <target>test</target>
                </action>
                <action name="run.single">
                    <target>run-single</target>
                    <context>
                        <property>file</property>
                        <folder>src</folder>
                        <pattern>\.(ex|e)$</pattern>
                        <format>relative-path</format>
                        <arity>
                            <one-file-only/>
                        </arity>
                    </context>
                </action>
                <action name="compile.single">
                    <target>compile-single</target>
                    <context>
                        <property>file</property>
                        <folder>src</folder>
                        <pattern>\.(ex|e)$</pattern>
                        <format>relative-path</format>
                        <arity>
                            <one-file-only/>
                        </arity>
                    </context>
                </action>
            </ide-actions>
            <view>
                <items>
                    <source-folder style="tree">
                        <label>Quellcode (src)</label>
                        <location>src</location>
                    </source-folder>
                    <source-folder style="tree">
                        <label>Tests (tests)</label>
                        <location>tests</location>
                    </source-folder>
                    <source-file>
                        <location>build.xml</location>
                    </source-file>
                </items>
                <context-menu>
                    <ide-action name="run"/>
                    <ide-action name="build"/>
                    <ide-action name="clean"/>
                    <ide-action name="test"/>
                </context-menu>
            </view>
        </general-data>
    </configuration>
</project>
EOF

# 3. Starter-Programm src/main.ex
cat <<EOF > "$TARGET_DIR/src/main.ex"
-- =============================================================================
-- $PROJ_NAME – Euphorix Hauptprogramm
-- Start in NetBeans: F6 (Projekt) oder Shift + F6 (aktuelle Datei)
-- =============================================================================

include std/io.e as io

function begruessung(sequence name)
    return "Hallo aus Euphorix-Projekt '" & name & "'!"
end function

puts(io:SCREEN, begruessung("$PROJ_NAME") & "\n")
EOF

# 4. Starter-Test tests/t_main.e
cat <<EOF > "$TARGET_DIR/tests/t_main.e"
-- =============================================================================
-- $PROJ_NAME – Unit-Tests (Alt + F6 in NetBeans)
-- =============================================================================

include std/unittest.e

test_equal("Basis-Rechnung", 42, 6 * 7)
test_equal("Sequenz-Länge", 8, length("Euphorix"))

test_report()
EOF

echo "✓ Euphorix NetBeans-Projekt erfolgreich erstellt: $TARGET_DIR"
echo "  ├── build.xml"
echo "  ├── nbproject/project.xml"
echo "  ├── src/main.ex"
echo "  └── tests/t_main.e"
echo
echo "In Apache NetBeans öffnen:"
echo "  File -> Open Project... -> $TARGET_DIR"
echo "  F6 = Run | Shift+F6 = Run File | F9 = Compile (.exb) | F11 = Build | Alt+F6 = Tests"
