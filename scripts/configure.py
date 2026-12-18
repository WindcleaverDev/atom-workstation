
#!/usr/bin/env python3

"""
ATOM Workstation Configuration Installer

Deploys version-controlled configurations and creates
the required agent integrations.

Usage:
    python3 scripts/configure.py
    python3 scripts/configure.py --dry-run
"""

import argparse
import json
import os
import shlex
import shutil
import subprocess
import sys
import tempfile
import tomllib

from datetime import datetime, timezone
from pathlib import Path


# ============================================================
# Environment
# ============================================================

ROOT = Path(__file__).resolve().parent.parent
HOME = Path.home()
CONFIG = ROOT / "config"
PROJECTS = HOME / "projects"
XDG_CONFIG = HOME / ".config"

EXPECTED_ROOT = PROJECTS / "atom-workstation"

with (ROOT / "manifest.toml").open("rb") as file:
    MANIFEST = tomllib.load(file)

TIMESTAMP = datetime.now(timezone.utc).strftime(
    "%Y%m%dT%H%M%S%fZ"
)

BACKUP_ROOT = (
    HOME / ".local" / "state" / "atom" /
    "backups" / TIMESTAMP
)

DRY_RUN = False


# ============================================================
# General helpers
# ============================================================

def section(title):
    print("\n" + "=" * 48)
    print(f" ATOM | {title}")
    print("=" * 48)


def exists(path):
    """Recognize both normal files and dangling symlinks."""
    return path.exists() or path.is_symlink()


def ensure_directory(path):
    if path.is_dir():
        return

    print(f"[MKDIR] {path}")

    if not DRY_RUN:
        path.mkdir(parents=True, exist_ok=True)


def backup(path):
    """Preserve an existing file, directory or symlink."""

    if not exists(path):
        return

    relative = path.relative_to(HOME)
    destination = BACKUP_ROOT / relative

    print(f"[BACKUP] {path}")
    print(f"         {destination}")

    if DRY_RUN:
        return

    backups = BACKUP_ROOT.parent
    backups.mkdir(mode=0o700, parents=True, exist_ok=True)
    if backups.is_symlink() or BACKUP_ROOT.is_symlink():
        raise RuntimeError(f"Unexpected symlink in backup path: {BACKUP_ROOT}")
    backups.chmod(0o700)
    BACKUP_ROOT.mkdir(mode=0o700, exist_ok=True)
    destination.parent.mkdir(parents=True, exist_ok=True)
    if exists(destination):
        raise FileExistsError(destination)

    if path.is_symlink():
        destination.symlink_to(os.readlink(path))

    elif path.is_dir():
        # Preserve the entire directory before putting a link in its place.
        # A cross-device rename fails before changing the original.
        path.rename(destination)

    else:
        shutil.copy2(path, destination)

    return destination


def deploy_bytes(content, destination, mode=0o644):
    """Deploy a file, backing up differing existing content."""

    if destination.is_file() and not destination.is_symlink():
        if destination.read_bytes() == content:
            print(f"[SKIP] {destination}")
            return

    if destination.is_dir() and not destination.is_symlink():
        raise RuntimeError(
            f"Expected a file, found directory: {destination}"
        )

    backup(destination)

    print(f"[WRITE] {destination}")

    if DRY_RUN:
        return

    destination.parent.mkdir(parents=True, exist_ok=True)

    # Write alongside the destination, then replace it.
    with tempfile.TemporaryDirectory(dir=destination.parent) as staging:
        temporary = Path(staging) / "file"
        temporary.write_bytes(content)
        temporary.chmod(mode)
        temporary.replace(destination)


def deploy_file(source, destination):
    """Copy a repository file into its installed location."""

    if not source.is_file():
        raise FileNotFoundError(source)

    deploy_bytes(
        source.read_bytes(),
        destination,
        source.stat().st_mode & 0o777,
    )


def deploy_text(content, destination, mode=0o644):
    deploy_bytes(
        content.encode("utf-8"),
        destination,
        mode,
    )


