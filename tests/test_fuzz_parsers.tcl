#----------------------------------------------------------------------------------------------------------
# test_fuzz_parsers.tcl - Fuzz tests for load_map_file and load_rules
# Feeds random and malformed input; asserts no crash or hang.
#----------------------------------------------------------------------------------------------------------

package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
set map_dir $script_dir
set tmpdir [file join $map_dir "tests" "_tmp" "test_fuzz_parsers"]
catch {file delete -force $tmpdir}
file mkdir $tmpdir

source [file join $map_dir "constants.tcl"]
source [file join $map_dir "data.tcl"]
source [file join $map_dir "logging.tcl"]
source [file join $map_dir "utils.tcl"]
namespace eval ::MapParser {}
namespace eval ::Rules {}
source [file join $map_dir "map_parser" "core.tcl"]
source [file join $map_dir "map_parser" "load_map.tcl"]
source [file join $map_dir "rules_parser" "core.tcl"]
source [file join $map_dir "rules_parser" "load_rules.tcl"]
if {![info exists ::Data::maperr]} { set ::Data::maperr {} }
set ::Data::logproc ::Logging::logputs_impl

# ------------------------------------------------------------------
# Crypto init (for load_rules fuzz)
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

proc write_file {path content} {
    set fh [open $path w]
    fconfigure $fh -translation binary
    puts -nonewline $fh $content
    close $fh
}

# Random string generator (printable + structural chars).
proc rand_str {len} {
    set chars "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 \t\n\r;=[]"
    set out ""
    for {set i 0} {$i < $len} {incr i} {
        append out [string index $chars [expr {int(rand()*[string length $chars])}]]
    }
    return $out
}

# ------------------------------------------------------------------
# Fuzz: load_map_file with random content (no crash)
# ------------------------------------------------------------------
test fuzz-map-random "load_map_file survives random input" -body {
    set ok 1
    for {set i 0} {$i < 200} {incr i} {
        set n [expr {1 + int(rand()*80)}]
        set content [rand_str $n]
        set p [file join $tmpdir "fuzz_map_$i.map"]
        write_file $p $content
        catch {array unset ::Data::rawmapdata}
        catch {::MapParser::load_map_file $p}
    }
    expr {$ok}
} -result 1

# ------------------------------------------------------------------
# Fuzz: load_map_file with targeted malformed patterns
# ------------------------------------------------------------------
test fuzz-map-malformed "load_map_file survives malformed patterns" -body {
    set patterns {
        ""
        "\n\n\n"
        "["
        "]"
        "[[[[["
        "]]]]]"
        "[A\nB\nC"
        ";;;;;;;;;;;;"
        "[A]\n"
        "[A]\n=\n"
        "[A]\n= = =\n"
        "\[A\]\nName=Test ; unclosed"
        "[A]\nName=\"unterminated"
    }
    set idx 0
    foreach pat $patterns {
        set p [file join $tmpdir "fuzz_pat_$idx.map"]
        write_file $p $pat
        catch {array unset ::Data::rawmapdata}
        catch {::MapParser::load_map_file $p}
        incr idx
    }
    # Large input
    set big [string repeat "A" 100000]
    write_file [file join $tmpdir "fuzz_big.map"] $big
    catch {array unset ::Data::rawmapdata}
    catch {::MapParser::load_map_file [file join $tmpdir "fuzz_big.map"]}
    # Many sections
    set many ""
    for {set i 0} {$i < 5000} {incr i} { append many "\[S$i\]\nK=V\n" }
    write_file [file join $tmpdir "fuzz_many.map"] $many
    catch {array unset ::Data::rawmapdata}
    catch {::MapParser::load_map_file [file join $tmpdir "fuzz_many.map"]}
    expr {1}
} -result 1

# ------------------------------------------------------------------
# Fuzz: load_rules with corrupted .enc bytes
# ------------------------------------------------------------------
proc encrypt_fixture {ini enc} {
    set dll_hash [::Crypto::get_dll_hash]
    set salt_bin [binary format H* $::Crypto::v2_salt]
    set rc [::Crypto::dll_encrypt_ini_with_salt $ini $enc $dll_hash $salt_bin [string length $salt_bin]]
    if {$rc != 0} { error "cannot encrypt fixture $ini (code $rc)" }
    return $enc
}

test fuzz-rules-corrupt "load_rules survives corrupted .enc bytes" -body {
    # Build one valid enc in tests/_tmp (never in original_files/ or the root).
    set ini [file join $tmpdir "fuzz_rules.ini"]
    set fh [open $ini w]; fconfigure $fh -translation binary
    puts -nonewline $fh "\[InfantryTypes\]\n0=E1\n\n\[VehicleTypes\]\n0=HTNK\n\n\[BuildingTypes\]\n0=FACT\n"
    close $fh
    set enc [encrypt_fixture $ini [file join $tmpdir "fuzz_rules.enc"]]
    if {![file exists $enc]} { return 1 }
    # Fuzz: flip random bytes in copies.
    set fh [open $enc rb]
    fconfigure $fh -translation binary
    set data [read $fh]
    close $fh
    set n [string length $data]
    for {set i 0} {$i < 30} {incr i} {
        set copy $data
        # flip ~5 random bytes
        for {set j 0} {$j < 5} {incr j} {
            set pos [expr {int(rand()*$n)}]
            set b [string index $copy $pos]
            # flip a bit
            binary scan $b c val
            set val [expr {$val ^ (1 << int(rand()*8))}]
            set nb [binary format c $val]
            set copy [string replace $copy $pos $pos $nb]
        }
        set out [file join $tmpdir "fuzz_rules_$i.enc"]
        set fh [open $out wb]; fconfigure $fh -translation binary
        puts -nonewline $fh $copy
        close $fh
        catch {::Rules::load_rules $out}
    }
    expr {1}
} -result 1

# ------------------------------------------------------------------
# Fuzz: load_rules with random INI content (encrypted)
# ------------------------------------------------------------------
test fuzz-rules-random "load_rules survives random INI content" -body {
    set dir $tmpdir
    for {set i 0} {$i < 20} {incr i} {
        # Build random-ish INI content.
        set content ""
        set nsec [expr {1 + int(rand()*6)}]
        for {set s 0} {$s < $nsec} {incr s} {
            set secname [rand_str [expr {1+int(rand()*12)}]]
            # strip newlines from section name
            set secname [string map {"\n" "" "\r" ""} $secname]
            append content "\[$secname\]\n"
            set nkv [expr {int(rand()*5)}]
            for {set k 0} {$k < $nkv} {incr k} {
                append content "[rand_str 4]=[rand_str 6]\n"
            }
            append content "\n"
        }
        set ini [file join $dir "fuzz_r_$i.ini"]
        write_file $ini $content
        encrypt_fixture $ini [file join $dir "fuzz_r_$i.enc"]
    }
    for {set i 0} {$i < 20} {incr i} {
        set enc [file join $dir "fuzz_r_$i.enc"]
        if {![file exists $enc]} continue
        catch {::Rules::load_rules $enc}
    }
    expr {1}
} -result 1

set _failed $::tcltest::numTests(Failed)
cleanupTests
if {$_failed} { exit 1 }
