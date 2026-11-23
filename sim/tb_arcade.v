`timescale 1ns/1ps
// Top-level smoke test, no keyboard hardware required (force short key pulse).
module tb_arcade;
 reg clk=0,btn=0,pc=1,pd=1;
 reg [2:0] sw=0;
 wire [3:0] r,g,b;
 wire hs,vs;
 wire [7:0] led;
 always #5 clk=~clk;
 arcade_top dut(.CLK100MHZ(clk),.SW(sw),.BTNC(btn),
  .PS2_CLK(pc),.PS2_DATA(pd),.VGA_R(r),.VGA_G(g),.VGA_B(b),
  .VGA_HS(hs),.VGA_VS(vs),.LED(led));
 initial begin
  repeat(30) @(negedge clk);
  if(dut.wallet!=200) $fatal(1,"Wallet initial value incorrect");
  // Force a one-cycle decoded key pulse, as if received from PS/2.
  force dut.press=18'h00010;
  repeat(2) @(negedge clk);
  release dut.press;
  repeat(4) @(negedge clk);
  if(dut.wallet!=190) $fatal(1,"Game debit must occur exactly once");
  sw=3'd5;
  repeat(10) @(negedge clk);
  if(dut.selection!=5 || dut.wallet!=190)
   $fatal(1,"Switch select should preserve common wallet");
  $display("PASS: top-level wallet debit + switch-driven selection");
  $finish;
 end
endmodule
