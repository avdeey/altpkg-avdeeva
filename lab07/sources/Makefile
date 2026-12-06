.PHONY: check check-move check-task7 check-task7-normal
check: check-move check-task7
check-move:
	cd ../.. && bash lab07/check/test-move-injection.sh
check-task7:
	cd ../.. && bash lab07/check/test-task7.sh
check-task7-normal:
	cd ../.. && ./lab07/sources/task7-signals && diff -u lab07/check/task7-normal.expected task7.log
