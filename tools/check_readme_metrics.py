#!/usr/bin/env python3
"""Verify README badge/file/test counts match the actual test suite.

Runs ``tests/run_all.tcl``, parses its summary, then checks that every
README (en/ru/zh) reports the same numbers in its badges, tree entries and
test-suite box. Exits non-zero on any mismatch or test failure.
"""

import glob
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
READMES = ["README.md", "README.ru.md", "README.zh.md"]


def find_tclsh():
    for cand in ("tclsh", "tclsh86"):
        try:
            subprocess.run([cand, "--version"], capture_output=True, timeout=10)
            return cand
        except (FileNotFoundError, subprocess.TimeoutExpired):
            pass
    base = os.path.join(ROOT, "tools", "base.exe")
    if os.path.exists(base):
        return base
    raise SystemExit("tclsh not found")


def run_suite(tclsh):
    proc = subprocess.run(
        [tclsh, os.path.join(ROOT, "tests", "run_all.tcl")],
        cwd=ROOT, capture_output=True, text=True,
    )
    out = proc.stdout + ("\n" + proc.stderr if proc.stderr else "")
    sys.stdout.write(out)
    sys.stdout.flush()
    m_files = re.search(r"Files:\s+(\d+)\s+ok,\s+(\d+)\s+failed\s+\((\d+)\s+total\)", out)
    m_tests = re.search(r"Tests:\s+(\d+)\s+total,\s+(\d+)\s+passed,\s+(\d+)\s+skipped,\s+(\d+)\s+failed", out)
    if not m_files or not m_tests:
        print("ERROR: could not parse run_all.tcl summary", file=sys.stderr)
        sys.exit(1)
    files_total = int(m_files.group(3))
    tests_total = int(m_tests.group(1))
    tests_failed = int(m_tests.group(4))
    files_failed = int(m_files.group(2))
    return files_total, tests_total, files_failed, tests_failed, proc.returncode


def actual_checks():
    return len(glob.glob(os.path.join(ROOT, "checks", "*.tcl"))) - 1  # minus loader


def extract_ints(text, pattern):
    m = re.search(pattern, text)
    if not m:
        return None
    return [int(g) for g in m.groups()]


