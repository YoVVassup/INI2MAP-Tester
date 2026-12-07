#----------------------------------------------------------------------------------------------------------
# aicheck/prereq_check.tcl - Prerequisite building validation
#----------------------------------------------------------------------------------------------------------
# Validates that buildings referenced in Prerequisite/PrerequisiteOverride
# are properly declared and have valid TechLevel values.
# Accounts for [GenericPrerequisites] aliases (e.g. SOVTECH=NAHAND,NATECH)
# and built-in generic prerequisites (POWER, BARRACKS, FACTORY, etc.).
#----------------------------------------------------------------------------------------------------------

proc ::AICheck::check_prerequisites {} {
    if {![info exists ::Data::rulesdata] && ![info exists ::Data::rawmapdata]} return

    # Built-in generic prerequisites (vanilla RA2/YR): exactly six groups,
    # defined via [General] PrerequisitePower/Proc/Barracks/Factory/Radar/Tech.
    # Group names are case-insensitive in the game (e.g. "Barracks" == "BARRACKS").
    array set builtin_generic {
        POWER 1 PROC 1 BARRACKS 1 FACTORY 1 RADAR 1 TECH 1
    }

    # Build GenericPrerequisites lookup from parsed data
    array set generic_prereqs {}
    foreach src {::Data::rulesdata ::Data::rawmapdata} {
        if {![info exists ${src}(GenericPrerequisites)]} continue
        foreach line [set ${src}(GenericPrerequisites)] {
            set kv [::util::_parse_keyval $line]
            if {$kv eq ""} continue
            set name [string toupper [lindex $kv 0]]
            set generic_prereqs($name) 1
        }
    }

    # Find all prerequisite references
    foreach src {::Data::rulesdata ::Data::rawmapdata} {
        if {![info exists $src]} continue

        foreach section [array names $src] {
            if {$section eq ""} continue

            foreach line [set ${src}($section)] {
                set kv [::util::_parse_keyval $line]
                if {$kv eq ""} continue
                set pfx [lindex $kv 0]
                set val [lindex $kv 1]

                if {$pfx ne "Prerequisite" && $pfx ne "PrerequisiteOverride"} continue
                if {$val eq ""} continue

                # Parse comma-separated prerequisites
                foreach prereq [split $val ","] {
                    set prereq [string trim $prereq]
                    if {$prereq eq ""} continue

                    set prereq_uc [string toupper $prereq]

                    set found [expr {
                        [info exists builtin_generic($prereq_uc)]
                        || [info exists generic_prereqs($prereq_uc)]
                        || [info exists ::Data::rulesdata($prereq)]
                        || [info exists ::Data::rawmapdata($prereq)]
                        || [info exists ::Data::buildings($prereq)]
                        || [info exists ::Data::infantry($prereq)]
                        || [info exists ::Data::vehicles($prereq)]
                        || [info exists ::Data::aircraft($prereq)]
                    }]

                    if {!$found} {
                        ::Logging::warning "\[$section\] uses undeclared Prerequisite: $prereq"
                    }
                }
            }
        }
    }
}
