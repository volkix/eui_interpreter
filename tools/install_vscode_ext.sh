#!/usr/bin/env bash
# ==============================================================================
# Package & Install Euphorix LSP Extension (.vsix) cleanly into VS Code
# ==============================================================================
set -e

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXT_SRC="$DIR/editors/vscode"
EXT_VER="$(sed -n 's/^[[:space:]]*"version":[[:space:]]*"\([^"]*\)".*/\1/p' "$EXT_SRC/package.json" | head -n 1)"
EXT_VER="${EXT_VER:-1.2.1}"
VSIX_PATH="$EXT_SRC/euphorix-lsp-$EXT_VER.vsix"

echo "=== Paketiere & installiere Euphorix VS Code Extension v$EXT_VER ==="

# 1. Build clean .vsix archive (works without npm/vsce via Python stdlib zipfile)
python3 - "$EXT_SRC" "$EXT_VER" "$VSIX_PATH" <<'PYEOF'
import os
import sys
import zipfile

ext_src, ext_ver, vsix_path = sys.argv[1], sys.argv[2], sys.argv[3]

content_types = (
    '<?xml version="1.0" encoding="utf-8"?>\n'
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
    '<Default Extension=".js" ContentType="application/javascript"/>'
    '<Default Extension=".json" ContentType="application/json"/>'
    '<Default Extension=".md" ContentType="text/markdown"/>'
    '<Default Extension=".vsixmanifest" ContentType="text/xml"/>'
    '</Types>\n'
)

manifest = f"""<?xml version="1.0" encoding="utf-8"?>
<PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011" xmlns:d="http://schemas.microsoft.com/developer/vsx-schema-design/2011">
  <Metadata>
    <Identity Language="en-US" Id="euphorix-lsp" Version="{ext_ver}" Publisher="euphorix" />
    <DisplayName>Euphorix (OpenEuphoria) Support</DisplayName>
    <Description xml:space="preserve">Language Server Protocol, Code Completion, Live Diagnostics, Parameter Hints, Hover &amp; Formatting for Euphorix / OpenEuphoria</Description>
    <Tags>snippet,keybindings,euphoria,Euphoria,OpenEuphoria,Euphorix,__ext_ex,__ext_e,__ext_ew,__ext_eu,__ext_esp</Tags>
    <Categories>Programming Languages,Linters,Snippets,Formatters</Categories>
    <GalleryFlags>Public</GalleryFlags>
    <Properties>
      <Property Id="Microsoft.VisualStudio.Code.Engine" Value="^1.75.0" />
      <Property Id="Microsoft.VisualStudio.Code.ExtensionDependencies" Value="" />
      <Property Id="Microsoft.VisualStudio.Code.ExtensionPack" Value="" />
      <Property Id="Microsoft.VisualStudio.Code.ExtensionKind" Value="workspace" />
      <Property Id="Microsoft.VisualStudio.Code.LocalizedLanguages" Value="" />
      <Property Id="Microsoft.VisualStudio.Code.EnabledApiProposals" Value="" />
      <Property Id="Microsoft.VisualStudio.Code.ExecutesCode" Value="true" />
      <Property Id="Microsoft.VisualStudio.Services.GitHubFlavoredMarkdown" Value="true" />
      <Property Id="Microsoft.VisualStudio.Services.Content.Pricing" Value="Free" />
    </Properties>
    <License>extension/LICENSE.md</License>
  </Metadata>
  <Installation>
    <InstallationTarget Id="Microsoft.VisualStudio.Code"/>
  </Installation>
  <Dependencies/>
  <Assets>
    <Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true" />
    <Asset Type="Microsoft.VisualStudio.Services.Content.Details" Path="extension/README.md" Addressable="true" />
    <Asset Type="Microsoft.VisualStudio.Services.Content.License" Path="extension/LICENSE.md" Addressable="true" />
  </Assets>
</PackageManifest>
"""

with zipfile.ZipFile(vsix_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
    zf.writestr("[Content_Types].xml", content_types)
    zf.writestr("extension.vsixmanifest", manifest)
    for root, dirs, files in os.walk(ext_src):
        dirs.sort()
        files.sort()
        for fn in files:
            if fn.endswith(".vsix"):
                continue
            full = os.path.join(root, fn)
            rel = os.path.relpath(full, ext_src).replace(os.sep, "/")
            zf.write(full, f"extension/{rel}")

print(f"✓ VSIX erzeugt: {vsix_path}")
PYEOF

# 2. Clean any manually copied obsolete folder before official install
rm -rf "$HOME/.vscode/extensions/euphorix.euphorix-lsp-"*
rm -rf "$HOME/.vscode/extensions/euphorix-lsp"
rm -f "$HOME/.vscode/extensions/.obsolete"

# 3. Install officially via VS Code CLI (registers properly in extensions.json!)
CODE_BIN=""
for candidate in code code-insiders codium; do
    if command -v "$candidate" >/dev/null 2>&1; then
        CODE_BIN="$candidate"
        break
    fi
done

if [ -n "$CODE_BIN" ]; then
    "$CODE_BIN" --install-extension "$VSIX_PATH" --force
    echo "✓ Extension v$EXT_VER offiziell über '$CODE_BIN --install-extension' registriert!"
else
    TARGET_DIR="$HOME/.vscode/extensions/euphorix.euphorix-lsp-$EXT_VER"
    mkdir -p "$TARGET_DIR"
    for item in "$EXT_SRC"/*; do
        case "$(basename "$item")" in
            *.vsix) continue ;;
        esac
        cp -r "$item" "$TARGET_DIR"/
    done
    echo "⚠ VS Code CLI ('code') nicht im PATH gefunden – Dateien kopiert nach: $TARGET_DIR"
    echo "  Tipp: In VS Code 'Extensions: Install from VSIX...' auf $VSIX_PATH ausführen."
fi

echo "✓ Bereit für VS Code! Öffnen Sie eine beliebige .ex, .e oder .esp Datei in VS Code."
