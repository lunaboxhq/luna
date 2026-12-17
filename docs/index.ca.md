---
title: luna
order: 0
---

# luna

Luna és un runtime i un toolchain de Lua 5.1 en un sol executable estàtic. `luna run` executa un script Lua. `luna build` converteix el mateix script en un binari autònom, sense runtime ni biblioteca compartida per instal·lar.

```lua no-run
local server = require("@std.http.server")

local app = server.app()
app:get("/", function(c) return c:text("Hello from one file") end)
app:get("/hello/:name", function(c) return c:json({hello = c:param("name")}) end)
assert(app:listen(":8080"))
```

Compila el script en un sol fitxer i, després, executa aquest fitxer en qualsevol màquina x86_64 Linux:

```sh
luna build hello.lua -o hello
./hello
```

Demana una salutació al servidor des d'un altre terminal:

```sh
curl localhost:8080/hello/Ada
```

```text
{"hello":"Ada"}
```

El binari conté la VM de Lua i només els mòduls estàndard que el programa fa servir. L'executable `luna` també conté un compilador de C i de C++, de manera que `luna cc` i `luna c++` també compilen aquests programes.

## Quatre maneres d'entrar

- **Primera vegada amb Lua?** Llegeix [Comença aquí](start/index.md) i, després, [Un recorregut per Lua](tour/index.md).
- **Coneixes Lua?** Llegeix [Conceptes](concepts/index.md) i, després, [Construeix un programa real](projects/index.md).
- **Necessites una resposta ara?** Mira a les [guies pràctiques](guides/index.md), al [receptari](cookbook/index.md) o a la [biblioteca estàndard](std/index.md).
- **Avaluant luna?** Llegeix [luna i altres eines](help/compare.md). Explica quan luna no és l'eina adequada.

## Estat

Luna està en beta. Les funcions marcades com a fetes funcionen i tenen proves, però cal esperar canvis que trenquin la compatibilitat. La versió actual és Lucero (0.2.3), la primera beta: [instal·la-la o compila luna des del codi font](start/install.md).

Luna funciona a Linux (amd64, arm64 i riscv64), macOS (silici d'Apple i Intel) i Windows (amd64). Des de qualsevol d'ells compila programes per a `linux/amd64`, `linux/arm64`, `linux/rv64`, `windows/amd64`, `macos/arm64` i `macos/amd64`, amb tots els mòduls de `@std` (vegeu [Objectius i modes d'optimització](reference/targets.md) per saber què canvia a cada sistema). WebAssembly encara no està disponible.

## Per als agents d'IA

[`llms.txt`](llms.txt) enumera cada pàgina d'aquest lloc en Markdown. [`llms-full.txt`](llms-full.txt) conté tota la referència de l'API en un sol fitxer.
