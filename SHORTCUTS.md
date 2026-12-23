# ATOM v0.1.0 daily shortcuts

**Where am I typing?** Run shell commands at a Fish prompt. Type slash commands inside the named agent. Enter Neovim commands beginning with `:` from Normal mode and finish with **Enter**. In key sequences, **+** means hold together and **→** means release, then press the next key. `field-study` is an example project or session name. For installation, project layout and recovery, see the [workstation manual](README.md).

**Contents**

1. [Essential daily commands](#essential-daily-commands)
2. [Alacritty](#alacritty)
3. [Fish shell](#fish-shell)
4. [Zellij](#zellij)
5. [Neovim and LazyVim](#neovim-and-lazyvim)
6. [Yazi](#yazi)
7. [Obsidian](#obsidian)
8. [ATOM CLI](#atom-cli)
9. [Claude Code and Codex](#claude-code-and-codex)
10. [Python, uv and marimo](#python-uv-and-marimo)
11. [Research and document workflows](#research-and-document-workflows)
12. [Resource monitoring](#resource-monitoring)
13. [Workstation maintenance](#workstation-maintenance)
14. [Everyday workflow examples](#everyday-workflow-examples)

## Essential daily commands

| Command or keys | Action | Where / when |
|---|---|---|
| `zellij attach --create field-study` | Return to a named session or start it | Outer shell |
| **Ctrl+g → t → n** | Open a tab | Zellij, starting locked |
| **Ctrl+g → p → r** | Split off a pane on the right | Zellij, starting locked |
| **Ctrl+g → o → d** | Detach and leave work running | Zellij, starting locked |
| `y ~/projects` | Browse projects, then press **q** to land in the chosen directory | Fish |
| `atom create` / `atom motive` | Create a project / read its current direction | Fish |
| `claude` or `codex` | Start one agent in the current project | Project shell |
| `nvim` then **Space → f → p** | Pick a Git project | Shell, then Neovim Normal mode |
| **Alt+t** | Toggle the ATOM integrated terminal | Neovim Normal or Terminal mode |
| `atom view research/findings.md` | Render and open findings | Project shell |
| `ccusage daily --offline` | Review daily usage | Shell |

## Alacritty

ATOM's Windows configuration starts `wsl.exe --cd ~` maximized. It defines appearance and the shell command, with no custom key or mouse bindings. The following are Windows launch actions and upstream defaults. **Windows GUI behaviour is unverified on the host.** [ATOM configuration](config/alacritty/alacritty.toml) · [Alacritty bindings](https://alacritty.org/config-alacritty-bindings.html)

| Command or keys | Action | Where / when |
|---|---|---|
| Launch Alacritty again, or run `alacritty.exe` | Open another terminal window | Windows Start menu or PowerShell with executable on PATH. ATOM assigns no new-window hotkey. |
| **Left-drag**, then **Ctrl+Shift+c** | Select terminal text and copy to Windows clipboard | Alacritty text area. Mouse-aware applications can capture the drag. |
| **Ctrl+Shift+v** | Paste clipboard contents | Terminal input |
| **Ctrl+Shift+Space**, then **v**, movement keys, **y** | Enter Vi mode, select with keyboard, copy | Alacritty scrollback. **i** returns to terminal input. |
| **Shift+PageUp / Shift+PageDown** | Scroll terminal history | Ordinary terminal screen. A full-screen program usually owns its scrollback. |
| **Alt+Enter** | Toggle fullscreen | Windows Alacritty |

## Fish shell

| Command or keys | Action | Where / when |
|---|---|---|
| **↑ / ↓**, **Ctrl+r** | Recall history, or search the history pager | Fish default bindings. Type a prefix before **↑** to narrow matches. |
| **→** or **Ctrl+f** | Accept the entire faded autosuggestion | Cursor at end of command. **Enter** executes. |
| **Alt+→** or **Alt+f** | Accept the next suggested word | Fish receives the key. Zellij reserves both in locked mode. |
| **Tab** | Complete command, argument or path | Fish command line. Repeated **Tab** navigates available completions. |
| **Ctrl+a / Ctrl+e**, **Ctrl+c** | Move to beginning/end, or cancel the line | Fish default editor. With a foreground process, **Ctrl+c** requests interruption. |
| `pwd`, `cd ..`, `cd -`, `cd ~/projects` | Show location, move up, return to previous directory, open projects | Fish |
| `z field-study` / `zi` | Jump to a ranked directory / choose one interactively | zoxide learns from directories visited. Interactive selection uses fzf. |
| `fd -t f . research \| fzf` | Fuzzy-select a path from a file list | Shell pipeline. **Enter** prints the selected path, **Esc** cancels. |
| `y` or `y ~/projects` | Browse and adopt Yazi's final directory | ATOM Fish function. See [Yazi](#yazi). |
| **Ctrl+x / Ctrl+v** | Copy selection or current command line / paste at prompt | Fish clipboard helpers. Availability depends on clipboard backend and WSL interop. |
| `pwd \| clip.exe` | Copy the current path to the Windows clipboard | WSL shell with Windows interop |
| `wsl-off` | Expand to `wsl.exe --shutdown` | ATOM abbreviation. Executing it shuts down WSL and ends live sessions and kernels. |

For the active shell bindings run `bind`. The ATOM shell files include the [Yazi wrapper](config/fish/functions/y.fish), [zoxide initialization](config/fish/conf.d/zoxide.fish) and [shutdown abbreviation](config/fish/conf.d/shortcuts.fish).

## Zellij

**Start locked.** In the configured `unlock-first` preset, **Ctrl+g** enters Normal mode. Press a **plain letter** for a mode, then its action. For example, **Ctrl+g → p → r** means unlock, enter Pane mode, split right. If already in Pane mode, press just **r**. Many actions relock automatically. Focus and relative tab navigation stay in their mode so they can be repeated. The status bar shows which mode has the keyboard.

| Shell command | Action | Where / when |
|---|---|---|
| `zellij list-sessions` | List available sessions | Outer shell, including after reopening WSL |
| `zellij attach field-study` | Attach to a named session | Outer shell |
| `zellij attach --create field-study` | Attach or create if absent | Outer shell, useful daily entry point |
| `zellij action new-tab --name notes` | Open a named tab | Shell inside target Zellij session |
| `zellij action new-pane` / `zellij action detach` | Add a pane / detach this client | Shell inside target session |
| `zellij kill-session field-study` | Terminate that session and its running panes | Outer shell. Check the session name first. |

| Keys | Action | Starting Zellij mode |
|---|---|---|
| **Ctrl+g** | Unlock to Normal, or relock from Normal | Locked / Normal |
| **p**, **t**, **o**, **s**, **r** | Enter Pane, Tab, Session, Scroll or Resize mode | Normal |
| **Esc** or **Ctrl+g** | Relock and return input to focused program | Normal, Pane, Tab or Session |
| **n**, **r**, **d** | New tiled pane, split right, split down | Pane. Each relocks. |
| **← ↓ ↑ →** or **h j k l**, **Tab** | Focus a directional neighbour or cycle focus | Pane. Repeat, then **Esc** to type. |
| **a**, **w**, **e** | Create a floating pane, toggle floating layer, float/embed current pane | Pane. Each relocks. |
| **f**, **x** | Toggle focused pane fullscreen / close focused pane | Pane. Closing ends work in that pane. |
| **n**, **r → name → Enter** | Create a tab / rename the current tab | Tab. **Esc** during rename undoes the edit. |
| **← / →**, **1** through **9**, **Tab** | Previous/next tab, jump to numbered tab, toggle last tab | Tab. A numbered jump relocks. |
| **x** | Close the current tab and its panes | Tab |
| **w**, **d** | Open session manager / detach this client | Session. Detaching leaves processes running while WSL lives. |
| **Ctrl+q** | Quit the session | Normal. Use detach for a workspace you intend to keep live. |
| **Alt+n**, **Alt+f**, **Alt+h/j/k/l** | New pane, toggle floats, move focus | Locked **and** Normal. Horizontal focus can cross a tab boundary. |
| **Click**, **double-/triple-click content**, **left-drag** | Focus a pane, select text units, select a range | Mouse over pane. Interactive programs may handle the mouse themselves. |
| **Double-click frame**, **wheel** | Toggle pane fullscreen / scroll the pane | Zellij mouse mode. Copy-on-select and clipboard delivery depend on terminal support. |

### ATOM clock

| Action | Result |
| --- | --- |
| Left-click clock | Cycle IST, UTC and fixed EST |
| Wait until the next minute | Automatic time refresh |
| Right-click clock | Timestamp insertion disabled |

The clock appears automatically in new sessions and tabs using the ATOM default layout.

Separate projects can each have an active agent. Keep **one active agent per project**, even across tabs, panes or sessions. After WSL shutdown, a resurrected layout still needs its working processes restarted. To inspect the exact bindings offline, run `zellij setup --dump-keybinds unlock-first`. [Repository preset selection](config/zellij/config.kdl)

## Neovim and LazyVim

**Space** is the LazyVim leader. The project picker uses `~/projects/*/.git`. ATOM binds **Alt+t** in both Normal and Terminal mode. The dashboard uses the ATOM header. [Custom mapping](config/nvim/lua/config/keymaps.lua) · [Project picker](config/nvim/lua/plugins/projects.lua) · [Dashboard](config/nvim/lua/plugins/atom.lua)

| Keys or command | Action | Where / when |
|---|---|---|
| `nvim` / `nvim research/findings.md` | Start on the dashboard / open a file | Shell |
| **i**, **a**, **o** | Insert before cursor, append after it, open a line below | Normal → Insert. **Esc** returns to Normal. |
| **v**, **V**, **Ctrl+v** | Select characters, lines, or a block | Normal → Visual. Move to extend, **Esc** to cancel. |
| **h j k l**, **w / b**, **0 / $**, **g → g / G** | Left/down/up/right, word forward/back, line start/end, file start/end | Normal or Visual |
| **y → y**, **d → d**, **p** | Yank line, delete line, paste after cursor | Normal. In Visual, **y** or **d** acts on the selection. |
| **u / Ctrl+r** | Undo / redo | Normal |
| **/ → text → Enter**, **n / N** | Search current buffer, next/previous match | Normal |
| `:e research/method.md`, `:w`, `:q`, `:wq` | Open file, save, close window, save and close | Neovim command line. Plain quit protects unsaved changes. |
| **Shift+h / Shift+l**, `:ls` | Previous/next buffer, list buffers | LazyVim Normal / Neovim command line |
| **Space → e** | Toggle file explorer at project root | LazyVim Normal. **Space → Shift+e** uses current directory. |
| **Space → Space**, **Space → /** | Find files by name / search text across root | LazyVim Normal |
| **Space → f → p**, `:lua Snacks.picker.projects()` | Open projects picker | LazyVim Normal / Neovim command line |
| `:lua Snacks.dashboard()` | Open the dashboard again | Neovim command line |
| **Alt+t** | Toggle integrated Snacks terminal | ATOM Normal or Terminal. Zellij locked mode passes this binding through under the shipped preset. |
| **Ctrl+\ → Ctrl+n**, then **i** | Leave terminal input for Terminal-Normal mode, then resume typing into the terminal | Neovim terminal buffer |
| `:Lazy`, `:Lazy restore` | Inspect plugin manager / restore locked revisions | Neovim command line. Restore can change plugin checkouts and use the network. |
| `:verbose nmap <leader>fp`, `:verbose tmap <M-t>` | Inspect effective project-picker and terminal bindings | Neovim command line. Useful after changing a plugin or mapping. |

Deployed configuration lives at `~/.config/nvim/`. Repository sources live under [config/nvim](config/nvim). The [plugin lockfile](config/nvim/lazy-lock.json) supplies the revisions used by installer verification.

## Yazi

| Command or keys | Action | Where / when |
|---|---|---|
| `yazi ~/projects` | Browse, leaving the calling shell in its original directory | Shell, direct launch |
| `y ~/projects` | Browse, then change the Fish shell to the final directory on normal quit | Fish wrapper using Yazi's cwd file |
| **j / k** or **↓ / ↑** | Hover next/previous entry | Yazi file list |
| **l / h** or **→ / ←** | Enter hovered directory / go to parent | Yazi file list |
| **Space**, **v**, **Esc** | Toggle selected item, start range selection, cancel selection | Yazi file list |
| **Enter** or **o** | Open selected files | Yazi file list |
| **s / Shift+s**, **.** | Search by name / content, toggle hidden files | Yazi file list, using fd / ripgrep for searches |
| **q / Shift+q** | Quit normally / quit without writing final cwd | With `y`, use **q** to change shell directory or **Shift+q** to keep it. |
| **F1** or **~** | Show key help for the current interface | Yazi |

ATOM supplies the Fish wrapper. Navigation keys above follow the pinned release. [Yazi 26.9.1 quick start](https://yazi-rs.github.io/docs/quick-start/)

## Obsidian

Open **`~/projects` as one vault** to navigate across project notes. The deployed settings enable the quick switcher, graph, backlinks and command palette, and hide the ribbon. These desktop hotkeys are defaults, **unverified in the active GUI**. Check **Settings → Hotkeys** for local overrides. [Vault configuration](config/obsidian)

| Keys or UI action | Action | Where / when |
|---|---|---|
| **Open vault → Open folder as vault → ~/projects** | Select the projects vault | Obsidian vault chooser in WSL |
| **Ctrl+p** | Open command palette and search for an action | Obsidian desktop |
| **Ctrl+o** | Search note names in quick switcher. Type a name and press **Enter**. | Inside vault |
| **Ctrl+g** | Open graph view. Click a node to visit the note. | Inside vault. Palette fallback: search “Open graph view”. |
| Click a note link / open **Backlinks** from palette | Follow a reference / see notes pointing here | Reading view, also reachable through the file explorer |
| Type `[[note name]]` | Create an internal note link | Note editor. Select the intended note when names coincide. |

## ATOM CLI

| Fish command | Action | Arguments / context |
|---|---|---|
| `atom` | Display the CLI menu | Fish prompt |
| `atom create` | Prompt for project name and initial motive, initialize, then enter the project | No arguments. Use an unused lowercase name such as `field-study`. |
| **`atom motive`** | Show current motive and version | No arguments. Run from the project root or a descendant. |
| `atom motive history` | Print the full motive history | Project root or descendant |
| `atom motive update` | Enter revised motive and reason, preview and confirm | Applies from the next user submission, including in an already-open agent session |
| `atom view "research/field notes.qmd"` | Render Markdown or Quarto to HTML and open it | Exactly one existing file or directory. Quote paths containing spaces. |
| `atom view html_render` | Open the directory in Windows Explorer | Existing directory. Other file types open through their Windows association. |
| `atom clean` | Print the cleanup placeholder message | Performs no cleanup |

Motive commands recognize the nearest ancestor containing both `.atom/` and `MOTIVE.md`. [Fish dispatcher](config/fish/functions/atom.fish) · [Motive parser](cli/motive.py)

## Claude Code and Codex

Start the client from the intended project. Use the entries marked **prompt** inside that client. The dollar-prefixed Codex skill name is literal prompt text. These are the manifest versions, Claude Code **2.1.352** and Codex **0.178.0**. [Agent environment](README.md#agent-environment) · [Codex version-matched slash commands](https://github.com/openai/codex/blob/rust-v0.178.0/codex-rs/tui/src/slash_command.rs)

| Command or prompt | Action | Where / when |
|---|---|---|
| `claude` | Launch interactive Claude Code | Project shell |
| `/status` / `/permissions` | Inspect session configuration / review permissions and tool rules | Claude prompt |
| `claude --permission-mode plan` | Start Claude in plan mode | Shell, before session |
| `/grill-me` | Explicitly request the shared planning interview skill | Claude prompt. Use the skill's name after the slash. |
| `claude --continue` / `claude --resume` | Continue most recent conversation in this directory / pick a conversation | Shell. `--resume` also accepts a session ID or name. |
| `/exit` | Exit the interactive CLI | Claude prompt |
| `codex` | Launch interactive Codex | Project shell |
| `/status` / `/permissions` | Inspect configuration and token usage / choose permission settings | Codex prompt |
| `codex --sandbox workspace-write --ask-for-approval on-request` | Select sandbox and approval policy for launch | Shell. Available operations also depend on host policy. |
| `/skills` / `$grill-me` | Inspect available skills / request the named skill in a prompt | Codex prompt |
| `codex resume` / `codex resume --last` | Pick a saved session / continue the most recent eligible session | Shell, from intended directory. A session ID selects a specific conversation. |
| `/quit` or `/exit` | Exit the interactive CLI | Codex prompt |

For a same-project handoff, finish the current turn, exit that agent, check `atom motive`, then launch the other client. Project files are shared. Each client manages its own conversation history.

## Python, uv and marimo

| Shell command | Action | Where / when |
|---|---|---|
| `python3 --version` / `uv run python --version` | Check shell Python / project Python | The second command can create or sync the project environment. |
| `uv venv` / `source .venv/bin/activate.fish` | Create a virtual environment / activate it in Fish | Project shell. Activation is optional with `uv run`. |
| `uv sync --locked` | Sync the environment to an existing up-to-date lock | Project with `uv.lock`. Fails if the lock is absent or needs changing. |
| `uv add pandas` / `uv remove pandas` | Add or remove a project dependency | Intentional project change. Review `pyproject.toml` and lock changes. |
| `uv run python src/analyze.py` | Run a script using project dependencies | Project shell, existing script |
| `uv run marimo edit research/analysis.py` | Open or create a live notebook | Project with compatible marimo available |
| `uv run marimo edit research/analysis.py --sandbox` | Use notebook-declared inline dependencies | Notebook with PEP 723 metadata |
| `uv run marimo pair list` | Find the live notebook ID for pairing | Another pane in the project environment while the notebook is open |

Marimo availability is project-specific. Pair via the live kernel when the notebook is open. [Shipped marimo pairing guide](skills/marimo-pair/SKILL.md)

## Research and document workflows

| Shell command | Action | Where / when |
|---|---|---|
| `fd -e md -e qmd . research` | List research documents | Project root |
| `rg -n -i 'sampling interval' research` | Locate a phrase and show line numbers | Project root |
| `nvim research/findings.md` | Edit the source note | Project shell |
| `atom view research/findings.md` | Render and open the reading copy | Writes `html_render/research/findings.html` under the Git root |
| `quarto render research/report.qmd --to html` | Render HTML directly | Quarto output rules apply. The ATOM wrapper separately handles styling, destination and opening. |
| `atom view html_render/research/findings.html` | Reopen an existing render without rendering again | Project shell, Windows interop |
| `atom view research` | Browse the research directory in Explorer | Project shell |

## Resource monitoring

| Shell command | Action | Where / when |
|---|---|---|
| `ccusage daily --offline` | Daily token and cost report | Local native agent usage data |
| `ccusage monthly --offline` | Monthly aggregation | Compare periods |
| `ccusage session --offline` | Group usage by session | Session details can identify work |
| `ccusage claude --help` / `ccusage codex --help` | Inspect provider-specific commands | Help only |

Offline reporting uses cached pricing where supported. Cache reads and writes can carry different rates from newly processed input or generated output. Estimated **API-equivalent cost** is a pricing calculation. Consult the provider for subscription charges and remaining quota. [Monitoring details](README.md#resource-monitoring)

## Workstation maintenance

| Command or path | Action | Where / when |
|---|---|---|
| `cd ~/projects/atom-workstation` | Enter canonical checkout | Shell |
| `bash install.sh --help` / `bash install.sh --check` | Show options / verify installed tools, links, hooks and plugin commits | Repository root |
| `bash install.sh --dry-run` | Preview configuration deployment without applying it | Repository root |
| `git status --short` / `git diff --stat` | Inspect working tree / unstaged tracked changes | Repository or research project |
| `type -a atom nvim claude codex uv` | Inspect Fish command resolution and PATH shadowing | Fish |
| `readlink -f ~/.codex/AGENTS.md` / `readlink -f ~/.claude/skills/pdf` | Resolve a deployed instruction or skill link | WSL shell |
| `~/.config/fish/`, `~/.config/zellij/`, `~/.config/nvim/` | Locate deployed terminal/editor settings | Repository sources in [config](config) |
| `~/.claude/settings.json`, `~/.codex/hooks.json` | Locate native hook registrations | Use installer check to verify registrations |
| `~/projects/.obsidian/`, `~/.config/ccusage/telemetry.json` | Locate vault and usage-tool settings | WSL filesystem |
| `%APPDATA%\alacritty\alacritty.toml` | Locate Windows terminal settings | Windows filesystem |
| `~/.local/state/atom/backups/` | Locate configuration backups by timestamp | Review before restoring. [Recovery guide](README.md#migration-and-recovery) |

## Everyday workflow examples

Each row is a short sequence. **→** separates actions in time. Run shell commands one at a time. Check `pwd` before launching an agent from a new pane.

| Task | Command sequence | Context |
|---|---|---|
| Start a working session | `cd ~/projects` → `zellij attach --create research` → `pwd` | Outer shell, then focused pane. Existing sessions retain their directories. |
| Create a research project | `atom create` → enter `field-study` and a motive → `atom motive` | Fish enters the new project on success. |
| Open an existing project | `cd ~/projects/field-study` → `atom motive` → `nvim` | Open an editor in the intended root. |
| Start an agent | `cd ~/projects/field-study` → `claude` → `/status` | Last command is at the Claude prompt. For Codex, launch `codex`. |
| Update direction during a session | **Ctrl+g → t → n** → `cd ~/projects/field-study` → `atom motive update` → confirm → return to agent tab and submit next prompt | Starting in locked Zellij. Keep the original agent running. |
| Open findings | `cd ~/projects/field-study` → `fd -e md . research` → `atom view research/findings.md` | Substitute the actual filename from the listing. |
| Switch projects | **Ctrl+g → t → n** → `y ~/projects` → enter another project → **q** → `pwd` → `atom motive` | A second agent may run here if the projects differ. |
| Resume a session | **Ctrl+g → o → d** → later, `zellij list-sessions` → `zellij attach research` | Detach while WSL is running. After a shutdown, inspect available sessions and restart processes as needed. |
