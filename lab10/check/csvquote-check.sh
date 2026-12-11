#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
csvquote=$(command -v "${1:-csvquote}")
csvquote=$(realpath "$csvquote")
header=${2:-}
if [[ -n $header ]]; then header=$(realpath "$header"); fi
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
cd "$scratch"
mkdir other
printf 'name,notes\nAda,"one,two\nthree"\n' > input.csv
printf 'name,notes\nAda,"one\037two\036three"\n' > encoded.expected
for directory in "$scratch" "$scratch/other"; do
    (
        cd "$directory"
        "$csvquote" "$scratch/input.csv" > "$scratch/encoded.actual"
        cmp "$scratch/encoded.expected" "$scratch/encoded.actual"
        "$csvquote" -u "$scratch/encoded.actual" > "$scratch/decoded.actual"
        cmp "$scratch/input.csv" "$scratch/decoded.actual"
        printf 'csvquote round trip and encoded bytes: %s\n' "$directory"
    )
done
if [[ -n $header ]]; then
    printf '"first,last",second\nAda,42\n' > "$scratch/input with spaces.csv"
    printf '     1\t"first,last"\n     2\tsecond\n' > "$scratch/header.expected"
    (
        cd "$scratch/other"
        PATH=/usr/bin:/bin "$header" "$scratch/input with spaces.csv" > "$scratch/header.actual"
        cmp "$scratch/header.expected" "$scratch/header.actual"
    )
    printf 'csvheader works from a different directory and with spaces in the filename\n'
fi
