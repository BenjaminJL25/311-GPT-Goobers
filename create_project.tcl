# Open Vivado, then: source /full/path/to/nexys4_pixel_arcade_v5/create_project.tcl
set root [file normalize [file dirname [info script]]]
create_project pixel_arcade_v5 [file join $root vivado_pixel_arcade] -part xc7a100tcsg324-1 -force
set_property target_language Verilog [current_project]
set rtl_files [glob -directory [file join $root rtl] *.v]
set game_files [glob -directory [file join $root rtl games] *.v]
add_files -norecurse [concat $rtl_files $game_files]
add_files -fileset constrs_1 [file join $root constraints nexys4_ddr_arcade.xdc]
add_files -fileset sim_1 [glob -directory [file join $root sim] *.v]
set_property top arcade_top [get_filesets sources_1]
set_property top tb_games [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "Pixel Arcade project created. Run behavioral simulation before synthesis."
