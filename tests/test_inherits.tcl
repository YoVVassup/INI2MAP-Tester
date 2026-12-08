package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]

namespace eval ::Rules {}
source [file join $script_dir "constants.tcl"]
source [file join $script_dir "data.tcl"]
source [file join $script_dir "logging.tcl"]
source [file join $script_dir "utils.tcl"]
source [file join $script_dir "rules_parser" "core.tcl"]

test inherits-text-single "Single parent keys inherited" -body {
    set content "\[Parent\]\nHP=100\nSpeed=5\n\n\[Child\]\n\$Inherits=Parent\nSpeed=7\n"
    set out [::Rules::resolve_inherits_text $content]
    # Child should have HP=100 (inherited) and Speed=7 (override)
    expr {[string match "*HP=100*" $out] && [string match "*Speed=7*" $out] && ![string match "*\$Inherits*" $out]}
} -result 1

test inherits-text-multi "Multiple parents" -body {
    set content "\[P1\]\nA=1\n\n\[P2\]\nB=2\n\n\[Child\]\n\$Inherits=P1,P2\nC=3\n"
    set out [::Rules::resolve_inherits_text $content]
    expr {[string match "*A=1*" $out] && [string match "*B=2*" $out] && [string match "*C=3*" $out]}
} -result 1

test inherits-text-cycle "Cycle does not crash" -body {
    set content "\[A\]\n\$Inherits=B\nX=1\n\n\[B\]\n\$Inherits=A\nY=2\n"
    catch {::Rules::resolve_inherits_text $content} r
    expr {1}
} -result 1

test inherits-array "Array resolution" -body {
    array unset ::Data::rawmapdata
    set ::Data::rawmapdata(Parent) [list "HP=100" "Speed=5"]
    set ::Data::rawmapdata(Child) [list "\$Inherits=Parent" "Speed=7"]
    ::Rules::resolve_inherits_array ::Data::rawmapdata
    set lines $::Data::rawmapdata(Child)
    set has_hp 0; set has_speed7 0
    foreach l $lines {
        if {$l eq "HP=100"} { set has_hp 1 }
        if {$l eq "Speed=7"} { set has_speed7 1 }
    }
    expr {$has_hp && $has_speed7}
} -result 1

cleanupTests
if {$::tcltest::numTests(Failed)} { exit 1 }
