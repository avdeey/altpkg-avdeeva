CC = gcc
AR = ar
CFLAGS = -Wall -Wextra -g
OBJ = main.o output.o counter.o
PIC = output.pic.o counter.pic.o
APPS = multiapp-obj multiapp-static multiapp-shared multiapp-fullstatic

.PHONY: all clean distclean test
.SECONDARY: $(OBJ) $(PIC)

all: $(APPS)

$(OBJ): app.h
%.o: %.c
	$(CC) $(CFLAGS) -c $< -o $@

%.pic.o: %.c
	$(CC) $(CFLAGS) -fPIC -c $< -o $@

multiapp-obj: $(OBJ)
	$(CC) -o $@ $^

libmessage.a: libmessage.a(output.o) libmessage.a(counter.o)
libmessage.a(output.o): output.o
libmessage.a(counter.o): counter.o

multiapp-static: main.o libmessage.a
	$(CC) -L. -Wl,-Bstatic -o $@ main.o -lmessage -Wl,-Bdynamic

libmessage.so: $(PIC)
	$(CC) -shared -o $@ $^

multiapp-shared: main.o libmessage.so
	$(CC) -L. -o $@ main.o -lmessage

multiapp-fullstatic: $(OBJ)
	$(CC) -static -o $@ $^

test:
	mkdir -p test-output
	./multiapp-obj > test-output/obj-none.out 2>&1
	./multiapp-obj one > test-output/obj-one.out 2>&1
	./multiapp-obj alpha beta gamma > test-output/obj-three.out 2>&1
	./multiapp-static > test-output/static-none.out 2>&1
	./multiapp-static one > test-output/static-one.out 2>&1
	./multiapp-static alpha beta gamma > test-output/static-three.out 2>&1
	LD_LIBRARY_PATH=. ./multiapp-shared > test-output/shared-none.out 2>&1
	LD_LIBRARY_PATH=. ./multiapp-shared one > test-output/shared-one.out 2>&1
	LD_LIBRARY_PATH=. ./multiapp-shared alpha beta gamma > test-output/shared-three.out 2>&1
	cmp test-output/obj-none.out test-output/static-none.out
	cmp test-output/obj-none.out test-output/shared-none.out
	cmp test-output/obj-one.out test-output/static-one.out
	cmp test-output/obj-one.out test-output/shared-one.out
	cmp test-output/obj-three.out test-output/static-three.out
	cmp test-output/obj-three.out test-output/shared-three.out

clean:
	rm -f *.o *.pic.o

distclean: clean
	rm -f *.a *.so multiapp multiapp-split multiapp-traced multiapp-make $(APPS)
	rm -f test-output/*.out
	rmdir test-output
