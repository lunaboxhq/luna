---
title: Objectius i modes d'optimització
order: 40
---

# Objectius i modes d'optimització

Un objectiu és el sistema operatiu i la CPU on s'executa un binari. `luna build` compila per a la màquina local per defecte. L'opció `-t`, o `targets` a `[build]`, en demana d'altres. L'opció `-O` tria per a què s'optimitza el binari.

## Objectius admesos

Luna compila executables estàtics per a sis objectius, des de Linux, macOS o Windows. Els de Linux fan servir la biblioteca de C musl:

| Vosaltres escriviu | Triple | CPU |
|---|---|---|
| `linux/amd64`, `amd64`, `x86_64`, `x86_64-linux-musl` | `x86_64-unknown-linux-musl` | x86 de 64 bits |
| `linux/arm64`, `arm64`, `aarch64`, `aarch64-linux-musl` | `aarch64-unknown-linux-musl` | Arm de 64 bits |
| `linux/rv64`, `rv64`, `riscv64`, `riscv64-linux-musl` | `riscv64-unknown-linux-musl` | RISC-V de 64 bits |
| `windows/amd64`, `x86_64-windows-gnu` | `x86_64-unknown-windows-gnu` | Windows, x86 de 64 bits (mingw-w64, UCRT) |
| `macos/arm64`, `aarch64-macos` | `aarch64-apple-darwin` | macOS, Arm de 64 bits |
| `macos/amd64`, `x86_64-macos` | `x86_64-apple-darwin` | macOS, x86 de 64 bits |

Cada forma designa el mateix objectiu. La primera forma, `os/arch`, és la que cal usar. Un nom de CPU sol, com `arm64`, vol dir Linux. També s'accepten els triples `aarch64-linux-musl` i `x86_64-unknown-linux-musl`; qualsevol altre entorn que no sigui `musl` es rebutja.

Qualsevol sistema compila per a qualsevol objectiu, i els bundles amb la biblioteca de C, les capçaleres i les biblioteques d'execució de cada objectiu vénen amb luna. Cada mòdul de `@std` està disponible per a cada objectiu. Si un sistema no pogués executar un mòdul, `luna build` rebutjaria el programa amb `E0413`, mai en temps d'execució; avui no se n'hi rebutja cap. El binari de Windows és estàtic sobre la UCRT; el de macOS és dinàmic només sobre libSystem.

## Què canvia segons el sistema

Els programes es comporten igual a tot arreu, excepte en allò que el mateix sistema no té:

- **Windows** no té enllaços simbòlics (`fs.symlink` respon `unsupported`) ni modes de POSIX. No té `USR1` ni `USR2`, i un procés acaba amb un codi de sortida, mai amb un senyal, així que un fill no pot capturar `TERM`. Un programa no pot passar descriptors a un altre, de manera que els servidors de `@std.http` amb `workers` no funcionen. Els sockets Unix són només fluxos. NTFS no distingeix majúscules de minúscules.
- **macOS** té un `fs.watch` per sondeig, i només els builtins de compiler-rt al seu objectiu: cap runtime de sanitizador, de cobertura, de perfil ni de safe-stack. No té sockets Unix abstractes, i el volum APFS per defecte no distingeix majúscules de minúscules.
- **Linux a riscv64** no té runtime de safe-stack.
- **C++** (`luna c++`) encara no està disponible per als objectius de Windows i macOS: no tenen bundle de libc++. C sí.

Aquests límits són propis del sistema de l'objectiu. Estan descrits a les notes de la [versió 0.2.0](https://github.com/lunaboxhq/luna/releases/tag/v0.2.0).

## Objectius que luna rebutja

Luna rebutja amb un codi d'error un objectiu que encara no compila. Els codis es descriuen a [Codis d'error i de lint](codes.md).

| Vosaltres escriviu | Resultat |
|---|---|
| `wasm`, `wasi`, `freebsd`, `windows/arm64` | `E0403`: el sistema operatiu encara no és compatible. |
| `linux/arm`, `linux/x86` | `E0403`: el format del bytecode de Lua és diferent del de la màquina (32 bits). |

Luna writes Lua 5.1 bytecode, and its size and byte order must match the target's. The targets above share the host's 64-bit little-endian format, so the same bytecode runs on all of them.

## Modes d'optimització

L'opció `-O`, o `optimize` a `[build]`, accepta un de tres valors. El valor per defecte és `speed`.

| Mode | Opcions del compilador de C | Binari |
|---|---|---|
| `speed` | `-O2`, `-ffunction-sections -fdata-sections` | El més ràpid. El codi no usat s'elimina i els símbols s'esborren. |
| `size` | `-Os`, `-ffunction-sections -fdata-sections` | El més petit. El codi no usat s'elimina i els símbols s'esborren. |
| `debug` | `-O0 -g` | Ho conserva tot, inclosa la informació de depuració. No s'elimina res. |

Cap mode elimina la informació de línies del codi Lua, així que un traceback encara mostra el fitxer i la línia.

## Mides d'un hola món

Mesurat amb aquesta versió de luna en `linux/amd64`, un programa que crida `print` ocupa uns 275 KiB amb `-O speed`, uns 239 KiB amb `-O size` i uns 1,2 MiB amb `-O debug`. Les mides canvien amb la versió de luna. Vegeu [Fer un binari més petit](../guides/size.md).

## Vegeu també

- [Compilar per a una altra CPU](../guides/cross.md): compilar per a `linux/arm64` des d'una altra màquina.
- [Luna.toml](toml.md): la taula `[build]`.
