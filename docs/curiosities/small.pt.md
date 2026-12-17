---
title: Por que o hello world é pequeno
order: 20
---

# Por que o hello world é pequeno

Um programa que imprime uma linha vira um binário de cerca de 276 KB. Esse arquivo roda em qualquer máquina Linux x86_64, sem nada mais instalado. Esta página mostra para onde vão os bytes. [Executar e compilar](../concepts/runtime.md) explica o desenho por trás disso.

## Os tamanhos

O projeto de [Seu primeiro projeto](../start/project.md) gera estes tamanhos:

| Modo | Bytes |
|---|---|
| `-O speed` (o padrão) | 282,488 |
| `-O size` | 245,400 |
| `-O debug` | 1,228,568 |

`-O size` economiza 37,088 bytes. `-O debug` mantém o código que os outros dois modos descartam, e também as informações de depuração.

## Para onde vão os bytes

`luna readelf -S` lista as seções de um binário. Filtre as duas maiores:

```sh
luna readelf -S dist/hello | grep -E "\.rodata|\.text"
```

```text
  [ 2] .rodata           PROGBITS        00000000002002a0 0002a0 0086bc 00 AMS  0   0 32
  [ 5] .text             PROGBITS        000000000020ff80 00ef80 0339d1 00  AX  0   0 64
```

A coluna `Size` dá o tamanho em hexadecimal. `0339d1` são 211,409 bytes de código, e `0086bc` são 34,492 bytes de dados somente leitura.

O código é a máquina virtual do Lua e as funções em C que ela chama: formatação de strings, alocação de memória e as partes da biblioteca C que o Lua usa. O seu programa acrescenta apenas o seu bytecode, que é pequeno. A maior parte do binário é igual para todo programa Lua.

## Por que não há mais nada dentro

Quatro escolhas mantêm o binário pequeno:

- **Ligação estática.** O binário contém a sua biblioteca C. Ele não precisa de carregador dinâmico nem de biblioteca compartilhada, então o arquivo ELF não tem entrada de interpretador. Você pode verificar com `luna readelf -l dist/hello`, que não lista nenhum cabeçalho `INTERP`.
- **Bytecode.** O programa é compilado antes da compilação, e o binário guarda apenas o bytecode, e não um analisador.
- **Apenas os módulos padrão que o programa requer.** Um programa sem nenhum `require` de módulo padrão não recebe nenhum deles.
- **Otimização de tamanho sob demanda.** `-O size` deixa o código menor, ao custo de alguma velocidade.

## Onde o tamanho cresce

Cada módulo padrão que um programa usa acrescenta o seu código. O [encurtador de links](../projects/shortener.md) usa HTTP, um banco de dados e um gerador aleatório, e o seu binário tem 4,4 MB. A diferença vem dos módulos, e não do programa.

Veja também: [Um binário](../concepts/binary.md), sobre o que o próprio executável `luna` contém.
