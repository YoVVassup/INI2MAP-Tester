#----------------------------------------------------------------------------------------------------------
# rules_parser/core.tcl - Core helper functions for INI parsing
#----------------------------------------------------------------------------------------------------------

# Guard against double loading
if {[info exists ::Rules::core_loaded]} { return }
set ::Rules::core_loaded 1

# --------------------------------------------------------------------------
# Helper: strip comments and trim whitespace from a raw line
# Returns empty string if line is blank or comment-only
# --------------------------------------------------------------------------
proc ::Rules::_strip_line {rawline} {
    set cc [string first ";" $rawline]
    if {$cc == 0} { return "" }
    if {$cc != -1} { set rawline [string range $rawline 0 [expr {$cc - 1}]] }
    set line [string trim $rawline]
    return $line
}

# --------------------------------------------------------------------------
# Helper: parse section header [SectionName]
# Returns section name if line is a header, empty string otherwise
# --------------------------------------------------------------------------
proc ::Rules::_parse_section {line} {
    if {[string index $line 0] ne "\["} { return "" }
    set end [string first "\]" $line]
    if {$end == -1} { return "" }
    return [string range $line 1 [expr {$end - 1}]]
}

# --------------------------------------------------------------------------
# Helper: decrypt and decode an INI file
# Returns the decoded content as a string
# --------------------------------------------------------------------------
proc ::Rules::_load_ini {filepath} {
    if {[catch {set content [decrypt_ini_to_string $filepath]} err]} {
        puts stderr "ERROR: Cannot decrypt [file tail $filepath]: $err"
        return -code error "Cannot decrypt [file tail $filepath]: $err"
    }
    if {$content eq ""} {
        puts stderr "ERROR: [file tail $filepath] decrypted to empty content"
        return -code error "Empty content from [file tail $filepath]"
    }
    # Strip UTF-8 BOM if present (as U+FEFF char or raw byte sequence)
    if {[string index $content 0] eq "\uFEFF"} {
        set content [string range $content 1 end]
    } elseif {[string range $content 0 2] eq "\xEF\xBB\xBF"} {
        set content [string range $content 3 end]
    }
    puts ">> [file tail $filepath] (decrypted)"

    # Resolve Ares [#include] sections first (modular INI files), then
    # $Inherits (Ares/Phobos section inheritance) on the merged content.
    if {[info commands ::Rules::resolve_includes_text] ne ""} {
        set content [::Rules::resolve_includes_text $content [file dirname $filepath] $filepath]
    }
    if {[info commands ::Rules::resolve_inherits_text] ne ""} {
        set content [::Rules::resolve_inherits_text $content]
    }
    return $content
}

# --------------------------------------------------------------------------
# $Inherits (Ares/Phobos) resolution — unified store-based implementation
# --------------------------------------------------------------------------
#
# A single shared helper (::Rules::resolve_inherits_store) mutates a dict of
#   section -> list of raw lines
# in place, resolving $Inherits (multiple parents, recursion, cycle-safe).
# Inheriting sections are rebuilt from merged kv only.
# Both the text-level and array-level entry points convert to/from this store.

# Merge helper: returns a dict of resolved kv for a section (parents first,
# then children override). Operates on a store dict (section -> lines).
proc ::Rules::_inherit_kv {store_var section visiting memo_var} {
    upvar 1 $store_var store
    upvar 1 $memo_var memo
    if {[info exists memo($section)]} { return $memo($section) }
    if {![dict exists $store $section]} {
        ::Logging::warning "Inherit parent not found: $section"
        set memo($section) [dict create]
        return [dict create]
    }
    if {$section in $visiting} {
        ::Logging::warning "Inherit cycle detected at section $section"
        set memo($section) [dict create]
        return [dict create]
    }
    set body [dict get $store $section]
    set own [dict create]
    set parents [list]
    foreach raw $body {
        set t [string trim $raw]
        if {$t eq ""} continue
        set eq [string first "=" $t]
        if {$eq == -1} continue
        set key [string trim [string range $t 0 [expr {$eq - 1}]]]
        set val [string trim [string range $t [expr {$eq + 1}] end]]
        if {[string equal -nocase $key "\$Inherits"]} {
            foreach p [split $val ","] {
                set p [string trim $p]
                if {$p ne ""} { lappend parents $p }
            }
        } else {
            dict set own $key $val
        }
    }
    set newvisiting [lappend visiting $section]
    set merged [dict create]
    foreach p $parents {
        set pkv [::Rules::_inherit_kv store $p $newvisiting memo]
        foreach {k v} $pkv { dict set merged $k $v }
    }
    foreach {k v} $own { dict set merged $k $v }
    set memo($section) $merged
    return $merged
}

# Shared store resolver: mutates store (section -> lines) in place.
proc ::Rules::resolve_inherits_store {store_var} {
    upvar 1 $store_var store
    set sections [dict keys $store]
    # Fast path
    set any 0
    foreach sec $sections {
        foreach raw [dict get $store $sec] {
            set t [string trim $raw]
            if {[string match -nocase "\$Inherits=*" $t]} { set any 1; break }
        }
        if {$any} break
    }
    if {!$any} { return }
    array set memo {}
    foreach sec $sections {
        set body [dict get $store $sec]
        # Does this section inherit?
        set has 0
        foreach raw $body {
            set t [string trim $raw]
            if {[string match -nocase "\$Inherits=*" $t]} { set has 1; break }
        }
        if {!$has} continue

        set merged [::Rules::_inherit_kv store $sec [list] memo]
        # Rebuild the section from merged kv only (comments/bare entries dropped;
        # parsers strip comments anyway).
        set newbody [list]
        foreach {k v} $merged { lappend newbody "$k=$v" }
        dict set store $sec $newbody
    }
    # memo is local (array), discard
}

