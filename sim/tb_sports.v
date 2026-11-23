`timescale 1ns/1ps
module tb_sports;
 reg clk=0,rst=1,tick=0,go=0,up=0,p2up=0,toggle=0;
 wire ds,dp;
 wire [15:0] asn,ap,ms,mp;
 wire [1:0] ps,pp;
 wire [11:0] rs,rp;
 always #5 clk=~clk;
 game_snake s(.clk(clk),.rst(rst),.tick(tick),.go(go),
  .up(1'b0),.down(1'b0),.left(1'b0),.right(1'b0),
  .rng(16'had09),.x(10'd200),.y(10'd200),
  .debit(ds),.award(asn),.phase(ps),.metric(ms),.rgb(rs));
 game_pong p(.clk(clk),.rst(rst),.tick(tick),.go(go),
  .up(up),.down(1'b0),.p2up(p2up),.p2down(1'b0),.toggle(toggle),
  .x(10'd300),.y(10'd200),
  .debit(dp),.award(ap),.phase(pp),.metric(mp),.rgb(rp));
 task frame;begin @(negedge clk);tick=1;@(negedge clk);tick=0;end endtask
 integer n;
 initial begin
  repeat(4) @(negedge clk);rst=0;
  @(negedge clk);go=1;@(negedge clk);go=0;
  repeat(2) @(negedge clk);
  if(ps!=1 || pp!=1) $fatal(1,"Snake/Pong failed to start");
  up=1;
  for(n=0;n<6;n=n+1) frame();
  if(s.bodyx[0]!=16) $fatal(1,"Snake should advance one tile every 6 frames");
  if(p.player_y!=232) $fatal(1,"Pong smooth paddle movement failed");
  @(negedge clk);toggle=1;@(negedge clk);toggle=0;
  p2up=1;
  for(n=0;n<3;n=n+1) frame();
  if(!p.pvp || p.ai_y!=250) $fatal(1,"Pong two-player toggle/right paddle failed");
  if(ds||dp) $fatal(1,"Free games must never charge an entry bet");
  $display("PASS: Snake movement + Pong smooth control and 2-player toggle");
  $finish;
 end
endmodule