def check_readme(path, checks_n, tests_n, files_n):
    full = os.path.join(ROOT, path)
    with open(full, encoding="utf-8") as f:
        text = f.read()
    errors = []

    # Badge: Checks-NN modules
    vals = extract_ints(text, r"Checks-(\d+)%20modules")
    if vals is None or vals[0] != checks_n:
        errors.append(f"badge Checks: {vals} != {checks_n}")

    # Badge: Tests-NN tests
    vals = extract_ints(text, r"Tests-(\d+)%20tests")
    if vals is None or vals[0] != tests_n:
        errors.append(f"badge Tests: {vals} != {tests_n}")

    # Tree: checks modules count  (e.g. "126 files: 125 modules + loader")
    vals = extract_ints(text, r"modules \+ loader\)")
    # fallback: any "N modules + loader"
    if vals is None:
        vals = extract_ints(text, r"(\d+)\s+modules \+ loader")
    # The pattern above captures only modules; check it
    m = re.search(r"(\d+)\s+(?:files|файлов|个文件)?:?\s*(\d+)\s+modules \+ loader", text)
    # looser: find "N modules + loader"
    m2 = re.search(r"(\d+)\s+\S+\s*\+\s*(?:загрузчик|加载器|loader)", text)
    if m2:
        if int(m2.group(1)) != checks_n:
            errors.append(f"checks tree modules: {m2.group(1)} != {checks_n}")
    else:
        errors.append("checks tree modules not found")

    # Tree: test files count  (e.g. "Test files (148 files, 1267 tests)")
    # EN
    m = re.search(r"Test files \((\d+) files?, (\d+) tests\)", text)
    if m:
        if int(m.group(1)) != files_n or int(m.group(2)) != tests_n:
            errors.append(f"tree tests (en): {m.group(1)}/{m.group(2)} != {files_n}/{tests_n}")
    # RU
    m = re.search(r"Тестовые файлы \((\d+) файлов?, (\d+) тестов\)", text)
    if m:
        if int(m.group(1)) != files_n or int(m.group(2)) != tests_n:
            errors.append(f"tree tests (ru): {m.group(1)}/{m.group(2)} != {files_n}/{tests_n}")
    # ZH
    m = re.search(r"测试文件（(\d+) 个文件，(\d+) 个测试）", text)
    if m:
        if int(m.group(1)) != files_n or int(m.group(2)) != tests_n:
            errors.append(f"tree tests (zh): {m.group(1)}/{m.group(2)} != {files_n}/{tests_n}")

    # Test suite box: EN "TEST SUITE: 1267 tests across 148 test files"
    m = re.search(r"TEST SUITE:\s*(\d+)\s+tests across (\d+)\s+test files", text)
    if m:
        if int(m.group(1)) != tests_n or int(m.group(2)) != files_n:
            errors.append(f"suite box (en): {m.group(1)}/{m.group(2)} != {tests_n}/{files_n}")
    # RU
    m = re.search(r"ТЕСТОВЫЙ НАБОР:\s*(\d+)\s+тестов в (\d+)\s+тестовых файлах", text)
    if m:
        if int(m.group(1)) != tests_n or int(m.group(2)) != files_n:
            errors.append(f"suite box (ru): {m.group(1)}/{m.group(2)} != {tests_n}/{files_n}")
    # ZH
    m = re.search(r"测试套件：(\d+) 个测试文件，共 (\d+) 项测试", text)
    if m:
        if int(m.group(1)) != files_n or int(m.group(2)) != tests_n:
            errors.append(f"suite box (zh): {m.group(1)}/{m.group(2)} != {files_n}/{tests_n}")

    # Pass line: "1267 of 1267 pass" / "Проходят 1267 из 1267" / "1267 项中通过 1267 项"
    m = re.search(r"(\d+)\s+of\s+(\d+)\s+pass", text)
    if m:
        if int(m.group(1)) != tests_n or int(m.group(2)) != tests_n:
            errors.append(f"pass line (en): {m.group(1)}/{m.group(2)} != {tests_n}")
    m = re.search(r"Проходят\s+(\d+)\s+из\s+(\d+)", text)
    if m:
        if int(m.group(1)) != tests_n or int(m.group(2)) != tests_n:
            errors.append(f"pass line (ru): {m.group(1)}/{m.group(2)} != {tests_n}")
    m = re.search(r"(\d+)\s+项中通过\s+(\d+)\s+项", text)
    if m:
        if int(m.group(1)) != tests_n or int(m.group(2)) != tests_n:
            errors.append(f"pass line (zh): {m.group(1)}/{m.group(2)} != {tests_n}")

    return errors


def main():
    tclsh = find_tclsh()
    files_n, tests_n, files_failed, tests_failed, rc = run_suite(tclsh)
    checks_n = actual_checks()

    print()
    print(f"Actual: checks={checks_n} test_files={files_n} tests={tests_n} "
          f"(files_failed={files_failed}, tests_failed={tests_failed})")

    all_errors = []
    for r in READMES:
        errs = check_readme(r, checks_n, tests_n, files_n)
        if errs:
            print(f"\n{r}:")
            for e in errs:
                print(f"  - {e}")
            all_errors.extend(f"{r}: {e}" for e in errs)

    if tests_failed or files_failed or rc != 0:
        all_errors.append(f"test suite not green: files_failed={files_failed}, tests_failed={tests_failed}, rc={rc}")

    if all_errors:
        print(f"\nFAILED: {len(all_errors)} issue(s)")
        sys.exit(1)
    print("\nAll README metrics match the test suite.")


if __name__ == "__main__":
    main()