# Shared INI section parser: splits content into preamble + ordered sections.
# Returns a dict with keys: order (list), body (dict section->lines), preamble (list).
proc ::Rules::_parse_ini_sections {content} {
    set order [list]
    set body [dict create]
    set preamble [list]
    set current ""
    foreach raw [split $content "\n"] {
        if {[regexp {^\s*\[(.+)\]\s*$} $raw -> name]} {
            set current $name
            if {![dict exists $body $name]} {
                lappend order $name
                dict set body $name [list]
            }
            continue
        }
        if {$current eq ""} {
            lappend preamble $raw
        } else {
            dict lappend body $current $raw
        }
    }
    return [dict create order $order body $body preamble $preamble]
}

# Text-level entry point.
proc ::Rules::resolve_inherits_text {content} {
    set parsed [::Rules::_parse_ini_sections $content]
    set section_order [dict get $parsed order]
    set section_body [dict get $parsed body]
    set preamble [dict get $parsed preamble]

    # Fast path: if no section uses $Inherits, return the original text unchanged
    # (avoids re-serialization and any formatting drift).
    set any 0
    foreach sec [dict keys $section_body] {
        foreach raw [dict get $section_body $sec] {
            set t [string trim $raw]
            if {[string match -nocase "\$Inherits=*" $t]} { set any 1; break }
        }
        if {$any} break
    }
    if {!$any} { return $content }

    ::Rules::resolve_inherits_store section_body

    set out_lines [list]
    foreach raw $preamble { lappend out_lines $raw }
    foreach sec $section_order {
        lappend out_lines "\[$sec\]"
        foreach raw [dict get $section_body $sec] {
            lappend out_lines $raw
        }
    }
    return [join $out_lines "\n"]
}

# Array-level entry point.
proc ::Rules::resolve_inherits_array {arrayName} {
    upvar #0 $arrayName arr
    if {![array exists arr]} { return }
    set sections [array names arr]
    # Fast path: nothing to do if no section uses $Inherits.
    set any 0
    foreach sec $sections {
        foreach raw $arr($sec) {
            set t [string trim $raw]
            if {[string match -nocase "\$Inherits=*" $t]} { set any 1; break }
        }
        if {$any} break
    }
    if {!$any} { return }
    set store [dict create]
    foreach sec $sections {
        dict set store $sec $arr($sec)
    }
    ::Rules::resolve_inherits_store store
    foreach sec [dict keys $store] {
        set arr($sec) [dict get $store $sec]
    }
}

# --------------------------------------------------------------------------
# Ares [#include] support — modular INI files
# --------------------------------------------------------------------------
#
# Resolves [#include] sections by reading referenced files (plain text) relative
# to baseDir, merging their sections depth-first with cycle protection.
# Returns merged content (the [#include] section itself is dropped).
proc ::Rules::resolve_includes_text {content baseDir {currentFile ""} {visited {}}} {
    if {$currentFile ne ""} {
        set visited [concat $visited [list [file normalize $currentFile]]]
    }
    set parsed [::Rules::_parse_ini_sections $content]
    set section_order [dict get $parsed order]
    set section_body [dict get $parsed body]
    set preamble [dict get $parsed preamble]

    # Collect include file paths.
    set includeFiles [list]
    if {[dict exists $section_body "#include"]} {
        foreach raw [dict get $section_body "#include"] {
            set t [string trim $raw]
            if {$t eq ""} continue
            set eq [string first "=" $t]
            if {$eq == -1} continue
            set val [string trim [string range $t [expr {$eq + 1}] end]]
            if {$val ne ""} { lappend includeFiles $val }
        }
    }
    # Fast path: nothing to include.
    if {[llength $includeFiles] == 0} { return $content }

    # Build output without the [#include] section.
    set out_lines [list]
    foreach raw $preamble { lappend out_lines $raw }
    foreach sec $section_order {
        if {$sec eq "#include"} continue
        lappend out_lines "\[$sec\]"
        foreach raw [dict get $section_body $sec] {
            lappend out_lines $raw
        }
    }
    set out [join $out_lines "\n"]

    foreach f $includeFiles {
        set fp [string map {\\ /} $f]
        set p [file normalize [file join $baseDir $fp]]
        set canon $p
        if {$canon in $visited} {
            ::Logging::warning "Include cycle detected: $p"
            continue
        }
        if {![file exists $p]} {
            ::Logging::warning "Include file not found: $p"
            continue
        }
        # Decrypt .enc includes when possible; fall back to plain text.
        set incContent ""
        set decrypted 0
        if {[string equal -nocase [file extension $p] ".enc"] && [info commands ::decrypt_ini_to_string] ne ""} {
            if {![catch {set incContent [::decrypt_ini_to_string $p]} err]} {
                set decrypted 1
            } else {
                ::Logging::warning "Cannot decrypt include $p: $err; trying plain text"
            }
        }
        if {!$decrypted} {
            if {[catch {set fh [open $p r]; set incContent [read $fh]; close $fh} err]} {
                ::Logging::warning "Cannot read include file $p: $err"
                continue
            }
        }
        # Strip BOM from included content.
        if {[string index $incContent 0] eq "\uFEFF"} {
            set incContent [string range $incContent 1 end]
        } elseif {[string range $incContent 0 2] eq "\xEF\xBB\xBF"} {
            set incContent [string range $incContent 3 end]
        }
        set visited [concat $visited [list $canon]]
        set merged [::Rules::resolve_includes_text $incContent [file dirname $p] $p $visited]
        append out "\n" $merged
    }
    return $out
}
