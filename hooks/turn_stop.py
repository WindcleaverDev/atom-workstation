
"""ATOM: Verify interaction recording before turn completion."""

import fcntl
import json
import re
import sys
from pathlib import Path

from turn_start import find_project
from write_interaction import validate_triplets


def verify_record(pending_file, destination):
    """Verify exactly one matching, structurally valid record."""

    if not pending_file.is_file():
        raise ValueError("Pending interaction record is missing")

    expected = json.loads(
        pending_file.read_text(encoding="utf-8")
    )

    if not destination.is_file():
        raise ValueError("Interaction log is missing")

    matches = []

    # Read under a shared lock.
    with destination.open("r", encoding="utf-8") as log:
        fcntl.flock(log.fileno(), fcntl.LOCK_SH)

        try:
            for line in log:
                if not line.strip():
                    continue

                record = json.loads(line)

                if (
                    record.get("session_id") == expected["session_id"]
                    and record.get("turn_id") == expected["turn_id"]
                ):
                    matches.append(record)

        finally:
            fcntl.flock(log.fileno(), fcntl.LOCK_UN)

    if len(matches) != 1:
        raise ValueError(
            f"Expected one interaction record; found {len(matches)}"
        )

    record = matches[0]

    if set(record) != set(expected):
        raise ValueError("Interaction record schema mismatch")

    # Verify that original metadata has not changed.
    for field, value in expected.items():
        if field != "triplets" and record[field] != value:
            raise ValueError(f"Metadata mismatch: {field}")

    validate_triplets(record["triplets"])


def main():
    payload = json.load(sys.stdin)

    if payload.get("hook_event_name") != "Stop":
        return

    root = find_project(payload["cwd"])

    # Do nothing outside ATOM projects.
    if root is None:
        return

    # Normalize native agent metadata.
    if payload.get("prompt_id"):
        agent = "claude"
        turn_id = payload["prompt_id"]
    elif payload.get("turn_id"):
        agent = "codex"
        turn_id = payload["turn_id"]
    else:
        raise ValueError("Native turn identifier unavailable")

    session_id = payload["session_id"]

    for identifier in (session_id, turn_id):
        if not re.fullmatch(r"[A-Za-z0-9_-]+", identifier):
            raise ValueError("Invalid native identifier")

    pending_file = (
        root / ".atom" / "pending"
        / f"{agent}-{session_id}-{turn_id}.json"
    )

    destination = (
        root / ".atom" / "interactions"
        / f"{agent}.jsonl"
    )

    writer = Path(__file__).resolve().parent / "write_interaction.py"

    try:
        verify_record(pending_file, destination)

    except Exception as exc:

        # Avoid an infinite Stop-hook correction loop.
        if payload.get("stop_hook_active", False):
            print(json.dumps({
                "systemMessage": (
                    f"ATOM: Interaction recording failed: {exc}. "
                    "Pending record retained if available."
                )
            }))
            return

        # Give the agent one opportunity to correct the failure.
        print(json.dumps({
            "decision": "block",
            "reason": (
                f"ATOM interaction validation failed: {exc}. "
                "Complete the interaction recording before stopping. "
                "Supply the semantic triplet array as JSON through "
                "standard input to the following command: "
                f"python3 '{writer}' '{pending_file}'. "
                "Do not modify the pending metadata or existing logs."
            )
        }))
        return

    # Recording is valid. Remove temporary metadata.
    pending_file.unlink()

    # Empty output permits normal completion.


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        print(f"ATOM stop hook: {exc}", file=sys.stderr)
        sys.exit(1)
