`timescale 1ns/1ps
// Core finance and animation regression: Plinko, Slots, Crash, Crossy.
module tb_games;
 reg clk=0,rst=1,tick=0,go_p=0,go_s=0,go_x=0,go_c=0;
 reg up=0,cash=0;
 wire dp,ds,dc,dx;
 wire [15:0] ap,aslot,ac,ax;
 wire [1:0] pp,ps,pc,px;
 wire [15:0] mp,ms,mc,mx;
 wire [11:0] cp,cs,cc,cx;
 integer tp=0,ts=0,tx=0,tc=0,nbp=0,nbs=0;
 always #5 clk=~clk;
 game_plinko plinko(.clk(clk),.rst(rst),.tick(tick),.go(go_p),
  .rng(16'h0000),.can_bet(1'b1),.x(10'd320),.y(10'd300),
  .debit(dp),.award(ap),.phase(pp),.metric(mp),.rgb(cp));
 game_slots slots(.clk(clk),.rst(rst),.tick(tick),.go(go_s),
  .rng(16'h0000),.can_bet(1'b1),.x(10'd320),.y(10'd260),
  .debit(ds),.award(aslot),.phase(ps),.metric(ms),.rgb(cs));
 game_crash crash(.clk(clk),.rst(rst),.tick(tick),.go(go_x),.cash(cash),
  .rng(16'h0001),.can_bet(1'b1),.x(10'd320),.y(10'd260),
  .debit(dx),.award(ax),.phase(px),.metric(mx),.rgb(cx));
 game_crossy crossy(.clk(clk),.rst(rst),.tick(tick),.go(go_c),
  .up(up),.down(1'b0),.left(1'b0),.right(1'b0),.can_bet(1'b1),
  .x(10'd320),.y(10'd260),
  .debit(dc),.award(ac),.phase(pc),.metric(mc),.rgb(cc));
 always @(negedge clk) begin
  if(dp) nbp=nbp+1;
  if(ds) nbs=nbs+1;
  if(ap) tp=tp+ap;
  if(aslot) ts=ts+aslot;
  if(ax) tx=tx+ax;
  if(ac) tc=tc+ac;
 end
 task frame; begin @(negedge clk);tick=1;@(negedge clk);tick=0;end endtask
 task keys_start;
  begin @(negedge clk);go_p=1;go_s=1;go_x=1;
   @(negedge clk);go_p=0;go_s=0;go_x=0;end
 endtask
 integer n;
 initial begin
  repeat(4) @(negedge clk);rst=0;
  keys_start();
  // 9 Plinko phases x 12 frames each, 87-frame slots stop schedule.
  for(n=0;n<120;n=n+1) frame();
  repeat(3) @(negedge clk);
  if(pp!=2 || tp!=80 || nbp!=1) $fatal(1,"Plinko all-left path or debit incorrect");
  if(ps!=2 || ts!=80 || nbs!=1) $fatal(1,"Slots triple or debit incorrect");
  if(px!=1 || mx<11) $fatal(1,"Crash should be running with larger multiplier");
  @(negedge clk);cash=1;@(negedge clk);cash=0;
  repeat(3) @(negedge clk);
  if(px!=2 || tx!=mx) $fatal(1,"Crash cashout is not exactly once");
  for(n=0;n<20;n=n+1) frame();
  if(tp!=80 || ts!=80 || tx!=mx) $fatal(1,"Duplicate payout detected");
  @(negedge clk);go_c=1;@(negedge clk);go_c=0;
  @(negedge clk);up=1;@(negedge clk);up=0;
  if(crossy.lane!=1 || pc!=1) $fatal(1,"Crossy first hop failed");
  for(n=0;n<7;n=n+1) frame();
  // Fast-forward to finish without introducing variable traffic collisions.
  force crossy.lane=4'd6;
  @(negedge clk);up=1;@(negedge clk);up=0;
  repeat(4) @(negedge clk);
  if(pc!=2 || tc!=20) $fatal(1,"Crossy goal payment failed");
  release crossy.lane;
  $display("PASS: slots + plinko animation/payout, crash cash, Crossy hop/goal");
  $finish;
 end
endmodule
