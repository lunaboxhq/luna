---
title: Variabile de mediu
order: 30
---

# Variabile de mediu

Luna citește variabilele de mai jos. Niciuna nu este obligatorie. Fiecare rând numește comenzile care o citesc.

## Cache

| Variabilă | Folosită de | Înseamnă |
|---|---|---|
| `LUNA_CACHE_DIR` | `luna build`, și comenzile care rulează LuaLS | Directorul cache-ului. Are prioritate. |
| `XDG_CACHE_HOME` | la fel | Baza cache-ului: cache-ul este `$XDG_CACHE_HOME/luna`. Se folosește când `LUNA_CACHE_DIR` nu e setată și directorul `cache` al lunii nu poate fi scris. |
| `HOME` | la fel | Baza cache-ului: cache-ul este `$HOME/.cache/luna`. Se folosește când nu se aplică niciuna dintre cele de mai sus. |
| `LUNA_OFFLINE` | `luna add`, `tidy`, `run`, `test` și `build` | Nevidă și nu `0`: nu folosește niciodată rețeaua. Un fișier fixat care nu este în cache este eroarea `E1207`. |

Cache-ul păstrează runtime-ul Lua compilat și modulele @std compilate, pe care `luna build` le refolosește. Păstrează și fișierele de care are nevoie LuaLS pentru `luna lint`, `luna fmt`, `luna doc` și `luna lsp`. Fără `LUNA_CACHE_DIR`, cache-ul este directorul `cache` al lunii care rulează (directorul care ține `lib/luna/`, de exemplu `~/.luna/versions/0.2.3/cache`), când luna poate să-l creeze și să scrie în el. O instalare doar-citire (`/usr/local`, un manager de pachete) nu poate, și atunci cache-ul este în `$XDG_CACHE_HOME/luna` sau `$HOME/.cache/luna`. Când nu se poate folosi niciuna dintre acestea, aceste comenzi se opresc cu un mesaj care numește `LUNA_CACHE_DIR` și `HOME`.

## Limbă

| Variabilă | Folosită de | Înseamnă |
|---|---|---|
| `LUNA_LANG` | fiecare comandă | Limba mesajelor și a ajutorului: `en`, `es`, `pt`, `fr`, `it`, `ro` sau `ca`. |
| `LC_ALL`, `LC_MESSAGES`, `LANG` | fiecare comandă | Limba când `LUNA_LANG` nu e setată. Decide prima care e setată și nu e goală. |

De exemplu, `LUNA_LANG=es luna --help` afișează ajutorul în spaniolă. Codul nu se traduce: numele comenzilor, opțiunilor și codurilor de eroare sunt la fel în fiecare limbă.

## Verificări

| Variabilă | Folosită de | Înseamnă |
|---|---|---|
| `LUNA_LINT` | `luna build`, `luna run`, `luna test` | `off`, `0`, `false` sau `no` oprește verificările linterului în aceste comenzi: refuzul unei compilări și ajutorul după un eșec. `luna lint` rulează în continuare. |

## Jurnale

| Variabilă | Folosită de | Înseamnă |
|---|---|---|
| `LUNA_LOG` | [`@std.log`] | Cel mai mic nivel și nivelurile modulelor numite: `LUNA_LOG=debug,db=warn`. Nivelurile sunt `trace`, `debug`, `info`, `warn`, `error` și `off`. |
| `LUNA_LOG_FORMAT` | [`@std.log`] | `text` (implicit) sau `json`. |

Aceste variabile câștigă în fața opțiunilor pe care le transmite programul către [`@std.log`]. Un program le poate seta doar pentru el, deci cel care îl rulează poate vedea mereu mai mult.

## Culorile terminalului

| Variabilă | Înseamnă |
|---|---|
| `NO_COLOR` | Nevidă: fără culori. Vezi [no-color.org](https://no-color.org). |
| `FORCE_COLOR` | Nevidă: culori chiar când ieșirea nu e un terminal. `0` până la `3` aleg adâncimea: fără, 16, 256 sau 16 milioane de culori. |
| `COLORTERM` | `truecolor` sau `24bit`: 16 milioane de culori. |
| `TERM` | `*-256color` dă 256 de culori. `dumb` nu dă niciuna. |
| `COLORFGBG` | Culoarea de fundal, când terminalul nu o raportează. |
| `COLUMNS` | Lățimea ajutorului, când ieșirea nu e un terminal. |

## Compilarea lui luna

| Variabilă | Folosită de | Înseamnă |
|---|---|---|
| `LUNA_JOBS` | `luna task gen0`, `luna task backend` | Numărul de joburi paralele ale compilării backend-ului (și al containerului Docker care face generația 0 de la zero). Implicit `2`. |

## Setate de luna

Luna setează `LUNA_TRACE` pentru propriul ei mod `--watch`, și o șterge înainte ca un program să ruleze. Nu o seta tu.

## Nu sunt citite de luna

Luna nu rulează niciodată un program pe care îl găsește în `PATH`. `luna build`, `luna lint` și `luna fmt` folosesc uneltele care vin cu luna. Un program poate găsi și rula programe din `PATH` cu [`@std.process`].

## Vezi și

- [Comanda luna](cli.md): opțiunile fiecărei comenzi.
- [Luna.toml](toml.md): setările pe care un proiect le ține în fișierul lui.
