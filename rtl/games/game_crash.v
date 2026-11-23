// CRASH: fake credits only. 10-credit stake, 0.1x rise per step.
// One in eight risk at each discrete advance; press Down/S/X to collect.
// Every game is drawn by combinational per-pixel geometry; no framebuffer.
module game_crash(
 input wire clk,rst,tick,go,cash,input wire [15:0] rng,
 input wire can_bet,input wire [9:0] x,y,
 output reg debit,output reg [15:0] award,
 output reg [1:0] phase,output reg [15:0] metric,
 output reg [11:0] rgb
);
 reg [4:0] timer;
 reg [5:0] step;
 reg [7:0] mult10;
 reg [6:0] end_flash;
 integer tipx,tipy,graphy,dx,dy;
 always @(posedge clk) begin
  debit<=0;award<=0;
  if(rst) begin phase<=0;timer<=0;step<=0;mult10<=10;end_flash<=0;end
  else begin
   if(tick && end_flash!=0) end_flash<=end_flash-1'b1;
   if(phase!=1 && go && can_bet) begin
    phase<=1;debit<=1;timer<=0;step<=0;mult10<=10;end_flash<=0;
   end else if(phase==1) begin
    if(cash && step!=0) begin
     phase<=2;award<=mult10;end_flash<=45;
    end else if(tick) begin
     if(timer==11) begin
      timer<=0;
      if(rng[2:0]==0 || step>=27) begin phase<=3;end_flash<=45;end
      else begin step<=step+1'b1;mult10<=mult10+1'b1;end
     end else timer<=timer+1'b1;
    end
   end
  end
 end
 always @* begin
  metric={8'd0,mult10};
  tipx=98+step*16+((phase==1)?(timer+(timer>>2)):0);
  tipy=385-(((tipx-98)*9)>>4);
  dx=$signed({1'b0,x})-tipx;
  dy=$signed({1'b0,y})-tipy;
  graphy=385;
  rgb=12'h021;
  if(y>=104 && y<434) begin
   // Midnight-neon graph, vertical and horizontal grid lines.
   rgb=(y[4])?12'h012:12'h013;
   if(x>=66 && x<596 && y>=133 && y<408) begin
    rgb=12'h012;
    if(x[5:0]<2 || y[5:0]<2) rgb=12'h134;
    if(y>390 && y<393) rgb=12'h36b;
    if(x>=96 && x<=tipx) begin
     graphy=385-((($signed({1'b0,x})-98)*9)>>4);
     if(y>=graphy+1 && y<387 && ((x+y)&7)==0) rgb=12'h064;
     if(y>=graphy-5 && y<=graphy+5) rgb=12'h064;
     if(y>=graphy-2 && y<=graphy+2) rgb=(phase==3)?12'hf64:12'h2fa;
    end
    if(dx>=-18 && dx<=18 && dy>=-18 && dy<=18) begin
     if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<=17) rgb=(phase==3)?12'hf60:12'h087;
     if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<=11) rgb=(phase==3)?12'hfa3:12'hbff;
     if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<=5) rgb=12'hfff;
    end
    // Graph baseline and glow, animated flight marker.
    if(y>=403 && y<=405 && x>=66 && x<596) rgb=12'h39c;
    if(phase==3 && end_flash[3] && dx>=-23 && dx<23 && dy>=-23 && dy<23)
     if(dx==dy || dx==-dy || dx==0 || dy==0) rgb=12'hff3;
   end
  end
 end
endmodule
