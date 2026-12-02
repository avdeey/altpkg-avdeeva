SHELL := /bin/bash
.SHELLFLAGS := -o pipefail -c
CC ?= gcc
GDB ?= gdb
BUILD ?= build
EXPECTED ?= ../check/gdb.expected
.PHONY: all check clean
all: $(BUILD)/progression
$(BUILD)/progression: progression.c
	mkdir -p $(BUILD)
	$(CC) -O0 -g -Wall -Wextra $< -o $@
check: all
	LC_ALL=C $(GDB) -nx -q -batch -iex 'set debuginfod enabled off' -x ../gdb/conditional.gdb $(BUILD)/progression > $(BUILD)/conditional.log 2>&1
	LC_ALL=C $(GDB) -nx -q -batch -iex 'set debuginfod enabled off' -x ../gdb/range.gdb $(BUILD)/progression > $(BUILD)/range.log 2>&1
	grep -h '^CHECK ' $(BUILD)/conditional.log $(BUILD)/range.log > $(BUILD)/gdb.actual
	diff -u $(EXPECTED) $(BUILD)/gdb.actual
clean:
	$(RM) $(BUILD)/progression $(BUILD)/conditional.log $(BUILD)/range.log $(BUILD)/gdb.actual
