`timescale 1ns/1ps
module tb_new_modes;
 reg clk=0,rst=1,tick=0,go=0,av=0;
 reg [17:0] held=0,press=0;reg [7:0] ascii=0;
 wire [15:0] da,dm,ma,mm;wire [1:0] dp,mp;wire [11:0] dr,mr;
 integer n,i,total=0;
 always #5 clk=~clk;
 always @(posedge clk) if(!rst) total<=total+da;
 game_dash d(clk,rst,tick,go,held,press,10'd110,10'd380,da,dm,dp,dr);
 game_morse m(clk,rst,tick,held,ascii,av,10'd320,10'd270,ma,mm,mp,mr);
 task frame;begin @(negedge clk);tick=1;@(negedge clk);tick=0;@(negedge clk);end endtask
 task key(input [7:0] c);begin @(negedge clk);ascii=c;av=1;@(negedge clk);av=0;end endtask
 task symbol(input integer frames);begin held[4]=1;repeat(frames) frame;held=0;frame;repeat(4) frame;end endtask
 initial begin
  repeat(4) @(negedge clk);rst=0;
  key("s");key("o");key("s");key(13);repeat(30) @(negedge clk);
  if(m.output_text[959:864]!=="... --- ... "||mm!==3||m.busy) $fatal(1,"text to Morse SOS");
  key(8);if(m.input_len!==2) $fatal(1,"text backspace");
  key(8'h81);
  symbol(5);symbol(5);symbol(5);repeat(30) frame;
  symbol(16);symbol(16);symbol(16);repeat(30) frame;
  symbol(5);symbol(5);symbol(5);repeat(30) frame;
  if(m.decoded[319:296]!=="sos"||mm!==3) $fatal(1,"Space to text SOS");
  repeat(45) frame;if(m.decoded[295:288]!==32) $fatal(1,"word gap");
  key(8'h81);key("0");key("9");key(13);repeat(30) @(negedge clk);
  if(m.output_text[959:864]!=="----- ----. ") $fatal(1,"digit encoding");
  // Input-driven runner playthrough, jumping shortly before each spike.
  go=1;@(negedge clk);go=0;
  for(n=0;n<3000&&dp==1;n=n+1) begin
   held=0;
   for(i=0;i<3;i=i+1) if(d.obstacle[i]>=154&&d.obstacle[i]<=174&&d.bottom==6400) held[4]=1;
   frame;
  end
  held=0;
  if(dp!==2||dm!==30||total!==400) $fatal(1,"runner playthrough or scoring");
  go=1;@(negedge clk);go=0;
  repeat(120) frame;
  if(dp!==3) $fatal(1,"runner collision");
  $display("PASS new modes");$finish;
 end
endmodule
