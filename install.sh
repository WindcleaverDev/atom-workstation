#!/usr/bin/env bash

# ============================================================
# ATOM Workstation v0.1
# Main installation entry point
#
# Usage:
#   bash install.sh
#   bash install.sh --check
#   bash install.sh --dry-run
#   bash install.sh --help
# ============================================================

set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EXPECTED_ROOT="$HOME/projects/atom-workstation"

cd "$ROOT"

# ------------------------------------------------------------
# Display helpers
# ------------------------------------------------------------

banner() {
    if [[ ! -t 1 ]]; then
        printf 'ATOM Workstation 0.1.0\n'
        return
    fi
    printf '\n'
    printf '\033[38;2;184;247;107m'
    printf '    █████╗ ████████╗ ██████╗ ███╗   ███╗\n'
    printf '   ██╔══██╗╚══██╔══╝██╔═══██╗████╗ ████║\n'
    printf '   ███████║   ██║   ██║   ██║██╔████╔██║\n'
    printf '   ██╔══██║   ██║   ██║   ██║██║╚██╔╝██║\n'
    printf '   ██║  ██║   ██║   ╚██████╔╝██║ ╚═╝ ██║\n'
    printf '   ╚═╝  ╚═╝   ╚═╝    ╚═════╝ ╚═╝     ╚═╝\n'
    printf '\033[0m\n'
    printf '   Terminal-first human-LLM research workstation\n'
    printf '   Version 0.1.0\n\n'
}

section() {
    printf '\n========================================\n'
    printf ' ATOM | %s\n' "$1"
    printf '========================================\n'
}

usage() {
    echo "Usage: bash install.sh [option]"
    echo ""
    echo "  No option    Install the complete workstation"
    echo "  --check      Check the existing environment"
    echo "  --dry-run    Preview configuration deployment"
    echo "  --help       Display this help message"
}

# ------------------------------------------------------------
# Preflight checks
# ------------------------------------------------------------

preflight() {

    section "Preflight checks"

    if [[ "$EUID" -eq 0 ]]; then
        echo "[ERROR] Do not run ATOM as root."
        exit 1
    fi

    if [[ "$ROOT" != "$EXPECTED_ROOT" ]]; then
        echo "[ERROR] Repository must be located at:"
        echo "$EXPECTED_ROOT"
        exit 1
    fi

    source /etc/os-release

    if [[ "$ID" != "ubuntu" || "$VERSION_ID" != "24.04" ]]; then
        echo "[ERROR] Ubuntu 24.04 LTS is required."
        exit 1
    fi

    if [[ "$(uname -m)" != "x86_64" ]]; then
        echo "[ERROR] x86_64 architecture is required."
        exit 1
    fi

    if ! grep -qi microsoft /proc/sys/kernel/osrelease; then
        echo "[ERROR] Windows Subsystem for Linux is required."
        exit 1
    fi

    for file in \
        manifest.toml \
        scripts/install_tools.sh \
        scripts/configure.py
    do
        if [[ ! -f "$ROOT/$file" ]]; then
            echo "[ERROR] Missing repository file: $file"
            exit 1
        fi
    done

    if ! command -v python3 >/dev/null 2>&1; then
        echo "[ERROR] Python 3 is required."
        exit 1
    fi

    python3 -c 'import tomllib'

    echo "[OK] Platform and repository checks passed"
}

# ------------------------------------------------------------
# Resolve installed tool paths
# ------------------------------------------------------------

configure_path() {

    local node_version

    node_version="$(
        python3 -c '
import tomllib

with open("manifest.toml", "rb") as file:
    manifest = tomllib.load(file)

print(manifest["tools"]["node"]["version"])
'
    )"

    export PATH="$HOME/.nvm/versions/node/v${node_version}/bin:$HOME/.local/bin:/opt/nvim-linux-x86_64/bin:$PATH"
}

# ------------------------------------------------------------
# Read-only workstation checks
# ------------------------------------------------------------

