# Spec: the output of every luna command

Status: **done** (2026-12-14). The user chose it from the "Salidas de luna" previews (every command, with its colours)
and the "luna graph previews" (the graph's own colours). It generalises `luna build`'s "Phases"
([build-output.md](build-output.md)) to the whole command line.

## The vocabulary

```
❯ luna add  orbit · 2 packages            header: the glyph, the command, dim context
  ✓ added   github.com/rxi/json.lua  v0.1.2 · json     a step that finished, dim detail
  ⚠ note                                  a warning: it does not stop, the closing counts it
  ✗ boom    task boom failed: exited with code 7       an error, with its luna code (E1007…)
  ◑ ━━━━━━━━━━╸─────────── 50%  compile…  the live line (a terminal only): the moon fills, then the bar
  ↻ src/app.lua changed · restarted in 0.04 s          `luna run --watch`
● added 2 dependencies  in 1.8 s          the closing line: what happened, in one line, with timings
    github.com/rxi/json.lua   v0.1.2     rows under it, details in a column
```

1. **The glyph is `❯`** (it replaces `☾` everywhere, `luna build`'s header and its tests too).
2. **One module** draws all of it: `luna.cmd.lib.report` (`src/cmd/lib/report.lua`). The frames (`header`, `step_line`,
   `closing`, `rows`, `message`, `moon`, `bar`, `live_line`, `seconds`, `context`, `paint`) are pure functions of their
   arguments and are unit tested without a terminal (`tests/build/unit/report_test.lua`); the reporter
   (`report.open`/`report.new`: `header`, `step`, `line`, `raw`, `progress`, `close_with`, `suspend`, `guard`) only
   decides what to write and when. `luna.cmd.build.progress` is this module plus the weights of a build's steps.
3. **Colours** are truecolor values of `@std.color`, brought down to the terminal's depth, one per kind of thing and the
   same in every command (the palette `default`): ok `#7fd18b`, warning `#e8c062`, error `#f07a7a`, project modules
   `#8ab4f8`, `@std` `#7fc8d8`, dependencies `#c4a6f2`, paths `#b8bcc6`, the moon `#e3cf8c`, dim `#7d8089`; titles, sums
   and figures are bold. `luna graph` has its own palette (`graph`, from the previews): project modules `#7aa2f7`,
   dependencies `#4fc79b`, `@std` `#8f8f8f`, the native mark `◆` `#c08cf0`, cycles `↺` `#f09a5e` (orange: 0.2.1 painted
   them red), warnings `#e5c07b`, titles and sizes bold `#ffffff`. rustc-style diagnostics (`render.pretty`, `ui.fail`)
   use the same error, warning and note colours.
4. **Off a terminal** (a pipe, CI, `NO_COLOR`, `TERM=dumb`) the same lines come without colours or escape sequences and
   without the live line. **Without UTF-8** the glyphs are ASCII (`>` `+` `!` `x` `*`, a moon of `. o O 0 @`, a bar of
   `=>-`, `~` for the ellipsis): the locale (`LC_ALL`, `LC_CTYPE`, `LANG`, the first one set) names something that is
   not UTF-8 (`C`, `POSIX`, `en_US.ISO-8859-1`); an unset locale counts as UTF-8, which is what the tests' empty
   environment gives.
5. Every message is `t("…")` with its six translations (`src/i18n/`).

## What each command prints

| Command | Output |
|---|---|
| `luna build` | as before (build-output.md) with the new glyph and palette |
| `luna run` | nothing of its own on success (the program talks); errors keep the rustc layout; `--watch`: the header, `✓ exited with code 0 · watching N files` and `↻ <file> changed · restarted in …` on stderr |
| `luna test` | header with the project and the number of files, each file's block as it was, a live line `13/24  <file>` on a terminal, `● N test(s) in M file(s): …` (red `●` with a failure) |
| `luna lint` | header, the diagnostics in rustc's layout, `● E error(s), W warning(s) in F file(s)  <time>`; `--format short`/`json` have no header (and `json` no closing) |
| `luna fmt` | header, `✓ path  formatted` (`⚠ path  would change` with `--check`), `● C of T file(s) formatted  <time>` |
| `luna add`, `luna tidy`, `luna bridge add` | header, `✓ added  <dependency>  <version> · <modules>`, `Luna.lock`, `● added N dependencies` with a row each; `tidy --check` lists what would change as warnings; `luna bridge add` is `luna add` that says `bridge add` (`LUNA_ADD_AS`) |
| `luna graph` | header (`orbit · 14 modules · 3 of @std · 1 dependency`), the tree or the grouped view in the graph palette, `● 14 modules, 1 cycle  luna graph --format svg -o graph.svg`; `--format dot/json/svg/treemap` and `-o` are data and stay raw |
| `luna init` | header, a `✓` for each file, `● <name> is ready` and the three next commands |
| `luna task` | `luna task` alone lists the tasks (names in the project colour, descriptions dim); running: header, a line `<moon> name  what it runs` before each task, its own output, `✓ name  what · time`, `● N tasks done`; the header of a command that a task starts is left out (`LUNA_TASK`) |
| `luna --tour`, `luna doc --serve` | header and `● serving http://localhost:PORT/  Ctrl-C stops it`, plus `⚠ port N is taken, using M` when it moves; the per-request lines (time, status, path, ms) only with `-v`/`--verbose` (`luna --tour -v`, `luna doc --serve -v`) |
| `luna doc` (files, `--fix`, `--annotate`) | header and a closing line |
| `luna bridge init`, `serve`, `bundle` | header, `✓` per file or bundle, closing; `serve` shows the header (the host's own log lines are `@std.bridge`'s) |
| `luna lsp` | its stderr (the editor's log) lines are `✗ luna lsp  <message>`; stdout is the protocol |
| `luna --explain` | on a terminal, a header over the code's page, drawn in the palette; piped it is the Markdown |
| `luna version`, `--llms`, `cc`, `c++` and the drop-in tools | unchanged: `version` is read by scripts, `--llms` is text for agents, the compiler is the compiler |

## Decisions

1. **One sentence per count.** The summary lines keep the words the tests and the guides already used (`N test(s) in M
   file(s): …`, `C of T file(s) formatted`) and add the glyph, the colour and the time: the vocabulary is the glyphs and
   the layout, not a new wording for each command.
2. **`luna test`'s header does not say how many files run at a time**: the output of a run must not depend on `-j`
   (tests/test/run.sh), and the header would.
3. **Timings are dim details of the closing** (`0.04 s`, `2.6 s`, `75 s`, `3 min 05 s`: `report.seconds`); a test that
   compares a closing line matches the time with a pattern.
4. **The live line is drawn only** when stdout is a terminal with colours, the width is at least 20 and the command is not
   verbose; `luna test` uses it for `done/total  <file running>`, `luna build` for the weights of its steps. A reporter
   wipes its line before anything else is printed (`report.interrupt()`: `ui.fail` and `ui.warn` do it, `Reporter:raw`
   and `Reporter:line` do it) and closes it on SIGINT, SIGTERM and SIGHUP (`Reporter:guard`).
5. **Data stays data**: `--format json`, `short`, `dot`, `svg`, `-o`, `luna fmt -`, `luna lint --list` and `luna version`
   print what a program reads, with no header.
6. **The commands that stream through a child** (`luna task`, `luna run --watch`) print their own lines on stderr and
   leave stdout to the child.
7. **Errors keep rustc's layout** (`error[E…]`, the place, the source line, `luna --explain`); only their colours moved to
   the palette.
