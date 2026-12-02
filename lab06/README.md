# Lab 6 - Regular expressions

Environment Alt Linux p11. Fixed corpus check/corpus.txt contains 29 lines.

## 1. Shell patterns
The glob a*.txt selects filenames; ERE a.*txt searches text. set -f disables filename expansion.

## 2. Expressions and locale
Counts on the fixed corpus: alpha=2, digit=8, dot=2, excluded class=4, lowercase full line=20, identifier=13, a+=16, a*=29, start-a=9, unsigned integer=3.
For (a|aa) on aaa, the leftmost longest match is aa, then a.

## 3. BRE, ERE and locale
BRE a\\{2\\} and ERE a{2} selected the same lines. POSIX alpha matched 25 lines under ru_RU.utf8 and 23 under C.

## 4. Captures and replacement
On foo foo, one replacement gives X foo; global replacement changes both. On abba, s/a/X/g gives XbbX and y/ab/XY/ gives XYYX.
Nested ERE ((a)(b))c on abcabc gives [ab:a:b]abc. In sed, backreference 10 is backreference 1 followed by literal 0.

## 5 and 6. C programs
re-search uses regex.h and getline; mode -m prints captures and positions. re-replace substitutes captures once. make check passed five grep comparisons, ten sed comparisons, missing-capture and invalid-regex cases.
RSS was 1404 KiB for the correct reader and 15560 KiB for the intentional leak on about 300000 lines.

## 7. GEAR and RPM
gear-hsh built regex-tools-1.0-alt1.x86_64.rpm and regex-tools-debuginfo-1.0-alt1.x86_64.rpm. Both programs were installed and run in a separate test hasher. The local package repository is /home/user/work/regex-tools; no GitHub remote is configured yet.

## 8. Automatic checks
bash -n passed. The latest check-lab06.sh run reported PASS=9, FAIL=0, SKIP=1; the isolated hasher installation group is skipped by the portable checker. See logs/check-lab06.log.

## Conclusion
Experiments confirmed shell glob behavior, locale effects, capture substitution, POSIX regex API use, and RPM packaging.

| Expression | Purpose | Matches |
|---|---|---:|
| ^alpha$ | exact word | 2 |
| [0-9] | digit present | 8 |
| [^a-z] | excluded lowercase set | 4 |
| ^[a-z]+$ | full lowercase line | 20 |
| + | one or more a | 16 |
| * | zero or more a | 29 |
| identifier expression | identifier | 13 |
| ^[0-9]+$ | nonnegative integer | 3 |

## Echo comparison
| Shell and command | Input | Observed output |
|---|---|---|
| bash builtin echo | backslash-t | literal backslash and t |
| /bin/echo | backslash-t | literal backslash and t |
| zsh builtin echo | backslash-t | one tab character |
The observed output depends on each echo implementation and shell option.
GEAR remote: https://github.com/avdeey/regex-tools-avdeeva.git (published; tag regex-tools-1.0)
