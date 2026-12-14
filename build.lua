-- luna's own build, as a luna project (internals/specs/repo-build.md): the C of
-- luna and of every native @std module compiled with luna's own compiler, linked
-- against the host bundle gen 0 made, and installed: ./luna,
-- the mirrors of what `luna build` compiles per program (lib/luna/runtime, std, doc)
-- and LuaLS. It never writes the tree and fetches nothing: `luna task prepare` and
-- `luna task gen0` (the seed and the backend) did that.
local build = require("@std.build")
local fs = require("@std.fs")
local build_info = require("scripts.lib.build_info")
local frontend = require("scripts.lib.frontend")

-- `luna run` and `luna test` build in debug mode: they have no use for a luna.
if build.mode == "debug" then return end

local host = build.host.triple
local triple = build.target.triple
-- The backend of the target (the host's or, to cross-compile luna, another one's: `luna task backend`).
local bundle = "lib/luna/host/" .. triple
local cross = triple ~= host
local macos = triple:find("%-apple%-darwin$") ~= nil
local windows = triple:find("%-windows%-gnu$") ~= nil
-- the system of the target, as `luna build` names it: it selects the per-system files of @std's modules
-- (internals/specs/native-per-os.md)
local system = windows and "windows" or macos and "macos" or "linux"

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

local function basename(file) return file:match("[^/]*$") end

---------------------------------------------------------------------------------------------------
-- luna itself, for the target whose backend exists (internals/specs/release-pipeline.md): the host's
-- (gen 0, or `luna task backend`) and, to cross-compile luna, any other's (`luna task backend -- arch`).
-- Without the backend of another target only LuaLS is built.
---------------------------------------------------------------------------------------------------
local backend_stamp = "build/backend/" .. triple .. ".stamp"
local have_backend = fs.is_file(bundle .. "/libluna_backend.a") and
  (fs.is_file(backend_stamp) or (not cross and fs.is_file("build/gen0.stamp")))
if cross and not have_backend then
  build.warn(("the backend of %s is missing (run `luna task backend -- %s`): only LuaLS is built"):format(triple,
    triple:match("^[^-]+")))
end
if not cross and not have_backend then
  build.fail(
    "gen 0 is missing: run `luna task gen0` (the seed; `-- --docker` builds it in docker) or `luna task backend`")
