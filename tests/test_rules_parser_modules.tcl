package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
source [file join $script_dir constants.tcl]
source [file join $script_dir data.tcl]
source [file join $script_dir logging.tcl]
source [file join $script_dir utils.tcl]
namespace eval ::Rules {}
source [file join $script_dir rules_parser core.tcl]
source [file join $script_dir rules_parser collect_used_sounds.tcl]
source [file join $script_dir rules_parser load_ai.tcl]
source [file join $script_dir rules_parser load_art.tcl]
source [file join $script_dir rules_parser load_eva.tcl]
source [file join $script_dir rules_parser load_sound.tcl]
source [file join $script_dir rules_parser load_theme.tcl]

proc reset_state {} {
    catch {array unset ::Data::rulesdata}
    ::Logging::reset_counts
}

test rp-collect-empty "collect_used_sounds on empty state" -body { reset_state; ::Rules::collect_used_sounds; expr {1} } -result 1

test rp-load-ai-missing "load_ai on missing file raises error" -body {
    reset_state
    catch {::Rules::load_ai [file join $script_dir "nonexistent_ai.enc"]} err
    expr {$err ne ""}
} -result 1

test rp-load-art-missing "load_art on missing file" -body { reset_state; ::Rules::load_art [file join $script_dir "nonexistent_art.enc"]; expr {1} } -result 1
test rp-load-eva-missing "load_eva on missing file" -body { reset_state; ::Rules::load_eva [file join $script_dir "nonexistent_eva.enc"]; expr {1} } -result 1
test rp-load-sound-missing "load_sound on missing file" -body { reset_state; ::Rules::load_sound [file join $script_dir "nonexistent_sound.enc"]; expr {1} } -result 1
test rp-load-theme-missing "load_theme on missing file" -body { reset_state; ::Rules::load_theme [file join $script_dir "nonexistent_theme.enc"]; expr {1} } -result 1

reset_state
set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }