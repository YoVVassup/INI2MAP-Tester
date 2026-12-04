#----------------------------------------------------------------------------------------------------------
# test_aicheck_smoke.tcl - Smoke tests for aicheck/* modules with no dedicated tests
# Tests: check_art_data, check_colors, check_prerequisites, check_references,
#        check_voxelanims (empty state, no crash)
#----------------------------------------------------------------------------------------------------------

package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
source [file join $script_dir constants.tcl]
source [file join $script_dir data.tcl]
source [file join $script_dir logging.tcl]
source [file join $script_dir utils.tcl]
source [file join $script_dir aicheck aicheck.tcl]
source [file join $script_dir aicheck art_check.tcl]
source [file join $script_dir aicheck color_check.tcl]
source [file join $script_dir aicheck prereq_check.tcl]
source [file join $script_dir aicheck ref_check.tcl]
source [file join $script_dir aicheck voxel_check.tcl]

proc reset_state {} {
    catch {array unset ::Data::rawmapdata}
    catch {array unset ::Data::rulesdata}
    catch {array unset ::Data::infantry}
    catch {array unset ::Data::vehicles}
    catch {array unset ::Data::aircraft}
    catch {array unset ::Data::buildings}
    catch {array unset ::Data::vanims}
    catch {array unset ::Data::warheads}
    catch {array unset ::Data::art_sections}
    ::Logging::reset_counts
    set ::Data::maperr {}
    set ::Data::logproc ::Logging::logputs_impl
}

# ------------------------------------------------------------------
# Test 1: check_art_data on empty state
# ------------------------------------------------------------------
test ai-art-empty "check_art_data on empty state does not crash" -body {
    reset_state
    ::AICheck::check_art_data
    expr {1}
} -result 1

# ------------------------------------------------------------------
# Test 2: check_colors on empty state
# ------------------------------------------------------------------
test ai-colors-empty "check_colors on empty state does not crash" -body {
    reset_state
    ::AICheck::check_colors
    expr {1}
} -result 1

# ------------------------------------------------------------------
# Test 3: check_prerequisites on empty state
# ------------------------------------------------------------------
test ai-prereq-empty "check_prerequisites on empty state does not crash" -body {
    reset_state
    ::AICheck::check_prerequisites
    expr {1}
} -result 1

# ------------------------------------------------------------------
# Test 4: check_references on empty state
# ------------------------------------------------------------------
test ai-ref-empty "check_references on empty state does not crash" -body {
    reset_state
    ::AICheck::check_references
    expr {1}
} -result 1

# ------------------------------------------------------------------
# Test 5: check_voxelanims on empty state
# ------------------------------------------------------------------
test ai-voxel-empty "check_voxelanims on empty state does not crash" -body {
    reset_state
    ::AICheck::check_voxelanims
    expr {1}
} -result 1

# ------------------------------------------------------------------
# Cleanup and run
# ------------------------------------------------------------------
reset_state
set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }