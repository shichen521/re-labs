#include <unistd.h>
int main(void)
{
    char b[16];
    ssize_t n = read(0, b, sizeof b);
    if (n > 0) write(1, "OK\n", 3);
    return 0;
}
