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
set _tmpdir [file join $map_dir "tests" "_tmp" "test_map_rules_smoke"]
set _test_map [file join $map_dir "TEST.map"]
set _rules_enc [file join $map_dir "rulesmo.enc"]
# Reset the fixture directory once, before either fixture is written: deleting
# it again per fixture would remove files the other fixture already created.
if {![file exists $_test_map] || (![file exists $_rules_enc] && $_crypto_ok)} {
    catch {file delete -force $_tmpdir}
    file mkdir $_tmpdir
}
if {![file exists $_test_map]} {
    set _test_map [file join $_tmpdir "synthetic.map"]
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

# Prefer the real rulesmo.enc. When it is absent (CI, or a checkout without the
# game assets) build an isolated synthetic rules file in tests/_tmp. Never write
# to original_files/ or the project root: --encrypt-originals would then
# overwrite the real, gitignored game assets with test fixtures.
if {![file exists $_rules_enc] && $_crypto_ok} {
    set _rules_ini [file join $_tmpdir "synthetic_smoke_rules.ini"]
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
    set _rules_enc [file join $_tmpdir "synthetic_smoke_rules.enc"]
    set _dll_hash [::Crypto::get_dll_hash]
    set _salt_bin [binary format H* $::Crypto::v2_salt]
    set _rc [::Crypto::dll_encrypt_ini_with_salt $_rules_ini $_rules_enc $_dll_hash $_salt_bin [string length $_salt_bin]]
    if {$_rc != 0} {
        # No fallback to the real asset: it is absent here, and the rules tests
        # must report the fixture failure instead of a missing-asset message.
        puts "ERROR: cannot build synthetic rules fixture (code $_rc)"
        set _rules_enc ""
    }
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
    if {$_rules_enc eq "" || ![file exists $_rules_enc]} {
        error "no usable rules fixture (crypto init or encryption failed)"
    }
    foreach arr {infantry vehicles aircraft buildings warheads projectiles countries} {
        catch {array unset ::Data::$arr}
    }
    set rc [::Rules::load_rules $_rules_enc]
    expr {$rc == 1}
} -result 1

test smoke-load-rules-counts "load_rules populates infantry/vehicles/buildings" -body {
    if {$_rules_enc eq "" || ![file exists $_rules_enc]} {
        error "no usable rules fixture (crypto init or encryption failed)"
    }
    expr {[array size ::Data::infantry] >= 1 && [array size ::Data::vehicles] >= 1 && [array size ::Data::buildings] >= 1}
} -result 1


set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }
