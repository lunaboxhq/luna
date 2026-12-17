---
title: De ce hello world este mic
order: 20
---

# De ce hello world este mic

Un program care afișează o linie devine un binar de aproximativ 276 KB. Acel fișier rulează pe orice mașină Linux x86_64, fără să fie instalat altceva. Această pagină arată unde se duc octeții. [Rulare și compilare](../concepts/runtime.md) explică designul din spatele lor.

## Dimensiunile

Proiectul din [Primul tău proiect](../start/project.md) se compilează la aceste dimensiuni:

| Mod | Octeți |
|---|---|
| `-O speed` (implicit) | 282,488 |
| `-O size` | 245,400 |
| `-O debug` | 1,228,568 |

`-O size` economisește 37,088 de octeți. `-O debug` păstrează codul pe care celelalte două moduri îl elimină, plus informațiile de depanare.

## Unde se duc octeții

`luna readelf -S` listează secțiunile unui binar. Filtrează-le pentru cele mai mari două:

```sh
luna readelf -S dist/hello | grep -E "\.rodata|\.text"
```

```text
  [ 2] .rodata           PROGBITS        00000000002002a0 0002a0 0086bc 00 AMS  0   0 32
  [ 5] .text             PROGBITS        000000000020ff80 00ef80 0339d1 00  AX  0   0 64
```

Coloana `Size` dă dimensiunea în hexazecimal. `0339d1` înseamnă 211,409 de octeți de cod, iar `0086bc` înseamnă 34,492 de octeți de date doar pentru citire.

Codul este mașina virtuală Lua și funcțiile C pe care le apelează: formatarea șirurilor, alocarea memoriei și părțile bibliotecii C pe care le folosește Lua. Programul tău adaugă doar bytecode-ul său, care este mic. Cea mai mare parte a binarului este la fel pentru fiecare program Lua.

## De ce nu există altceva în el

Patru alegeri păstrează binarul mic:

- **Linkare statică.** Binarul conține biblioteca lui C. Nu are nevoie de încărcător dinamic și de bibliotecă partajată, deci fișierul ELF nu are intrare de interpretor. Poți verifica asta cu `luna readelf -l dist/hello`, care nu listează niciun antet `INTERP`.
- **Bytecode.** Programul este compilat înainte de compilare, iar binarul conține doar bytecode-ul, nu un parser.
- **Doar modulele standard pe care le cere programul.** Un program fără `require` al unui modul standard nu primește niciunul.
- **Optimizarea dimensiunii la cerere.** `-O size` face codul mai mic, cu un cost în viteză.

## Unde crește dimensiunea

Fiecare modul standard pe care îl folosește un program adaugă codul lui. [Scurtătorul de linkuri](../projects/shortener.md) folosește HTTP, o bază de date și un generator aleator, iar binarul lui are 4.4 MB. Diferența vine din module, nu din program.

Vezi și: [Un singur binar](../concepts/binary.md) pentru ce conține chiar executabilul `luna`.
