# Spec: luna is built only by luna

Status: **implemented** (0.2.2). Supersedes the second path of [repo-build.md](repo-build.md) (xmake as an
independent description of the build) and the xmake parts of [release-pipeline.md](release-pipeline.md).

## Objective

Remove xmake. The only host requirement for building luna from source is a luna release, the seed. luna's repository
is a luna project (`Luna.toml`, `build.lua`, tasks) and nothing else describes how to build it.

```
sh scripts/seed.sh | luna task seed     the seed (Alba, scripts/seed.lock) in build/seed/
luna task prepare                       fetched sources and generated tables
luna task gen0                          gen 0 = the seed + luna task backend (the backend from Alpine's packages)
luna build                              gen 1: luna, the mirrors and LuaLS (build.lua)
luna task bootstrap                     gen 2, gen 3; gen 2 == gen 3 byte for byte is a hard gate
```

`luna task all` is `prepare`, `gen0`, `compile` (= `luna build`) and `tour`.

Not goals: a build for macOS or Windows from source (their lunas are cross-compiled, as before), changing what the
binaries contain, changing the seed.

## What xmake did, and where each part lives now

| xmake | luna |
|---|---|
| `xmake` (gen 0, deps, tables, luna, LuaLS) | `luna task prepare`, `luna task gen0`, `luna build` |
| `target("deps")`, `scripts/xmake/deps.lua` and the generators (`unicode`, `cldr`, `mimedb`, `psl`, `lpeg`, `tzdata`) | `luna task prepare` (`scripts/lib/deps.lua`, `scripts/lib/gen/`), already the one implementation |
| `luna` target: files, flags, the mirrors, `luna_build.h`, `embedded_lua.c` | `build.lua`, over `scripts/lib/frontend.lua` (the groups of C files and their flags) |
| `scripts/xmake/seed.lua`, `gen0.lua` | `luna task seed`, `luna task gen0` (`scripts/lib/seed.lua`, `docker.lua`); `scripts/seed.sh` where no luna exists |
| gen 0 in docker (`in_gen0` half of `xmake.lua`) | `scripts/gen0/build.sh` (shell, the container's compiler) |
| `xmake tour` | `luna task tour` |
| `xmake luals <arch>`, `xmake bundle <arch>` | `luna task luals -- <arch>`, `luna task bundle -- <arch>` |
| `xmake smoke`, `xmake bootstrap` | `luna task smoke`, `luna task bootstrap` |
| `luna task parity` | removed with the second path |

## Decisions

1. **One description of the build.** `scripts/lib/frontend.lua` lists luna's C as groups (files, includes, defines,
   flags) for a system and generates `luna_build.h` and `embedded_lua.c`. `build.lua` compiles the groups with
   `build.cc`; nothing else describes them. xmake's twin and the parity task, which existed to prove two descriptions
   agreed, are deleted.
2. **The seed is the way in.** The seed (a release pinned by sha256) runs `luna task prepare`, `luna task gen0` and
   `luna build` (Alba can run this repository's `build.lua`; it was tried). CI and releases start with
   `scripts/seed.sh`, a POSIX shell script (curl or wget, `sha256sum`, `tar`) that leaves the same tree and stamp as
   `luna task seed`, because a runner has no luna to ask.
3. **Gen 1 is `luna build`'s.** `build/gen0/luna build -q` makes `./luna`; the object cache is `build/cache`
   (`LUNA_CACHE_DIR`) in CI so that a run restores it. Gen 2 and gen 3 are `luna task bootstrap`'s, unchanged.
4. **Docker's gen 0 stays, without xmake.** `scripts/gen0/build.sh` runs in the Alpine container: LLD by cmake as before,
   then the backend's C++ (`src/backend`, Clang's `cc1_main`, `cc1as_main` and the LLVM tools, option tables by the
   image's `llvm-tblgen`) one file at a time through `xargs -P` (`compile_one.sh`), joined with LLVM, Clang and LLD by
   `ld -r` into the host bundle, then the compiler-only `build/gen0/luna`. The image drops the `xmake` package.
5. **The weekly check keeps its meaning.** It still builds luna from the seed path and from docker's gen 0, linked with
   the same backend, and requires gen 2 of both to be the same bytes.
6. **Docker's first luna is a shell script's.** There is no luna to run `luna build`, so `scripts/gen0/frontend.sh`
   compiles with gen 0's clang the list `luna task frontend` writes (`build/gen/frontend.units`, from
   `scripts/lib/frontend.lua`, with `luna_build.h` and `embedded_lua.c`) and links `./luna`. The list, the fetched
   sources and the generated tables come from a luna (the seed path's, in CI: a luna that only fetches and writes text);
   every object of gen 1 is compiled by docker's gen 0. From there `luna task bootstrap` takes over.
7. **Nothing else about the builds changes.** The binaries, the mirrors under `lib/luna`, the version rules
   (`Luna.toml`) and reproducibility are as before. Byte-for-byte gen 2 == gen 3 is the gate on both paths.
8. **Tests that compared the two paths go.** The parity task and the checks of `scripts/xmake/*` against the luna
   path (`std_build`, the generators) are removed; the per-system rule is still checked to agree between
   `runtime.std_for_system` and `std_conf.for_system`.

## Compatibility

Every command people use is unchanged. `luna --tour` without the site now says to run `luna task tour`, and a luna
without LuaLS says to reinstall luna (with their translations). Anyone who built with xmake runs `luna task all`
instead.

## Verification

CI on the branch: `build` (seed, prepare, gen0, `luna build`), every suite, the bootstrap (gen 2 == gen 3) and the macOS and
Windows distributions. One manual run of `gen0-docker.yml`, whose last step compares gen 2 of the seed path and of
docker's gen 0.
