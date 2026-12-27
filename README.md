# nvim-config

Neovim 0.12+ configuration focused on Go, with optional language servers for Lua,
C/C++, Kotlin, JavaScript/TypeScript, HTML/CSS, YAML, Python, Java and Protobuf.

## Installation

### macbook-nix

[ythosa/macbook-nix](https://github.com/ythosa/macbook-nix) installs the tools
and keeps an editable Git checkout in `${XDG_CONFIG_HOME:-$HOME/.config}/nvim`.
Edit that checkout to change the running config. A separate clone under
`~/projects` is independent.

- `make setup` provisions a Mac. `make switch` applies system settings and apps
  and leaves the Neovim checkout alone.
- `make plugins` clones a missing checkout and installs missing editor plugins.
  Existing revisions and local edits are preserved. The Neovim installer works
  from a temporary copy of the lockfile and waits for the required parsers.
- Run `make nvim-update` in macbook-nix to fast-forward the current Neovim
  branch from `origin`, restore the pinned plugins and match their parser revisions.
  The command stops on local changes or diverging commits. Rerun it after a
  network failure, then restart any open Neovim sessions. It does not activate
  system settings or change Vim or tmux.

### Standalone

Clone this repository into `~/.config/nvim` and start Neovim 0.12 or newer.
Git bootstraps lazy.nvim and the plugins pinned in `lazy-lock.json`.
Tree-sitter needs `tree-sitter-cli` 0.26.1 or newer, a C compiler, `tar` and
`curl`. Use a Nerd Font for icons and `rg` for file and text search.
Directory search uses `fd`, `fdfind` or Unix `find`.

To update manually, run `git pull --ff-only` in the checkout. Start a new Neovim
process with the updated config, run `:Lazy restore` there and restart when it
finishes. This also applies the move from Treesitter's old `master`
branch to `main`. Automatic installs and restores preserve the original pins
even when interrupted. Use `:Lazy update` to write new plugin versions.

Install language servers, debuggers and formatters through `:Mason` or your
package manager.

For Go, the configured tools are `gopls`, `goimports-reviser` and `gofumpt`.
Debugging also requires Delve (`dlv`). Open Neovim from the Go module's directory
and save changes before debugging tests. Lua uses `lua-language-server` and `stylua`.

The configuration adds Mason's bin directory and `GOBIN` (or `GOPATH/bin`) to
Neovim's PATH before plugins initialize. Configured language servers start only
when their executable is available. Restart Neovim after installing a server.
Opening a Go project does not execute its `.gonvim/init.lua`.

## Completion and hints

COQ v2 provides LSP, snippet, path and same-filetype buffer completion. Go, Lua
and C/C++ language-server results take priority. Tree-sitter words, tmux text,
registers, tags and third-party completion sources are disabled.

Go completion uses case-insensitive prefix matching. This avoids distant fuzzy
matches, at the cost of no longer matching arbitrary letters inside a name.
For Go buffers larger than 100,000 bytes, Neovim pauses semantic highlighting
to stay within the gopls request limit. Tree-sitter highlighting, completion and
navigation remain available. Smaller buffers in the same project are unaffected.

File/text search and LSP navigation show previews by default. Completion
documentation and Precognition motion hints are hidden; `Space p` toggles motion
hints without the noisy `f`/`t` labels. COQ's inline ghost text remains enabled.

| Key | Action |
| --- | --- |
| `Tab` / `Shift-Tab` | Select the next / previous completion |
| `Enter` | Accept the selected completion; insert a newline when none is selected |
| `Ctrl-y` | Accept the selected completion, or the first suggestion if none is selected |
| `Ctrl-Space` | Trigger completion manually |
| `Ctrl-]` | Jump to the next snippet field |
| `Esc` / `Ctrl-c` | Cancel a selected suggestion and leave Insert mode |
| `Space p` | Toggle motion hints |

Enter and Backspace are shared with nvim-autopairs: accepting a completion does
not add a newline, while ordinary paired newlines and paired deletion still work.

## Navigation and editing

The leader key is Space.

| Key | Action |
| --- | --- |
| `Space ff` | Find files, including hidden files, respecting ignore rules |
| `Space fa` | Find files including ignored files; exclude `.git` contents |
| `Space fw` | Search text, including hidden files |
| `Space fd` / `Space pd` | Select a directory, then search its text / files |
| `Ctrl-n` | Toggle the file tree |
| `Space fft` / `Space fwt` in the tree | Find files / text in a directory or in the selected file's parent |
| `gd` / `gr` / `gi` | LSP definitions / references / implementations in Telescope |
| `Space ra` / `Space ca` | Rename / code action |
| `Space tdd` / `Space se` | Toggle inline diagnostics / show a diagnostic float |
| `Space fm` | Format the current buffer |
| `Space li` | Lint Python with Ruff or Vue with eslint_d |
| `Space ch` | Show keybindings with WhichKey |
| `Ctrl-\` | Toggle the floating terminal |
| `Space h` / `Space v` | Split the window horizontally / vertically |
| `Tab` / `Shift-Tab` in Normal mode | Next / previous buffer |
| `Space x` / `Space bc` | Close current / other buffers, prompting for unsaved edits |
| `za` / `zR` / `zM` | Toggle / open all / close all indent folds |

Conform formats on save, using an LSP formatter as a fallback when no configured
external formatter is available. `:ConformInfo` shows the active formatter and
its availability. Native EditorConfig support can override file-specific options.

## Debugging

| Key | Action |
| --- | --- |
| `Space db` / `Space dc` | Toggle breakpoint / continue |
| `Space dsi` / `Space dso` / `Space dst` | Step into / over / out |
| `Space dgt` | Debug the Go test under the cursor |
| `Space dgl` | Debug the last Go test |
| `Space dut` | Toggle the debugger UI |

DAP loads when requested or when Go's debugger integration is needed. DAP reads
`.vscode/launch.json` automatically; no manual launch-file import is necessary.

## Maintenance

- Use `:Lazy` for plugin updates and commit the resulting lockfile after checking
  completion, formatting and debugging. `:Lazy profile` shows plugin load costs.
- Updating go.nvim no longer installs its entire tool collection into `GOBIN`.
  Manage tool versions explicitly. Individual Go commands may still install a
  missing helper through go.nvim's own installer.
- Use `:checkhealth vim.lsp` in a source buffer to inspect language-server setup.
- Treesitter installs Go, Lua, LuaDoc, printf, Python, Vim and Vimdoc parsers
  under `stdpath("data")/treesitter`. The first interactive launch waits for
  missing parsers so the old grammar cannot be loaded during migration.
  Ordinary headless commands skip parser downloads. Use `:TSLog` to investigate
  failures and `:TSUpdate` to update installed parsers after a manual plugin update.

## Regression checks

Run these commands from the installed configuration directory after bootstrap.
The Go integration check requires Go and gopls.

```sh
stylua --check .
nvim --headless -u NONE -i NONE -l tests/bootstrap.lua
nvim --headless -i NONE -c "luafile tests/editing.lua"
nvim --headless -i NONE -c "luafile tests/workflows.lua"
nvim --headless -i NONE -c "luafile tests/go.lua"
```

The suites exercise bootstrap retries, lockfile preservation, Insert-mode input,
completion, pairs, buffer closing, directory selection, previews, diagnostics,
Xcode discovery and Go navigation. They work in scratch buffers and temporary
directories. The bootstrap test uses a local Git repository without network access.
