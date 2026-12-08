#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(sed -n 's/^version="\(.*\)"$/\1/p' "$ROOT/addons/jolt_kit/plugin.cfg" | head -n 1)"
OUT="$ROOT/dist/jolt-kit-${VERSION}.zip"

mkdir -p "$ROOT/dist"
rm -f "$OUT" "$OUT.sha256"
(cd "$ROOT" && zip -qr "$OUT" addons/jolt_kit)
(cd "$ROOT/dist" && sha256sum "jolt-kit-${VERSION}.zip" > "jolt-kit-${VERSION}.zip.sha256")

printf 'Pacote: %s\n' "$OUT"
printf 'SHA256: '; cut -d' ' -f1 "$OUT.sha256"
