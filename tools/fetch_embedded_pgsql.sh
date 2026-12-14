#!/usr/bin/env bash
# Lädt das portable Embedded-PostgreSQL-Bundle (theseus-rs/postgresql-binaries)
# für Linux x64, Windows x64 oder macOS nach vendor/pgsql/<plattform>/.
#
# Aufruf:
#   ./tools/fetch_embedded_pgsql.sh              # erkennt aktuelles OS automatisch
#   ./tools/fetch_embedded_pgsql.sh linux-x64    # explizit Linux x86_64
#   ./tools/fetch_embedded_pgsql.sh windows-x64  # explizit Windows x86_64
#   ./tools/fetch_embedded_pgsql.sh macos-arm64  # explizit macOS Apple Silicon
set -euo pipefail

PG_VER="${PG_VER:-19.0.0}"
BASE_URL="https://github.com/theseus-rs/postgresql-binaries/releases/download/${PG_VER}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

detect_platform() {
    local os arch
    os="$(uname -s | tr '[:upper:]' '[:lower:]')"
    arch="$(uname -m | tr '[:upper:]' '[:lower:]')"
    case "$os" in
        linux*)  echo "linux-x64" ;;
        darwin*) [ "$arch" = "arm64" ] && echo "macos-arm64" || echo "macos-x64" ;;
        msys*|mingw*|cygwin*) echo "windows-x64" ;;
        *) echo "Unsupported OS: $os" >&2; exit 1 ;;
    esac
}

PLAT="${1:-$(detect_platform)}"
case "$PLAT" in
    linux-x64)   TRIPLE="x86_64-unknown-linux-gnu" ;;
    windows-x64) TRIPLE="x86_64-pc-windows-msvc" ;;
    macos-arm64) TRIPLE="aarch64-apple-darwin" ;;
    macos-x64)   TRIPLE="x86_64-apple-darwin" ;;
    *)
        echo "Unbekannte Plattform: $PLAT (erlaubt: linux-x64, windows-x64, macos-arm64, macos-x64)" >&2
        exit 1
        ;;
esac

ARCHIVE="postgresql-${PG_VER}-${TRIPLE}.tar.gz"
DEST="${ROOT_DIR}/vendor/pgsql/${PLAT}"

echo "Lade PostgreSQL ${PG_VER} (${PLAT}) nach ${DEST} ..."
rm -rf "$DEST"
mkdir -p "$DEST"
curl -fsSL "${BASE_URL}/${ARCHIVE}" | tar -xz --strip-components=1 -C "$DEST"
echo "Fertig! Binaries unter: ${DEST}/bin"
