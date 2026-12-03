#----------------------------------------------------------------------------------------------------------
# test_rules_parser_loadrules.tcl - Edge-case tests for ::Rules::load_rules
#----------------------------------------------------------------------------------------------------------

package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
set map_dir $script_dir
set tmpdir [file join $map_dir "tests" "_tmp"]
file mkdir $tmpdir

# ------------------------------------------------------------------
# Source required modules
# ------------------------------------------------------------------
source [file join $map_dir "constants.tcl"]
source [file join $map_dir "data.tcl"]
source [file join $map_dir "logging.tcl"]
source [file join $map_dir "utils.tcl"]
namespace eval ::MapParser {}
namespace eval ::Rules {}
source [file join $map_dir "map_parser" "core.tcl"]
source [file join $map_dir "rules_parser" "core.tcl"]
source [file join $map_dir "rules_parser" "load_rules.tcl"]

# ------------------------------------------------------------------
# Crypto init
# ------------------------------------------------------------------
lappend auto_path [file join $map_dir "others" "ffidl"] [file join $map_dir "others" "sha256"]
package require Ffidl
package require sha256
set ::app_dir $map_dir
if {![info exists ::crypto_dll_expected_hash]} {
    set ::crypto_dll_expected_hash [string tolower [::sha2::sha256 -hex [read [open [file join $map_dir "CryptoVisionLib_xp.dll"] rb]]]]
}
source [file join $map_dir "crypto.tcl"]
set ::Crypto::v2_salt ""
catch {source [file join $map_dir "salt.tcl"]}
if {[llength [info procs ::Salt::resolve_from_cfg]]} {
    catch {set ::Crypto::v2_salt [::Salt::resolve_from_cfg [file join $map_dir "settings.cfg"]]}
}
if {$::Crypto::v2_salt eq "" && [info exists ::env(INI2MAP_SALT)] && [string trim $::env(INI2MAP_SALT)] ne ""} {
    set ::Crypto::v2_salt [string trim $::env(INI2MAP_SALT)]
}
if {$::Crypto::v2_salt eq ""} {
    set ::Crypto::v2_salt "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
}
::Crypto::init
set ::Data::logproc ::Logging::logputs_impl

# ------------------------------------------------------------------
# Helper: write a rules INI file under original_files/Mental Omega/
# ------------------------------------------------------------------
proc write_rules_ini {name content} {
    global map_dir
    set dir [file join $map_dir "original_files" "Mental Omega"]
    file mkdir $dir
    set path [file join $dir $name]
    set fh [open $path w]
    fconfigure $fh -translation binary
    puts -nonewline $fh $content
    close $fh
    return $path
}

# Generate synthetic rules INI variants (unique names to avoid collisions).
set variants {
    {ok "[InfantryTypes]\n0=E1\n1=ADOG\n\n[VehicleTypes]\n0=HTNK\n\n[BuildingTypes]\n0=FACT\n\n[Warheads]\n0=SA\n\n[Projectiles]\n0=Invisible\n"}
    {no_inf "[VehicleTypes]\n0=HTNK\n\n[BuildingTypes]\n0=FACT\n"}
    {no_veh "[InfantryTypes]\n0=E1\n\n[BuildingTypes]\n0=FACT\n"}
    {no_bld "[InfantryTypes]\n0=E1\n\n[VehicleTypes]\n0=HTNK\n"}
    {dup_section "[InfantryTypes]\n0=E1\n\n[InfantryTypes]\n1=ADOG\n\n[VehicleTypes]\n0=HTNK\n\n[BuildingTypes]\n0=FACT\n"}
    {dup_unit "[InfantryTypes]\n0=E1\n1=E1\n\n[VehicleTypes]\n0=HTNK\n\n[BuildingTypes]\n0=FACT\n"}
    {no_aircraft "[InfantryTypes]\n0=E1\n\n[VehicleTypes]\n0=HTNK\n\n[BuildingTypes]\n0=FACT\n"}
    {no_warheads "[InfantryTypes]\n0=E1\n\n[VehicleTypes]\n0=HTNK\n\n[BuildingTypes]\n0=FACT\n"}
    {country "[InfantryTypes]\n0=E1\n\n[VehicleTypes]\n0=HTNK\n\n[BuildingTypes]\n0=FACT\n\n[Countries]\n0=Americans\n1=Soviets\n"}
    {empty ""}
}
set vlist {
    {ok "[InfantryTypes]\n0=E1\n1=ADOG\n\n[VehicleTypes]\n0=HTNK\n\n[BuildingTypes]\n0=FACT\n\n[Warheads]\n0=SA\n\n[Projectiles]\n0=Invisible\n"}
    {no_inf "[VehicleTypes]\n0=HTNK\n\n[BuildingTypes]\n0=FACT\n"}
    {no_veh "[InfantryTypes]\n0=E1\n\n[BuildingTypes]\n0=FACT\n"}
    {no_bld "[InfantryTypes]\n0=E1\n\n[VehicleTypes]\n0=HTNK\n"}
    {dup_section "[InfantryTypes]\n0=E1\n\n[InfantryTypes]\n1=ADOG\n\n[VehicleTypes]\n0=HTNK\n\n[BuildingTypes]\n0=FACT\n"}
    {dup_unit "[InfantryTypes]\n0=E1\n1=E1\n\n[VehicleTypes]\n0=HTNK\n\n[BuildingTypes]\n0=FACT\n"}
    {no_aircraft "[InfantryTypes]\n0=E1\n\n[VehicleTypes]\n0=HTNK\n\n[BuildingTypes]\n0=FACT\n"}
    {no_warheads "[InfantryTypes]\n0=E1\n\n[VehicleTypes]\n0=HTNK\n\n[BuildingTypes]\n0=FACT\n"}
    {country "[InfantryTypes]\n0=E1\n\n[VehicleTypes]\n0=HTNK\n\n[BuildingTypes]\n0=FACT\n\n[Countries]\n0=Americans\n1=Soviets\n"}
    {empty ""}
}
foreach pair $vlist {
    set tag [lindex $pair 0]
    set content [lindex $pair 1]
    write_rules_ini "t_rules_${tag}.ini" $content
}

