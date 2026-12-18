# re-labs — small, reproducible reverse-engineering labs

Six self-contained labs that show a complete path from a stripped/synthetic binary to an explained result. All targets are synthetic; nothing here is a real commercial binary or a malware sample.

Requirements: Linux or WSL2 with `bash`, `gcc`, `python3`, `binutils` (`nm`, `objdump`, `readelf`), `go` (for lab06 only), and `zlib` source tarballs vendored in `lab05-patchdiff/vendor/`.

| Lab | Topic | Run |
|---|---|---|
| [lab02-crackme](lab02-crackme/) | Static XOR password check: recover an 8-byte key from constants | `gcc -O0 -s -o /tmp/crackme crackme.c` |
| [lab03-hook](lab03-hook/) | Dynamic I/O observation of `base64` with an `LD_PRELOAD` stdio hook | `bash run.sh` |
| [lab04-keygen](lab04-keygen/) | Recover a 6-char password from a hash-style comparison constant | `bash run.sh` |
| [lab05-patchdiff](lab05-patchdiff/) | Patch-diff zlib 1.2.11 vs 1.2.12 for CVE-2018-25032: ASan crash, function diff, ABI diff | `bash run.sh && bash funcdiff.sh && bash abidiff.sh` |
| [lab06-go-strip](lab06-go-strip/) | Recover Go function names from a stripped binary's `.gopclntab` | `bash run.sh` |
| [lab07-stripped-crackme](lab07-stripped-crackme/) | Static recovery of a stripped `crackme` password from `.data` + XOR scan | `bash run.sh` |

## What each lab demonstrates

- **lab02**: a small stripped executable still leaks its table in `.rodata`; the check is `byte ^ 0x5a`.
- **lab03**: hooks for `fread_unlocked`, `fwrite_unlocked`, `read`, and `write` verify the exact stdin/stdout bytes of `base64`.
- **lab04**: `keygen.py` uses meet-in-the-middle over the 6-character space to find the input matching `h = h * 33 + c` against `0x5A3C1E7B`.
- **lab05**: builds both zlib versions with AddressSanitizer; 1.2.11 crashes reading before `static_dtree` in `trees.c:1091` while 1.2.12 exits cleanly. `funcdiff.sh` compares symbol sizes/instruction counts and DWARF `sym_buf`, and `abidiff.sh` compares exported ABI changes. The vendored tarballs are from zlib.net and retain their upstream licenses.
- **lab06**: `recover.py` parses Go's `.gopclntab` (supports the modern magic) and recovers 1798 function names from a `-s -w` stripped binary, then disassembles `main.secretFlag` at the recovered address.
- **lab07**: compiles a stripped crackme, scans its bytes for a 6-byte uppercase-Name XOR table, derives the password, and validates it against the binary.

## Notes

- `lab05` requires the `-fsanitize=address` support in `gcc`; on failure check `gcc --version` and the build output.
- `lab06` expects a `go` toolchain whose output uses the `.gopclntab` format parsed by `recover.py` (Go 1.20+ style magic is handled).
- `lab07` locates its own directory at runtime; no absolute paths are required.
- `abidiff.sh` may report version-dependent ABI differences; inspect its output rather than assuming a fixed count.
- All labs are synthetic and intended for learning and authorized testing only.

## License

MIT — see [LICENSE](LICENSE).
