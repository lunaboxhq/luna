---
title: Domande
order: 10
---

# Domande

## Che cos'è luna?

Luna è un runtime e una toolchain Lua 5.1 in un solo eseguibile statico. `luna run` esegue uno script Lua. `luna build` trasforma un programma in un binario statico che gira da solo, senza nient'altro installato.

## Devo installare prima Lua?

No. L'eseguibile `luna` contiene Lua 5.1.5, le sue librerie standard e i moduli di @std. `luna build` mette lo stesso runtime in ogni binario che crea.

## Ho bisogno di un compilatore C?

No. Luna contiene Clang, LLVM e LLD. Non esegue mai uno strumento del tuo sistema. `luna cc` e `luna c++` sono compilatori completi integrati in `luna`.

## Posso scaricare una release?

Sì. Ogni release nella [pagina delle release](https://github.com/lunaboxhq/luna/releases) ha un archivio per sistema, e gli installer `https://lunabox.org/install.sh` e `https://lunabox.org/install.ps1` ne scaricano uno; [Installare luna](../start/install.md) li spiega. Puoi anche compilare luna dai sorgenti con `luna task all`, come descrive il README del repository.

## Su quali sistemi gira luna, e per quali può compilare?

Luna stesso gira su Linux (amd64, arm64 e riscv64), macOS (Apple silicon e Intel) e Windows (amd64, Windows 10 versione 1903 o successive). Da ciascuno di questi sistemi, `luna build` crea eseguibili statici per `linux/amd64`, `linux/arm64`, `linux/rv64` (con la libreria C musl), `windows/amd64`, `macos/arm64` e `macos/amd64`. WebAssembly non è ancora disponibile. Vedi [Target e modalità di ottimizzazione](../reference/targets.md).

## Quanto è grande un binario?

Un programma che chiama `print` pesa 282,008 byte con la modalità di default `-O speed`, circa 275 KiB. Questa versione di luna lo ha misurato su `linux/amd64`. Con `-O size` pesa circa 239 KiB. Vedi [Rendi un binario più piccolo](../guides/size.md).

## Luna è stabile?

Non ancora. Luna è in beta: la release attuale è Lucero (0.2.3), la prima beta. Le funzioni che il README segna come fatte funzionano e hanno dei test, ma comandi, flag, output e `@std` possono ancora cambiare prima della 1.0.

## Luna esegue il mio codice Lua 5.1?

Sì. Luna esegue Lua 5.1.5, quindi il codice scritto per Lua 5.1 gira in `luna run` e nei binari. Lua 5.1 non ha operatori sui bit né interi a 64 bit. [`@std.bit`] e [`@std.int64`] li forniscono.

## Luna ha un gestore di pacchetti?

Luna gestisce le librerie del tuo progetto, e non ha un registro proprio. `luna add github.com/owner/repo` aggiunge un repository git come dipendenza: scrive `[dependencies]` in `Luna.toml`, fissa i file esatti in `Luna.lock` e li scarica. `luna tidy` rende entrambi i file coerenti con il codice. Vedi [Usare le librerie di altri](../guides/dependencies.md). I moduli del progetto sono file Lua nel progetto, e la libreria standard, @std, è integrata.

## Dove mette luna la sua cache?

Luna usa `LUNA_CACHE_DIR` quando è impostata. Altrimenti usa la directory `cache` dentro la sua installazione (accanto a `lib/luna/`) quando può scriverci. Se non può, come in un'installazione in sola lettura, usa `$XDG_CACHE_HOME/luna`, e poi `$HOME/.cache/luna`. Vedi [Variabili d'ambiente](../reference/environment.md).

## Dove trovo il significato di un messaggio?

Esegui `luna --explain` con il codice del messaggio, come `luna --explain E0299`. Vedi [Codici di errore e di lint](../reference/codes.md).
