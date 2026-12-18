---
title: Installer luna
order: 10
---

# Installer luna

Au bout du compte, vous avez un exécutable `luna` et `luna --version` affiche sa version. La version publiée actuelle est **Lucero** (0.2.3), la première bêta. luna s'exécute sous Linux (amd64, arm64 et riscv64), macOS (Apple silicon et Intel) et Windows (amd64, Windows 10 version 1903 ou ultérieure), et il compile des programmes pour d'autres systèmes, comme l'indique [Targets](#targets).

Il y a trois façons de procéder : l'installateur, une archive de version que vous téléchargez vous-même, ou une compilation depuis les sources.

## Utiliser l'installateur

L'installateur télécharge la version, la vérifie avec le `SHA256SUMS` de la version, la décompresse dans un seul répertoire et ne modifie rien d'autre sur votre machine. Il ne modifie jamais les fichiers de configuration de votre shell : il affiche la ligne à ajouter à votre `PATH` (sous Windows, il demande d'abord).

Sous Linux et macOS :

```sh
curl -fsSL https://lunabox.org/install.sh | sh
```

Sous Windows, dans PowerShell :

```powershell
irm https://lunabox.org/install.ps1 | iex
```

luna va dans `$HOME/.luna` (`%USERPROFILE%\.luna` sous Windows). Dans ce préfixe, `versions/<version>/` contient `luna` et son `lib/`, et `bin/luna` est un lien vers lui (sous Windows, `current` est une jonction vers la version, et `current` est ce qui se trouve dans votre `PATH`). Luna garde aussi son cache là, dans `versions/<version>/cache`, donc supprimer une version supprime son cache (`LUNA_CACHE_DIR` le place ailleurs ; une installation en lecture seule se rabat sur `~/.cache/luna`). Ajoutez à votre `PATH` le répertoire que l'installateur indique, ouvrez un nouveau terminal et vérifiez la version :

```sh
luna --version
```

```text
luna 0.2.3 Lucero (<commit>)
```

Les deux installateurs acceptent les mêmes deux options. Chacun lit aussi une variable d'environnement, que l'option remplace.

| Option | Variable | Sens |
|---|---|---|
| `--prefix DIR` (Windows : `-Prefix DIR`) | `LUNA_HOME` | L'emplacement où luna est installé. Par défaut, `$HOME/.luna`. |
| `--version V` (Windows : `-Version V`) | `LUNA_VERSION` | La version à installer, comme `0.2.3`. Par défaut, la dernière. |

Les options atteignent le script après `sh -s --` :

```sh
curl -fsSL https://lunabox.org/install.sh | sh -s -- --prefix ~/tools/luna --version 0.2.3
```

Sous Windows, passez les options au script sous forme de bloc de script. `-AddToPath` ajoute luna à votre `PATH` utilisateur sans demander, et `-NoPath` n'y touche jamais :

```powershell
& ([scriptblock]::Create((irm https://lunabox.org/install.ps1))) -Prefix D:\luna -Version 0.2.3 -NoPath
```

L'installateur Unix a besoin de `curl` ou `wget`, de `tar`, `gzip` et de `sha256sum` ou `shasum`, et il vérifie leur présence avant de télécharger quoi que ce soit. Il choisit l'archive de votre système et de votre architecture. Relancez-le pour mettre à jour : il installe la nouvelle version, fait pointer `bin/luna` vers elle et supprime l'ancienne.

## Télécharger une archive

Chaque version contient deux archives par système, ainsi qu'un `SHA256SUMS` avec leurs sommes de contrôle. Les archives de la 0.2.3 sont :

| Système | Archive |
|---|---|
| Linux | `luna-0.2.3-linux-amd64.tar.gz`, `luna-0.2.3-linux-arm64.tar.gz`, `luna-0.2.3-linux-rv64.tar.gz` |
| macOS | `luna-0.2.3-macos-arm64.tar.gz`, `luna-0.2.3-macos-amd64.tar.gz` |
| Windows | `luna-0.2.3-windows-amd64.zip` |

Elles sont sur la [page des versions](https://github.com/lunaboxhq/luna/releases/tag/v0.2.3). Chacune contient un seul répertoire avec `luna` (`luna.exe` sous Windows), son `lib/` (les bundles de cibles du compilateur, `@std`, le serveur de langage et la documentation de luna, que sert `luna --tour`) et le `LICENSE`.

L'archive ci-dessus est celle à télécharger. Le même nom avec `-selfhost` avant l'extension (`luna-0.2.3-linux-amd64-selfhost.tar.gz`) contient les mêmes fichiers plus `lib/luna/host/`, le backend auquel luna est lié. Rien de ce que vous lancez ne lit ce dossier, et il représente plus de la moitié de la taille : vous n'avez donc besoin de cette archive que pour [compiler luna vous-même](#compiler-depuis-les-sources) à partir d'une version, sans réseau. Les installateurs prennent la première archive.

1. Téléchargez l'archive de votre machine et le fichier des sommes de contrôle. Remplacez le nom de l'archive ci-dessous par celui de la vôtre.

   ```sh
   curl -LO https://github.com/lunaboxhq/luna/releases/download/v0.2.3/luna-0.2.3-linux-amd64.tar.gz
   curl -LO https://github.com/lunaboxhq/luna/releases/download/v0.2.3/SHA256SUMS
   ```

2. Vérifiez l'archive avec les sommes de contrôle. La commande affiche `OK` pour elle. Sous macOS, utilisez `shasum -a 256` à la place de `sha256sum`.

   ```sh
   sha256sum --check --ignore-missing SHA256SUMS
   ```

3. Décompressez-la et mettez le répertoire dans votre `PATH`.

   ```sh
   tar -xzf luna-0.2.3-linux-amd64.tar.gz
   export PATH="$PWD/luna-0.2.3-linux-amd64:$PATH"
   ```

4. Vérifiez la version.

   ```sh
   luna --version
   ```

Sous Windows, dans PowerShell, les mêmes étapes sont celles-ci. Comparez le hash qu'affiche `Get-FileHash` avec la ligne de l'archive dans `SHA256SUMS` :

```powershell
Invoke-WebRequest https://github.com/lunaboxhq/luna/releases/download/v0.2.3/luna-0.2.3-windows-amd64.zip -OutFile luna-0.2.3-windows-amd64.zip
Invoke-WebRequest https://github.com/lunaboxhq/luna/releases/download/v0.2.3/SHA256SUMS -OutFile SHA256SUMS
Get-FileHash luna-0.2.3-windows-amd64.zip -Algorithm SHA256
Expand-Archive luna-0.2.3-windows-amd64.zip -DestinationPath .
$env:Path = "$PWD\luna-0.2.3-windows-amd64;$env:Path"
luna --version
```

Luna trouve ses fichiers dans un répertoire `lib/luna/`, à côté de l'exécutable et dans les trois répertoires au-dessus de lui. Gardez donc `lib/` à côté de `luna` et ne déplacez pas l'exécutable seul. Sous Linux et macOS, un lien symbolique vers `luna` fonctionne, car luna trouve le répertoire du programme qu'il exécute réellement :

```sh
mkdir -p ~/.local/bin
ln -s "$PWD/luna-0.2.3-linux-amd64/luna" ~/.local/bin/luna
```

Luna est un programme statique. Il n'a besoin de rien d'autre sur votre machine et n'utilise aucun compilateur de votre système.

## Compiler depuis les sources

Il vous faut un seul programme : un luna. N'importe quelle version publiée convient (installez-la de l'une des façons vues plus haut). luna est compilé par luna, et rien d'autre n'est nécessaire : ni autre outil de compilation, ni compilateur de votre système. La compilation depuis les sources fonctionne sous Linux ; pour macOS et Windows, utilisez une version publiée.

1. Clonez le dépôt et entrez dedans.

   ```sh
   git clone https://github.com/lunaboxhq/luna
   cd luna
   ```

2. Compilez luna.

   ```sh
   luna task all
   ```

   La première compilation est très longue. `luna task prepare` récupère les sources épinglées et génère les tables. `luna task gen0` télécharge la graine (seed), qui est la version Alba (0.1.0), et la vérifie avec la somme figée dans `scripts/seed.lock` ; la graine compile ensuite le backend de luna, c'est-à-dire LLVM, Clang et LLD, à partir des paquets d'Alpine et des sources de LLVM. `luna build` compile luna avec lui, et `luna task tour` compile le site de documentation de luna. Les compilations suivantes réutilisent ce travail. Si vous n'avez pas besoin du site, lancez `luna task prepare gen0 compile`.

   Si vous n'avez aucun luna, `sh scripts/seed.sh` télécharge et décompresse la graine dans `build/seed/` ; utilisez `build/seed/luna` à la place de `luna`.

3. Vérifiez la version.

   ```sh
   ./luna --version
   ```

   ```text
   luna 0.2.3 creciente (<commit>)
   ```

`luna build` écrit l'exécutable dans `./luna`, à la racine du dépôt. L'exécutable pèse environ 250 MiB, parce que le compilateur est à l'intérieur. Une compilation depuis un commit qui n'est pas une version affiche `creciente` (croissante) à la place du nom de la version.

Docker n'est pas nécessaire. C'est une autre façon de produire la génération 0, à partir de rien et sans luna antérieur : `luna task gen0 -- --docker`. C'est ainsi que le projet vérifie que la graine est honnête.

## Targets

`luna build` crée des exécutables statiques pour ces targets avec le même `luna`, quelle que soit la machine sur laquelle vous le lancez :

- Linux : `linux/amd64`, `linux/arm64` et `linux/rv64`.
- Windows : `windows/amd64`.
- macOS : `macos/arm64` et `macos/amd64`.

```sh
luna build -t linux/arm64 -t windows/amd64
```

Les bundles avec la bibliothèque C, ses en-têtes et les bibliothèques d'exécution de chaque target sont fournis avec la version publiée et avec une compilation depuis les sources. Vous n'installez rien pour une target.

## Lancer les tests (facultatif)

`luna task smoke -- all` lance tous les tests. Les tests s'exécutent avec un environnement vide : ils montrent donc que luna n'a besoin de rien de votre système. L'exécution prend un certain temps.

Suite : [Votre premier programme](hello.md).
