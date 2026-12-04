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
    catch {array unset ::Data::used_sounds_rules}
    catch {array unset ::Data::used_sounds_art}
    catch {array unset ::Data::taskforces}
    catch {array unset ::Data::scripts}
    catch {array unset ::Data::teamtypes}
    catch {array unset ::Data::aitriggertypes}
    catch {array unset ::Data::movies}
    catch {array unset ::Data::art_sections}
    catch {array unset ::Data::artery}
    catch {array unset ::Data::terrains}
    catch {array unset ::Data::terrain_foundation}
    catch {array unset ::Data::sound_params}
    catch {array unset ::Data::sound_resources}
    catch {array unset ::Data::sndlist}
    catch {array unset ::Data::sound_defaults}
    catch {array unset ::Data::dialogs}
    catch {array unset ::Data::dialogs_by_name}
    catch {array unset ::Data::themes}
    catch {array unset ::Data::themes_by_name}
    ::Logging::reset_counts
    set ::Data::maperr {}
    set ::Data::logproc ::Logging::logputs_impl
}

# --- collect_used_sounds ---
test rp-collect-empty "collect_used_sounds on empty state does not crash" -body {
    reset_state
    ::Rules::collect_used_sounds
    expr {1}
} -result 1

# --- load_ai (missing file) ---
test rp-load-ai-missing "load_ai on missing file raises error" -body {
    reset_state
    catch {::Rules::load_ai [file join $script_dir "nonexistent_ai.enc"]} err
    expr {$err ne ""}
} -result 1

# --- load_art (missing file) ---
test rp-load-art-missing "load_art on missing file returns (no crash)" -body {
    reset_state
    ::Rules::load_art [file join $script_dir "nonexistent_art.enc"]
    expr {1}
} -result 1

# --- load_eva (missing file) ---
test rp-load-eva-missing "load_eva on missing file returns (no crash)" -body {
    reset_state
    ::Rules::load_eva [file join $script_dir "nonexistent_eva.enc"]
    expr {1}
} -result 1

# --- load_sound (missing file) ---
test rp-load-sound-missing "load_sound on missing file returns (no crash)" -body {
    reset_state
    ::Rules::load_sound [file join $script_dir "nonexistent_sound.enc"]
    expr {1}
} -result 1

# --- load_theme (missing file) ---
test rp-load-theme-missing "load_theme on missing file returns (no crash)" -body {
    reset_state
    ::Rules::load_theme [file join $script_dir "nonexistent_theme.enc"]
    expr {1}
} -result 1

reset_state
set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }