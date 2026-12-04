package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
source [file join $script_dir constants.tcl]
source [file join $script_dir data.tcl]
source [file join $script_dir logging.tcl]
source [file join $script_dir utils.tcl]
set ::app_dir $script_dir
source [file join $script_dir taglist taglist.tcl]

proc reset_state {} {
    catch {array unset ::Data::rawmapdata}
    ::Logging::reset_counts
    set ::Data::maperr {}
    set ::Data::logproc ::Logging::logputs_impl
}

test tl-init "TagList::init on empty state" -body { reset_state; ::TagList::init; expr {1} } -result 1
test tl-check-tag "TagList::check_tag on empty state" -body { reset_state; ::TagList::check_tag "UnknownTag" "Infantry"; expr {1} } -result 1
test tl-validate-all "TagList::validate_all on empty state" -body { reset_state; ::TagList::validate_all 0; expr {1} } -result 1

reset_state
set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }