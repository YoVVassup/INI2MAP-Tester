package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
set map_dir $script_dir

source [file join $map_dir "constants.tcl"]
source [file join $map_dir "data.tcl"]
source [file join $map_dir "logging.tcl"]
source [file join $map_dir "utils.tcl"]
namespace eval ::MapParser {}
namespace eval ::Rules {}
source [file join $map_dir "map_parser" "core.tcl"]
if {![info exists ::Data::maperr]} { set ::Data::maperr {} }
set ::Data::logproc ::Logging::logputs_impl
source [file join $map_dir "map_parser" "load_map.tcl"]
source [file join $map_dir "rules_parser" "core.tcl"]
source [file join $map_dir "rules_parser" "load_rules.tcl"]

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
set _crypto_ok [::Crypto::init]

set _tmpdir [file join $map_dir "tests" "_tmp" "test_includes_enc_e2e"]
catch {file delete -force $_tmpdir}
file mkdir $_tmpdir

# Plain include source
set _inc_ini [file join $_tmpdir "fan_rules.ini"]
set fh [open $_inc_ini w]
puts $fh "\[FanSection\]"
puts $fh "FanKey=FanValue"
close $fh

# Encrypt include -> .enc
set _inc_enc [file join $_tmpdir "fan_rules.enc"]
set _dll_hash [::Crypto::get_dll_hash]
set _salt_bin [binary format H* $::Crypto::v2_salt]
set _rc_inc [::Crypto::dll_encrypt_ini_with_salt $_inc_ini $_inc_enc $_dll_hash $_salt_bin [string length $_salt_bin]]

# Main rules file with [#include] pointing at the encrypted include
set _main_ini [file join $_tmpdir "rules.ini"]
set fh [open $_main_ini w]
puts $fh "\[InfantryTypes\]"
puts $fh "0=DUMMYI"
puts $fh ""
puts $fh "\[VehicleTypes\]"
puts $fh "0=DUMMYV"
puts $fh ""
puts $fh "\[BuildingTypes\]"
puts $fh "0=DUMMYB"
puts $fh ""
puts $fh "\[Warheads\]"
puts $fh "0=SA"
puts $fh ""
puts $fh "\[Projectiles\]"
puts $fh "0=Invisible"
puts $fh ""
puts $fh "\[#include\]"
puts $fh "1=fan_rules.enc"
puts $fh ""
puts $fh "\[General\]"
puts $fh "Name=EncIncludeTest"
close $fh

set _main_enc [file join $_tmpdir "rules.enc"]
set _rc_main [::Crypto::dll_encrypt_ini_with_salt $_main_ini $_main_enc $_dll_hash $_salt_bin [string length $_salt_bin]]

test e2e-includes-enc "Encrypted include is decrypted and merged" -body {
    if {$_rc_inc != 0 || $_rc_main != 0} { error "encrypt failed" }
    foreach arr {infantry vehicles aircraft buildings warheads projectiles countries} {
        catch {array unset ::Data::$arr}
    }
    catch {array unset ::Data::rulesdata}
    ::Rules::load_rules $_main_enc
    if {![info exists ::Data::rulesdata(FanSection)]} { return 0 }
    set lines $::Data::rulesdata(FanSection)
    set has 0
    foreach l $lines {
        if {$l eq "FanKey=FanValue"} { set has 1 }
    }
    return $has
} -result 1

set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }