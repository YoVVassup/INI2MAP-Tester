# Git history cleanup and salt rotation (one-time, manual)

> **WARNING:** these steps rewrite published history and invalidate every
> previously shipped `.enc` file. Run them only with explicit authorization and
> coordinate with all users. They are NOT executed by any build step.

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

For every scope (momt, ra2mt, ra2yrmt):

```bat
set INI2MAP_SALT=<new 64-hex salt>
tclsh crypto_utils.tcl --make-carrier --scope <scope> --carrier-out settings.local.cfg
tclsh crypto_utils.tcl --encrypt-originals --force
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
