-- What the end to end tests of dependencies share: servers that play github.com,
-- projects made by `luna init`, and luna run as a child with
-- an empty environment, pointed at the servers (LUNA_DEPS_TEST_HOSTS).
package.path = "tests/deps/unit/?.lua;" .. package.path
local env = require("@std.env")
local fs = require("@std.fs")
local hosts = require("hosts")
local process = require("@std.process")

local harness = {}

harness.LUNA = os.getenv("LUNA") or assert(env.executable())

local JSON_V1 = { ["json.lua"] = "return { version = 1, encode = function(v) return 'json1:' .. tostring(v) end }" }
local JSON_V2 = { ["json.lua"] = "return { version = 2, encode = function(v) return 'json2:' .. tostring(v) end }" }
local INSPECT_LUA = "return function(v) return 'inspected ' .. tostring(v) end"

---The default universe: rxi/json.lua with two tags, kikito/inspect.lua with one, a repository with no tags.
function harness.spec()
  return {
    repos = {
      ["rxi/json.lua"] = {
        versions = { { tag = "v0.1.0", files = JSON_V1 }, { tag = "v0.1.2", files = JSON_V2 } },
        head = JSON_V2,
        branch = "master",
      },
      ["kikito/inspect.lua"] = {
        versions = { { tag = "v3.1.3", files = { ["inspect.lua"] = INSPECT_LUA } } },
        head = { ["inspect.lua"] = INSPECT_LUA },
        branch = "master",
      },
      ["ana/notags"] = { head = { ["src/notags.lua"] = "return { name = 'notags' }" } },
    },
  }
end

harness.INSPECT_LUA = INSPECT_LUA

---A started server, and the cache every luna of the test shares.
---@param spec? table
---@return table h `base`, `cache`, `stop()`, `log`
function harness.start(spec)
  spec = spec or harness.spec()
  local h = hosts.start(spec)
  h.cache = assert(fs.temp_dir())
  h.spec = spec
  local stop = h.stop
  function h.stop()
    stop()
    fs.remove(h.cache, { recursive = true })
  end

  return h
end

---Runs luna with an empty environment (the cache, the test hosts and `vars`).
---@param h table from `start`
---@param args string[]
---@param opts? {cwd?: string, vars?: table<string, string>, cache?: string}
---@return {code: integer, stdout: string, stderr: string}
function harness.luna(h, args, opts)
  opts = opts or {}
  local environment = { LUNA_CACHE_DIR = opts.cache or h.cache, LUNA_DEPS_TEST_HOSTS = h.map(), HOME = h.cache }
  for name, value in pairs(opts.vars or {}) do environment[name] = value end
  local command = { harness.LUNA }
  for _, argument in ipairs(args) do command[#command + 1] = argument end
  return assert(process.run(command, { cwd = opts.cwd, env = environment, clear_env = true, timeout = 120 }))
end

---A project made by `luna init`.
---@param h table
---@param name? string
---@return string dir
function harness.project(h, name)
  local parent = assert(fs.temp_dir())
  local result = harness.luna(h, { "init", "--no-git", name or "app" }, { cwd = parent })
  assert(result.code == 0, result.stderr)
  return parent .. "/" .. (name or "app"), parent
end

---The changes luna add and luna tidy report, as the canonical lines `+ name version (modules)`, `~ name from → to` and
---`- name version` (or `- name (reason)`): what the steps `✓ added  name  version · modules` say.
---@param stdout string
---@return string[]
function harness.changes(stdout)
  local lines = {}
  for line in stdout:gmatch("[^\n]+") do
    local label, name, detail = line:match("^  ✓ (%a+)%s+(%S+)%s*(.*)$")
    if not label then label, name, detail = line:match("^  ⚠ (%a+)%s+(%S+)%s*(.*)$") end
    if label == "added" then
      local version, modules = detail:match("^(%S+) · (.*)$")
      lines[#lines + 1] = modules and ("+ %s %s (%s)"):format(name, version, modules) or ("+ %s %s"):format(name, detail)
    elseif label == "updated" then
      lines[#lines + 1] = ("~ %s %s"):format(name, detail)
    elseif label == "removed" then
      lines[#lines + 1] = detail:find("^v%d") and ("- %s %s"):format(name, detail) or ("- %s (%s)"):format(name, detail)
    end
  end
  return lines
end

---The text of the closing line (`● nothing to change`), without the glyph and the dim detail after two spaces.
---@param stdout string
---@return string?
function harness.closing(stdout)
  local line = stdout:match("\n● ([^\n]*)\n?$") or stdout:match("^● ([^\n]*)\n?$")
  return line and (line:match("^(.-)  ") or line) or nil
end

function harness.read(path)
  return fs.read(path)
end

return harness
