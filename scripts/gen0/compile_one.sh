#!/bin/sh
# scripts/gen0/compile_one.sh '<source.cpp>|<tablegen dir>': one C++ file of the backend (called by build.sh through
# xargs, which gives it root, objs, cxx and backend in the environment). The object is kept when it is newer.
set -eu
cpp="${1%%|*}"
tblgen="${1#*|}"
obj="$objs/$(printf '%s' "$cpp" | cksum | cut -d' ' -f1)_$(basename "$cpp" .cpp).o"
if [ -f "$obj" ] && [ "$obj" -nt "$cpp" ]; then exit 0; fi
# shellcheck disable=SC2086
"$cxx" -std=c++17 -O2 -DNDEBUG -w -I"$root/src/backend" ${tblgen:+-I"$tblgen"} -I"$(dirname "$cpp")" \
    -isystem "$backend/include" -c "$cpp" -o "$obj.part"
mv "$obj.part" "$obj"
