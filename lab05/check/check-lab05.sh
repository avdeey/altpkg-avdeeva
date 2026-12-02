#!/usr/bin/env bash
set -u -o pipefail
export LC_ALL=C
lab=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd) || exit 1
scratch=$(mktemp -d) || exit 1
trap 'rm -rf -- "$scratch"' EXIT
pass=0 fail=0 skip=0

check() {
    local label=$1
    shift
    if "$@" >"$scratch/check.log" 2>&1; then
        printf 'PASS %s\n' "$label"
        ((pass+=1))
    else
        printf 'FAIL %s\n' "$label"
        cat "$scratch/check.log"
        ((fail+=1))
    fi
}

skip_check() {
    printf 'SKIP %s (%s)\n' "$1" "$2"
    ((skip+=1))
}

prog="$scratch/progression"
src="$lab/sources/progression.c"
check '1: compile progression' make -s -C "$lab/sources" BUILD="$scratch" all
check '1: help' bash -o pipefail -c '"$1" | grep "^Usage:"' _ "$prog"

progression() {
    local expected=$1
    shift
    "$prog" "$@" >"$scratch/out" || return
    diff -u <(printf '%s\n' "$expected") "$scratch/out"
}

check '1: one argument' progression $'0\n1\n2' 2
check '1: two arguments' progression $'2\n3\n4' 2 4
check '1: three arguments' progression $'2\n5\n8' 2 8 3
check '1: ELF headers' readelf -h "$prog"

check '2: ordinary build' gcc -Wall -Wextra "$src" -o "$scratch/plain"
check '2: optimized debug build' gcc -O2 -g "$src" -o "$scratch/optimized"
check '3: fixed program builds' gcc -Wall -Wextra "$lab/sources/fixed-target.c" -o "$scratch/fixed"
check '3: fixed result' bash -o pipefail -c '"$1" | grep -Fx 15' _ "$scratch/fixed"
check '4: strip debug information' strip --strip-debug -o "$scratch/stripped" "$prog"
check '4: stripped file is smaller' bash -c 'test "$(stat -c %s "$1")" -gt "$(stat -c %s "$2")"' _ "$prog" "$scratch/stripped"
check '5: GDB scenarios match fixture' make -s -C "$lab/sources" BUILD="$scratch" check

printf '\nHasher\n'
server="$HOME/lab05-hasher/debugger"
client="$HOME/lab05-hasher/client"
if command -v hsh-run >/dev/null && [[ -d $server/chroot && -d $client/chroot ]]; then
    check '6: debugger packages' hsh-run --workdir="$server" -- rpm -q gdb gdb-common
    check '7: server package' hsh-run --workdir="$server" -- rpm -q gdbserver
    check '7: client package' hsh-run --number=1 --workdir="$client" -- rpm -q gdb
else
    skip_check '6-7: packages' 'two prepared hasher environments required'
fi
check '6: setup script syntax' bash -n "$lab/env/prepare-hasher.sh"
check '7: remote session transcript' grep -Eq '^Breakpoint 1, main' "$lab/logs/task07-proc-client.txt"

printf '\nNetwork\n'
skip_check '4: live debuginfod download' 'server returned HTTP 503 during VM experiment'
printf '\nAdministrative checks\n'
skip_check '6-7: live proc and remote session' 'requires temporary privileged hasher setup'
skip_check '7: system-wide ptrace policy experiment' 'requires an administrative change'
printf '\nPASS=%d FAIL=%d SKIP=%d\n' "$pass" "$fail" "$skip"
((fail == 0))
