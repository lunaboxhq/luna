---
title: Utiliser luna dans LÖVE, Cuberite et d'autres moteurs
order: 6
---

# Utiliser luna dans LÖVE, Cuberite et d'autres moteurs

Certains programmes embarquent leur propre Lua : LÖVE, Cuberite, les mods de jeux. Leurs scripts ne peuvent pas exécuter luna, il leur manque donc [`@std`] : ni JSON, ni SQLite, ni HTTP. La **symbiose** règle cela. Luna tourne à côté du moteur comme un processus séparé, l'*hôte*, et les scripts du moteur l'atteignent par un petit fichier Lua, le SDK. `luna bridge` fait les deux.

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")
local json = luna.std.json
print(json.encode({ ok = true }))   --> {"ok":true}
```

Le moteur garde son Lua. Seuls les appels traversent : `luna.std.json.encode(x)` s'exécute dans luna et son résultat revient.

## Préparer le projet d'un moteur

Dans le répertoire du projet du moteur :

```sh
luna bridge init             # or: luna bridge init path/to/project
```

Il écrit `luna/init.lua` (le SDK), une table `[bridge]` dans `Luna.toml` (le fichier est créé s'il manque) et le répertoire `bridge/` pour vos modules côté luna. Rien n'est jamais écrasé. Luna ne connaît aucun moteur : la commande est la même pour tout programme qui embarque Lua. Ce dont un moteur précis a besoin vient sous forme de **paquet de bridge** (voir plus bas). Les clés de `[bridge]` sont `std` (modules `@std` supplémentaires pour `bundle`) et `modules` (le répertoire des modules côté luna, `bridge/` par défaut).

Le SDK est un seul fichier de Lua de base. Il n'utilise que `io`, `os`, `string`, `table` et `math`, et tourne sur Lua 5.1 à 5.4 et LuaJIT.

## Lancer l'hôte

```sh
luna bridge serve              # in the foreground
luna bridge serve --detach     # in the background; the log is in the host's directory
luna bridge serve --dev        # reload the luna-side modules when they change, log every call
```

On le lance rarement à la main. Par défaut le SDK démarre l'hôte tout seul au premier appel (`luna.config{server = "auto"}`), et un second `serve` du même projet trouve le premier et sort avec 0. L'hôte est un processus par application, quel que soit le nombre d'états Lua du moteur : chacun est un client avec son propre sandbox côté luna. Un hôte détaché part 10 secondes après son dernier client.

L'hôte parle au moteur par des tubes nommés, dans un répertoire que seul votre utilisateur peut lire (`$XDG_RUNTIME_DIR`, sinon le cache de luna). Un jeton erroné est ignoré sans réponse.

## Le SDK

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")

luna.config{ server = "auto", luna = "/usr/local/bin/luna", timeout = 10 }
```

`luna.config` est facultatif et se place avant le premier appel. `server = "attach"` attend un hôte déjà lancé, `luna` est le chemin de luna s'il n'est pas dans le `PATH`, et `timeout` est en secondes.

`luna.config{ sleep = fn }` donne au SDK le sleep propre du moteur, une fonction de secondes qui attend sans utiliser le CPU (`love.timer.sleep` dans LÖVE ; l'`engine.lua` d'un paquet peut la fixer). Le SDK attend pendant le démarrage de l'hôte et pendant qu'il attend une réponse, et utilise le sleep du moteur sur tous les systèmes. Sans lui, POSIX utilise le `sleep` du système ; Windows n'a rien avec quoi un Lua pur puisse attendre (les sleeps de `cmd` sont en secondes entières, et lancer un processus à chaque tic ferait clignoter une console dans un programme avec fenêtre), alors le SDK lit l'horloge jusqu'à la fin du temps : il occupe un cœur pendant qu'il attend. Un moteur sous Windows devrait fournir un `sleep`.

**Appeler un module de @std.** `luna.std.<module>.<fonction>(…)` est un proxy paresseux : le premier appel connecte.

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")
print(luna.std.json.encode({ 1, 2, 3 }))
print(luna.std.text.trim("  hi  "))
```

**Utiliser `require`.** Après `luna.setup()`, le `require` du moteur connaît `@std` :

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")
luna.setup()
local json = require("@std.json")
local data = json.decode('{"x": 1}')
```

**Handles.** Une valeur qui ne peut pas être copiée (une connexion, un objet à méthodes) reste dans luna. Le moteur reçoit un handle dont les méthodes sont des appels :

```lua no-run
# ---@diagnostic disable: undefined-global
local db = luna.std.sqlite.open("save.db")
db:exec("CREATE TABLE IF NOT EXISTS scores (name TEXT, points INTEGER)")
local rows = db:all("SELECT * FROM scores")     -- a list of tables, by value
db:close()                                       -- or luna.release(db)
```

