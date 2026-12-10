#!/usr/bin/env bash
set -uo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
passed=0
failed=0
skipped=0

report() {
    local status=$1 name=$2 detail=${3:-}
    printf '%-6s %s' "$status" "$name"
    [ -z "$detail" ] || printf ' (%s)' "$detail"
    printf '\n'
    case "$status" in
        PASS) passed=$((passed + 1)) ;;
        FAIL) failed=$((failed + 1)) ;;
        SKIP) skipped=$((skipped + 1)) ;;
    esac
}

check() {
    local name=$1
    shift
    if "$@"; then report PASS "$name"; else report FAIL "$name"; fi
}

check "keyscan required ncurses probe" grep -Fq 'AC_CHECK_LIB([ncurses' "$root/keyscan/configure.ac"
check "rhasher required librhash probe" grep -Fq 'AC_CHECK_LIB([rhash' "$root/rhasher/configure.ac"
check "RPM declares source archive" grep -Fq 'Source0: keyscan-%version.tar' "$root/specs/keyscan.spec"
check "RPM changelog identity and release" grep -Fq '1.0-alt1' "$root/specs/keyscan.spec"
check "test script syntax" bash -n "$root/check/check-lab08.sh"

if (cd "$root/keyscan" && autoreconf -fi >/dev/null 2>&1 && ./configure >/dev/null 2>&1 && make >/dev/null 2>&1 && make check >/dev/null 2>&1); then
    report PASS "keyscan configure build and make check"
else
    report FAIL "keyscan configure build and make check"
fi

if (cd "$root/rhasher" && autoreconf -fi >/dev/null 2>&1 && ./configure >/dev/null 2>&1 && make >/dev/null 2>&1); then
    report PASS "rhasher configure and build"
else
    report FAIL "rhasher configure and build"
fi

if [ -x "$root/keyscan/keyscan" ]; then
    output=$("$root/keyscan/keyscan" </dev/null 2>&1)
    result=$?
    if [ "$result" -ne 0 ] && grep -Fq 'standard input is not a terminal' <<<"$output"; then
        report PASS "keyscan non-tty diagnostic and exit status"
    else
        report FAIL "keyscan non-tty diagnostic and exit status"
    fi
else
    report FAIL "keyscan non-tty diagnostic and exit status" "binary missing after build"
fi

if [ -x "$root/rhasher/rhasher" ]; then
    result=$(printf 'md5 "abc"\nsha1 "abc"\nsha256 "abc"\n' | "$root/rhasher/rhasher" 2>&1)
    if [[ "$result" == *"900150983cd24fb0d6963f7d28e17f72"* ]] &&
       [[ "$result" == *"a9993e364706816aba3e25717850c26c9cd0d89d"* ]] &&
       [[ "$result" == *"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"* ]]; then
        report PASS "rhasher MD5 SHA1 and SHA256 vectors"
    else
        report FAIL "rhasher MD5 SHA1 and SHA256 vectors"
    fi
    result=$(printf 'unknown-command\nsha1 "abc"\n' | "$root/rhasher/rhasher" 2>&1)
    if [[ "$result" == *"a9993e364706816aba3e25717850c26c9cd0d89d"* ]]; then
        report PASS "rhasher continues after invalid command"
    else
        report FAIL "rhasher continues after invalid command"
    fi
else
    report FAIL "rhasher hash vectors" "binary missing after build"
    report FAIL "rhasher error recovery" "binary missing after build"
fi

if command -v hsh >/dev/null 2>&1 && [ -d "$HOME/hasher" ]; then
    report SKIP "isolated missing-library build variants" "dedicated lab08 hasher images are not recorded in this checkout"
else
    report SKIP "isolated missing-library build variants" "dedicated hasher environment is unavailable"
fi

printf 'SUMMARY PASS=%d FAIL=%d SKIP=%d\n' "$passed" "$failed" "$skipped"
[ "$failed" -eq 0 ]
