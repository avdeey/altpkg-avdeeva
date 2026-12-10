CC = gcc
CFLAGS = -Wall -Wextra -std=c11 -O2
.PHONY: all check clean
all: re-search re-replace
re-search: re_search.c
	$(CC) $(CFLAGS) -o $@ $<
re-replace: re_replace.c
	$(CC) $(CFLAGS) -o $@ $<
check: all
	@set -eu; for re in '^[0-9]+$$' '^[[:alpha:]_][[:alnum:]_]*$$' '(foo|red)' 'a{2}' 'foo.*bar'; do \
	  ./re-search "$$re" < ../check/corpus.txt > /tmp/lab06-own; \
	  grep -E "$$re" ../check/corpus.txt > /tmp/lab06-ref || test $$? -eq 1; \
	  diff -u /tmp/lab06-ref /tmp/lab06-own; \
	done; echo 'PASS search comparisons (5 expressions)'
	@set -eu; compare() { \
	  re=$$1; rep=$$2; text=$$3; \
	  actual=$$(./re-replace "$$re" "$$rep" "$$text"); \
	  expected=$$(printf '%s\n' "$$text" | sed -E "s/$$re/$$rep/"); \
	  test "$$actual" = "$$expected"; \
	}; \
	compare 'foo' 'X' 'foo bar'; \
	compare '([a-z]+)-([0-9]+)' '\2:\1' 'item-42'; \
	compare '((ab)c)' '\2-\1' 'abcabc'; \
	compare 'foo' 'X' 'bar'; \
	compare '(a)' '\1\1' 'aba'; \
	compare 'x*' 'Z' 'abc'; \
	compare '([0-9]+)' 'n=\1' 'id42'; \
	compare '(cat)' '<\1>' 'cat dog cat'; \
	compare '([A-Z]+)' '\1!' 'ABC'; \
	compare 'ab' '\\' 'zabz'; \
	echo 'PASS replacement comparisons (10 cases)'
	@if ./re-replace '(foo)' '\2' foo >/dev/null 2>&1; then echo 'FAIL missing group'; exit 1; else echo 'PASS missing group error'; fi
	@if ./re-replace '(' X foo >/dev/null 2>&1; then echo 'FAIL invalid regex'; exit 1; else echo 'PASS invalid regex error'; fi
clean:
	rm -f re-search re-replace
