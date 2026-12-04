package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
source [file join $script_dir constants.tcl]
source [file join $script_dir data.tcl]
source [file join $script_dir logging.tcl]
source [file join $script_dir checks.tcl]
foreach _cf [glob -nocomplain [file join $script_dir checks *.tcl]] {
    catch {source $_cf}
}

proc reset_state {} {
    catch {array unset ::Data::rawmapdata}
    catch {array unset ::Data::infantry}
    catch {array unset ::Data::vehicles}
    catch {array unset ::Data::aircraft}
    catch {array unset ::Data::buildings}
    catch {array unset ::Data::projectiles}
    catch {array unset ::Data::warheads}
    catch {array unset ::Data::weapons}
    catch {array unset ::Data::teamtypes}
    catch {array unset ::Data::taskforces}
    catch {array unset ::Data::rulesdata}
    ::Logging::reset_counts
    set ::Data::maperr {}
    set ::Data::logproc ::Logging::logputs_impl
    set ::Data::gamemode "ra2"
    ::Checks::clear_cache
}

test uc-affects-allies "validate_affects_allies on empty state" -body { reset_state; ::Checks::validate_affects_allies; expr {1} } -result 1
test uc-ag-projectile "validate_ag_projectile on empty state" -body { reset_state; ::Checks::validate_ag_projectile; expr {1} } -result 1
test uc-airburst-split "validate_airburst_split on empty state" -body { reset_state; ::Checks::validate_airburst_split; expr {1} } -result 1
test uc-animlist-neg-dmg "validate_animlist_negative_damage on empty state" -body { reset_state; ::Checks::validate_animlist_negative_damage; expr {1} } -result 1
test uc-areafire "validate_areafire on empty state" -body { reset_state; ::Checks::validate_areafire; expr {1} } -result 1
test uc-armor-types "validate_armor_types on empty state" -body { reset_state; ::Checks::validate_armor_types; expr {1} } -result 1
test uc-atk-ac-sight "validate_attacking_aircraft_sight_range on empty state" -body { reset_state; ::Checks::validate_attacking_aircraft_sight_range; expr {1} } -result 1
test uc-cell-spread "validate_cell_spread on empty state" -body { reset_state; ::Checks::validate_cell_spread; expr {1} } -result 1
test uc-cluster "validate_cluster on empty state" -body { reset_state; ::Checks::validate_cluster; expr {1} } -result 1
test uc-construction-yard "validate_construction_yard on empty state" -body { reset_state; ::Checks::validate_construction_yard; expr {1} } -result 1
test uc-culling "validate_culling on empty state" -body { reset_state; ::Checks::validate_culling; expr {1} } -result 1
test uc-direct-rocker "validate_direct_rocker on empty state" -body { reset_state; ::Checks::validate_direct_rocker; expr {1} } -result 1
test uc-distributed-fire "validate_distributed_fire on empty state" -body { reset_state; ::Checks::validate_distributed_fire; expr {1} } -result 1
test uc-insignificant "validate_insignificant on empty state" -body { reset_state; ::Checks::validate_insignificant; expr {1} } -result 1
test uc-invisible-in-game "validate_invisible_in_game on empty state" -body { reset_state; ::Checks::validate_invisible_in_game; expr {1} } -result 1
test uc-laser-fence-post "validate_laser_fence_post on empty state" -body { reset_state; ::Checks::validate_laser_fence_post; expr {1} } -result 1
test uc-mind-control "validate_mind_control on empty state" -body { reset_state; ::Checks::validate_mind_control; expr {1} } -result 1
test uc-slowdown-distance "validate_slowdown_distance on empty state" -body { reset_state; ::Checks::validate_slowdown_distance; expr {1} } -result 1
test uc-speed-aircraft-mult "validate_speed_aircraft_mult on empty state" -body { reset_state; ::Checks::validate_speed_aircraft_mult; expr {1} } -result 1
test uc-suicide-aircraft "validate_suicide_aircraft on empty state" -body { reset_state; ::Checks::validate_suicide_aircraft; expr {1} } -result 1

reset_state
set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }