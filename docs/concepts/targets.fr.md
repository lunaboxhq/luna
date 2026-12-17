---
title: Cibles
order: 80
---

# Cibles

Une cible est la plateforme sur laquelle tourne un binaire. Vous la nommez avec `-t`, sous la forme `os/arch` : `linux/amd64`, `linux/arm64`, `linux/rv64`, `windows/amd64`, `macos/arm64` ou `macos/amd64`. Luna traduit chaque nom en triplet utilisé par son compilateur. `amd64` veut dire `x86_64`, `arm64` veut dire `aarch64` et `rv64` veut dire `riscv64`. Un nom sans système, comme `-t arm64`, veut dire Linux.

| Cible | Triplet | Processeur |
|---|---|---|
| `linux/amd64` | `x86_64-linux-musl` | Intel et AMD 64 bits |
| `linux/arm64` | `aarch64-linux-musl` | ARM 64 bits |
| `linux/rv64` | `riscv64-linux-musl` | RISC-V 64 bits |
| `windows/amd64` | `x86_64-windows-gnu` | Intel et AMD 64 bits, Windows |
| `macos/arm64` | `aarch64-apple-darwin` | Processeur Apple silicon |
| `macos/amd64` | `x86_64-apple-darwin` | Mac Intel 64 bits |

Chacun des systèmes où tourne luna (Linux, macOS et Windows) compile pour chaque cible du tableau. WebAssembly n'est pas encore disponible. La nommer échoue avec une erreur, comme `E0403: wasm: operating system not supported yet`.

## Binaires Linux statiques

Chaque cible Linux utilise musl, une petite bibliothèque C, et chaque binaire est statique. Un binaire embarque sa propre bibliothèque C, donc il n'a besoin ni de `libc.so` ni d'un chargeur dynamique sur la machine où il tourne. L'alternative, lier la bibliothèque C du système, ne fonctionne que sur les machines d'une version compatible. Luna a choisi des binaires statiques pour qu'un binaire compile une fois tourne sur n'importe quelle machine Linux de son processeur.

## Un bundle par cible

Une cible a besoin de son bundle : la bibliothèque C, ses en-têtes et les bibliothèques d'exécution pour ce processeur. Les bundles de chaque cible viennent avec luna, dans `lib/luna/targets/`, donc vous n'installez rien pour compiler pour une autre cible. [Installer luna](../start/install.md) indique d'où ils viennent.

Luna n'accepte que les cibles 64 bits à petit-boutiste (little-endian). Le bytecode Lua 5.1 dépend de la taille de ses nombres et de l'ordre des octets, donc seules les cibles qui ont le format de l'hôte sont acceptées.

## Binaires reproductibles

Luna donne les mêmes octets pour les mêmes sources. Les noms de fichiers dans un binaire sont relatifs à la racine du projet, et aucun horodatage ni chemin de construction n'y entre. Compilez une copie d'un projet dans un autre dossier, puis comparez les deux binaires :

```sh
cp -r hello ../hello-copy
(cd ../hello-copy && luna build)
cmp dist/hello ../hello-copy/dist/hello && echo "the same bytes"
```

```text
the same bytes
```

Les binaires reproductibles vous permettent de vérifier ce que vous livrez. Compilez le projet vous-même, et comparez les octets avec le fichier que vous avez reçu.

## Plusieurs cibles à la fois

Donnez `-t` plusieurs fois pour compiler pour plusieurs cibles en une seule commande. Chaque binaire prend son nom de la cible :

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

Avec `-o`, vous ne pouvez nommer qu'une seule cible, car un seul fichier ne peut pas contenir plusieurs programmes. La commande s'arrête alors avec une erreur. [Votre premier projet](../start/project.md) compile une cible à la fois.

## Les tailles varient selon le processeur

Le même petit projet donne des tailles différentes pour chaque cible. Mesuré ici avec le mode par défaut `-O speed`, le projet de [Votre premier projet](../start/project.md) donne 276 KB pour `linux/amd64`, 276 KB pour `linux/arm64` et 226 KB pour `linux/rv64`. Les modes `-O` changent la taille sur chaque cible, comme le montre [Exécuter et compiler](runtime.md).

Voir aussi : [Installer luna](../start/install.md) pour les bundles des cibles, et la [référence des cibles](../reference/targets.md) pour le tableau des modes `-O`.
