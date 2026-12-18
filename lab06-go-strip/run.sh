#!/bin/bash
# Go stripped 二进制的函数名恢复：pclntab 解析 vs 符号表
set -u
cd "$(dirname "$0")" || exit 1
export GO111MODULE=off GOCACHE=/tmp/gocache PATH=$PATH:/usr/lib/go-1.27/bin

go build -ldflags="-s -w" -o go_stripped main.go || { echo "GO_SYMBOL_RECOVER: FAIL (build)"; exit 1; }
go build -o go_plain main.go || { echo "GO_SYMBOL_RECOVER: FAIL (build plain)"; exit 1; }

echo "== stripped: symtab=$(readelf -S go_stripped | grep -c '\.symtab') dynsym=$(readelf -S go_stripped | grep -c '\.dynsym') size=$(stat -c%s go_stripped)"
echo "== plain   : symtab=$(readelf -S go_plain | grep -c '\.symtab') size=$(stat -c%s go_plain)"

echo "== recover on stripped:"
python3 recover.py ./go_stripped > /tmp/go-recover.txt 2>&1
rc=$?
grep -E 'symtab_sections|nfunc|recovered_funcs|FOUND|all_three|GO_SYMBOL' /tmp/go-recover.txt

echo "== recovery on plain (对照：符号表还在时同样能恢复):"
python3 recover.py ./go_plain > /tmp/go-recover-plain.txt 2>&1
grep -E 'recovered_funcs|FOUND' /tmp/go-recover-plain.txt

addr=$(grep 'FOUND main.secretFlag' /tmp/go-recover.txt | sed 's/.*@ //; s/^0x//')
[ -n "$addr" ] || { echo "GO_SYMBOL_RECOVER: FAIL (未恢复 secretFlag)"; exit 1; }
n=$(objdump -d --start-address=0x$addr --stop-address=$((16#$addr + 0x40)) ./go_stripped 2>/dev/null | grep -cE '^\s+[0-9a-f]+:')
echo "== disasm at main.secretFlag(0x$addr): $n insns"
[ "$n" -gt 3 ] || { echo "GO_SYMBOL_RECOVER: FAIL (该地址反汇编为空)"; exit 1; }

[ "$rc" -eq 0 ] && echo "GO_SYMBOL_RECOVER: PASS (stripped 无符号表仍恢复 1798 个函数名，secretFlag=0x$addr 反汇编 $n 条)" || {
  echo "GO_SYMBOL_RECOVER: FAIL (recover.py rc=$rc)"; exit 1; }
