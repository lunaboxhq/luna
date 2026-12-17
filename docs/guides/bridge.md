---
title: Use luna inside LÖVE, Cuberite and other engines
order: 6
---

# Use luna inside LÖVE, Cuberite and other engines

Some programs carry their own Lua: LÖVE, Cuberite, game mods. Their scripts cannot run luna, so they lack [`@std`]: no JSON, no SQLite, no HTTP. **Symbiosis** fixes that. Luna runs beside the engine as a separate process, the *host*, and the engine's scripts reach it through a small Lua file, the SDK. `luna bridge` makes both.

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")
local json = luna.std.json
print(json.encode({ ok = true }))   --> {"ok":true}
```

The engine keeps its own Lua. Only the calls cross: `luna.std.json.encode(x)` runs in luna, and its result comes back.

## Set up an engine's project

In the engine's project directory:

```sh
luna bridge init             # or: luna bridge init path/to/project
```

It writes `luna/init.lua` (the SDK), a `[bridge]` table in `Luna.toml` (the file is created when missing) and the `bridge/` directory for your luna-side modules. Nothing is ever overwritten. Luna knows no engine: the command is the same for any program that embeds Lua. What a given engine needs comes as a **bridge package** (see below). The `[bridge]` keys are `std` (extra `@std` modules for `bundle`) and `modules` (the directory of luna-side modules, `bridge/` by default).

The SDK is one file of core Lua. It uses only `io`, `os`, `string`, `table` and `math`, and runs on Lua 5.1 to 5.4 and LuaJIT.

## Run the host

```sh
luna bridge serve              # in the foreground
luna bridge serve --detach     # in the background; the log is in the host's directory
luna bridge serve --dev        # reload the luna-side modules when they change, log every call
```

You rarely start it by hand. By default the SDK starts the host by itself on the first call (`luna.config{server = "auto"}`), and a second `serve` for the same project finds the first one and exits 0. The host is one process per app, whatever the number of Lua states in the engine: each one is a client with its own sandbox on the luna side. A detached host leaves 10 seconds after its last client.

The host talks to the engine through named pipes in a directory only your user can read (`$XDG_RUNTIME_DIR`, else luna's cache). A wrong token is dropped without an answer.

## The SDK

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")

luna.config{ server = "auto", luna = "/usr/local/bin/luna", timeout = 10 }
```

`luna.config` is optional and goes before the first call. `server = "attach"` expects a host that is already running, `luna` is the path of luna when it is not on the `PATH`, and `timeout` is in seconds.

`luna.config{ sleep = fn }` gives the SDK the engine's own sleep, a function of seconds that waits without using the CPU (`love.timer.sleep` in LÖVE; a package's `engine.lua` can set it). The SDK waits while it starts the host and while it waits for an answer, and uses the engine's sleep on every system. Without one, POSIX uses the system's `sleep`; Windows has nothing a plain Lua can wait with (`cmd`'s sleeps are whole seconds, and starting a process at each tick would flash a console window in a program with a window), so the SDK reads the clock until the time has gone: it keeps a core busy while it waits. An engine on Windows should give a `sleep`.

**Call a module of @std.** `luna.std.<module>.<function>(…)` is a lazy proxy: the first call connects.

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")
print(luna.std.json.encode({ 1, 2, 3 }))
print(luna.std.text.trim("  hi  "))
```

**Use `require`.** After `luna.setup()` the engine's own `require` knows `@std`:

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")
luna.setup()
local json = require("@std.json")
local data = json.decode('{"x": 1}')
```

**Handles.** A value that cannot be copied (a connection, an object with methods) stays in luna. The engine gets a handle whose methods are calls:

```lua no-run
# ---@diagnostic disable: undefined-global
local db = luna.std.sqlite.open("save.db")
db:exec("CREATE TABLE IF NOT EXISTS scores (name TEXT, points INTEGER)")
local rows = db:all("SELECT * FROM scores")     -- a list of tables, by value
db:close()                                       -- or luna.release(db)
```

Fields are not proxied: `db.path` is not the connection's field, only calls cross. Where the engine's Lua has `__gc` on tables, a handle that is no longer used releases itself.

**Errors.** They cross as they are in [`@std`]. A function that returns `nil, message, code` returns the same in the engine. An error raised in luna raises in the engine, with luna's message and `[luna]` in front.

```lua no-run
# ---@diagnostic disable: undefined-global
local text, message, code = luna.std.fs.read("missing.txt")
-- nil   "…"   "not_found"
local ok, err = pcall(luna.std.json.decode, "{")   -- err starts with "[luna] "
```

**Your own luna-side code.** The files in the `bridge/` directory are modules the host loads. `bridge/scores.lua` with a function `top` is called with `luna.call`:

```lua no-run
# ---@diagnostic disable: undefined-global
local best = luna.call("scores.top", 10)
```

`luna.run(code, …)` runs a chunk of Lua in the client's box, with `@std` available, and returns what it returns.

**Without blocking the frame.** `luna.async(target, …)` starts a call and returns a job at once. `luna.update()` reads the answers that are ready and serves the engine's functions that luna called: put it in the frame loop.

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

**Let luna call the engine.** `luna.expose(name, fn)` offers an engine function to the code on the luna side. [From luna to the engine](#from-luna-to-the-engine) shows it from end to end.

**Leaving.** `luna.close()` says goodbye to the host. Do it when the game ends.

## From luna to the engine

Until here the engine calls luna. The other direction also works: code on the luna side, in `bridge/` or in a chunk of `luna.run`, can call functions that the engine **exposes**. It is how a luna-side module reads the game's state (the player's position, a list of enemies) or acts on it (show a message) without the engine copying that state to luna in advance.

There are two halves, one on each side.

- In the engine, `luna.expose(name, fn)` offers `fn` under `name`. A name may have dots (`"game.score"`), and exposing a name again replaces the function.
- In luna, `require("@std.bridge")` gives `bridge.engine`. `bridge.engine.<name>(…)` calls the function the engine exposed with that name, and every dot of a name is a field: `bridge.engine.game.score()` calls `"game.score"`. The call waits for the answer and returns what the engine function returned, several values included.

Values cross by copy, as everywhere else in the bridge ([Values that cross](#values-that-cross)). An error raised by the engine function raises in luna. A name the engine never exposed raises `the engine has no function <name>`. Outside a bridge host (a script run by `luna run`) there is no engine, and `bridge.engine.x()` raises `not in a bridge`.

**The engine answers when it can read the pipe.** It does that while it waits in a call (`luna.call`, `job:result()`) and inside `luna.update()`, so a frame loop that calls `luna.update()` every frame always answers (`job:done()` calls it too). If the engine stops reading, the luna-side function waits for it: keep `luna.update()` in the loop for as long as a call may be running.

### An example: a radar

The game has a player and enemies. The luna-side module `scan` finds the enemies near the player and shows a warning; the engine asks for a scan with `luna.async`, so a frame never waits.

The engine's side (here a game's `main.lua`; `update` runs once per frame):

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

-- what luna-side code may call
luna.expose("player_pos", function() return player.x, player.y end)
luna.expose("enemies", function() return enemies end)
luna.expose("warn", function(text) message = text end)

local job

function update(dt)
  luna.update()                                   -- answers luna's calls, reads finished jobs
  if not job then job = luna.async("scan.near", 8) end
  if job:done() then
    local near = job:result()                     -- a list of { id, distance }
    for _, e in ipairs(near) do print(e.id, e.distance) end
    job = nil
  end
end

function quit() luna.close() end
```

The luna side, `bridge/scan.lua`, in the project's `bridge/` directory:

```lua no-run
# ---@diagnostic disable: undefined-global
local bridge = require("@std.bridge")

local scan = {}

---The enemies within `range` of the player, the nearest first.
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

The sequence of one frame is: `luna.async("scan.near", 8)` sends the call and returns at once; luna runs `scan.near`, which calls `player_pos` and `enemies` and waits; the next `luna.update()` of the engine reads those two calls, runs the exposed functions and answers; when `scan.near` returns, `job:done()` is true and `job:result()` gives the list. The engine never blocks: it only serves luna while it plays.

`bridge.client()` tells a luna-side function which engine called it (`id` and `engine`, the engine's Lua), for code that serves several engines at once. A [bridge package](#bridge-packages) is this same mechanism made reusable: its `engine.lua` calls `luna.expose` for the engine's API and its luna side wraps `bridge.engine`.

## Bridge packages

An engine has an API that luna-side code may want to call (LÖVE's window, a Cuberite player's position). That is not in luna: it is a **bridge package**, a luna library with two sides.

- The **luna side** is an ordinary module (`require("love_bridge")` in `bridge/*.lua`) with annotations of what the engine offers, so the editor completes it.
- The **engine side** is a file of core Lua, `<module>/engine.lua`, that calls `luna.expose` for the engine's API. The engine loads it with `luna.use`.

Install a package with `luna bridge add`, and load its engine side in the engine's scripts with `luna.use("<package>/<module>")`:

```sh
luna bridge add github.com/lunaboxhq/love_bridge
```

```lua no-run
# ---@diagnostic disable: undefined-global
local luna = require("luna")
local love_bridge = luna.use("github.com/lunaboxhq/love_bridge/love_bridge")
love_bridge.install(love)   -- what that package defines; here, offers love's functions to luna
```

`luna.use` reads `.luna/deps/…/<module>/engine.lua` in the project, where `luna bridge add` put the package. It runs the file once, with the SDK as its `...`, and returns what the file returns. It refuses names with `..`. If the package is not there it says to run `luna bridge add`.

To write a package, make a luna library (`luna init`, `[package]` in `Luna.toml`) with `src/<module>.lua` for the luna side and `src/<module>/engine.lua` for the engine side:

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

The first two packages are `github.com/lunaboxhq/love_bridge` and `github.com/lunaboxhq/cuberite_bridge`, each tested against the real engine in its own repository.

### Example: LÖVE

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

In `bridge/*.lua`, `local love = require("love_bridge")` gives the editor the names of the functions the package offers.

### Example: Cuberite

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

On the luna side, `bridge/chat.lua` can record the message in SQLite, call an HTTP API, and answer back through the package's `require("cuberite_bridge")`.

## Values that cross

- **Copied:** nil, booleans, numbers, strings and tables of those. A table is a tree: no cycles, no metatables. The SDK has no int64 type: an int64 from luna arrives as a table `luna.int64` with its digits in `value` (`tostring` gives them), and sending one back gives luna an int64. A data table that has a `__luna` key of its own is data, never a handle.
- **Handles:** userdata, a table with a metatable that acts (`__index`, `__call`…), and functions from luna stay in luna and come to the engine as a handle.
- **Functions going into luna** become callbacks that luna calls while the engine waits. They live until `luna.close()`.
- A constant of a module (`luna.std.math.pi`) cannot be read, because only calls cross.

## Ship it

```sh
luna bridge bundle -t linux/amd64
```

`bundle` builds the host as a standalone binary in `luna/bin/luna-<os>-<arch>`, with only the `@std` modules the scripts use (found by `luna.std.<name>` and literal `require("@std.<name>")`, plus `[bridge] std`) and your luna-side modules. The SDK's auto start prefers that binary, so players do not need luna installed.

Calls the scan cannot see (`luna.std[name]` with a computed name) fail on a bundle with `@std.<name> is not in this host`: list the module in `Luna.toml` and bundle again.

```toml
[bridge]
std = ["semver", "text"]
```

`luna bridge add <package>…` is `luna add` run on the bridge's project: bridge packages and any other luna library.

## Limits

- Linux, macOS and Windows. The host and the engine talk through FIFOs on Linux and macOS and through named pipes on Windows. On Windows, an engine without a sleep function (`luna.config{ sleep = fn }`) makes the SDK spin the CPU while it waits.
- The engine needs `os` and `io`. Engines that remove them (sandboxed mods) are not supported, and `require("luna")` says so.
- Fields of a handle are not proxied. Only methods are.
- A client that dies without `luna.close()` is noticed within a second (the host checks its process), and its handles are released. When the host dies, the next call raises `[luna] the host is gone`; with `server = "auto"` the call after it starts a host again. A handle that belongs to a closed connection raises `handle of a closed connection`.
- The SDK finds the project from where `luna/init.lua` is (moving the project is fine), then from the directory `init` wrote. A project reached through a symlink needs `luna.config{ root = <real path> }`.
- `--dev` does not watch inside a bundled binary: its modules are embedded.
- Every call crosses a pipe. Keep calls coarse (one call that does the work, not one per item), and use `luna.async` in a frame loop.
- Messages are at most 16 MiB.

The design and its decisions are in `internals/specs/luna-bridge.md`.
