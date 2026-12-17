---
title: Folosește luna în LÖVE, Cuberite și alte motoare
order: 6
---

# Folosește luna în LÖVE, Cuberite și alte motoare

Unele programe își aduc propriul Lua: LÖVE, Cuberite, modurile jocurilor. Scripturile lor nu pot rula luna, așa că le lipsește [`@std`]: nici JSON, nici SQLite, nici HTTP. **Simbioza** rezolvă asta. Luna rulează lângă motor ca proces separat, *gazda*, iar scripturile motorului ajung la ea printr-un fișier Lua mic, SDK-ul. `luna bridge` face ambele.

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")
local json = luna.std.json
print(json.encode({ ok = true }))   --> {"ok":true}
```

Motorul își păstrează Lua. Trec doar apelurile: `luna.std.json.encode(x)` rulează în luna și rezultatul se întoarce.

## Pregătește proiectul unui motor

În directorul proiectului motorului:

```sh
luna bridge init             # or: luna bridge init path/to/project
```

Scrie `luna/init.lua` (SDK-ul), un tabel `[bridge]` în `Luna.toml` (fișierul se creează dacă lipsește) și directorul `bridge/` pentru modulele tale din partea luna. Nimic nu se suprascrie vreodată. Luna nu cunoaște niciun motor: comanda este aceeași pentru orice program care înglobează Lua. Ce îi trebuie unui motor anume vine ca **pachet de bridge** (vezi mai jos). Cheile din `[bridge]` sunt `std` (module `@std` în plus pentru `bundle`) și `modules` (directorul modulelor din partea luna, implicit `bridge/`).

SDK-ul este un singur fișier de Lua de bază. Folosește doar `io`, `os`, `string`, `table` și `math` și rulează pe Lua 5.1 până la 5.4 și LuaJIT.

## Pornește gazda

```sh
luna bridge serve              # in the foreground
luna bridge serve --detach     # in the background; the log is in the host's directory
luna bridge serve --dev        # reload the luna-side modules when they change, log every call
```

Rareori o pornești manual. Implicit, SDK-ul pornește gazda singur la primul apel (`luna.config{server = "auto"}`), iar un al doilea `serve` pentru același proiect o găsește pe prima și iese cu 0. Gazda este un proces per aplicație, indiferent câte stări Lua are motorul: fiecare este un client cu propriul sandbox în partea luna. O gazdă detașată pleacă la 10 secunde după ultimul client.

Gazda vorbește cu motorul prin conducte cu nume, într-un director pe care îl poate citi doar utilizatorul tău (`$XDG_RUNTIME_DIR`, altfel cache-ul luna). Un token greșit este ignorat fără răspuns.

## SDK-ul

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")

luna.config{ server = "auto", luna = "/usr/local/bin/luna", timeout = 10 }
```

`luna.config` este opțional și se pune înainte de primul apel. `server = "attach"` așteaptă o gazdă deja pornită, `luna` este calea către luna când nu e în `PATH`, iar `timeout` e în secunde.

`luna.config{ sleep = fn }` dă SDK-ului sleep-ul propriu al motorului, o funcție de secunde care așteaptă fără a folosi CPU-ul (`love.timer.sleep` în LÖVE; `engine.lua` al unui pachet o poate seta). SDK-ul așteaptă cât pornește gazda și cât așteaptă un răspuns și folosește sleep-ul motorului pe orice sistem. Fără el, POSIX folosește `sleep`-ul sistemului; Windows nu are nimic cu care un Lua simplu să poată aștepta (sleep-urile din `cmd` sunt de secunde întregi, iar pornirea unui proces la fiecare tic ar face o consolă să clipească într-un program cu fereastră), așa că SDK-ul citește ceasul până trece timpul: ține un nucleu ocupat cât așteaptă. Un motor pe Windows ar trebui să dea un `sleep`.

