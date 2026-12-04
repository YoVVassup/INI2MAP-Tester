package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
source [file join $script_dir constants.tcl]
source [file join $script_dir data.tcl]
source [file join $script_dir logging.tcl]
source [file join $script_dir utils.tcl]
source [file join $script_dir map_parser.tcl]
source [file join $script_dir validators.tcl]
source [file join $script_dir validators scripts.tcl]

proc reset_state {} {
    catch {array unset ::Data::scripts}
    catch {array unset ::Data::rawmapdata}
    ::Logging::reset_counts
    set ::Data::maperr {}
    set ::Data::logproc ::Logging::logputs_impl
    set ::Data::strictra2 0
    set ::Data::paranoid 0
    set ::Data::gamemode "ra2"
    set ::Data::countrycnt 0
}

test vs-empty "empty state does not crash" -body {
    reset_state
    ::Validators::validate_scripts
    expr {1}
} -result 1

test vs-one-script "single script with command does not crash" -body {
    reset_state
    set ::Data::scripts(S1) "MyScript"
    set ::Data::rawmapdata(S1) {Name=MyScript 0=3,5}
    ::Validators::validate_scripts
    expr {1}
} -result 1

reset_state
set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }