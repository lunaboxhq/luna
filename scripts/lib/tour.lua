-- What decides that luna's documentation site (lib/luna/docs) is current: the sha256 of its inputs'
-- names and contents. `luna task tour` stamps that hash in build/luna-tour.stamp, with its own script among the
-- inputs. The tests that need the site (tests/doc/build_test.lua) ask `tour.current()`.
local crypto = require("@std.crypto")
local fs = require("@std.fs")
local stamp = require("scripts.lib.stamp")

local tour = {}

tour.DEST = "lib/luna/docs"
tour.PATTERNS = { "src/std/**/*.lua", "docs/**", "src/cmd/doc/**", "src/cmd/tour/**", "src/luals/doc.lua",
  "scripts/tour.lua", "deps/fonts/*/*" }

---The stamp `luna task tour` writes.
tour.STAMP = "build/luna-tour.stamp"

---The script that makes the site: it is one of the inputs.
tour.SCRIPT = "scripts/tasks/tour.lua"

---The hash of the inputs, with the script among them.
---@return string hex
function tour.key()
  local patterns = { tour.SCRIPT }
  for _, pattern in ipairs(tour.PATTERNS) do patterns[#patterns + 1] = pattern end
  local lines = {}
  for _, pattern in ipairs(patterns) do
    for _, file in ipairs(fs.glob(pattern)) do
      if fs.is_file(file) then lines[#lines + 1] = file .. " " .. assert(stamp.sha256_file(file)) end
    end
  end
  table.sort(lines)
  return crypto.sha256(table.concat(lines, "\n"))
end

---Is the site there and made from the inputs as they are now?
---@return boolean current
---@return string? reason why not, as a hint for whoever runs the tests
function tour.current()
  if not (fs.is_file(tour.DEST .. "/index.html") or fs.is_file(tour.DEST .. "/index.html.br")) then
    return false, "run `luna task tour`: lib/luna/docs is not built"
  end
  if (fs.read(tour.STAMP) or ""):gsub("%s+$", "") == tour.key() then return true end
  return false, "run `luna task tour`: lib/luna/docs is older than its inputs"
end

return tour
