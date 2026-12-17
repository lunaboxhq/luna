---
title: Why hello world is small
order: 20
---

# Why hello world is small

A program that prints one line becomes a binary of about 276 KB. That file runs on any x86_64 Linux machine, with nothing else installed. This page shows where the bytes go. [Run and build](../concepts/runtime.md) explains the design behind it.

## The sizes

The project from [Your first project](../start/project.md) builds to these sizes:

| Mode | Bytes |
|---|---|
| `-O speed` (the default) | 282,488 |
| `-O size` | 245,400 |
| `-O debug` | 1,228,568 |

`-O size` saves 37,088 bytes. `-O debug` keeps the code that the other two modes drop, and the debugging information.

## Where the bytes go

`luna readelf -S` lists the sections of a binary. Filter it for the two largest:

```sh
luna readelf -S dist/hello | grep -E "\.rodata|\.text"
```

```text
  [ 2] .rodata           PROGBITS        00000000002002a0 0002a0 0086bc 00 AMS  0   0 32
  [ 5] .text             PROGBITS        000000000020ff80 00ef80 0339d1 00  AX  0   0 64
```

The `Size` column gives the size in hexadecimal. `0339d1` is 211,409 bytes of code, and `0086bc` is 34,492 bytes of read-only data.

The code is the Lua virtual machine, and the C functions that it calls: string formatting, memory allocation, and the parts of the C library that Lua uses. Your program adds only its bytecode, which is small. Most of the binary is the same for every Lua program.

## Why nothing else is in it

Four choices keep the binary small:

- **Static linking.** The binary contains its C library. It needs no dynamic loader and no shared library, so the ELF file has no interpreter entry. You can check that with `luna readelf -l dist/hello`, which lists no `INTERP` header.
- **Bytecode.** The program is compiled before the build, and the binary holds only the bytecode, not a parser.
- **Only the standard modules that the program requires.** A program with no `require` of a standard module gets none of them.
- **Size optimization on request.** `-O size` makes the code smaller, at some cost in speed.

## Where the size grows

Each standard module that a program uses adds its code. The [link shortener](../projects/shortener.md) uses HTTP, a database and a random generator, and its binary is 4.4 MB. The difference is the modules, not the program.

See also: [One binary](../concepts/binary.md) for what the `luna` executable itself holds.
