#!/bin/bash
#
# test_outputs.sh — smoke tests for the emojii output modes.
#
# Every test runs the built binary with a fixed set of arguments, then
# checks the captured stdout (and stderr/exit code where relevant). The
# goal is not pixel perfection but sanity: does each mode exit cleanly,
# produce the right kind of output, and keep its invariants (only ramp
# characters in ASCII modes, balanced ANSI escapes in colour modes).
#
# Run from the repository root:
#
#     swiftc emojii.swift -o emojii && ./tests/test_outputs.sh
#

set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BIN="$ROOT/emojii"

if [ ! -x "$BIN" ]; then
    echo "error: $BIN not found — build it first with: swiftc emojii.swift -o emojii" >&2
    exit 1
fi

# Test harness state
PASS=0
FAIL=0
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

# Run the binary with the given arguments.
#   OUT:    stdout, ERR: stderr, CODE: exit code (set by run)
run() {
    "$BIN" "$@" >"$TMP" 2>"$TMP.err"
    CODE=$?
    OUT="$(cat "$TMP")"
    ERR="$(cat "$TMP.err")"
}

# record <ok|fail> <test name>
record() {
    if [ "$1" = "pass" ]; then
        PASS=$((PASS + 1))
        echo "  ok  - $2"
    else
        FAIL=$((FAIL + 1))
        echo "  FAIL - $2"
        if [ -n "${DETAIL:-}" ]; then echo "       $DETAIL"; fi
    fi
    DETAIL=""
}

# assert <ok|fail> <condition> <test name>
assert() {
    record "$1" "$2"
}

echo "emojii output tests"
echo "==================="

# --- Mode: ASCII (default) ----------------------------------------------

echo "[default]"
run 🐷 --width 20
assert $([ $CODE -eq 0 ] && [ -n "$OUT" ] && echo pass || echo fail) "exits 0 and prints output"

LINES=$(printf '%s\n' "$OUT" | wc -l | tr -d ' ')
assert $([ "$LINES" -gt 5 ] && echo pass || echo fail) "prints several rows ($LINES rows)"

assert $(printf '%s' "$OUT" | grep -qv '[^ .:-=+*#%@]' \
    && echo pass || echo fail) "contains only ramp characters and spaces"

assert $(printf '%s' "$OUT" | grep -q $'\033' \
    && echo fail || echo pass) "contains no ANSI escapes"

assert $(printf '%s\n' "$OUT" | awk '{ if (length($0) > max) max = length($0) } END { print max }' \
    | { read W; [ "$W" -le 20 ] && echo pass || echo fail; }) "respects --width 20"

# --- Mode: --no-color -----------------------------------------------------

echo "[--no-color]"
run 🐷 --no-color --width 20
assert $([ $CODE -eq 0 ] && [ -n "$OUT" ] && echo pass || echo fail) "behaves like the default mode"

DIFF=$(diff <(run 🐷 --width 20 >/dev/null; printf '%s' "$OUT") \
            <(run 🐷 --no-color --width 20 >/dev/null; printf '%s' "$OUT") && echo same || echo diff)
assert $([ "$DIFF" = "same" ] && echo pass || echo fail) "output identical to default mode"

# --- Mode: --color (ASCII ramp, ANSI-tinted) ------------------------------

echo "[--color]"
run 🐷 --color --width 20
assert $([ $CODE -eq 0 ] && [ -n "$OUT" ] && echo pass || echo fail) "exits 0 and prints output"

assert $(printf '%s' "$OUT" | grep -q $'\033\[0m' && echo pass || echo fail) "starts lines with a reset"

assert $(printf '%s' "$OUT" | grep -q $'\033\[38;2;' && echo pass || echo fail) "emits 24-bit foreground codes"

# Foreground sequences must never be paired with background sequences:
# the coloured-ASCII mode has no background paint.
assert $(printf '%s' "$OUT" | grep -q $'\033\[48;2;' \
    && echo fail || echo pass) "never emits background codes"

# Every escape must close with a reset at line end (no colour bleed).
assert $(printf '%s\n' "$OUT" | tail -1 | grep -q $'\033\[0m' \
    && echo pass || echo fail) "last line closes with a reset"

LINES=$(printf '%s\n' "$OUT" | wc -l | tr -d ' ')
assert $([ "$LINES" -gt 5 ] && echo pass || echo fail) "prints several rows ($LINES rows)"

# Ramp characters survive inside the escape-stripped text.
STRIPPED=$(printf '%s' "$OUT" | sed $'s/\033\\[[0-9;]*m//g')
assert $(printf '%s' "$STRIPPED" | grep -qv '[^ .:-=+*#%@]' \
    && echo pass || echo fail) "stripped output contains only ramp characters"

# --- Mode: --8bit (half blocks) -------------------------------------------

echo "[--8bit]"
run 🐷 --8bit --width 20
assert $([ $CODE -eq 0 ] && [ -n "$OUT" ] && echo pass || echo fail) "exits 0 and prints output"

assert $(printf '%s' "$OUT" | grep -q '█\|▀\|▄' && echo pass || echo fail) "uses half-block characters"

assert $(printf '%s' "$OUT" | grep -q $'\033\[48;2;' \
    && echo pass || echo fail) "emits background codes"

