# Shared full-pipeline harness for the golden snapshot test.
# Uses a committed-friendly synthetic map + synthetic rules so it runs in CI
# (where the copyrighted TEST.map and *.enc files are absent) with 0 skips.

set script_dir [file dirname [file dirname [info script]]]
set map_dir $script_dir
set ::app_dir $map_dir

namespace eval ::Data {}
# ------------------------------------------------------------------
# Source required modules (mirrors main.tcl)
# ------------------------------------------------------------------
source [file join $map_dir "constants.tcl"]
source [file join $map_dir "data.tcl"]
source [file join $map_dir "logging.tcl"]
source [file join $map_dir "cli.tcl"]
source [file join $map_dir "cache.tcl"]
source [file join $map_dir "utils.tcl"]

# ffidl
set real_ffidl_dll ""
foreach candidate [list [file join $map_dir "ffidl_xp.dll"] [file join $map_dir "others" "ffidl" "ffidl_xp.dll"]] {
    if {[file exists $candidate]} { set real_ffidl_dll $candidate; break }
}
if {$real_ffidl_dll ne ""} {
    load $real_ffidl_dll Ffidl
    package provide Ffidl 0.9
}
# sha256
set sha256_file ""
if {[file exists [file join $map_dir "sha256.tcl"]]} { set sha256_file [file join $map_dir "sha256.tcl"] }
if {$sha256_file eq "" && [file exists [file join $map_dir "others" "sha256" "sha256.tcl"]]} { set sha256_file [file join $map_dir "others" "sha256" "sha256.tcl"] }
if {$sha256_file ne ""} { source $sha256_file }

source [file join $map_dir "crypto.tcl"]
source [file join $map_dir "rules_parser.tcl"]
source [file join $map_dir "map_parser.tcl"]
source [file join $map_dir "validators.tcl"]
source [file join $map_dir "checks.tcl"]
source [file join $map_dir "taglist" "taglist.tcl"]
source [file join $map_dir "aicheck" "aicheck.tcl"]
source [file join $map_dir "salt.tcl"]
source [file join $map_dir "config.tcl"]
source [file join $map_dir "orchestrator.tcl"]

# ------------------------------------------------------------------
# CLI setup
# ------------------------------------------------------------------
namespace eval ::CLI {
    variable loaded 1
    variable cfg_file [file join $map_dir "settings.cfg"]
    variable cmd_gamemode ""
    variable cmd_no_log_open 1
    variable cmd_quiet 1
    variable cmd_format "text"
    variable cmd_timing 0
    variable map_file ""
    variable batch_mode 0
    variable batch_pattern ""
    variable salt ""
    variable baseline_mode 0
    variable baseline_filter ""
}
::CLI::resolve_gate

set ::app_dir $map_dir

# ------------------------------------------------------------------
# Crypto init
# ------------------------------------------------------------------
if {![info exists ::crypto_dll_expected_hash]} {
    set ::crypto_dll_expected_hash [string tolower [::sha2::sha256 -hex [read [open [file join $map_dir "CryptoVisionLib_xp.dll"] rb]]]]
}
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

::Config::load
::Config::validate

if {$::CLI::salt ne ""} { set ::Crypto::v2_salt $::CLI::salt } elseif {[info exists ::Config::v2_salt] && $::Config::v2_salt ne ""} { set ::Crypto::v2_salt $::Config::v2_salt }

# ------------------------------------------------------------------
# Synthetic map fixture (always, for CI consistency)
# ------------------------------------------------------------------
set _tmpdir [file join $map_dir "tests" "_tmp"]
file mkdir $_tmpdir
set _test_map [file join $_tmpdir "synthetic_golden.map"]
set fh [open $_test_map w]
puts $fh "\[Map\]"
puts $fh "Size=0,0,50,50"
puts $fh "Theater=TEMPERATE"
puts $fh ""
puts $fh "\[Basic\]"
puts $fh "Name=SyntheticGolden"
puts $fh ""
puts $fh "\[CellTags\]"
puts $fh "0=Tag"
close $fh

# ------------------------------------------------------------------
# Synthetic rules (rulesmo.enc + aimo.enc) if missing
# ------------------------------------------------------------------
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
set _ai_enc [file join $map_dir "aimo.enc"]
set _ai_ini [file join $map_dir "original_files" "Mental Omega" "aimo.ini"]
if {![file exists $_ai_enc] && $_crypto_ok} {
    file mkdir [file join $map_dir "original_files" "Mental Omega"]
    if {![file exists $_ai_ini]} {
        set fh [open $_ai_ini w]
        puts $fh "\[AITriggerTypes\]"
        puts $fh "0=TestTrigger"
        close $fh
    }
    set _tclsh [info nameofexecutable]
    catch { exec $_tclsh [file join $map_dir "crypto_utils.tcl"] --encrypt-originals --salt $::Crypto::v2_salt 2>@1 }
}

# ------------------------------------------------------------------
# Run full pipeline
# ------------------------------------------------------------------
set ::Data::logproc ::Logging::logputs_impl
::Logging::reset_counts
set ::Data::maperr {}
set ::Data::path [file normalize [file join $map_dir ""]]
set ::Data::argv "synthetic_golden.map"
set ::Data::started [clock milliseconds]
set ::Data::animlog ""
set ::Data::quiet_mode 1
set ::Data::showunused 1
set ::Data::writeanims 0
set ::Data::sound_validation 0
set ::Data::sound_check_audio 0

# Pre-source audio parser
catch { source [file join $map_dir "audio_parser.tcl"] }

mapcheck