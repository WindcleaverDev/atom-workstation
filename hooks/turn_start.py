
"""ATOM: Start-of-turn context injection."""

import json
import re
import shlex
import sys
from pathlib import Path
from datetime import datetime, timezone


def find_project(cwd):
    """Locate the nearest ATOM project root."""
    path = Path(cwd).resolve()

    for candidate in (path, *path.parents):
        if (
            (candidate / ".atom").is_dir()
            and (candidate / "MOTIVE.md").is_file()
        ):
            return candidate

    return None


def latest_motive(path):
    """Extract the latest version from MOTIVE.md."""
    content = path.read_text(encoding="utf-8")

    matches = list(
        re.finditer(r"^## (M\d+)\s*$", content, re.MULTILINE)
    )

    if not matches:
        raise ValueError("No versioned motive found in MOTIVE.md")

    latest = matches[-1]

    return latest.group(1), content[latest.end():].strip()


def main():
    payload = json.load(sys.stdin)

    if payload.get("hook_event_name") != "UserPromptSubmit":
        return

    # Outside ATOM projects, do nothing.
    root = find_project(payload["cwd"])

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

    # Validate identifiers before using them in filenames.
    for identifier in (session_id, turn_id):
        if not re.fullmatch(r"[A-Za-z0-9_-]+", identifier):
            raise ValueError("Invalid native identifier")

    # Read the latest project motive.
    motive_id, motive = latest_motive(root / "MOTIVE.md")

    # Prepare project-local storage.
    interactions = root / ".atom" / "interactions"
    pending = root / ".atom" / "pending"

    interactions.mkdir(parents=True, exist_ok=True)
    pending.mkdir(parents=True, exist_ok=True)

    # Prepare immutable turn metadata.
    record = {
        "turn_id": turn_id,
        "session_id": session_id,
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "agent": agent,
        "motive_id": motive_id,
        "transcript_path": payload.get("transcript_path"),
        "triplets": [],
    }

    pending_file = pending / f"{agent}-{session_id}-{turn_id}.json"

    # Preserve the original metadata if the hook is invoked again.
    try:
        with pending_file.open("x", encoding="utf-8") as file:
            json.dump(record, file, ensure_ascii=False)
    except FileExistsError:
        record = json.loads(
            pending_file.read_text(encoding="utf-8")
        )

    # Locate the deterministic interaction writer.
    writer = Path(__file__).resolve().parent / "write_interaction.py"

    command = (
        f"python3 {shlex.quote(str(writer))} "
        f"{shlex.quote(str(pending_file))}"
    )

    # Inject motive and interaction recording instructions.
    context = f"""
# ATOM - Latest Project Motive

{motive_id}

{motive}

# ATOM - Interaction Recording

Consider the project motive when interpreting the user's
intent and executing the task.

Before completing this user turn, record meaningful
information from the interaction as semantic triplets.

Each triplet must contain three non-empty strings:
[subject, predicate, object].

Recording requirements:

- Capture relevant user intent, questions and requests.
- Capture decisions, rationale and constraints.
- Capture meaningful actions and their outcomes.
- Capture evidence, findings and unresolved issues.
- Distinguish observed facts from assumptions, proposals
  and unverified claims.
- Preserve repeated requests, questions, decisions and
  actions, even if previously recorded.
- Preserve meaningful deviations from the original intent.
- Do not invent information or infer unstated motives.
- Do not record credentials, secrets or sensitive raw data.
- Keep triplets concise without losing meaningful context.
- An empty triplet array is acceptable when there is
  nothing meaningful to capture.

After completing the substantive work for this turn,
supply the triplet array as valid JSON through standard
input to this command:

{command}

The writer handles metadata, validation, duplicate
prevention and persistence.

Do not edit the pending metadata or interaction logs
directly.

Record once per user turn, not once per tool call.
Do not include the routine recording operation itself
as a substantive interaction event.
""".strip()

    print(json.dumps({
        "hookSpecificOutput": {
            "hookEventName": "UserPromptSubmit",
            "additionalContext": context,
        }
    }))


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        print(f"ATOM start hook: {exc}", file=sys.stderr)
        sys.exit(1)
