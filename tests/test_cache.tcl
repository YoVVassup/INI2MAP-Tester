package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
source [file join $script_dir constants.tcl]
source [file join $script_dir data.tcl]
source [file join $script_dir logging.tcl]
source [file join $script_dir utils.tcl]
source [file join $script_dir cache.tcl]

proc reset_state {} {
    catch {array unset ::Data::rawmapdata}
    ::Logging::reset_counts
    set ::Data::maperr {}
    set ::Data::logproc ::Logging::logputs_impl
}

test cache-save "RulesCache::save on empty state" -body { reset_state; ::RulesCache::save; expr {1} } -result 1
test cache-restore-no-save "RulesCache::restore without save raises error" -body {
    reset_state
    catch {::RulesCache::restore} err
    expr {$err ne ""}
} -result 1

reset_state
set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }