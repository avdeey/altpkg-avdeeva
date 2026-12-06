#!/bin/bash
set -u
cd "$(dirname "$0")/.." || exit 2
cd .. || exit 2
pass=0; fail=0; skip=0
check() { label=$1; shift; if "$@"; then echo "PASS $label"; pass=$((pass+1)); else echo "FAIL $label"; fail=$((fail+1)); fi; }
check 'task5-7 automated tests' make -C lab07/sources check
check 'task7 expected output' make -C lab07/sources check-task7-normal
check 'required source and package files' test -s lab07/sources/movefile.c -a -s lab07/sources/task7-signals.c -a -s lab07/specs/altpkg-lab07-trace.spec -a -s lab07/specs/rules
if [ -d "$HOME/hasher/chroot" ]; then echo 'SKIP RPM build: network/build stage is separate'; skip=$((skip+1)); else echo 'SKIP RPM build: no ready hasher chroot/repository access'; skip=$((skip+1)); fi
echo "TOTAL PASS=$pass FAIL=$fail SKIP=$skip"
[ "$fail" -eq 0 ]
