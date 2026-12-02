`timescale 1ns/1ps
module tb_dodge_tracking;
 reg clk=0,rst=1,tick=0,go=0;
 reg [17:0] held=0,press=0;
 wire [15:0] award,metric;
 wire [1:0] phase;wire [11:0] rgb;
 always #5 clk=~clk;
 game_dodge d(clk,rst,tick,go,held,press,10'd320,10'd270,award,metric,phase,rgb);
 task frame;begin @(negedge clk);tick=1;@(negedge clk);tick=0;end endtask
 initial begin
  repeat(4) @(negedge clk);rst=0;go=1;@(negedge clk);go=0;
  repeat(31) frame;
  if(d.life[0]!==100||d.life[1]!==0) $fatal(1,"first seeker spawn");
  @(negedge clk);d.age=32;d.px=500;d.py=300;d.sx[0]=200;d.sy[0]=200;d.vx[0]=0;d.vy[0]=0;
  frame;
  if(d.vx[0]!==1||d.vy[0]!==1) $fatal(1,"seeker tracking");
  @(negedge clk);d.age=40;d.px=100;d.py=150;
  frame;
  if(d.vx[0]!==0||d.vy[0]!==0) $fatal(1,"seeker turning");
  @(negedge clk);d.age=33;d.wave=2;
  frame;if(d.life[1]!==100) $fatal(1,"second seeker spawn");
  @(negedge clk);d.age=10;d.sx[0]=d.px;d.sy[0]=d.py;d.vx[0]=0;d.vy[0]=0;d.flash=0;d.dash_cd=60;
  frame;if(d.hp!==3) $fatal(1,"dash protection");
  @(negedge clk);d.dash_cd=0;
  frame;if(d.hp!==2||d.flash!==48) $fatal(1,"seeker damage");
  frame;if(d.hp!==2) $fatal(1,"hit grace");
  @(negedge clk);d.life[0]=1;
  frame;if(d.life[0]!==0) $fatal(1,"seeker expiration");
  @(negedge clk);d.wave=30;d.age=75;d.flash=48;
  frame;if(d.life[15]!==100) $fatal(1,"maximum seeker count");
  @(negedge clk);d.wave=14;d.age=200;d.flash=48;
  frame;if(phase!==1||award!==10) $fatal(1,"dodge must continue past wave fifteen");
  @(negedge clk);d.wave=63;d.metric=65535;d.age=200;d.flash=48;
  frame;if(d.wave!==63||metric!==65535||phase!==1) $fatal(1,"endless counters wrap");
  @(negedge clk);rst=1;@(negedge clk);rst=0;
  if(d.life[0]!==0||d.life[1]!==0||phase!==0) $fatal(1,"reset");
  $display("PASS dodge tracking");$finish;
 end
endmodule