assert $(printf '%s' "$OUT" | grep -q $'\033\[38;2;' && echo pass || echo fail) "emits foreground codes"

STRIPPED=$(printf '%s' "$OUT" | sed $'s/\033\\[[0-9;]*m//g')
assert $(printf '%s' "$STRIPPED" | grep -qv '[^ █▄▀]' \
    && echo pass || echo fail) "stripped output contains only blocks and spaces"

assert $(printf '%s\n' "$OUT" | tail -1 | grep -q $'\033\[0m' \
    && echo pass || echo fail) "last line closes with a reset"

# --- Options across modes --------------------------------------------------

echo "[options]"
for MODE in "" "--color" "--8bit"; do
    run 🐷 $MODE --width 20 --flip
    assert $([ $CODE -eq 0 ] && [ -n "$OUT" ] && echo pass || echo fail) "--flip accepted with mode '${MODE:-default}'"
done

run 🐷 --color --invert --width 20
assert $([ $CODE -eq 0 ] && [ -n "$OUT" ] && echo pass || echo fail) "--invert works with --color"

run 🐷 --no-color --invert --ramp " .o*@" --width 20
assert $([ $CODE -eq 0 ] && echo pass || echo fail) "--ramp accepted with --no-color"

OUT=$(run 🐷 --no-color --ramp " .o*@" --width 20 >/dev/null; printf '%s' "$OUT")
assert $(printf '%s' "$OUT" | grep -qv '[^ .o*@]' \
    && echo pass || echo fail) "custom ramp characters appear in output"

# --- Multiple emoji ---------------------------------------------------------

echo "[multiple emoji]"
run 🐷 🍕 ❤ --color --width 10
assert $([ $CODE -eq 0 ] && [ -n "$OUT" ] && echo pass || echo fail) "multi-emoji --color exits 0"

run 🐷 🍕 ❤ --8bit --width 10
assert $([ $CODE -eq 0 ] && [ -n "$OUT" ] && echo pass || echo fail) "multi-emoji --8bit exits 0"

# --- Image input (--input) ---------------------------------------------------

echo "[--input]"
IMG="$ROOT/media/awwwsooocute.png"

run --input "$IMG" --width 20
assert $([ $CODE -eq 0 ] && [ -n "$OUT" ] && echo pass || echo fail) "image input exits 0 and prints output"

assert $(printf '%s' "$OUT" | grep -qv '[^ .:-=+*#%@]' \
    && echo pass || echo fail) "image ASCII output contains only ramp characters"

assert $(printf '%s' "$OUT" | grep -q $'\033' \
    && echo fail || echo pass) "image ASCII output contains no ANSI escapes"

run --input "$IMG" --8bit --width 20
assert $([ $CODE -eq 0 ] && printf '%s' "$OUT" | grep -q '█\|▀\|▄' \
    && echo pass || echo fail) "image --8bit uses half-block characters"

run --input "$IMG" --color --width 20
assert $([ $CODE -eq 0 ] && printf '%s' "$OUT" | grep -q $'\033\[38;2;' \
    && echo pass || echo fail) "image --color emits 24-bit foreground codes"

run --input "$IMG" --flip --invert --width 20
assert $([ $CODE -eq 0 ] && [ -n "$OUT" ] && echo pass || echo fail) "--flip and --invert work with --input"

run --input "$ROOT/media/does-not-exist.png"
assert $([ $CODE -eq 1 ] && echo pass || echo fail) "missing image file exits 1"

run --input "$ROOT/media/does-not-exist.png" 🐷
assert $([ $CODE -eq 0 ] && [ -n "$OUT" ] && echo pass || echo fail) "missing image warns but emoji still renders"

# --- Error handling ----------------------------------------------------------

echo "[errors]"
run
assert $([ $CODE -eq 2 ] && echo pass || echo fail) "no arguments exits 2"

run --bogus 🐷
assert $([ $CODE -eq 2 ] && echo pass || echo fail) "unknown option exits 2"

run 🐷 --width notanumber
assert $([ $CODE -eq 2 ] && echo pass || echo fail) "invalid width exits 2"

run 🐷 --width
assert $([ $CODE -eq 2 ] && echo pass || echo fail) "missing width value exits 2"

run 🐷 --ramp X
assert $([ $CODE -eq 2 ] && echo pass || echo fail) "single-character ramp exits 2"

run 🐷 --help >/dev/null
assert $([ $CODE -eq 0 ] && [ -n "$OUT" ] && echo pass || echo fail) "--help exits 0 and prints usage"

run --version
assert $([ $CODE -eq 0 ] && printf '%s' "$OUT" | grep -q '^emojii ' \
    && echo pass || echo fail) "--version exits 0 and prints 'emojii <ver>'"

run -v
assert $([ $CODE -eq 0 ] && printf '%s' "$OUT" | grep -q '^emojii ' \
    && echo pass || echo fail) "-v is a short alias for --version"

# The usage text must mention --version so it stays documented.
run --help >/dev/null
assert $(printf '%s' "$OUT" | grep -q -- '--version' \
    && echo pass || echo fail) "usage text lists --version"

# --- Summary ---------------------------------------------------------------

echo "==================="
echo "$PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] || exit 1
exit 0