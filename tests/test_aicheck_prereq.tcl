#----------------------------------------------------------------------------------------------------------
# test_aicheck_prereq.tcl - Unit tests for aicheck/prereq_check.tcl
# Tests: vanilla prerequisite groups (case-insensitive), parsed [GenericPrerequisites], unknown prereq warning
#----------------------------------------------------------------------------------------------------------

package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]

# --------------------------------------------------------------------------
# Source required modules
# --------------------------------------------------------------------------
source [file join $script_dir "constants.tcl"]
source [file join $script_dir "data.tcl"]
source [file join $script_dir "logging.tcl"]
source [file join $script_dir "utils.tcl"]
source [file join $script_dir "aicheck" "aicheck.tcl"]

# --------------------------------------------------------------------------
# Helper: reset state between tests
# --------------------------------------------------------------------------
proc reset_state {} {
    catch {array unset ::Data::rawmapdata}
    catch {array unset ::Data::rulesdata}
    catch {array unset ::Data::infantry}
    catch {array unset ::Data::vehicles}
    catch {array unset ::Data::aircraft}
    catch {array unset ::Data::buildings}
    ::Logging::reset_counts
    set ::Data::maperr {}
    set ::Data::logproc ::Logging::logputs_impl
}

# --------------------------------------------------------------------------
# Vanilla groups: all six, in mixed case, must not warn
# --------------------------------------------------------------------------
test prereq-vanilla-mixed "Six vanilla groups in mixed case never warn" -body {
    reset_state
    set ::Data::rulesdata(A) [list "Prerequisite=POWER,proc,Barracks,FACTORY,radar,Tech"]
    ::AICheck::check_prerequisites
    expr {$::Logging::warning_count == 0}
} -result 1

# --------------------------------------------------------------------------
# Case-insensitivity: a single group in several casings
# --------------------------------------------------------------------------
test prereq-vanilla-case "Vanilla group names are case-insensitive" -body {
    reset_state
    set ::Data::rulesdata(A) [list "Prerequisite=power,PROC,baRrAcKs"]
    ::AICheck::check_prerequisites
    expr {$::Logging::warning_count == 0}
} -result 1

# --------------------------------------------------------------------------
# PrerequisiteOverride also accepts a vanilla group
# --------------------------------------------------------------------------
test prereq-override-vanilla "PrerequisiteOverride with vanilla group no warn" -body {
    reset_state
    set ::Data::rulesdata(A) [list "PrerequisiteOverride=TECH"]
    ::AICheck::check_prerequisites
    expr {$::Logging::warning_count == 0}
} -result 1

# --------------------------------------------------------------------------
# Parsed [GenericPrerequisites] entry is accepted (key case-insensitive)
# --------------------------------------------------------------------------
test prereq-generic-parsed "Parsed GenericPrerequisites entry accepted" -body {
    reset_state
    set ::Data::rulesdata(GenericPrerequisites) [list "NAVAL=GAWEAP,NAWEAP"]
    set ::Data::rulesdata(SHIP) [list "Prerequisite=NAVAL,naval"]
    ::AICheck::check_prerequisites
    expr {$::Logging::warning_count == 0}
} -result 1

# --------------------------------------------------------------------------
# Unknown prerequisite still produces a warning
# --------------------------------------------------------------------------
test prereq-unknown-warns "Unknown prerequisite produces warning" -body {
    reset_state
    set ::Data::rulesdata(A) [list "Prerequisite=TOTALLYUNKNOWN"]
    ::AICheck::check_prerequisites
    expr {$::Logging::warning_count > 0}
} -result 1

# --------------------------------------------------------------------------
# Cleanup
# --------------------------------------------------------------------------
reset_state

set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }
