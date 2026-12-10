#!/usr/bin/env bash
set -u
export LC_ALL=C

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." || exit 1
work=$(mktemp -d) || exit 1
trap 'rm -rf -- "$work"' EXIT
pass=0
fail=0
skip=0

check() {
    local title=$1
    shift
    if "$@" >"$work/check.out" 2>&1; then
        printf 'PASS %s\n' "$title"
        ((pass+=1))
    else
        printf 'FAIL %s\n' "$title"
        cat "$work/check.out"
        ((fail+=1))
    fi
}

tty_controls() {
    local setting
    for setting in 'intr = ^C' 'erase = ^?' 'kill = ^U' 'eof = ^D'; do
        grep -Fwq -- "$setting" logs/stty-before.txt || return 1
    done
    printf 'abc\nkept\n' >"$work/tty.expected"
    cmp "$work/tty.expected" logs/tty-controls-demo.txt
}

clear_sequence() {
    printf '\033[H\033[2J\033[3J' >"$work/clear.ansi"
    TERM=xterm-256color tput clear >"$work/clear.tput" &&
        cmp "$work/clear.ansi" "$work/clear.tput" &&
        cmp "$work/clear.tput" logs/clear-terminfo.bin &&
        cmp logs/clear-terminfo.bin logs/clear-ansi.bin
}

terminfo_difference() {
    [[ $(wc -l <logs/terminfo-linux.txt) != $(wc -l <logs/terminfo-xterm.txt) ]] &&
        grep -Fq 'colors#8' logs/terminfo-linux.txt &&
        grep -Fq 'colors#0x100' logs/terminfo-xterm.txt &&
        grep -Fq 'kf24=' logs/terminfo-xterm.txt &&
        ! grep -Fq 'kf24=' logs/terminfo-linux.txt &&
        test -s logs/terminfo.diff
}

wrong_term() {
    ! TERM=invalid-lab02 tput clear 2>"$work/term.err" &&
        grep -qi 'unknown terminal' "$work/term.err" &&
        TERM=xterm-256color tput cup 2 3 >"$work/term.correct" &&
        test -s "$work/term.correct"
}

overstrikes() {
    grep -aqE $'([A-Za-z])\x08\\1' logs/man-ls.txt &&
        grep -aqE $'_\x08[A-Za-z]' logs/man-ls.txt &&
        grep -q ' 08 ' logs/man-ls.hex
}

prepare_sources() {
    mkdir "$work/src" &&
        cp sources/Show.c sources/Makefile "$work/src/"
}

manual_link() {
    ! gcc "$work/src/Show.c" -o "$work/Show" 2>"$work/gcc.err" &&
        grep -q 'undefined reference' "$work/gcc.err" &&
        grep -q 'undefined reference' logs/gcc-no-ncurses.log &&
        gcc -Wall -Wextra "$work/src/Show.c" -o "$work/Show" -lncurses
}

invalid_input() {
    ! "$work/Show" >"$work/no-arg.out" 2>"$work/no-arg.err" &&
        ! "$work/Show" "$work/missing.txt" >"$work/missing.out" 2>"$work/missing.err" &&
        test ! -s "$work/no-arg.out" &&
        test ! -s "$work/missing.out" &&
        grep -q '^Usage:' "$work/no-arg.err" &&
        grep -q 'No such file or directory' "$work/missing.err"
}

pty_show() {
    {
        sleep 0.3
        printf '  q'
    } | TERM=xterm-256color timeout 8 script -qec \
        "stty rows 37 cols 158; stty -a >'$work/stty.before'; '$work/Show' check/sample.txt; rc=\$?; stty -a >'$work/stty.after'; exit \$rc" \
        "$work/show.typescript" >"$work/show.console" || return 1
    grep -aFq 'check/sample.txt' "$work/show.typescript" &&
        grep -aFq 'Show sample line 001' "$work/show.typescript" &&
        grep -aFq 'COMMAND_EXIT_CODE="0"' "$work/show.typescript" &&
        diff -u "$work/stty.before" "$work/stty.after" &&
        diff -u logs/stty-show-before.txt logs/stty-show-after.txt
}

make_rules() {
    grep -q $'^\t' sources/Makefile &&
        make -C "$work/src" clean &&
        make -C "$work/src" &&
        test -x "$work/src/Show" &&
        make -C "$work/src" -q Show &&
        sleep 1 &&
        touch "$work/src/Show.c" || return 1
    local status=0
    make -C "$work/src" -q Show || status=$?
    [[ $status == 1 ]] &&
        make -C "$work/src" &&
        make -C "$work/src" clean &&
        test ! -e "$work/src/Show" &&
        test ! -e "$work/src/Show.o"
}

make_errors() {
    sed 's/^\t/    /' "$work/src/Makefile" >"$work/spaces.mk" &&
        sed 's/^Show.o: Show.c$/Show.o: missing-lab02.c/' "$work/src/Makefile" >"$work/missing.mk" &&
        ! make -C "$work/src" -f "$work/spaces.mk" >"$work/spaces.err" 2>&1 &&
        grep -Fq 'missing separator' "$work/spaces.err" &&
        ! make -C "$work/src" -f "$work/missing.mk" >"$work/missing-make.err" 2>&1 &&
        grep -Fq 'No rule to make target' "$work/missing-make.err" &&
        grep -Fq 'missing separator' logs/make-spaces.log &&
        grep -Fq 'No rule to make target' logs/make-missing.log
}

