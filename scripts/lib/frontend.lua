-- The C of luna itself, as groups of files that share their flags (internals/specs/luna-only-build.md): the
-- frontend (the command line, the runtime, @std's registry, the core), Lua 5.1.5, every native @std module's C and the
-- embedded Lua table. One description for `build.lua` (which compiles the groups with `build.cc`) and for
-- `luna task units` (which writes them as a list a shell script compiles when there is no luna yet: the first luna of
-- docker's gen 0). Plain Lua over the file system functions it is given.
local build_info = require("scripts.lib.build_info")
local embed_lua = require("scripts.lib.embed_lua")
local std_conf = require("scripts.lib.std_conf")

local frontend = {}

local function basename(file) return file:match("[^/]*$") end

local function sorted(list)
  table.sort(list)
  return list
end

local function filter(list, keep)
  local out = {}
  for _, item in ipairs(list) do
    if keep(item) then out[#out + 1] = item end
  end
  return out
end

---The defines Lua 5.1.5 and the rest of luna are compiled with for a system (Windows has no POSIX layer for Lua's libraries).
---@param system string linux, macos or windows
---@return string[]
function frontend.lua_defines(system) return system == "windows" and {} or { "LUA_USE_POSIX" } end

---Writes what the build generates for the frontend into `dir`: `luna_build.h` (what the build knows about itself) and
---`embedded_lua.c` (the Lua of luna.cmd.*, luna.i18n.* and the @std modules written in Lua), each only when it changed.
---@param dir string
---@param fs table `read`, `write`, `exists`, `is_file`, `is_dir`, `glob`
---@param triple string the target's triple
---@param root string the project's root, as the build sees it
---@return string? warning why the commit of the build is unknown, if it is
function frontend.generate(dir, fs, triple, root)
  local info = assert(build_info.collect(".", { read = fs.read, exists = fs.exists }, triple))
  local header = build_info.header(info)
  if fs.read(dir .. "/luna_build.h") ~= header then assert(fs.write(dir .. "/luna_build.h", header)) end
  local text = embed_lua.generate(embed_lua.modules(root, fs))
  if fs.read(dir .. "/embedded_lua.c") ~= text then assert(fs.write(dir .. "/embedded_lua.c", text)) end
  return info.warning
end

---The groups of C files of luna for a system, in the order they are compiled. Each is
---`{files, includes, defines, flags}`; `dir` is where `generate` wrote its files.
---@param fs table `read`, `is_file`, `is_dir`, `glob`
---@param system string linux, macos or windows
---@param dir string
---@return {files: string[], includes: string[], defines: string[], flags: string[]}[]
function frontend.groups(fs, system, dir)
  local lua_defines = frontend.lua_defines(system)
  local base = { "src", "src/backend", "deps/argparse-1.1.0", "deps/lua-5.1.5/src" }
  local function with_base(extra)
    local list = { unpack(base) }
    for _, include in ipairs(extra or {}) do list[#list + 1] = include end
    return list
  end
  local groups = {}
  local function add(files, includes, defines, flags)
    groups[#groups + 1] = {
      files = sorted(files),
      includes = includes,
      defines = defines or {},
      flags = flags or {},
    }
  end

  -- the frontend: the command line's runner, the runtime, @std's registry, the core
  local main = { "src/cmd/run/run.c", "src/core/compiler.c", "src/core/sha256.c", "deps/argparse-1.1.0/argparse.c" }
  for _, file in ipairs(fs.glob("src/std/*.c")) do main[#main + 1] = file end
  for _, file in ipairs(fs.glob("src/runtime/*.c")) do main[#main + 1] = file end
  add(main, with_base(), lua_defines)

  -- what this build knows about itself: only main.c includes it (internals/specs/build-info.md)
  add({ "src/cmd/main.c" }, with_base({ dir }), lua_defines)

  -- Lua 5.1.5 without its programs
  add(filter(fs.glob("deps/lua-5.1.5/src/*.c"), function(file)
    local name = basename(file)
    return name ~= "lua.c" and name ~= "luac.c" and name ~= "print.c"
  end), with_base(), lua_defines, { "-Wno-parentheses-equality" })

  -- every @std module's C: its own files and the third-party code of deps/<lib>/ (with -w)
  for _, module in ipairs(sorted(fs.glob("src/std/*"))) do
    if fs.is_dir(module) then
      for _, group in ipairs(std_conf.groups(module, fs, system)) do
        local defines = { unpack(lua_defines) }
        for _, define in ipairs(group.defines) do defines[#defines + 1] = define end
        add(group.files, with_base(group.includes), defines, { unpack(group.flags) })
      end
    end
  end

  -- the embedded Lua table
  add({ dir .. "/embedded_lua.c" }, with_base(), lua_defines)
  return groups
end

return frontend
