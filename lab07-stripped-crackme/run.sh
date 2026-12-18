#!/bin/bash
# 第 45 轮逆向：stripped crackme 静态还原（.data 字节表 + XOR 掩码 → 还原口令）
set -u
BASE="$(cd "$(dirname "$0")" && pwd)"
T=/tmp/lab07
rm -rf "$T"; mkdir -p "$T"
cd "$BASE" || exit 0

cat > "$T/crack.c" <<'EOF'
#include <stdio.h>
#include <string.h>
volatile unsigned char enc[7] = { 'S'^0x5a, 'e'^0x5a, 'c'^0x5a, 'r'^0x5a, 'e'^0x5a, 't'^0x5a, 0 };
int main(void) {
    char in[64];
    if (!fgets(in, sizeof in, stdin)) return 1;
    in[strcspn(in, "\n")] = 0;
    unsigned char key[7];
    for (int i = 0; i < 6; i++) key[i] = enc[i] ^ 0x5a;
    key[6] = 0;
    if (strcmp(in, (char *)key) == 0) { puts("KEY_OK: CRACKME_STATIC_PASS"); return 0; }
    puts("KEY_BAD"); return 1;
}
EOF
gcc -O0 -s -o "$T/crackme" "$T/crack.c" || { echo "LAB07_CRACKME: SKIP (gcc)"; exit 0; }
echo "== nm (stripped): $(nm "$T/crackme" 2>&1 | head -1)"
echo "== .data 字节表:"
objdump -s -j .data "$T/crackme" | head -5

python3 - "$T/crackme" <<'PY'
import sys
raw = open(sys.argv[1], 'rb').read()
hits = []
for off in range(len(raw) - 7):
    win = raw[off:off+6]
    cand = ''.join(chr(b ^ 0x5a) for b in win)
    if cand.isalpha() and cand[0].isupper() and all(c.islower() for c in cand[1:]) and raw[off+6] == 0:
        hits.append((off, cand))
print('scan_hits =', [(hex(o), c) for o, c in hits[:6]])
if not hits:
    print('no candidate'); sys.exit(1)
key = hits[0][1]
print('derived_key =', key)
open('/tmp/lab07/key.txt','w').write(key)
PY

KEY=$(cat /tmp/lab07/key.txt)
OUT=$(printf '%s\n' "$KEY" | "$T/crackme")
echo "try '$KEY' -> $OUT"
case "$OUT" in *KEY_OK*) echo "LAB07_CRACKME: PASS (静态还原 key=$KEY)"; exit 0;; esac
echo "LAB07_CRACKME: FAIL"
exit 1
