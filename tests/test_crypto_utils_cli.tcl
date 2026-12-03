#----------------------------------------------------------------------------------------------------------
# test_crypto_utils_cli.tcl - CLI integration tests for crypto_utils.tcl
# Runs crypto_utils.tcl in a subprocess and checks exit codes / output.
# Covers: in-memory round-trip self-test, --encrypt-originals --dry-run, usage output.
#----------------------------------------------------------------------------------------------------------

package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
set test_tmpdir [file join $script_dir "tests" "_tmp"]
file mkdir $test_tmpdir
set crypto_util [file join $script_dir "crypto_utils.tcl"]

# --------------------------------------------------------------------------
# Synthetic fixture setup: generate the gitignored game assets (original_files/
# and evamo.enc) on demand so the test suite runs in CI without committing
# copyrighted assets. Files are only created when missing; existing real assets
# are never overwritten.
# --------------------------------------------------------------------------
proc _resolve_operational_salt {} {
    global script_dir
    set s ""
    if {[info exists ::env(INI2MAP_SALT)] && [string trim $::env(INI2MAP_SALT)] ne ""} {
        return [string trim $::env(INI2MAP_SALT)]
    }
    catch {
        source [file join $script_dir "salt.tcl"]
        ::Salt::set_scope "momt"
        set r [::Salt::read_registry]
        if {$r ne ""} { set s $r }
    }
    if {$s eq ""} {
        catch {
            set cfg [source [file join $script_dir "settings.cfg"]]
            if {[dict exists $cfg v2_salt]} { set s [dict get $cfg v2_salt] }
        }
    }
    return $s
}

# Ensure original_files/Mental Omega/ exists with a couple of tiny inputs.
set _fix_root [file join $script_dir "original_files"]
set _fix_dir [file join $_fix_root "Mental Omega"]
file mkdir $_fix_dir
foreach {_fix_name _fix_body} {sample.ini "sample fixture data" evamo.ini "evamo fixture data"} {
    set _fix_path [file join $_fix_dir $_fix_name]
    if {![file exists $_fix_path]} {
        set _fh [open $_fix_path w]
        fconfigure $_fh -translation binary
        puts -nonewline $_fh $_fix_body
        close $_fh
    }
}

# Generate evamo.enc (encrypted with the operational salt) if it is missing,
# so --check-salt smoke decrypt and cu-decrypt-buffer-v2 have a real target.
set _setup_salt [_resolve_operational_salt]
if {![file exists [file join $script_dir "evamo.enc"]] && $_setup_salt ne ""} {
    set _tclsh [info nameofexecutable]
    catch { exec $_tclsh [file join $script_dir "crypto_utils.tcl"] --encrypt-originals --salt $_setup_salt 2>@1 }
}

# Salt availability constraint.
tcltest::testConstraint salt_available 0
set _salt_available 0
if {$_setup_salt ne ""} { set _salt_available 1 }
tcltest::testConstraint salt_available $_salt_available

# original_files/ is now always populated by the setup above.
tcltest::testConstraint original_files_available 1

proc run_crypto_utils {args} {
    global crypto_util
    set tclsh [info nameofexecutable]
    set output ""
    set code 0
    if {[catch {
        set output [exec $tclsh $crypto_util {*}$args 2>@1]
    } err]} {
        # exec throws when exit code != 0; extract output and code
        set output $err
        set code 1
        if {[dict exists $::errorCode CHILDSTATUS]} {
            set status [dict get $::errorCode CHILDSTATUS]
            set code [lindex $status 2]
        } elseif {[string match "*child killed*" $err] || [string match "*exit*" $err]} {
            set code 1
        }
    }
    return [list $code $output]
}

# --------------------------------------------------------------------------
# Test 1: no arguments runs round-trip self-test successfully
# --------------------------------------------------------------------------
test cu-roundtrip "no args runs round-trip self-test" -body {
    lassign [run_crypto_utils] code output
    list $code [string match "*Round-trip test PASSED*" $output]
} -result {0 1}

# --------------------------------------------------------------------------
# Test 2: --encrypt-originals --dry-run reports every original file
# (original_files/<variant>/*.ini + *.idx - counted recursively)
# --------------------------------------------------------------------------
proc count_original_files {} {
    set root [file join $::script_dir "original_files"]
    set n [llength [glob -nocomplain -directory $root -types f *]]
    foreach d [glob -nocomplain -directory $root -types d *] {
        incr n [llength [glob -nocomplain -directory $d -types f *]]
    }
    return $n
}

