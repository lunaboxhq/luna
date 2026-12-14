-- luna task frontend: luna's own C as a list a shell can compile (internals/specs/luna-only-build.md, decision 6).
-- It writes build/gen/luna_build.h and build/gen/embedded_lua.c, and build/gen/frontend.units: one line per
-- group of files that share their flags, `defines|includes|flags|files` (each a list separated by spaces).
-- scripts/gen0/frontend.sh compiles the list with docker's gen 0 clang and links the first luna, which is what the
-- weekly check of the seed needs when no earlier luna exists. `luna build` does the same through build.lua.
package.path = "./?.lua;" .. package.path
local fs = require("@std.fs")
local frontend = require("scripts.lib.frontend")
local run = require("scripts.lib.run")
local stamp = require("scripts.lib.stamp")

local bundle = stamp.host_bundle()
if not bundle then run.die("no host bundle in lib/luna/host: gen 0 is missing (`luna task gen0`)") end
local triple = bundle:match("[^/]*$")
local dir = "build/gen"
assert(fs.mkdir(dir, { parents = true }))

local warning = frontend.generate(dir, fs, triple, run.root())
if warning then print("luna: the commit of this build is unknown (" .. warning .. ")") end

local lines = {}
for _, group in ipairs(frontend.groups(fs, "linux", dir)) do
  lines[#lines + 1] = table.concat({
    table.concat(group.defines, " "),
    table.concat(group.includes, " "),
    table.concat(group.flags, " "),
    table.concat(group.files, " "),
  }, "|")
end
assert(fs.write(dir .. "/frontend.units", table.concat(lines, "\n") .. "\n"))
print(("luna: %d groups in %s/frontend.units"):format(#lines, dir))
