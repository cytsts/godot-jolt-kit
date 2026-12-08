#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-}"

if [[ -z "$GODOT_BIN" ]]; then
	for candidate in \
		"$HOME/dev/ferramentas/Godot_v4.7.2-stable_linux.x86_64" \
		"$HOME/dev/Godot_v4.7.2-stable_linux.x86_64"; do
		if [[ -x "$candidate" ]]; then
			GODOT_BIN="$candidate"
			break
		fi
	done
fi
if [[ -z "$GODOT_BIN" ]] && command -v godot4 >/dev/null 2>&1; then
	GODOT_BIN="$(command -v godot4)"
fi
if [[ -z "$GODOT_BIN" ]] && command -v godot >/dev/null 2>&1; then
	GODOT_BIN="$(command -v godot)"
fi
if [[ -z "$GODOT_BIN" || ! -x "$GODOT_BIN" ]]; then
	echo "GODOT_BIN não encontrado. Defina GODOT_BIN=/caminho/para/godot." >&2
	exit 2
fi

LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT

echo "Godot: $GODOT_BIN"
echo "Projeto: $ROOT"

set +e
timeout 120 "$GODOT_BIN" --headless --path "$ROOT" --import >"$LOG" 2>&1
IMPORT_CODE=$?
set -e

if [[ $IMPORT_CODE -ne 0 ]] || grep -Eq 'SCRIPT ERROR|Parse Error|Failed to load script' "$LOG"; then
	echo "--- import falhou (exit $IMPORT_CODE) ---" >&2
	cat "$LOG" >&2
	exit 1
fi

set +e
timeout 180 "$GODOT_BIN" --headless --path "$ROOT" --script res://tests/run_tests.gd >"$LOG" 2>&1
TEST_CODE=$?
set -e

if [[ $TEST_CODE -ne 0 ]] || ! grep -q 'JOLT_KIT_TEST_OK' "$LOG" || grep -Eq 'SCRIPT ERROR|Parse Error|Failed to load script' "$LOG"; then
	echo "--- testes falharam (exit $TEST_CODE) ---" >&2
	cat "$LOG" >&2
	exit 1
fi

grep -E 'PASS|JOLT_KIT_TEST_OK' "$LOG"
echo "TESTES OK"
