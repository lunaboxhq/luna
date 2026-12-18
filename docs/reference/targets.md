---
title: Targets and optimization modes
order: 40
---

# Targets and optimization modes

A target is the operating system and the CPU that a binary runs on. `luna build` builds for the host by default. The `-t` flag, or `targets` in `[build]`, asks for others. The `-O` flag picks what the binary is optimized for.

## Supported targets

Luna builds static executables for six targets, from Linux, macOS or Windows. The Linux ones use the musl C library:

| You write | Triple | CPU |
|---|---|---|
| `linux/amd64`, `amd64`, `x86_64`, `x86_64-linux-musl` | `x86_64-unknown-linux-musl` | 64-bit x86 |
| `linux/arm64`, `arm64`, `aarch64`, `aarch64-linux-musl` | `aarch64-unknown-linux-musl` | 64-bit Arm |
| `linux/rv64`, `rv64`, `riscv64`, `riscv64-linux-musl` | `riscv64-unknown-linux-musl` | 64-bit RISC-V |
| `windows/amd64`, `x86_64-windows-gnu` | `x86_64-unknown-windows-gnu` | Windows, 64-bit x86 (mingw-w64, the UCRT) |
| `macos/arm64`, `aarch64-macos` | `aarch64-apple-darwin` | macOS, 64-bit Arm |
| `macos/amd64`, `x86_64-macos` | `x86_64-apple-darwin` | macOS, 64-bit x86 |

Each form names the same target. The first form, `os/arch`, is the one to use. A bare CPU name such as `arm64` means Linux. The triples `aarch64-linux-musl` and `x86_64-unknown-linux-musl` are also accepted; any other environment than `musl` is refused.

Any host builds for any target, and the bundles with the C library, its headers and the runtime libraries of every target come with luna. Every `@std` module is available for every target. If a system could not run a module, `luna build` would refuse the program with `E0413`, never at run time; none is refused today. The Windows binary is static over the UCRT; the macOS one is dynamic only over libSystem.

## What differs per system

The programs behave the same everywhere, apart from what the system itself does not have:

- **Windows** has no symbolic links (`fs.symlink` answers `unsupported`) and no POSIX modes. It has no `USR1` or `USR2`, and a process ends with an exit code, never a signal, so a child cannot catch `TERM`. A program cannot pass descriptors to another, so `@std.http` servers with `workers` do not run. Unix sockets are streams only. NTFS is case-insensitive.
- **macOS** has a polling `fs.watch`, and only compiler-rt's builtins in its target: no sanitizer, coverage, profile or safe-stack runtimes. It has no abstract Unix sockets, and the default APFS volume is case-insensitive.
- **Linux on riscv64** has no safe-stack runtime.
- **C++** (`luna c++`) is not available for the Windows and macOS targets yet: they have no libc++ bundle. C is.

These limits belong to the target system. They are listed in the notes of [release 0.2.0](https://github.com/lunaboxhq/luna/releases/tag/v0.2.0).

## Targets that luna refuses

Luna refuses a target it does not build yet with an error code. The codes are described in [Error and lint codes](codes.md).

| You write | Result |
|---|---|
| `wasm`, `wasi`, `freebsd`, `windows/arm64` | `E0403`: the operating system is not supported yet. |
| `linux/arm`, `linux/x86` | `E0403`: the Lua bytecode format differs from the host's (32 bits). |

Luna writes Lua 5.1 bytecode, and its size and byte order must match the target's. The targets above share the host's 64-bit little-endian format, so the same bytecode runs on all of them.

## Optimization modes

The `-O` flag, or `optimize` in `[build]`, takes one of three values. The default is `speed`.

| Mode | C compiler flags | Binary |
|---|---|---|
| `speed` | `-O2`, `-ffunction-sections -fdata-sections` | Fastest. Unused code is removed and the symbols are stripped. |
| `size` | `-Os`, `-ffunction-sections -fdata-sections` | Smallest. Unused code is removed and the symbols are stripped. |
| `debug` | `-O0 -g` | Keeps everything, including the debug information. Nothing is removed. |

No mode removes the line information of the Lua code, so a traceback still shows the file and the line.

## Sizes of a hello world

Measured with this version of luna on `linux/amd64`, a program that calls `print` is about 275 KiB with `-O speed`, about 239 KiB with `-O size` and about 1.2 MiB with `-O debug`. The sizes change with the version of luna. See [Make a binary smaller](../guides/size.md).

## See also

- [Build for another CPU](../guides/cross.md): building for `linux/arm64` on another machine.
- [Luna.toml](toml.md): the `[build]` table.
