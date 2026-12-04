# Git history cleanup and salt rotation (one-time, manual)

> **STATUS:** Executed on 2026-12-03 (commit `cd78f1a`, history rewritten,
> salts rotated, `.enc` re-encrypted, force-pushed). The steps below are kept
> as the audit trail / reference for any future rotation.
>
> **WARNING:** these steps rewrite published history and invalidate every
> previously shipped `.enc` file. Run them only with explicit authorization.

## 1. Audit for leaked secrets

```bat
git log --all -p | grep -iE "salt|key|password" | head
```

Inspect commits `08a4bf1` .. `089f1e3` (V1 crypto era) for embedded salts/keys.

## 2. Rewrite history (filter-repo)

```bash
# Requires git-filter-repo installed
git filter-repo --invert-paths --path original_files --path MAINTAINER.md --path maintainer.enabled
# Remove any file containing a known salt value:
git filter-repo --replace-text <(printf 'OLD_SALT==>***REMOVED***\n')
```

Force-push (only after team coordination):

```bash
git push --force --all
git push --force --tags
```

## 3. Rotate salts

> **One salt value, three scope carriers.** There is a single 64-hex salt shared
> across all three scopes (momt / ra2mt / ra2yrmt). `encrypt_originals_batch`
> encrypts every file under `original_files/` with that one salt, and the app
> resolves it per scope only for registry/carrier isolation. Do **not** generate
> a different salt per scope — that would break decryption (the last run's salt
> would win for all `.enc` files). "For every scope" below means: generate one
> carrier per scope, all bound to the *same* salt value.

For every scope (momt, ra2mt, ra2yrmt), using the **same** `INI2MAP_SALT`:

```bat
set INI2MAP_SALT=<one 64-hex salt, shared by all scopes>
tclsh crypto_utils.tcl --make-carrier --scope <scope> --carrier-out settings.local.cfg
tclsh crypto_utils.tcl --encrypt-originals --force
```

`--encrypt-originals` reads `original_files/` and writes the `.enc` files to the
project root. `--src <dir>` selects a different source tree (default
`./original_files/`), and `--out <dir>` writes the output elsewhere:

```bat
tclsh crypto_utils.tcl --encrypt-originals --src <dir> --out <dir> --force
```

Distribute the new `settings.local.cfg` carriers to users; old `.enc` files must
be re-encrypted and re-shipped.

## 4. Verify

```bat
tclsh crypto_utils.tcl --check-salt --scope momt
tclsh crypto_utils.tcl --check-salt --scope ra2mt
tclsh crypto_utils.tcl --check-salt --scope ra2yrmt
```

All three must print `Salt OK` and exit 0.

## 5. Automated hygiene checks

Run the secrets hygiene checker to ensure no secrets are leaked:

```bat
python tools/check_secrets.py
```

This checks:
- `.gitignore` completeness (all sensitive patterns present)
- No sensitive files tracked by git (`*.enc`, `settings.local*.cfg`, `original_files/`, etc.)
- No known leaked secret values in tracked files or git history
- No high-entropy 64-hex strings in non-test source files

For CI, the tool runs automatically (see `.github/workflows/ci.yml`).
For local development, install the pre-commit hook:

```bat
cp tools/pre-commit-secrets.sh .git/hooks/pre-commit
chmod +x .git/hooks/pre-commit
```

The hook runs `check_secrets.py --tracked` and `check_boxes.py` before each commit.
