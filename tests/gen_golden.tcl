# Generate golden expected message list for TEST.map
set script_dir [file dirname [file dirname [info script]]]
source [file join $script_dir "tests" "golden_common.tcl"]

set out [file join [file dirname [info script]] "golden_TEST.map.txt"]
set fh [open $out w]
foreach msg $::Data::maperr {
    puts $fh [binary encode base64 $msg]
}
close $fh
puts "wrote [llength $::Data::maperr] messages to $out"