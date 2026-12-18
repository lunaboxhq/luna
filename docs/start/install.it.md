---
title: Installare luna
order: 10
---

# Installare luna

Alla fine hai un eseguibile `luna`, e `luna --version` stampa la sua versione. La versione attuale è **Lucero** (0.2.3), la prima beta. luna gira su Linux (amd64, arm64 e riscv64), macOS (Apple silicon e Intel) e Windows (amd64, Windows 10 versione 1903 o successive), e compila programmi per altri sistemi, come dice [Targets](#targets).

Ci sono tre modi: l'installer, un archivio della versione che scarichi tu, oppure una compilazione dal codice sorgente.

## Usare l'installer

L'installer scarica la versione, la verifica con il file `SHA256SUMS` della versione, la decomprime in una sola directory e non cambia nient'altro sulla tua macchina. Non modifica mai i file della tua shell: stampa la riga per il tuo `PATH` (su Windows lo chiede prima).

Su Linux e macOS:

```sh
curl -fsSL https://lunabox.org/install.sh | sh
```

Su Windows, in PowerShell:

```powershell
irm https://lunabox.org/install.ps1 | iex
```

luna va in `$HOME/.luna` (`%USERPROFILE%\.luna` su Windows). Dentro quel prefisso, `versions/<version>/` contiene `luna` e la sua `lib/`, e `bin/luna` è un collegamento ad esso (su Windows, `current` è una junction verso la versione, e `current` è ciò che va nel tuo `PATH`). Luna tiene anche la sua cache lì, in `versions/<version>/cache`, quindi rimuovere una versione rimuove la sua cache (`LUNA_CACHE_DIR` la sposta altrove; un'installazione in sola lettura ripiega su `~/.cache/luna`). Aggiungi al tuo `PATH` la directory che ti indica, apri un nuovo terminale e controlla la versione:

```sh
luna --version
```

```text
luna 0.2.3 Lucero (<commit>)
```

Entrambi gli installer accettano le stesse due opzioni. Ciascuno legge anche una variabile d'ambiente, che l'opzione sovrascrive.

| Opzione | Variabile | Significato |
|---|---|---|
| `--prefix DIR` (Windows: `-Prefix DIR`) | `LUNA_HOME` | Dove va luna. Il default è `$HOME/.luna`. |
| `--version V` (Windows: `-Version V`) | `LUNA_VERSION` | La versione da installare, come `0.2.3`. Il default è l'ultima. |

Le opzioni arrivano allo script dopo `sh -s --`:

```sh
curl -fsSL https://lunabox.org/install.sh | sh -s -- --prefix ~/tools/luna --version 0.2.3
```

Su Windows, passa le opzioni allo script come blocco di script. `-AddToPath` aggiunge luna al tuo `PATH` utente senza chiedere, e `-NoPath` non lo tocca mai:

```powershell
& ([scriptblock]::Create((irm https://lunabox.org/install.ps1))) -Prefix D:\luna -Version 0.2.3 -NoPath
```

L'installer Unix richiede `curl` o `wget`, `tar`, `gzip` e `sha256sum` o `shasum`, e li controlla prima di scaricare qualsiasi cosa. Sceglie l'archivio del tuo sistema e della tua architettura. Eseguilo di nuovo per aggiornare: installa la nuova versione, fa puntare `bin/luna` ad essa e rimuove quella vecchia.

## Scaricare un archivio

Ogni versione ha due archivi per sistema, e `SHA256SUMS` con le loro somme di controllo. Gli archivi della 0.2.3 sono:

| Sistema | Archivio |
|---|---|
| Linux | `luna-0.2.3-linux-amd64.tar.gz`, `luna-0.2.3-linux-arm64.tar.gz`, `luna-0.2.3-linux-rv64.tar.gz` |
| macOS | `luna-0.2.3-macos-arm64.tar.gz`, `luna-0.2.3-macos-amd64.tar.gz` |
| Windows | `luna-0.2.3-windows-amd64.zip` |

Sono nella [pagina delle versioni](https://github.com/lunaboxhq/luna/releases/tag/v0.2.3). Ciascuno contiene una sola directory con `luna` (`luna.exe` su Windows), la sua `lib/` (i bundle dei target del compilatore, `@std`, il server di linguaggio e la documentazione di luna, che `luna --tour` serve) e la `LICENSE`.

L'archivio qui sopra è quello da scaricare. Lo stesso nome con `-selfhost` prima dell'estensione (`luna-0.2.3-linux-amd64-selfhost.tar.gz`) contiene gli stessi file più `lib/luna/host/`, il backend con cui luna è collegato. Nulla di ciò che esegui legge quella directory, e pesa più della metà, quindi ti serve quell'archivio solo per [compilare luna stesso](#compilare-dal-codice-sorgente) da una versione senza accesso alla rete. Gli installer prendono il primo archivio.

1. Scarica l'archivio della tua macchina e il file con le somme di controllo. Cambia qui sotto il nome dell'archivio con quello tuo.

   ```sh
   curl -LO https://github.com/lunaboxhq/luna/releases/download/v0.2.3/luna-0.2.3-linux-amd64.tar.gz
   curl -LO https://github.com/lunaboxhq/luna/releases/download/v0.2.3/SHA256SUMS
   ```

2. Verifica l'archivio con le somme di controllo. Il comando stampa `OK` per esso. Su macOS, usa `shasum -a 256` al posto di `sha256sum`.

   ```sh
   sha256sum --check --ignore-missing SHA256SUMS
   ```

3. Decomprimilo e metti la directory nel tuo `PATH`.

   ```sh
   tar -xzf luna-0.2.3-linux-amd64.tar.gz
   export PATH="$PWD/luna-0.2.3-linux-amd64:$PATH"
   ```

4. Controlla la versione.

   ```sh
   luna --version
   ```

Su Windows, in PowerShell, i passaggi sono questi. Confronta l'hash che stampa `Get-FileHash` con la riga dell'archivio in `SHA256SUMS`:

```powershell
Invoke-WebRequest https://github.com/lunaboxhq/luna/releases/download/v0.2.3/luna-0.2.3-windows-amd64.zip -OutFile luna-0.2.3-windows-amd64.zip
Invoke-WebRequest https://github.com/lunaboxhq/luna/releases/download/v0.2.3/SHA256SUMS -OutFile SHA256SUMS
Get-FileHash luna-0.2.3-windows-amd64.zip -Algorithm SHA256
Expand-Archive luna-0.2.3-windows-amd64.zip -DestinationPath .
$env:Path = "$PWD\luna-0.2.3-windows-amd64;$env:Path"
luna --version
```

Luna trova i suoi file in una directory `lib/luna/`, accanto all'eseguibile e nelle tre directory sopra di esso, quindi tieni `lib/` accanto a `luna` e non spostare l'eseguibile da solo. Su Linux e macOS un collegamento simbolico a `luna` funziona, perché luna trova la directory del programma che esegue davvero:

```sh
mkdir -p ~/.local/bin
ln -s "$PWD/luna-0.2.3-linux-amd64/luna" ~/.local/bin/luna
```

Luna è un programma statico. Non ha bisogno di nient'altro sulla tua macchina e non usa nessun compilatore del tuo sistema.

## Compilare dal codice sorgente

Ti serve un solo programma: un luna. Va bene qualsiasi versione pubblicata (installala con uno dei modi qui sopra). luna è compilato da luna, e non serve nient'altro: nessun altro strumento di compilazione e nessun compilatore del tuo sistema. Compilare dal codice sorgente funziona su Linux; per macOS e Windows, usa una versione pubblicata.

1. Clona il repository ed entraci.

   ```sh
   git clone https://github.com/lunaboxhq/luna
   cd luna
   ```

2. Compila luna.

   ```sh
   luna task all
   ```

   La prima compilazione richiede molto tempo. `luna task prepare` scarica le sorgenti fissate e genera le tabelle. `luna task gen0` scarica il seme, cioè la versione Alba (0.1.0), e lo verifica con la somma fissata in `scripts/seed.lock`; poi il seme compila il backend di luna, cioè LLVM, Clang e LLD, dai pacchetti di Alpine e dal codice sorgente di LLVM. `luna build` compila luna con esso, e `luna task tour` compila il sito della documentazione di luna. Le compilazioni successive riutilizzano quel lavoro. Se non ti serve il sito, esegui `luna task prepare gen0 compile`.

   Se non hai nessun luna, `sh scripts/seed.sh` scarica e decomprime il seme in `build/seed/`; usa `build/seed/luna` al posto di `luna`.

3. Controlla la versione.

   ```sh
   ./luna --version
   ```

   ```text
   luna 0.2.3 creciente (<commit>)
   ```

`luna build` scrive l'eseguibile in `./luna`, nella radice del repository. L'eseguibile pesa circa 250 MiB, perché il compilatore è al suo interno. Una compilazione da un commit che non è una versione pubblicata dice `creciente` (crescente, la fase della luna) al posto del nome della versione.

Docker non serve. È un altro modo di produrre la generazione 0, da zero e senza nessun luna precedente: `luna task gen0 -- --docker`. È il modo in cui il progetto verifica che il seme sia onesto.

## Targets

`luna build` crea eseguibili statici per questi target con lo stesso `luna`, da uno qualsiasi di essi:

- Linux: `linux/amd64`, `linux/arm64` e `linux/rv64`.
- Windows: `windows/amd64`.
- macOS: `macos/arm64` e `macos/amd64`.

```sh
luna build -t linux/arm64 -t windows/amd64
```

I bundle con la libreria C, i suoi header e le librerie di runtime di ogni target arrivano con la versione pubblicata e con una compilazione dal codice sorgente. Non installi nulla per un target.

## Esegui i test (facoltativo)

`luna task smoke -- all` esegue tutti i test. I test girano con un ambiente vuoto, quindi dimostrano che luna non ha bisogno di nulla dal tuo sistema. L'esecuzione richiede un po' di tempo.

Avanti: [Il tuo primo programma](hello.md).
