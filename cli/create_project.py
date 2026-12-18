"""ATOM project initialization."""

import re
import shutil
import subprocess
import sys

from datetime import datetime, timezone
from pathlib import Path


PROJECTS_ROOT = Path.home() / "projects"


def ask_project_details():
    """Collect and validate project information."""

    print("ATOM | Project initialization\n", file=sys.stderr)

    print("Project name: ", end="", file=sys.stderr, flush=True)
    name = input().strip()

    if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", name):
        raise ValueError(
            "Use lowercase letters, numbers and hyphens."
        )

    root = PROJECTS_ROOT / name

    if root.exists() or root.is_symlink():
        raise ValueError(f"Project already exists: {root}")

    print("\nInitial motive:", file=sys.stderr)
    motive = input().strip()

    if not motive:
        raise ValueError("Project motive cannot be empty.")

    return name, root, motive


def initialize_project(name, root, motive):
    """Create the minimal ATOM project structure."""

    timestamp = datetime.now(timezone.utc).isoformat()

    root.mkdir(exist_ok=False)

    try:
        # Initialize Git.
        subprocess.run(
            ["git", "init", "-b", "main"],
            cwd=root,
            check=True,
            capture_output=True,
            text=True,
        )

        # Initialize a minimal Python project.
        subprocess.run(
            [
                "uv", "init",
                "--bare",
                "--vcs", "none",
                "--no-pin-python",
                "--name", name,
            ],
            cwd=root,
            check=True,
            capture_output=True,
            text=True,
        )

        # Create working directories.
        for directory in (
            "src",
            "tests",
            "research",
            ".atom/pending",
            ".atom/interactions",
        ):
            (root / directory).mkdir(
                parents=True,
                exist_ok=True,
            )

        # Initialize interaction logs.
        for agent in ("claude", "codex"):
            log = root / ".atom" / "interactions" / f"{agent}.jsonl"
            log.touch(exist_ok=False)

        # Record the initial motive.
        (root / "MOTIVE.md").write_text(
            f"# Project Motive\n\n"
            f"## M001\n"
            f"Created: {timestamp}\n\n"
            f"- {motive}\n",
            encoding="utf-8",
        )

        # Canonical project-specific instructions.
        (root / "AGENTS.md").write_text(
            "# Project Instructions\n\n"
            "Project-specific instructions belong here.\n",
            encoding="utf-8",
        )

        # Shared instructions for Claude.
        (root / "CLAUDE.md").write_text(
            "@AGENTS.md\n",
            encoding="utf-8",
        )

        # Minimal project overview.
        (root / "README.md").write_text(
            f"# {name}\n\n"
            "See [MOTIVE.md](MOTIVE.md) for the project motive.\n",
            encoding="utf-8",
        )

        # Exclude private and generated files.
        (root / ".gitignore").write_text(
            "# ATOM private interaction records\n"
            ".atom/\n\n"
            "# Generated documents\n"
            "html_render/\n\n"
            "# Python\n"
            ".venv/\n"
            "__pycache__/\n"
            "*.py[cod]\n"
            ".pytest_cache/\n"
            ".ruff_cache/\n\n"
            "# Local environment and secrets\n"
            ".env\n"
            ".env.*\n"
            "!.env.example\n",
            encoding="utf-8",
        )

    except BaseException:
        # Roll back newly created files on failure or interruption.
        shutil.rmtree(root)
        raise

    # Human-readable output goes to stderr.
    for message in (
        "\n[OK] Project directory created",
        "[OK] Git initialized",
        "[OK] Python project initialized",
        "[OK] Project instructions created",
        "[OK] Initial motive M001 recorded",
        "[OK] Interaction recording initialized",
    ):
        print(message, file=sys.stderr)

    print(f"\nProject ready:\n{root}\n", file=sys.stderr)

    # stdout contains only the path for the Fish CLI.
    print(root)


def main():
    """Entry point."""

    try:
        name, root, motive = ask_project_details()
        initialize_project(name, root, motive)

    except subprocess.CalledProcessError as exc:
        print(
            f"ATOM | Initialization failed: {exc.stderr}",
            file=sys.stderr,
        )
        return 1

    except (KeyboardInterrupt, EOFError):
        print("\nATOM | Initialization cancelled.", file=sys.stderr)
        return 1

    except Exception as exc:
        print(f"ATOM | {exc}", file=sys.stderr)
        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())
