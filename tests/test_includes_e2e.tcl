package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]

namespace eval ::MapParser {}
namespace eval ::Rules {}
source [file join $script_dir "constants.tcl"]
source [file join $script_dir "data.tcl"]
source [file join $script_dir "logging.tcl"]
source [file join $script_dir "utils.tcl"]
source [file join $script_dir "map_parser" "core.tcl"]
source [file join $script_dir "rules_parser" "core.tcl"]
source [file join $script_dir "map_parser" "load_map.tcl"]

set _tmpdir [file join $script_dir "tests" "_tmp" "test_includes_e2e"]
catch {file delete -force $_tmpdir}
file mkdir $_tmpdir

set _inc [file join $_tmpdir "inc.ini"]
set fh [open $_inc w]
puts $fh "\[Basic\]"
puts $fh "Credits=50"
puts $fh ""
puts $fh "\[Units\]"
puts $fh "Jeep=1"
close $fh

set _map [file join $_tmpdir "main.map"]
set fh [open $_map w]
puts $fh "\[General\]"
puts $fh "Name=Main"
puts $fh ""
puts $fh "\[#include\]"
puts $fh "1=inc.ini"
puts $fh ""
puts $fh "\[Basic\]"
puts $fh "Power=100"
close $fh

test e2e-includes-map "Included sections appear after load_map_file" -body {
    catch {array unset ::Data::rawmapdata}
    set ::Data::logproc ::Logging::logputs_impl
    ::MapParser::load_map_file $_map
    set lines $::Data::rawmapdata(Basic)
    set has_power 0; set has_credits 0
    foreach l $lines {
        if {$l eq "Power=100"} { set has_power 1 }
        if {$l eq "Credits=50"} { set has_credits 1 }
    }
    set has_units 0
    if {[info exists ::Data::rawmapdata(Units)]} { set has_units 1 }
    expr {$has_power && $has_credits && $has_units}
} -result 1

cleanupTests
if {$::tcltest::numTests(Failed)} { exit 1 }