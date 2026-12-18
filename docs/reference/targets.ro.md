---
title: Ținte și moduri de optimizare
order: 40
---

# Ținte și moduri de optimizare

O țintă este sistemul de operare și procesorul pe care rulează un binar. `luna build` compilează implicit pentru gazdă. Opțiunea `-t`, sau `targets` din `[build]`, cere altele. Opțiunea `-O` alege pentru ce este optimizat binarul.

## Ținte suportate

Luna compilează executabile statice pentru șase ținte, de pe Linux, macOS sau Windows. Cele pentru Linux folosesc biblioteca C musl:

| Tu scrii | Triplet | Procesor |
|---|---|---|
| `linux/amd64`, `amd64`, `x86_64`, `x86_64-linux-musl` | `x86_64-unknown-linux-musl` | x86 pe 64 de biți |
| `linux/arm64`, `arm64`, `aarch64`, `aarch64-linux-musl` | `aarch64-unknown-linux-musl` | Arm pe 64 de biți |
| `linux/rv64`, `rv64`, `riscv64`, `riscv64-linux-musl` | `riscv64-unknown-linux-musl` | RISC-V pe 64 de biți |
| `windows/amd64`, `x86_64-windows-gnu` | `x86_64-unknown-windows-gnu` | Windows, x86 pe 64 de biți (mingw-w64, UCRT) |
| `macos/arm64`, `aarch64-macos` | `aarch64-apple-darwin` | macOS, Arm pe 64 de biți |
| `macos/amd64`, `x86_64-macos` | `x86_64-apple-darwin` | macOS, x86 pe 64 de biți |

Fiecare formă numește aceeași țintă. Prima formă, `os/arch`, este cea de folosit. Un nume simplu de procesor, de exemplu `arm64`, înseamnă Linux. Triplele `aarch64-linux-musl` și `x86_64-unknown-linux-musl` sunt și ele acceptate; orice alt mediu decât `musl` este refuzat.

Orice gazdă compilează pentru orice țintă, iar bundle-urile cu biblioteca C, anteturile ei și bibliotecile de rulare ale fiecărei ținte vin odată cu luna. Fiecare modul `@std` este disponibil pentru fiecare țintă. Dacă un sistem nu ar putea rula un modul, `luna build` ar refuza programul cu `E0413`, niciodată în timpul rulării; astăzi nu refuză niciunul. Binarul Windows este static peste UCRT; cel macOS este dinamic doar peste libSystem.

## Ce diferă de la un sistem la altul

Programele se comportă la fel peste tot, în afară de ce nu are sistemul însuși:

- **Windows** nu are legături simbolice (`fs.symlink` răspunde `unsupported`) și nici moduri POSIX. Nu are `USR1` și `USR2`, iar un proces se termină cu un cod de ieșire, niciodată cu un semnal, deci un copil nu poate prinde `TERM`. Un program nu poate trimite descriptori altui program, deci serverele `@std.http` cu `workers` nu rulează. Socketurile Unix sunt doar fluxuri. NTFS nu face diferență între majuscule și minuscule.
- **macOS** are un `fs.watch` care sondează și doar funcțiile integrate din compiler-rt pentru ținta sa: fără bibliotecile de rulare pentru sanitizere, acoperire, profilare sau stivă sigură. Nu are socketuri Unix abstracte, iar volumul APFS implicit nu face diferență între majuscule și minuscule.
- **Linux pe riscv64** nu are bibliotecă de rulare pentru stivă sigură.
- **C++** (`luna c++`) nu este disponibil încă pentru țintele Windows și macOS: nu au bundle cu libc++. C este disponibil.

Aceste limite țin de sistemul țintă. Sunt listate în notele [versiunii 0.2.0](https://github.com/lunaboxhq/luna/releases/tag/v0.2.0).

## Ținte pe care luna le refuză

Luna refuză o țintă pe care nu o compilează încă, cu un cod de eroare. Codurile sunt descrise în [Coduri de eroare și lint](codes.md).

| Tu scrii | Rezultat |
|---|---|
| `wasm`, `wasi`, `freebsd`, `windows/arm64` | `E0403`: sistemul de operare nu este încă suportat. |
| `linux/arm`, `linux/x86` | `E0403`: formatul de bytecode Lua diferă de cel al gazdei (32 de biți). |

Luna scrie bytecode Lua 5.1, iar dimensiunea și ordinea octeților lui trebuie să fie cele ale țintei. Țintele de mai sus au formatul gazdei, pe 64 de biți, cu octeți în ordine little-endian, deci același bytecode rulează pe toate.

## Moduri de optimizare

Opțiunea `-O`, sau `optimize` din `[build]`, ia una din trei valori. Implicit este `speed`.

| Mod | Opțiuni ale compilatorului C | Binar |
|---|---|---|
| `speed` | `-O2`, `-ffunction-sections -fdata-sections` | Cel mai rapid. Codul nefolosit este eliminat, iar simbolurile sunt șterse. |
| `size` | `-Os`, `-ffunction-sections -fdata-sections` | Cel mai mic. Codul nefolosit este eliminat, iar simbolurile sunt șterse. |
| `debug` | `-O0 -g` | Păstrează totul, inclusiv informațiile de depanare. Nu se elimină nimic. |

Niciun mod nu elimină informația de linie a codului Lua, deci un traceback arată în continuare fișierul și linia.

## Dimensiuni ale unui hello world

Măsurat cu această versiune de luna pe `linux/amd64`, un program care apelează `print` are aproximativ 275 KiB cu `-O speed`, aproximativ 239 KiB cu `-O size` și aproximativ 1.2 MiB cu `-O debug`. Dimensiunile se schimbă odată cu versiunea lui luna. Vezi [Fă un binar mai mic](../guides/size.md).

## Vezi și

- [Compilează pentru un alt procesor](../guides/cross.md): compilarea pentru `linux/arm64` pe altă mașină.
- [Luna.toml](toml.md): tabelul `[build]`.
