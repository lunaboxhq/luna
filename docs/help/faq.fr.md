---
title: Questions
order: 10
---

# Questions

## Qu'est-ce que luna ?

Luna est un runtime et des outils Lua 5.1 dans un seul exécutable statique. `luna run` exécute un script Lua. `luna build` transforme un programme en binaire statique qui tourne seul, sans rien d'autre d'installé.

## Faut-il installer Lua d'abord ?

Non. L'exécutable `luna` contient Lua 5.1.5, ses bibliothèques standard et les modules de @std. `luna build` place le même runtime dans chaque binaire qu'il produit.

## Faut-il un compilateur C ?

Non. Luna contient Clang, LLVM et LLD. Il n'exécute jamais un outil de votre système. `luna cc` et `luna c++` sont des compilateurs complets intégrés à `luna`.

## Puis-je télécharger une version ?

Oui. Chaque version publiée sur la [page des versions](https://github.com/lunaboxhq/luna/releases) a une archive par système, et les installeurs `https://lunabox.org/install.sh` et `https://lunabox.org/install.ps1` en téléchargent une ; [Installer luna](../start/install.md) les décrit. Vous pouvez aussi compiler luna depuis les sources avec `luna task all`, comme le décrit le README du dépôt.

## Sur quels systèmes luna tourne-t-il, et pour lesquels peut-il compiler ?

Luna lui-même tourne sur Linux (amd64, arm64 et riscv64), macOS (Apple silicon et Intel) et Windows (amd64, Windows 10 version 1903 ou plus récent). Depuis chacun d'eux, `luna build` produit des exécutables statiques pour `linux/amd64`, `linux/arm64`, `linux/rv64` (avec la bibliothèque C musl), `windows/amd64`, `macos/arm64` et `macos/amd64`. WebAssembly n'est pas encore disponible. Voir [Cibles et modes d'optimisation](../reference/targets.md).

## Quelle est la taille d'un binaire ?

Un programme qui appelle `print` fait 282,008 octets avec le `-O speed` par défaut, soit environ 275 KiB. Cette version de luna l'a mesuré sur `linux/amd64`. Avec `-O size`, il fait environ 239 KiB. Voir [Réduire la taille d'un binaire](../guides/size.md).

## Luna est-il stable ?

Pas encore. Luna est en bêta : la version actuelle est Lucero (0.2.3), la première bêta. Les fonctionnalités que le README marque comme terminées fonctionnent et ont des tests, mais les commandes, les options, la sortie et `@std` peuvent encore changer avant la version 1.0.

## Luna exécute-t-il mon code Lua 5.1 ?

Oui. Luna exécute Lua 5.1.5, donc le code écrit pour Lua 5.1 tourne dans `luna run` et dans les binaires. Lua 5.1 n'a ni opérateurs binaires ni entiers 64 bits. [`@std.bit`] et [`@std.int64`] les fournissent.

## Luna a-t-il un gestionnaire de paquets ?

Luna gère les bibliothèques de votre projet, et il n'a pas de registre à lui. `luna add github.com/owner/repo` ajoute un dépôt git comme dépendance : il écrit `[dependencies]` dans `Luna.toml`, épingle les fichiers exacts dans `Luna.lock` et les télécharge. `luna tidy` aligne les deux fichiers sur le code. Voir [Utiliser les bibliothèques des autres](../guides/dependencies.md). Les modules d'un projet sont des fichiers Lua du projet, et la bibliothèque standard, @std, est intégrée.

## Où luna garde-t-il son cache ?

Luna utilise `LUNA_CACHE_DIR` quand il est défini. Sinon, il utilise le dossier `cache` de sa propre installation (à côté de `lib/luna/`) quand il peut y écrire. S'il ne le peut pas, comme dans une installation en lecture seule, il utilise `$XDG_CACHE_HOME/luna`, puis `$HOME/.cache/luna`. Voir [Variables d'environnement](../reference/environment.md).

## Où trouver le sens d'un message ?

Lancez `luna --explain` avec le code du message, par exemple `luna --explain E0299`. Voir [Codes d'erreur et de lint](../reference/codes.md).
