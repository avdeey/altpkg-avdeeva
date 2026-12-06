#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <string.h>
#include <unistd.h>

int unlink(const char *path)
{
    static int (*real_unlink)(const char *);
    if (!real_unlink)
        real_unlink = dlsym(RTLD_NEXT, "unlink");
    if (strstr(path, "keep")) {
        errno = EPERM;
        return -1;
    }
    return real_unlink(path);
}