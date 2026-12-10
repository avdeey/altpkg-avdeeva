#!/bin/bash
set -u -o pipefail
export LC_ALL=C.UTF-8
unset LANGUAGE
project=$(cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
gitroot=$(git -C "$project" rev-parse --show-toplevel) || exit 1
scratch=$(mktemp -d) || exit 1
trap 'rm -rf -- "$scratch"' EXIT
pass=0
fail=0
skip=0
result() {
    local status=$1 label=$2
    printf '%-6s %s\n' "$status" "$label"
    case $status in PASS) ((++pass));; FAIL) ((++fail));; SKIP) ((++skip));; esac
}
run_check() {
    local label=$1
    shift
    if "$@" >"$scratch/output" 2>&1; then
        result PASS "$label"
    else
        result FAIL "$label"
        sed -n '1,120p' "$scratch/output"
    fi
}
revision() { git -C "$gitroot" log --all --format=%H --fixed-strings --grep="$1" -1; }
archive_stage() {
    local rev=$1 target=$2
    [[ -n $rev ]] || return 1
    mkdir -p "$target" || return 1
    git -C "$gitroot" archive "$rev" lab09 | tar -x --strip-components=1 -C "$target"
}
rev1=$(revision 'lab09: add locale experiments and initial inventory')
rev2=$(revision 'lab09: internationalize output and trace catalog paths')
rev3=$(revision 'lab09: generate and validate Russian catalog')
rev4=$(revision 'lab09: reproduce fuzzy, untranslated and obsolete updates')
rev5=$(revision 'lab09: add and test Russian and English plural forms')
rev6=$(revision 'lab09: configure and build with standard gettext support')
check_locales() {
    local available
    available=$(locale -a)
    printf '%s\n' "$available" | grep -Eiq '^C\.(utf8|UTF-8)$' &&
        printf '%s\n' "$available" | grep -Eiq '^ru_RU\.(utf8|UTF-8)$' &&
        printf '%s\n' "$available" | grep -Eiq '^en_US\.(utf8|UTF-8)$' && rpm -q glibc-locales
}
check_collation() {
    env LC_ALL=C sort "$project/check/collate.txt" >"$scratch/collate-C" &&
        env LC_ALL=ru_RU.UTF-8 sort "$project/check/collate.txt" >"$scratch/collate-ru" &&
        diff -u <(printf 'A\nB\na\nb\n') "$scratch/collate-C" &&
        diff -u <(printf 'a\nA\nb\nB\n') "$scratch/collate-ru"
}
check_formats() {
    diff -u <(printf '03/08/25\n08.03.2025\n1.5\n1,5\n') <(
        env LC_ALL=C TZ=UTC date -d 2025-03-08 +%x
        env LC_ALL=ru_RU.UTF-8 TZ=UTC date -d 2025-03-08 +%x
        env LC_ALL=C /usr/bin/printf '%g\n' 0x1.8p0
        env LC_ALL=ru_RU.UTF-8 /usr/bin/printf '%g\n' 0x1.8p0
    )
}
check_initial_output() (
    local tree="$scratch/stage1"
    archive_stage "$rev1" "$tree" || exit 1
    cd "$tree" && cc -Wall -Wextra -o inventory src/main.c || exit 1
    local language
    for language in C ru_RU.UTF-8 en_US.UTF-8; do
        env -u LC_ALL -u LANGUAGE LANG=C.UTF-8 LC_MESSAGES="$language" ./inventory >"$scratch/initial-$language" || exit 1
        diff -u check/initial.txt "$scratch/initial-$language" || exit 1
    done
)
check_lookup_paths() (
    local tree="$scratch/stage2"
    archive_stage "$rev2" "$tree" || exit 1
    cd "$tree" || exit 1
    local directory
    for directory in locale-a locale-b; do
        cc -Wall -Wextra '-DTEXT_DOMAIN="inventory-lab09"' "-DLOCALE_DIR=\"$PWD/$directory\"" -o inventory src/main.c || exit 1
        env -u LC_ALL -u LANGUAGE LANG=C.UTF-8 LC_MESSAGES=ru_RU.UTF-8 strace -e trace=openat -y -o "$scratch/$directory.trace" ./inventory || exit 1
        grep 'inventory-lab09\.mo' "$scratch/$directory.trace" >"$scratch/$directory.paths" || exit 1
        grep -q "$directory/ru/LC_MESSAGES/inventory-lab09.mo" "$scratch/$directory.paths" || exit 1
        ! grep -vq ENOENT "$scratch/$directory.paths" || exit 1
    done
    ! cmp -s "$scratch/locale-a.paths" "$scratch/locale-b.paths"
)
check_catalog() (
    local tree="$scratch/stage3"
    archive_stage "$rev3" "$tree" || exit 1
    cd "$tree" || exit 1
    xgettext --from-code=UTF-8 -k_ -cTRANSLATORS: -o po/inventory-lab09.pot src/main.c || exit 1
    [[ $(grep -c '^msgid "[^"]' po/inventory-lab09.pot) -eq 3 ]] || exit 1
    [[ $(grep -c '_("' src/main.c) -eq 3 ]] || exit 1
    grep -q '^#\. TRANSLATORS:' po/inventory-lab09.pot || exit 1
    grep -Fq '"Language: ru\n"' po/ru.po || exit 1
    grep -Fq 'nplurals=3' po/ru.po || exit 1
    msginit --no-translator -l ru_RU.UTF-8 -i po/inventory-lab09.pot -o "$scratch/generated-ru.po" || exit 1
    grep -Fq '"Language: ru\n"' "$scratch/generated-ru.po" || exit 1
    msgfmt --check --statistics -o "$scratch/ru.mo" po/ru.po || exit 1
    [[ -z $(msgattrib --untranslated --no-obsolete po/ru.po) ]] || exit 1
    mkdir -p locale-b/ru/LC_MESSAGES || exit 1
    cp "$scratch/ru.mo" locale-b/ru/LC_MESSAGES/inventory-lab09.mo || exit 1
    cc '-DTEXT_DOMAIN="inventory-lab09"' "-DLOCALE_DIR=\"$PWD/locale-b\"" -o inventory src/main.c || exit 1
    env -u LC_ALL -u LANGUAGE LANG=C.UTF-8 LC_MESSAGES=ru_RU.UTF-8 ./inventory >"$scratch/catalog-ru" || exit 1
    diff -u check/stage3-ru.txt "$scratch/catalog-ru" || exit 1
    env -u LC_ALL -u LANGUAGE LANG=C.UTF-8 LC_MESSAGES=C ./inventory >"$scratch/catalog-C" || exit 1
    diff -u check/initial.txt "$scratch/catalog-C"
)
check_updates() (
    local tree="$scratch/stage4"
    archive_stage "$rev4" "$tree" || exit 1
    local stage3="$scratch/stage3-po"
    archive_stage "$rev3" "$stage3" || exit 1
    cp "$stage3/po/ru.po" "$tree/po/ru.po" || exit 1
    cd "$tree" || exit 1
    test -z "$(find . -name '*.pot' -o -name '*.mo')" || exit 1
    make >"$scratch/update-make" 2>&1 || exit 1
    msgattrib --only-fuzzy --no-obsolete po/ru.po >"$scratch/fuzzy.po" || exit 1
    msgattrib --untranslated --no-obsolete po/ru.po >"$scratch/untranslated.po" || exit 1
    msgattrib --only-obsolete po/ru.po >"$scratch/obsolete.po" || exit 1
    grep -q 'Welcome to the revised inventory' "$scratch/fuzzy.po" || exit 1
    grep -q 'Items are ready for inspection' "$scratch/untranslated.po" || exit 1
    grep -q 'The old manifest is archived' "$scratch/obsolete.po" || exit 1
    env -u LC_ALL -u LANGUAGE LANG=C.UTF-8 LC_MESSAGES=ru_RU.UTF-8 ./inventory >"$scratch/fuzzy-output" || exit 1
    grep -Fxq 'Welcome to the revised inventory.' "$scratch/fuzzy-output" || exit 1
    python3 - <<'PY'
from pathlib import Path
path = Path("po/ru.po")
blocks = path.read_text().split("\n\n")
for index, block in enumerate(blocks):
    if 'msgid "Welcome to the revised inventory."' in block:
        lines = [line for line in block.splitlines() if not line.startswith("#, fuzzy")]
        lines = [
            'msgstr "Добро пожаловать в обновлённый список товаров."' if line.startswith('msgstr ') else line
            for line in lines
        ]
        blocks[index] = "\n".join(lines)
    if 'msgid "Items are ready for inspection."' in block:
        blocks[index] = block.replace('msgstr ""', 'msgstr "Товары готовы к проверке."')
path.write_text("\n\n".join(blocks))
PY
    touch po/ru.po && make >"$scratch/fixed-make" 2>&1 || exit 1
    env -u LC_ALL -u LANGUAGE LANG=C.UTF-8 LC_MESSAGES=ru_RU.UTF-8 ./inventory >"$scratch/fixed-output" || exit 1
    grep -Fxq 'Добро пожаловать в обновлённый список товаров.' "$scratch/fixed-output" || { printf '%s\n' 'fixed translation output:'; cat "$scratch/fixed-output"; exit 1; }
    touch src/main.c && make >"$scratch/chain" 2>&1 || exit 1
    awk '/^xgettext / { a=NR } /^msgmerge / { b=NR } /^msgfmt / { c=NR } END { exit !(a && a < b && b < c) }' "$scratch/chain" || exit 1
    local fresh="$scratch/fresh-clone"
    git clone -q --no-local "$gitroot" "$fresh" || exit 1
    test -f "$fresh/lab09/po/ru.po" || exit 1
    test -z "$(find "$fresh/lab09" -name '*.pot' -o -name '*.mo')"
)
check_plural() (
    local tree="$scratch/stage5"
    archive_stage "$rev5" "$tree" || exit 1
    cd "$tree" || exit 1
    make >"$scratch/plural-make" 2>&1 || exit 1
    msgfmt --check --statistics -o "$scratch/plural.mo" po/ru.po || exit 1
    [[ $(grep -c '^msgstr\[' po/ru.po) -eq 3 ]] || exit 1
    read -ra counts <check/counts.txt
    local locale expected
    for locale in ru_RU.UTF-8 C; do
        if [[ $locale == C ]]; then expected=en; else expected=ru; fi
        env -u LC_ALL -u LANGUAGE LANG=C.UTF-8 LC_MESSAGES="$locale" ./inventory "${counts[@]}" >"$scratch/plural-$expected" || exit 1
        diff -u "check/plural-$expected.txt" "$scratch/plural-$expected" || exit 1
    done
)
check_autotools() (
    local source="$scratch/autotools-source"
    archive_stage "$rev6" "$source" || exit 1
    cd "$source" && autoreconf -fisv >"$scratch/autoreconf" 2>&1 || exit 1
    local mode
    for mode in enable disable; do
        mkdir "$scratch/$mode" || exit 1
        (
            cd "$scratch/$mode" || exit 1
            "$source/configure" "--$mode-summary" --localedir="$PWD/translations" >"$scratch/configure-$mode" 2>&1 || exit 1
            make V=1 >"$scratch/build-$mode" 2>&1 || exit 1
            if [[ $mode == enable ]]; then grep -q 'msgfmt.*ru.gmo' "$scratch/build-$mode" || exit 1; fi
            grep -q 'DLOCALEDIR=' "$scratch/build-$mode" || exit 1
            if [[ $mode == enable ]]; then test -s "$source/po/ru.gmo" || test -s "$scratch/$mode/po/ru.gmo" || exit 1; fi
            grep -Fq '#define PACKAGE "inventory-lab09"' config.h || exit 1
            if [[ $mode == enable ]]; then grep -Fxq '#define ENABLE_SUMMARY 1' config.h || exit 1
            else grep -Fxq '/* #undef ENABLE_SUMMARY */' config.h || exit 1
            fi
            make -C po install-data >"$scratch/install-$mode" 2>&1 || exit 1
            test -s translations/ru/LC_MESSAGES/inventory-lab09.mo || exit 1
            env -u LC_ALL -u LANGUAGE LANG=C.UTF-8 LC_MESSAGES=ru_RU.UTF-8 src/inventory-lab09 1 2 >"$scratch/run-$mode" || exit 1
            grep -Fxq '1 товар' "$scratch/run-$mode" || exit 1
            if [[ $mode == enable ]]; then grep -Fxq 'Сводка проверки включена.' "$scratch/run-$mode" || exit 1
            else ! grep -q 'Сводка проверки включена.' "$scratch/run-$mode" || exit 1
            fi
        ) || exit 1
    done
)
check_final_catalog() (
    local tree="$scratch/final-catalog"
    archive_stage "$rev5" "$tree" || exit 1
    cp "$project/po/ru.po" "$tree/po/ru.po" || exit 1
    cd "$tree" || exit 1
    make >"$scratch/final-catalog-make" 2>&1 || exit 1
    msgfmt --check --statistics -o "$scratch/final-catalog.mo" po/ru.po || exit 1
    local fuzzy untranslated
    fuzzy=$(msgattrib --only-fuzzy --no-obsolete po/ru.po | awk '/^msgid / && $0 != "msgid \"\"" { ++n } END { print n + 0 }')
    untranslated=$(msgattrib --untranslated --no-obsolete po/ru.po | awk '/^msgid / && $0 != "msgid \"\"" { ++n } END { print n + 0 }')
    [[ $fuzzy == 0 && $untranslated == 0 ]] || exit 1
    read -ra counts <check/counts.txt
    env -u LC_ALL -u LANGUAGE LANG=C.UTF-8 LC_MESSAGES=ru_RU.UTF-8 ./inventory "${counts[@]}" >"$scratch/final-catalog-run" || exit 1
    diff -u check/plural-ru.txt "$scratch/final-catalog-run"
)
check_hasher_group() {
    printf '%s\n' 'Hasher and RPM checks'
    if ! command -v gear-hsh >/dev/null || ! command -v hsh >/dev/null || ! systemctl is-active --quiet hasher-privd; then
        result SKIP '7: isolated Hasher tools and service are unavailable'
        return
    fi
    if [[ -z ${LAB09_RPM_DIR:-} || -z ${LAB09_HASHER_DIR:-} ]]; then
        result FAIL '7: Hasher is present but the two RPM variants or isolated workdir are not configured'
        return
    fi
    local mode rpm_file workdir
    for mode in enabled disabled; do
        rpm_file=$(find "$LAB09_RPM_DIR/$mode" -maxdepth 1 -name 'inventory-lab09-[0-9]*.rpm' -print -quit)
        workdir="$LAB09_HASHER_DIR"
        if [[ -z $rpm_file || ! -d "$workdir/chroot" ]]; then
            result FAIL "7: $mode RPM or isolated Hasher root is missing"
            continue
        fi
        if ! rpm -qlp "$rpm_file" >"$scratch/rpm-files" || ! grep -Fxq /usr/bin/inventory-lab09 "$scratch/rpm-files" || ! grep -Fxq /usr/share/locale/ru/LC_MESSAGES/inventory-lab09.mo "$scratch/rpm-files"; then
            result FAIL "7: $mode RPM contents"
            continue
        fi
        local install_script="$scratch/install-$mode.sh"
        {
            printf '%s\n' '#!/bin/sh' 'set -e' 'rpm -e --nodeps inventory-lab09 || true' 'base64 -d > /tmp/inventory-lab09.rpm <<"RPMBASE64"'
            base64 <"$rpm_file"
            printf '%s\n' 'RPMBASE64' 'rpm -ivh /tmp/inventory-lab09.rpm'
        } >"$install_script" || { result FAIL "7: cannot prepare $mode RPM for Hasher"; continue; }
        chmod +x "$install_script" || { result FAIL "7: cannot prepare $mode Hasher install script"; continue; }
        if hsh-run --rooter --execute="$install_script" --workdir="$workdir" >"$scratch/hasher-install" 2>&1 &&
            hsh-run --workdir="$workdir" -- rpm -qf /usr/share/locale/ru/LC_MESSAGES/inventory-lab09.mo >"$scratch/hasher-owner" 2>&1 &&
            grep -q '^inventory-lab09-' "$scratch/hasher-owner" &&
            hsh-run --workdir="$workdir" -- env LC_ALL=ru_RU.UTF-8 LC_MESSAGES=ru_RU.UTF-8 LANGUAGE=ru_RU.UTF-8 /usr/bin/inventory-lab09 2 >"$scratch/hasher-ru" 2>&1 &&
            grep -Fxq '2 товара' "$scratch/hasher-ru" &&
            hsh-run --workdir="$workdir" -- env LC_ALL=C.UTF-8 LC_MESSAGES=C.UTF-8 LANGUAGE=C /usr/bin/inventory-lab09 2 >"$scratch/hasher-C" 2>&1 &&
            grep -Fxq '2 items' "$scratch/hasher-C" &&
            hsh-run --workdir="$workdir" -- env LC_ALL=en_US.UTF-8 LC_MESSAGES=en_US.UTF-8 LANGUAGE=en_US /usr/bin/inventory-lab09 2 >"$scratch/hasher-en" 2>&1 &&
            grep -Fxq '2 items' "$scratch/hasher-en"; then
            if [[ $mode == enabled ]]; then
                grep -Fxq 'Сводка проверки включена.' "$scratch/hasher-ru" || { result FAIL "7: $mode summary behavior"; continue; }
            else
                ! grep -Fxq 'Сводка проверки включена.' "$scratch/hasher-ru" || { result FAIL "7: $mode summary behavior"; continue; }
            fi
            result PASS "7: $mode RPM installed in Hasher; MO ownership and three locales verified"
        else
            result FAIL "7: $mode RPM installation, MO ownership or locale behavior in Hasher"
            sed -n '1,12p' "$scratch/hasher-install" "$scratch/hasher-owner" "$scratch/hasher-ru" "$scratch/hasher-C" "$scratch/hasher-en" 2>/dev/null
        fi
    done
}
run_check '1: required locale packages and three locales' check_locales
run_check '1: collation differs under C and Russian locales' check_collation
run_check '1: date and decimal formatting follow locale' check_formats
run_check '1: non-internationalized output is identical in three locales' check_initial_output
run_check '2: both gettext paths are traced and missing MO files return ENOENT' check_lookup_paths
run_check '3: POT, msginit, complete Russian PO and runtime translation' check_catalog
run_check '4: fuzzy, untranslated, obsolete, fallback, repair and make chain' check_updates
run_check '5: three Russian forms and two English forms match 19-value oracles' check_plural
run_check '6: Autotools gettext build and both summary configurations' check_autotools
run_check '8: final Russian catalog is complete, non-fuzzy and active' check_final_catalog
check_hasher_group
printf 'SUMMARY PASS=%d FAIL=%d SKIP=%d\n' "$pass" "$fail" "$skip"
(( fail == 0 ))
