---
title: Întrebări
order: 10
---

# Întrebări

## Ce este luna?

Luna este un runtime și un toolchain Lua 5.1 într-un singur executabil static. `luna run` rulează un script Lua. `luna build` transformă un program într-un binar static care rulează singur, fără să fie instalat altceva.

## Trebuie să instalez mai întâi Lua?

Nu. Executabilul `luna` conține Lua 5.1.5, bibliotecile lui standard și modulele din @std. `luna build` pune același runtime în fiecare binar pe care îl face.

## Am nevoie de un compilator C?

Nu. Luna conține Clang, LLVM și LLD. Nu rulează niciodată o unealtă din sistemul tău. `luna cc` și `luna c++` sunt compilatoare complete integrate în `luna`.

## Pot descărca o versiune lansată?

Da. Fiecare versiune lansată de pe [pagina cu versiuni](https://github.com/lunaboxhq/luna/releases) are o arhivă pentru fiecare sistem, iar instalatoarele `https://lunabox.org/install.sh` și `https://lunabox.org/install.ps1` descarcă una; [Instalează luna](../start/install.md) le are. Poți și să compilezi luna din sursă cu `luna task all`, cum descrie README-ul depozitului.

## Pe ce sisteme rulează luna și pentru care poate compila?

Luna însăși rulează pe Linux (amd64, arm64 și riscv64), macOS (Apple silicon și Intel) și Windows (amd64, Windows 10 versiunea 1903 sau mai nouă). De pe oricare dintre ele, `luna build` face executabile statice pentru `linux/amd64`, `linux/arm64`, `linux/rv64` (cu biblioteca C musl), `windows/amd64`, `macos/arm64` și `macos/amd64`. WebAssembly nu este disponibil încă. Vezi [Ținte și moduri de optimizare](../reference/targets.md).

## Cât de mare este un binar?

Un program care apelează `print` are 282,008 de octeți cu `-O speed` implicit, adică aproximativ 275 KiB. Această versiune a lunii l-a măsurat pe `linux/amd64`. Cu `-O size` are aproximativ 239 KiB. Vezi [Fă un binar mai mic](../guides/size.md).

## Luna este stabilă?

Nu încă. Luna este în beta: versiunea curentă este Lucero (0.2.3), prima beta. Funcționalitățile marcate ca gata în README funcționează și au teste, dar comenzile, opțiunile, ieșirea și `@std` se pot schimba încă înainte de 1.0.

## Luna rulează codul meu Lua 5.1?

Da. Luna rulează Lua 5.1.5, deci codul scris pentru Lua 5.1 rulează în `luna run` și în binare. Lua 5.1 nu are operatori pe biți și nici întregi pe 64 de biți. [`@std.bit`] și [`@std.int64`] le oferă.

## Luna are manager de pachete?

Luna administrează bibliotecile proiectului tău și nu are un registru propriu. `luna add github.com/owner/repo` adaugă un depozit git ca dependență: scrie `[dependencies]` în `Luna.toml`, fixează fișierele exacte în `Luna.lock` și le descarcă. `luna tidy` aduce cele două fișiere în acord cu codul. Vezi [Folosește bibliotecile altora](../guides/dependencies.md). Modulele proprii ale unui proiect sunt fișiere Lua din proiect, iar biblioteca standard, @std, este inclusă.

## Unde își păstrează luna cache-ul?

Luna folosește `LUNA_CACHE_DIR` când este setată. Altfel folosește directorul `cache` din propria instalare (lângă `lib/luna/`) când poate scrie acolo. Dacă nu poate, ca într-o instalare doar-citire, folosește `$XDG_CACHE_HOME/luna`, iar apoi `$HOME/.cache/luna`. Vezi [Variabile de mediu](../reference/environment.md).

## Unde găsesc sensul unui mesaj?

Rulează `luna --explain` cu codul din mesaj, de exemplu `luna --explain E0299`. Vezi [Coduri de eroare și de lint](../reference/codes.md).