check_environment() {

    section "Workstation verification"

    configure_path

    local failures=0

    local tools=(
        git
        fish
        zellij
        yazi
        nvim
        node
        npm
        uv
        python3
        quarto
        claude
        codex
        ccusage
        agent-browser
        zoxide
        fzf
        rg
        fd
    )

    for tool in "${tools[@]}"; do

        if command -v "$tool" >/dev/null 2>&1; then
            printf '[OK] %-16s %s\n' \
                "$tool" "$(command -v "$tool")"
        else
            printf '[MISSING] %s\n' "$tool"
            failures=$((failures + 1))
        fi

    done

    if ! bash "$ROOT/scripts/install_tools.sh" --check-versions; then
        failures=$((failures + 1))
    fi

    if ! verify_nvim_plugins; then
        failures=$((failures + 1))
    fi

    section "ATOM source validation"

    if bash -n "$ROOT/scripts/install_tools.sh"; then
        echo "[OK] Dependency installer syntax"
    else
        failures=$((failures + 1))
    fi

    if python3 - "$ROOT" <<'PY'
import sys
from pathlib import Path

root = Path(sys.argv[1])

for directory in ("cli", "hooks", "scripts"):
    for path in sorted((root / directory).glob("*.py")):
        compile(
            path.read_text(encoding="utf-8"),
            str(path),
            "exec",
        )
        print(f"[OK] Python syntax: {path.name}")
PY
    then
        echo "[OK] Python source validation"
    else
        failures=$((failures + 1))
    fi

    section "Configuration verification"

    if python3 - "$ROOT" <<'PY'
import json
import shlex
import sys
import tomllib

from pathlib import Path

root = Path(sys.argv[1])
home = Path.home()
failures = []

with (root / "manifest.toml").open("rb") as file:
    manifest = tomllib.load(file)


def check_link(destination, source):
    if destination.is_symlink() and destination.exists() and (
        destination.resolve() == source.resolve()
    ):
        print(f"[OK] {destination}")
    else:
        failures.append(f"Incorrect link: {destination}")


# Shared instructions
for destination in (
    home / ".claude" / "CLAUDE.md",
    home / ".codex" / "AGENTS.md",
):
    check_link(
        destination,
        root / "instructions" / "AGENTS.md",
    )


# Shared skills
for directory in (
    home / ".claude" / "skills",
    home / ".agents" / "skills",
):
    for name in manifest["skills"]["names"]:
        check_link(
            directory / name,
            root / "skills" / name,
        )


# Agent hooks
for path in (
    home / ".claude" / "settings.json",
    home / ".codex" / "hooks.json",
):
    try:
        settings = json.loads(
            path.read_text(encoding="utf-8")
        )

        for event, filename in (
            ("UserPromptSubmit", "turn_start.py"),
            ("Stop", "turn_stop.py"),
        ):
            expected = [
                "python3",
                str(root / "hooks" / filename),
            ]

            matches = 0

            for group in settings["hooks"][event]:
                for hook in group.get("hooks", []):
                    if hook.get("type") != "command":
                        continue

                    try:
                        command = shlex.split(hook.get("command", ""))
                    except ValueError:
                        continue

                    if command == expected:
                        matches += 1

            if matches == 1:
                print(f"[OK] {path.name}: {event}")
            else:
                failures.append(
                    f"{path}: {event}: "
                    f"expected one hook, found {matches}"
                )

    except Exception as error:
        failures.append(f"{path}: {error}")


# Required configuration files
required = (
    home / ".config/fish/functions/atom.fish",
    home / ".config/fish/functions/y.fish",
    home / ".config/fish/functions/fish_prompt.fish",
    home / ".config/fish/conf.d/shortcuts.fish",
    home / ".config/fish/conf.d/zoxide.fish",
    home / ".config/nvim/init.lua",
    home / ".config/nvim/lazy-lock.json",
    home / ".config/zellij/config.kdl",
    home / ".config/zellij/themes/atom.kdl",
    home / ".config/ccusage/telemetry.json",
    home / "projects/.obsidian/app.json",
)

for path in required:
    if path.is_file():
        print(f"[OK] {path}")
    else:
        failures.append(f"Missing configuration: {path}")


# Existing installations may use Fish universal variables.
environment = (
    home / ".config/fish/conf.d/atom-env.fish"
)

if environment.is_file():
    print("[OK] Portable Fish environment")
else:
    print("[NOTE] Portable Fish environment not deployed")
    print("       Existing installation may use universal variables.")


for failure in failures:
    print(f"[ERROR] {failure}")

sys.exit(1 if failures else 0)
PY
    then
        echo "[OK] Configuration checks passed"
    else
        failures=$((failures + 1))
    fi

    section "Verification summary"

    if [[ "$failures" -eq 0 ]]; then
        echo "[PASS] ATOM environment checks passed"
        return 0
    else
        echo "[FAIL] $failures verification checks failed"
        return 1
    fi
}

# ------------------------------------------------------------
# Default shell
# ------------------------------------------------------------

