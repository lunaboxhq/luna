-- The output every luna command shares (internals/specs/output-design.md, and build-output.md's "Phases"): a header
-- `❯ luna <command>  <context>`, steps that finish and stay above (`✓ ok`, `⚠ warning`, `✗ error`), on a terminal
-- one live line below them (a moon that fills, a bar, the percentage and what runs), and a closing line `● …`.
-- The frames are pure functions of their arguments (tests/build/unit/report_test.lua, progress_test.lua); the
-- reporter only decides what to write and when. Off a terminal (a pipe, CI, NO_COLOR, TERM=dumb) the same lines
-- come without colours or escapes and without the live line; without UTF-8 the glyphs are ASCII.
local tty = require("@std.tty")

local report = {}

local NAME = 10
local BAR = 24

-- The glyphs, in Unicode and in ASCII (a locale that is not UTF-8).
local GLYPHS = {
  unicode = {
    header = "❯",
    ok = "✓",
    warn = "⚠",
    err = "✗",
    close = "●",
    restart = "↻",
    cycle = "↺",
    native = "◆",
    moons = { "○", "◔", "◑", "◕", "●" },
    done = "━",
    edge = "╸",
    left = "─",
  },
  ascii = {
    header = ">",
    ok = "+",
    warn = "!",
    err = "x",
    close = "*",
    restart = "~",
    cycle = "(cycle)",
    native = "*",
    moons = { ".", "o", "O", "0", "@" },
    done = "=",
    edge = ">",
    left = "-",
  },
}

-- The colours of the output, one per kind of thing, the same in every command (the "Salidas" design's tokens);
-- `luna graph` has its own, from the graph previews. Truecolor values: @std.color brings them down to the depth
-- of a lesser terminal.
local PALETTES = {
  default = {
    title = { bold = true },
    dim = { fg = "#7d8089" },
    ok = { fg = "#7fd18b" },
    warn = { fg = "#e8c062" },
    err = { fg = "#f07a7a" },
    name = { fg = "#8ab4f8" },
    std = { fg = "#7fc8d8" },
    dep = { fg = "#c4a6f2" },
    path = { fg = "#b8bcc6" },
    moon = { fg = "#e3cf8c" },
    bar = { fg = "#e3cf8c" },
    num = { bold = true },
    summary = { bold = true },
    native = { fg = "#c4a6f2" },
    cycle = { fg = "#f07a7a" },
  },
  graph = {
    title = { bold = true, fg = "#ffffff" },
    dim = { fg = "#7d8089" },
    ok = { fg = "#4fc79b" },
    warn = { fg = "#e5c07b" },
    err = { fg = "#f07a7a" },
    name = { fg = "#7aa2f7" },
    std = { fg = "#8f8f8f" },
    dep = { fg = "#4fc79b" },
    path = { fg = "#8f8f8f" },
    moon = { fg = "#e3cf8c" },
    bar = { fg = "#e3cf8c" },
    num = { bold = true, fg = "#ffffff" },
    summary = { bold = true, fg = "#ffffff" },
    native = { fg = "#c08cf0" },
    cycle = { fg = "#f09a5e" },
  },
}
report.palettes = PALETTES

local forced

---Does the locale say the terminal is not UTF-8? (`LC_ALL`, `LC_CTYPE`, `LANG`, the first one set; a locale that is
---unset counts as UTF-8; `C`, `POSIX` and any name without `UTF-8` do not, and `TERM=linux` is the kernel's console.)
---@param env? table<string, string> the variables, instead of the environment
---@return boolean
function report.ascii_locale(env)
  local function get(name)
    local value = env and env[name] or (not env and os.getenv(name))
    return value ~= "" and value or nil
  end
  local locale = get("LC_ALL") or get("LC_CTYPE") or get("LANG")
  if not locale then return false end
  local lower = locale:lower()
  return not (lower:find("utf%-?8"))
end

---Forces the glyphs (`"unicode"` or `"ascii"`), or goes back to the locale's (nil). For tests.
---@param charset? string
function report.charset(charset)
  forced = charset
end

---The glyphs in use.
---@return table glyphs
function report.glyphs()
  local charset = forced or (report.ascii_locale() and "ascii" or "unicode")
  return GLYPHS[charset]
end

---`text` painted as the `role`'s style (`title`, `dim`, `ok`, `warn`, `err`, `name`, `std`, `dep`, `path`, `moon`,
---`num`, `native`, `cycle`) of the palette (`default`, or `graph`) at a colour depth; plain at depth 0.
---@param text string
---@param role string
---@param depth integer
---@param palette? string
---@return string
function report.paint(text, role, depth, palette)
  if (depth or 0) == 0 then return text end
  local style = (PALETTES[palette or "default"] or PALETTES.default)[role]
  if not style then return text end
  return tty.style(text, { fg = style.fg, bold = style.bold, dim = style.dim, depth = depth })
end

local function paint(text, role, depth)
  return report.paint(text, role, depth)
end

---The moon of a fraction (0 to 1): ○ ◔ ◑ ◕ ●.
---@param fraction number
---@return string moon
function report.moon(fraction)
  fraction = math.max(0, math.min(1, fraction))
  return report.glyphs().moons[math.floor(fraction * 4 + 0.5) + 1]
end

---A bar of `width` cells: `━` for what is done, `╸` for the edge and `─` for what is left.
---@param fraction number 0 to 1
---@param width integer
---@return string bar
function report.bar(fraction, width)
  local glyphs = report.glyphs()
  fraction = math.max(0, math.min(1, fraction))
  if fraction >= 1 then return glyphs.done:rep(width) end
  local done = math.floor(fraction * width)
  return glyphs.done:rep(done) .. glyphs.edge .. glyphs.left:rep(width - done - 1)
end

---The text cut to `columns` columns (one for each character), with `…` when it was longer.
---@param text string
---@param columns integer
---@return string fitted
function report.fit(text, columns)
  local width = tty.width(text)
  if not width or width <= columns then return text end
  local kept, count = {}, 0
  for char in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    if count + 1 >= columns then break end
    kept[#kept + 1] = char
    count = count + 1
  end
  return table.concat(kept) .. (report.glyphs() == GLYPHS.ascii and "~" or "…")
end

---The fraction of the whole: the steps before `index` are done, and `within` of the one at `index`.
---@param weights number[] the weight of each step, in order
---@param index integer the step that runs (#weights + 1: all done)
---@param within? number how much of that step is done, 0 to 1
---@return number fraction
function report.fraction(weights, index, within)
  local total, done = 0, 0
  for i, weight in ipairs(weights) do
    total = total + weight
    if i < index then
      done = done + weight
    elseif i == index then
      done = done + weight * math.max(0, math.min(1, within or 0))
    end
  end
  return total > 0 and done / total or 1
end

---The live line: moon, bar, percentage and what runs. `width` is the terminal's columns.
---@param fraction number 0 to 1
---@param label string what runs, as `compile @std.json`
---@param width integer
---@param depth integer color depth (0 for none)
---@return string line
function report.live_line(fraction, label, width, depth)
  local percent = math.floor(math.max(0, math.min(1, fraction)) * 100 + 0.5)
  -- "  ◑ " + bar + " 100%" + "  " + label, never reaching the last column (a line that wraps cannot be wiped).
  local avail = math.max(0, width - 1)
  local bar = BAR
  local room = avail - (4 + bar + 5 + 2)
  if room < 12 then
    -- A narrow terminal loses the bar before the label, and the label before it wraps.
    bar = math.max(4, math.min(BAR, avail - (4 + 5 + 2 + 12)))
    room = avail - (4 + bar + 5 + 2)
    if room < 4 then
      room = 0
      bar = math.max(4, math.min(BAR, avail - (4 + 5)))
    end
  end
  local line = ("  %s %s %s"):format(paint(report.moon(fraction), "moon", depth),
    paint(report.bar(fraction, bar), "bar", depth), paint(("%3d%%"):format(percent), "dim", depth))
  if room > 0 then line = line .. "  " .. report.fit(label, room) end
  return line
end

---Is the terminal wide enough for a live line? (below this the steps print as plain lines)
---@param width integer?
---@return boolean
function report.fits(width)
  return type(width) == "number" and width >= 20
end

local STEP_ROLES = { ok = "ok", warn = "warn", err = "err" }

---A step: `  ✓ name        detail` (`kind`: `ok`, `warn` or `err`, each with its glyph and colour).
---@param name string
---@param detail? string
---@param name_width? integer
---@param depth integer
---@param kind? string `ok` (the default), `warn` or `err`
---@return string line
function report.step_line(name, detail, name_width, depth, kind)
  kind = STEP_ROLES[kind or "ok"] and (kind or "ok") or "ok"
  local line = ("  %s %s"):format(paint(report.glyphs()[kind], kind, depth), name)
  if detail and detail ~= "" then
    local pad = (" "):rep(math.max(0, (name_width or NAME) - (tty.width(name) or #name)))
    line = line .. pad .. "  " .. paint(detail, "dim", depth)
  end
  return line
end

---The context of a header: the parts that are there, joined by ` · ` (nil and empty ones left out).
---@param ... string?
---@return string
function report.context(...)
  local parts = {}
  for i = 1, select("#", ...) do
    local part = select(i, ...)
    if part ~= nil and part ~= "" then parts[#parts + 1] = part end
  end
  return table.concat(parts, " · ")
end

---The line that opens a command: `❯ luna build  orbit 0.3.0 · speed · 3 targets`.
---@param command string the command's name, with its flags if they matter (`build`, `fmt --check`)
---@param context? string
---@param depth integer
---@return string line
function report.header(command, context, depth)
  local line = paint(report.glyphs().header, "moon", depth) .. " " .. paint("luna " .. command, "title", depth)
  if context and context ~= "" then line = line .. "  " .. paint(context, "dim", depth) end
  return line
end

---The closing line: `● built orbit 0.3.0 in 2.6 s` (`kind`: `ok` the default, `warn` or `err` for the glyph's colour).
---@param text string
---@param depth integer
---@param kind? string
---@param detail? string dim text after it
---@return string line
function report.closing(text, depth, kind, detail)
  local role = (kind == "warn" or kind == "err") and kind or "ok"
  local line = paint(report.glyphs().close, role, depth) .. " " .. paint(text, "summary", depth)
  if detail and detail ~= "" then line = line .. "  " .. paint(detail, "dim", depth) end
  return line
end

---A line a command says outside its header and closing (a daemon's log, a protocol's diagnostics):
---`✗ luna lsp  the editor's input ended`.
---@param command string
---@param text string
---@param kind? string `ok`, `warn` or `err` (the default)
---@param depth integer
---@return string
function report.message(command, text, kind, depth)
  kind = STEP_ROLES[kind or "err"] and (kind or "err") or "err"
  return paint(report.glyphs()[kind], kind, depth) .. " " .. paint("luna " .. command, "title", depth) .. "  "
    .. paint(text, "dim", depth)
end

---Lines under the closing line, indented four columns: `{text, detail}` pairs, the details in a column.
---@param rows {text: string, detail?: string}[]
---@param depth integer
---@return string[] lines
function report.rows(rows, depth)
  local wide = 0
  for _, row in ipairs(rows) do wide = math.max(wide, tty.width(row.text) or #row.text) end
  local lines = {}
  for _, row in ipairs(rows) do
    local line = "    " .. row.text
    if row.detail and row.detail ~= "" then
      line = line .. (" "):rep(wide - (tty.width(row.text) or #row.text)) .. "   " .. paint(row.detail, "dim", depth)
    end
    lines[#lines + 1] = line
  end
  return lines
end

---The binaries under the closing line, their sizes in a column.
---@param files {path: string, size: string}[]
---@param depth integer
---@return string[] lines
function report.files(files, depth)
  local wide = 0
  for _, file in ipairs(files) do wide = math.max(wide, #file.path) end
  local lines = {}
  for _, file in ipairs(files) do
    lines[#lines + 1] = ("  %s%s   %s"):format(paint(file.path, "path", depth), (" "):rep(wide - #file.path),
      paint(file.size, "num", depth))
  end
  return lines
end

---Seconds as text: `0.04 s`, `2.6 s`, `75 s`, `3 min 05 s`.
---@param seconds number
---@return string
function report.seconds(seconds)
  if seconds < 1 then return ("%.2f s"):format(seconds) end
  if seconds < 10 then return ("%.1f s"):format(seconds) end
  if seconds < 120 then return ("%.0f s"):format(seconds) end
  return ("%d min %02d s"):format(math.floor(seconds / 60), math.floor(seconds % 60))
end

---The color depth of a stream: 0 for a pipe, NO_COLOR or TERM=dumb.
---@param stream? file*
---@return integer
function report.depth(stream)
  stream = stream or io.stdout
  return tty.is_terminal(stream) and tty.colors(stream) or 0
end

-- The reporter ------------------------------------------------------------------------------------------

local Reporter = {}
Reporter.__index = Reporter

local current

---Makes the reporter. `live` draws the live line (a terminal with colors); without it, finished steps are
---plain lines. `quiet` writes nothing. Without a `plan` the percentage is what `work` says.
---@param options {out?: file*, live?: boolean, depth?: integer, width?: integer, quiet?: boolean, plan?: {id: string, name: string, weight: number}[]}
---@return table reporter
function report.new(options)
  local self = setmetatable({
    out = options.out or io.stdout,
    live = options.live and not options.quiet,
    depth = options.depth or 0,
    width = options.width or 80,
    quiet = options.quiet,
    steps = {},
    weights = {},
    index = {},
    position = 1,
    within = 0,
    label = nil,
    drawn = false,
    name_width = options.name_width or NAME,
    shown = 0,
  }, Reporter)
  for i, step in ipairs(options.plan or {}) do
    self.steps[i] = step
    self.weights[i] = step.weight
    self.index[step.id] = i
    self.name_width = math.max(self.name_width, tty.width(step.name) or #step.name)
  end
  if self.live then current = self end
  return self
end

---Makes the reporter of a command that writes to a stream: colours and the live line follow the stream.
---@param options? {out?: file*, quiet?: boolean, verbose?: boolean, name_width?: integer, plan?: table[]}
---@return table reporter
function report.open(options)
  options = options or {}
  local out = options.out or io.stdout
  local depth = report.depth(out)
  local width = (depth > 0 and tty.size(out)) or 80
  return report.new({
    out = out,
    live = depth > 0 and not options.verbose and report.fits(width),
    depth = depth,
    width = width,
    quiet = options.quiet,
    name_width = options.name_width,
    plan = options.plan,
  })
end

---Ends the live line of the reporter that draws one, so that something else can print (an error, a warning).
function report.interrupt()
  if current then current:suspend() end
end

local function write(self, ...)
  self.out:write(...)
  self.out:flush()
end

---Wipes the live line (it comes back with the next update).
function Reporter:suspend()
  if self.drawn then
    write(self, "\r\27[2K")
    self.drawn = false
  end
end

local function redraw(self)
  if not self.live or not self.label then return end
  local fraction = self.fixed or report.fraction(self.weights, self.position, self.within)
  write(self, "\r\27[2K", report.live_line(fraction, self.label, self.width, self.depth))
  self.drawn = true
end

---Prints a line (above the live line).
---@param text string
function Reporter:line(text)
  if self.quiet then return end
  self:suspend()
  write(self, text, "\n")
  redraw(self)
end

---Writes text that already carries its own newlines (a block of output) above the live line.
---@param text string
function Reporter:raw(text)
  if self.quiet then return end
  self:suspend()
  write(self, text)
  redraw(self)
end

---Is this command run by `luna task`? Its header is left out then: the task's own line already says what runs.
---@return boolean
function report.nested()
  local value = os.getenv("LUNA_TASK")
  return value ~= nil and value ~= ""
end

---Prints the header of the command (nothing inside `luna task`).
---@param command string
---@param context? string
function Reporter:header(command, context)
  if report.nested() then return end
  self:line(report.header(command, context, self.depth))
end

---Prints a finished step that was never planned: `kind` is `ok`, `warn` or `err`.
---@param name string
---@param detail? string
---@param kind? string
function Reporter:step(name, detail, kind)
  self:line(report.step_line(name, detail, self.name_width, self.depth, kind))
end

---Prints the closing line (and the rows under it).
---@param text string
---@param kind? string `ok`, `warn` or `err`
---@param detail? string
---@param rows? {text: string, detail?: string}[]
function Reporter:close_with(text, kind, detail, rows)
  self:line("")
  self:line(report.closing(text, self.depth, kind, detail))
  for _, line in ipairs(rows and report.rows(rows, self.depth) or {}) do self:line(line) end
end

---The step `id` starts: `label` says what it works on.
---@param id string
---@param label string
function Reporter:start(id, label)
  self.position = self.index[id] or self.position
  self.within = 0
  self.fixed = nil
  self.label = label
  redraw(self)
end

---What the running step works on, and how much of it is done (0 to 1).
---@param label string
---@param within? number
function Reporter:work(label, within)
  self.label = label
  if within then self.within = within end
  redraw(self)
end

---What runs now, when the percentage is the command's own (files of a test run, bytes of a download): `fraction`
---is of the whole.
---@param label string
---@param fraction number 0 to 1
function Reporter:progress(label, fraction)
  self.label = label
  self.fixed = math.max(0, math.min(1, fraction))
  redraw(self)
end

---The step `id` is done: it stays above with its detail (`kind`: `ok`, `warn` or `err`).
---@param id string
---@param detail? string
---@param kind? string
function Reporter:done(id, detail, kind)
  local step = self.steps[self.index[id]]
  self.position = (self.index[id] or self.position) + 1
  self.within = 0
  self.label = nil
  if self.quiet then return end
  self:suspend()
  write(self, report.step_line(step and step.name or id, detail, self.name_width, self.depth, kind), "\n")
  if self.steps[self.position] then self.label = self.steps[self.position].name end
  redraw(self)
end

---Wipes the live line and moves to a new one: the command is interrupted (a signal, an error nobody caught).
function Reporter:abort()
  if self.drawn then
    write(self, "\r\27[2K\n")
    self.drawn = false
  end
  self.label = nil
end

-- The signals that end a command from the terminal: the live line is closed first, then the signal takes its
-- course (luna ends by it, as without the handler).
local GUARDED = { "INT", "TERM", "HUP" }

---Installs the handlers that close the live line when a signal ends the command; `close` puts back what they replaced.
function Reporter:guard()
  if not self.live or self.guarded then return end
  local signal = require("@std.signal")
  self.guarded = {}
  for _, name in ipairs(GUARDED) do
    self.guarded[name] = signal.on(name, function()
      self:abort()
      signal.default(name)
      signal.raise(name)
    end)
  end
end

---Closes the live line of the reporter that draws one (an error is going to end the command).
function report.abort()
  if current then current:abort() end
end

---Ends the live line for good (the command is over or has failed).
function Reporter:close()
  self:suspend()
  self.label = nil
  if self.guarded then
    local signal = require("@std.signal")
    for name, previous in pairs(self.guarded) do signal.restore(name, previous) end
    self.guarded = nil
  end
  if current == self then current = nil end
end

return report
