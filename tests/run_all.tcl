#----------------------------------------------------------------------------------------------------------
# run_all.tcl - Test suite runner for INI2MAP Tester
#----------------------------------------------------------------------------------------------------------
# Runs every tests/test_*.tcl in a separate tclsh process, parses the tcltest summary
# line and reports a single overall result.
#
#   Usage: tclsh86 tests/run_all.tcl [-v] [-k <substring>]
#     -v             show output of every test file (default: only failures)
#     -k <substring> run only files whose name contains <substring>
#
# Asset guard: the game data tests validate is read-only for the suite. The real
# INI sources under original_files/ and the *.enc assets in the project root may
# be re-encrypted by hand, but never by a test: a fixture written there silently
# changes what every later run sees and the damage stays in the working tree.
# The guard snapshots both locations before the first test file runs and fails
# the suite when anything was created, modified or deleted.
#
# Exit code: 0 = all tests passed, 1 = at least one failure (or an asset change).
#----------------------------------------------------------------------------------------------------------

set script_dir [file dirname [file normalize [info script]]]
set root_dir   [file dirname $script_dir]
set tclsh      [info nameofexecutable]

set verbose 0
set filter  ""
for {set i 0} {$i < [llength $argv]} {incr i} {
    set arg [lindex $argv $i]
    if {$arg eq "-v"} {
        set verbose 1
    } elseif {$arg eq "-k" && [expr {$i + 1}] < [llength $argv]} {
        incr i
        set filter [lindex $argv $i]
    } else {
        puts "Usage: tclsh86 tests/run_all.tcl \[-v\] \[-k <substring>\]"
        exit 2
    }
}

#----------------------------------------------------------------------------------------------------------
# Asset guard - see the header comment
#----------------------------------------------------------------------------------------------------------
# Content signature: size plus CRC32 (zlib is part of the bundled tclkit and is
# fast enough to hash every watched file). Falls back to size+mtime without it.
set asset_guard_zlib [expr {![catch {package require zlib}]}]

proc asset_guard_signature {path} {
    global asset_guard_zlib
    if {[catch {
        set fh [open $path rb]
        fconfigure $fh -translation binary
        set data [read $fh]
        close $fh
    } err]} {
        return "unreadable"
    }
    if {$asset_guard_zlib} {
        return "[string length $data]:[zlib crc32 $data]"
    }
    return "[string length $data]:[file mtime $path]"
}

proc asset_guard_relpath {path root_dir} {
    set root [string map {\\ /} [file normalize $root_dir]]
    set full [string map {\\ /} [file normalize $path]]
    set prefix "$root/"
    if {[string first $prefix $full] == 0} {
        return [string range $full [string length $prefix] end]
    }
    return $full
}

# Snapshot: every file under original_files/ (any depth) and *.enc in the root.
proc asset_guard_snapshot {root_dir} {
    set snap [dict create]
    set stack [list [file join $root_dir "original_files"]]
    while {[llength $stack] > 0} {
        set dir [lindex $stack end]
        set stack [lrange $stack 0 end-1]
        if {![file isdirectory $dir]} { continue }
        foreach entry [glob -nocomplain -directory $dir -types {f d} *] {
            if {[file isdirectory $entry]} {
                lappend stack $entry
            } else {
                dict set snap [asset_guard_relpath $entry $root_dir] \
                    [asset_guard_signature $entry]
            }
        }
    }
    foreach enc [glob -nocomplain -directory $root_dir -types f *.enc] {
        dict set snap [asset_guard_relpath $enc $root_dir] \
            [asset_guard_signature $enc]
    }
    return $snap
}

proc asset_guard_diff {before after} {
    set problems {}
    foreach key [lsort [dict keys $before]] {
        if {![dict exists $after $key]} {
            lappend problems "deleted:  $key"
        } elseif {[dict get $after $key] ne [dict get $before $key]} {
            lappend problems "modified: $key"
        }
    }
    foreach key [lsort [dict keys $after]] {
        if {![dict exists $before $key]} {
            lappend problems "created:  $key"
        }
    }
    return $problems
}

# Clean any stale workspace from a previous (possibly crashed) run before we start,
# so leftover files in tests/_tmp cannot leak into this run or be mistaken for
# output of the current one. Kept for inspection when tests fail (see below).
foreach _stale [list [file join $script_dir "_tmp"]                     [file join $script_dir "tests" "_tmp"]                     [file join $root_dir "_tmp"]] {
    if {[file isdirectory $_stale]} { catch {file delete -force $_stale} }
}
unset _stale

set assets_before [asset_guard_snapshot $root_dir]