configure_default_shell() {

    section "Default shell"

    local fish_path
    local current_shell

    fish_path="$(command -v fish)"

    current_shell="$(
        getent passwd "$(id -un)" | cut -d: -f7
    )"

    if [[ "$current_shell" == "$fish_path" ]]; then
        echo "[SKIP] Fish is already the default shell"
        return
    fi

    if ! grep -Fxq "$fish_path" /etc/shells; then
        echo "[ERROR] Fish is not registered in /etc/shells"
        return 1
    fi

    sudo chsh -s "$fish_path" "$(id -un)"

    echo "[OK] Fish configured as default shell"
    echo "     Changes take effect in a new login session."
}

# ------------------------------------------------------------
# Neovim plugin restoration
# ------------------------------------------------------------

verify_nvim_plugins() {
    python3 - "$ROOT/config/nvim/lazy-lock.json" <<'PYTHON'
import json
import os
import subprocess
import sys
from pathlib import Path

data = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
plugins = data / "nvim/lazy"
with open(sys.argv[1], encoding="utf-8") as file:
    lock = json.load(file)
if not lock:
    sys.exit("[ERROR] Neovim plugin lockfile is empty")

failed = False
for name, entry in lock.items():
    # Specify .git so Git cannot silently use a parent repository.
    result = subprocess.run(
        ["git", "-C", plugins / name, "--git-dir=.git", "rev-parse", "--verify", "HEAD"],
        capture_output=True, text=True,
    )
    actual = result.stdout.strip()
    if result.returncode or actual != entry["commit"]:
        print(f"[ERROR] {name}: expected {entry['commit']}, found {actual or 'no HEAD'}")
        failed = True
if not failed:
    print(f"[OK] All {len(lock)} Neovim plugin commits match the repository lockfile")
sys.exit(failed)
PYTHON
}

restore_nvim_plugins() {

    section "Neovim plugin restoration"

    configure_path

    nvim --headless '+Lazy! restore' '+lua if vim.v.errmsg ~= "" then print(vim.v.errmsg); vim.cmd("cquit 1") end
        for name, plugin in pairs(require("lazy.core.config").plugins) do
            for _, task in ipairs(plugin._.tasks or {}) do
                if task:has_errors() then print("Restore failed: " .. name); vim.cmd("cquit 1") end
            end
        end' '+if !empty(v:errmsg) | cquit 1 | endif' +qa
    verify_nvim_plugins

    echo "[OK] Neovim restoration command completed"
}

# ------------------------------------------------------------
# Final manual steps
# ------------------------------------------------------------

manual_steps() {

    section "Remaining manual setup"

    cat <<'TEXT'

1. Open a new WSL terminal.

2. Authenticate Claude Code:
       claude

3. Authenticate Codex:
       codex

4. Review and approve ATOM hooks if requested.

5. Configure Windows Alacritty and install
   JetBrainsMono Nerd Font Mono.

6. Open ~/projects as an Obsidian vault.
   Install and enable Editor Width Slider.

7. Configure Git identity and GitHub authentication.

8. Restore personal projects separately.

9. Run the ATOM functional acceptance tests.

Credentials, transcripts and research records are
not included in the workstation repository.

TEXT
}

# ------------------------------------------------------------
# Main entry point
# ------------------------------------------------------------

main() {

    banner

    if [[ "$#" -gt 1 ]]; then
        usage
        exit 1
    fi

    case "${1:-}" in

        --help|-h)
            usage
            ;;

        --check)
            preflight
            check_environment
            ;;

        --dry-run)
            preflight
            python3 "$ROOT/scripts/configure.py" --dry-run
            ;;

        "")
            preflight

            section "Installation plan"

            echo "This installer will:"
            echo "  - Install required Ubuntu packages"
            echo "  - Install versioned workstation tools"
            echo "  - Deploy ATOM configuration"
            echo "  - Configure Fish as the default shell"
            echo "  - Restore Neovim plugins"
            echo "  - Verify the resulting environment"
            echo ""
            echo "Existing configurations may be backed up"
            echo "and replaced with ATOM-managed versions."
            echo ""
            echo "Administrator authorization is required."

            read -r -p "Continue installation? [y/N] " answer

            case "$answer" in
                y|Y|yes|YES|Yes)
                    ;;
                *)
                    echo "Installation cancelled."
                    exit 0
                    ;;
            esac

            bash "$ROOT/scripts/install_tools.sh"

            configure_path

            python3 "$ROOT/scripts/configure.py"

            configure_default_shell

            restore_nvim_plugins

            check_environment

            manual_steps

            section "Installation complete"

            echo "ATOM v0.1.0 base environment installed."
            echo "Complete manual setup and functional tests."
            ;;

        *)
            echo "[ERROR] Unknown option: $1"
            usage
            exit 1
            ;;

    esac
}

main "$@"
