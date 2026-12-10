#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
int main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "usage: %s ARG\n", argv[0]);
        return 1;
    }
    srand((unsigned)getpid());
    printf("arg=%s\n", argv[1]);
    for (int i = 0; i < 5; ++i)
        printf("%d\n", rand());
    return 0;
}
