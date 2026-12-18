---
title: Alvos e modos de otimização
order: 40
---

# Alvos e modos de otimização

Um alvo é o sistema operacional e a CPU em que um binário roda. O `luna build` gera para o host por padrão. A flag `-t`, ou `targets` em `[build]`, pede outros. A flag `-O` escolhe para o que o binário é otimizado.

## Alvos suportados

O luna gera executáveis estáticos para seis alvos, a partir de Linux, macOS ou Windows. Os alvos Linux usam a biblioteca C musl:

| Você escreve | Tripla | CPU |
|---|---|---|
| `linux/amd64`, `amd64`, `x86_64`, `x86_64-linux-musl` | `x86_64-unknown-linux-musl` | x86 de 64 bits |
| `linux/arm64`, `arm64`, `aarch64`, `aarch64-linux-musl` | `aarch64-unknown-linux-musl` | Arm de 64 bits |
| `linux/rv64`, `rv64`, `riscv64`, `riscv64-linux-musl` | `riscv64-unknown-linux-musl` | RISC-V de 64 bits |
| `windows/amd64`, `x86_64-windows-gnu` | `x86_64-unknown-windows-gnu` | Windows, x86 de 64 bits (mingw-w64, UCRT) |
| `macos/arm64`, `aarch64-macos` | `aarch64-apple-darwin` | macOS, Arm de 64 bits |
| `macos/amd64`, `x86_64-macos` | `x86_64-apple-darwin` | macOS, x86 de 64 bits |

Cada forma nomeia o mesmo alvo. A primeira forma, `os/arch`, é a que você deve usar. Um nome de CPU sem sistema, como `arm64`, significa Linux. As triplas `aarch64-linux-musl` e `x86_64-unknown-linux-musl` também são aceitas; qualquer outro ambiente que não seja `musl` é recusado.

Qualquer host gera para qualquer alvo, e os bundles com a biblioteca C, os seus cabeçalhos e as bibliotecas de runtime de todos os alvos vêm com o luna. Todo módulo de `@std` está disponível em todos os alvos. Se um sistema não conseguisse rodar um módulo, `luna build` recusaria o programa com `E0413`, nunca em tempo de execução; hoje nenhum é recusado. O binário do Windows é estático sobre a UCRT; o do macOS é dinâmico apenas sobre o libSystem.

## O que muda em cada sistema

Os programas se comportam da mesma forma em todos os lugares, exceto pelo que o próprio sistema não tem:

- **Windows** não tem links simbólicos (`fs.symlink` responde `unsupported`) nem modos POSIX. Não tem `USR1` nem `USR2`, e um processo termina com um código de saída, nunca com um sinal, então um filho não consegue capturar `TERM`. Um programa não pode passar descritores a outro, então os servidores de `@std.http` com `workers` não rodam. Sockets Unix são apenas streams. O NTFS não diferencia maiúsculas de minúsculas.
- **macOS** tem um `fs.watch` por polling, e apenas os builtins do compiler-rt no seu alvo: nenhum runtime de sanitizer, de cobertura, de perfil ou de safe-stack. Não tem sockets Unix abstratos, e o volume APFS padrão não diferencia maiúsculas de minúsculas.
- **Linux em riscv64** não tem runtime de safe-stack.
- **C++** (`luna c++`) ainda não está disponível para os alvos Windows e macOS: eles não têm um bundle de libc++. C está.

Essas limitações pertencem ao sistema alvo. Elas estão listadas nas notas da [release 0.2.0](https://github.com/lunaboxhq/luna/releases/tag/v0.2.0).

## Alvos que o luna recusa

O luna recusa um alvo que ainda não gera com um código de erro. Os códigos são descritos em [Códigos de erro e de lint](codes.md).

| Você escreve | Resultado |
|---|---|
| `wasm`, `wasi`, `freebsd`, `windows/arm64` | `E0403`: o sistema operacional ainda não é suportado. |
| `linux/arm`, `linux/x86` | `E0403`: o formato de bytecode do Lua difere do host (32 bits). |

O luna gera bytecode do Lua 5.1, e o seu tamanho e a ordem dos bytes devem coincidir com os do alvo. Os alvos acima compartilham o formato 64 bits little-endian do host, então o mesmo bytecode roda em todos eles.

## Modos de otimização

A flag `-O`, ou `optimize` em `[build]`, aceita um de três valores. O padrão é `speed`.

| Modo | Flags do compilador C | Binário |
|---|---|---|
| `speed` | `-O2`, `-ffunction-sections -fdata-sections` | O mais rápido. O código não usado é removido e os símbolos são retirados. |
| `size` | `-Os`, `-ffunction-sections -fdata-sections` | O menor. O código não usado é removido e os símbolos são retirados. |
| `debug` | `-O0 -g` | Mantém tudo, incluindo as informações de depuração. Nada é removido. |

Nenhum modo remove as informações de linha do código Lua, então um traceback ainda mostra o arquivo e a linha.

## Tamanhos de um hello world

Medido com esta versão do luna em `linux/amd64`, um programa que chama `print` tem cerca de 275 KiB com `-O speed`, cerca de 239 KiB com `-O size` e cerca de 1.2 MiB com `-O debug`. Os tamanhos mudam com a versão do luna. Veja [Deixe um binário menor](../guides/size.md).

## Veja também

- [Gere para outra CPU](../guides/cross.md): gerar para `linux/arm64` em outra máquina.
- [Luna.toml](toml.md): a tabela `[build]`.
