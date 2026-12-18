#!/bin/bash
# 函数级二进制 diff：zlib 1.2.11 vs 1.2.12 的 deflate.o
set -u
cd "$(dirname "$0")"
WORK=/tmp/lab05-funcdiff
OUT=evidence
mkdir -p "$OUT"
rm -rf "$WORK"; mkdir -p "$WORK"

for v in 1.2.11 1.2.12; do
  tar xzf "vendor/zlib-$v.tar.gz" -C "$WORK"
  (
    cd "$WORK/zlib-$v"
    CFLAGS="-O2 -g" ./configure --static >/dev/null 2>&1
    make -j8 libz.a >/dev/null 2>&1
  ) || { echo "build $v failed"; exit 1; }
done

sizes() {
  nm -S --defined-only "$WORK/zlib-$1/deflate.o" 2>/dev/null |
  while read -r addr size type name; do
    case "$name" in
      deflate|deflateInit2_|deflate_slow|deflate_fast|deflate_stored|_tr_flush_block)
        printf '%-18s %6d\n' "$name" "$((16#$size))" ;;
    esac
  done | sort
}
insn() {
  insn_obj "$WORK/zlib-$1/deflate.o" "$2"
}
insn_obj() {
  objdump -d --disassemble="$2" "$1" 2>/dev/null |
    grep -cE '^\s*[0-9a-f]+:'
}

echo "# 函数级二进制 diff zlib 1.2.11 vs 1.2.12 (deflate.o, -O2)" | tee "$OUT/funcdiff.txt"
echo "" | tee -a "$OUT/funcdiff.txt"
sizes 1.2.11 > "$WORK/s11.txt"; sizes 1.2.12 > "$WORK/s12.txt"
echo "== nm -S 大小 ==" | tee -a "$OUT/funcdiff.txt"
join "$WORK/s11.txt" "$WORK/s12.txt" | awk '{printf "%-18s %6d -> %6d  (%+d)\n", $1, $2, $3, $3-$2}' | tee -a "$OUT/funcdiff.txt"

echo "" | tee -a "$OUT/funcdiff.txt"
echo "== 关键函数指令数 ==" | tee -a "$OUT/funcdiff.txt"
for f in deflate deflate_slow _tr_flush_block; do
  a=$(insn 1.2.11 "$f"); b=$(insn 1.2.12 "$f")
  printf "%-16s %5s -> %5s\n" "$f" "$a" "$b" | tee -a "$OUT/funcdiff.txt"
done

echo "" | tee -a "$OUT/funcdiff.txt"
echo "== trees.o 的 _tr_flush_block ==" | tee -a "$OUT/funcdiff.txt"
for v in 1.2.11 1.2.12; do
  read -r _ sz _ _ < <(nm -S --defined-only "$WORK/zlib-$v/trees.o" | awk '$4=="_tr_flush_block"')
  ins=$(insn_obj "$WORK/zlib-$v/trees.o" _tr_flush_block)
  printf "%-8s size=%5d insn=%4d\n" "$v" "$((16#$sz))" "$ins" | tee -a "$OUT/funcdiff.txt"
done
t11=$(nm -S --defined-only "$WORK/zlib-1.2.11/trees.o" | awk '$4=="_tr_flush_block"{print $2}')
t12=$(nm -S --defined-only "$WORK/zlib-1.2.12/trees.o" | awk '$4=="_tr_flush_block"{print $2}')

echo "" | tee -a "$OUT/funcdiff.txt"
echo "== DWARF 结构体成员 ==" | tee -a "$OUT/funcdiff.txt"
for v in 1.2.11 1.2.12; do
  n=$(objdump --dwarf=info "$WORK/zlib-$v/deflate.o" 2>/dev/null | grep -c 'sym_buf')
  printf "%-8s sym_buf 出现次数 = %s\n" "$v" "$n" | tee -a "$OUT/funcdiff.txt"
done

s11=$(awk '$1=="deflate"{print $2}' "$WORK/s11.txt")
s12=$(awk '$1=="deflate"{print $2}' "$WORK/s12.txt")
d11=$(objdump --dwarf=info "$WORK/zlib-1.2.11/deflate.o" 2>/dev/null | grep -c 'sym_buf')
d12=$(objdump --dwarf=info "$WORK/zlib-1.2.12/deflate.o" 2>/dev/null | grep -c 'sym_buf')

fail=0
[ -n "$s11" ] && [ -n "$s12" ] || { echo "nm 未取到 deflate 符号"; fail=1; }
if [ "$fail" = 0 ] && [ "$s11" = "$s12" ]; then echo "断言失败：deflate 大小应变化（缓冲布局重排）"; fail=1; fi
if [ "$d11" != "0" ]; then echo "断言失败：1.2.11 DWARF 不应出现 sym_buf"; fail=1; fi
if [ "$d12" = "0" ]; then echo "断言失败：1.2.12 DWARF 应出现 sym_buf 成员"; fail=1; fi
if [ -n "$t11" ] && [ "$t11" = "$t12" ]; then echo "说明：trees.o 的 _tr_flush_block 大小未变（修复在 deflate.c 缓冲布局 + 头文件宏内联，非该函数本身）" | tee -a "$OUT/funcdiff.txt"; fi

echo ""
if [ "$fail" = 0 ]; then
  echo "LAB05_FUNCDIFF: PASS (deflate $s11 -> $s12 字节; sym_buf 1.2.11=$d11 1.2.12=$d12)"
else
  echo "LAB05_FUNCDIFF: FAIL"
fi
exit "$fail"
