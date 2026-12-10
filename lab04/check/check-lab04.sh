#!/bin/bash
set -u
set -o pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." || exit 1
scratch=$(mktemp -d) || exit 1
trap 'rm -rf -- "$scratch"' EXIT

passed=0
failed=0
skipped=0

check() {
    local name=$1
    shift
    if "$@"; then
        printf 'PASS %s\n' "$name"
        ((passed += 1))
    else
        printf 'FAIL %s\n' "$name"
        ((failed += 1))
    fi
}

skip() {
    printf 'SKIP %s (%s)\n' "$1" "$2"
    ((skipped += 1))
}

pipeline() {
    getent passwd | cut -d: -f1 | grep -Ex 'root|user' | LC_ALL=C sort >"$scratch/accounts" &&
        diff -u check/task01-pipeline.expected "$scratch/accounts"
}

cleanup_syntax() {
    bash -n sources/temp-cleanup.sh &&
        grep -q mktemp sources/temp-cleanup.sh &&
        grep -q trap sources/temp-cleanup.sh
}

join_data() {
    LC_ALL=C join logs/task03-pid.sorted logs/task03-ppid.sorted >"$scratch/joined" &&
        diff -u logs/task03-joined.txt "$scratch/joined"
}

todo_cli() (
    export XDG_CONFIG_HOME="$scratch/config"
    sources/avdeeva-todo add 'Read the lab manual' &&
        sources/avdeeva-todo add 'Prepare sample data' &&
        sources/avdeeva-todo add 'Verify the package' &&
        sources/avdeeva-todo done 2 &&
        sources/avdeeva-todo list >"$scratch/list" &&
        diff -u check/task04-cli.expected "$scratch/list"
)

spec_requires() {
    grep -qF 'FINDPACKAGE-COMMANDS:' logs/task05-rebuild-fixed.log &&
        grep -Eq 'FINDPACKAGE-COMMANDS:.*dialog' logs/task05-rebuild-fixed.log &&
        grep -qi dialog logs/task05-install-without-dialog.log
}

hasher_access() {
    command -v hsh-run >/dev/null &&
        [[ -d ${LAB04_HASHER:-$HOME/hasher-lab04}/chroot ]]
}

gear_refs() {
    local refs=$1
    grep -qE '[[:space:]]refs/tags/1\.0-alt1$' "$refs" &&
        grep -qE '[[:space:]]refs/tags/1\.1-alt2$' "$refs"
}

check '01 pipeline' pipeline
check '02 temporary-file script' cleanup_syntax
check '03 join under C locale' join_data
check '03 sponge output' diff -u check/task03-sponge.expected logs/task03-sponge.txt
check '03 plain redirection truncates input' test ! -s logs/task03-redirect.txt
check '04 task list and persistence' todo_cli
check '04 dialog session' grep -aqF 'COMMAND_EXIT_CODE="0"' logs/task04-dialog.typescript
check '05 automatic dependency and failed install' spec_requires
check '06 GEAR exports Source0' grep -qxF 'copy: avdeeva-todo' specs/gear.rules
check '06 GEAR build status' grep -qx 0 logs/task06-gear-build.status
check '07 old build status' grep -qx 0 logs/task07-old-build.status
check '07 new build status' grep -qx 0 logs/task07-new-build.status
check '07 old package rejects count' grep -qx 2 logs/task07-old-count.status
check '07 new package counts one pending task' grep -qx 1 logs/task07-new-count.log

printf '\nHasher\n'
if hasher_access; then
    check '05 build environment accessible' hsh-run "${LAB04_HASHER:-$HOME/hasher-lab04}" /bin/true
else
    skip '05 build environment accessible' 'hasher or prepared chroot unavailable'
fi

printf '\nNetwork\n'
if GIT_TERMINAL_PROMPT=0 timeout 15 git ls-remote --tags https://github.com/avdeey/avdeeva-todo.git >"$scratch/refs" 2>"$scratch/network-error"; then
    check '07 published GEAR tags' gear_refs "$scratch/refs"
else
    skip '07 published GEAR tags' 'remote unavailable'
fi

printf '\nPASS %d / FAIL %d / SKIP %d\n' "$passed" "$failed" "$skipped"
((failed == 0))
