#!/bin/sh
# Runs INSIDE the scripts/gen0/Dockerfile container (`luna task gen0 -- --docker`, or scripts/ci/gen0_docker.sh
# where there is no luna yet), with the repo mounted at the same absolute path. No xmake, no earlier luna: the
# container's own compiler and nothing else (internals/specs/luna-only-build.md).
#
#   1. Builds static LLD against Alpine's LLVM (only once).
#   2. Compiles the backend (luna's glue, Clang's cc1 and the LLVM tools) and joins it with LLVM, Clang and LLD
#      into the host bundle, then links the gen 0 compiler (build/gen0/luna), and checks that it is static.
set -eu

root="$(pwd)"
jobs="${LUNA_JOBS:-2}"
llvm="$LUNA_LLVM_ROOT"
llvm_tag="$(awk '$1 == "llvm-tag" { print $2 }' scripts/alpine.lock)"
src="$root/.downloads/llvm-project-${llvm_tag#llvmorg-}"
# What luna takes from the LLVM clone: LLD's sources and, compiled unchanged
# into the backend, Clang's cc1_main/cc1as_main and the LLVM tools.
llvm_paths="lld cmake libunwind/include clang/tools/driver llvm/tools/llvm-ar llvm/tools/llvm-nm llvm/tools/llvm-objcopy llvm/tools/llvm-readobj"
backend="$root/vendor/backend"

# --- 0. scripts/alpine.lock ---------------------------------------------------
# If it changed, everything derived from the previous image is regenerated:
# LLD and the headers, the host bundle, gen 0 and the target bundles (those
# of other architectures are reinstalled with `luna task bundle -- <arch>`).
lock_sum="$(sha256sum scripts/alpine.lock | cut -d' ' -f1)"
stamp="$root/build/alpine.lock.sha256"
if [ "$(cat "$stamp" 2>/dev/null)" != "$lock_sum" ]; then
    echo "== scripts/alpine.lock changed: regenerating gen 0 =="
    rm -rf "$backend" "$root/build/lld" "$root/build/gen0" \
           "$root/lib/clang" "$root/lib/luna"
    mkdir -p "$root/build"
    echo "$lock_sum" > "$stamp"
fi

# --- 1. LLD -------------------------------------------------------------------
# Only lld/, cmake/ and libunwind/include from the monorepo (sparse clone: a
# few MB instead of 159). Recipe based on Alpine's lld22 APKBUILD, but with
# static libs and only the components luna uses. The rest of $llvm_paths
# is compiled unchanged into the backend.
if [ ! -f "$backend/.complete" ] || [ ! -f "$backend/lib/liblldMachO.a" ]; then
    if [ ! -d "$src/lld" ]; then
        rm -rf "$src"
        git clone --quiet --depth 1 --filter=blob:none --sparse \
            --branch "$llvm_tag" https://github.com/llvm/llvm-project.git "$src"
        git -C "$src" sparse-checkout set $llvm_paths
    fi

    cmake -S "$src/lld" -B "$root/build/lld" -G Ninja -Wno-dev \
        -DCMAKE_BUILD_TYPE=Release \
        -DLLD_BUILT_STANDALONE=ON \
        -DLLVM_DIR="$llvm/lib/cmake/llvm" \
        -DBUILD_SHARED_LIBS=OFF \
        -DLLVM_INCLUDE_TESTS=OFF
    ninja -C "$root/build/lld" -j "$jobs" lldELF lldCommon lldCOFF lldMinGW lldMachO

    # The LLVM/Clang libs stay in the image (no need to duplicate ~2.5 GB on
    # disk); only LLD's libs and the headers come out here, so that clangd on
    # the host finds them too.
    rm -rf "$backend"
    mkdir -p "$backend/lib" "$backend/include"
    cp "$root/build/lld/lib/liblldELF.a" "$root/build/lld/lib/liblldCommon.a" "$root/build/lld/lib/liblldCOFF.a" "$root/build/lld/lib/liblldMinGW.a" "$root/build/lld/lib/liblldMachO.a" "$backend/lib/"
    cp -r "$llvm/include/." "$backend/include/"
    cp -r "$src/lld/include/lld" "$backend/include/"
    if [ -d "$root/build/lld/include/lld" ]; then
        cp -r "$root/build/lld/include/lld/." "$backend/include/lld/"
    fi
    touch "$backend/.complete"
fi

# A clone made before a path was needed gets it now.
for dir in $llvm_paths; do
    [ -d "$src/$dir" ] || git -C "$src" sparse-checkout add "$dir"
