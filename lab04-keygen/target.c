#include <stdio.h>
#include <string.h>

/* 目标：6 字符口令，hash = h*33 + c，期望 0x5A3C1E7B */
static int check(const char *s) {
    if (strlen(s) != 6) return 0;
    unsigned h = 0;
    for (int i = 0; i < 6; i++) h = h * 33u + (unsigned char)s[i];
    return h == 0x5A3C1E7Bu;
}

int main(int argc, char **argv) {
    if (argc != 2) { puts("usage: target <key>"); return 1; }
    if (check(argv[1])) { puts("OK{re_keygen_lab04}"); return 0; }
    puts("WRONG");
    return 1;
}
