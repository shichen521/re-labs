#!/usr/bin/env python3
"""从 stripped 二进制恢复算法常量后，用 meet-in-the-middle 解 6 字符 key。

重构算法（objdump 反汇编确认，cmp $0x5a3c1e7b）：
    h = 0; for c in key: h = (h*33 + ord(c)) mod 2^32
    return h == 0x5A3C1E7B

拆解（6 字符 = 前 3 + 后 3）：
    h3 = a*33^2 + b*33 + c
    h6 = h3*33^3 + (d*33^2 + e*33 + f)
先枚举后 3 建表，再枚举前 3 求 need = H - h3*33^3。
"""
import itertools
import subprocess
import sys
import string

TARGET = "./target"
H = 0x5A3C1E7B
CHARS = "".join(chr(i) for i in range(33, 127))

def main() -> int:
    p2 = pow(33, 2, 1 << 32)
    p3 = pow(33, 3, 1 << 32)

    back = {}
    for d, e, f in itertools.product(CHARS, repeat=3):
        v = (ord(d) * p2 + ord(e) * 33 + ord(f)) & 0xFFFFFFFF
        back.setdefault(v, (d, e, f))

    found = None
    for a, b, c in itertools.product(CHARS, repeat=3):
        h3 = (ord(a) * p2 + ord(b) * 33 + ord(c)) & 0xFFFFFFFF
        mid = (h3 * p3) & 0xFFFFFFFF
        need = (H - mid) & 0xFFFFFFFF
        if need in back:
            d, e, f = back[need]
            found = a + b + c + d + e + f
            break

    if not found:
        print("RESULT: FAIL no_key")
        return 1
    print("KEY:", found)

    out = subprocess.run([TARGET, found], stdout=subprocess.PIPE, text=True).stdout.strip()
    print("OUT:", out)
    ok = "OK{re_keygen_lab04}" in out
    print("RESULT:", "PASS" if ok else "FAIL")
    return 0 if ok else 1

if __name__ == "__main__":
    sys.exit(main())
