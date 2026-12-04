`timescale 1ns/1ps
module tb_riverwatch;
 import td_pkg::*;
 reg clk=0,rst=1,tick=0;reg [17:0] held=0,press=0;
 reg [7:0] ascii=0;reg av=0;
 wire [15:0] award,metric;wire [1:0] phase;wire [11:0] rgb;
 always #5 clk=~clk;
 game_tower d(.clk(clk),.rst(rst),.tick(tick),.go(1'b0),.held(held),.press(press),
  .ascii(ascii),.ascii_valid(av),.x(10'd100),.y(10'd100),.award(award),.metric(metric),.phase(phase),.rgb(rgb));
 task key(input integer bitno);begin
  @(negedge clk);press=18'd1<<bitno;@(negedge clk);press=0;repeat(8) @(negedge clk);
 end endtask
 task frame;begin @(negedge clk);tick=1;@(negedge clk);tick=0;repeat(2000) @(negedge clk);end endtask
 initial begin
  repeat(4) @(negedge clk);rst=0;repeat(300) @(negedge clk);
  if(d.h.phase!==PLANNING||d.h.gold!==100||metric!==11) $fatal(1,"campaign initialization");
  key(5);if(d.h.tower_count!==1||d.h.gold!==75) $fatal(1,"build");
  key(5);if(!d.h.inspecting) $fatal(1,"inspect");
  key(5);if(d.h.selected_tier!==2||d.h.gold!==55) $fatal(1,"upgrade");
  key(15);if(d.h.inspecting||d.h.tower_count!==1) $fatal(1,"Escape must close panel");
  key(14);if(d.h.blueprint!==CANNON) $fatal(1,"select blueprint");
  key(4);frame;if(d.h.phase!==ASSAULT||d.game.spawned==0) $fatal(1,"wave start");
  key(11);if(!d.h.paused) $fatal(1,"pause");
  key(11);if(d.h.paused) $fatal(1,"resume");
  // Directed completion checks campaign transitions and one-clock awards.
  @(negedge clk);d.game.active=0;d.game.spawned=wave_size(0,1);d.game.work=d.game.SPAWN;
  @(negedge clk);if(award!==50||d.h.wave_no!==2) $fatal(1,"wave award");
  @(negedge clk);if(award!==0) $fatal(1,"award must pulse");
  @(negedge clk);d.game.phase=ASSAULT;d.game.wave_no=3;d.game.spawned=wave_size(0,3);d.game.active=0;d.game.work=d.game.SPAWN;
  @(negedge clk);if(d.h.phase!==MAP_CLEAR||award!==200) $fatal(1,"map clear");
  key(5);repeat(300) @(negedge clk);
  if(d.h.map_id!==1||d.h.gold!==120||metric!==21) $fatal(1,"next map");
  @(negedge clk);d.game.phase=ASSAULT;d.game.map_id=2;d.game.wave_no=5;d.game.spawned=wave_size(2,5);d.game.active=0;d.game.work=d.game.SPAWN;
  @(negedge clk);if(phase!==2||award!==500) $fatal(1,"campaign victory");
  key(5);repeat(300) @(negedge clk);if(d.h.map_id!==0) $fatal(1,"new campaign");
  $display("PASS Riverwatch adapter and campaign transitions");$finish;
 end
endmodule