# Distinct output names: shared files (audio_*.idx) collide on their basename
# and overwrite each other, so the written .enc count is lower than the input count.
proc count_unique_enc_names {} {
    set root [file join $::script_dir "original_files"]
    set names {}
    foreach f [glob -nocomplain -directory $root -types f *] {
        dict set names [file rootname [file tail $f]] 1
    }
    foreach d [glob -nocomplain -directory $root -types d *] {
        foreach f [glob -nocomplain -directory $d -types f *] {
            dict set names [file rootname [file tail $f]] 1
        }
    }
    return [dict size $names]
}

test cu-dry-run "encrypt-originals dry-run lists all original files" -body {
    set n [count_original_files]
    set fixed "00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff"
    lassign [run_crypto_utils --encrypt-originals --dry-run --salt $fixed] code output
    list $code [string match "*$n ok, 0 failed*" $output] [string match "*sample.ini*" $output]
} -result {0 1 1}

# --------------------------------------------------------------------------
# Test 3: dry-run does not write anything
# --------------------------------------------------------------------------
test cu-dry-run-no-write "dry-run writes no .enc files" -body {
    set outdir [file join $test_tmpdir "momt_dryrun_out"]
    file delete -force $outdir
    file mkdir $outdir
    set fixed "00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff"
    lassign [run_crypto_utils --encrypt-originals --dry-run --salt $fixed --out $outdir] code output
    set written [llength [glob -nocomplain -directory $outdir *]]
    file delete -force $outdir
    list $code $written
} -result {0 0}

# --------------------------------------------------------------------------
# Test 4: encrypt + verify round-trip of a produced file
# --------------------------------------------------------------------------
test cu-encrypt-verify "encrypt-originals to temp dir, decryptable output" -body {
    set outdir [file join $test_tmpdir "momt_enc_out"]
    file delete -force $outdir
    set fixed "00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff"
    lassign [run_crypto_utils --encrypt-originals --salt $fixed --out $outdir] code output
    set produced [llength [glob -nocomplain -directory $outdir *.enc]]
    set expected [count_unique_enc_names]
    # Verify a small file: evamo.enc should decrypt back to evamo.ini via decrypt_helper
    set ok 0
    if {$code == 0 && $produced == $expected} {
        set helper [file join [file dirname [info script]] ".." "decrypt_helper.tcl"]
        set helper [file normalize $helper]
        set dec_file [file join $test_tmpdir "momt_enc_out_evamo.bin"]
        set tclsh [info nameofexecutable]
        catch {
            exec cmd /c "$tclsh $helper --salt 00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff [file dirname $helper] $outdir/evamo.enc > $dec_file 2>nul"
        }
        if {[file exists $dec_file]} {
            set fh [open $dec_file r]
            fconfigure $fh -translation binary
            set raw [read $fh]
            close $fh
            if {[string length $raw] > 4} {
                binary scan [string range $raw 0 3] i len
                set payload [string range $raw 4 end]
                set orig_fh [open [file join [file dirname $helper] "original_files" "Mental Omega" "evamo.ini"] r]
                fconfigure $orig_fh -translation binary
                set orig [read $orig_fh]
                close $orig_fh
                set ok [expr {$len == [string length $orig] && $payload eq $orig}]
            }
            file delete -force $dec_file
        }
    }
    file delete -force $outdir
    list $code [expr {$produced == $expected}] $ok
} -result {0 1 1}

# --------------------------------------------------------------------------
# Test 5: usage text with all options is printed (and exit code is 1)
# when no files and no --encrypt-originals mode are given
# --------------------------------------------------------------------------
test cu-usage "usage text shown when no files and no mode" -body {
    # --out is a valid flag, so parsing succeeds but files stay empty -> usage path
    lassign [run_crypto_utils --out [file join $test_tmpdir "momt_usage_out"]] code output
    list $code \
        [string match "*Usage: tclsh crypto_utils.tcl*" $output] \
        [string match "*--encrypt-originals*" $output] \
        [string match "*--salt <hex>*" $output] \
        [string match "*--dry-run*" $output] \
        [string match "*--force*" $output]
} -result {1 1 1 1 1 1}