def deploy_tree(source, destination):
    """Deploy files individually without deleting extra files."""

    if not source.is_dir():
        raise FileNotFoundError(source)

    for item in sorted(source.rglob("*")):

        if item.is_symlink():
            raise RuntimeError(
                f"Unexpected configuration symlink: {item}"
            )

        if item.is_file():
            relative = item.relative_to(source)

            deploy_file(
                item,
                destination / relative,
            )


def deploy_symlink(source, destination):
    """Create an ATOM-managed symbolic link."""

    source = source.resolve()

    if not source.exists():
        raise FileNotFoundError(source)

    if destination.is_symlink():
        if destination.resolve() == source:
            print(f"[SKIP] {destination}")
            return

    if DRY_RUN:
        backup(destination)
        print(f"[LINK] {destination} -> {source}")
        return

    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=destination.parent) as staging:
        link = Path(staging) / "link"
        link.symlink_to(source, target_is_directory=source.is_dir())
        moved_directory = destination.is_dir() and not destination.is_symlink()
        saved = backup(destination)
        try:
            link.replace(destination)
        except OSError:
            if moved_directory and not exists(destination):
                saved.rename(destination)
            raise
    print(f"[LINK] {destination} -> {source}")


def read_json(path):
    if not exists(path):
        return {}

    with path.open(encoding="utf-8") as file:
        value = json.load(file)

    if not isinstance(value, dict):
        raise ValueError(
            f"Expected a JSON object: {path}"
        )

    return value


def deploy_json(value, destination):
    """Preserve unrelated settings when possible."""

    if exists(destination):
        if read_json(destination) == value:
            print(f"[SKIP] {destination}")
            return

    deploy_text(
        json.dumps(value, indent=2, ensure_ascii=False) + "\n",
        destination,
        mode=0o600,
    )


# ============================================================
# Preflight
# ============================================================

def preflight():

    section("Preflight checks")

    if os.geteuid() == 0:
        raise RuntimeError(
            "Run ATOM configuration as a regular user."
        )

    if ROOT != EXPECTED_ROOT.resolve():
        raise RuntimeError(
            f"ATOM must be located at {EXPECTED_ROOT}"
        )

    required = [
        ROOT / "manifest.toml",
        ROOT / "instructions" / "AGENTS.md",
        ROOT / "hooks" / "turn_start.py",
        ROOT / "hooks" / "turn_stop.py",
        ROOT / "hooks" / "write_interaction.py",
        ROOT / "cli" / "create_project.py",
        ROOT / "cli" / "motive.py",
    ]

    for path in required:
        if not path.is_file():
            raise FileNotFoundError(path)

    for name in MANIFEST["skills"]["names"]:
        path = ROOT / "skills" / name / "SKILL.md"

        if not path.is_file():
            raise FileNotFoundError(path)

    print("[OK] Repository structure validated")


# ============================================================
# Fish shell
# ============================================================

def configure_fish():

    section("Fish shell")

    destination = XDG_CONFIG / "fish"

    deploy_tree(
        CONFIG / "fish" / "functions",
        destination / "functions",
    )

    deploy_tree(
        CONFIG / "fish" / "conf.d",
        destination / "conf.d",
    )

    # Preserve an existing user's main config.fish.
    if not exists(destination / "config.fish"):
        deploy_file(
            CONFIG / "fish" / "config.fish",
            destination / "config.fish",
        )

    node_version = MANIFEST["tools"]["node"]["version"]

    # Explicitly recreate the settings previously stored
    # in Fish universal variables.

    environment = f"""# ATOM workstation environment
# Managed by scripts/configure.py

set -g fish_greeting ""

fish_add_path --prepend --move --path \\
    "$HOME/.nvm/versions/node/v{node_version}/bin" \\
    "$HOME/.local/bin" \\
    /opt/nvim-linux-x86_64/bin
"""

    deploy_text(
        environment,
        destination / "conf.d" / "atom-env.fish",
    )


# ============================================================
# Neovim and Zellij
# ============================================================

