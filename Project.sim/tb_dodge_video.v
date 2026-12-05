`timescale 1ns/1ps
module tb_dodge_video;
 reg clk=0;wire [3:0] r,g,b;wire hs,vs;
 always #5 clk=~clk;
 arcade_top d(.CLK100MHZ(clk),.SW(4'd0),.BTNC(1'b0),.BTNL(1'b0),.BTNR(1'b0),.BTNU(1'b0),
  .PS2_CLK(1'b1),.PS2_DATA(1'b1),.UART_RX(1'b1),.UART_TX(),.VGA_R(r),.VGA_G(g),.VGA_B(b),.VGA_HS(hs),.VGA_VS(vs),.LED());
 reg [11:0] pending_rgb=0;reg pending_hs=1,pending_vs=1;
 reg commit; reg [13:0] previous;
 integer n,commits=0;
 initial begin
  repeat(40) @(negedge clk);
  // Change input pixels every clock (stricter than VGA's four-clock cadence).
  for(n=0;n<100;n=n+1) begin
   force d.x=10'd200;
   if(n%2) force d.y=10'd200;else force d.y=10'd50;
   if(n%3) force d.visible=1;else force d.visible=0;
   if(n%5) force d.hs_raw=1;else force d.hs_raw=0;
   if(n%7) force d.vs_raw=1;else force d.vs_raw=0;
   #1;
   commit=d.pixel_commit;previous={r,g,b,hs,vs};
   @(posedge clk);#1;
   if(commit) commits=commits+1;
   if(!commit && {r,g,b,hs,vs}!==previous) $fatal(1,"VGA changed within pixel");
   if(commit && n>0 && ({r,g,b}!==pending_rgb||hs!==pending_hs||vs!==pending_vs))
    $fatal(1,"Dodge RGB/HUD/blanking/sync latency mismatch at sample %0d",n);
   // At this point rgb0 represents the just-captured game pixel; HUD capture
   // belongs to that same pixel. The next edge presents it if commit is high.
   pending_rgb=d.visible?(d.y<104||d.y>=432?d.dodge_hud_rgb:d.rgb0):12'h000;
   pending_hs=d.hs_raw;pending_vs=d.vs_raw;
   @(negedge clk);
  end
  if(commits!=25) $fatal(1,"Expected 25 pixel commits in 100 clocks");
  release d.x;release d.y;release d.visible;release d.hs_raw;release d.vs_raw;
  $display("PASS dodge RGB, HUD, blanking and sync alignment");$finish;
 end
endmodule