set files [lsort [glob -nocomplain [file join $script_dir "test_*.tcl"]]]
if {$filter ne ""} {
    set filtered {}
    foreach f $files {
        if {[string match "*$filter*" [file tail $f]]} { lappend filtered $f }
    }
    set files $filtered
}
if {[llength $files] == 0} {
    puts "No test files found in $script_dir"
    exit 2
}

set summary_re {Total\s+(\d+)\s+Passed\s+(\d+)\s+Skipped\s+(\d+)\s+Failed\s+(\d+)}

set total_tests 0
set total_passed 0
set total_skipped 0
set total_failed 0
set files_ok 0
set files_bad 0
set files_plain 0
set start_ms [clock milliseconds]
set failures {}
# Standalone script tests may report that a check did not run at all (hidden
# without -v); collect those lines so the summary always shows them.
set notices {}

foreach f $files {
    set name [file tail $f]
    set output ""
    set exit_code 0
    # 2>@1 merges stderr into stdout so exec only throws on a non-zero exit code
    if {[catch {set output [exec -- $tclsh $f 2>@1]} exec_err]} {
        # exec throws when the child exits non-zero; the error message carries its output
        set output $exec_err
        # exec appends "child process exited abnormally" - keep it out of the report
        regsub {\nchild process exited abnormally$} $output "" output
        set exit_code 1
    }

    # Standalone script tests (no tcltest summary) must not report error markers
    set suspicious [regexp {(^|\n)[^\n]*(FAILED|ERROR:|LOAD ERROR|PACKAGE ERROR)} $output]
    foreach line [split $output \n] {
        if {[regexp {(NOTHING VERIFIED|NOTE: skipped )} $line]} {
            set text [string trim $line]
            regsub {^=== } $text "" text
            regsub { ===$} $text "" text
            lappend notices "$name: $text"
        }
    }
    if {$verbose || $exit_code != 0 || $suspicious} {
        puts "----- $name -----"
        puts $output
        puts "-----"
    }

    set matched [regexp -all $summary_re $output]
    if {$matched > 0} {
        # A file may run several tcltest batches - sum them up
        set nums [regexp -all -inline $summary_re $output]
        set ftot 0; set fpass 0; set fskip 0; set ffail 0
        foreach {all t p s fl} $nums {
            incr ftot $t; incr fpass $p; incr fskip $s; incr ffail $fl
        }
        incr total_tests $ftot
        incr total_passed $fpass
        incr total_skipped $fskip
        incr total_failed $ffail
        if {$ffail > 0 || $exit_code != 0} {
            incr files_bad
            lappend failures "$name ($ffail failed)"
        } else {
            incr files_ok
        }
    } elseif {$exit_code == 0 && !$suspicious} {
        # Standalone script test (no tcltest summary) that exited cleanly
        incr files_plain
        incr files_ok
    } else {
        incr files_bad
        lappend failures "$name (script error)"
    }
}

set elapsed [expr {[clock milliseconds] - $start_ms}]

# Shared workspace used by the test files (_tmp): drop it after a fully green
# run, keep it for inspection when something failed
set tmp_dir [file join $script_dir "_tmp"]
if {[file isdirectory $tmp_dir]} {
    if {$files_bad == 0} {
        catch {file delete -force $tmp_dir}
    } else {
        puts "Note: keeping $tmp_dir for inspection (test failures reported below)"
    }
}

# Compare the game data against the snapshot taken before the first test file.
set asset_problems [asset_guard_diff $assets_before \
    [asset_guard_snapshot $root_dir]]

puts ""
puts "=============================================="
puts [format "  Files:  %d ok, %d failed  (%d total)" $files_ok $files_bad [llength $files]]
if {$files_plain > 0} {
    puts [format "          %d standalone script tests" $files_plain]
}
puts [format "  Tests:  %d total, %d passed, %d skipped, %d failed" \
    $total_tests $total_passed $total_skipped $total_failed]
puts [format "  Time:   %.1f s" [expr {$elapsed / 1000.0}]]
if {[llength $notices] > 0} {
    puts "----------------------------------------------"
    puts "  NOTICES (checks that did not run):"
    foreach msg $notices { puts "    - $msg" }
}
if {[llength $failures] > 0} {
    puts "----------------------------------------------"
    puts "  FAILED:"
    foreach msg $failures { puts "    - $msg" }
}
if {[llength $asset_problems] > 0} {
    puts "----------------------------------------------"
    puts "  ASSET GUARD FAILED: the tests touched game data"
    puts "  original_files/ and *.enc in the project root are read-only for tests;"
    puts "  write fixtures to tests/_tmp instead. Changes found:"
    foreach msg $asset_problems { puts "    - $msg" }
}
puts "=============================================="

exit [expr {($files_bad > 0 || [llength $asset_problems] > 0) ? 1 : 0}]
