"""CI Gate: Enforce zero-downtime migration safety (lock_timeout on schema-altering DDL)."""
from __future__ import annotations

import re
import sys
from pathlib import Path

MIGRATION_DIR = Path("database/postgres")
DANGEROUS_PATTERN = re.compile(r"\bALTER\s+TABLE\b.*\b(ADD\s+COLUMN|DROP\s+COLUMN|ALTER\s+COLUMN)\b", re.IGNORECASE)
LOCK_TIMEOUT_PATTERN = re.compile(r"\bSET\s+(LOCAL\s+)?lock_timeout\b", re.IGNORECASE)


def main() -> None:
    failures: list[str] = []
    for sql_file in sorted(MIGRATION_DIR.glob("*.sql")):
        content = sql_file.read_text(encoding="utf-8")
        if DANGEROUS_PATTERN.search(content) and not LOCK_TIMEOUT_PATTERN.search(content):
            failures.append(f"{sql_file}: contains ALTER TABLE column DDL without SET lock_timeout guard")

    if failures:
        print("MIGRATION SAFETY GATE FAILED:")
        for err in failures:
            print(f"  - {err}")
        sys.exit(1)

    print(f"MIGRATION SAFETY GATE PASSED ({len(list(MIGRATION_DIR.glob('*.sql')))} SQL files checked).")


if __name__ == "__main__":
    main()
