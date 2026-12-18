#include <stdio.h>
#include <string.h>
/* crackme: 输入 8 位口令，逐字符 XOR 0x5A 后与目标表比较 */
static const unsigned char tbl[8] = { 0x3a,0x0f,0x36,0x2d,0x3e,0x0f,0x36,0x2b };
int main(int argc, char **argv) {
    if (argc != 2) { puts("usage: crackme <password>"); return 2; }
    const char *p = argv[1];
    if (strlen(p) != 8) { puts("bad length"); return 1; }
    for (int i = 0; i < 8; i++) {
        if (((unsigned char)p[i] ^ 0x5a) != tbl[i]) { puts("nope"); return 1; }
    }
    puts("FLAG{re_lab02_ok}");
    return 0;
}