---
title: Questions
order: 10
---

# Questions

## What is luna?

Luna is a Lua 5.1 runtime and toolchain in one static executable. `luna run` runs a Lua script. `luna build` turns a program into a static binary that runs on its own, with nothing else installed.

## Do I need to install Lua first?

No. The `luna` executable contains Lua 5.1.5, its standard libraries and the modules of @std. `luna build` puts the same runtime into every binary it makes.

## Do I need a C compiler?

No. Luna contains Clang, LLVM and LLD. It never runs a tool from your system. `luna cc` and `luna c++` are complete compilers built into `luna`.

## Can I download a release?

Yes. Every release on the [releases page](https://github.com/lunaboxhq/luna/releases) has an archive per system, and the installers `https://lunabox.org/install.sh` and `https://lunabox.org/install.ps1` download one; [Install luna](../start/install.md) has them. You can also build luna from source with `luna task all`, as the README of the repository describes.

## Which systems does luna run on, and which can it build for?

Luna itself runs on Linux (amd64, arm64 and riscv64), macOS (Apple silicon and Intel) and Windows (amd64, Windows 10 version 1903 or later). From any of them, `luna build` makes static executables for `linux/amd64`, `linux/arm64`, `linux/rv64` (with the musl C library), `windows/amd64`, `macos/arm64` and `macos/amd64`. WebAssembly is not available yet. See [Targets and optimization modes](../reference/targets.md).

## How big is a binary?

A program that calls `print` is 282,008 bytes with the default `-O speed`, about 275 KiB. This version of luna measured it on `linux/amd64`. With `-O size` it is about 239 KiB. See [Make a binary smaller](../guides/size.md).

## Is luna stable?

Not yet. Luna is in beta: the current release is Lucero (0.2.3), the first beta. The features that the README marks as done work and have tests, but commands, flags, output and `@std` can still change before 1.0.

## Does luna run my Lua 5.1 code?

Yes. Luna runs Lua 5.1.5, so code written for Lua 5.1 runs in `luna run` and in binaries. Lua 5.1 has no bit operators and no 64-bit integers. [`@std.bit`] and [`@std.int64`] provide them.

## Does luna have a package manager?

Luna manages the libraries of your project, and it has no registry of its own. `luna add github.com/owner/repo` adds a git repository as a dependency: it writes `[dependencies]` in `Luna.toml`, pins the exact files in `Luna.lock` and fetches them. `luna tidy` makes both files true to the code. See [Use libraries from others](../guides/dependencies.md). A project's own modules are Lua files in the project, and the standard library, @std, is built in.

## Where does luna keep its cache?

Luna uses `LUNA_CACHE_DIR` when it is set. Otherwise it uses the `cache` directory inside its own installation (next to `lib/luna/`) when it can write there. If it cannot, as in a read-only installation, it uses `$XDG_CACHE_HOME/luna`, and then `$HOME/.cache/luna`. See [Environment variables](../reference/environment.md).

## Where do I find the meaning of a message?

Run `luna --explain` with the code in the message, such as `luna --explain E0299`. See [Error and lint codes](../reference/codes.md).
