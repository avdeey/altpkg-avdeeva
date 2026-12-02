#include <errno.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>

int progress(int first, int last, int step)
{
    long long value = first;
    unsigned long long index = 0;

    for (; step > 0 ? value <= last : value >= last; value += step) {
        long long term = value;
        printf("%lld\n", term);
        ++index;
    }
    return 0;
}

int main(int argc, char **argv)
{
    int args[] = {0, 0, 1};

    if (argc == 1) {
        puts("Usage: progression LAST | FIRST LAST [STEP]");
        return 0;
    }
    if (argc > 4)
        return 2;

    for (int i = 1; i < argc; ++i) {
        char *end;
        errno = 0;
        long value = strtol(argv[i], &end, 10);
        if (errno || end == argv[i] || *end || value < INT_MIN || value > INT_MAX)
            return 2;
        args[argc == 2 ? 1 : i - 1] = (int)value;
    }
    if (args[2] == 0)
        return 2;

    return progress(args[0], args[1], args[2]);
}
