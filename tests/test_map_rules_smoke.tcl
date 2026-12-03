#----------------------------------------------------------------------------------------------------------
# test_map_rules_smoke.tcl - Smoke tests for map_parser and rules_parser
# on TEST.map (and rulesmo.enc), asserting no crash and sane counts.
#----------------------------------------------------------------------------------------------------------

package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
set map_dir $script_dir

# ------------------------------------------------------------------
# Source required modules
# ------------------------------------------------------------------
source [file join $map_dir "constants.tcl"]
source [file join $map_dir "data.tcl"]
source [file join $map_dir "logging.tcl"]
source [file join $map_dir "utils.tcl"]
namespace eval ::MapParser {}
namespace eval ::Rules {}
source [file join $map_dir "map_parser" "core.tcl"]
# Install logging sink used by ::Logging::*
if {![info exists ::Data::maperr]} { set ::Data::maperr {} }
set ::Data::logproc ::Logging::logputs_impl
source [file join $map_dir "map_parser" "load_map.tcl"]
source [file join $map_dir "rules_parser" "core.tcl"]
source [file join $map_dir "rules_parser" "load_rules.tcl"]

# ------------------------------------------------------------------
# Crypto init (needed for decrypting .enc rules)
# ------------------------------------------------------------------
lappend auto_path [file join $map_dir "others" "ffidl"] [file join $map_dir "others" "sha256"]
package require Ffidl
package require sha256
set ::app_dir $map_dir
if {![info exists ::crypto_dll_expected_hash]} {
    set ::crypto_dll_expected_hash [string tolower [::sha2::sha256 -hex [read [open [file join $map_dir "CryptoVisionLib_xp.dll"] rb]]]]
}
source [file join $map_dir "crypto.tcl"]

# Resolve operational salt (env > registry > settings.cfg > fallback).
set ::Crypto::v2_salt ""
catch {source [file join $map_dir "salt.tcl"]}
if {[llength [info procs ::Salt::resolve_from_cfg]]} {
    catch {set ::Crypto::v2_salt [::Salt::resolve_from_cfg [file join $map_dir "settings.cfg"]]}
}
if {$::Crypto::v2_salt eq "" && [info exists ::env(INI2MAP_SALT)] && [string trim $::env(INI2MAP_SALT)] ne ""} {
    set ::Crypto::v2_salt [string trim $::env(INI2MAP_SALT)]
}
if {$::Crypto::v2_salt eq ""} {
    set ::Crypto::v2_salt "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
}
set _crypto_ok [::Crypto::init]

# Prefer the real TEST.map; fall back to a synthetic map so CI (which does
# not ship the copyrighted TEST.map) still exercises load_map.
set _test_map [file join $map_dir "TEST.map"]
if {![file exists $_test_map]} {
    set _test_map [file join $map_dir "tests" "_tmp" "synthetic.map"]
    file mkdir [file join $map_dir "tests" "_tmp"]
    if {![file exists $_test_map]} {
        set fh [open $_test_map w]
        puts $fh "\[Map\]"
        puts $fh "Size=0,0,50,50"
        puts $fh ""
        puts $fh "\[Basic\]"
        puts $fh "Name=Synthetic"
        puts $fh ""
        puts $fh "\[CellTags\]"
        puts $fh "0=Tag"
        close $fh
    }
}

# Ensure rulesmo.enc exists: generate a synthetic one if missing (no overwrite of real files).
set _rules_enc [file join $map_dir "rulesmo.enc"]
set _rules_ini [file join $map_dir "original_files" "Mental Omega" "rulesmo.ini"]
if {![file exists $_rules_enc] && $_crypto_ok} {
    file mkdir [file join $map_dir "original_files" "Mental Omega"]
    if {![file exists $_rules_ini]} {
        set fh [open $_rules_ini w]
        puts $fh "\[InfantryTypes\]"
        puts $fh "0=E1"
        puts $fh "1=ADOG"
        puts $fh ""
        puts $fh "\[VehicleTypes\]"
        puts $fh "0=HTNK"
        puts $fh "1=MTNK"
        puts $fh ""
        puts $fh "\[BuildingTypes\]"
        puts $fh "0=FACT"
        puts $fh "1=POWR"
        puts $fh ""
        puts $fh "\[Warheads\]"
        puts $fh "0=SA"
        puts $fh ""
        puts $fh "\[Projectiles\]"
        puts $fh "0=Invisible"
        puts $fh ""
        puts $fh "\[General\]"
        puts $fh "Name=Synthetic"
        close $fh
    }
    set _tclsh [info nameofexecutable]
    catch { exec $_tclsh [file join $map_dir "crypto_utils.tcl"] --encrypt-originals --salt $::Crypto::v2_salt 2>@1 }
}

# ------------------------------------------------------------------
# Smoke: load_map on TEST.map
# ------------------------------------------------------------------
test smoke-load-map "load_map_file does not crash" -body {
    catch {array unset ::Data::rawmapdata}
    ::MapParser::load_map_file $_test_map
    expr {[array size ::Data::rawmapdata] > 0}
} -result 1

test smoke-load-map-sections "rawmapdata has sections" -body {
    expr {[llength [array names ::Data::rawmapdata]] >= 1}
} -result 1

# ------------------------------------------------------------------
# Smoke: load_rules on rulesmo.enc
# ------------------------------------------------------------------
test smoke-load-rules "load_rules on rulesmo.enc does not crash" -body {
    if {![file exists $_rules_enc]} { error "SKIP: no rulesmo.enc" }
    foreach arr {infantry vehicles aircraft buildings warheads projectiles countries} {
        catch {array unset ::Data::$arr}
    }
    set rc [::Rules::load_rules $_rules_enc]
    expr {$rc == 1}
} -result 1

test smoke-load-rules-counts "load_rules populates infantry/vehicles/buildings" -body {
    if {![file exists $_rules_enc]} { error "SKIP: no rulesmo.enc" }
    expr {[array size ::Data::infantry] >= 1 && [array size ::Data::vehicles] >= 1 && [array size ::Data::buildings] >= 1}
} -result 1

# ------------------------------------------------------------------
# Smoke: other map_parser modules source without error
# ------------------------------------------------------------------
foreach mod {basic_map houses_countries structures_units_infantry aitriggers team_script_taskforce_triggers celltags_house_data typedecl_units typedecl_others} {
    test "smoke-source-map-$mod" "source map_parser/$mod.tcl" -body {
        source [file join $map_dir "map_parser" "$mod.tcl"]
        expr {1}
    } -result 1
}

# ------------------------------------------------------------------
# Smoke: other rules_parser modules source without error
# ------------------------------------------------------------------
foreach mod {load_ai load_art load_eva load_sound load_theme collect_used_sounds} {
    test "smoke-source-rules-$mod" "source rules_parser/$mod.tcl" -body {
        source [file join $map_dir "rules_parser" "$mod.tcl"]
        expr {1}
    } -result 1
}

cleanupTests