done

# --- 2. The backend --------------------------------------------------------------
# The only C++ of luna: its glue (src/backend), Clang's cc1_main and cc1as_main and the LLVM tools, compiled
# unchanged from the clone. The options of the tools (.td) become code with the image's llvm-tblgen into
# build/gen0/tblgen/<tool>/, each tool's files compiling with that directory.
export LC_ALL=C
cxx="${CXX:-c++}"
gen="$root/build/gen0"
objs="$gen/objs"
mkdir -p "$objs" "$gen/tblgen"
list="$gen/backend.list"
: > "$list"
for tool in llvm-ar llvm-objcopy llvm-nm llvm-readobj; do
    dir="$src/llvm/tools/$tool"
    for td in "$dir"/*.td; do
        [ -e "$td" ] || continue
        name="$(basename "$td" .td)"
        [ "$name" = CommonOpts ] && continue
        mkdir -p "$gen/tblgen/$tool"
        "$llvm/bin/llvm-tblgen" -gen-opt-parser-defs -I "$llvm/include" -I "$dir" "$td" -o "$gen/tblgen/$tool/$name.inc"
    done
    for cpp in "$dir"/*.cpp; do printf '%s|%s\n' "$cpp" "$gen/tblgen/$tool" >> "$list"; done
done
for cpp in "$root"/src/backend/*.cpp "$src/clang/tools/driver/cc1_main.cpp" "$src/clang/tools/driver/cc1as_main.cpp"; do
    printf '%s|\n' "$cpp" >> "$list"
done
export root objs cxx backend
echo "== compiling $(wc -l < "$list") backend files, $jobs at a time =="
if ! xargs -P "$jobs" -I{} sh scripts/gen0/compile_one.sh {} < "$list"; then
    echo "!! the backend did not compile" >&2
    exit 1
fi

# --- 3. Host bundle: the backend and only the LLVM, Clang and LLD members it uses -------------
# One relocatable object (ld -r): the full libraries weigh ~2.5 GB and need not leave the image.
# --start-group: the libraries have circular dependencies. Sorted: which members `ld -r` pulls
# depends on the order of the archives.
arch="$(uname -m)"
host="$root/lib/luna/host/$arch-unknown-linux-musl"
libs=""
for lib in "$backend"/lib/liblld*.a "$llvm"/lib/libclang*.a "$llvm"/lib/libLLVM*.a; do
    # libclang.a is libclang's C API (CIndex); luna does not use it.
    [ "$(basename "$lib")" = libclang.a ] && continue
    libs="$libs $lib"
done
ld -r -o "$gen/luna_backend.o" $(ls "$objs"/*.o) --start-group $libs --end-group
mkdir -p "$host"
rm -f "$host/libluna_backend.a"
ar rcs "$host/libluna_backend.a" "$gen/luna_backend.o"
rm -f "$gen/luna_backend.o"
# The C++ runtime of the backend (Alpine's libstdc++, the same musl as the target bundle) and the
# dependencies of libLLVMSupport.
for lib in libstdc++.a libzstd.a libz.a; do cp "/usr/lib/$lib" "$host/"; done

# --- 4. gen 0 compiler: the backend without the Lua runtime ---------------------------------
# Data luna looks for next to its install: the default target bundle and Clang's internal headers (the
# compiler's, not the target's).
sh scripts/target.sh "$arch"
if [ ! -d "$root/lib/clang/22/include" ]; then
    mkdir -p "$root/lib/clang/22"
    cp -r "$llvm/lib/clang/22/include" "$root/lib/clang/22/include"
fi
cc -std=gnu11 -O2 -I"$root/src/backend" -c "$root/src/backend/gen0_main.c" -o "$gen/gen0_main.o"
cc -static -o "$gen/luna" "$gen/gen0_main.o" -L"$host" -lluna_backend -lstdc++ -lzstd -lz
for name in clang clang++; do ln -sf luna "$gen/$name"; done

# Static = no PT_INTERP (dynamic loader) and no NEEDED entries.
gen0="build/gen0/luna"
if readelf -lW "$gen0" | grep -q INTERP || readelf -dW "$gen0" | grep -q NEEDED; then
    echo "!! $gen0 has dynamic dependencies:" >&2
    readelf -dW "$gen0" | grep NEEDED >&2 || true
    exit 1
fi
echo "ok: $gen0 is static (musl, no dynamic loader, no .so)"
