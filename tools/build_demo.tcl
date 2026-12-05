# Run from the project directory in the Vivado Tcl Console.
source [file join [file dirname [info script]] check_timing.tcl]
set pulse_slack [get_property STATS.WPWS [get_runs impl_1]]
if {![string is double -strict $pulse_slack] || $pulse_slack < 0} {
    error "Pulse-width timing did not pass. See timing_current.rpt in $report_dir."
}
set demo_bit [file join $report_dir arcade_demo.bit]
write_bitstream -force $demo_bit
puts "New demo bitstream ready: $demo_bit"
