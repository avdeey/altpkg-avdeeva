#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BIN="$ROOT/sources/task7-signals"
EXPECTED="$ROOT/check/task7-normal.expected"
D=$(mktemp -d)
trap 'chmod -R u+rwX "$D"; rm -rf "$D"' EXIT HUP INT TERM
run_status() { wanted=$1; shift; set +e; LC_ALL=C "$@" >"$D/out" 2>&1; got=$?; set -e; [ "$got" -eq "$wanted" ] || { cat "$D/out"; echo "status $got expected $wanted" >&2; exit 1; }; }
cd "$D"
"$BIN"
diff -u "$EXPECTED" task7.log
[ "$(cat task7.data)" = 'sample record' ]
echo 'PASS normal file operations and expected output'
run_status 8 strace -e trace=read --inject=read:error=EIO:when=2 -o "$D/read.trace" "$BIN"
grep -qx 'read: Input/output error' "$D/out"
echo 'PASS injected read error'
run_status 0 strace -e trace=read --inject=read:retval=0:when=2 -o "$D/retval.trace" "$BIN"
grep -q '^sample record$' task7.log
echo 'PASS altered read result without errno'
run_status 0 strace -e trace=read --inject=read:signal=SIGUSR1:when=2 -o "$D/usr1.trace" "$BIN"
grep -qx 'received SIGUSR1' task7.log
echo 'PASS SIGUSR1 information handler'
run_status 77 strace -e trace=read --inject=read:signal=SIGUSR2:when=3+ -o "$D/usr2.trace" "$BIN"
[ "$(grep -c '^received SIGUSR2$' task7.log)" -eq 2 ]
echo 'PASS repeated SIGUSR2 exits on second signal'
run_status 3 strace -e trace=rt_sigaction --inject=rt_sigaction:error=EPERM:when=1 -o "$D/sigaction.trace" "$BIN"
grep -qx 'sigaction: Operation not permitted' "$D/out"
echo 'PASS sigaction installation failure'