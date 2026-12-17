---
title: luna
order: 0
---

# luna

Luna é um runtime e toolchain de Lua 5.1 em um único executável estático. `luna run` executa um script Lua. `luna build` transforma o mesmo script em um binário independente, sem runtime nem biblioteca compartilhada para instalar.

```lua no-run
local server = require("@std.http.server")

local app = server.app()
app:get("/", function(c) return c:text("Hello from one file") end)
app:get("/hello/:name", function(c) return c:json({hello = c:param("name")}) end)
assert(app:listen(":8080"))
```

Compile o script em um único arquivo e execute esse arquivo em qualquer máquina Linux x86_64:

```sh
luna build hello.lua -o hello
./hello
```

Peça uma saudação ao servidor em outro terminal:

```sh
curl localhost:8080/hello/Ada
```

```text
{"hello":"Ada"}
```

O binário contém a VM do Lua e apenas os módulos padrão que o programa usa. O executável `luna` também contém um compilador de C e C++, então `luna cc` e `luna c++` compilam esses programas também.

## Quatro caminhos para começar

- **Primeira vez com Lua?** Leia [Comece aqui](start/index.md) e depois [Um tour pelo Lua](tour/index.md).
- **Já conhece Lua?** Leia [Conceitos](concepts/index.md) e depois [Construa um programa real](projects/index.md).
- **Precisa de uma resposta agora?** Consulte os [guias práticos](guides/index.md), o [livro de receitas](cookbook/index.md) ou a [biblioteca padrão](std/index.md).
- **Avaliando o luna?** Leia [luna e outras ferramentas](help/compare.md). Ele diz quando o luna é a escolha errada.

## Status

O luna está em beta. As funcionalidades listadas como prontas funcionam e têm testes, mas espere mudanças incompatíveis. A versão atual é Lucero (0.2.3), a primeira beta: [instale-o ou compile o luna a partir do código-fonte](start/install.md).

O luna roda em Linux (amd64, arm64 e riscv64), macOS (Apple silicon e Intel) e Windows (amd64). De qualquer um deles ele gera programas para `linux/amd64`, `linux/arm64`, `linux/rv64`, `windows/amd64`, `macos/arm64` e `macos/amd64`, com todos os módulos de `@std` (veja [Alvos e modos de otimização](reference/targets.md) para saber o que muda em cada sistema). WebAssembly ainda não está disponível.

## Para agentes de IA

[`llms.txt`](llms.txt) lista todas as páginas deste site em Markdown. [`llms-full.txt`](llms-full.txt) reúne toda a referência da API em um único arquivo.
