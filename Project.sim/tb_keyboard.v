`timescale 1ns/1ps
module tb_keyboard;
 reg clk=0,rst=1,ps2c=1,ps2d=1;
 wire [17:0] held,press;
 wire received;
 integer spaces=0, ups=0, ps=0, xs=0;
 always #5 clk=~clk;
 ps2_keyboard dut(.clk(clk),.rst(rst),.ps2_clk(ps2c),
  .ps2_data(ps2d),.held(held),.press(press),.received(received));
 always @(negedge clk) begin
  if(press[4]) spaces=spaces+1;
  if(press[0]) ups=ups+1;
  if(press[11]) ps=ps+1;
  if(press[12]) xs=xs+1;
 end
 task bit_tx(input v);
  begin ps2d=v;repeat(30) @(posedge clk);
   ps2c=0;repeat(30) @(posedge clk);
   ps2c=1;repeat(30) @(posedge clk);end
 endtask
 task byte_tx(input [7:0] b);
  integer n;
  begin
   bit_tx(0);for(n=0;n<8;n=n+1) bit_tx(b[n]);
   bit_tx(~(^b));bit_tx(1);repeat(10) @(posedge clk);
  end
 endtask
 initial begin
  repeat(10) @(negedge clk);rst=0;
  byte_tx(8'h29);byte_tx(8'h29); // repeat make should NOT repeat pulse
  if(!held[4] || spaces!=1) $fatal(1,"Space make/repeat failed");
  byte_tx(8'hf0);byte_tx(8'h29);
  if(held[4]) $fatal(1,"Space release failed");
  byte_tx(8'he0);byte_tx(8'h75);
  if(!held[0] || ups!=1) $fatal(1,"Arrow key E0 make failed");
  byte_tx(8'he0);byte_tx(8'hf0);byte_tx(8'h75);
  if(held[0]) $fatal(1,"Arrow key release failed");
  byte_tx(8'h4d);byte_tx(8'h22);
  if(ps!=1 || xs!=1) $fatal(1,"P pause/X action keys failed");
  $display("PASS: PS/2 make/break, E0 arrows, repeat suppression, P and X");
  $finish;
 end
endmodule
