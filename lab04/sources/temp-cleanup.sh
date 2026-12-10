#!/bin/bash
set -u

temp=$(mktemp "${TMPDIR:-/tmp}/lab04-temp.XXXXXX") || exit 1
trap 'rm -f -- "$temp"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

printf 'sample data\n' >"$temp" || exit 1
printf 'PID=%s FILE=%s\n' "$$" "$temp"
printf 'Press Enter to finish.\n'
read -r answer || exit 1

case ${1:-ok} in
    ok) exit 0 ;;
    error) exit 2 ;;
    *) exit 64 ;;
esac
