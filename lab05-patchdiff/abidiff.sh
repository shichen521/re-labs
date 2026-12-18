#!/bin/bash
# zlib 1.2.11 vs 1.2.12：静态库 ABI 级符号 diff（全局符号名 + 大小）
set -u
cd "$(dirname "$0")" || exit 1
W=/tmp/lab05-abidiff
rm -rf "$W"; mkdir -p "$W"

for v in 1.2.11 1.2.12; do
  tar xzf "vendor/zlib-$v.tar.gz" -C "$W"
  (cd "$W/zlib-$v" && CFLAGS="-O2" ./configure --static >/dev/null 2>&1 && make -j8 libz.a >/dev/null 2>&1) || {
    echo "LAB05_ABIDIFF: FAIL (build $v)"; exit 1; }
done

# nm -S 输出：地址 大小 类型 名字；只取全局已定义符号
syms() { nm -g --defined-only -S "$1" 2>/dev/null | awk 'NF>=4 {print $4, $2}' | sort -u; }
syms "$W/zlib-1.2.11/libz.a" > "$W/syms-1.2.11.txt"
syms "$W/zlib-1.2.12/libz.a" > "$W/syms-1.2.12.txt"

cut -d' ' -f1 "$W/syms-1.2.11.txt" | sort -u > "$W/names-1.2.11.txt"
cut -d' ' -f1 "$W/syms-1.2.12.txt" | sort -u > "$W/names-1.2.12.txt"
comm -23 "$W/names-1.2.11.txt" "$W/names-1.2.12.txt" > "$W/removed.txt"
comm -13 "$W/names-1.2.11.txt" "$W/names-1.2.12.txt" > "$W/added.txt"

echo "== global symbols: 1.2.11=$(wc -l < "$W/syms-1.2.11.txt") 1.2.12=$(wc -l < "$W/syms-1.2.12.txt")"
echo "== added ($(wc -l < "$W/added.txt")):"; sed 's/^/   + /' "$W/added.txt" | head -20
echo "== removed ($(wc -l < "$W/removed.txt")):"; sed 's/^/   - /' "$W/removed.txt" | head -20

changed=$(awk 'NR==FNR{a[$1]=$2;next} ($1 in a) && a[$1]!=$2 {print $1, a[$1], $2}' "$W/syms-1.2.11.txt" "$W/syms-1.2.12.txt" | wc -l)
echo "== size_changed=$changed"
awk 'NR==FNR{a[$1]=$2;next} ($1 in a) && a[$1]!=$2 {print "   " $1, a[$1], "->", $2}' "$W/syms-1.2.11.txt" "$W/syms-1.2.12.txt" | head -10

grep -qx 'crc32_combine_gen' "$W/added.txt" || { echo "LAB05_ABIDIFF: FAIL (未发现 crc32_combine_gen 新增)"; exit 1; }
[ "$(wc -l < "$W/removed.txt")" -eq 0 ] || { echo "LAB05_ABIDIFF: FAIL (有全局符号被删除，破坏 ABI)"; exit 1; }
echo "LAB05_ABIDIFF: PASS (added=$(wc -l < "$W/added.txt") removed=0 size_changed=$changed)"