archive_check() {
    local root=altpkg-avdeeva-show-1.0
    local archive="sources/$root.tar.gz"
    tar -tzf "$archive" >"$work/archive.raw" &&
        sort "$work/archive.raw" >"$work/archive.txt" &&
        printf '%s\n' "$root/" "$root/Makefile" "$root/Show.c" >"$work/archive.expected" &&
        diff -u "$work/archive.expected" "$work/archive.txt" &&
        tar -xOf "$archive" "$root/Makefile" >"$work/archived.Makefile" &&
        cmp sources/Makefile "$work/archived.Makefile" &&
        tar -xOf "$archive" "$root/Show.c" >"$work/archived.Show.c" &&
        cmp sources/Show.c "$work/archived.Show.c"
}

packager_check() {
    grep -Fq 'wrong PACKAGER: none' logs/packager-before.log &&
        grep -Fq 'changelog format violation' logs/packager-before.log &&
        grep -q '^packager=' env/hasher.conf &&
        grep -Fq 'lab02-packager-test' logs/packager-rebuild.log &&
        rpm -qp --qf '%{PACKAGER}\n' "$bin"/lab02-packager-test-*.rpm >"$work/packager" &&
        grep -Fq "$(sed -n "s/^packager='\(.*\)'$/\1/p" env/hasher.conf)" "$work/packager"
}

package_check() {
    grep -Fq 'Executing(%prep)' logs/show-build.log &&
        grep -Fq 'Executing(%build)' logs/show-build.log &&
        grep -Eq '[[:space:]]make[[:space:]]' logs/show-build.log &&
        rpm -qpl "$main" >"$work/main.files" &&
        diff -u logs/show-files.txt "$work/main.files" &&
        grep -Fxq '/usr/bin/Show' "$work/main.files" &&
        test -f logs/show-screen.diff &&
        test ! -s logs/show-screen.diff
}

runtime_check() {
    rpm -qpR "$main" >"$work/requires" &&
        grep -Fq 'libncurses.so.6' "$work/requires" &&
        ! grep -Fq 'libncurses-devel' "$work/requires" &&
        grep -aFq 'Failed dependencies' logs/runtime-install-before.typescript &&
        grep -aFq 'libncurses.so.6' logs/runtime-install-before.typescript &&
        grep -aFq 'libncurses-devel is not installed' logs/runtime-install-after.typescript &&
        grep -aFq 'Show sample.txt' logs/runtime-install-after.typescript &&
        grep -aFq 'COMMAND_EXIT_CODE="0"' logs/runtime-install-after.typescript
}

repository_check() {
    local format='%{NAME} %{VERSION} %{RELEASE}\n'
    rpm -qp --qf "$format" "$main" >"$work/main.id" &&
        rpm -qp --qf "$format" "$src" >"$work/src.id" &&
        diff -u "$work/main.id" "$work/src.id" &&
        rpm -qpl "$debug" >"$work/debug.files" &&
        grep -Fxq '/usr/lib/debug/usr/bin/Show.debug' "$work/debug.files" &&
        sort -o "$work/debug.files" "$work/debug.files" &&
        sort -o "$work/main.files" "$work/main.files" &&
        comm -12 "$work/main.files" "$work/debug.files" >"$work/shared.files" &&
        test ! -s "$work/shared.files" &&
        grep -Fq "$arch/RPMS.hasher/" logs/hasher-repository.txt
}

check '1 tty control keys' tty_controls
check '1 clear escape bytes' clear_sequence
check '1 terminfo differences' terminfo_difference
check '1 invalid TERM and recovery' wrong_term
check '1 man page overstrikes' overstrikes
check '2 copy source and Makefile' prepare_sources
check '2 manual link with and without ncurses' manual_link
check '2 bad arguments and stderr' invalid_input
sample_first_line() {
    local first
    IFS= read -r first <check/sample.txt &&
        [[ $first == 'Show sample line 001' ]]
}

check '2 sample matches expected first line' sample_first_line
check '2 PTY paging and tty restoration' pty_show
check '3 build, up-to-date, rebuild, clean' make_rules
check '3 two make diagnostics' make_errors
check '5 source archive layout and contents' archive_check
check '5 spec build dependency' grep -Eq '^BuildRequires: .*libncurses-devel' specs/altpkg-avdeeva-show.spec

repo=${LAB02_HASHER_REPO:-"$HOME/hasher-lab02/repo"}
arch=$(uname -m)
bin="$repo/$arch/RPMS.hasher"
main="$bin/altpkg-avdeeva-show-1.0-alt1.$arch.rpm"
debug="$bin/altpkg-avdeeva-show-debuginfo-1.0-alt1.$arch.rpm"
src="$repo/SRPMS.hasher/altpkg-avdeeva-show-1.0-alt1.src.rpm"
if [[ -d $repo ]] && command -v rpm >/dev/null; then
    check '4 hasher packager validation' packager_check
    check '5 built package and equivalent screen output' package_check
    check '6 runtime dependencies and installation' runtime_check
    check '7 repository architecture and separate debuginfo' repository_check
else
    printf 'SKIP %s\n' '4 hasher packager validation' '5 built package and equivalent screen output' \
        '6 runtime dependencies and installation' '7 repository architecture and separate debuginfo'
    skip=4
fi

printf '\nPASS=%d FAIL=%d SKIP=%d\n' "$pass" "$fail" "$skip"
((fail == 0))
