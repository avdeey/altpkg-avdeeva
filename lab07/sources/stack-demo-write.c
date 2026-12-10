#include <unistd.h>
static void leaf(void) { write(1, "stack-trace-demo\n", 17); }
int main(void) { leaf(); return 0; }
