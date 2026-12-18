---
title: Perguntas
order: 10
---

# Perguntas

## O que é o luna?

O luna é um runtime e toolchain de Lua 5.1 em um único executável estático. `luna run` executa um script Lua. `luna build` transforma um programa em um binário estático que roda sozinho, sem nada mais instalado.

## Preciso instalar o Lua antes?

Não. O executável `luna` contém o Lua 5.1.5, as suas bibliotecas padrão e os módulos de @std. O `luna build` coloca o mesmo runtime em cada binário que gera.

## Preciso de um compilador de C?

Não. O luna contém Clang, LLVM e LLD. Ele nunca executa uma ferramenta do seu sistema. `luna cc` e `luna c++` são compiladores completos embutidos no `luna`.

## Posso baixar uma versão publicada?

Sim. Cada release na [página de releases](https://github.com/lunaboxhq/luna/releases) tem um arquivo por sistema, e os instaladores `https://lunabox.org/install.sh` e `https://lunabox.org/install.ps1` baixam um deles; [Instale o luna](../start/install.md) os descreve. Você também pode compilar o luna a partir do código-fonte com `luna task all`, como descreve o README do repositório.

## Em quais sistemas o luna roda, e para quais ele consegue gerar?

O próprio luna roda em Linux (amd64, arm64 e riscv64), macOS (Apple silicon e Intel) e Windows (amd64, Windows 10 versão 1903 ou posterior). De qualquer um deles, `luna build` gera executáveis estáticos para `linux/amd64`, `linux/arm64`, `linux/rv64` (com a biblioteca C musl), `windows/amd64`, `macos/arm64` e `macos/amd64`. WebAssembly ainda não está disponível. Veja [Alvos e modos de otimização](../reference/targets.md).

## Qual é o tamanho de um binário?

Um programa que chama `print` tem 282,008 bytes com o `-O speed` padrão, cerca de 275 KiB. Esta versão do luna mediu isso em `linux/amd64`. Com `-O size`, fica em torno de 239 KiB. Veja [Deixar um binário menor](../guides/size.md).

## O luna é estável?

Ainda não. O luna está em beta: a versão atual é Lucero (0.2.3), a primeira beta. As funcionalidades que o README marca como prontas funcionam e têm testes, mas comandos, flags, saídas e `@std` ainda podem mudar antes da 1.0.

## O luna executa o meu código Lua 5.1?

Sim. O luna roda o Lua 5.1.5, então código escrito para o Lua 5.1 roda no `luna run` e nos binários. O Lua 5.1 não tem operadores de bits nem inteiros de 64 bits. [`@std.bit`] e [`@std.int64`] os oferecem.

## O luna tem um gerenciador de pacotes?

O luna gerencia as bibliotecas do seu projeto, e não tem um registro próprio. `luna add github.com/owner/repo` adiciona um repositório git como dependência: escreve `[dependencies]` no `Luna.toml`, fixa os arquivos exatos no `Luna.lock` e os baixa. `luna tidy` deixa os dois arquivos fiéis ao código. Veja [Usar bibliotecas de outros](../guides/dependencies.md). Os módulos do próprio projeto são arquivos Lua dentro do projeto, e a biblioteca padrão, @std, já vem embutida.

## Onde o luna guarda o seu cache?

O luna usa `LUNA_CACHE_DIR` quando essa variável está definida. Caso contrário, usa o diretório `cache` dentro da sua própria instalação (ao lado de `lib/luna/`), quando consegue gravar nele. Se não consegue, como numa instalação somente leitura, usa `$XDG_CACHE_HOME/luna` e, depois, `$HOME/.cache/luna`. Veja [Variáveis de ambiente](../reference/environment.md).

## Onde encontro o significado de uma mensagem?

Execute `luna --explain` com o código que aparece na mensagem, como `luna --explain E0299`. Veja [Códigos de erro e de lint](../reference/codes.md).