def configure_nvim():

    section("Neovim")

    deploy_tree(
        CONFIG / "nvim",
        XDG_CONFIG / "nvim",
    )


def configure_zellij():

    section("Zellij")

    deploy_tree(
        CONFIG / "zellij",
        XDG_CONFIG / "zellij",
    )


# ============================================================
# Shared agent instructions
# ============================================================

def configure_instructions():

    section("Shared agent instructions")

    source = ROOT / "instructions" / "AGENTS.md"

    deploy_symlink(
        source,
        HOME / ".claude" / "CLAUDE.md",
    )

    deploy_symlink(
        source,
        HOME / ".codex" / "AGENTS.md",
    )


# ============================================================
# Shared agent skills
# ============================================================

def configure_skills():

    section("Shared agent skills")

    destinations = [
        HOME / ".claude" / "skills",
        HOME / ".agents" / "skills",
    ]

    for destination in destinations:

        ensure_directory(destination)

        for name in MANIFEST["skills"]["names"]:

            deploy_symlink(
                ROOT / "skills" / name,
                destination / name,
            )


# ============================================================
# Agent hooks
# ============================================================

def is_atom_hook(hook):
    """
    Identify ATOM's existing managed hook commands.

    Preserve unrelated hooks.
    """

    if not isinstance(hook, dict):
        return False

    if hook.get("type") != "command":
        return False

    command = hook.get("command", "")

    if not isinstance(command, str):
        return False

    try:
        parts = shlex.split(command)
    except ValueError:
        return False

    if len(parts) != 2:
        return False

    script = Path(parts[1])

    return (
        parts[0] == "python3"
        and script.name in {
            "turn_start.py",
            "turn_stop.py",
        }
        and script.parent == ROOT / "hooks"
    )


def merge_atom_hooks(settings):

    hooks = settings.setdefault("hooks", {})

    if not isinstance(hooks, dict):
        raise ValueError("Invalid agent hooks configuration")

    events = {
        "UserPromptSubmit": "turn_start.py",
        "Stop": "turn_stop.py",
    }

    for event, filename in events.items():

        groups = hooks.get(event, [])

        if not isinstance(groups, list):
            raise ValueError(f"Invalid hook event: {event}")

        retained_groups = []

        # Remove existing ATOM hook commands only.
        # Retain unrelated hook commands and matchers.

        for group in groups:

            if not isinstance(group, dict):
                raise ValueError(f"Invalid hook group: {event}")

            commands = group.get("hooks", [])

            if not isinstance(commands, list):
                raise ValueError(f"Invalid hook list: {event}")

            retained_commands = [
                command
                for command in commands
                if not is_atom_hook(command)
            ]

            if retained_commands == commands:
                retained_groups.append(group)
            elif retained_commands:
                retained_groups.append({
                    **group,
                    "hooks": retained_commands,
                })

        script = ROOT / "hooks" / filename

        command = f"python3 {shlex.quote(str(script))}"

        retained_groups.append({
            "hooks": [
                {
                    "type": "command",
                    "command": command,
                }
            ]
        })

        hooks[event] = retained_groups

    return settings


def configure_hooks():

    section("Agent interaction hooks")

    claude_path = HOME / ".claude" / "settings.json"

    claude = read_json(claude_path)
    claude.setdefault("theme", "auto")

    deploy_json(
        merge_atom_hooks(claude),
        claude_path,
    )

    codex_path = HOME / ".codex" / "hooks.json"

    codex = read_json(codex_path)

    deploy_json(
        merge_atom_hooks(codex),
        codex_path,
    )


# ============================================================
# Obsidian
# ============================================================

def configure_obsidian():

    section("Obsidian workspace")

    destination = PROJECTS / ".obsidian"

    ensure_directory(destination)

    for source in sorted(
        (CONFIG / "obsidian").glob("*.json")
    ):

        # Community plugins require a separate installation.
        # Do not enable a plugin that has not been installed.

        if source.name == "community-plugins.json":
            continue

        deploy_file(
            source,
            destination / source.name,
        )

    print(
        "[MANUAL] Install and enable Editor Width Slider "
        "from Obsidian's community plugin interface."
    )


# ============================================================
# ccusage
# ============================================================

def configure_ccusage():

    section("ccusage privacy settings")

    deploy_file(
        CONFIG / "ccusage" / "telemetry.json",
        XDG_CONFIG / "ccusage" / "telemetry.json",
    )


# ============================================================
# Windows integration
# ============================================================

def windows_instructions():

    section("Windows-side configuration")

    print("Alacritty configuration:")
    print(ROOT / "config" / "alacritty" / "alacritty.toml")

    print("\nCopy this file to:")
    print(r"%APPDATA%\alacritty\alacritty.toml")

    print("\nRequired Windows font:")
    print(MANIFEST["windows"]["font"])

    print("\nWindows configuration is not modified automatically.")


# ============================================================
# Validation
# ============================================================

def validate_configuration():

    section("Configuration validation")

    if DRY_RUN:
        print("[SKIP] Validation deferred in dry-run mode")
        return

    fish_files = [
        XDG_CONFIG / "fish" / "conf.d" / "atom-env.fish",
        XDG_CONFIG / "fish" / "functions" / "atom.fish",
        XDG_CONFIG / "fish" / "functions" / "y.fish",
        XDG_CONFIG / "fish" / "functions" / "fish_prompt.fish",
    ]

    for path in fish_files:

        subprocess.run(
            ["fish", "-n", str(path)],
            check=True,
        )

        print(f"[OK] Fish syntax: {path.name}")

    # Compile Python source in memory without generating
    # bytecode artifacts in the repository.

    for directory in ("cli", "hooks"):

        for path in sorted(
            (ROOT / directory).glob("*.py")
        ):

            compile(
                path.read_text(encoding="utf-8"),
                str(path),
                "exec",
            )

            print(f"[OK] Python syntax: {path.name}")

    for path in [
        HOME / ".claude" / "settings.json",
        HOME / ".codex" / "hooks.json",
    ]:

        settings = read_json(path)

        for event in ("UserPromptSubmit", "Stop"):

            commands = [
                command
                for group in settings["hooks"][event]
                for command in group.get("hooks", [])
                if is_atom_hook(command)
            ]

            if len(commands) != 1:
                raise RuntimeError(
                    f"Expected one ATOM hook: {path} {event}"
                )

        print(f"[OK] Agent hooks: {path}")

    for destination in [
        HOME / ".claude" / "skills",
        HOME / ".agents" / "skills",
    ]:

        for name in MANIFEST["skills"]["names"]:

            link = destination / name
            expected = (ROOT / "skills" / name).resolve()

            if not link.is_symlink():
                raise RuntimeError(f"Missing skill link: {link}")

            if link.resolve() != expected:
                raise RuntimeError(f"Incorrect skill link: {link}")

        print(f"[OK] Skill links: {destination}")


# ============================================================
# Entry point
# ============================================================

def main():

    global DRY_RUN

    parser = argparse.ArgumentParser(
        description="Configure the ATOM workstation"
    )

    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Preview changes without writing files",
    )

    args = parser.parse_args()
    DRY_RUN = args.dry_run

    if DRY_RUN:
        print("ATOM | DRY RUN - no configuration changes")

    try:

        preflight()

        configure_fish()
        configure_nvim()
        configure_zellij()
        configure_instructions()
        configure_skills()
        configure_hooks()
        configure_obsidian()
        configure_ccusage()

        windows_instructions()

        validate_configuration()

        section("Configuration complete")

        if DRY_RUN:
            print("Dry run completed. No files modified.")
        else:
            print("ATOM configuration deployed.")

            if BACKUP_ROOT.exists():
                print(f"Backups: {BACKUP_ROOT}")

        return 0

    except Exception as error:

        print(
            f"\n[ERROR] {error}",
            file=sys.stderr,
        )

        return 1


if __name__ == "__main__":
    sys.exit(main())
