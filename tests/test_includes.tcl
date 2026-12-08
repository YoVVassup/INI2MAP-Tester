package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]

namespace eval ::Rules {}
source [file join $script_dir "constants.tcl"]
source [file join $script_dir "data.tcl"]
source [file join $script_dir "logging.tcl"]
source [file join $script_dir "utils.tcl"]
source [file join $script_dir "rules_parser" "core.tcl"]

set _tmpdir [file join $script_dir "tests" "_tmp" "test_includes"]
catch {file delete -force $_tmpdir}
file mkdir $_tmpdir

test includes-text-basic "Included sections merged" -body {
    set inc [file join $_tmpdir "inc.ini"]
    set fh [open $inc w]; puts $fh "\[Basic\]"; puts $fh "Credits=50"; close $fh
    set content "\[General\]\nName=Main\n\n\[#include\]\n1=inc.ini\n\[Basic\]\nPower=100\n"
    set out [::Rules::resolve_includes_text $content $_tmpdir]
    expr {[string match "*General*" $out] && [string match "*Power=100*" $out] && [string match "*Credits=50*" $out] && ![string match "*#include*" $out]}
} -result 1

test includes-text-missing "Missing include does not crash" -body {
    set content "\[General\]\nName=Main\n\n\[#include\]\n1=nope.ini\n"
    catch {::Rules::resolve_includes_text $content $_tmpdir} r
    expr {1}
} -result 1

test includes-text-cycle "Cycle does not crash" -body {
    set a [file join $_tmpdir "ca.ini"]
    set b [file join $_tmpdir "cb.ini"]
    set fh [open $a w]; puts $fh "\[A\]"; puts $fh "X=1"; puts $fh ""; puts $fh "\[#include\]"; puts $fh "1=cb.ini"; close $fh
    set fh [open $b w]; puts $fh "\[B\]"; puts $fh "Y=2"; puts $fh ""; puts $fh "\[#include\]"; puts $fh "1=ca.ini"; close $fh
    set content "\[#include\]\n1=ca.ini\n"
    catch {::Rules::resolve_includes_text $content $_tmpdir} r
    expr {1}
} -result 1

test includes-text-nested "Nested includes resolved" -body {
    set d1 [file join $_tmpdir "d1.ini"]
    set d2 [file join $_tmpdir "d2.ini"]
    set fh [open $d2 w]; puts $fh "\[Deep\]"; puts $fh "Y=2"; close $fh
    set fh [open $d1 w]; puts $fh "\[Deep\]"; puts $fh "X=1"; puts $fh ""; puts $fh "\[#include\]"; puts $fh "1=d2.ini"; close $fh
    set content "\[General\]\nName=Nest\n\n\[#include\]\n1=d1.ini\n"
    set out [::Rules::resolve_includes_text $content $_tmpdir]
    expr {[string match "*X=1*" $out] && [string match "*Y=2*" $out]}
} -result 1

cleanupTests
if {$::tcltest::numTests(Failed)} { exit 1 }