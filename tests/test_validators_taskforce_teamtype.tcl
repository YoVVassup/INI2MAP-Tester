package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
source [file join $script_dir constants.tcl]
source [file join $script_dir data.tcl]
source [file join $script_dir logging.tcl]
source [file join $script_dir utils.tcl]
source [file join $script_dir map_parser.tcl]
source [file join $script_dir validators.tcl]
source [file join $script_dir validators taskforce_teamtype.tcl]

proc reset_state {} {
    catch {array unset ::Data::taskforces}
    catch {array unset ::Data::teamtypes}
    catch {array unset ::Data::rawmapdata}
    catch {array unset ::Data::countries}
    catch {array unset ::Data::allunits}
    ::Logging::reset_counts
    set ::Data::maperr {}
    set ::Data::logproc ::Logging::logputs_impl
    set ::Data::strictra2 0
    set ::Data::paranoid 0
    set ::Data::gamemode "ra2"
    set ::Data::countrycnt 0
}

test vtt-tf-empty "empty taskforces state does not crash" -body {
    reset_state
    ::Validators::validate_taskforces
    expr {1}
} -result 1

test vtt-tt-empty "empty teamtypes state does not crash" -body {
    reset_state
    ::Validators::validate_teamtypes
    expr {1}
} -result 1

test vtt-tf-minimal "minimal taskforce does not crash" -body {
    reset_state
    set ::Data::taskforces(TF1) "Force One"
    set ::Data::rawmapdata(TF1) {Name=Force One 0=1,E1}
    ::Validators::validate_taskforces
    expr {1}
} -result 1

reset_state
set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }