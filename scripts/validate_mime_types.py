#!/usr/bin/env python3
"""Validate the generated mime-types.tf map without network access."""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MIME_TYPES_FILE = ROOT / "mime-types.tf"

KEY_PATTERN = re.compile(r"^[a-z0-9][a-z0-9+_-]*$")
VALUE_PATTERN = re.compile(r"^[a-z0-9!#$&^_.+-]+/[a-z0-9!#$&^_.+-]+$")
ENTRY_PATTERN = re.compile(r'^\s*"([^"]+)"\s*=\s*"([^"]*)"\s*$')

EXPECTED_OVERRIDES = {
    "ico": "image/vnd.microsoft.icon",
    "js": "text/javascript",
    "ts": "text/typescript",
    "woff": "font/woff",
    "woff2": "font/woff2",
    "xml": "application/xml",
    "yaml": "application/yaml",
    "yml": "application/yaml",
}


def main() -> int:
    text = MIME_TYPES_FILE.read_text(encoding="utf-8")
    entries: list[tuple[str, str]] = []
    errors: list[str] = []

    lines = text.splitlines()
    if not lines or "mime-db v" not in lines[0]:
        errors.append("missing generated-from-mime-db header")

    for line in lines:
        match = ENTRY_PATTERN.match(line)
        if match:
            entries.append((match.group(1), match.group(2)))

    if not entries:
        errors.append("no MIME entries found")

    seen: set[str] = set()
    previous_key: str | None = None
    for key, value in entries:
        if key in seen:
            errors.append(f"duplicate key: {key}")
        seen.add(key)

        if not KEY_PATTERN.fullmatch(key):
            errors.append(f"invalid extension key: {key}")
        if not VALUE_PATTERN.fullmatch(value):
            errors.append(f"invalid MIME value for {key}: {value}")

        if previous_key is not None and key < previous_key:
            errors.append(f"keys are not sorted: {key} after {previous_key}")
        previous_key = key

    resolved = dict(entries)
    for key, expected in EXPECTED_OVERRIDES.items():
        if resolved.get(key) != expected:
            errors.append(
                f"expected {key} = {expected}, got {resolved.get(key)!r}"
            )

    if errors:
        for error in errors:
            print(f"error: {error}", file=sys.stderr)
        return 1

    print(f"Validated {len(entries)} MIME type mappings.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
