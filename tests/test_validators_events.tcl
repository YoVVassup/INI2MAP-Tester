package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
source [file join $script_dir constants.tcl]
source [file join $script_dir data.tcl]
source [file join $script_dir logging.tcl]
source [file join $script_dir map_parser.tcl]
source [file join $script_dir validators.tcl]
source [file join $script_dir validators events.tcl]

proc reset_state {} {
    catch {array unset ::Data::events}
    catch {array unset ::Data::triggers}
    catch {array unset ::Data::rawmapdata}
    ::Logging::reset_counts
    set ::Data::maperr {}
    set ::Data::logproc ::Logging::logputs_impl
    set ::Data::strictra2 0
    set ::Data::paranoid 0
    set ::Data::gamemode "ra2"
}

test ve-empty "empty state does not crash" -body {
    reset_state
    ::Validators::validate_events
    expr {1}
} -result 1

test ve-one-trigger "single trigger with event does not crash" -body {
    reset_state
    set ::Data::triggers(T1) "Trigger One"
    set ::Data::events(T1) {{1 2 0 0}}
    ::Validators::validate_events
    expr {1}
} -result 1

test ve-invalid-code "invalid event code logs error" -body {
    reset_state
    set ::Data::triggers(T1) "Trigger One"
    set ::Data::events(T1) {{999 2 0 0}}
    ::Validators::validate_events
    expr {$::Logging::error_count >= 1}
} -result 1

reset_state
set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }