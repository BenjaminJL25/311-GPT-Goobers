`timescale 1ns/1ps
module tb_riverwatch_integration;
 reg clk=0;wire [3:0] r,g,b;wire hs,vs;
 always #5 clk=~clk;
 arcade_top d(.CLK100MHZ(clk),.SW(4'd2),.BTNC(1'b0),.BTNL(1'b0),.BTNR(1'b0),.BTNU(1'b0),
  .PS2_CLK(1'b1),.PS2_DATA(1'b1),.UART_RX(1'b1),.UART_TX(),.VGA_R(r),.VGA_G(g),.VGA_B(b),.VGA_HS(hs),.VGA_VS(vs),.LED());
 // Drive injected pulses low before releasing the testbench override.
 initial begin
  repeat(400) @(negedge clk);
  force d.press=18'h08000;#1;if(d.restart) $fatal(1,"Escape incorrectly restarts Riverwatch");
  @(negedge clk);force d.press=0;@(negedge clk);release d.press;repeat(8) @(negedge clk);
  force d.press=18'h00800;@(negedge clk);force d.press=0;@(negedge clk);release d.press;repeat(8) @(negedge clk);
  if(d.paused||!d.g2.h.paused) $fatal(1,"pause ownership");
  if(d.color!==d.rgb2) $fatal(1,"arcade HUD masks Riverwatch HUD");
  force d.visible=1;force d.hs_raw=0;force d.vs_raw=0;force d.rgb2=12'habc;
  // Two renderer stages followed by the next pixel commit.
  repeat(6) @(negedge clk);
  if(hs!==0||vs!==0||{r,g,b}!==12'habc) $fatal(1,"video alignment");
  release d.visible;release d.hs_raw;release d.vs_raw;release d.rgb2;
  force d.press=18'h00040;#1;if(!d.restart) $fatal(1,"R must restart campaign");
  @(negedge clk);force d.press=0;@(negedge clk);release d.press;
  $display("PASS Riverwatch top integration");$finish;
 end
endmodule
