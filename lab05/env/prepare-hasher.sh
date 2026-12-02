#!/bin/bash
set -euo pipefail

workdir=$HOME/lab05-hasher/debugger
packages=(gdb gdb-common)
mode=()
pair=()
prepare_only=0

while (($#)); do
    case $1 in
        --workdir) workdir=${2:?Missing workdir}; shift 2 ;;
        --package) packages+=("${2:?Missing package}"); shift 2 ;;
        --number) pair=("--number=${2:?Missing number}"); shift 2 ;;
        --rooter) mode=(--rooter); shift ;;
        --prepare-only) prepare_only=1; shift ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; exit 2 ;;
    esac
done

mkdir -p -- "$workdir"
if hsh-run "${pair[@]}" --workdir="$workdir" -- rpm -q rpm >/dev/null 2>&1; then
    printf 'Using existing environment: %s\n' "$workdir"
elif [[ -d $workdir/chroot ]]; then
    printf 'Existing chroot is incomplete: %s\n' "$workdir" >&2
    exit 1
else
    printf 'Creating environment: %s\n' "$workdir"
    hsh --init "${pair[@]}" --workdir="$workdir"
fi

if ! hsh-run "${pair[@]}" --workdir="$workdir" -- rpm -q "${packages[@]}"; then
    hsh-install "${pair[@]}" --workdir="$workdir" "${packages[@]}"
    hsh-run "${pair[@]}" --workdir="$workdir" -- rpm -q "${packages[@]}"
fi

hsh-run "${pair[@]}" --workdir="$workdir" --rooter -- tee /etc/resolv.conf < /etc/resolv.conf > /dev/null
if ((!prepare_only)); then
    exec hsh-shell "${pair[@]}" --workdir="$workdir" --mountpoints=/proc "${mode[@]}"
fi
