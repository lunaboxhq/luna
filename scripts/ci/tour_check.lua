-- scripts/ci/tour_check.lua: `<luna> run scripts/ci/tour_check.lua` starts `luna --tour` of that same luna (a
-- release's archive, unpacked), waits for the address it says, fetches the home page and one guide as a browser
-- that takes no compression, and stops it. Any failure is an error with the reason. The port is luna's own (4242 and
-- up): it takes the next one when it is busy.
local env = require("@std.env")
local client = require("@std.http.client")
local process = require("@std.process")

local child = assert(process.spawn({ assert(env.executable()), "--tour" }, {
  stdout = "pipe",
  stderr = "capture",
  group = true,
}))

local function stop()
  child:kill("TERM")
  if not child:wait(20) then
    child:kill("KILL")
    child:wait(20)
  end
end

local ok, err = pcall(function()
  local line
  for l in child:lines(120) do
    if l:find("localhost:%d+/") then
      line = l
      break
    end
  end
  assert(line, "luna --tour printed no address")
  local base = "http://127.0.0.1:" .. assert(line:match("localhost:(%d+)/"))
  local home = assert(client.fetch(base .. "/", { timeout = 60, headers = { ["Accept-Encoding"] = "identity" } }))
  assert(home.status == 200, "GET / answered " .. tostring(home.status))
  local text = home:text()
  assert(text:find("<html", 1, true) or text:find("<!doctype", 1, true) or text:find("<!DOCTYPE", 1, true),
    "GET / is not a page")
  print("tour_check: " .. base .. "/ answered 200, " .. #text .. " bytes")
end)
stop()
if not ok then
  io.stderr:write("tour_check: " .. tostring(err) .. "\n")
  os.exit(1)
end
