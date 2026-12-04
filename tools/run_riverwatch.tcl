# In Vivado: source tools/run_riverwatch.tcl
set root [file normalize [file join [file dirname [info script]] ..]]
if {[llength [get_projects -quiet]] == 0} {
    source [file join $root create_project.tcl]
}
set saved_top [get_property top [get_filesets sim_1]]
foreach top {tb_riverwatch tb_riverwatch_integration tb_gameplay tb_points} {
    set_property top $top [get_filesets sim_1]
    update_compile_order -fileset sim_1
    launch_simulation -mode behavioral
    run all
    close_sim
}
set_property top $saved_top [get_filesets sim_1]
update_compile_order -fileset sim_1
