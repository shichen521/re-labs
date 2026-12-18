#!/usr/bin/env bash
# 静态恢复算法常量 → 写 keygen 解出口令 → 跑通二进制
set -e
cd "$(dirname "$0")"
gcc -O2 -s -o target target.c
echo "== 从反汇编恢复的比较常量 =="
objdump -d target | grep -E '5a3c1e7b|5A3C1E7B' | head -3 || true
out=$(python3 keygen.py)
echo "$out"
grep -q 'RESULT: PASS' <<<"$out"
echo "RE_KEYGEN: PASS"
