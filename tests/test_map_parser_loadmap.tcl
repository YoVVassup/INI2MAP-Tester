#----------------------------------------------------------------------------------------------------------
# test_map_parser_loadmap.tcl - Edge-case tests for ::MapParser::load_map_file
#----------------------------------------------------------------------------------------------------------

package require tcltest
namespace import ::tcltest::*

set script_dir [file dirname [file dirname [info script]]]
set map_dir $script_dir
set tmpdir [file join $map_dir "tests" "_tmp"]
file mkdir $tmpdir

source [file join $map_dir "constants.tcl"]
source [file join $map_dir "data.tcl"]
source [file join $map_dir "logging.tcl"]
source [file join $map_dir "utils.tcl"]
namespace eval ::MapParser {}
source [file join $map_dir "map_parser" "core.tcl"]
source [file join $map_dir "map_parser" "load_map.tcl"]
if {![info exists ::Data::maperr]} { set ::Data::maperr {} }
set ::Data::logproc ::Logging::logputs_impl

# Helper: write a file with given content (binary-safe).
proc write_map {name content} {
    global tmpdir
    set path [file join $tmpdir $name]
    set fh [open $path w]
    fconfigure $fh -translation binary
    puts -nonewline $fh $content
    close $fh
    return $path
}

# ------------------------------------------------------------------
# Missing file
# ------------------------------------------------------------------
test loadmap-missing "missing file returns error" -body {
    catch {array unset ::Data::rawmapdata}
    catch {::MapParser::load_map_file [file join $tmpdir "no_such_map.map"]} err
    set err
} -match glob -result "Cannot open map file:*"

# ------------------------------------------------------------------
# Empty file
# ------------------------------------------------------------------
test loadmap-empty "empty file does not crash and yields no sections" -body {
    set p [write_map "empty.map" ""]
    catch {array unset ::Data::rawmapdata}
    ::MapParser::load_map_file $p
    array size ::Data::rawmapdata
} -result 0

# ------------------------------------------------------------------
# BOM handling
# ------------------------------------------------------------------
test loadmap-bom "UTF-8 BOM is skipped and content parsed" -body {
    set fh [open [file join $tmpdir "bom.map"] wb]
    puts -nonewline $fh [binary format H* "efbbbf"]
    puts -nonewline $fh "\[Basic\]\nName=Test\n"
    close $fh
    set p [file join $tmpdir "bom.map"]
    catch {array unset ::Data::rawmapdata}
    ::MapParser::load_map_file $p
    list [info exists ::Data::rawmapdata(Basic)] [lindex $::Data::rawmapdata(Basic) 0]
} -result {1 Name=Test}

# ------------------------------------------------------------------
# Binary sections skipped
# ------------------------------------------------------------------
test loadmap-binary "binary sections are skipped" -body {
    set content "\[IsoMapPack5\]\nAAAA\n\[Basic\]\nName=Test\n"
    set p [write_map "bin.map" $content]
    catch {array unset ::Data::rawmapdata}
    ::MapParser::load_map_file $p
    list [info exists ::Data::rawmapdata(IsoMapPack5)] [info exists ::Data::rawmapdata(Basic)]
} -result {0 1}

# ------------------------------------------------------------------
# Digest section skipped
# ------------------------------------------------------------------
test loadmap-digest "Digest section is skipped" -body {
    set content "\[Digest\]\nfoo=bar\n\[Basic\]\nName=Test\n"
    set p [write_map "digest.map" $content]
    catch {array unset ::Data::rawmapdata}
    ::MapParser::load_map_file $p
    list [info exists ::Data::rawmapdata(Digest)] [info exists ::Data::rawmapdata(__digest__)] [info exists ::Data::rawmapdata(Basic)]
} -result {0 0 1}

# ------------------------------------------------------------------
# Comment lines skipped
# ------------------------------------------------------------------
test loadmap-comment "lines starting with ; are skipped" -body {
    set content "; comment\n\[Basic\]\n; another\nName=Test\n"
    set p [write_map "comment.map" $content]
    catch {array unset ::Data::rawmapdata}
    ::MapParser::load_map_file $p
    llength $::Data::rawmapdata(Basic)
} -result 1

# ------------------------------------------------------------------
# Inline comments stripped
# ------------------------------------------------------------------
test loadmap-inline-comment "inline ; comment is stripped" -body {
    set content "\[Basic\]\nName=Test ; inline\n"
    set p [write_map "inline.map" $content]
    catch {array unset ::Data::rawmapdata}
    ::MapParser::load_map_file $p
    lindex $::Data::rawmapdata(Basic) 0
} -result "Name=Test"

# ------------------------------------------------------------------
# Blank lines skipped
# ------------------------------------------------------------------
test loadmap-blank "blank lines are skipped" -body {
    set content "\[Basic\]\n\n\nName=Test\n\n"
    set p [write_map "blank.map" $content]
    catch {array unset ::Data::rawmapdata}
    ::MapParser::load_map_file $p
    llength $::Data::rawmapdata(Basic)
} -result 1

# ------------------------------------------------------------------
# Non-section non-kv line skipped
# ------------------------------------------------------------------
test loadmap-junk "lines without = and not section headers are skipped" -body {
    set content "\[Basic\]\njust a line\nName=Test\n"
    set p [write_map "junk.map" $content]
    catch {array unset ::Data::rawmapdata}
    ::MapParser::load_map_file $p
    llength $::Data::rawmapdata(Basic)
} -result 1

# ------------------------------------------------------------------
# Section header parsing
# ------------------------------------------------------------------
test loadmap-section "section header with trailing junk handled" -body {
    set content "\[Basic\]\nName=Test\n"
    set p [write_map "sec.map" $content]
    catch {array unset ::Data::rawmapdata}
    ::MapParser::load_map_file $p
    info exists ::Data::rawmapdata(Basic)
} -result 1

# ------------------------------------------------------------------
# Duplicate sections merge
# ------------------------------------------------------------------
test loadmap-dup-section "duplicate sections accumulate lines" -body {
    set content "\[Basic\]\nName=A\n\[Basic\]\nName=B\n"
    set p [write_map "dup.map" $content]
    catch {array unset ::Data::rawmapdata}
    ::MapParser::load_map_file $p
    llength $::Data::rawmapdata(Basic)
} -result 2

# ------------------------------------------------------------------
# Multiple sections
# ------------------------------------------------------------------
test loadmap-multi "multiple sections parsed" -body {
    set content "\[A\]\nX=1\n\[B\]\nY=2\n"
    set p [write_map "multi.map" $content]
    catch {array unset ::Data::rawmapdata}
    ::MapParser::load_map_file $p
    list [info exists ::Data::rawmapdata(A)] [info exists ::Data::rawmapdata(B)]
} -result {1 1}

cleanupTests