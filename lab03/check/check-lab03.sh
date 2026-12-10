#!/bin/bash
set -u
p=0 f=0 s=0
cd "$(dirname "$0")/../.." || exit 2
run() {
    local name=$1
    shift
    if "$@"; then echo "PASS $name"; p=$((p+1)); else echo "FAIL $name"; f=$((f+1)); fi
}
check_output() {
    local variant mode
    for variant in obj static shared; do
        for mode in none one three; do
            cmp "lab03/check/expected/$variant-$mode.out" \
                "lab03/sources/test-output/$variant-$mode.out" || return 1
        done
    done
}
check_invocation() {
    local stdout
    stdout=$(lab03/sources/multiapp-obj 2>&1 >/dev/null) || return 1
    [[ $stdout == *'Usage:'* ]] || return 1
    lab03/sources/multiapp-obj alpha beta gamma | cmp - lab03/check/expected/obj-three.out
}
check_linkage() {
    local dependencies
    dependencies=$(ldd lab03/sources/multiapp-obj) || return 1
    [[ $dependencies == *libc.so* && $dependencies != *'not found'* ]]
}
check_archive() {
    local members
    members=$(ar t lab03/sources/libmessage.a) || return 1
    [[ $members == *output.o* && $members == *counter.o* ]]
}
check_counter() {
    local definitions
    definitions=$(nm --defined-only lab03/sources/{main,output,counter}.o) || return 1
    [[ $(awk '$3=="line_count" {print $2}' <<< "$definitions") == B ]]
}
check_rpm() {
    local files
    files=$(rpm -qpl lab03/env/rpmbuild/RPMS/multiapp-avdeeva-1.0-alt2.x86_64.rpm) || return 1
    [[ $files == *'/usr/bin/multiapp-static'* &&
       $files == *'/usr/bin/multiapp-shared'* &&
       $files == *'/libmessage.so'* ]]
}
run 'source exists' test -s lab03/sources/main.c
run 'Makefile exists' test -s lab03/sources/Makefile
run 'build all variants' make -C lab03/sources all
run 'help on stderr and three arguments' check_invocation
run 'counter defined once in BSS' check_counter
run 'object variant resolves libc' check_linkage
run 'functional comparisons' make -C lab03/sources test
run 'outputs match nine references' check_output
run 'static archive contains both modules' check_archive
run 'shared library resolves' env LD_LIBRARY_PATH=lab03/sources lab03/sources/multiapp-shared one
run 'full static variant exists' test -x lab03/sources/multiapp-fullstatic
run 'duplicate-definition log exists' test -s lab03/logs/task01-duplicate-definition.log
run 'PIC diagnostic log exists' test -s lab03/logs/shared-without-pic.log
run 'source archive exists' test -s lab03/sources/multiapp-avdeeva-1.0.tar.gz
run 'RPM spec exists' test -s lab03/specs/multiapp-avdeeva.spec
if command -v hsh >/dev/null 2>&1 && [ -d "$HOME/hasher-lab03/repo" ]; then
    run 'binary RPM contains programs and library' check_rpm
    run 'debug RPM exists' test -s lab03/env/rpmbuild/RPMS/multiapp-avdeeva-debuginfo-1.0-alt2.x86_64.rpm
else
    echo 'SKIP hasher and RPM checks (environment unavailable)'
    s=$((s+1))
fi
echo "SUMMARY PASS=$p FAIL=$f SKIP=$s"
test "$f" -eq 0
