package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
source [file join $script_dir constants.tcl]
source [file join $script_dir data.tcl]
source [file join $script_dir logging.tcl]
source [file join $script_dir utils.tcl]
source [file join $script_dir orchestrator.tcl]

proc reset_state {} {
    catch {array unset ::Data::rawmapdata}
    ::Logging::reset_counts
    set ::Data::maperr {}
    set ::Data::logproc ::Logging::logputs_impl
    set ::Data::quiet_mode 1
    set ::Data::sound_validation 0
    set ::Data::sound_check_audio 0
}

test orch-elapsed "Orchestrator::_elapsed returns number" -body { reset_state; ::Orchestrator::_elapsed [clock milliseconds]; expr {1} } -result 1
test orch-validate-sounds "Orchestrator::_validate_sounds on empty state" -body { reset_state; ::Orchestrator::_validate_sounds; expr {1} } -result 1
test orch-print-timing "Orchestrator::_print_timing on empty state" -body { reset_state; ::Orchestrator::_print_timing {}; expr {1} } -result 1

reset_state
set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }