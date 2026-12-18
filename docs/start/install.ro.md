---
title: Instalează luna
order: 10
---

# Instalează luna

La final vei avea un executabil `luna`, iar `luna --version` îi afișează versiunea. Versiunea curentă este **Lucero** (0.2.3), prima versiune beta. Luna rulează pe Linux (amd64, arm64 și riscv64), macOS (Apple silicon și Intel) și Windows (amd64, Windows 10 versiunea 1903 sau mai nouă), iar compilează programe pentru mai multe sisteme, după cum spune [Targets](#targets).

Există trei moduri: instalatorul, o arhivă a versiunii pe care o descarci singur sau o compilare din codul sursă.

## Folosește instalatorul

Instalatorul descarcă versiunea, o verifică față de `SHA256SUMS` al versiunii, o dezarhivează într-un singur director și nu schimbă nimic altceva pe mașina ta. Nu modifică niciodată fișierele shell-ului tău: afișează linia pentru `PATH` (pe Windows întreabă mai întâi).

Pe Linux și macOS:

```sh
curl -fsSL https://lunabox.org/install.sh | sh
```

Pe Windows, în PowerShell:

```powershell
irm https://lunabox.org/install.ps1 | iex
```

luna ajunge în `$HOME/.luna` (`%USERPROFILE%\.luna` pe Windows). În acel prefix, `versions/<version>/` conține `luna` și `lib/` său, iar `bin/luna` este o legătură către el (pe Windows, `current` este un junction către versiune, iar `current` este cel care intră în `PATH`). Luna își păstrează și cache-ul acolo, în `versions/<version>/cache`, deci ștergerea unei versiuni îi șterge și cache-ul (`LUNA_CACHE_DIR` îl pune în altă parte; o instalare doar-citire trece pe `~/.cache/luna`). Adaugă în `PATH` directorul indicat, deschide un terminal nou și verifică versiunea:

```sh
luna --version
```

```text
luna 0.2.3 Lucero (<commit>)
```

Ambii instalatori primesc aceleași două opțiuni. Fiecare citește și o variabilă de mediu, pe care opțiunea o suprascrie.

| Opțiune | Variabilă | Sens |
|---|---|---|
| `--prefix DIR` (Windows: `-Prefix DIR`) | `LUNA_HOME` | Unde ajunge luna. Implicit este `$HOME/.luna`. |
| `--version V` (Windows: `-Version V`) | `LUNA_VERSION` | Versiunea de instalat, de exemplu `0.2.3`. Implicit este ultima. |

Opțiunile ajung la script după `sh -s --`:

```sh
curl -fsSL https://lunabox.org/install.sh | sh -s -- --prefix ~/tools/luna --version 0.2.3
```

Pe Windows, dă opțiunile scriptului ca un bloc de script. `-AddToPath` adaugă luna în `PATH`-ul utilizatorului fără să întrebe, iar `-NoPath` nu îl atinge niciodată:

```powershell
& ([scriptblock]::Create((irm https://lunabox.org/install.ps1))) -Prefix D:\luna -Version 0.2.3 -NoPath
```

Instalatorul pentru Unix are nevoie de `curl` sau `wget`, `tar`, `gzip` și `sha256sum` sau `shasum` și le verifică înainte să descarce ceva. Alege arhiva sistemului și arhitecturii tale. Rulează-l din nou ca să actualizezi: instalează versiunea nouă, îi îndreaptă `bin/luna` și o șterge pe cea veche.

## Descarcă o arhivă

Fiecare versiune are câte două arhive pentru fiecare sistem și `SHA256SUMS` cu sumele lor. Arhivele lui 0.2.3 sunt:

| Sistem | Arhivă |
|---|---|
| Linux | `luna-0.2.3-linux-amd64.tar.gz`, `luna-0.2.3-linux-arm64.tar.gz`, `luna-0.2.3-linux-rv64.tar.gz` |
| macOS | `luna-0.2.3-macos-arm64.tar.gz`, `luna-0.2.3-macos-amd64.tar.gz` |
| Windows | `luna-0.2.3-windows-amd64.zip` |

Sunt pe [pagina versiunilor](https://github.com/lunaboxhq/luna/releases/tag/v0.2.3). Fiecare conține un singur director cu `luna` (`luna.exe` pe Windows), `lib/` său (pachetele de ținte ale compilatorului, `@std`, serverul de limbaj și documentația lunii, pe care o servește `luna --tour`) și `LICENSE`.

Arhiva de mai sus este cea de descărcat. Același nume cu `-selfhost` înainte de extensie (`luna-0.2.3-linux-amd64-selfhost.tar.gz`) conține aceleași fișiere plus `lib/luna/host/`, backend-ul cu care este legat luna. Nimic din ce rulezi nu citește acest director, iar el reprezintă mai mult de jumătate din dimensiune, deci ai nevoie de acea arhivă doar ca să [compilezi luna singur](#compilează-din-codul-sursă) dintr-o versiune, fără rețea. Instalatorii iau prima arhivă.

1. Descarcă arhiva mașinii tale și fișierul cu sumele de control. Schimbă numele arhivei de mai jos cu al tău.

   ```sh
   curl -LO https://github.com/lunaboxhq/luna/releases/download/v0.2.3/luna-0.2.3-linux-amd64.tar.gz
   curl -LO https://github.com/lunaboxhq/luna/releases/download/v0.2.3/SHA256SUMS
   ```

2. Verifică arhiva față de sumele de control. Comanda afișează `OK` pentru ea. Pe macOS, folosește `shasum -a 256` în locul lui `sha256sum`.

   ```sh
   sha256sum --check --ignore-missing SHA256SUMS
   ```

3. Dezarhivează-o și pune directorul în `PATH`.

   ```sh
   tar -xzf luna-0.2.3-linux-amd64.tar.gz
   export PATH="$PWD/luna-0.2.3-linux-amd64:$PATH"
   ```

4. Verifică versiunea.

   ```sh
   luna --version
   ```

Pe Windows, în PowerShell, pașii sunt aceștia. Compară hash-ul pe care îl afișează `Get-FileHash` cu linia arhivei din `SHA256SUMS`:

```powershell
Invoke-WebRequest https://github.com/lunaboxhq/luna/releases/download/v0.2.3/luna-0.2.3-windows-amd64.zip -OutFile luna-0.2.3-windows-amd64.zip
Invoke-WebRequest https://github.com/lunaboxhq/luna/releases/download/v0.2.3/SHA256SUMS -OutFile SHA256SUMS
Get-FileHash luna-0.2.3-windows-amd64.zip -Algorithm SHA256
Expand-Archive luna-0.2.3-windows-amd64.zip -DestinationPath .
$env:Path = "$PWD\luna-0.2.3-windows-amd64;$env:Path"
luna --version
```

Luna își găsește fișierele într-un director `lib/luna/`, lângă executabil și în cele trei directoare de deasupra lui, așa că păstrează `lib/` lângă `luna` și nu muta executabilul singur. Pe Linux și macOS o legătură simbolică la `luna` funcționează, pentru că luna găsește directorul programului pe care îl rulează de fapt:

```sh
mkdir -p ~/.local/bin
ln -s "$PWD/luna-0.2.3-linux-amd64/luna" ~/.local/bin/luna
```

Luna este un program static. Nu are nevoie de nimic altceva pe mașina ta și nu folosește niciun compilator din sistemul tău.

## Compilează din codul sursă

Ai nevoie de un singur program: un executabil `luna`. Orice versiune publicată este bună (instaleaz-o în unul dintre modurile de mai sus). Luna se compilează cu luna, iar nimic altceva nu este necesar: niciun alt instrument de compilare și niciun compilator din sistemul tău. Compilarea din codul sursă funcționează pe Linux; pentru macOS și Windows, folosește o versiune publicată.

1. Clonează depozitul și intră în el.

   ```sh
   git clone https://github.com/lunaboxhq/luna
   cd luna
   ```

2. Compilează luna.

   ```sh
   luna task all
   ```

   Prima compilare durează mult. `luna task prepare` aduce sursele fixate și generează tabelele. `luna task gen0` descarcă sămânța, adică versiunea Alba (0.1.0), și o verifică cu suma fixată în `scripts/seed.lock`; apoi sămânța compilează backend-ul lunei, adică LLVM, Clang și LLD, din pachetele Alpine și din codul sursă LLVM. `luna build` compilează luna cu el, iar `luna task tour` construiește site-ul documentației lunii. Compilările următoare refolosesc această muncă. Dacă nu ai nevoie de site, rulează `luna task prepare gen0 compile`.

   Dacă nu ai deloc luna, `sh scripts/seed.sh` descarcă și dezarhivează sămânța în `build/seed/`; folosește `build/seed/luna` în locul lui `luna`.

3. Verifică versiunea.

   ```sh
   ./luna --version
   ```

   ```text
   luna 0.2.3 creciente (<commit>)
   ```

`luna build` scrie executabilul în `./luna`, în rădăcina depozitului. Executabilul are circa 250 MiB, pentru că are compilatorul în interior. O compilare dintr-un commit care nu este o versiune publicată spune `creciente` (în creștere) în locul numelui versiunii.

Docker nu este necesar. Este încă un mod de a face generația 0, de la zero și fără nicio luna anterioară: `luna task gen0 -- --docker`. Așa verifică proiectul că sămânța este cinstită.

## Targets

`luna build` creează executabile statice pentru aceste ținte, cu aceeași `luna`, din oricare dintre ele:

- Linux: `linux/amd64`, `linux/arm64` și `linux/rv64`.
- Windows: `windows/amd64`.
- macOS: `macos/arm64` și `macos/amd64`.

```sh
luna build -t linux/arm64 -t windows/amd64
```

Bundle-urile cu biblioteca C, antetele ei și bibliotecile de runtime ale fiecărei ținte vin cu versiunea publicată și cu o compilare din codul sursă. Nu instalezi nimic pentru o țintă.

## Rulează testele (opțional)

`luna task smoke -- all` rulează toate testele. Testele rulează cu un mediu gol, deci arată că luna nu are nevoie de nimic din sistemul tău. Rularea durează ceva timp.

Următorul: [Primul tău program](hello.md).
