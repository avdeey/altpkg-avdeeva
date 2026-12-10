#include <stdio.h>

#include "app.h"

void print_line(const char *text)
{
    printf("%u: %s\n", ++line_count, text);
}

void print_help(void)
{
    fprintf(stderr,
            "multiapp %s\nUsage: multiapp TEXT [TEXT ...]\n",
            APP_VERSION);
}