Les champs ne sont pas proxifiés : `db.path` n'est pas un champ de la connexion, seuls les appels traversent. Là où le Lua du moteur a `__gc` sur les tables, un handle qui ne sert plus se libère tout seul.

**Erreurs.** Elles traversent comme dans [`@std`]. Une fonction qui renvoie `nil, message, code` renvoie la même chose dans le moteur. Une erreur levée dans luna est levée dans le moteur, avec le message de luna précédé de `[luna]`.

```lua no-run
# ---@diagnostic disable: undefined-global
local text, message, code = luna.std.fs.read("missing.txt")
-- nil   "…"   "not_found"
local ok, err = pcall(luna.std.json.decode, "{")   -- err starts with "[luna] "
```

**Votre propre code côté luna.** Les fichiers du répertoire `bridge/` sont des modules que l'hôte charge. `bridge/scores.lua` avec une fonction `top` s'appelle avec `luna.call` :

```lua no-run
# ---@diagnostic disable: undefined-global
local best = luna.call("scores.top", 10)
```

`luna.run(code, …)` exécute un morceau de Lua dans le box du client, avec `@std` disponible, et renvoie ce qu'il renvoie.

**Sans bloquer la frame.** `luna.async(cible, …)` lance un appel et renvoie un job aussitôt. `luna.update()` lit les réponses prêtes et sert les fonctions du moteur que luna a appelées : mettez-le dans la boucle de frames.

```lua no-run
# ---@diagnostic disable: undefined-global
local job = luna.async("scores.top", 10)

function love.update(dt)
  luna.update()
  if job and job:done() then
    local best = job:result()
    job = nil
  end
end
```

**Laisser luna appeler le moteur.** `luna.expose(nom, fn)` offre une fonction du moteur au code côté luna. [De luna vers le moteur](#de-luna-vers-le-moteur) le montre de bout en bout.

**Partir.** `luna.close()` dit au revoir à l'hôte. Faites-le à la fin du jeu.

## De luna vers le moteur

Jusqu'ici, le moteur appelle luna. L'autre sens fonctionne aussi : le code côté luna, dans `bridge/` ou dans un morceau de `luna.run`, peut appeler des fonctions que le moteur **expose**. C'est ainsi qu'un module côté luna lit l'état du jeu (la position du joueur, une liste d'ennemis) ou agit dessus (afficher un message), sans que le moteur recopie cet état dans luna à l'avance.

Il y a deux moitiés, une de chaque côté.

- Dans le moteur, `luna.expose(nom, fn)` offre `fn` sous `nom`. Un nom peut contenir des points (`"game.score"`), et exposer de nouveau un nom remplace la fonction.
- Dans luna, `require("@std.bridge")` donne `bridge.engine`. `bridge.engine.<nom>(…)` appelle la fonction que le moteur a exposée sous ce nom, et chaque point d'un nom est un champ : `bridge.engine.game.score()` appelle `"game.score"`. L'appel attend la réponse et renvoie ce qu'a renvoyé la fonction du moteur, plusieurs valeurs comprises.

