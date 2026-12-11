all: lab10-patchdemo

lab10-patchdemo: main.c
	$(CC) $(CPPFLAGS) $(CFLAGS) $(LDFLAGS) -o $@ main.c $(LDLIBS)

install: lab10-patchdemo
	install -D -m 755 lab10-patchdemo "$(DESTDIR)$(bindir)/lab10-patchdemo"
