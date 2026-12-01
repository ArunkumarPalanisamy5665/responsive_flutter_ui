"""Writes transactions in the format the existing Dart CLI already reads.

The refinement loop produces a file the user may want to keep, and keeping it
must go through the same safety net as every other write this toolkit makes:
a verbatim snapshot of whatever was there before, recorded in the same
manifest, revertible by the same command.

Rather than build a second history, this writes the exact on-disk layout that
`cli/lib/src/snapshot_store.dart` defines, so

    dart run magic_adaptive_ui_cli:history
    dart run magic_adaptive_ui_cli:revert <id>

see and undo a refinement exactly as they see and undo an AST upgrade. The
schema is mirrored, not re-invented; if it changes on the Dart side this will
need to follow.
"""

from __future__ import annotations

import datetime
import hashlib
import json
import os


def _sha256(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def _new_id() -> str:
    stamp = datetime.datetime.now().isoformat().replace(":", "-").replace(".", "-")
    return f"txn_{stamp}"


def commit(project_root: str, new_content: dict, screens, reference=None,
           validation=None) -> dict:
    """Snapshot, write, and record. `new_content` maps relative path -> text.

    Originals are flushed to the snapshot directory before any target file is
    touched, so an interruption leaves a complete set of originals rather than
    a half-applied change.
    """
    root = os.path.join(project_root, ".magic_adaptive")
    txn_id = _new_id()
    snap_dir = os.path.join(root, "snapshots", txn_id)
    os.makedirs(snap_dir, exist_ok=True)

    records = []
    for rel, content in new_content.items():
        abs_path = os.path.join(project_root, rel)
        original = ""
        if os.path.exists(abs_path):
            with open(abs_path, "r") as fh:
                original = fh.read()
        snap_rel = os.path.join("snapshots", txn_id, rel.replace("/", "__"))
        snap_abs = os.path.join(root, snap_rel)
        os.makedirs(os.path.dirname(snap_abs), exist_ok=True)
        with open(snap_abs, "w") as fh:
            fh.write(original)
        records.append({
            "path": rel,
            "hashBefore": _sha256(original),
            "hashAfter": _sha256(content),
            "snapshot": snap_rel,
        })

    for rel, content in new_content.items():
        abs_path = os.path.join(project_root, rel)
        os.makedirs(os.path.dirname(abs_path), exist_ok=True)
        with open(abs_path, "w") as fh:
            fh.write(content)

    txn = {
        "id": txn_id,
        "timestamp": datetime.datetime.now().isoformat(),
        "screens": list(screens),
        "reference": reference,
        "files": records,
        "validation": validation or {},
    }

    manifest_path = os.path.join(root, "manifest.json")
    manifest = []
    if os.path.exists(manifest_path):
        try:
            with open(manifest_path, "r") as fh:
                manifest = json.load(fh)
        except (json.JSONDecodeError, OSError):
            manifest = []
    manifest.append(txn)
    with open(manifest_path, "w") as fh:
        json.dump(manifest, fh, indent=2)
    return txn


def unified_diff(before: str, after: str, path: str, context: int = 3) -> str:
    """A preview of what applying would change."""
    import difflib
    lines = list(difflib.unified_diff(
        before.splitlines(keepends=True),
        after.splitlines(keepends=True),
        fromfile=f"a/{path}", tofile=f"b/{path}", n=context,
    ))
    return "".join(lines) if lines else "(no change)\n"
