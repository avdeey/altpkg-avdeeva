#include <stdio.h>
static void leaf(void) { puts("stack-trace-demo"); }
int main(void) { leaf(); return 0; }
