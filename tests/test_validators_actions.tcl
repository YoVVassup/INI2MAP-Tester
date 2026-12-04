#----------------------------------------------------------------------------------------------------------
# test_validators_actions.tcl - Smoke tests for validators/actions.tcl
# Tests: validate_actions (empty state, minimal trigger)
#----------------------------------------------------------------------------------------------------------

package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
source [file join $script_dir constants.tcl]
source [file join $script_dir data.tcl]
source [file join $script_dir logging.tcl]
source [file join $script_dir map_parser.tcl]
source [file join $script_dir validators.tcl]
source [file join $script_dir validators actions.tcl]

proc reset_state {} {
    catch {array unset ::Data::actions}
    catch {array unset ::Data::triggers}
    catch {array unset ::Data::rawmapdata}
    ::Logging::reset_counts
    set ::Data::maperr {}
    set ::Data::logproc ::Logging::logputs_impl
    set ::Data::strictra2 0
    set ::Data::paranoid 0
    set ::Data::gamemode "ra2"
}

# ------------------------------------------------------------------
# Test 1: Empty state - no crash
# ------------------------------------------------------------------
test va-empty "empty state does not crash" -body {
    reset_state
    ::Validators::validate_actions
    expr {1}
} -result 1

# ------------------------------------------------------------------
# Test 2: Single trigger with valid action - no crash
# ------------------------------------------------------------------
test va-one-trigger "single trigger with action does not crash" -body {
    reset_state
    set ::Data::triggers(T1) "Trigger One"
    set ::Data::actions(T1) "1,1,0,0,0,0,0,0,A"
    ::Validators::validate_actions
    expr {1}
} -result 1

# ------------------------------------------------------------------
# Test 3: Invalid action code - logs error but no crash
# ------------------------------------------------------------------
test va-invalid-code "invalid action code logs error but no crash" -body {
    reset_state
    set ::Data::triggers(T1) "Trigger One"
    set ::Data::actions(T1) "1,999,0,0,0,0,0,0,A"
    ::Validators::validate_actions
    expr {$::Logging::error_count >= 1}
} -result 1

# ------------------------------------------------------------------
# Cleanup and run
# ------------------------------------------------------------------
reset_state
set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }