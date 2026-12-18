---
title: Cibles et modes d'optimisation
order: 40
---

# Cibles et modes d'optimisation

Une cible est le système d'exploitation et le processeur sur lesquels un binaire tourne. `luna build` compile pour la machine hôte par défaut. L'option `-t`, ou `targets` dans `[build]`, en demande d'autres. L'option `-O` choisit ce que le binaire optimise.

## Cibles prises en charge

Luna compile des exécutables statiques pour six cibles, depuis Linux, macOS ou Windows. Les cibles Linux utilisent la bibliothèque C musl :

| Vous écrivez | Triplet | Processeur |
|---|---|---|
| `linux/amd64`, `amd64`, `x86_64`, `x86_64-linux-musl` | `x86_64-unknown-linux-musl` | x86 64 bits |
| `linux/arm64`, `arm64`, `aarch64`, `aarch64-linux-musl` | `aarch64-unknown-linux-musl` | Arm 64 bits |
| `linux/rv64`, `rv64`, `riscv64`, `riscv64-linux-musl` | `riscv64-unknown-linux-musl` | RISC-V 64 bits |
| `windows/amd64`, `x86_64-windows-gnu` | `x86_64-unknown-windows-gnu` | Windows, x86 64 bits (mingw-w64, UCRT) |
| `macos/arm64`, `aarch64-macos` | `aarch64-apple-darwin` | macOS, Arm 64 bits |
| `macos/amd64`, `x86_64-macos` | `x86_64-apple-darwin` | macOS, x86 64 bits |

Chaque forme désigne la même cible. La première forme, `os/arch`, est celle à utiliser. Un simple nom de processeur, comme `arm64`, désigne Linux. Les triplets `aarch64-linux-musl` et `x86_64-unknown-linux-musl` sont aussi acceptés ; tout autre environnement que `musl` est refusé.

Toute machine compile pour toute cible, et les bundles avec la bibliothèque C, ses en-têtes et les bibliothèques d'exécution de chaque cible viennent avec luna. Chaque module `@std` est disponible pour chaque cible. Si un système ne pouvait pas faire tourner un module, `luna build` refuserait le programme avec `E0413`, jamais à l'exécution ; aucun n'est refusé aujourd'hui. Le binaire Windows est statique sur l'UCRT ; celui de macOS n'est dynamique que sur libSystem.

## Ce qui diffère selon le système

Les programmes se comportent de la même façon partout, sauf pour ce que le système lui-même n'a pas :

- **Windows** n'a pas de liens symboliques (`fs.symlink` répond `unsupported`) ni de modes POSIX. Il n'a ni `USR1` ni `USR2`, et un processus se termine par un code de sortie, jamais par un signal, donc un processus fils ne peut pas intercepter `TERM`. Un programme ne peut pas transmettre des descripteurs à un autre, donc les serveurs de `@std.http` avec `workers` ne fonctionnent pas. Les sockets Unix ne sont que des flux. NTFS ne distingue pas les majuscules des minuscules.
- **macOS** a un `fs.watch` par scrutation (polling), et seulement les primitives (builtins) de compiler-rt dans sa cible : ni runtime de sanitizer, de couverture, de profilage ni de safe-stack. Il n'a pas de sockets Unix abstraites, et le volume APFS par défaut ne distingue pas les majuscules des minuscules.
- **Linux sur riscv64** n'a pas de runtime safe-stack.
- **C++** (`luna c++`) n'est pas encore disponible pour les cibles Windows et macOS : elles n'ont pas de bundle libc++. Le C, lui, l'est.

Ces limites appartiennent au système cible. Elles sont listées dans les notes de [la version 0.2.0](https://github.com/lunaboxhq/luna/releases/tag/v0.2.0).

## Cibles que luna refuse

Luna refuse une cible qu'il ne compile pas encore, avec un code d'erreur. Les codes sont décrits dans [Codes d'erreur et de lint](codes.md).

| Vous écrivez | Résultat |
|---|---|
| `wasm`, `wasi`, `freebsd`, `windows/arm64` | `E0403` : le système d'exploitation n'est pas encore pris en charge. |
| `linux/arm`, `linux/x86` | `E0403` : le format du bytecode Lua diffère de celui de l'hôte (32 bits). |

Luna écrit du bytecode Lua 5.1, dont la taille et l'ordre des octets doivent correspondre à ceux de la cible. Les cibles ci-dessus partagent le format 64 bits à petit-boutiste (little-endian) de l'hôte, donc le même bytecode tourne sur toutes.

## Modes d'optimisation

L'option `-O`, ou `optimize` dans `[build]`, prend l'une de trois valeurs. La valeur par défaut est `speed`.

| Mode | Options du compilateur C | Binaire |
|---|---|---|
| `speed` | `-O2`, `-ffunction-sections -fdata-sections` | Le plus rapide. Le code inutilisé est retiré et les symboles sont supprimés. |
| `size` | `-Os`, `-ffunction-sections -fdata-sections` | Le plus petit. Le code inutilisé est retiré et les symboles sont supprimés. |
| `debug` | `-O0 -g` | Garde tout, y compris les informations de débogage. Rien n'est retiré. |

Aucun mode ne retire les informations de ligne du code Lua, donc une trace d'appels affiche toujours le fichier et la ligne.

## Tailles d'un programme Hello world

Mesuré avec cette version de luna sur `linux/amd64`, un programme qui appelle `print` fait environ 275 KiB avec `-O speed`, environ 239 KiB avec `-O size` et environ 1,2 MiB avec `-O debug`. Les tailles changent avec la version de luna. Voir [Rendre un binaire plus petit](../guides/size.md).

## Voir aussi

- [Compiler pour un autre processeur](../guides/cross.md) : compiler pour `linux/arm64` sur une autre machine.
- [Luna.toml](toml.md) : la table `[build]`.
