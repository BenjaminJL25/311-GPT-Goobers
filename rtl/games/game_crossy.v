// CROSSY ROAD: 12-column, seven-row crossing. Animated 6-frame hops,
// layered roadside, traffic in six alternating lanes. One bet per run.
module game_crossy(
 input wire clk,rst,tick,go,up,down,left,right,
 input wire can_bet,input wire [9:0] x,y,
 output reg debit,output reg [15:0] award,
 output reg [1:0] phase,output reg [15:0] metric,
 output reg [11:0] rgb
);
 reg [3:0] lane,column,old_lane,old_col;
 reg [2:0] hop;
 reg [9:0] cars[0:5];
 reg [15:0] best;
 reg [4:0] animation;
 integer i,j,ci,cj,k,xx,yy,fx,fy,carx,cary,coll_carx,coll_cary;
 reg colliding;
 always @* begin
  colliding=0;
  fx=80+column*40;
  fy=413-lane*40;
  for(ci=0;ci<6;ci=ci+1) begin
   coll_cary=373-ci*40;
   if(lane==ci+1) begin
    for(cj=0;cj<3;cj=cj+1) begin
     coll_carx=cars[ci]+cj*210;
     if(coll_carx>=640) coll_carx=coll_carx-640;
     if(fx+18>=coll_carx && fx-18<coll_carx+44) colliding=1;
    end
   end
  end
 end
 always @(posedge clk) begin
  debit<=0;award<=0;
  if(rst) begin
   phase<=0;lane<=0;column<=6;old_lane<=0;old_col<=6;hop<=0;
   animation<=0;best<=0;
   for(k=0;k<6;k=k+1) cars[k]<=k*91+17;
  end else if(phase!=1 && go && can_bet) begin
   debit<=1;phase<=1;lane<=0;column<=6;old_lane<=0;
   old_col<=6;hop<=0;animation<=0;
   for(k=0;k<6;k=k+1) cars[k]<=k*91+17;
  end else if(phase==1) begin
   if(tick) begin
    animation<=animation+1'b1;
    if(hop!=0) hop<=hop-1'b1;
    for(k=0;k<6;k=k+1) begin
     if(cars[k]>635-(k%3)) cars[k]<=0;
     else cars[k]<=cars[k]+2+(k%3);
    end
    if(colliding) phase<=3;
   end
   if(hop==0) begin
    if(up && lane<7) begin
     old_lane<=lane;old_col<=column;hop<=6;
     lane<=lane+1'b1;
     if(lane==6) begin phase<=2;award<=20;end
    end else if(down && lane>0) begin
     old_lane<=lane;old_col<=column;hop<=6;lane<=lane-1'b1;
    end else if(left && column>0) begin
     old_lane<=lane;old_col<=column;hop<=6;column<=column-1'b1;
    end else if(right && column<11) begin
     old_lane<=lane;old_col<=column;hop<=6;column<=column+1'b1;
    end
   end
  end
 end
 integer draw_fx,draw_fy,dx,dy;
 always @* begin
  metric={12'd0,lane};
  draw_fx=80+column*40;
  draw_fy=413-lane*40;
  if(hop!=0) begin
   draw_fx=80+old_col*40 + ((($signed({1'b0,column})-$signed({1'b0,old_col}))*40)*(6-hop))/6;
   draw_fy=413-old_lane*40 - ((($signed({1'b0,lane})-$signed({1'b0,old_lane}))*40)*(6-hop))/6;
   draw_fy=draw_fy-((6-hop)*hop); // tiny hop arc
  end
  rgb=12'h193;
  if(y>=104 && y<434) begin
   rgb=12'h182;
   if(y>=125 && y<394) begin
    rgb=12'h224;
    for(i=0;i<6;i=i+1) begin
     cary=373-i*40;
     if(y>=cary-19 && y<cary+19) begin
      rgb=(i[0])?12'h234:12'h223;
      if(y>=cary-2 && y<cary+1 && x[5:0]<26) rgb=12'h888;
     end
     for(j=0;j<3;j=j+1) begin
      carx=cars[i]+j*210;
      if(carx>=640) carx=carx-640;
      dx=$signed({1'b0,x})-carx;
      dy=$signed({1'b0,y})-cary;
      if(dx>=0 && dx<48 && dy>=-14 && dy<=14) begin
       rgb=(i[0])?12'hf63:12'h1be;
       if((dy>=-10 && dy<=-5) || (dy>=9 && dy<=13)) rgb=12'hddd;
       if(dx>=11 && dx<29 && dy>=-8 && dy<4) rgb=12'h35b;
       if(dx>=5 && dx<9 && dy>=-14 && dy<=-9) rgb=12'hff3;
       if(dx>=38 && dx<46 && dy>=8 && dy<=12) rgb=12'hf33;
      end
     end
    end
   end
   // Finish grass / starting grass / moving checkerboard terrain.
   if(y>=116 && y<146) begin
    rgb=(x[5]^y[4])?12'h3a5:12'h286;
    if(y>=125 && y<132 && x[4]==0) rgb=12'hdfd;
   end
   if(y>=397 && y<431) begin
    rgb=(x[5]^y[4])?12'h294:12'h3a5;
    if(y>=400 && y<403 && x[5:0]<40) rgb=12'hde9;
   end
   // Rounded, hopping pixel chicken with feet, eyes and animated wings.
   dx=$signed({1'b0,x})-draw_fx;
   dy=$signed({1'b0,y})-draw_fy;
   if(dx>=-16 && dx<=16 && dy>=-16 && dy<=16) begin
    if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<22) rgb=(phase==3)?12'hf44:12'hffd;
    if(dx>=-5 && dx<=3 && dy>=-18 && dy<=-9) rgb=12'hf53;
    if(dx>=7 && dx<=15 && dy>=-2 && dy<=5) rgb=12'hfa3;
    if(dx>=-7 && dx<=-4 && dy>=-8 && dy<=-5) rgb=12'h133;
    if(dx>=4 && dx<=7 && dy>=-8 && dy<=-5) rgb=12'h133;
    if((dx>=-10 && dx<=-6 || dx>=6 && dx<=10) && dy>=10 && dy<=18) rgb=12'hf92;
   end
  end
 end
endmodule
