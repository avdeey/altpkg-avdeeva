#include <stdio.h>

int main(void)
{
    puts("Welcome to the inventory.");
    puts("The old manifest is archived.");
    for (unsigned long count = 1; count <= 3; ++count)
        printf("Item count: %lu\n", count);
    return 0;
}
