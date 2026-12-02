#!/bin/bash
set -u
d=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
p=0; f=0; s=0
chk() { n=$1; shift; if "$@"; then echo "PASS: $n"; p=$((p+1)); else echo "FAIL: $n"; f=$((f+1)); fi; }
chk corpus test -s "$d/check/corpus.txt"
chk search_source test -s "$d/sources/re_search.c"
chk replace_source test -s "$d/sources/re_replace.c"
chk spec test -s "$d/specs/regex-tools.spec"
chk gear_rules test -s "$d/specs/gear-rules"
chk c_functional_tests make -C "$d/sources" check
chk sed_once diff -q $d/check/expected-sed-once.txt $d/logs/replay-once.txt
chk sed_global diff -q $d/check/expected-sed-global.txt $d/logs/replay-global.txt
chk sed_nested diff -q $d/check/expected-nested-v2.txt $d/logs/replay-nested-v2.txt
echo "SKIP: hasher installation needs separate prepared chroot"; s=1
echo "PASS=$p FAIL=$f SKIP=$s"
test "$f" -eq 0
