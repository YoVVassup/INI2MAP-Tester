#!/usr/bin/env python3
"""Rotate the maintainer gate token.

Generates a new token, writes it to maintainer.enabled and updates
gate_token_sha256 in cli.tcl in one pass, so the two can never drift.
"""
import hashlib
import re
import secrets
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CLI_TCL = ROOT / "cli.tcl"
MARKER = ROOT / "maintainer.enabled"
CONST_RE = re.compile(rb'variable gate_token_sha256 "([0-9a-fA-F]+)"')


def main():
    data = CLI_TCL.read_bytes()
    matches = CONST_RE.findall(data)
    if len(matches) != 1:
        sys.exit("ERROR: expected one gate_token_sha256 in cli.tcl, found %d" % len(matches))

    token = secrets.token_hex(32)
    digest = hashlib.sha256(token.encode("ascii")).hexdigest()

    # Bytes I/O keeps cli.tcl's LF endings untouched on Windows.
    new_data = CONST_RE.sub(
        b'variable gate_token_sha256 "%b"' % digest.encode("ascii"), data, count=1)
    CLI_TCL.write_bytes(new_data)
    MARKER.write_bytes((token + "\n").encode("ascii"))

    print("Rotated maintainer gate token: %s" % MARKER)


if __name__ == "__main__":
    main()
