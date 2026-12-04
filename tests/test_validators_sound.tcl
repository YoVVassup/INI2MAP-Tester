package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
source [file join $script_dir constants.tcl]
source [file join $script_dir data.tcl]
source [file join $script_dir logging.tcl]
source [file join $script_dir map_parser.tcl]
source [file join $script_dir validators.tcl]
source [file join $script_dir validators sound.tcl]

proc reset_state {} {
    catch {array unset ::Data::sound_params}
    ::Logging::reset_counts
    set ::Data::maperr {}
    set ::Data::logproc ::Logging::logputs_impl
    set ::Data::sound_validation 0
    set ::Data::sound_check_audio 0
}

test vsnd-disabled "disabled sound validation returns immediately" -body {
    reset_state
    set ::Data::sound_validation 0
    ::Validators::validate_sounds
    expr {1}
} -result 1

test vsnd-no-params "enabled but no params warns and returns" -body {
    reset_state
    set ::Data::sound_validation 1
    ::Validators::validate_sounds
    expr {$::Logging::warning_count >= 1}
} -result 1

test vsnd-in-list "in_list is case-insensitive" -body {
    ::Validators::_in_list "Loop" {random loop all}
} -result 1

test vsnd-in-list-miss "in_list returns 0 for missing" -body {
    ::Validators::_in_list "foo" {random loop all}
} -result 0

reset_state
set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }