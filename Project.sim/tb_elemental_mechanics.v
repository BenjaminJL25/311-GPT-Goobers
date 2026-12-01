`timescale 1ns/1ps
// Directed negative tests for gates/affinity and scoring. State injection is
// intentional here; tb_elemental_playthrough uses only external controls.
module tb_elemental_mechanics;
 reg clk=0,rst=1,tick=0,go=0;always #5 clk=~clk;
 reg al=0,ar=0,aj=0,bl=0,br=0,bj=0;
 wire [15:0] award,metric;wire [1:0] phase;wire [11:0] rgb;
 game_elements dut(.clk(clk),.rst(rst),.tick(tick),.go(go),.p1_left(al),.p1_right(ar),.p1_jump(aj),.p2_left(bl),.p2_right(br),.p2_jump(bj),.x(10'd100),.y(10'd250),.award(award),.metric(metric),.phase(phase),.rgb(rgb));
 task frame;begin @(negedge clk);tick=1;@(negedge clk);tick=0;end endtask
 initial begin
  repeat(3)@(negedge clk);rst=0;go=1;@(negedge clk);go=0;
  // Room 2: orange cannot activate the blue-only plate.
  dut.level=1;dut.bx=168;dut.by=380;#1;
  if(dut.plate0!==0||dut.open_a!==0)$fatal(1,"wrong element opened plate");
  dut.ax=168;dut.ay=380;dut.bx=77;frame;
  if(dut.timer_a!==85||dut.open_a!==1)$fatal(1,"blue timer did not open gate");
  dut.ax=42;repeat(85)frame;
  if(dut.timer_a!==0||dut.open_a!==0)$fatal(1,"timer failed to expire");
  // Room 3: lower passage is blue-only, upper passage orange-only.
  dut.level=2;#1;
  if(dut.blocked(dut.tiles,290,380,1'b0,1'b1,1'b1)!==0 || dut.blocked(dut.tiles,290,380,1'b1,1'b1,1'b1)!==1)$fatal(1,"lower affinity failed");
  if(dut.blocked(dut.tiles,290,284,1'b0,1'b1,1'b1)!==1 || dut.blocked(dut.tiles,290,284,1'b1,1'b1,1'b1)!==0)$fatal(1,"upper affinity failed");
  // Room 6: distinct simultaneous plates latch the door.
  dut.level=5;dut.ax=136;dut.ay=380;dut.bx=77;dut.by=380;frame;
  if(dut.open_a!==0)$fatal(1,"single plate opened twin lock");
  dut.bx=264;dut.by=316;frame;
  if(dut.latch_a!==1)$fatal(1,"dual plate latch failed");
  dut.ax=42;dut.bx=77;dut.by=380;frame;
  if(dut.open_a!==1)$fatal(1,"latched gate closed");
  // Room 1: walking on water is safe for blue, harmful for orange.
  dut.level=0;dut.latch_a=0;dut.ax=198;dut.ay=380;dut.bx=77;dut.by=380;dut.av=0;dut.bv=0;frame;
  if(dut.lives!==5)$fatal(1,"blue hurt by water");
  dut.bx=198;frame;
  if(dut.lives!==4||dut.bx!==77||dut.ax!==42)$fatal(1,"orange water death failed");
  $display("PASS elemental mechanics");$finish;
 end
endmodule
