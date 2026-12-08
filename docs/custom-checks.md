# Custom checks

INI2MAP Tester lets a mod project ship its own checks without modifying the
core. Drop Tcl files into a `checks_custom/` directory and they run in the
same pipeline as the built-in checks.

## Where to put them

Custom checks are loaded from (in order):

1. `checks_custom/` next to the map being validated (`::Data::path`).
2. `checks_custom/` next to the application (`::app_dir`).

The first existing directory wins; both are scanned if present. Files are
sourced in glob order (`*.tcl`).

## How to write one

A custom check is a Tcl file that registers a procedure via
`::Checks::register_check`. Minimal template:

```tcl
# checks_custom/my_check.tcl
# Game modes: RA2/YR/Ares/Phobos (all modes)

proc ::Checks::validate_my_check {} {
    # Access parsed data:
    #   ::Data::rawmapdata  - map sections (section -> list of "key=value")
    #   ::Data::rulesdata   - rules sections
    #   ::Data::gamemode    - current game mode
    # Helpers: ::Checks::get_cached_property, ::Checks::is_true, ::Logging::warning
    ...
}

::Checks::register_check "validate_my_check"
```

Conventions:

- Name the procedure `validate_<name>` and register it with the same name.
- Guard against missing data with `[info exists ::Data::rulesdata(...)]`.
- Use `::Logging::warning` / `::Logging::error` / `::Logging::notice` for output
  (these respect baseline filtering and JSON mode).
- Keep checks idempotent and side-effect free; do not mutate `::Data::*`.

## Game-mode gating

Gate Ares/Phobos-only logic the same way built-in checks do:

```tcl
if {$::Data::gamemode ni {ares phobos}} { return }
```

## Testing

Custom checks are not covered by the built-in test suite. Test them the same
way built-in checks are tested: create a `tests/test_my_check.tcl` that
sources `checks.tcl` and your file, sets up `::Data::rawmapdata`/`rulesdata`,
and calls `::Checks::run_all` or the procedure directly.

## Notes

- A failing custom check module (syntax error) is reported as a warning and
  skipped; it does not abort validation.
- Custom checks run after `::Checks::build_index`, so the property index is
  available.
- `checks_custom/` is not packaged into the starpack; it lives in the mod
  project directory and is read from disk at runtime.