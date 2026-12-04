#!/usr/bin/env bash
# Pre-commit hook: secrets hygiene check for INI2MAP Tester.
# Install: cp tools/pre-commit-secrets.sh .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit
# Or: python tools/install_hooks.py
set -e
cd "$(git rev-parse --show-toplevel)"
python tools/check_secrets.py --tracked
python tools/check_boxes.py