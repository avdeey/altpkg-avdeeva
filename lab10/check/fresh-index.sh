#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
workspace=$(mktemp -d /dev/shm/lab10-apt.XXXXXXXX)
trap 'rm -rf -- "$workspace"' EXIT
mkdir -p "$workspace"/{lists/partial,archives/partial,empty}
mirror=${LAB10_INDEX_BASE:-https://mirror.yandex.ru/altlinux}
for arch in x86_64 x86_64-i586 noarch; do
    printf 'rpm %s p11/branch/%s classic\n' "$mirror" "$arch"
done > "$workspace/sources.list"
options=(
    -o "Dir::Etc::SourceList=$workspace/sources.list"
    -o "Dir::Etc::SourceParts=$workspace/empty"
    -o "Dir::State::Lists=$workspace/lists"
    -o "Dir::Cache::archives=$workspace/archives"
    -o "Dir::Cache::pkgcache=$workspace/pkgcache.bin"
    -o "Dir::Cache::srcpkgcache=$workspace/srcpkgcache.bin"
    -o 'Acquire::ForceIPv4=true'
    -o 'Acquire::Retries=0'
    -o 'Acquire::https::Timeout=15'
)
if ! timeout 180 apt-get "${options[@]}" update > "$workspace/update.log" 2>&1; then
    cat "$workspace/update.log"
    if grep -Eiq 'timed out|could not connect|cannot initiate|network is unreachable|resolving' "$workspace/update.log"; then
        exit 75
    fi
    exit 1
fi
cat "$workspace/update.log"
printf '\n=== Fresh index files ===\n'
ls -lh "$workspace/lists"
for project in 'csvquote|csvheader|csv-quote' '^(nq|nqtail|nqterm)$'; do
    printf '\napt-cache search %s\n' "$project"
    apt-cache "${options[@]}" search "$project"
done
printf '\napt-cache show csvquote csvheader csv-quote nq nqtail nqterm\n'
result=0
apt-cache "${options[@]}" show csvquote csvheader csv-quote nq nqtail nqterm || result=$?
printf 'apt-cache show rc=%d\n' "$result"

if [[ ${1:-} == --assert-absent ]]; then
    for name in csvquote csvheader csv-quote; do
        search=$(apt-cache "${options[@]}" search "^$name$") || exit 1
        [[ -z $search ]] || exit 1
        if apt-cache "${options[@]}" show "$name" > "$workspace/show.log" 2>&1; then
            cat "$workspace/show.log"
            exit 1
        fi
        grep -Fq "Unable to locate package $name" "$workspace/show.log" || exit 1
    done
fi