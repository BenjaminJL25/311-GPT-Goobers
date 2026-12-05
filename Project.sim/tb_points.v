`timescale 1ns/1ps
module tb_points;
 reg clk=0,reset_button=0;reg [3:0] switches=0;
 always #5 clk=~clk;
 arcade_top dut(.CLK100MHZ(clk),.SW(switches),.BTNC(reset_button),.BTNL(1'b0),.BTNR(1'b0),.BTNU(1'b0),.PS2_CLK(1'b1),.PS2_DATA(1'b1),.UART_RX(1'b1),.UART_TX(),.VGA_R(),.VGA_G(),.VGA_B(),.VGA_HS(),.VGA_VS(),.LED());
 // Drive injected pulses low before releasing the testbench override.
 initial begin
  repeat(24) @(negedge clk);
  force dut.award0=16'd10;@(negedge clk);
  force dut.award0=0;@(negedge clk);release dut.award0;
  if(dut.points!==10)$fatal(1,"score award");
  switches=3;repeat(5) @(negedge clk);
  if(dut.points!==10)$fatal(1,"score lost after switching");
  force dut.award3=16'd20;@(negedge clk);
  force dut.award3=0;@(negedge clk);release dut.award3;
  if(dut.points!==30)$fatal(1,"score addition");
  switches=6;repeat(5) @(negedge clk);
  force dut.award6=16'd100;@(negedge clk);
  force dut.award6=0;@(negedge clk);release dut.award6;
  if(dut.points!==130)$fatal(1,"tank score addition");
  switches=7;repeat(5) @(negedge clk);
  force dut.award7=16'd10;@(negedge clk);
  force dut.award7=0;@(negedge clk);release dut.award7;
  if(dut.points!==140)$fatal(1,"runner score addition");
  switches=8;repeat(5) @(negedge clk);
  if(dut.selection!==8||dut.g8.phase!==1)$fatal(1,"four-bit selector");
  force dut.press=18'h00840;#1;
  if(dut.restart) $fatal(1,"Morse R must be text");
  @(negedge clk);
  if(dut.paused)$fatal(1,"Morse P must be text");
  force dut.press=0;@(negedge clk);release dut.press;
  reset_button=1;@(negedge clk);reset_button=0;
  if(dut.points!==0)$fatal(1,"score reset");
  $display("PASS shared score retention");$finish;
 end
endmodule
