-- The progress of `luna build` (internals/specs/build-output.md): the shared output of luna's commands
-- (luna.cmd.lib.report: header, steps, live line, closing) plus what only a build has, the weights of its steps by
-- what each kind cost the last time, kept in luna's cache.
local report = require("luna.cmd.lib.report")

local progress = {}
for name, value in pairs(report) do progress[name] = value end

---The line that opens a build: `❯ luna build  orbit 0.3.0 · speed · 3 targets`.
---@param what string
---@param depth integer
---@return string line
function progress.header(what, depth)
  return report.header("build", what, depth)
end

-- What each kind of step cost the last time, in seconds, kept in luna's cache: the percentage weights the
-- steps by it.
local DEFAULT_COSTS = { ["build.lua"] = 3, resolve = 0.5, compile = 8, link = 1.5 }
local CEILING = 3600
local FLOOR = 0.05

---The weight of a kind of step: what it cost before, or a guess.
---@param costs table? the saved costs
---@param kind string
---@return number weight
function progress.weight(costs, kind)
  local value = costs and costs[kind]
  if type(value) == "number" and value == value and value > 0 and value <= CEILING then return math.max(value, FLOOR) end
  return DEFAULT_COSTS[kind] or 1
end

---The costs file as text: `return {["compile"]=8.25,...}`, the kinds of step and their seconds.
---@param costs table<string, number>
---@return string
function progress.encode_costs(costs)
  local names = {}
  for kind in pairs(costs) do names[#names + 1] = kind end
  table.sort(names)
  local out = {}
  for _, kind in ipairs(names) do out[#out + 1] = ("[%q]=%.6g,"):format(kind, costs[kind]) end
  return "return {" .. table.concat(out) .. "}\n"
end

---The costs a file holds, read as data and never run: only `["kind"]=seconds,` entries of a known kind,
---with a finite number in (0, 3600]; anything else (code, another shape) is the file not being there.
---@param text string?
---@return table<string, number>? costs nil when the text is not a costs file
function progress.decode_costs(text)
  if type(text) ~= "string" or #text > 4096 then return nil end
  local body = text:match("^return {(.*)}%s*$")
  if not body then return nil end
  local costs, at = {}, 1
  while at <= #body do
    local kind, number, stop = body:match('^%["([%w%.]+)"%]=([%d%.eE%+%-]+),()', at)
    if not kind then return nil end
    local value = tonumber(number)
    if DEFAULT_COSTS[kind] and value and value == value and value > 0 and value <= CEILING then costs[kind] = value end
    at = stop
  end
  return costs
end

---The costs after a build: the old ones and the new, half and half.
---@param costs table? the saved costs
---@param measured table<string, number> seconds for each kind of step (the longest of its steps)
---@return table costs
function progress.merge(costs, measured)
  local merged = {}
  for kind, value in pairs(costs or {}) do
    if type(value) == "number" and value == value and value > 0 and value <= CEILING then merged[kind] = value end
  end
  for kind, seconds in pairs(measured) do
    local old = merged[kind]
    seconds = math.min(seconds, CEILING)
    merged[kind] = old and (old + seconds) / 2 or seconds
  end
  return merged
end

return progress
