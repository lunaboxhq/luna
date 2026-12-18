---
title: Preguntes
order: 10
---

# Preguntes

## Què és luna?

Luna és un runtime i un toolchain de Lua 5.1 en un sol executable estàtic. `luna run` executa un script Lua. `luna build` converteix un programa en un binari estàtic que s'executa sol, sense cap altra cosa instal·lada.

## Cal instal·lar Lua primer?

No. L'executable `luna` conté Lua 5.1.5, les seves biblioteques estàndard i els mòduls de @std. `luna build` posa el mateix runtime en cada binari que fa.

## Cal un compilador de C?

No. Luna conté Clang, LLVM i LLD. Mai no executa una eina del teu sistema. `luna cc` i `luna c++` són compiladors complets integrats a `luna`.

## Puc descarregar una versió publicada?

Sí. Cada versió publicada a la [pàgina de versions](https://github.com/lunaboxhq/luna/releases) té un arxiu per sistema, i els instal·ladors `https://lunabox.org/install.sh` i `https://lunabox.org/install.ps1` en descarreguen un; [Instal·la luna](../start/install.md) els descriu. També pots compilar luna des del codi font amb `luna task all`, tal com descriu el README del repositori.

## En quins sistemes funciona luna, i per a quins pot compilar?

La pròpia luna funciona a Linux (amd64, arm64 i riscv64), macOS (silici d'Apple i Intel) i Windows (amd64, Windows 10 versió 1903 o posterior). Des de qualsevol d'ells, `luna build` fa executables estàtics per a `linux/amd64`, `linux/arm64`, `linux/rv64` (amb la biblioteca de C musl), `windows/amd64`, `macos/arm64` i `macos/amd64`. WebAssembly encara no està disponible. Vegeu [Objectius i modes d'optimització](../reference/targets.md).

## Quant ocupa un binari?

Un programa que crida `print` ocupa 282,008 bytes amb el `-O speed` per defecte, uns 275 KiB. Aquesta versió de luna ho ha mesurat a `linux/amd64`. Amb `-O size` ocupa uns 239 KiB. Vegeu [Fer un binari més petit](../guides/size.md).

## És estable luna?

Encara no. Luna està en beta: la versió actual és Lucero (0.2.3), la primera beta. Les funcions que el README marca com a fetes funcionen i tenen proves, però les ordres, les opcions, la sortida i `@std` encara poden canviar abans de la 1.0.

## Executa luna el meu codi de Lua 5.1?

Sí. Luna executa Lua 5.1.5, de manera que el codi escrit per a Lua 5.1 s'executa amb `luna run` i en els binaris. Lua 5.1 no té operadors de bits ni enters de 64 bits. [`@std.bit`] i [`@std.int64`] els proporcionen.

## Té luna un gestor de paquets?

Luna gestiona les biblioteques del teu projecte, i no té un registre propi. `luna add github.com/owner/repo` afegeix un repositori git com a dependència: escriu `[dependencies]` a `Luna.toml`, fixa els fitxers exactes a `Luna.lock` i els descarrega. `luna tidy` deixa tots dos fitxers fidels al codi. Vegeu [Fer servir biblioteques d'altres](../guides/dependencies.md). Els mòduls propis d'un projecte són fitxers Lua del projecte, i la biblioteca estàndard, @std, ve integrada.

## On guarda luna la memòria cau?

Luna usa `LUNA_CACHE_DIR` quan està definida. Si no, usa el directori `cache` dins de la seva pròpia instal·lació (al costat de `lib/luna/`) quan hi pot escriure. Si no hi pot escriure, com en una instal·lació de només lectura, usa `$XDG_CACHE_HOME/luna`, i després `$HOME/.cache/luna`. Vegeu [Variables d'entorn](../reference/environment.md).

## On trobo el significat d'un missatge?

Executa `luna --explain` amb el codi que apareix al missatge, com `luna --explain E0299`. Vegeu [Codis d'error i de lint](../reference/codes.md).
