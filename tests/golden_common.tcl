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

# ------------------------------------------------------------------
# Synthetic rules: use isolated filenames so real .enc files are never touched
# ------------------------------------------------------------------
set _tmpdir [file join $map_dir "tests" "_tmp" "golden"]
file mkdir $_tmpdir
set _syn_rules_ini [file join $_tmpdir "synthetic_rulesmo.ini"]
set _syn_rules_enc [file join $_tmpdir "synthetic_rulesmo.enc"]
set _syn_ai_ini   [file join $_tmpdir "synthetic_aimo.ini"]
set _syn_ai_enc   [file join $_tmpdir "synthetic_aimo.enc"]

    # Write synthetic ini sources
    set fh [open $_syn_rules_ini w]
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

    set fh [open $_syn_ai_ini w]
    puts $fh "\[AITriggerTypes\]"
    puts $fh "0=TestTrigger"
    close $fh

    # Encrypt directly to isolated .enc files (no staging of real files)
    if {![file exists $_syn_rules_enc] || ![file exists $_syn_ai_enc]} {
        source [file join $map_dir "crypto_utils.tcl"]
        encrypt_ini_v2 $_syn_rules_ini $_syn_rules_enc $::Crypto::v2_salt
        encrypt_ini_v2 $_syn_ai_ini   $_syn_ai_enc   $::Crypto::v2_salt
    }


::Config::load
# Override to use synthetic isolated enc files; blank optional files for CI determinism
set ::Data::ra2rul $_syn_rules_enc
set ::Data::ra2ai  $_syn_ai_enc
set ::Data::ra2art ""
set ::Data::ra2snd ""
set ::Data::ra2tm  ""
set ::Data::ra2eva ""
# Make paths relative-friendly: Config::validate joins ra2dir_abs + filename.
# ra2rul is used as filename in Config::validate? It checks file exists fullpath.
# Config::validate does: set fullpath [file join $::Data::ra2dir_abs $filename]
# where filename = $::Data::ra2rul. If ra2rul is absolute path, file join handles it.
# But ra2dir_abs is project root; joining with absolute path returns the absolute path. Good.
::Config::validate

if {$::CLI::salt ne ""} { set ::Crypto::v2_salt $::CLI::salt } elseif {[info exists ::Config::v2_salt] && $::Config::v2_salt ne ""} { set ::Crypto::v2_salt $::Config::v2_salt }

# ------------------------------------------------------------------
# Synthetic map fixture (always, for CI consistency)
# ------------------------------------------------------------------
set _tmpdir [file join $map_dir "tests" "_tmp" "golden"]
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
# Run full pipeline
# ------------------------------------------------------------------
set ::Data::logproc ::Logging::logputs_impl
::Logging::reset_counts
set ::Data::maperr {}
set ::Data::path "[file normalize $_tmpdir]/"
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
