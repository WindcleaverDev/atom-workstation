"""ATOM project motive management."""

import re
import sys

from datetime import datetime, timezone
from pathlib import Path


# Reuse existing ATOM project detection and motive parsing.
HOOKS_DIR = Path(__file__).resolve().parent.parent / "hooks"
sys.path.insert(0, str(HOOKS_DIR))

from turn_start import find_project, latest_motive


def show_current(path):
    """Display the latest project motive."""

    motive_id, motive = latest_motive(path)

    print("ATOM | Current project motive\n")
    print(f"## {motive_id}")
    print(motive)


def show_history(path):
    """Display the complete motive history."""

    print(path.read_text(encoding="utf-8"))


def update_motive(path):
    """Append a new motive version after human confirmation."""

    current_id, current_motive = latest_motive(path)

    print("ATOM | Update project motive\n")
    print(f"Current version: {current_id}\n")
    print(current_motive)

    # Collect revised motive.
    print("\nEnter the complete revised motive:")
    revised_motive = input().strip()

    if not revised_motive:
        raise ValueError("Revised motive cannot be empty.")

    # Record the reason for the change.
    print("\nReason for updating the motive:")
    reason = input().strip()

    if not reason:
        raise ValueError("Reason cannot be empty.")

    # Generate the next sequential version.
    current_number = int(current_id[1:])
    next_id = f"M{current_number + 1:03d}"

    timestamp = datetime.now(timezone.utc).isoformat()

    # Prepare the new version.
    entry = (
        f"## {next_id}\n"
        f"Created: {timestamp}\n"
        f"Supersedes: {current_id}\n"
        f"Reason: {reason}\n\n"
        f"- {revised_motive}\n"
    )

    # Preview before modifying the file.
    print("\nProposed motive version:\n")
    print(entry)

    confirmation = input(
        "Confirm motive update? [y/N]: "
    ).strip().lower()

    if confirmation not in {"y", "yes"}:
        print("ATOM | Motive update cancelled.")
        return

    # Ensure the motive has not changed during confirmation.
    latest_id, latest_content = latest_motive(path)

    if (latest_id, latest_content) != (
        current_id, current_motive
    ):
        raise ValueError(
            "Motive changed during update. Please retry."
        )

    # Append without modifying previous versions.
    with path.open("a", encoding="utf-8") as file:
        file.write("\n\n" + entry)

    print(f"\n[OK] Motive updated: {current_id} -> {next_id}")
    print("Previous motive versions preserved.")
    print("New motive applies from the next user turn.")


def main():
    """ATOM motive CLI entry point."""

    try:
        args = sys.argv[1:]

        if args not in ([], ["history"], ["update"]):
            print("Usage: atom motive [history|update]")
            return 1

        # Detect the project from the current directory.
        root = find_project(Path.cwd())

        if root is None:
            raise ValueError(
                "Current directory is not inside an ATOM project."
            )

        path = root / "MOTIVE.md"

        if not args:
            show_current(path)

        elif args == ["history"]:
            show_history(path)

        elif args == ["update"]:
            update_motive(path)

    except (KeyboardInterrupt, EOFError):
        print("\nATOM | Operation cancelled.")
        return 1

    except Exception as exc:
        print(f"ATOM | {exc}", file=sys.stderr)
        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())
