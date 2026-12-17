---
title: luna
order: 0
---

# luna

Luna è un runtime e una toolchain Lua 5.1 in un solo eseguibile statico. `luna run` esegue uno script Lua. `luna build` trasforma lo stesso script in un binario autonomo, senza runtime né libreria condivisa da installare.

```lua no-run
local server = require("@std.http.server")

local app = server.app()
app:get("/", function(c) return c:text("Hello from one file") end)
app:get("/hello/:name", function(c) return c:json({hello = c:param("name")}) end)
assert(app:listen(":8080"))
```

Compila lo script in un unico file, poi esegui quel file su qualsiasi macchina Linux x86_64:

```sh
luna build hello.lua -o hello
./hello
```

Chiedi al server un saluto da un altro terminale:

```sh
curl localhost:8080/hello/Ada
```

```text
{"hello":"Ada"}
```

Il binario contiene la VM Lua e solo i moduli standard che il programma usa. Anche l'eseguibile `luna` contiene un compilatore C e C++, quindi `luna cc` e `luna c++` compilano questi programmi.

## Quattro modi di iniziare

- **Prima volta con Lua?** Leggi [Inizia qui](start/index.md), poi [Un giro per Lua](tour/index.md).
- **Conosci già Lua?** Leggi [Concetti](concepts/index.md), poi [Costruisci un programma vero](projects/index.md).
- **Ti serve una risposta subito?** Cerca nelle [guide pratiche](guides/index.md), nel [ricettario](cookbook/index.md) o nella [libreria standard](std/index.md).
- **Stai valutando luna?** Leggi [luna e gli altri strumenti](help/compare.md). Spiega quando luna non è la scelta giusta.

## Stato

Luna è in beta. Le funzioni elencate come fatte funzionano e hanno dei test, ma aspettati cambiamenti incompatibili. La release attuale è Lucero (0.2.3), la prima beta: [installa luna o compilala dai sorgenti](start/install.md).

Luna gira su Linux (amd64, arm64 e riscv64), macOS (Apple silicon e Intel) e Windows (amd64). Da ciascuno di questi sistemi compila programmi per `linux/amd64`, `linux/arm64`, `linux/rv64`, `windows/amd64`, `macos/arm64` e `macos/amd64`, con ogni modulo di `@std` (vedi [Target e modalità di ottimizzazione](reference/targets.md) per le differenze tra sistemi). WebAssembly non è ancora disponibile.

## Per gli agenti AI

[`llms.txt`](llms.txt) elenca ogni pagina di questo sito in Markdown. [`llms-full.txt`](llms-full.txt) contiene l'intera documentazione di riferimento in un solo file.
