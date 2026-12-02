`timescale 1ns/1ps
module tb_maze_patrol;
 reg clk=0,rst=1,tick=0,go=0;
 wire [15:0] award,metric;wire [1:0] phase;wire [11:0] rgb;
 always #5 clk=~clk;
 game_maze d(clk,rst,tick,go,18'd0,18'd0,10'd320,10'd270,award,metric,phase,rgb);
 task frame;begin @(negedge clk);tick=1;@(negedge clk);tick=0;end endtask
 initial begin
  repeat(4) @(negedge clk);rst=0;go=1;@(negedge clk);go=0;
  if(d.patrol_active) $fatal(1,"patrol spawned before pickup");
  @(negedge clk);d.pc=39;d.oldp=39;
  frame;if(!d.patrol_active||d.patrol_wait!==90||metric!==1) $fatal(1,"pickup spawn");
  @(negedge clk);d.ff=31;
  frame;if(d.fc!==61) $fatal(1,"spawn warning must freeze patrol");
  @(negedge clk);d.grace=0;d.patrol_wait=0;d.ff=31;
  frame;if(d.fc==61||d.WALL[d.fc]) $fatal(1,"patrol navigation");
  @(negedge clk);d.pc=d.fc;d.oldp=d.fc;
  frame;if(d.lives!==2||d.patrol_wait!==90||!d.patrol_active) $fatal(1,"patrol capture");
  @(negedge clk);rst=1;@(negedge clk);rst=0;
  if(d.patrol_active) $fatal(1,"patrol reset");
  $display("PASS maze patrol");$finish;
 end
endmodule
