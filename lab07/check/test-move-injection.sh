#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BIN="$ROOT/sources/movefile"
FIX="$ROOT/check/move-tests/read-master.txt"
D=$(mktemp -d)
trap 'chmod -R u+rwX "$D"; rm -rf "$D"' EXIT HUP INT TERM
run() { wanted=$1; shift; set +e; LC_ALL=C "$@" >"$D/out" 2>&1; got=$?; set -e; [ "$got" -eq "$wanted" ] || { cat "$D/out"; echo "FAIL status $got expected $wanted"; exit 1; }; }
cp "$FIX" "$D/src"
run 2 "$BIN"; grep -q '^usage:' "$D/out"; echo 'PASS no arguments'
run 3 "$BIN" "$D/missing" "$D/no-target"; grep -q 'No such file or directory' "$D/out"; [ ! -e "$D/no-target" ]; echo 'PASS missing source'
cp "$FIX" "$D/read"
run 5 strace -e trace=read --inject=read:error=EIO:when=2 -o "$D/read.trace" "$BIN" "$D/read" "$D/read-out"; grep -qx 'read source: Input/output error' "$D/out"; [ -e "$D/read" ] && [ ! -e "$D/read-out" ]; echo 'PASS injected read EIO'
cp "$FIX" "$D/write"
run 6 strace -e trace=write --inject=write:error=ENOSPC:when=1 -o "$D/write.trace" "$BIN" "$D/write" "$D/write-out"; grep -qx 'write target: No space left on device' "$D/out"; [ -e "$D/write" ] && [ ! -e "$D/write-out" ]; echo 'PASS injected write ENOSPC'
cp "$FIX" "$D/unlink"
run 8 strace -e trace=unlink --inject=unlink:error=EACCES:when=1 -o "$D/unlink.trace" "$BIN" "$D/unlink" "$D/unlink-out"; grep -qx 'unlink source: Permission denied' "$D/out"; [ -e "$D/unlink" ] && cmp "$FIX" "$D/unlink-out"; echo 'PASS injected unlink EACCES'
cp "$FIX" "$D/retval"
run 0 strace -e trace=read --inject=read:retval=0:when=2 -o "$D/retval.trace" "$BIN" "$D/retval" "$D/retval-out"; [ ! -s "$D/retval-out" ] && [ ! -e "$D/retval" ]; echo 'PASS injected retval=0'
cp "$FIX" "$D/source-keep"
run 8 env LD_PRELOAD="$ROOT/sources/libblockunlink.so" "$BIN" "$D/source-keep" "$D/keep-out"; grep -qx 'unlink source: Operation not permitted' "$D/out"; [ -e "$D/source-keep" ] && cmp "$FIX" "$D/keep-out"; echo 'PASS preload keeps matching name'
cp "$FIX" "$D/source-normal"
run 0 env LD_PRELOAD="$ROOT/sources/libblockunlink.so" "$BIN" "$D/source-normal" "$D/normal-out"; [ ! -e "$D/source-normal" ] && cmp "$FIX" "$D/normal-out"; echo 'PASS preload unlinks ordinary name'
cp "$FIX" "$D/success"
run 0 "$BIN" "$D/success" "$D/target"; cmp "$FIX" "$D/target"; [ ! -e "$D/success" ]; echo 'PASS successful move and cmp'