# --------------------------------------------------------------------------
# Test 6: decrypt_buffer_v2 still works after the round-trip self-test
# (regression: a buggy self-test native call corrupts the heap
# and crashes every subsequent native call)
# --------------------------------------------------------------------------
test cu-decrypt-buffer-v2 "decrypt_buffer_v2 works after round-trip self-test" -constraints salt_available -body {
    source $crypto_util
    # Operational salt: env > HKCU registry (scoped) > carrier > settings.cfg
    set salt ""
    if {[info exists ::env(INI2MAP_SALT)] && [string trim $::env(INI2MAP_SALT)] ne ""} {
        set salt [string trim $::env(INI2MAP_SALT)]
    }
    if {$salt eq "" && [llength [info procs ::Salt::resolve_from_cfg]]} {
        set salt [::Salt::resolve_from_cfg [file join $script_dir "settings.cfg"]]
    }
    if {$salt eq ""} {
        catch {set salt [dict get [source [file join $script_dir "settings.cfg"]] v2_salt]}
    }
    if {$salt eq ""} { error "no operational V2 salt available (env/registry/settings.cfg)" }
    set dec [decrypt_buffer_v2 [file join $script_dir "evamo.enc"] $salt]
    set fh [open [file join $script_dir "original_files" "Mental Omega" "evamo.ini"] r]
    fconfigure $fh -translation binary
    set orig [read $fh]
    close $fh
    expr {$dec ne "" && $dec eq $orig}
} -result 1

# --------------------------------------------------------------------------
# Test 7: --make-carrier writes an obfuscated carrier bound to scope + dll hash
# --------------------------------------------------------------------------
test cu-make-carrier "make-carrier writes a carrier1 payload" -body {
    set out [file join $test_tmpdir "momt_carrier_test.cfg"]
    file delete -force $out
    set fixed "00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff"
    lassign [run_crypto_utils --make-carrier --scope unittest --carrier-out $out --salt $fixed] code output
    set exists [file exists $out]
    set payload ""
    if {$exists} {
        set fh [open $out r]
        while {[gets $fh line] >= 0} {
            set t [string trim $line]
            if {[regexp {^carrier1\s+([0-9a-fA-F]+)$} $t -> hex]} { set payload $hex }
        }
        close $fh
    }
    # The payload must decode back to the salt with scope + settings.cfg DLL hash
    source [file join $script_dir "salt.tcl"]
    set ::Salt::scope "unittest"
    set ::Salt::scope_explicit 1
    set dllh ""
    catch {set dllh [dict get [source [file join $script_dir "settings.cfg"]] crypto_dll_expected_hash]}
    set decoded [::Salt::decode_carrier $payload $dllh]
    file delete -force $out
    list $code $exists [expr {$decoded eq $fixed}] [string match "*Carrier written*" $output]
} -result {0 1 1 1}

# --------------------------------------------------------------------------
# Test 8: --check-salt succeeds when a salt is available
# --------------------------------------------------------------------------
test cu-check-salt-ok "check-salt succeeds when a salt is available" -constraints salt_available -body {
    lassign [run_crypto_utils --check-salt] code output
    list $code [string match "*Salt OK:*" $output]
} -result {0 1}

# --------------------------------------------------------------------------
# Test 9: --check-salt aborts on a DLL hash mismatch (preflight must not be
# silent: the ABORT line is printed before exit)
# --------------------------------------------------------------------------
test cu-check-salt-bad-hash "verify_dll_hash fails on a DLL hash mismatch" -body {
    # Run in-process so settings.cfg is never mutated: override crypto_config_value.
    if {![llength [info procs verify_dll_hash]]} { source $crypto_util }

    set had_ccv [llength [info procs crypto_config_value]]
    if {$had_ccv} { rename crypto_config_value ::_ccv_backup }
    try {
        proc crypto_config_value {key} {
            if {$key eq "crypto_dll_expected_hash"} {
                return "0000000000000000000000000000000000000000000000000000000000000000"
            }
            if {[llength [info procs ::_ccv_backup]]} { return [::_ccv_backup $key] }
            return ""
        }
        verify_dll_hash 0
    } finally {
        catch { rename crypto_config_value "" }
        if {$had_ccv} { catch { rename ::_ccv_backup crypto_config_value } }
    }
} -result 0

# --------------------------------------------------------------------------
# Test 10: --check-salt aborts when no salt is available for the scope
# --------------------------------------------------------------------------
test cu-check-salt-missing-salt "check-salt aborts when no salt for scope" -body {
    # Unset INI2MAP_SALT in this process so the subprocess cannot resolve a
    # salt from env (mirroring a scope with no registry/carrier/settings entry).
    set _had_env 0
    if {[info exists ::env(INI2MAP_SALT)]} { set _had_env 1; set _saved_env $::env(INI2MAP_SALT); unset ::env(INI2MAP_SALT) }
    try {
        lassign [run_crypto_utils --check-salt --scope __nope__] code output
    } finally {
        if {$_had_env} { set ::env(INI2MAP_SALT) $_saved_env }
    }
    list $code [string match "*PREFLIGHT FAILED*" $output]
} -result {1 1}

# --------------------------------------------------------------------------
# Cleanup and run
# --------------------------------------------------------------------------
cleanupTests