# Encrypt all at once.
set _tclsh [info nameofexecutable]
catch { exec $_tclsh [file join $map_dir "crypto_utils.tcl"] --encrypt-originals --salt $::Crypto::v2_salt 2>@1 }

# Helper to get enc path.
proc rules_enc {tag} {
    global map_dir
    return [file join $map_dir "t_rules_${tag}.enc"]
}

# ------------------------------------------------------------------
# Missing file
# ------------------------------------------------------------------
test rules-missing "missing file returns error" -body {
    catch {::Rules::load_rules [file join $tmpdir "no_such.enc"]} err
    set err
} -match glob -result "Cannot decrypt*"

# ------------------------------------------------------------------
# Valid minimal
# ------------------------------------------------------------------
test rules-ok "valid minimal rules returns 1" -body {
    set enc [rules_enc ok]
    if {![file exists $enc]} { error "SKIP: no enc" }
    ::Logging::reset_counts
    set rc [::Rules::load_rules $enc]
    expr {$rc == 1}
} -result 1

test rules-ok-counts "infantry/vehicles/buildings populated" -body {
    set enc [rules_enc ok]
    if {![file exists $enc]} { error "SKIP: no enc" }
    expr {[array size ::Data::infantry] >= 2 && [array size ::Data::vehicles] >= 1 && [array size ::Data::buildings] >= 1}
} -result 1

# ------------------------------------------------------------------
# Missing required sections -> errors
# ------------------------------------------------------------------
test rules-no-inf "missing InfantryTypes returns error" -body {
    set enc [rules_enc no_inf]
    if {![file exists $enc]} { error "SKIP: no enc" }
    ::Logging::reset_counts
    catch {::Rules::load_rules $enc} err
    set err
} -match glob -result "*Failed to load any InfantryTypes*"

test rules-no-veh "missing VehicleTypes returns error" -body {
    set enc [rules_enc no_veh]
    if {![file exists $enc]} { error "SKIP: no enc" }
    ::Logging::reset_counts
    catch {::Rules::load_rules $enc} err
    set err
} -match glob -result "*Failed to load any VehicleTypes*"

test rules-no-bld "missing BuildingTypes returns error" -body {
    set enc [rules_enc no_bld]
    if {![file exists $enc]} { error "SKIP: no enc" }
    ::Logging::reset_counts
    catch {::Rules::load_rules $enc} err
    set err
} -match glob -result "*Failed to load any BuildingTypes*"

# ------------------------------------------------------------------
# Optional sections -> warnings only
# ------------------------------------------------------------------
test rules-no-aircraft "missing AircraftTypes warns but does not error" -body {
    set enc [rules_enc no_aircraft]
    if {![file exists $enc]} { error "SKIP: no enc" }
    ::Logging::reset_counts
    set rc [::Rules::load_rules $enc]
    expr {$rc == 1 && $::Logging::warning_count >= 1}
} -result 1

test rules-no-warheads "missing Warheads warns but does not error" -body {
    set enc [rules_enc no_warheads]
    if {![file exists $enc]} { error "SKIP: no enc" }
    ::Logging::reset_counts
    set rc [::Rules::load_rules $enc]
    expr {$rc == 1 && $::Logging::warning_count >= 1}
} -result 1

# ------------------------------------------------------------------
# Duplicate section -> warning
# ------------------------------------------------------------------
test rules-dup-section "duplicate section warns" -body {
    set enc [rules_enc dup_section]
    if {![file exists $enc]} { error "SKIP: no enc" }
    ::Logging::reset_counts
    set rc [::Rules::load_rules $enc]
    expr {$rc == 1 && $::Logging::warning_count >= 1}
} -result 1

# ------------------------------------------------------------------
# Duplicate unit -> warning
# ------------------------------------------------------------------
test rules-dup-unit "duplicate InfantryType warns" -body {
    set enc [rules_enc dup_unit]
    if {![file exists $enc]} { error "SKIP: no enc" }
    ::Logging::reset_counts
    set rc [::Rules::load_rules $enc]
    expr {$rc == 1 && $::Logging::warning_count >= 1}
} -result 1

# ------------------------------------------------------------------
# Country counting
# ------------------------------------------------------------------
test rules-country-count "country count is set" -body {
    set enc [rules_enc country]
    if {![file exists $enc]} { error "SKIP: no enc" }
    ::Logging::reset_counts
    ::Rules::load_rules $enc
    set ::Data::countrycnt
} -result 2

# ------------------------------------------------------------------
# allunits/allobjects populated
# ------------------------------------------------------------------
test rules-allunits "allunits contains infantry and vehicles" -body {
    set enc [rules_enc ok]
    if {![file exists $enc]} { error "SKIP: no enc" }
    ::Rules::load_rules $enc
    expr {[info exists ::Data::allunits(E1)] && [info exists ::Data::allunits(HTNK)]}
} -result 1

cleanupTests