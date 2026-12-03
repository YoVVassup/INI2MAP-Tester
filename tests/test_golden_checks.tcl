#----------------------------------------------------------------------------------------------------------
# test_golden_checks.tcl - Golden snapshot test for all checks against TEST.map
# Locks the full expected message output so any silent change in check verdicts
# is caught in CI.
#----------------------------------------------------------------------------------------------------------

package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
# Source the shared full-pipeline harness (sets up ::Data::maperr for TEST.map)
source [file join $script_dir "tests" "golden_common.tcl"]

set golden_file [file join [file dirname [info script]] "golden_TEST.map.txt"]

test golden-checks-match "full check output matches golden snapshot" -body {
    # Read golden
    set fh [open $golden_file r]
    set golden [list]
    while {[gets $fh line] >= 0} {
        if {[string trim $line] eq ""} continue
        lappend golden [binary decode base64 [string trim $line]]
    }
    close $fh

    set actual $::Data::maperr

    if {[llength $golden] != [llength $actual]} {
        return "COUNT MISMATCH: golden=[llength $golden] actual=[llength $actual]"
    }
    for {set i 0} {$i < [llength $golden]} {incr i} {
        if {[lindex $golden $i] ne [lindex $actual $i]} {
            return "DIFF at index $i:\n  golden: [lindex $golden $i]\n  actual: [lindex $actual $i]"
        }
    }
    expr {1}
} -result 1

cleanupTests
if {[info exists ::tcltest::numTests(Failed)] && $::tcltest::numTests(Failed) > 0} { exit 1 }