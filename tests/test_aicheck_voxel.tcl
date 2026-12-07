#----------------------------------------------------------------------------------------------------------
# test_aicheck_voxel.tcl - Unit tests for aicheck/voxel_check.tcl
# Tests: non-empty VoxelAnim/Warhead arrays exercise the Spawns lookup path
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
source [file join $script_dir "aicheck" "voxel_check.tcl"]

# --------------------------------------------------------------------------
# Helper: reset state between tests
# --------------------------------------------------------------------------
proc reset_state {} {
    catch {array unset ::Data::rawmapdata}
    catch {array unset ::Data::rulesdata}
    catch {array unset ::Data::vanims}
    catch {array unset ::Data::warheads}
    ::Logging::reset_counts
    set ::Data::maperr {}
    set ::Data::logproc ::Logging::logputs_impl
}

# --------------------------------------------------------------------------
# Test: non-empty arrays with Spawns do not crash and produce no warnings
# --------------------------------------------------------------------------
test voxel-nonempty "check_voxelanims on non-empty state does not crash" -body {
    reset_state
    array set ::Data::vanims {0 VA1 1 VA2}
    array set ::Data::warheads {0 SA}
    set ::Data::rulesdata(VA1) [list "Warhead=SA" "Damage=10" "Spawns=VA2"]
    set ::Data::rulesdata(VA2) [list "Warhead=SA" "Damage=5"]
    ::AICheck::check_voxelanims
    expr {$::Logging::warning_count == 0}
} -result 1

# --------------------------------------------------------------------------
# Cleanup
# --------------------------------------------------------------------------
reset_state

set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }
