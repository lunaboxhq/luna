---
title: Ținte
order: 80
---

# Ținte

O țintă este platforma pe care rulează un binar. O alegi cu `-t`, în forma `os/arch`: `linux/amd64`, `linux/arm64`, `linux/rv64`, `windows/amd64`, `macos/arm64` sau `macos/amd64`. Luna traduce fiecare nume în tripletul pe care îl folosește compilatorul ei. `amd64` înseamnă `x86_64`, `arm64` înseamnă `aarch64`, iar `rv64` înseamnă `riscv64`. Un nume fără sistem, cum este `-t arm64`, înseamnă Linux.

| Țintă | Triplu | Procesor |
|---|---|---|
| `linux/amd64` | `x86_64-linux-musl` | Intel și AMD pe 64 de biți |
| `linux/arm64` | `aarch64-linux-musl` | ARM pe 64 de biți |
| `linux/rv64` | `riscv64-linux-musl` | RISC-V pe 64 de biți |
| `windows/amd64` | `x86_64-windows-gnu` | Intel și AMD pe 64 de biți, Windows |
| `macos/arm64` | `aarch64-apple-darwin` | Procesoare Apple, Arm pe 64 de biți |
| `macos/amd64` | `x86_64-apple-darwin` | Mac-uri Intel pe 64 de biți |

Oricare dintre sistemele pe care rulează luna (Linux, macOS și Windows) compilează pentru fiecare țintă din tabel. WebAssembly nu este disponibil încă. Dacă îl numești, eșuează cu o eroare, de exemplu `E0403: wasm: operating system not supported yet`.

## Binare Linux statice

Fiecare țintă Linux folosește musl, o bibliotecă C mică, iar fiecare binar este static. Un binar își poartă propria bibliotecă C, deci nu are nevoie de `libc.so` sau de un încărcător dinamic pe mașina unde rulează. Alternativa, legarea la biblioteca C a sistemului, funcționează doar pe mașini cu o versiune potrivită. Luna a ales binare statice, ca un binar compilat o singură dată să ruleze pe orice mașină Linux cu același procesor.

## Un bundle pentru fiecare țintă

O țintă are nevoie de bundle-ul ei: biblioteca C, anteturile ei și bibliotecile de rulare pentru acel procesor. Bundle-urile tuturor țintelor vin odată cu luna, în `lib/luna/targets/`, deci nu instalezi nimic ca să compilezi pentru altă țintă. [Instalează luna](../start/install.md) spune de unde vin.

Luna acceptă doar ținte pe 64 de biți, cu octeții în ordine little-endian. Bytecode-ul Lua 5.1 depinde de dimensiunea numerelor și de ordinea octeților, deci sunt acceptate doar țintele care au același format ca gazda.

## Binare reproductibile

Luna dă aceiași octeți pentru aceleași surse. Numele fișierelor dintr-un binar sunt relative la rădăcina proiectului, iar niciun timp sau cale de compilare nu intră în el. Compilează o copie a unui proiect în alt director și compară cele două binare:

```sh
cp -r hello ../hello-copy
(cd ../hello-copy && luna build)
cmp dist/hello ../hello-copy/dist/hello && echo "the same bytes"
```

```text
the same bytes
```

Binarele reproductibile te lasă să verifici ce livrezi. Compilează proiectul tu și compară octeții cu fișierul pe care l-ai primit.

## Mai multe ținte deodată

Dă `-t` de mai multe ori ca să compilezi pentru mai multe ținte într-o singură comandă. Fiecare binar își ia numele din țintă:

```sh
luna build -t linux/amd64 -t linux/arm64
```

```text
❯ luna build  hello 0.1.0 · speed · 2 targets
  ✓ resolve linux/amd64  lua: src/main.lua + 1 module
  ✓ compile linux/amd64  1 object
  ✓ link linux/amd64     276 KB
  ✓ resolve linux/arm64  lua: src/main.lua + 1 module
  ✓ compile linux/arm64  1 object
  ✓ link linux/arm64     276 KB
● built hello 0.1.0 in 0.7 s
  dist/hello-linux-amd64   276 KB
  dist/hello-linux-arm64   276 KB
```

Cu `-o`, poți numi o singură țintă, pentru că un fișier nu poate conține mai multe programe. Comanda se oprește atunci cu o eroare. [Primul tău proiect](../start/project.md) compilează câte o țintă pe rând.

## Dimensiunile diferă în funcție de procesor

Același proiect mic se compilează în dimensiuni diferite pentru fiecare țintă. Măsurat aici cu modul implicit `-O speed`, proiectul din [Primul tău proiect](../start/project.md) dă 276 KB pentru `linux/amd64`, 276 KB pentru `linux/arm64` și 226 KB pentru `linux/rv64`. Modurile `-O` schimbă dimensiunea pe fiecare țintă, după cum arată [Rulare și compilare](runtime.md).

Vezi și: [Instalează luna](../start/install.md) pentru bundle-urile de ținte și [referința țintelor](../reference/targets.md) pentru tabelul modurilor `-O`.
