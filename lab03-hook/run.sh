#!/usr/bin/env bash
# 动态观测 base64：LD_PRELOAD hook stdio，验证输入/输出字节。
set -u
cd "$(dirname "$0")"
fail=0

gcc -O1 -shared -fPIC -o hook.so hook.c -ldl || { echo "BUILD FAIL"; exit 1; }

out=$(printf 'abc' | LD_PRELOAD="$PWD/hook.so" /usr/bin/base64 -w0 2>hook.log)
rc=$?
echo "stdout=$out rc=$rc"
grep -q 'HOOK fread_unlocked stdin' hook.log || { echo "FAIL: no stdin hook"; fail=1; }
grep -q 'HOOK fwrite_unlocked stdout' hook.log || { echo "FAIL: no stdout hook"; fail=1; }
grep -q 'data=YWJj' hook.log || { echo "FAIL: encoded payload not observed"; fail=1; }
[ "$out" = "YWJj" ] || { echo "FAIL: wrong base64 output"; fail=1; }

echo "--- hook.log ---"
sed -n '1,8p' hook.log
[ "$fail" -eq 0 ] && echo "HOOK_LAB03: PASS" || echo "HOOK_LAB03: FAIL"
exit $fail