**Apelează un modul din @std.** `luna.std.<modul>.<funcție>(…)` este un proxy leneș: primul apel conectează.

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")
print(luna.std.json.encode({ 1, 2, 3 }))
print(luna.std.text.trim("  hi  "))
```

**Folosește `require`.** După `luna.setup()`, `require`-ul motorului cunoaște `@std`:

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")
luna.setup()
local json = require("@std.json")
local data = json.decode('{"x": 1}')
```

**Handle-uri.** O valoare care nu poate fi copiată (o conexiune, un obiect cu metode) rămâne în luna. Motorul primește un handle ale cărui metode sunt apeluri:

```lua no-run
# ---@diagnostic disable: undefined-global
local db = luna.std.sqlite.open("save.db")
db:exec("CREATE TABLE IF NOT EXISTS scores (name TEXT, points INTEGER)")
local rows = db:all("SELECT * FROM scores")     -- a list of tables, by value
db:close()                                       -- or luna.release(db)
```

Câmpurile nu sunt proxificate: `db.path` nu este un câmp al conexiunii, trec doar apelurile. Acolo unde Lua-ul motorului are `__gc` pe tabele, un handle nefolosit se eliberează singur.

**Erori.** Trec ca în [`@std`]. O funcție care întoarce `nil, mesaj, cod` întoarce același lucru în motor. O eroare aruncată în luna este aruncată în motor, cu mesajul lunii precedat de `[luna]`.

```lua no-run
# ---@diagnostic disable: undefined-global
local text, message, code = luna.std.fs.read("missing.txt")
-- nil   "…"   "not_found"
local ok, err = pcall(luna.std.json.decode, "{")   -- err starts with "[luna] "
```

**Codul tău din partea luna.** Fișierele din directorul `bridge/` sunt module pe care gazda le încarcă. `bridge/scores.lua` cu o funcție `top` se apelează cu `luna.call`:

```lua no-run
# ---@diagnostic disable: undefined-global
local best = luna.call("scores.top", 10)
```

`luna.run(cod, …)` rulează o bucată de Lua în box-ul clientului, cu `@std` disponibil, și întoarce ce întoarce ea.

**Fără să blochezi cadrul.** `luna.async(țintă, …)` pornește un apel și întoarce imediat un job. `luna.update()` citește răspunsurile gata și servește funcțiile motorului pe care luna le-a apelat: pune-l în bucla de cadre.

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

