#!/usr/bin/env python3
import itertools, string

CHARS = string.ascii_letters + string.digits
P2 = pow(33, 2, 1 << 32)
P3 = pow(33, 3, 1 << 32)

def h6(s):
    h = 0
    for ch in s:
        h = (h * 33 + ord(ch)) & 0xFFFFFFFF
    return h

# 用已知 key 生成 H，再跑同一 MITM 逻辑看能否找到 preimage
key = "Kp9xZ2"
H = h6(key)
print("known key", key, "H", hex(H))

back = {}
for d, e, f in itertools.product(CHARS, repeat=3):
    back[(ord(d) * P2 + ord(e) * 33 + ord(f)) & 0xFFFFFFFF] = d + e + f

found = None
for a, b, c in itertools.product(CHARS, repeat=3):
    h3 = (ord(a) * P2 + ord(b) * 33 + ord(c)) & 0xFFFFFFFF
    need = (H - (h3 * P3 & 0xFFFFFFFF)) & 0xFFFFFFFF
    if need in back:
        found = a + b + c + back[need]
        break
print("found", found, "hash", hex(h6(found)) if found else None, "match", found and h6(found) == H)
