package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
source [file join $script_dir constants.tcl]
source [file join $script_dir data.tcl]
source [file join $script_dir logging.tcl]
source [file join $script_dir utils.tcl]
source [file join $script_dir map_parser.tcl]

proc reset_state {} {
    catch {array unset ::Data::rawmapdata}
    catch {array unset ::Data::waypoints}
    catch {array unset ::Data::houses}
    catch {array unset ::Data::countries}
    catch {array unset ::Data::bidx}
    catch {array unset ::Data::uidx}
    catch {array unset ::Data::iidx}
    catch {array unset ::Data::aidx}
    catch {array unset ::Data::triggers}
    catch {array unset ::Data::actions}
    catch {array unset ::Data::events}
    catch {array unset ::Data::tags}
    catch {array unset ::Data::teamtypes}
    catch {array unset ::Data::scripts}
    catch {array unset ::Data::taskforces}
    catch {array unset ::Data::basicplayer}
    ::Logging::reset_counts
    set ::Data::maperr {}
    set ::Data::logproc ::Logging::logputs_impl
    set ::Data::strictra2 0
    set ::Data::paranoid 0
    set ::Data::gamemode "ra2"
    set ::Data::countrycnt 0
    set ::Data::mismap 0
    set ::Data::mpsonly 0
    set ::Data::ignoreglobals 0
    set ::Data::newini 0
    set ::Data::theme ""
}

# --- basic_map ---
test mp-basic-empty "process_basic on empty state does not crash" -body {
    reset_state
    ::MapParser::process_basic
    expr {1}
} -result 1

test mp-basic-player "check_basic_player on empty state does not crash" -body {
    reset_state
    ::MapParser::check_basic_player
    expr {1}
} -result 1

test mp-process-map "process_map on empty state does not crash" -body {
    reset_state
    ::MapParser::process_map
    expr {1}
} -result 1

# --- aitriggers ---
test mp-aitriggers-empty "process_aitrigger_enable on empty state does not crash" -body {
    reset_state
    ::MapParser::process_aitrigger_enable
    expr {1}
} -result 1

test mp-aitrigger-types "process_aitrigger_types on empty state does not crash" -body {
    reset_state
    ::MapParser::process_aitrigger_types
    expr {1}
} -result 1

# --- celltags_house_data ---
test mp-celltags-empty "process_celltags on empty state does not crash" -body {
    reset_state
    ::MapParser::process_celltags
    expr {1}
} -result 1

test mp-house-data "process_house_data on empty state does not crash" -body {
    reset_state
    ::MapParser::process_house_data 0
    expr {1}
} -result 1

# --- houses_countries ---
test mp-houses-empty "process_houses on empty state does not crash" -body {
    reset_state
    ::MapParser::process_houses
    expr {1}
} -result 1

test mp-countries-empty "process_countries on empty state does not crash" -body {
    reset_state
    ::MapParser::process_countries
    expr {1}
} -result 1

test mp-waypoints-empty "process_waypoints on empty state does not crash" -body {
    reset_state
    ::MapParser::process_waypoints
    expr {1}
} -result 1

test mp-header-empty "process_header on empty state does not crash" -body {
    reset_state
    ::MapParser::process_header
    expr {1}
} -result 1

test mp-varnames-empty "process_variablenames on empty state does not crash" -body {
    reset_state
    ::MapParser::process_variablenames
    expr {1}
} -result 1

# --- structures_units_infantry ---
test mp-get-prop "get_parse_property on missing data returns empty" -body {
    reset_state
    ::MapParser::get_parse_property "NONEXIST" "Name"
} -result ""

test mp-structures-empty "process_structures on empty state does not crash" -body {
    reset_state
    ::MapParser::process_structures
    expr {1}
} -result 1

test mp-aircraft-empty "process_aircraft on empty state does not crash" -body {
    reset_state
    ::MapParser::process_aircraft
    expr {1}
} -result 1

test mp-units-empty "process_units on empty state does not crash" -body {
    reset_state
    ::MapParser::process_units
    expr {1}
} -result 1

test mp-infantry-empty "process_infantry on empty state does not crash" -body {
    reset_state
    ::MapParser::process_infantry
    expr {1}
} -result 1

test mp-smudge-empty "process_smudge on empty state does not crash" -body {
    reset_state
    ::MapParser::process_smudge
    expr {1}
} -result 1

test mp-terrain-empty "process_terrain on empty state does not crash" -body {
    reset_state
    ::MapParser::process_terrain
    expr {1}
} -result 1

# --- team_script_taskforce_triggers ---
test mp-teamtypes-empty "process_teamtypes on empty state does not crash" -body {
    reset_state
    ::MapParser::process_teamtypes
    expr {1}
} -result 1

test mp-scripttypes-empty "process_scripttypes on empty state does not crash" -body {
    reset_state
    ::MapParser::process_scripttypes
    expr {1}
} -result 1

test mp-taskforces-empty "process_taskforces on empty state does not crash" -body {
    reset_state
    ::MapParser::process_taskforces
    expr {1}
} -result 1

test mp-triggers-empty "process_triggers on empty state does not crash" -body {
    reset_state
    ::MapParser::process_triggers
    expr {1}
} -result 1

test mp-events-empty "process_events on empty state does not crash" -body {
    reset_state
    ::MapParser::process_events
    expr {1}
} -result 1

test mp-actions-empty "process_actions on empty state does not crash" -body {
    reset_state
    ::MapParser::process_actions
    expr {1}
} -result 1

test mp-tags-empty "process_tags on empty state does not crash" -body {
    reset_state
    ::MapParser::process_tags
    expr {1}
} -result 1

# --- typedecl_others ---
test mp-add-to-array "add_to_array on missing section does not crash" -body {
    reset_state
    ::MapParser::_add_to_array "NonExistent" weapons weapons_idx
    expr {1}
} -result 1

test mp-typedecl-others "process_typedecl_others on empty state does not crash" -body {
    reset_state
    ::MapParser::process_typedecl_others
    expr {1}
} -result 1

# --- typedecl_units ---
test mp-typedecl "process_typedecl on empty state does not crash" -body {
    reset_state
    ::MapParser::process_typedecl
    expr {1}
} -result 1

test mp-unit-owners "process_unit_owners on empty state does not crash" -body {
    reset_state
    ::MapParser::process_unit_owners
    expr {1}
} -result 1

test mp-infantry-flags "process_infantry_flags_from_map on empty state does not crash" -body {
    reset_state
    ::MapParser::process_infantry_flags_from_map
    expr {1}
} -result 1

reset_state
set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }