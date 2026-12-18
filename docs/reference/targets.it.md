---
title: Target e modalità di ottimizzazione
order: 40
---

# Target e modalità di ottimizzazione

Un target è il sistema operativo e la CPU su cui gira un binario. `luna build` compila per la macchina host di default. Il flag `-t`, o `targets` in `[build]`, ne chiede altri. Il flag `-O` sceglie per che cosa ottimizzare il binario.

## Target supportati

Luna compila eseguibili statici per sei target, da Linux, macOS o Windows. Quelli per Linux usano la libreria C musl:

| Scrivi | Triplo | CPU |
|---|---|---|
| `linux/amd64`, `amd64`, `x86_64`, `x86_64-linux-musl` | `x86_64-unknown-linux-musl` | x86 a 64 bit |
| `linux/arm64`, `arm64`, `aarch64`, `aarch64-linux-musl` | `aarch64-unknown-linux-musl` | Arm a 64 bit |
| `linux/rv64`, `rv64`, `riscv64`, `riscv64-linux-musl` | `riscv64-unknown-linux-musl` | RISC-V a 64 bit |
| `windows/amd64`, `x86_64-windows-gnu` | `x86_64-unknown-windows-gnu` | Windows, x86 a 64 bit (mingw-w64, UCRT) |
| `macos/arm64`, `aarch64-macos` | `aarch64-apple-darwin` | macOS, Arm a 64 bit |
| `macos/amd64`, `x86_64-macos` | `x86_64-apple-darwin` | macOS, x86 a 64 bit |

Ogni forma indica lo stesso target. La prima forma, `os/arch`, è quella da usare. Un nome di CPU da solo, come `arm64`, significa Linux. Sono accettati anche i tripli `aarch64-linux-musl` e `x86_64-unknown-linux-musl`; qualsiasi altro ambiente diverso da `musl` viene rifiutato.

Ogni host compila per ogni target, e i bundle con la libreria C, i suoi header e le librerie di runtime di ogni target arrivano con luna. Ogni modulo di `@std` è disponibile per ogni target. Se un sistema non potesse far girare un modulo, `luna build` rifiuterebbe il programma con `E0413`, mai a tempo di esecuzione; oggi non ne viene rifiutato nessuno. Il binario Windows è statico sull'UCRT; quello macOS è dinamico solo su libSystem.

## Che cosa cambia da sistema a sistema

I programmi si comportano allo stesso modo ovunque, tranne per ciò che il sistema stesso non ha:

- **Windows** non ha link simbolici (`fs.symlink` risponde `unsupported`) né modalità POSIX. Non ha `USR1` né `USR2`, e un processo termina con un codice di uscita, mai con un segnale, quindi un processo figlio non può intercettare `TERM`. Un programma non può passare descrittori a un altro, quindi i server di `@std.http` con `workers` non girano. I socket Unix sono solo flussi. NTFS non distingue maiuscole e minuscole.
- **macOS** ha un `fs.watch` a interrogazione, e nel suo target solo i builtin di compiler-rt: niente runtime per sanitizer, coverage, profilazione o safe-stack. Non ha socket Unix astratti, e il volume APFS predefinito non distingue maiuscole e minuscole.
- **Linux su riscv64** non ha il runtime safe-stack.
- **C++** (`luna c++`) non è ancora disponibile per i target Windows e macOS: non hanno il bundle di libc++. Il C invece sì.

Questi limiti appartengono al sistema del target. Sono elencati nelle note della [release 0.2.0](https://github.com/lunaboxhq/luna/releases/tag/v0.2.0).

## Target che luna rifiuta

Luna rifiuta con un codice di errore un target che non sa ancora compilare. I codici sono descritti in [Codici di errore e di lint](codes.md).

| Scrivi | Risultato |
|---|---|
| `wasm`, `wasi`, `freebsd`, `windows/arm64` | `E0403`: il sistema operativo non è ancora supportato. |
| `linux/arm`, `linux/x86` | `E0403`: il formato del bytecode Lua è diverso da quello dell'host (32 bit). |

Luna scrive bytecode Lua 5.1, e la sua dimensione e l'ordine dei byte devono corrispondere a quelli del target. I target qui sopra condividono il formato 64 bit little-endian dell'host, quindi lo stesso bytecode gira su tutti.

## Modalità di ottimizzazione

Il flag `-O`, o `optimize` in `[build]`, accetta uno di tre valori. Il default è `speed`.

| Modalità | Flag del compilatore C | Binario |
|---|---|---|
| `speed` | `-O2`, `-ffunction-sections -fdata-sections` | Il più veloce. Il codice non usato viene rimosso e i simboli vengono eliminati. |
| `size` | `-Os`, `-ffunction-sections -fdata-sections` | Il più piccolo. Il codice non usato viene rimosso e i simboli vengono eliminati. |
| `debug` | `-O0 -g` | Mantiene tutto, incluse le informazioni di debug. Non rimuove nulla. |

Nessuna modalità rimuove le informazioni di riga del codice Lua, quindi un traceback mostra ancora il file e la riga.

## Dimensioni di un hello world

Misurato con questa versione di luna su `linux/amd64`, un programma che chiama `print` occupa circa 275 KiB con `-O speed`, circa 239 KiB con `-O size` e circa 1.2 MiB con `-O debug`. Le dimensioni cambiano con la versione di luna. Vedi [Rendere un binario più piccolo](../guides/size.md).

## Vedi anche

- [Compilare per un'altra CPU](../guides/cross.md): compilare per `linux/arm64` su un'altra macchina.
- [Luna.toml](toml.md): la tabella `[build]`.
