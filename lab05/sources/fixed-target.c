#include <stdio.h>
static void change(int *target, int amount)
{
    *target += amount;
}
static int calculate(int base, int amount)
{
    int result = base;
    change(&result, amount);
    return result;
}
int main(void)
{
    printf("%d\n", calculate(10, 5));
    return 0;
}
