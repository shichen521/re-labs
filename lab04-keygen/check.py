#!/usr/bin/env python3
"""校验哈希公式：在 4 字符字母表上暴力，找 H 命中者并用二进制确认。"""
import itertools, subprocess

H = 0x5A3C1E7B
alpha = "abc123"

def h6(s):
    h = 0
    for ch in s:
        h = (h * 33 + ord(ch)) & 0xFFFFFFFF
    return h

cands = [''.join(p) for p in itertools.product(alpha, repeat=6) if h6(''.join(p)) == H]
print("cands:", cands[:5], "count", len(cands))
for c in cands[:5]:
    out = subprocess.run(["./target", c], stdout=subprocess.PIPE, text=True).stdout.strip()
    print(c, "->", out)