Les valeurs traversent par copie, comme partout dans le bridge ([Les valeurs qui traversent](#les-valeurs-qui-traversent)). Une erreur levée par la fonction du moteur est levée dans luna. Un nom que le moteur n'a jamais exposé lève `"the engine has no function <name>"`. Hors d'un hôte bridge (un script lancé par `luna run`) il n'y a pas de moteur, et `bridge.engine.x()` lève `"not in a bridge"`.

**Le moteur répond quand il peut lire le tube.** Il le fait pendant qu'il attend dans un appel (`luna.call`, `job:result()`) et dans `luna.update()`, donc une boucle de frames qui appelle `luna.update()` à chaque frame répond toujours (`job:done()` l'appelle aussi). Si le moteur cesse de lire, la fonction côté luna attend : gardez `luna.update()` dans la boucle tant qu'un appel peut être en cours.

### Un exemple : un radar

Le jeu a un joueur et des ennemis. Le module côté luna `scan` trouve les ennemis proches du joueur et affiche un avertissement ; le moteur demande un scan avec `luna.async`, pour qu'une frame n'attende jamais.

Le côté moteur (ici le `main.lua` d'un jeu ; `update` s'exécute une fois par frame) :

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")

local player = { x = 10, y = 4 }
local enemies = {
  { id = 1, x = 12, y = 5 },
  { id = 2, x = 40, y = 40 },
  { id = 3, x = 9,  y = 2 },
}
local message = ""

-- ce que le code côté luna peut appeler
luna.expose("player_pos", function() return player.x, player.y end)
luna.expose("enemies", function() return enemies end)
luna.expose("warn", function(text) message = text end)

local job

function update(dt)
  luna.update()                                   -- répond aux appels de luna, lit les jobs terminés
  if not job then job = luna.async("scan.near", 8) end
  if job:done() then
    local near = job:result()                     -- une liste de { id, distance }
    for _, e in ipairs(near) do print(e.id, e.distance) end
    job = nil
  end
end

function quit() luna.close() end
```

Le côté luna, `bridge/scan.lua`, dans le dossier `bridge/` du projet :

```lua no-run
# ---@diagnostic disable: undefined-global
local bridge = require("@std.bridge")

local scan = {}

---Les ennemis à moins de `range` du joueur, le plus proche en premier.
---@param range number
---@return {id: integer, distance: number}[]
function scan.near(range)
  local px, py = bridge.engine.player_pos()
  local near = {}
  for _, enemy in ipairs(bridge.engine.enemies()) do
    local distance = math.sqrt((enemy.x - px) ^ 2 + (enemy.y - py) ^ 2)
    if distance <= range then near[#near + 1] = { id = enemy.id, distance = distance } end
  end
  table.sort(near, function(a, b) return a.distance < b.distance end)
  if near[1] then bridge.engine.warn(("enemy %d at %.1f"):format(near[1].id, near[1].distance)) end
  return near
end

return scan
```

La séquence d'une frame est : `luna.async("scan.near", 8)` envoie l'appel et rend la main aussitôt ; luna exécute `scan.near`, qui appelle `player_pos` et `enemies` et attend ; le `luna.update()` suivant du moteur lit ces deux appels, exécute les fonctions exposées et répond ; quand `scan.near` renvoie, `job:done()` vaut vrai et `job:result()` donne la liste. Le moteur ne bloque jamais : il se contente de répondre à luna pendant qu'il tourne.

`bridge.client()` indique à une fonction côté luna quel moteur l'a appelée (`id` et `engine`, le Lua du moteur), pour le code qui sert plusieurs moteurs à la fois. Un [paquet de bridge](#les-paquets-de-bridge) est ce même mécanisme rendu réutilisable : son `engine.lua` appelle `luna.expose` pour l'API du moteur, et son côté luna enveloppe `bridge.engine`.

## Les paquets de bridge

Un moteur a une API que le code côté luna peut vouloir appeler (la fenêtre de LÖVE, la position d'un joueur de Cuberite). Elle n'est pas dans luna : c'est un **paquet de bridge**, une bibliothèque luna à deux côtés.

- Le **côté luna** est un module ordinaire (`require("love_bridge")` dans `bridge/*.lua`) avec des annotations de ce que le moteur offre, pour que l'éditeur le complète.
- Le **côté moteur** est un fichier de Lua de base, `<module>/engine.lua`, qui appelle `luna.expose` pour l'API du moteur. Le moteur le charge avec `luna.use`.

Installez un paquet avec `luna bridge add` et chargez son côté moteur dans les scripts du moteur avec `luna.use("<paquet>/<module>")` :

```sh
luna bridge add github.com/lunaboxhq/love_bridge
```

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")
local love_bridge = luna.use("github.com/lunaboxhq/love_bridge/love_bridge")
love_bridge.install(love)   -- what that package defines; here, offers love's functions to luna
```

`luna.use` lit `.luna/deps/…/<module>/engine.lua` dans le projet, là où `luna bridge add` a mis le paquet. Il exécute le fichier une fois, avec le SDK comme `...`, et renvoie ce que le fichier renvoie. Il refuse les noms avec `..`. Si le paquet n'est pas là, il dit d'exécuter `luna bridge add`.

Pour écrire un paquet, faites une bibliothèque luna (`luna init`, `[package]` dans `Luna.toml`) avec `src/<module>.lua` pour le côté luna et `src/<module>/engine.lua` pour le côté moteur :

```lua no-run
# ---@diagnostic disable: undefined-global
-- src/mygame_bridge/engine.lua: runs in the engine
local luna = ...
return {
  install = function(game)
    luna.expose("game.score", function() return game.score end)
  end,
}
```

```lua no-run
# ---@diagnostic disable: undefined-global
-- src/mygame_bridge.lua: runs in luna
local bridge = require("@std.bridge")
local M = {}
---@return integer
function M.score() return bridge.engine.game.score() end
return M
```

Les deux premiers paquets sont `github.com/lunaboxhq/love_bridge` et `github.com/lunaboxhq/cuberite_bridge`, chacun testé avec le vrai moteur dans son propre dépôt.

### Exemple : LÖVE

```sh
luna bridge init
luna bridge add github.com/lunaboxhq/love_bridge
```

```lua no-run
# ---@diagnostic disable: undefined-global
-- main.lua
local luna = require("luna")
local score_job

function love.load()
  luna.use("github.com/lunaboxhq/love_bridge/love_bridge").install(love)
  luna.setup()
  local db = luna.std.sqlite.open(love.filesystem.getSaveDirectory() .. "/save.db")
  db:exec("CREATE TABLE IF NOT EXISTS scores (name TEXT, points INTEGER)")
  db:close()
end

function love.update(dt)
  luna.update()
  if score_job and score_job:done() then
    print(luna.std.json.encode(score_job:result()))
    score_job = nil
  end
end

function love.keypressed(key)
  if key == "s" then score_job = luna.async("scores.top", 10) end
end

function love.quit() luna.close() end
```

Dans `bridge/*.lua`, `local love = require("love_bridge")` donne à l'éditeur les noms des fonctions que le paquet offre.

### Exemple : Cuberite

```sh
luna bridge init
luna bridge add github.com/lunaboxhq/cuberite_bridge
```

```lua no-run
# ---@diagnostic disable: undefined-global
-- Plugin's main.lua
local luna

function Initialize(Plugin)
  luna = require("luna")
  luna.use("github.com/lunaboxhq/cuberite_bridge/cuberite_bridge").install()
  cPluginManager.AddHook(cPluginManager.HOOK_TICK, function() luna.update() end)
  cPluginManager.AddHook(cPluginManager.HOOK_CHAT, function(player, message)
    luna.async("chat.record", player:GetName(), message)
  end)
  return true
end

function OnDisable() if luna then luna.close() end end
```

Côté luna, `bridge/chat.lua` peut enregistrer le message dans SQLite, appeler une API HTTP et répondre par le `require("cuberite_bridge")` du paquet.

## Les valeurs qui traversent

- **Copiées :** nil, booléens, nombres, chaînes et tables de ceux-ci. Une table est un arbre : sans cycles ni métatables. Le SDK n'a pas de type int64 : un int64 de luna arrive comme une table `luna.int64` dont les chiffres sont dans `value` (`tostring` les donne), et le renvoyer donne à luna un int64. Une table de données qui a une clé `__luna` à elle est une donnée, jamais un handle.
- **Handles :** les userdata, les tables à métatable active (`__index`, `__call`…) et les fonctions de luna restent dans luna et arrivent au moteur sous forme de handle.
- **Les fonctions qui vont vers luna** deviennent des callbacks que luna appelle pendant que le moteur attend. Elles vivent jusqu'à `luna.close()`.
- Une constante d'un module (`luna.std.math.pi`) ne peut pas être lue, car seuls les appels traversent.

## Le livrer

```sh
luna bridge bundle -t linux/amd64
```

`bundle` construit l'hôte comme un binaire autonome dans `luna/bin/luna-<os>-<arch>`, avec seulement les modules `@std` qu'utilisent les scripts (trouvés par `luna.std.<nom>` et par `require("@std.<nom>")` littéral, plus `[bridge] std`) et vos modules côté luna. Le démarrage automatique du SDK préfère ce binaire : les joueurs n'ont pas besoin d'installer luna.

Les appels que l'analyse ne voit pas (`luna.std[nom]` avec un nom calculé) échouent dans un bundle avec `@std.<nom> is not in this host` : listez le module dans `Luna.toml` et refaites le bundle.

```toml
[bridge]
std = ["semver", "text"]
```

`luna bridge add <paquet>…` est `luna add` sur le projet du bridge : les paquets de bridge et toute autre bibliothèque luna.

## Limites

- Linux, macOS et Windows. L'hôte et le moteur se parlent par des FIFO sous Linux et macOS, et par des tubes nommés sous Windows. Sous Windows, un moteur sans fonction de sleep (`luna.config{ sleep = fn }`) fait occuper un cœur au SDK pendant qu'il attend.
- Le moteur doit avoir `os` et `io`. Les moteurs qui les retirent (mods en sandbox) ne sont pas pris en charge, et `require("luna")` le dit.
- Les champs d'un handle ne sont pas proxifiés. Seules les méthodes le sont.
- Un client qui meurt sans `luna.close()` est repéré en une seconde (l'hôte vérifie son processus) et ses handles sont libérés. Si l'hôte meurt, l'appel suivant lève `[luna] the host is gone` ; avec `server = "auto"` l'appel d'après démarre un hôte de nouveau. Un handle d'une connexion fermée lève `handle of a closed connection`.
- Le SDK trouve le projet là où est `luna/init.lua` (déplacer le projet ne gêne pas), puis par le répertoire écrit par `init`. Un projet atteint par un lien symbolique demande `luna.config{ root = <chemin réel> }`.
- `--dev` ne surveille pas l'intérieur d'un binaire empaqueté : ses modules sont embarqués.
- Chaque appel traverse un tube. Faites des appels larges (un appel qui fait le travail, pas un par élément) et utilisez `luna.async` dans une boucle de frames.
- Les messages font au plus 16 MiB.

La conception et ses décisions sont dans `internals/specs/luna-bridge.md`.