**Lasă luna să apeleze motorul.** `luna.expose(nume, fn)` oferă codului din partea luna o funcție a motorului. [De la luna la motor](#de-la-luna-la-motor) arată asta cap-coadă.

**Ieșirea.** `luna.close()` își ia rămas-bun de la gazdă. Fă-o când se termină jocul.

## De la luna la motor

Până aici motorul cheamă luna. Direcția inversă funcționează și ea: codul din partea luna, în `bridge/` sau într-un fragment din `luna.run`, poate apela funcțiile pe care motorul le **expune**. Așa un modul din partea luna citește starea jocului (poziția jucătorului, o listă de inamici) sau acționează asupra ei (arată un mesaj), fără ca motorul să copieze în prealabil starea aceea în luna.

Sunt două jumătăți, câte una pe fiecare parte.

- În motor, `luna.expose(nume, fn)` oferă `fn` sub `nume`. Un nume poate avea puncte (`"game.score"`), iar expunerea din nou a unui nume înlocuiește funcția.
- În luna, `require("@std.bridge")` dă `bridge.engine`. `bridge.engine.<nume>(…)` apelează funcția pe care motorul a expus-o cu numele acela, iar fiecare punct dintr-un nume este un câmp: `bridge.engine.game.score()` apelează `"game.score"`. Apelul așteaptă răspunsul motorului și întoarce ce a întors funcția motorului, inclusiv mai multe valori.

Valorile trec prin copiere, ca în tot bridge-ul ([Valorile care trec](#valorile-care-trec)). O eroare ridicată de funcția motorului se ridică în luna. Un nume pe care motorul nu l-a expus niciodată ridică `the engine has no function <nume>`. În afara unei gazde bridge (un script rulat cu `luna run`) nu există motor, iar `bridge.engine.x()` ridică „not in a bridge”.

**Motorul răspunde când poate citi conducta.** Răspunde cât așteaptă într-un apel (`luna.call`, `job:result()`) și în `luna.update()`, deci o buclă de cadre care apelează `luna.update()` la fiecare cadru răspunde mereu (`job:done()` îl apelează și el). Dacă motorul nu mai citește, funcția din partea luna așteaptă: păstrează `luna.update()` în buclă atât timp cât un apel poate rula.

### Un exemplu: un radar

Jocul are un jucător și inamici. Modulul din partea luna `scan` găsește inamicii din apropierea jucătorului și arată un avertisment; motorul cere o scanare cu `luna.async`, deci un cadru nu așteaptă niciodată.

Partea motorului (aici `main.lua` al unui joc; `update` rulează o dată pe cadru):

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

-- ce poate apela codul din partea luna
luna.expose("player_pos", function() return player.x, player.y end)
luna.expose("enemies", function() return enemies end)
luna.expose("warn", function(text) message = text end)

local job

function update(dt)
  luna.update()                                   -- răspunde apelurilor lunii, citește joburile terminate
  if not job then job = luna.async("scan.near", 8) end
  if job:done() then
    local near = job:result()                     -- o listă de { id, distance }
    for _, e in ipairs(near) do print(e.id, e.distance) end
    job = nil
  end
end

function quit() luna.close() end
```

Partea luna, `bridge/scan.lua`, în directorul `bridge/` al proiectului:

```lua no-run
# ---@diagnostic disable: undefined-global
local bridge = require("@std.bridge")

local scan = {}

---Inamicii din raza `range` a jucătorului, cel mai apropiat primul.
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

Secvența unui cadru este: `luna.async("scan.near", 8)` trimite apelul și întoarce imediat; luna rulează `scan.near`, care apelează `player_pos` și `enemies` și așteaptă; următorul `luna.update()` al motorului citește cele două apeluri, rulează funcțiile expuse și răspunde; când `scan.near` întoarce, `job:done()` este adevărat, iar `job:result()` dă lista. Motorul nu blochează niciodată: servește luna doar cât joacă.

`bridge.client()` spune unei funcții din partea luna ce motor a apelat-o (`id` și `engine`, Lua-ul motorului), pentru codul care servește mai multe motoare deodată. Un [pachet de bridge](#pachete-de-bridge) este acest mecanism făcut refolosibil: `engine.lua` al lui apelează `luna.expose` pentru API-ul motorului, iar partea lui din luna înfășoară `bridge.engine`.

## Pachete de bridge

Un motor are un API pe care codul din partea luna ar putea vrea să-l apeleze (fereastra din LÖVE, poziția unui jucător din Cuberite). Acesta nu e în luna: este un **pachet de bridge**, o bibliotecă luna cu două părți.

- **Partea luna** este un modul obișnuit (`require("love_bridge")` în `bridge/*.lua`) cu adnotări despre ce oferă motorul, ca editorul să-l completeze.
- **Partea motorului** este un fișier de Lua de bază, `<modul>/engine.lua`, care apelează `luna.expose` pentru API-ul motorului. Motorul îl încarcă cu `luna.use`.

Instalează un pachet cu `luna bridge add` și încarcă partea lui de motor în scripturile motorului cu `luna.use("<pachet>/<modul>")`:

```sh
luna bridge add github.com/lunaboxhq/love_bridge
```

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")
local love_bridge = luna.use("github.com/lunaboxhq/love_bridge/love_bridge")
love_bridge.install(love)   -- what that package defines; here, offers love's functions to luna
```

`luna.use` citește `.luna/deps/…/<modul>/engine.lua` din proiect, unde `luna bridge add` a pus pachetul. Rulează fișierul o dată, cu SDK-ul ca `...`, și întoarce ce întoarce fișierul. Refuză numele cu `..`. Dacă pachetul nu e acolo, spune să rulezi `luna bridge add`.

Ca să scrii un pachet, fă o bibliotecă luna (`luna init`, `[package]` în `Luna.toml`) cu `src/<modul>.lua` pentru partea luna și `src/<modul>/engine.lua` pentru partea motorului:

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

Primele două pachete sunt `github.com/lunaboxhq/love_bridge` și `github.com/lunaboxhq/cuberite_bridge`, fiecare testat cu motorul real în propriul depozit.

### Exemplu: LÖVE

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

În `bridge/*.lua`, `local love = require("love_bridge")` dă editorului numele funcțiilor oferite de pachet.

### Exemplu: Cuberite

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

Din partea luna, `bridge/chat.lua` poate salva mesajul în SQLite, apela un API HTTP și răspunde prin `require("cuberite_bridge")` al pachetului.

## Valorile care trec

- **Copiate:** nil, booleeni, numere, șiruri și tabele din acestea. Un tabel este un arbore: fără cicluri și fără metatabele. SDK-ul nu are tip int64: un int64 din luna ajunge ca un tabel `luna.int64` cu cifrele în `value` (`tostring` le dă), iar trimis înapoi dă lui luna un int64. Un tabel de date cu propria cheie `__luna` este dată, niciodată un handle.
- **Handle-uri:** userdata, tabelele cu o metatabelă activă (`__index`, `__call`…) și funcțiile din luna rămân în luna și ajung la motor ca handle.
- **Funcțiile care merg în luna** devin callback-uri pe care luna le apelează cât timp motorul așteaptă. Trăiesc până la `luna.close()`.
- O constantă a unui modul (`luna.std.math.pi`) nu poate fi citită, pentru că trec doar apelurile.

## Livrează-l

```sh
luna bridge bundle -t linux/amd64
```

`bundle` construiește gazda ca binar de sine stătător în `luna/bin/luna-<os>-<arh>`, cu doar modulele `@std` pe care le folosesc scripturile (găsite după `luna.std.<nume>` și după `require("@std.<nume>")` literal, plus `[bridge] std`) și modulele tale din partea luna. Pornirea automată a SDK-ului preferă acel binar, așa că jucătorii nu au nevoie de luna instalat.

Apelurile pe care analiza nu le vede (`luna.std[nume]` cu un nume calculat) eșuează într-un bundle cu `@std.<nume> is not in this host`: listează modulul în `Luna.toml` și refă bundle-ul.

```toml
[bridge]
std = ["semver", "text"]
```

`luna bridge add <pachet>…` este `luna add` pe proiectul bridge-ului: pachete de bridge și orice altă bibliotecă luna.

## Limite

- Linux, macOS și Windows. Gazda și motorul vorbesc prin FIFO-uri pe Linux și macOS și prin conducte cu nume pe Windows. Pe Windows, un motor fără funcție de somn (`luna.config{ sleep = fn }`) face ca SDK-ul să consume CPU-ul cât timp așteaptă.
- Motorul are nevoie de `os` și `io`. Motoarele care le scot (moduri în sandbox) nu sunt suportate, iar `require("luna")` spune asta.
- Câmpurile unui handle nu sunt proxificate. Doar metodele.
- Un client care moare fără `luna.close()` este observat într-o secundă (gazda îi verifică procesul), iar handle-urile lui sunt eliberate. Dacă gazda moare, apelul următor ridică `[luna] the host is gone`; cu `server = "auto"` apelul de după pornește din nou o gazdă. Un handle al unei conexiuni închise ridică `handle of a closed connection`.
- SDK-ul găsește proiectul de acolo unde este `luna/init.lua` (mutarea proiectului nu strică), apoi după directorul scris de `init`. Un proiect atins printr-o legătură simbolică cere `luna.config{ root = <calea reală> }`.
- `--dev` nu urmărește în interiorul unui binar împachetat: modulele lui sunt înglobate.
- Fiecare apel trece printr-o conductă. Fă apeluri mari (un apel care face treaba, nu unul per element) și folosește `luna.async` într-o buclă de cadre.
- Mesajele au cel mult 16 MiB.

Designul și deciziile lui sunt în `internals/specs/luna-bridge.md`.
