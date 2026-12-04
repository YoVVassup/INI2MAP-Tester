#!/usr/bin/env python3
"""Secrets hygiene checker for INI2MAP Tester.

Exit code 0 = clean, 1 = findings.

Usage:
    python tools/check_secrets.py            # full check (tracked + history)
    python tools/check_secrets.py --tracked  # tracked files only (fast)
    python tools/check_secrets.py --history  # git history only
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

REQUIRED_GITIGNORE = [
    "original_files/", "*.enc", "settings.local.cfg", "settings.local.*.cfg",
    "MAINTAINER.md", "maintainer.enabled", "decrypt_helper.tcl",
]

# Split into parts so the full value never appears as a literal in source.
_LEAKED_PARTS = ("06b37082aabbccddeeff001122334455", "667788990011223344556677ffbf12")
KNOWN_LEAKED = ["".join(_LEAKED_PARTS)]  # old V2 salt

PLACEHOLDER_HEX = {
    "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
    "0000000000000000000000000000000000000000000000000000000000000000",
    "1111222233334444555566667777888899990000aaaabbbbccccddddeeeeffff",
    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
}

HEX64_RE = re.compile(r"[0-9a-fA-F]{64}")


def git(*args):
    return subprocess.run(
        ["git", *args], cwd=ROOT, capture_output=True, text=True, errors="replace"
    )


def tracked_files():
    return [p for p in git("ls-files").stdout.splitlines() if p.strip()]


def check_gitignore():
    gi = (ROOT / ".gitignore").read_text(encoding="utf-8", errors="replace") if (ROOT / ".gitignore").exists() else ""
    return [f".gitignore missing required entry: {p}" for p in REQUIRED_GITIGNORE if p not in gi]


def check_tracked_sensitive():
    findings = []
    for f in tracked_files():
        lower = f.lower().replace("\\", "/")
        if lower.endswith(".enc") or lower == "settings.local.cfg" or lower.startswith("settings.local.") \
                or lower.startswith("original_files/") or lower in ("maintainer.md", "maintainer.enabled", "decrypt_helper.tcl"):
            findings.append(f"Sensitive file tracked: {f}")
    return findings


def check_known_leaked_tracked():
    findings = []
    for f in tracked_files():
        # The checker itself stores the known leaked values for detection.
        if f == "tools/check_secrets.py":
            continue
        path = ROOT / f
        if not path.is_file():
            continue
        try:
            text = path.read_bytes().decode("utf-8", errors="replace")
        except OSError:
            continue
        for secret in KNOWN_LEAKED:
            if secret.lower() in text.lower():
                findings.append(f"Known leaked secret in tracked file: {f}")
    return findings


def allowlisted_hex():
    allowed = set(PLACEHOLDER_HEX)
    for cfg in ROOT.glob("settings*.cfg"):
        text = cfg.read_text(encoding="utf-8", errors="replace")
        for m in re.finditer(r'crypto_dll_expected_hash\s+"?([0-9a-fA-F]{64})"?', text):
            allowed.add(m.group(1).lower())
    cli = ROOT / "cli.tcl"
    if cli.exists():
        text = cli.read_text(encoding="utf-8", errors="replace")
        for m in re.finditer(r'gate_token_sha256\s+"([0-9a-fA-F]{64})"', text):
            allowed.add(m.group(1).lower())
    return allowed


def check_high_entropy_tracked():
    findings = []
    allowed = allowlisted_hex()
    for f in tracked_files():
        path = ROOT / f
        if not path.is_file() or f.startswith("tests/"):
            continue
        try:
            data = path.read_bytes()
        except OSError:
            continue
        if b"\x00" in data[:8192]:
            continue
        text = data.decode("utf-8", errors="replace")
        for m in HEX64_RE.finditer(text):
            val = m.group(0).lower()
            if val not in allowed:
                findings.append(f"Potential secret (64-hex) in {f}: {val[:16]}...")
    return findings


def check_known_leaked_history():
    findings = []
    for secret in KNOWN_LEAKED:
        # Exclude the checker itself: it legitimately stores the value for
        # detection. Only flag commits where it leaked into other files.
        r = git("log", "--all", "--oneline", "-S", secret, "--", ".", ":(exclude)tools/check_secrets.py")
        commits = [l for l in r.stdout.splitlines() if l.strip()]
        if commits:
            findings.append(
                f"Known leaked secret {secret[:16]}... found in git history "
                f"({len(commits)} commit(s)): {commits[0]}"
            )
    return findings


def main():
    parser = argparse.ArgumentParser(description="Secrets hygiene checker")
    parser.add_argument("--tracked", action="store_true", help="Check tracked files only")
    parser.add_argument("--history", action="store_true", help="Check git history only")
    args = parser.parse_args()

    do_tracked = not args.history or args.tracked
    do_history = not args.tracked or args.history

    findings = []
    if do_tracked:
        findings += check_gitignore()
        findings += check_tracked_sensitive()
        findings += check_known_leaked_tracked()
        findings += check_high_entropy_tracked()
    if do_history:
        findings += check_known_leaked_history()

    if findings:
        print("SECRETS HYGIENE: FAIL (%d finding(s))" % len(findings))
        for f in findings:
            print("  - " + f)
        sys.exit(1)

    scope = "tracked" if (do_tracked and not do_history) else ("history" if (do_history and not do_tracked) else "full")
    print("SECRETS HYGIENE: OK (%s)" % scope)
    sys.exit(0)


if __name__ == "__main__":
    main()