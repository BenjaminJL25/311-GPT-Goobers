`timescale 1ns/1ps
module tb_tanks;
 reg clk=0,rst=1,tick=0,go=0;
 reg [17:0] held=0,press=0;
 wire [15:0] award,metric;wire [1:0] phase;wire [11:0] rgb;
 integer total=0;
 always #5 clk=~clk;
 always @(posedge clk) if(!rst) total<=total+award;
 game_tanks d(clk,rst,tick,go,held,press,10'd320,10'd270,award,metric,phase,rgb);
 task frame;begin @(negedge clk);tick=1;@(negedge clk);tick=0;@(negedge clk);end endtask
 task start;begin
  held=0;press=0;rst=1;@(negedge clk);rst=0;go=1;@(negedge clk);go=0;
 end endtask
 initial begin
  repeat(4) @(negedge clk);start;
  if(phase!==1||d.hp[0]!==3||d.hp[1]!==3) $fatal(1,"start");
  held[9]=1;held[3]=1;repeat(7) frame;held=0;
  if(d.dir[0]!==6||d.dir[1]!==6||d.px[0]!==72||d.px[1]!==568) $fatal(1,"rotate in place");
  held[7]=1;held[0]=1;repeat(62) frame;held=0;
  if(d.py[0]!==150||d.py[1]!==150) $fatal(1,"independent movement");
  held[10]=1;repeat(7) frame;held=0;
  // A real shot from the open top lane must travel, damage, and end a duel.
  held[4]=1;repeat(700) frame;held=0;
  if(phase!==2||metric!==1||d.hp[1]!==0||total!==100) $fatal(1,"P1 playthrough or award");
  repeat(4) frame;if(total!==100) $fatal(1,"repeated award");
  go=1;@(negedge clk);go=0;
  if(phase!==1||d.active!==0||d.hp[1]!==3||metric!==0) $fatal(1,"rematch");
  // Center cover reflects shells away from the opponent.
  held[4]=1;repeat(200) frame;held=0;
  if(d.hp[1]!==3) $fatal(1,"cover did not reflect shells");
  // Movement cannot enter cover or another tank.
  @(negedge clk);d.px[0]=162;d.py[0]=200;held[7]=1;
  frame;if(d.px[0]!==162) $fatal(1,"cover movement");
  @(negedge clk);d.px[0]=100;d.py[0]=150;d.px[1]=126;d.py[1]=150;
  frame;if(d.px[0]!==100) $fatal(1,"tank overlap");
  held=0;
  // One-clock fire presses between frame enables are retained.
  start;press[5]=1;@(negedge clk);press=0;frame;
  if(d.active[2]!==1) $fatal(1,"queued fire");
  start;held[4]=1;frame;
  if(d.cooldown[0]!==299) $fatal(1,"reload duration");
  repeat(299) frame;
  if(d.cooldown[0]!==0||d.active!==0) $fatal(1,"shot fired before five seconds");
  frame;if(d.cooldown[0]!==299||!d.active[0]) $fatal(1,"reload completion");
  // Boundary ricochet keeps the shell alive, the fifth wall impact removes it.
  start;
  @(negedge clk);d.bx[0]=618;d.by[0]=150;d.bd[0]=0;d.active=1;
  frame;if(!d.active[0]||!d.bounced[0]||d.bd[0]!==4) $fatal(1,"first ricochet");
  repeat(3) begin
   @(negedge clk);d.bx[0]=618;d.bd[0]=0;
   frame;if(!d.active[0]) $fatal(1,"shell removed before four bounces");
  end
  if(d.bounced[0]!==4) $fatal(1,"four bounce count");
  @(negedge clk);d.bx[0]=20;
  frame;if(d.active[0]) $fatal(1,"fifth impact must remove shell");
  // A diagonal shell reflects only the component normal to a flat wall.
  start;
  @(negedge clk);d.bx[0]=619;d.by[0]=150;d.bd[0]=1;d.active=1;
  frame;if(d.bd[0]!==3||!d.bounced[0]) $fatal(1,"diagonal reflection");
  // Directed terminal shots exercise P2 victory and simultaneous knockout.
  start;
  @(negedge clk);d.hp[0]=1;d.bx[2]=78;d.by[2]=274;d.bd[2]=4;d.active=4'b0100;
  frame;if(phase!==2||metric!==2) $fatal(1,"P2 win");
  start;
  @(negedge clk);d.hp[0]=1;d.hp[1]=1;
  d.bx[0]=562;d.by[0]=274;d.bd[0]=0;
  d.bx[2]=78;d.by[2]=274;d.bd[2]=4;d.active=4'b0101;
  frame;if(phase!==2||metric!==3) $fatal(1,"draw");
  $display("PASS tank duel");$finish;
 end
endmodule
