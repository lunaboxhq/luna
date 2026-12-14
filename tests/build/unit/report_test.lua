-- luna.cmd.lib.report: the frames of the output every command shares (internals/specs/output-design.md), checked
-- without a terminal.
local test = require("@std.test")
local tty = require("@std.tty")
local report = require("luna.cmd.lib.report")

-- A stream that keeps what is written.
local function memory()
  local out = { chunks = {} }
  function out:write(...)
    for _, chunk in ipairs({ ... }) do self.chunks[#self.chunks + 1] = chunk end
    return self
  end

  function out:flush() end

  function out:text() return table.concat(self.chunks) end

  return out
end

test("the header is the glyph, luna and the command, then the context in dim", function()
  test.eq(report.header("add", "orbit 0.3.0 · 2 packages", 0), "❯ luna add  orbit 0.3.0 · 2 packages")
  test.eq(report.header("test", nil, 0), "❯ luna test")
  test.eq(report.header("fmt --check", "", 0), "❯ luna fmt --check")
end)

test("a step has its glyph by kind, and the detail after the column of names", function()
  test.eq(report.step_line("fmt", "0.4 s", 6, 0), "  ✓ fmt     0.4 s")
  test.eq(report.step_line("src/a.lua", "would change", 4, 0, "warn"), "  ⚠ src/a.lua  would change")
  test.eq(report.step_line("src/b.lua", nil, 4, 0, "err"), "  ✗ src/b.lua")
  test.eq(report.step_line("x", nil, 4, 0, "nonsense"), "  ✓ x")
end)

test("the closing line, with a detail and rows under it", function()
  test.eq(report.closing("added 2 dependencies", 0), "● added 2 dependencies")
  test.eq(report.closing("1 failed", 0, "err", "in 3.4 s"), "● 1 failed  in 3.4 s")
  test.eq(report.rows({ { text = "a", detail = "v1" }, { text = "long", detail = "v2" }, { text = "x" } }, 0),
    { "    a      v1", "    long   v2", "    x" })
end)

test("a message outside the header and the closing", function()
  test.eq(report.message("lsp", "the editor's input ended", "err", 0), "✗ luna lsp  the editor's input ended")
  test.eq(report.message("lsp", "hi", "warn", 0), "⚠ luna lsp  hi")
end)

test("seconds are written by size", function()
  test.eq(report.seconds(0.04), "0.04 s")
  test.eq(report.seconds(2.6), "2.6 s")
  test.eq(report.seconds(75), "75 s")
  test.eq(report.seconds(185), "3 min 05 s")
end)

test("every role has a colour, truecolor brought down to the terminal's depth", function()
  test.eq(report.paint("x", "ok", 0), "x")
  local green = report.paint("x", "ok", 16777216)
  test.eq(green, "\27[38;2;127;209;139mx\27[0m")
  test.eq(tty.strip(green), "x")
  test.ok(report.paint("x", "ok", 256):find("\27%[38;5;%d+m"), "256 colours")
  test.eq(report.paint("x", "no_such_role", 16777216), "x")
  test.eq(report.paint("x", "title", 16777216), "\27[1mx\27[0m")
end)

test("luna graph's palette is the previews': modules blue, dependencies green, @std grey, native purple, cycles orange",
  function()
    local function of(role) return report.paint("x", role, 16777216, "graph") end
    test.eq(of("name"), "\27[38;2;122;162;247mx\27[0m") -- #7aa2f7
    test.eq(of("dep"), "\27[38;2;79;199;155mx\27[0m") -- #4fc79b
    test.eq(of("std"), "\27[38;2;143;143;143mx\27[0m") -- #8f8f8f
    test.eq(of("native"), "\27[38;2;192;140;240mx\27[0m") -- #c08cf0
    test.eq(of("cycle"), "\27[38;2;240;154;94mx\27[0m") -- #f09a5e, not red
    test.eq(of("warn"), "\27[38;2;229;192;123mx\27[0m") -- #e5c07b
    test.eq(of("num"), "\27[1;38;2;255;255;255mx\27[0m") -- bold #ffffff
  end)

test("without UTF-8 the glyphs are ASCII", function()
  report.charset("ascii")
  test.eq(report.header("add", "orbit", 0), "> luna add  orbit")
  test.eq(report.step_line("fmt", "ok", 3, 0), "  + fmt  ok")
  test.eq(report.step_line("fmt", nil, 3, 0, "warn"), "  ! fmt")
  test.eq(report.step_line("fmt", nil, 3, 0, "err"), "  x fmt")
  test.eq(report.closing("done", 0), "* done")
  test.eq(report.bar(0.5, 4), "==>-")
  test.eq(report.bar(1, 4), "====")
  test.eq(report.moon(0), ".")
  test.eq(report.moon(1), "@")
  test.eq(report.fit("abcdefghij", 5), "abcd~")
  report.charset(nil)
  test.eq(report.bar(0.5, 4), "━━╸─")
  test.eq(report.fit("abcdefghij", 5), "abcd…")
end)

test("the locale decides the charset: unset is UTF-8, C and POSIX are not", function()
  test.eq(report.ascii_locale({}), false)
  test.eq(report.ascii_locale({ LANG = "en_US.UTF-8" }), false)
  test.eq(report.ascii_locale({ LANG = "es_ES.utf8" }), false)
  test.eq(report.ascii_locale({ LANG = "C" }), true)
  test.eq(report.ascii_locale({ LANG = "POSIX" }), true)
  test.eq(report.ascii_locale({ LANG = "en_US.ISO-8859-1" }), true)
  test.eq(report.ascii_locale({ LC_ALL = "C", LANG = "en_US.UTF-8" }), true)
  test.eq(report.ascii_locale({ LC_ALL = "en_US.UTF-8", LANG = "C" }), false)
end)

test("a reporter off a terminal writes plain lines, with no escapes and no live line", function()
  local out = memory()
  local r = report.new({ out = out, depth = 0 })
  r:header("add", "orbit")
  r:step("added  github.com/a/b", "v1", "ok")
  r:step("note", nil, "warn")
  r:close_with("added 1 dependency", "ok", "in 1.8 s", { { text = "github.com/a/b", detail = "v1" } })
  test.eq(out:text(), table.concat({
    "❯ luna add  orbit",
    "  ✓ added  github.com/a/b  v1",
    "  ⚠ note",
    "",
    "● added 1 dependency  in 1.8 s",
    "    github.com/a/b   v1",
    "",
  }, "\n"))
  test.ok(not out:text():find("\27", 1, true))
end)

test("the live line follows a progress that is the command's own, and lines go above it", function()
  local out = memory()
  local r = report.new({ out = out, depth = 0, live = true, width = 100 })
  r:progress("13/24  tests/net_test.lua", 13 / 24)
  r:raw("tests/a_test.lua (0.01 s)\n  ✓ it\n")
  r:close()
  local text = out:text()
  test.ok(text:find("\r\27[2K", 1, true), text)
  test.ok(text:find("54%%  13/24  tests/net_test.lua"), text)
  test.ok(text:find("tests/a_test.lua (0.01 s)\n  ✓ it\n", 1, true), text)
  report.interrupt()
end)

test("a reporter that is quiet writes nothing", function()
  local out = memory()
  local r = report.new({ out = out, quiet = true })
  r:header("add", "x")
  r:step("a", "b")
  r:raw("text")
  r:close_with("done")
  test.eq(out:text(), "")
end)

test("inside luna task the header is left out", function()
  local env = require("@std.env")
  local out = memory()
  local r = report.new({ out = out })
  env.set("LUNA_TASK", "check")
  r:header("fmt", "orbit")
  env.unset("LUNA_TASK")
  r:header("fmt", "orbit")
  test.eq(out:text(), "❯ luna fmt  orbit\n")
end)
