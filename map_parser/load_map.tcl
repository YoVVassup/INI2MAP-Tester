#----------------------------------------------------------------------------------------------------------
# map_parser/load_map.tcl - Map file loading and basic section removal
# Contains:
#   - load_map_file: reads map file into ::Data::rawmapdata, removes binary sections
#----------------------------------------------------------------------------------------------------------
# All data is accessed directly from ::Data namespace
#----------------------------------------------------------------------------------------------------------

namespace eval ::MapParser {
    # Guard against double loading
    if {[info exists ::MapParser::load_map_loaded]} { return }
    variable load_map_loaded 1
    # Known binary sections: skip their content entirely (can be multi-MB base64 data)
    variable binary_sections {
        IsoMapPack5 OverlayDataPack OverlayPack Preview PreviewPack SpecialFlags
    }
}

# --- load_map_file ---
# Read a map file into the rawmapdata array, stripping binary and digest sections.
# Streams the file to avoid loading multi-MB binary sections into memory; collects
# the textual parts (including [#include] sections) into a buffer, resolves
# [#include] references, then parses the merged text.
proc ::MapParser::load_map_file {filename} {
    if {[catch {open $filename r} of error]} {
        logputs "\n>> $filename not readable: $error"
        return -code error "Cannot open map file: $error"
    }
    # Check for a UTF-8 BOM (EF BB BF) by reading the first 3 raw bytes,
    # so detection does not depend on the system text encoding.
    set bom_offset 0
    if {![catch {open $filename rb} bf]} {
        set bom [read $bf 3]
        close $bf
        if {[string equal $bom "\xEF\xBB\xBF"]} { set bom_offset 3 }
    }
    if {$bom_offset == 3} {
        seek $of 3 start
        puts "INFO: UTF-8 BOM detected and skipped in $filename"
    } else {
        seek $of 0 start
    }

    # Stream: collect textual lines into a buffer, skipping binary/digest section
    # bodies (which can be multi-MB). Keep [#include] sections (small).
    set buffer_lines [list]
    set skip_section 0
    if {[catch {
        while {[gets $of curline] >= 0} {
            if {$skip_section} {
                if {[string index [string trim $curline] 0] eq "\["} {
                    set skip_section 0
                } else {
                    continue
                }
            }

            set cc [string first ";" $curline]
            if {$cc == 0} continue
            if {$cc != -1} { set curline [string range $curline 0 [expr {$cc - 1}]] }
            set trimmed [string trim $curline]
            if {$trimmed eq ""} continue

            if {[string first "=" $trimmed] == -1 && [string index $trimmed 0] ne "\["} continue

            if {[string index $trimmed 0] eq "\["} {
                set cc [string first "\]" $trimmed]
                if {$cc == -1} continue
                set curtag [string range $trimmed 1 [expr {$cc - 1}]]
                if {$curtag eq "Digest"} {
                    set skip_section 1
                    continue
                } elseif {$curtag in $::MapParser::binary_sections} {
                    set skip_section 1
                    continue
                }
            }
            lappend buffer_lines $curline
        }
    } read_err]} {
        catch {close $of}
        error "Error reading $filename: $read_err"
    }
    close $of

    set main_content [join $buffer_lines "\n"]

    # Resolve Ares [#include] sections (modular map files) before parsing.
    if {[info commands ::Rules::resolve_includes_text] ne ""} {
        set main_content [::Rules::resolve_includes_text $main_content [file dirname $filename] $filename]
    }

    # Parse merged text into rawmapdata (binary skip already done, but keep guard).
    set curtag "default"
    set skip_section 0
    if {[catch {
        foreach curline [split $main_content "\n"] {
            if {$skip_section} {
                if {[string index [string trim $curline] 0] eq "\["} {
                    set skip_section 0
                } else {
                    continue
                }
            }

            set cc [string first ";" $curline]
            if {$cc == 0} continue
            if {$cc != -1} { set curline [string range $curline 0 [expr {$cc - 1}]] }
            set curline [string trim $curline]
            if {$curline eq ""} continue

            if {[string first "=" $curline] == -1 && [string index $curline 0] ne "\["} continue

            if {[string index $curline 0] eq "\["} {
                set cc [string first "\]" $curline]
                if {$cc == -1} continue
                set curtag [string range $curline 1 [expr {$cc - 1}]]
                if {$curtag eq "Digest"} {
                    set curtag "__digest__"
                    set skip_section 1
                } elseif {$curtag in $::MapParser::binary_sections} {
                    set skip_section 1
                }
                continue
            }
            lappend ::Data::rawmapdata($curtag) $curline
        }
    } read_err]} {
        error "Error parsing $filename: $read_err"
    }

    # Safety: remove any binary sections that somehow got through
    foreach sec $::MapParser::binary_sections {
        if {[info exists ::Data::rawmapdata($sec)]} { unset ::Data::rawmapdata($sec) }
    }
    if {[info exists ::Data::rawmapdata(__digest__)]} { unset ::Data::rawmapdata(__digest__) }

    # Resolve $Inherits in map sections (Phobos/Ares) so inherited keys are visible.
    if {[info commands ::Rules::resolve_inherits_array] ne ""} {
        ::Rules::resolve_inherits_array ::Data::rawmapdata
    }
}