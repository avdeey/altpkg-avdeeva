#!/bin/sh
output=$(./keyscan </dev/null 2>&1)
status=$?
test $status -ne 0 || exit 1
printf '%s' "$output" | grep -q 'standard input is not a terminal'