end
if have_backend then
  build.input(fs.is_file(backend_stamp) and backend_stamp or "build/gen0.stamp")

  local objects = {}
  -- (scripts/lib/frontend.lua describes the files and flags: `luna task units` writes the same for a shell)
  -- a worktree's git directory is outside the project: reading it asks for the permission, and a refusal
  -- is a build of an `unknown` channel with a warning, never a release
  local warning = frontend.generate(build.out, fs, triple, build.root)
  if warning then
    build.warn("the commit of this build cannot be found (" .. warning .. "): its channel is "
      .. build_info.UNKNOWN .. "; pass --allow-read=<the git directory> for a worktree")
  end
  for _, group in ipairs(frontend.groups(fs, system, build.out)) do
    local defines = { unpack(group.defines) }
    defines[#defines + 1] = "NDEBUG"
    local flags = { unpack(group.flags) }
    flags[#flags + 1] = "-fvisibility=hidden"
    for _, object in ipairs(build.cc({
      sources = group.files,
      includes = group.includes,
      defines = defines,
      flags = flags,
      std = "gnu11",
    })) do
      objects[#objects + 1] = object
    end
  end

  local exe = build.executable({
    name = "luna",
    objects = objects,
    libdirs = { bundle },
    -- (the backend's C++ runtime: libstdc++ and the unwinder on Linux, libc++ of the target's bundle on macOS and Windows,
    -- and Windows' own libraries, which LLVM's Support layer calls into)
    libraries = windows and
      { "luna_backend", "c++", "ole32", "psapi", "shell32", "advapi32", "version", "ntdll", "ws2_32", "bcrypt",
        "iphlpapi",
        "mswsock",
        "crypt32", "userenv",
        "oleaut32" } or macos and { "luna_backend", "c++" } or { "luna_backend", "libstdc++.a", "unwind" },
  })
  build.install(exe, windows and "luna.exe" or "luna")

  -- what `luna build` compiles per program: exact mirrors of the sources
  local function mirror(files, dest_of)
    for _, file in ipairs(sorted(files)) do build.install(file, dest_of(file)) end
  end
  local runtime = {}
  for _, pattern in ipairs({ "deps/lua-5.1.5/src/*.c", "deps/lua-5.1.5/src/*.h", "src/runtime/*.c", "src/runtime/*.h" }) do
    for _, file in ipairs(fs.glob(pattern)) do
      local name = basename(file)
      if name ~= "lua.c" and name ~= "luac.c" and name ~= "print.c" then runtime[#runtime + 1] = file end
    end
  end
  mirror(runtime, function(file) return "lib/luna/runtime/" .. basename(file) end)

  -- headers shared by every module (std.h, errors.h) at the top, then each native module
  mirror(fs.glob("src/std/*.h"), function(file) return "lib/luna/std/" .. basename(file) end)
  for _, dir in ipairs(sorted(fs.glob("src/std/*"))) do
    if fs.is_file(dir .. "/native.c") then
      local name = basename(dir)
      local files = {}
      for _, pattern in ipairs({ "*.c", "*.h", "build.conf" }) do
        for _, file in ipairs(fs.glob(dir .. "/" .. pattern)) do files[#files + 1] = file end
      end
      for _, file in ipairs(fs.glob(dir .. "/deps/**")) do
        if fs.is_file(file) then files[#files + 1] = file end
      end
      -- (headers a module's build.conf puts on the include path: src/std/http/compat)
      for _, file in ipairs(fs.glob(dir .. "/compat/**")) do
        if fs.is_file(file) then files[#files + 1] = file end
      end
      mirror(files, function(file) return "lib/luna/std/" .. name .. "/" .. file:sub(#dir + 2) end)
    end
  end

  -- luna doc's site: its pages, CSS and script, and its fonts
  mirror(filter(fs.glob("src/cmd/doc/site/**"), fs.is_file),
    function(file) return "lib/luna/doc/" .. file:sub(#"src/cmd/doc/site/" + 1) end)
  mirror(filter(fs.glob("deps/fonts/*/*"), fs.is_file), function(file) return "lib/luna/doc/fonts/" .. basename(file) end)

  if cross then
    -- the target's backend travels with its luna (it is what `luna build` of luna links with there)
    for _, file in ipairs(sorted(fs.glob(bundle .. "/*"))) do build.install(file, file) end
  end
end

---------------------------------------------------------------------------------------------------
-- LuaLS, luna's companion for lint, fmt, lsp and doc (internals/specs/luals.md): compiled for
-- the target being built, from deps/luals-<version>/ (scripts/lib/luals_units.lua is luamake's
-- source list), linked and stripped. For the host it is installed with luna's own files and
-- @std as its library; for another target only the binary is (`luna build -t linux/arm64 -o dir`).
---------------------------------------------------------------------------------------------------
local luals_units = require("scripts.lib.luals_units")
local tree = "deps/luals-" .. luals_units.VERSION
local os_name = luals_units.os_of(triple)
if not os_name then build.fail("LuaLS: unsupported target " .. triple) end
if not fs.is_dir(tree) then build.fail("LuaLS's source is missing: run `luna task prepare`") end
if not fs.is_file("lib/luna/targets/" .. triple .. "/luna.cfg") then
  build.fail(("the %s bundle is not installed: run `luna task bundle -- %s`"):format(triple, triple:match("^[^-]+")))
end

-- bee.lua spells Windows' headers the way Windows does (`Windows.h`): on a case-sensitive machine each is a wrapper
-- around the bundle's lower case one.
local include_dirs = {}
if macos then
  -- (a stand-in for CoreServices' header: bee.lua's filewatch.h includes it)
  include_dirs[1] = "src/luals/macos"
end
if windows then
  for _, name in ipairs({ "Windows", "DbgHelp", "Ws2tcpip", "DbgEng" }) do
    fs.write(build.out .. "/" .. name .. ".h", ("#include <%s.h>\n"):format(name:lower()))
  end
  include_dirs[1] = build.out
end

do
  local list = luals_units.units(os_name, function(pattern)
    local out = {}
    for _, file in ipairs(fs.glob(tree .. "/" .. pattern)) do out[#out + 1] = file:sub(#tree + 2) end
    return out
  end)
  -- One call per language and set of flags (a call compiles its sources at most `jobs` at a time).
  local order, groups = {}, {}
  for _, entry in ipairs(list) do
    local key = entry.lang .. " " .. table.concat(entry.flags, " ")
    if not groups[key] then
      groups[key] = { lang = entry.lang, flags = entry.flags, sources = {} }
      order[#order + 1] = key
    end
    local sources = groups[key].sources
    -- (a source of luna's own, not LuaLS's, is written `@luna/<path>`)
    sources[#sources + 1] = entry.source:find("^@luna/") and entry.source:sub(7) or tree .. "/" .. entry.source
  end
  local objects = {}
  for _, key in ipairs(order) do
    local group = groups[key]
    local includes, defines, flags, rtti = { unpack(include_dirs) }, { "NDEBUG" }, { "-w" }, false
    for _, flag in ipairs(group.flags) do
      if flag:sub(1, 2) == "-I" then
        includes[#includes + 1] = tree .. "/" .. flag:sub(3)
      elseif flag:sub(1, 2) == "-D" then
        defines[#defines + 1] = flag:sub(3)
      elseif flag == "-frtti" then
        rtti = true
        flags[#flags + 1] = flag
      end
    end
    if group.lang == "c++" and not rtti then flags[#flags + 1] = "-fno-rtti" end
    for _, object in ipairs(build.cc({
      sources = group.sources,
      includes = includes,
      defines = defines,
      flags = flags,
      std = group.lang == "c" and "c11" or "c++17",
    })) do
      objects[#objects + 1] = object
    end
  end
  local binary = build.executable({
    name = "lua-language-server",
    objects = objects,
    -- (Windows: the system libraries bee.lua calls into)
    libraries = windows and
      { "ole32", "oleaut32", "user32", "version", "ws2_32", "shell32", "advapi32", "ntdll", "dbghelp",
        "bcrypt", "psapi", "api-ms-win-core-synch-l1-2-0" } or nil,
    -- (Mach-O has no static executables: libSystem is always dynamic)
    flags = (windows and { "-static" }) or (macos and { "-pthread" }) or { "-static", "-pthread" },
  })

  -- (another target's binary also goes alone, where `luna task luals` and the cross tests look for it)
  if cross then build.install(binary, "lua-language-server" .. (windows and ".exe" or "")) end

  -- the tree of a luna: LuaLS's Lua, luna's plugin and lints, and @std as its library
  local dest = "lib/luna/tools/luals/"
  build.install(binary, dest .. "bin/lua-language-server" .. (windows and ".exe" or ""))
  build.install(tree .. "/make/bootstrap.lua", dest .. "bin/main.lua")
  for _, name in ipairs({ "main.lua", "changelog.md", "LICENSE" }) do build.install(tree .. "/" .. name, dest .. name) end
  for _, dir in ipairs({ "script", "locale", "meta" }) do
    for _, file in ipairs(sorted(fs.glob(tree .. "/" .. dir .. "/**"))) do
      if fs.is_file(file) then build.install(file, dest .. file:sub(#tree + 2)) end
    end
  end
  for _, file in ipairs(sorted(fs.glob("src/luals/**/*.lua"))) do
    build.install(file, dest .. "luna/" .. file:sub(#"src/luals/" + 1))
  end
  for _, dir in ipairs(sorted(fs.glob("src/std/*"))) do
    if fs.is_dir(dir) then
      local name = basename(dir)
      local files = {}
      for _, pattern in ipairs({ "*.lua", "internal/*.lua" }) do
        for _, file in ipairs(fs.glob(dir .. "/" .. pattern)) do files[#files + 1] = file end
      end
      for _, file in ipairs(sorted(files)) do
        local relative = file:sub(#dir + 2)
        local target = relative == name .. ".lua" and ("@std/" .. name .. ".lua") or ("@std/" .. name .. "/" .. relative)
        -- @std.build is only in build.lua: its annotations are under a name no program writes
        if name == "build" then target = "@luna/build.lua" end
        build.install(file, dest .. "luna/library/" .. target)
      end
    end
  end
end
