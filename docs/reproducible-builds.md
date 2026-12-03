# Reproducible builds of native binaries

The native binaries shipped in the repository are built from `third_party/*/build_xp.bat`
using MinGW targeting Windows XP (32-bit). To rebuild them from source:

## Prerequisites

- MinGW-w64 (32-bit, i686) on PATH (`gcc`, `g++`, `windres`).
- `cmd.exe` (the build scripts are Windows batch files).

## Build each subproject

```bat
cd third_party\CryptoVisionLib
build_xp.bat

cd ..\ffidl
build_xp.bat

cd ..\json_report
build_xp.bat

cd ..\patch_key
build_xp.bat
```

Each `build_xp.bat` compiles the C/C++ sources into the corresponding binary
(`CryptoVisionLib_xp.dll`, `ffidl_xp.dll`, `json_report.exe`, `patch_key/PatchDll.exe`)
and writes it in place. Copy the rebuilt binaries into the project root (and
`Build/`) afterwards, or point `build.bat` at them.

## Tag reference

Regenerate the tag whitelists before a build:

```bat
powershell -File third_party\tag_reference\generate_tags.ps1
```

`build.bat` runs this automatically when `tag_reference.xlsx` is present.

## Verification

After rebuilding, verify the DLL hash matches `settings.cfg`:

```bat
tclsh crypto_utils.tcl --check-salt --scope momt
```

And re-encrypt assets if the DLL hash changed (see `docs/salt-rotation.md`).
