#!/usr/bin/env python3
"""Install the pre-commit hook for secrets hygiene."""
import shutil
import stat
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "tools" / "pre-commit-secrets.sh"
DST = ROOT / ".git" / "hooks" / "pre-commit"


def main():
    if not SRC.is_file():
        print(f"ERROR: source hook not found: {SRC}", file=sys.stderr)
        return 1
    if not (ROOT / ".git").is_dir():
        print("ERROR: not a git repository", file=sys.stderr)
        return 1
    DST.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(SRC, DST)
    if sys.platform != "win32":
        DST.chmod(DST.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
    print(f"Installed pre-commit hook: {DST}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
