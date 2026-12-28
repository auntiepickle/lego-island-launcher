#!/usr/bin/env bash
# Rebuilds bin/cdfiles for Linux and Windows. Needs only Zig 0.17.1
# (https://ziglang.org/download/) as "zig" on PATH or in $ZIG.
set -euo pipefail
cd "$(dirname "$0")"; ZIG=${ZIG:-zig}; S="cdfiles.c third_party/miniz.c"
"$ZIG" cc -target x86_64-linux-musl -static -O2 -s -o ../bin/cdfiles $S
"$ZIG" cc -target x86_64-windows-gnu -O2 -s -o ../bin/cdfiles.exe $S
rm -f ../bin/*.pdb
