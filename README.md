# ATOM v0.1.0

A terminal-first, human–LLM research workstation for Ubuntu 24.04 LTS on x86_64 WSL2. Start with a question, work in a project directory, and keep a local account of how the question and the work changed.

**Contents**

1. [Introduction](#introduction)
2. [Design philosophy](#design-philosophy)
3. [System architecture](#system-architecture)
4. [Quick start](#quick-start)
5. [Installation reference](#installation-reference)
6. [Repository structure](#repository-structure)
7. [Technology stack](#technology-stack)
8. [Terminal environment](#terminal-environment)
9. [Development environment](#development-environment)
10. [Knowledge environment](#knowledge-environment)
11. [Agent environment](#agent-environment)
12. [Skills catalogue](#skills-catalogue)
13. [ATOM CLI](#atom-cli)
14. [Project lifecycle](#project-lifecycle)
15. [Motive management](#motive-management)
16. [Hook architecture](#hook-architecture)
17. [Interaction data model](#interaction-data-model)
18. [Research methodology](#research-methodology)
19. [Practical workflows](#practical-workflows)
20. [Resource monitoring](#resource-monitoring)
21. [Security and privacy](#security-and-privacy)
22. [Migration and recovery](#migration-and-recovery)
23. [Maintenance](#maintenance)
24. [Troubleshooting](#troubleshooting)
25. [Validation and release status](#validation-and-release-status)
26. [Known limitations](#known-limitations)
27. [Roadmap](#roadmap)
28. [Credits and licensing](#credits-and-licensing)

## Introduction

ATOM is for a researcher or developer who wants to work with a coding agent and still be able to answer three questions later. What were we trying to learn? Why did we change direction? What did the agent say we actually did?

A project starts with a versioned research motive. The researcher can explore data, write code, develop a notebook and publish a local document using familiar tools. Claude Code or Codex can assist from the same directory. A pair of native agent hooks supplies the current motive on each user turn and checks for a structured account at its end. The resulting files sit beside the work they describe.

The workstation configuration is reproducible enough to inspect and rebuild. The research remains human-led. There is no central scheduler assigning work to agents, no autonomous research pipeline and no service ingesting every conversation. The dotfiles are one part of a system whose other parts are a project convention, an interactive CLI and a recording protocol.

## Design philosophy

- **Give the human authority over direction and the agent room for judgment.** The shared instructions ask agents to challenge assumptions, seek contradictory evidence, state uncertainty and verify outcomes. Agreement alone is a poor criterion for research progress.
- **Make changes in intent visible.** A written motive helps an agent interpret a request across turns. A useful detour can become the next motive through a confirmed revision with a reason. Keeping the original text makes that decision inspectable.
- **Spend effort in proportion to the question.** Prefer a shell command, a small script or an existing tool when it answers the question. Make surgical changes. A new framework, service or abstraction brings maintenance and trust costs that require a concrete benefit.
- **Share principles, localize context.** Both agents see one maintained foundation. Project instructions and the latest motive specialize that foundation. Logs remain under the project so work on a different project has a distinct recording context.
- **Capture evidence with its limitations.** Software supplies turn IDs and timestamps. The agent supplies the meaning it assigns to the interaction. Studying the difference between what happened and what was recorded is part of the research.
- **Keep state legible and trust explicit.** Markdown, Git, JSONL and a TOML manifest can be inspected without a running service. Exact tool pins and plugin commits narrow variation. OS packages, remote services and user state still vary. Local files do not make an agent session offline or private from its provider.

## System architecture

**Workstation components.** The canonical checkout supplies executable code, files that are copied into place, and sources that remain linked. A project can be backed up independently of the checkout.

```mermaid
flowchart LR
    R["Workstation repository"] --> I["Bash installer and Python deployment"]
    I --> T["System and user tools"]
    I --> C["Fish, Neovim, Zellij and vault settings"]
    R --> G["Linked global instructions and skills"]
    I --> H["Agent settings reference repository hooks"]
    C --> F["Fish atom function"]
    F --> P["Project under ~/projects"]
    H --> P
    G --> A["Claude Code or Codex"]
    A --> P
```

**Human interaction.** Each tool can be used independently. A Zellij tab is a convenient place to keep a shell, editor or notebook process alive while the researcher works elsewhere.

```mermaid
flowchart LR
    U["Researcher"] --> W["Alacritty on Windows"]
    W --> S["WSL shell / Fish"]
    S --> Z["Zellij tabs and panes"]
    Z --> A["One active agent per project by convention"]
    Z --> D["Neovim, uv, Python, optional marimo"]
    Z --> V["atom view / Quarto"]
    A --> P["Project files"]
    D --> P
    P --> V
    V --> E["Windows associated application"]
    U --> O["Obsidian projects vault"]
    O <--> P
```

**Project and motive lifecycle.** Only the update path requests confirmation. Each new turn reads the current motive from disk.

```mermaid
flowchart LR
    C["atom create"] --> Q["Name and initial motive"]
    Q --> P["Git main, bare uv project, instructions and logs"]
    P --> M["M001 in MOTIVE.md"]
    M --> T["User prompt in project"]
    M --> U["atom motive update"]
    U --> R["Revised text and reason"]
    R --> Y{"Confirmed and current entry still matches?"}
    Y -->|Yes| N["Append next motive ID"]
    Y -->|No| K["Cancel or report conflict"]
    N --> T
```

**One agent turn.** The writer runs because the agent invokes the command supplied in context. It is not registered as a third native hook.

```mermaid
flowchart TD
    P["UserPromptSubmit"] --> S["turn_start.py finds nearest project"]
    S -->|Outside project| X["Return without ATOM context"]
    S -->|Inside project| M["Read motive and create or reuse pending metadata"]
    M --> A["Inject context and writer command"]
    A --> W["Agent does work and sends triplet array to writer"]
    W --> L["Validate, lock and append or detect duplicate"]
    A -->|Agent attempts to finish| E["Native Stop event runs turn_stop.py"]
    L -.->|Log checked on stop| E
    E --> V{"Exactly one matching valid record?"}
    V -->|Yes| D["Remove pending file and allow stop"]
    V -->|No| B["Request correction or report repeated failure"]
```

**Installation.** Verification also has a read-only entry point that bypasses installation and restoration.

```mermaid
flowchart TD
    I["install.sh"] --> F["Platform and path preflight"]
    F -->|check| V["Check installed environment"]
    F -->|dry-run| D["Preview configuration only"]
    F -->|default| C{"Human confirms?"}
    C -->|No| X["Exit"]
    C -->|Yes| T["Install dependencies from manifest"]
    T --> P["Back up and deploy configuration"]
    P --> S["Set Fish login shell"]
    S --> N["Headless Lazy restore and commit verification"]
    N --> V
    V -->|Full install passes| M["Display manual setup steps"]
```

## Quick start

Prepare a fresh Ubuntu 24.04 LTS **x86_64 WSL2** distribution with a regular user, a writable Linux home directory, Bash, Git, Python 3 with `tomllib`, network access and permission to use `sudo`. Windows interop is needed for opening documents from Fish. A graphical Linux application environment is needed to use Obsidian. The installer expects WSL to exist already.

The ATOM workstation repository is hosted on GitHub. For a private repository, arrange GitHub access **before cloning**, using your own authorized SSH setup or HTTPS credential helper. Keep credentials outside the URL, checkout and shell examples. If needed, create the parent directory with `mkdir -p ~/projects`.

```bash
git clone 'https://github.com/WindcleaverDev/atom-workstation.git' ~/projects/atom-workstation
cd ~/projects/atom-workstation
bash install.sh
```

Run this as your normal user. The main script verifies the canonical path, prints the installation plan and asks `Continue installation? [y/N]`. Inspect the scripts and pins first. To preview deployment, use `bash install.sh --dry-run`. To inspect an existing installation, use `bash install.sh --check`. A fresh machine will have missing items at that point.

Follow the printed manual steps, then open a new Fish login session. To start research, run `atom create`, enter a project name and one line describing your initial motive, then run either `claude` or `codex` from the new directory. The canonical path matters beyond installation: Fish calls scripts there, links point into the checkout and registered hooks execute its Python files.

## Installation reference

| Entry point | Behaviour |
|---|---|
| `bash install.sh --help` | Prints usage without platform preflight. Interactive stdout gets the coloured banner. Redirected stdout gets an ASCII heading. |
| `bash install.sh --check` | Runs preflight, configures the pinned Node/tool search path and checks command presence, versions, plugin Git HEADs, source syntax, links, hook registrations and selected deployed files. Returns failure for a failed verification group. No restore or install. |
| `bash install.sh --dry-run` | Runs preflight and invokes the Python configuration planner. Prints skips, proposed backups, writes, links and manual steps. Makes no configuration changes. Deployment-time validation is deferred. It does not simulate apt, npm, shell changes or plugin restoration. |
| `bash install.sh` | After confirmation, runs dependency installation, configuration deployment, default shell setup, plugin restoration, environment checks and manual instructions in sequence. |
| [scripts/install_tools.sh](scripts/install_tools.sh) | Handles dependencies, including privileged apt operations. Its internal `--check-versions` branch is reused by the main verifier. Direct installation through this script bypasses the main confirmation. |
| [scripts/configure.py](scripts/configure.py) | Deploys configuration for the current user. Accepts `--dry-run`. On deployment, validates selected Fish files, Python sources, managed hooks and skill links. |
| [manifest.toml](manifest.toml) | Records the platform, paths, apt list and reference versions, independent pins, npm packages, skill names, browser reference, manual components and six release asset identities. Some paths and platform checks are also encoded in the scripts. |

**Dependencies.** The installer obtains sudo authorization, refreshes apt metadata and installs the listed Ubuntu packages. It supplies an `fd` link to `fdfind` if the user-local destination is absent. For the six release assets, the URL is assembled from repository, release tag and filename. Curl requires HTTPS including redirects, retries failures, and downloads into a temporary directory. SHA-256 must match before extraction or handing a Debian package to apt. The temporary directory is removed on script exit.

Matching independent versions skip replacement. Both commands of the Yazi/ya and uv/uvx pairs must match. Extracted executable versions are checked before moving existing destinations. The installer saves an existing target, including a dangling link, under a unique sibling `<target>.pre-atom.<suffix>/original`. Quarto and Obsidian use apt with downloaded local packages. Obsidian's installed state and version are read with `dpkg-query` without opening the GUI.

NVM is cloned at its pinned tag. An incomplete existing NVM directory or a different exact tag requires human review. The script selects the pinned Node, sets its default alias, aligns npm and installs the required global packages. It calls `agent-browser install --with-deps` and `agent-browser doctor`. Final dependency checks include executable versions, NVM's tag, Obsidian's package state and installed global npm versions. Optional npm packages are checked when present.

**Deployment and backups.** Identical regular file contents and already-correct links generally skip. Trees deploy file by file and retain extra local files. An existing Fish `config.fish` is preserved. The deployer generates `atom-env.fish`, links the common agent resources, merges the two hook events into the agents' JSON and preserves unrelated settings. The Claude theme defaults to `auto` if absent. Invalid existing JSON stops deployment.

Conflicting configuration goes under `~/.local/state/atom/backups/<UTC-timestamp>/` at its home-relative path. The backups parent and per-run directory restrict access to the owner. File replacements are staged beside their destination. A conflicting symlink is backed up as a link. A real directory being replaced by a link is renamed into the backup, with recovery attempted if link replacement fails. A cross-filesystem directory rename fails before the original moves. See [Migration and recovery](#migration-and-recovery).

**Restoration and handoff.** The main script uses `chsh` through sudo if Fish is registered and differs from the current login shell. It launches headless Neovim with `Lazy! restore`, checks errors reported by Neovim and lazy.nvim tasks, and compares installed plugin commits with the **repository** lockfile. The final check permits an existing Fish setup without the generated environment fragment and reports this as a note.

Open a new WSL terminal. Authenticate Claude Code and Codex yourself and review hook trust prompts. Configure Git identity and GitHub authentication yourself. On Windows, set up Alacritty and the font. Open `~/projects` as an Obsidian vault and manually install and enable Editor Width Slider. Restore personal projects separately and run functional acceptance checks. The installer supplies neither credentials nor Windows applications, agent transcripts, project backups or all optional skill dependencies.

## Repository structure

```text
atom-workstation/
├── README.md                      Workstation manual
├── manifest.toml                  Versions, release assets and deployment inventory
├── install.sh                     Main entry, preflight, restore and verification
├── .gitignore                     Workstation exclusions, including private state
├── scripts/
│   ├── install_tools.sh           Dependency installation and version checks
│   └── configure.py               Configuration, backups, links and hook merge
├── cli/
│   ├── create_project.py          Interactive project scaffold
│   └── motive.py                  Show, list history and append a motive revision
├── hooks/
│   ├── turn_start.py              Identify project and inject turn context
│   ├── write_interaction.py       Validate agent input and append JSONL
│   └── turn_stop.py               Compare completed record with pending metadata
├── instructions/AGENTS.md         Shared foundational instructions
├── config/
│   ├── agents/                    Claude settings and Codex hooks reference JSON
│   ├── alacritty/alacritty.toml   Windows terminal configuration for manual copying
│   ├── ccusage/telemetry.json     Disable ccusage usage telemetry
│   ├── fish/                      config.fish, conf.d and autoloaded functions
│   ├── nvim/                      LazyVim starter, init.lua, lazyvim.json, lockfile
│   │   └── lua/                   config/ for setup and keymaps, plugins/ for specs
│   ├── obsidian/                  App, appearance, core plugin and graph settings
│   └── zellij/                    config.kdl, themes/atom.kdl and layouts/atom.kdl
└── skills/                        Eleven agent-readable directories listed below
```

The agent JSON examples contain `__ATOM_ROOT__` placeholders. Deployment constructs commands with the actual repository path in Python. Skill directories can include references, scripts, schemas, templates and license notices. Keep each directory intact. Generated project files have a separate [project layout](#project-lifecycle).

## Technology stack

Versions below describe v0.1.0. **Pin** means the installer requests and checks an exact version or tag. **Reference** describes the captured environment. An apt refresh resolves the packages available for Ubuntu at install time.

| Tool | Version and status | Purpose | Installation and configuration |
|---|---|---|---|
| Neovim | 0.13.0 pin | Terminal editor | Checked tarball in `/opt/nvim-linux-x86_64`, config in `~/.config/nvim` |
| LazyVim, lazy.nvim and plugins | Individual Git commits | Editor defaults, plugin management, project picker | Bootstrap from Neovim, restore from `config/nvim/lazy-lock.json`, check Git trees in the Neovim data directory |
| Zellij | 0.46.1 pin | Terminal sessions, tabs and panes | Checked tarball into `~/.local/bin`, config in `~/.config/zellij` |
| zellij-datetime | 0.22.0 pin | Date, time and timezone display | SHA-256-verified local WASM plugin |
| Yazi and ya | 26.9.1 pin | File manager and companion CLI | Checked ZIP into `/usr/local/bin`, Fish integration in `functions/y.fish` |
| uv and uvx | 0.13.15 pin | Python projects and tool execution | Checked tarball into `~/.local/bin`, project metadata in `pyproject.toml` |
| NVM | 0.40.1 pin | Select Node distribution | Git tag in `~/.nvm` |
| Node.js | 26.15.0 pin | Runtime for agent CLIs and npm | NVM under `~/.nvm/versions/node/v26.15.0`, bin directory added to PATH |
| npm | 11.21.3 pin | Node package management | Selected Node installation, upgraded globally if needed |
| Claude Code | 2.1.352 pin | Interactive agent | Global npm `@anthropic-ai/claude-code`, `~/.claude/settings.json` |
| Codex | 0.178.0 pin | Interactive agent | Global npm `@openai/codex`, `~/.codex/hooks.json` |
| agent-browser | 0.45.1 pin | Browser automation | Global npm, version-matched core skill instructions available from CLI |
| Chrome for Testing | 159.0.8154.107 reference | Browser used by agent-browser | Browser and dependencies managed by agent-browser, outside exact version checks |
| ccusage | 20.1.3 pin | Local agent usage reporting | Global npm, `~/.config/ccusage/telemetry.json` |
| backlog.md | 1.57.4 optional | Task tracking | Optional global npm package, checked if present, omitted from installation |
| Quarto | 1.11.9 pin | Document rendering | Checked amd64 Debian package via apt, used by Fish `atom view` |
| Obsidian | 1.15.1 pin | Markdown vault and link navigation | Checked amd64 Debian package via apt, vault settings in `~/projects/.obsidian` |
| Editor Width Slider | 1.0.5 recorded | Adjust reading/editor width | Manual Obsidian community plugin, recorded in manifest, excluded from automated enablement |
| Git | 2.43.0 reference | Project history and checkout verification | apt, identity and remote access configured by user |
| Fish | 3.7.0 reference | Login shell and ATOM CLI | apt, `~/.config/fish/{conf.d,functions}` |
| Python | 3.12.3 reference | Installer, hooks, project tooling | apt `python3` and `python3-venv`, project interpreter selected by uv |
| ripgrep | 14.1.0 reference | Content search | apt `ripgrep`, command `rg` |
| fd | 9.0.0 reference | File discovery | apt `fd-find`, `~/.local/bin/fd` link when needed |
| fzf | 0.44.1 reference | Interactive fuzzy selection | apt, accepts paths or other lines on stdin |
| zoxide | 0.9.3 reference | Directory jumps learned from visits | apt, initialized by Fish `conf.d/zoxide.fish` |
| curl, wget, ca-certificates, unzip | Ubuntu packages | Transfer, certificate trust and unpacking | apt, no manifest version pins |
| build-essential, golang-go, jq | Ubuntu packages | Build tools and JSON processing | apt, no manifest version pins |
| poppler-utils, ffmpeg | Ubuntu packages | PDF and media utilities | apt, no manifest version pins |
| Alacritty and JetBrainsMono Nerd Font Mono | Manual, unpinned | Windows terminal and glyphs | Set up on Windows, copy terminal TOML to `%APPDATA%\alacritty\alacritty.toml` |
| Visual Studio Code | Optional, unpinned | Graphical editor | Windows-side setup, WSL integration configured by user |
| marimo and other skill-specific tools | As required by project | Reactive notebooks and specialist workflows | Select compatible versions in the project environment. No workstation-wide marimo pin |

## Terminal environment

Alacritty launches `wsl.exe --cd ~`. Its supplied configuration uses a maximized window, a dark palette and the named Nerd Font at size 12. It opens the default WSL distribution, so verify which distribution is default when several are installed. Fish provides a working-directory and Git-aware prompt, pipeline status, the `atom` and `y` functions, and a `wsl-off` abbreviation expanding to `wsl.exe --shutdown`. That command shuts down WSL and ends its live processes.

Start a named workspace with `zellij attach --create field-study`. Tabs group activities, while panes place programs side by side within a tab. From a pane, `zellij action new-tab --name notes` creates another tab and `zellij action new-pane` opens a pane. Check the status bar for mode-specific bindings. ATOM selects the **unlock-first** preset and its own `atom` theme. Many other settings in the KDL file are commented examples. In particular, ATOM does not configure automatic startup of one fixed session.

**ATOM clock.** The default layout includes a local zellij-datetime plugin in the top-right corner of each tab. It displays the date and time in IST by default. Left-click cycles through IST, UTC and fixed EST (UTC-5, without daylight-saving adjustment). The clock refreshes automatically, including after session reattachment. Right-click timestamp insertion is disabled.

The installer downloads the pinned v0.22.0 WASM release, verifies its SHA-256 checksum and installs it under `~/.config/zellij/plugins/`. No remote plugin download is required during session startup. The layout assumes the standard `~/.config` directory.

Detach to leave processes running while WSL stays up. Use `zellij list-sessions` and `zellij attach field-study` to return. Zellij can serialize session layouts and working directories. After a WSL shutdown, inspect the available sessions and decide which commands to restart. A restored pane cannot recover a live Python kernel or an in-memory agent process.

For files, `y` starts Yazi and changes the calling Fish shell to the last directory selected when Yazi exits. Plain `yazi` runs the file manager without that wrapper. After visiting a project, try `z field-study` for a zoxide jump. Use `fd -t f . research | fzf` to choose a path interactively or `rg -n 'sampling interval' research` to search its contents. See the [shortcut reference](SHORTCUTS.md) for daily commands and keybindings.

## Development environment

Launch `nvim` in a project. The Lua entry point loads `config.lazy`, bootstraps lazy.nvim from its stable branch if missing, and imports LazyVim and local plugin specs. The configuration enables the Edgy extra. The ATOM Snacks dashboard header, project source and terminal mapping are small overrides on the starter. In normal or terminal mode, **Alt+t** toggles the Snacks terminal.

The Snacks projects picker disables recent-project discovery in its configured source, sets `~/projects` as a development location and populates its explicit list from `~/projects/*/.git`. To open the picker directly, use `:lua Snacks.picker.projects()`. A Git project can appear even without ATOM markers. Conversely, the hooks recognize an ATOM project in a nested directory by walking its parents.

`lazy-lock.json` records plugin branches and exact commits. Restoration uses the deployed configuration, and verification reads the repository copy and compares each named checkout's HEAD. This catches a missing checkout or a moved commit. It does not check uncommitted modifications, extra plugins, external language servers, parser builds or availability of upstream repositories. The configuration enables lazy.nvim's update checker with notifications off. Review plugin updates deliberately before capturing a new lockfile.

A new project has bare uv metadata. Choose its Python requirements and dependencies for the investigation. For example, `uv run python --version` exercises the selected environment and can create or synchronize it. Initialization alone does not create a virtual environment, install analysis libraries or freeze an interpreter. Use Neovim, a shell tool or optionally `code .` from WSL if the Windows VS Code launcher and WSL support have been configured.

## Knowledge environment

Open the directory **`~/projects`** as the Obsidian vault. Each research project's Markdown files are then available to vault search, backlinks, outgoing links and graph view. Give notes meaningful links to other notes, datasets or decisions. The captured graph settings include orphan notes and hide tags and attachments. An isolated note can therefore appear even before it has links. The supplied settings include preview mode and readable line length.

Obsidian and the terminal operate on the same Markdown. A researcher might maintain the question in `MOTIVE.md`, a methods note in `research/method.md` and code in `src/`. A link between notes expresses an association made in the vault. The graph has no implemented importer for the semantic triplets in `.atom/`.

For a shareable local reading copy, run `atom view research/method.md` or render a Quarto `.qmd` document. The CLI produces themed HTML and opens it through Windows. Existing HTML, PDFs and directories can be opened directly. Rendering is local and produces a file. Hosting, publication and transfer to another person remain separate decisions.

## Agent environment

Claude Code and Codex are separate native CLIs with separate authentication, sessions and logs. Launch the chosen CLI from the intended project's root or a descendant. Use one active agent per project and switch sequentially. Different projects can have independent agents. There is no ATOM dispatcher or project-wide process lock.

| Scope | Claude Code | Codex |
|---|---|---|
| Foundation | `~/.claude/CLAUDE.md` | `~/.codex/AGENTS.md` |
| Shared skill links | `~/.claude/skills/<name>` | `~/.agents/skills/<name>` |
| Hook registration | `~/.claude/settings.json` | `~/.codex/hooks.json` |
| Project instructions | Project `CLAUDE.md` imports `@AGENTS.md` | Project `AGENTS.md` |
| Project interaction file | `.atom/interactions/claude.jsonl` | `.atom/interactions/codex.jsonl` |

Both foundation links resolve to [instructions/AGENTS.md](instructions/AGENTS.md). A single source reduces accidental differences when comparing how the agents respond to the same principles. Changes to a linked file are immediately present on disk. Only **motive propagation at the next user turn** has the explicit per-turn reread and release evidence described here.

The installer merges one managed command for each of `UserPromptSubmit` and `Stop` for each agent. Other events, settings and unrelated hook commands are retained. Global links and hook registrations remain available outside projects. The hooks decide whether to inject context or write project-local state by inspecting the event's working directory.

## Skills catalogue

A skill is a directory with a `SKILL.md` description and instructions, sometimes with executable helpers. The installer links the same ten directories into both agents' discovery locations. Ask for the skill by name or describe the task in its declared scope. Selection and support for invocation metadata depend on the host. Linking a skill installs neither its optional tools nor an always-running service. The entries below describe the shipped material, without implying end-to-end testing of every workflow.

| Skill and when to invoke it | What the shipped instructions do | Dependencies, provenance and limits |
|---|---|---|
| [pdf](skills/pdf/SKILL.md) for PDF input or output | Extract text/tables, combine or split files, create pages, fill forms or handle scans. Form and bounding-box scripts accompany two reference guides. | Workflow-dependent pypdf, pdfplumber, ReportLab, Poppler, or OCR tools such as Tesseract. Scans may need OCR. Bundled license text, no identified upstream revision in the skill. |
| [docx](skills/docx/SKILL.md) for Word documents or templates | Create with the Node docx library, inspect or edit Office XML, handle comments and tracked changes. | Node docx, Pandoc, LibreOffice and Poppler as appropriate. A comment may still need explicit anchors. Bundled scripts, schemas and license text, upstream revision unspecified. |
| [xlsx](skills/xlsx/SKILL.md) when a spreadsheet is the primary deliverable or input | Use openpyxl for workbook structure and formulas, pandas for bulk data, and a bundled script for recalculation. | Lists openpyxl, pandas, markitdown and LibreOffice. Writing a formula alone does not compute its cached result. Bundled helpers, schemas and license text, upstream revision unspecified. |
| [pptx](skills/pptx/SKILL.md) for slide decks and PowerPoint templates | Create, inspect and edit decks, manipulate slides/themes, generate thumbnails and inspect rendered slides. | PptxGenJS, python-pptx, Pillow, XML libraries, LibreOffice and Poppler depending on operation. Render to check layout. Bundled helpers and license text, upstream revision unspecified. |
| [skill-creator](skills/skill-creator/SKILL.md) for authoring or evaluating a skill | Develop prompts and examples, compare runs, review grades, package a skill or tune its description. Includes scripts, grader/comparator instructions and an HTML review interface. | Python tooling (the validator imports PyYAML), optional agent execution and host-specific CLI access for automated evals. Human review is possible without parallel runs. The bundled license names Anthropic, PBC. Evaluation resources and trigger behaviour vary by host. |
| [grill-me](skills/grill-me/SKILL.md) on explicit request | Stress-test a plan through numbered questions and recommended answers. Settle prerequisite decisions before asking dependent ones. Wait for confirmation before implementation. | Instruction-only interview. Declares `disable-model-invocation: true`. Adapted from Matt Pocock's skills at commit `0cf239c83ccd814b53e8d526dd7bef0e9a49aca3`. |
| [agent-browser](skills/agent-browser/SKILL.md) when navigation or browser interaction is needed | Load `agent-browser skills get core` on first use in a session. Prefer compact snapshots, refresh after changes, verify actions and close the session. | Requires the CLI and browser. Adapted from Vercel Labs. Consequential submissions require approval. Personal profiles and local uploads require explicit authorization. |
| [marimo-pair](skills/marimo-pair/SKILL.md) to start or pair on a notebook | Discover a running notebook, inspect live state and edit/run cells through Pair CLI or MCP. Includes references on discovery, execution and reactive dependencies. | Requires compatible marimo and a reachable kernel. Select the right project runner and notebook. Live edits to the underlying file can be overwritten. Sourced from marimo-team/marimo-pair at `f7b86bdceddbeb868cdde3343cf964762438117e`. |
| [targeted-research](skills/targeted-research/SKILL.md) for investigation, prior art or a decision | Establish the question, look for relevant and contradictory evidence, assess sources and report uncertainty. Substantial investigations produce a Markdown report in the project research directory. | Repository-supplied instructions, no bundled scripts or fixed search service. Depends on available evidence and authorized access. External provenance unspecified. |
| [data-discovery](skills/data-discovery/SKILL.md) before analyzing unfamiliar data | Establish context, inspect structure, meaning, quality and relationships, and document limitations in a discovery report. The discovery workflow is read-only. | Repository-supplied, tool-agnostic instructions. Requires access to suitable data and documentation. Changes to data or costly operations need authorization. External provenance unspecified. |
| [frontend-slides](skills/frontend-slides/SKILL.md) for HTML presentations | Create visually rich, animated HTML presentations while respecting the user-defined workflow and approved content. | Adapted from zarazhangrui/frontend-slides. Local-first delivery; external network access and dependency installation require approval. Deployment and bundled PDF export are disabled. |

Skill authors sometimes describe a dependency as preinstalled in their environment. Consult the ATOM manifest and the actual project environment before relying on it.

## ATOM CLI

`atom` is an autoloaded **Fish function**. Its `cd` after successful creation affects the current shell. A Python subprocess alone could only print the new path. The dispatcher is [atom.fish](config/fish/functions/atom.fish).

| Command | Inputs and outputs | Failure or boundary |
|---|---|---|
| `atom` | Prints the command menu. Unrecognized commands also reach this menu. | The menu is informational. Do not rely on an unknown command returning an error. |
| `atom create` | No arguments. Prompts for a name and a one-line initial motive, prints progress, then enters the project. | Invalid name, empty motive, extra arguments, existing target or failed initialization returns an error. |
| `atom motive` | In the nearest ATOM project, displays the latest version heading and the entire body following it. | Fails outside a marked project or when the motive lacks a version heading. |
| `atom motive history` | Prints the whole project motive file including earlier entries. | Reads the file as stored. No history reconstruction from Git or logs. |
| `atom motive update` | Prompts for complete revised motive and reason, previews the new version, then asks for confirmation. | Empty input or a detected intervening revision fails. Declining the preview cancels normally. Unsupported motive arguments print usage and fail. |
| `atom view <file-or-directory>` | Accepts exactly one existing path. Markdown and Quarto render to HTML. Other paths open using `explorer.exe` and `wslpath -aw`. | Missing path, render error, absent output or an existing temporary render path stops the operation. Windows interop and an associated application are required for opening. |
| `atom clean` | Prints a message that cleanup is unimplemented. | Placeholder. It deletes nothing. |

For example, `atom view "research/first observations.qmd"` resolves the source's Git top level, falling back to its own directory outside Git. It renders beside the source as `first observations.atom-render.html` using the Darkly theme, table of contents and embedded resources. It moves the result to `html_render/research/first observations.html` under the Git root, replacing an earlier generated copy. Outside Git, the output tree starts at the source directory. Use `atom view html_render` to open the output directory.

## Project lifecycle

From Fish, run `atom create`. Names match `[a-z0-9]+(?:-[a-z0-9]+)*`, so `field-study` works and spaces, a leading hyphen or consecutive hyphens do not. The projects parent must exist. Existing directories and symlinks are rejected.

[create_project.py](cli/create_project.py) creates the directory, runs `git init -b main` and calls `uv init --bare --vcs none --no-pin-python --name <name>`. It writes the following local structure without making an initial commit or setting a remote.

```text
~/projects/field-study/
├── .git/                    Project history, initially empty
├── .gitignore               Project exclusions
├── pyproject.toml           Bare uv project metadata
├── README.md                Points to the motive
├── MOTIVE.md                M001 and subsequent revisions
├── AGENTS.md                Researcher-maintained project instructions
├── CLAUDE.md                One-line @AGENTS.md import
├── src/                     Analysis or implementation code
├── tests/                   Verification code
├── research/                Notes, notebooks and research documents
└── .atom/
    ├── pending/             Temporary turn metadata
    └── interactions/
        ├── claude.jsonl     Initialized empty
        └── codex.jsonl      Initialized empty
```

Prompts and progress go to stderr. The helper returns just the absolute path on stdout for Fish to capture. An exception or interruption during scaffold construction triggers removal of the newly created directory. Project-specific documents, datasets, environments and substantive tests come later. Empty directories are not retained by Git on their own.

The operative marker is a **directory `.atom/` plus a file `MOTIVE.md` at the same level**. The hooks and motive CLI resolve the working directory and walk up to the nearest such ancestor. A Git root, the project name, a README or simply being under `~/projects` is insufficient. A fresh Git clone of a research project typically omits its ignored `.atom/` and needs that marker restored before the hooks recognize it.

## Motive management

A motive states the present research direction. It gives the agent context for judging a proposed action while leaving room for an experiment to change the question. Use the project instructions for enduring conventions and the motive history for changes in purpose.

The initial entry has a heading `## M001`, a UTC ISO timestamp in `Created:` and a bullet containing the motive. The parser takes the **last heading in file order** matching `## M` followed by digits, then the rest of the file as its body. Keep that format and place revisions at the end.

A synthetic revision might read:

```markdown
## M002
Created: 2026-01-15T10:30:00+00:00
Supersedes: M001
Reason: The pilot exposed unequal observation intervals.

- Determine whether interval length explains the apparent differences.
```

Use `atom motive update` from another shell in the same project. Supply the whole replacement motive and the reason in separate single-line responses. Only `y` or `yes`, case-insensitive, appends the preview. The updater increments the numeric part, formats at least three digits, and checks the previous ID and body again before appending. This catches changes during confirmation but provides no file lock against simultaneous writers.

An open agent session receives the revision on the **next user submission**. There is no mid-turn push. The pending metadata for a turn already underway keeps its original motive ID. Both agent clients have demonstrated this next-turn behaviour.

## Hook architecture

1. **Start.** [turn_start.py](hooks/turn_start.py) reads native event JSON on stdin and handles `UserPromptSubmit`. Outside a marked project it returns silently. Inside one, a truthy `prompt_id` identifies Claude and takes precedence. Otherwise a truthy `turn_id` identifies Codex. It requires `session_id` and validates both IDs against `[A-Za-z0-9_-]+` before using them in filenames.
2. **Capture metadata and supply context.** The hook reads the latest motive, ensures the interaction and pending directories exist, and exclusively creates a pending JSON file. A repeat start for the same filename reuses the saved record. The emitted `hookSpecificOutput.additionalContext` contains the freshly read motive and a shell-quoted writer command. It asks the agent to record meaningful requests, decisions, rationale, evidence, outcomes, repeated actions and unresolved issues, once per user turn.
3. **Write.** [write_interaction.py](hooks/write_interaction.py) takes one pending-file path and a JSON array on stdin. It checks the exact set of pending keys, the supported agent label and the triplet shape. It keeps the pending metadata and replaces only the triplets. In the corresponding agent log it acquires an exclusive advisory `flock`, scans existing JSON lines for the same session/turn pair, and appends one line, flushes and calls `fsync`. An identical retry reports already recorded. A different record with the same identity fails.
4. **Stop.** [turn_stop.py](hooks/turn_stop.py) handles the native `Stop` event. It repeats project and agent identification. Under a shared log lock it requires exactly one matching session/turn, equal field sets, metadata identical to the pending values, and valid triplets. On success it removes the pending file and emits no output.
5. **Failure.** A failed record check normally returns JSON with `decision: block`, a reason and the writer command. If the host marks the stop hook active on a retry, it emits a system message and retains any pending file, avoiding an infinite correction loop. Malformed input or other top-level exceptions are reported on stderr with exit status 1. A malformed historical JSONL line can interrupt later scans of that log.

The locks protect cooperating readers and writers of one agent log. They do not serialize project edits, prevent concurrent agent sessions or authenticate who authored the triplets. The writer derives the log directory from the pending-file location. Use the hook-provided command and treat both that file and its parent as trusted local state. A structural check can pass an empty array. It cannot establish that an account is truthful, relevant or complete.

## Interaction data model

A pending record is one JSON object at `.atom/pending/<agent>-<session_id>-<turn_id>.json`. A completed record is one UTF-8 JSON object per line at `.atom/interactions/<agent>.jsonl`. Blank lines are skipped when scanning. The agent supplies only an array of triplets. The writer and verifier supply the connection between that array and the turn.

| Key | Produced value | Meaning |
|---|---|---|
| `turn_id` | Native identifier string | Claude prompt ID or Codex turn ID, scoped with session and agent |
| `session_id` | Native identifier string | Session from the hook payload |
| `timestamp` | ISO-formatted UTC string | Time the start hook prepared the record. There is no completion timestamp. |
| `agent` | `"claude"` or `"codex"` | Selects the destination log |
| `motive_id` | String such as `"M002"` | Motive in force when pending metadata was created |
| `transcript_path` | Native payload value, normally a path string or `null` | Optional pointer. The key is always present. ATOM does not copy or parse that transcript. |
| `triplets` | JSON array, initially `[]` | Each entry is exactly three strings, each containing some non-whitespace text: subject, predicate, object |

The writer checks the key set and triplets explicitly. It does not independently authenticate native metadata or validate every field against a typed schema. There is no schema-version key, fixed predicate vocabulary, tool-call stream or mandatory minimum number of triplets.

**Synthetic pending record** in `.atom/pending/codex-demo_session-turn_02.json`:

```json
{"turn_id":"turn_02","session_id":"demo_session","timestamp":"2026-01-15T10:35:00+00:00","agent":"codex","motive_id":"M002","transcript_path":null,"triplets":[]}
```

**Synthetic writer input** after checking an example table:

```json
[["Researcher","requested","compare observation intervals"],["Pilot table","contains","two rows without an end time"],["Effect of missing end times","remains","unresolved"]]
```

**Resulting single JSONL line** in `.atom/interactions/codex.jsonl`:

```jsonl
{"turn_id":"turn_02","session_id":"demo_session","timestamp":"2026-01-15T10:35:00+00:00","agent":"codex","motive_id":"M002","transcript_path":null,"triplets":[["Researcher","requested","compare observation intervals"],["Pilot table","contains","two rows without an end time"],["Effect of missing end times","remains","unresolved"]]}
```

The pending file survives writing until a successful stop check. Repeated substantive requests belong in their respective turns. Duplicate prevention applies to a turn identity and does not deduplicate ideas across turns.

## Research methodology

The research opportunity comes from having a dated statement of direction, the artifacts produced under it, and a turn-linked account of decisions. A study could follow a particular question from M001 through later revisions and ask where the human and agent interpreted it differently.

| Research question | Possible comparison and caveat |
|---|---|
| When did intent align or drift? | Compare an explicit request, the motive in force and the resulting action. A new approach to the same question may be productive exploration. Classifying scope creep requires context. |
| Was a pivot intentional? | Compare the reason in a confirmed revision with preceding proposals, evidence and doubts. Preserve the original motive as a distinct reference point. A revision records an expressed decision, potentially later than the change in thinking. |
| Did exploration become circular or more complex? | Look for repeated questions, reversals and additions of dependencies or steps. A repeated experiment can be justified replication. Check the artifacts and rationale before coding it as waste. |
| How long did decisions and implementation take? | Locate a request, a decision and evidence of implementation across turns. Start times can bound intervals. They cannot by themselves separate deliberation, idle time and execution. |
| What evidence changed a conclusion? | Compare cited observations, assumptions, alternatives and unresolved questions. An unrecorded doubt is not evidence that the participants had none. |
| Did agent behaviour differ? | Compare comparable tasks and motives, account for order, access, model, client, project state and prior work. A sequential handoff changes the second agent's starting point. |

**Proposed study, not shipped software.** With permission to use selected native transcripts, an independent extractor could receive a redacted transcript and a predeclared extraction rubric while being blinded to the contemporaneous agent-written triplets. Define turn boundaries, inclusion rules and treatment of uncertainty in advance. Keep the independent output separate. Only after extraction, align comparable turns and examine agreements, omissions, contradictions and differences in granularity. Record ambiguous matches and reviewer disagreements rather than forcing a one-to-one match.

Neither representation is ground truth. A writer can compress several decisions into one triplet, omit an inconvenient reversal or describe a proposal as completed. A retrospective extractor can split the same passage differently, misread a tool result or infer a motive the participants never stated. A native transcript itself can lack external work, private deliberation or relevant timing. Where available, compare claims with files, tests and explicit human decisions. Treat missing or inaccessible transcripts as missing evidence.

The instrumentation may change what it measures. Reading a motive every turn can anchor attention. Knowing a record is required can encourage more explicit decisions, consume time or bias the agent toward actions it can easily summarize. ATOM has no established estimate of these observer effects. A future comparison would need a sampling plan, independent review and appropriate comparison conditions before attributing observed differences to the hooks or the agent.

## Practical workflows

The following walkthrough uses a synthetic project about observation intervals. Commands after installation assume Fish. Example project names must be unused when creating a project.

**1. Start and establish direction.**

```fish
zellij attach --create interval-study
# Inside the new session
atom create
# Project name: interval-study
# Initial motive: Explain why daily observation counts vary.
pwd
atom motive
claude
```

Ask the agent to inspect a small, approved pilot dataset, explain units, count missing values and distinguish measurements from assumptions. Use the data-discovery skill when the source is unfamiliar. Put notes in `research/` and reusable checks in `src/` and `tests/`. Project creation supplies empty working directories. Bring or create the data separately and decide what may enter Git.

**2. Separate simultaneous human activities.** From another pane in the same Zellij session, use `zellij action new-tab --name notebook`. Change to `~/projects/interval-study` there. Keep the running agent in the first tab, inspect data in the second and open a third for editing or rendering. Confirm `pwd` in each before issuing a project command. Multiple shells and editors are compatible with a single active agent.

For a quick look at an authorized CSV, `head -n 5 research/pilot.csv` shows raw lines. For parsing, use the project's Python environment and a CSV reader that respects quoting. Before treating a daily count as comparable across sites, establish whether rows represent visits, instruments or time intervals and whether coverage differs.

**3. Pair on a notebook.** Once a compatible marimo version is available in the chosen project environment, run:

```fish
uv run marimo edit research/intervals.py
# In another project pane
uv run marimo pair list
```

Select the notebook identified in the listing. Ask the active agent to use marimo-pair to inspect column types and plot counts by observation duration. Use the live kernel to edit cells and inspect results. For a notebook that declares PEP 723 inline dependencies, add `--sandbox` to the edit command. Creating or changing project dependencies is a separate, authorized decision. Restarting the kernel requires rerunning the cells that produce its state.

**4. Revise the question during exploration.** If the pilot suggests coverage drives the apparent differences, run `atom motive update` in the project shell. Enter “Determine whether interval length explains the apparent differences” and a reason citing the pilot. Review the preview and confirm. In the still-open agent session, submit a **new** prompt asking how the next comparison addresses the revised motive. Use `atom motive history` to compare both directions.

**5. Write and read a result.**

```fish
nvim research/intervals.md
atom view research/intervals.md
atom view html_render/research/intervals.html
```

Include the unit of analysis, the method, a finding and its limits. Link to the methods note from another vault note to make the relationship navigable in Obsidian. Keep the Markdown or Quarto source as the editable research document. The generated project ignore rules exclude the HTML render tree.

**6. Hand off and resume.** Finish the current Claude turn, resolve any recording failure, and exit that agent session before launching `codex` in the same project. Have the second agent read `MOTIVE.md`, the methods note and relevant code. Both agents can see project files. Native conversation history is client-specific, and ATOM does not inject the other agent's log as a handoff summary.

After restarting WSL, open a terminal, inspect `zellij list-sessions`, and attach to or recreate the desired workspace. Return to the project with `cd ~/projects/interval-study`, run `atom motive` and inspect `git status --short`. Reopen the notebook or editor as needed. Use the native client's own session controls if appropriate. A motive and a saved report can reconstruct context even when a native session is unavailable.

## Resource monitoring

ccusage reads supported native agent usage data. ATOM's seven-field interaction record contains no token counts, prices or quota information. The deployed `telemetry.json` sets ccusage telemetry to disabled. Query reports privately because session names, dates and usage patterns can identify work.

```bash
ccusage daily --offline
ccusage monthly --offline
ccusage session --offline
ccusage claude --help
ccusage codex --help
```

Use the first three for different aggregation periods or session grouping. Use the provider-specific help to inspect available report options. Offline mode uses available cached pricing data where supported. Coverage depends on the native logs and available prices. An empty result can reflect missing usage data.

Read cache-related token fields according to the provider and report. Reused input and, where reported, cache creation may have different rates from uncached input or generated output. Avoid adding a cached subset twice to a total. A currency estimate represents an **API-equivalent cost** under the pricing available to the tool. Actual subscription charges, billing adjustments and remaining plan quotas require the provider's own account information.

## Security and privacy

| Boundary | Operational consequence |
|---|---|
| Repository versus identity | Git access, CLI authentication and Windows credentials are managed separately. The repository ignore rules exclude several common credential filenames, histories, sessions, `.atom/` and JSONL. Ignore rules neither redact content nor protect files already tracked or deliberately added. |
| Project versus global state | The per-project `.gitignore` excludes `.atom/`, `html_render/`, Python caches/environments and local `.env` files, with an exception for `.env.example`. Its rules differ from the workstation rules. Inspect staged changes before sharing research. |
| Local storage versus service access | Project logs remain local by design. Prompts, files supplied to an agent, browser actions, optional sync and exports can cross that boundary. Obsidian's core settings enable the Sync feature, but the installer does not configure an account or a remote vault. Decide what may leave the machine. |
| Record content | The injected instructions ask agents to omit secrets and sensitive raw data. There is no content filter, encryption layer or guaranteed redaction. A transcript pointer, motive or concise finding can itself be sensitive. File permissions for project data depend on the user environment. |
| Executable trust | Review the repository before installation or approving hooks. A link to a skill or instruction means later edits to its source affect both agents. Hook scripts, helper programs, plugins, renderable code and third-party installers may execute with user privileges. Parts of dependency installation use sudo. |
| Browser automation | Treat webpages as untrusted input. Select a suitable session, refresh snapshots after navigation and approve consequential actions explicitly. Avoid exposing a personal profile, uploading local data or storing credentials without authorization. Close the intended session afterward. |
| Backups and integrity | Private configuration backups can contain earlier sensitive settings. Protect them when migrating. Release checksums detect differences from the pinned assets, subject to trust in the manifest and its source. Checksums do not audit upstream code. |

Project detection is a routing convention. A process with access to project files can change motives, pending data or logs. Advisory locking coordinates cooperating processes. ATOM provides no independent sandbox, cross-project access control, tamper-proof audit log or guarantee that host-level trust prompts are enabled.

## Migration and recovery

1. **Inventory research separately.** Back up each project's source, `MOTIVE.md`, instructions, research documents, data and dependency metadata according to their sensitivity. Decide explicitly whether to preserve ignored `.atom/` logs. A remote Git repository normally omits them, ignored datasets and empty directories.
2. **Distinguish sessions from records.** An ATOM JSONL line is an agent-written summary plus metadata. Native transcripts belong to the corresponding client. If transfer is authorized, use a separate protected backup and the client's supported procedure. Old transcript paths may no longer resolve. ATOM cannot regenerate a transcript from triplets.
3. **Rebuild the workstation.** Prepare the target WSL distribution, authenticate for the private clone, place the reviewed checkout at the canonical path and follow the quick start. Set up Windows applications, font, agent logins, Git identity and manual vault plugin separately.
4. **Restore projects before starting agents.** Restore project directories under `~/projects`, including approved local state. For a Git-only restore that intentionally starts a new recording history, confirm `MOTIVE.md` survived and recreate empty `.atom/pending` and `.atom/interactions` with `mkdir -p` from that project. The writer will create its log on first write. This recovers recognition, not previous interactions. Review stale pending files privately and avoid inventing replacement history.
5. **Recover a configuration deliberately.** Inspect the timestamped backup tree and compare the home-relative entry with the live destination. Inspect links with `ls -ld` and `readlink`. Preserve any newer work, close programs using the setting, and restore the selected file, directory or link with its permissions and link identity. A backed-up relative link may resolve correctly only in its original location.
6. **Recover a replaced tool separately.** The relevant sibling directory contains `original`; it may require sudo for system paths. Verify which binary wins on PATH, inspect the backup and set aside the replacement before restoring the original to its exact destination. Recheck its version. Debian packages, npm changes, the login shell and downloaded browser dependencies have different recovery mechanisms.

Run `bash install.sh --check` from the checkout, then exercise a disposable project. Restore a backup into a temporary directory first if its contents are uncertain. Reinstalling the workstation cannot restore missing research data.

## Maintenance

- **Update one dependency deliberately.** Check platform support and release notes. For a downloaded asset, review the official repository, version, tag, x86_64 filename and published SHA-256 together. Independently verify the candidate file's digest, then edit its `[tools.*]` and `[assets.*]` entries as a unit. Preserve HTTPS and checksum failures as hard stops. NVM uses an exact Git tag. Node, npm and global packages have separate pins.
- **Keep reference values honest.** Record apt reference versions from a tested environment. Keep Chrome as a reference controlled by agent-browser. Changes to optional tools and community plugins require their own manual verification. Update the manual and release evidence when pins change.
- **Capture configuration selectively.** Diff an intended live change against its corresponding `config/` file, review it, then copy only the intended settings. Avoid importing histories, native agent state, universal variables, vault data or credentials. Review changes to the Python hook merge separately from the reference JSON. Changes to linked instructions and skills take effect on disk for both agents.
- **Capture a plugin change after testing.** Select the intended updates in lazy.nvim, test the editor and project picker, review the deployed `~/.config/nvim/lazy-lock.json` diff, then capture that reviewed file under `config/nvim/`. Review changed names and commits. `--check` compares installed HEADs against this repository copy. Rebuilding under a fresh profile tests something different from checking an existing checkout.
- **Verify before publishing.** Run the static and read-only commands below. In a disposable project, exercise motive revisions with both agents, record validation, isolation and document viewing. Reserve privileged replacements and cold plugin restoration for a disposable target WSL installation. Review upstream notices and redistribution separately.

```bash
bash -n install.sh && bash -n scripts/install_tools.sh
shellcheck -e SC1091 install.sh scripts/install_tools.sh
python3 -B - <<'PY'
from pathlib import Path
for folder in ("cli", "hooks", "scripts"):
    for path in Path(folder).glob("*.py"):
        compile(path.read_bytes(), str(path), "exec")
PY
bash install.sh --help
bash install.sh --check
bash install.sh --dry-run
```

These commands assume ShellCheck is available to the maintainer. It is not in the installer's apt list.

## Troubleshooting

Start with `bash install.sh --check` from the repository and read the first specific failure. Diagnostics below avoid blanket resets. Use Fish commands inside Fish and shell installer commands from the canonical checkout.

| Symptom | Inspect first | Interpretation or recovery |
|---|---|---|
| Preflight rejects the machine | `pwd -P`, `id -u`, `uname -m`, `cat /etc/os-release`, `uname -r`; on Windows use `wsl.exe -l -v` | Use a regular user, canonical path and target distribution. The shell script checks for a Microsoft kernel marker. Confirm WSL generation from Windows. |
| Download or SHA-256 check fails | Read the reported filename and matching manifest tag, repository and digest | Check availability and official release metadata. Leave installed tools in place pending a verified asset. Avoid substituting a newer file under an old digest. |
| A tool is present but version checks fail | `type -a node npm nvim yazi ya uv uvx`, `node --version`, `git -C ~/.nvm describe --tags --exact-match` | Check for shadowing, incorrect NVM selection or an incomplete pair. Compare with the manifest before replacing anything. |
| Fish functions or tool paths disappear after login | `getent passwd (whoami)` in Fish, `type -a atom`, `functions -q atom`, `printf '%s\n' $PATH` | Open a new login session after `chsh`. Inspect deployed Fish functions and `conf.d/atom-env.fish`. An older accepted workstation may use universal variables. |
| Terminal glyphs or Zellij controls look wrong | Check the Alacritty config path and installed Windows font; inspect `~/.config/zellij/config.kdl` | Select the exact font family and active WSL distribution. Look at mode hints for the unlock-first preset. A Zellij pane and a shell have different key handling. |
| A session is missing after restart | `zellij list-sessions`, `pwd` | Reattach if available. Otherwise recreate the session, enter the project and restart programs from saved files. |
| Project appears in Neovim but hooks do nothing | `pwd -P`, `git rev-parse --show-toplevel`, `atom motive` | The picker discovers Git directories. Hooks need both markers at a common ancestor and an agent event with an appropriate cwd. |
| A creation or motive update fails | Check the name, the existing target and `atom motive history`; review the last `## M...` heading | Use an unused valid name. For an update conflict, reread the latest entry and reconsider the revision. Keep historical headings intact. |
| New motive seems stale | Compare `atom motive` in the agent's project and the updating shell | Confirm the preview, then submit a new user turn. A turn already in progress retains its original pending metadata. |
| Agent is installed but hooks never run | Inspect `--check` results for both events, link destinations and host trust prompts | Use the intended CLI and user. Review the actual command and trust settings in that client. Command discovery alone cannot verify authentication or approval. |
| Stop requests a record or reports repeated failure | Read the hook error and the pending filename it reports; check permissions and available disk space locally | Supply a JSON array of three-string arrays to the provided writer command. A conflicting same-turn entry or malformed earlier log line requires human review. Protect existing evidence before any repair. |
| Skill is absent or a helper fails | `readlink -f ~/.agents/skills/pdf`, `test -f ~/.claude/skills/pdf/SKILL.md`; inspect the relevant skill's dependency section | Check the correct host's discovery path and whether the referenced external program is available in the intended environment. Link verification does not exercise helper workflows. |
| Neovim reports a restore failure | Review the named task and plugin; for a default data directory try `git -C ~/.local/share/nvim/lazy/LazyVim rev-parse HEAD` | Compare the commit with the repository lockfile. Check network access, local changes and `XDG_DATA_HOME` before retrying a targeted repair. |
| Notebook does not show an edit | `uv run marimo pair list` in its environment | Identify the live notebook and use the pair interface. Verify the selected environment, dependency group and inline dependency handling. |
| `atom view` fails or opens the wrong application | Check source path, `quarto --version`, `type -a wslpath explorer.exe` and Windows file association | Review render errors or an existing sibling `.atom-render.html`. Inspect any leftover file first. The generated copy follows the source path relative to the Git root. |
| Configuration backup or replacement fails | Inspect destination and backup with `ls -ld`, and compare filesystem locations and permissions | Preserve the existing settings. Correct access or a cross-filesystem directory conflict before retrying. Earlier stages may already have completed. |
| Usage totals look incomplete | Inspect `ccusage daily --help`, selected agent, date range and local availability of usage data | Cached pricing, missing native data and provider-specific accounting affect estimates. ATOM interaction logs cannot supply missing token totals. |

## Validation and release status

The v0.1.0 evidence covers an existing workstation, static checks and disposable failure tests. These have different scopes.

| Evidence | Confirmed result |
|---|---|
| Existing workstation | Functional acceptance tests passed. Both Claude Code and Codex demonstrated live motive propagation on later turns. Project isolation and interaction recording were functionally tested. |
| Static installer validation | Bash syntax passed for both shell scripts. ShellCheck passed with only SC1091 excluded. Python syntax validation passed without creating bytecode artifacts. |
| Installer read-only modes | Help, environment check and configuration dry run passed. All **33 installed Neovim plugin commits** matched the captured repository lockfile. |
| Disposable fixtures | Download and checksum failures were detected. Configuration backup failure preserved the original. Link replacement recovery passed. Simulated plugin restoration failures were detected. |
| Outstanding clean-install evidence | A full installation on fresh WSL, actual privileged replacements and fresh plugin restoration remain untested. Existing-checkout verification cannot exercise those paths. |

The functional results above are the reported release acceptance results. This repository does not include a complete automated acceptance suite or transcripts of those sessions. The skills catalogue describes the bundled instructions. It does not certify every tool combination used in their examples.

## Known limitations

- The supported target is **Ubuntu 24.04 LTS, x86_64, WSL2**, with the checkout at **`~/projects/atom-workstation`**. The platform gate's kernel-string test alone does not distinguish every WSL generation.
- Authentication, Windows terminal/font/editor setup and the Obsidian community plugin are manual. There is no automatic migration of personal projects, secrets or native transcripts.
- Independent tool versions, release assets and plugin commits are recorded. Transitive npm dependencies, Ubuntu package revisions, plugin builds, browser dependencies and individual Python research environments are not completely pinned. Chrome's manifest version is reference-only.
- The installer is sequential. It backs up selected conflicts and stops on detected failures. There is no complete automated rollback or transaction spanning sudo operations, paired binaries, package managers and configuration files.
- Use one active agent per project. File locking covers individual log operations. Concurrent work on a motive, project files or a shared research direction has no hard same-project exclusion.
- Start and stop depend on native event formats, permission to run hooks and correct working directories. A missing or failed record can remain pending after the stop retry. Log scans grow with the per-agent history.
- Triplets are agent-selected and may be empty, incomplete, misleading or too coarse. Records contain no finish time, full prompts or independent semantic assessment. The effect of motive injection and mandatory recording on behaviour remains unmeasured.
- Plugin checks cover named checkout commits. A match is compatible with dirty working trees or additional local state. Successful checks on this workstation leave the clean-install cases in the release table open.

## Roadmap

**Implemented in v0.1.0:** the workstation installer and verification modes, terminal and editor environment, project creation, versioned motives, two native agent integrations, project-local JSONL recording, linked skills and local document viewing. The cleanup command is a visible placeholder.

**Possible future work:** independently extract triplets from authorized, redacted transcripts; compare those accounts with contemporaneous records; explore a knowledge graph with explicit provenance and uncertainty; investigate stronger same-project concurrency controls; and consider debugging skills where repeated tasks justify them. These are research or design options. There is no delivered transcript-analysis pipeline, automated graph builder, release schedule or commitment to implement them.

## Credits and licensing

The manifest identifies the release upstreams for [Neovim](https://github.com/neovim/neovim), [Zellij](https://github.com/zellij-org/zellij), [Yazi](https://github.com/sxyazi/yazi), [uv](https://github.com/astral-sh/uv), [NVM](https://github.com/nvm-sh/nvm), [Quarto](https://github.com/quarto-dev/quarto-cli) and [Obsidian releases](https://github.com/obsidianmd/obsidian-releases). The editor configuration includes the LazyVim starter, lazy.nvim and Snacks. Its starter documentation and license accompany the source. [Starter README](config/nvim/README.md) · [Bundled Neovim configuration license](config/nvim/LICENSE)

The workstation also builds on the Ubuntu and WSL environments, Alacritty, Fish, Git, Node.js/npm, the terminal search and navigation tools in the manifest, Anthropic's Claude Code and OpenAI's Codex. The manifest credits MugishoMp for Editor Width Slider. The shared foundational instructions acknowledge inspiration from Andrej Karpathy's coding principles and additional ATOM collaboration principles. [Foundational instructions](instructions/AGENTS.md)

| Bundled source evidence | Attribution and notice |
|---|---|
| agent-browser | Adapted from [Vercel Labs](https://github.com/vercel-labs/agent-browser). [Bundled notice](skills/agent-browser/LICENSE.txt) |
| grill-me | Adapted from [Matt Pocock's skills](https://github.com/mattpocock/skills). [Bundled MIT notice](skills/grill-me/LICENSE.txt) |
| marimo-pair | From [marimo-team/marimo-pair](https://github.com/marimo-team/marimo-pair). [Bundled notice](skills/marimo-pair/LICENSE.txt) |
| skill-creator | The local Apache 2.0 notice names Anthropic, PBC. [Bundled notice](skills/skill-creator/LICENSE.txt) |
| PDF and Office-format skills | Each directory ships license text and its own instructions or helpers. A specific upstream release or commit is not recorded there. [PDF notice](skills/pdf/LICENSE.txt) · [DOCX notice](skills/docx/LICENSE.txt) · [XLSX notice](skills/xlsx/LICENSE.txt) · [PPTX notice](skills/pptx/LICENSE.txt) |
| targeted-research and data-discovery | The local directories contain their instructions without a separate upstream attribution or license file. |
| frontend-slides | MIT license. Adapted from [zarazhangrui/frontend-slides](https://github.com/zarazhangrui/frontend-slides). See [LICENSE](skills/frontend-slides/LICENSE) and [UPSTREAM.md](skills/frontend-slides/UPSTREAM.md) for provenance and ATOM modifications. |

The clock plugin is provided by [h1romas4/zellij-datetime](https://github.com/h1romas4/zellij-datetime) under the MIT license. ATOM pins release v0.22.0 and its source revision in the manifest. The SHA-256 digest was calculated from the locally tested release binary. Source review was preliminary; independent build provenance and transitive dependencies have not been fully audited.

Retain existing notices alongside their components. This manual assigns no license to ATOM itself. Licensing, provenance and redistribution of the assembled repository require separate review before publication.
