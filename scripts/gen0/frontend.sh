#!/bin/sh
# scripts/gen0/frontend.sh [jobs]: the first luna of docker's gen 0, with no luna and no xmake
# (internals/specs/luna-only-build.md, decision 6). gen 0's compiler (build/gen0/clang, from scripts/gen0/build.sh)
# compiles the C of luna that `luna task frontend` listed (build/gen/frontend.units: the sources were generated and
# fetched by whatever luna was at hand, and every object is made here) and links it with the backend into ./luna,
# the gen 1 that `luna build` and `luna task bootstrap` take over.
set -eu
cd "$(dirname "$0")/.."/..
root="$(pwd)"
jobs="${1:-${LUNA_JOBS:-2}}"
units=build/gen/frontend.units
[ -f "$units" ] || { echo "frontend.sh: $units is missing: run 'luna task frontend' first" >&2; exit 1; }
export cc="$root/build/gen0/clang"
export objs="$root/build/gen1/objs"
rm -rf "$root/build/gen1"
mkdir -p "$objs"
jobfile="$root/build/gen1/jobs"
: > "$jobfile"
n=0
while IFS='|' read -r defines includes flags files; do
    for file in $files; do
        n=$((n + 1))
        printf '%s|%s|%s|%s|%s\n' "$n" "$defines" "$includes" "$flags" "$file" >> "$jobfile"
    done
done < "$units"
echo "== compiling $n files with gen 0, $jobs at a time =="
xargs -P "$jobs" -I{} sh scripts/gen0/compile_unit.sh '{}' < "$jobfile"
host="$(ls -d "$root"/lib/luna/host/*/ | head -n 1)"
rm -f "$root/luna"
"$root/build/gen0/clang++" -static -o "$root/luna" "$objs"/*.o -L"$host" -lluna_backend -l:libstdc++.a -lunwind
"$root/luna" version --verbose
echo "ok: $root/luna is gen 1 (compiled by docker's gen 0)"
