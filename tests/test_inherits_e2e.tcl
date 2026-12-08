#----------------------------------------------------------------------------------------------------------
# test_inherits_e2e.tcl - End-to-end $Inherits resolution via load_map_file
#----------------------------------------------------------------------------------------------------------

package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
set map_dir $script_dir

source [file join $map_dir "constants.tcl"]
source [file join $map_dir "data.tcl"]
source [file join $map_dir "logging.tcl"]
source [file join $map_dir "utils.tcl"]
namespace eval ::MapParser {}
namespace eval ::Rules {}
source [file join $map_dir "map_parser" "core.tcl"]
if {![info exists ::Data::maperr]} { set ::Data::maperr {} }
set ::Data::logproc ::Logging::logputs_impl
source [file join $map_dir "map_parser" "load_map.tcl"]
source [file join $map_dir "rules_parser" "core.tcl"]

set _tmpdir [file join $map_dir "tests" "_tmp" "test_inherits_e2e"]
catch {file delete -force $_tmpdir}
file mkdir $_tmpdir
set _map [file join $_tmpdir "inherits.map"]

set fh [open $_map w]
puts $fh "\[Map\]"
puts $fh "Size=0,0,50,50"
puts $fh ""
puts $fh "\[Basic\]"
puts $fh "Name=InheritTest"
puts $fh ""
puts $fh "\[ParentSection\]"
puts $fh "HP=100"
puts $fh "Speed=5"
puts $fh ""
puts $fh "\[ChildSection\]"
puts $fh "\$Inherits=ParentSection"
puts $fh "Speed=7"
close $fh

test e2e-inherits-map "Inherited keys appear after load_map_file" -body {
    catch {array unset ::Data::rawmapdata}
    ::MapParser::load_map_file $_map
    set lines $::Data::rawmapdata(ChildSection)
    set has_hp 0; set has_speed7 0; set has_inherit 0
    foreach l $lines {
        if {$l eq "HP=100"} { set has_hp 1 }
        if {$l eq "Speed=7"} { set has_speed7 1 }
        if {[string match -nocase "\$Inherits=*" $l]} { set has_inherit 1 }
    }
    expr {$has_hp && $has_speed7 && !$has_inherit}
} -result 1

test e2e-inherits-parent-untouched "Parent section unchanged" -body {
    set lines $::Data::rawmapdata(ParentSection)
    expr {"HP=100" in $lines && "Speed=5" in $lines}
} -result 1

set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }
