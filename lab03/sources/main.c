#include <stdio.h>

#include "app.h"

int main(int argc, char **argv)
{
    int i;

    if (argc == 1) {
        print_help();
        return 0;
    }

    puts("BEGIN");
    for (i = 1; i < argc; i++) {
        print_line(argv[i]);
    }
    puts("END");
    return 0;
}
