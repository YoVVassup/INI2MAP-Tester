# Harness to generate golden expected message list for TEST.map
set script_dir [file dirname [file dirname [info script]]]
set map_dir $script_dir
set ::app_dir $script_dir

source [file join $map_dir "constants.tcl"]
source [file join $map_dir "data.tcl"]
source [file join $map_dir "logging.tcl"]
source [file join $map_dir "cli.tcl"]
source [file join $map_dir "cache.tcl"]
source [file join $map_dir "utils.tcl"]

# ffidl
set real_ffidl_dll ""
foreach candidate [list [file join $::app_dir "ffidl_xp.dll"] [file join $::app_dir "others" "ffidl" "ffidl_xp.dll"]] {
    if {[file exists $candidate]} { set real_ffidl_dll $candidate; break }
}
if {$real_ffidl_dll ne ""} {
    load $real_ffidl_dll Ffidl
    package provide Ffidl 0.9
}
# sha256
set sha256_file ""
if {[file exists [file join $::app_dir "sha256.tcl"]]} { set sha256_file [file join $::app_dir "sha256.tcl"] }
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

# CLI setup
namespace eval ::CLI {
    variable loaded 1
    variable cfg_file [file join $::app_dir "settings.cfg"]
    variable cmd_gamemode ""
    variable cmd_no_log_open 1
    variable cmd_quiet 1
    variable cmd_format "text"
    variable cmd_timing 0
    variable map_file "TEST.map"
    variable batch_mode 0
    variable batch_pattern ""
    variable salt ""
    variable baseline_mode 0
    variable baseline_filter ""
}
::CLI::resolve_gate

set ::app_dir $map_dir
::Config::load
::Config::validate
if {![::Crypto::init]} { puts stderr "crypto init failed"; exit 3 }
if {$::CLI::salt ne ""} { set ::Crypto::v2_salt $::CLI::salt } elseif {[info exists ::Config::v2_salt] && $::Config::v2_salt ne ""} { set ::Crypto::v2_salt $::Config::v2_salt }

set ::Data::logproc ::Logging::logputs_impl
::Logging::reset_counts
set ::Data::maperr {}
set ::Data::path [file normalize [file join $map_dir ""]]
set ::Data::argv "TEST.map"
set ::Data::started [clock milliseconds]
set ::Data::animlog ""
set ::Data::quiet_mode 1
# Pre-source audio parser so _load_audio finds it regardless of [info script]
source [file join $map_dir "audio_parser.tcl"]

mapcheck
