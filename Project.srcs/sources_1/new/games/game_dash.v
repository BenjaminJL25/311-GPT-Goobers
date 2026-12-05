// Pulse Dash: one-button auto runner. Clear 30 spikes to finish.
module game_dash(input wire clk,rst,tick,go,input wire [17:0] held,press,
 input wire [9:0] x,y,output reg [15:0] award,metric,
 output reg [1:0] phase,output reg [11:0] rgb);
 reg signed [14:0] bottom,next_bottom;reg signed [9:0] velocity,next_velocity;reg signed [3:0] speed;
 reg signed [12:0] obstacle[0:2];reg [2:0] passed;reg jump_q;
 reg [7:0] scroll;reg collision;integer i,j;reg signed [13:0] near_x,height_at_player;reg [1:0] earned;
 always @* begin
  speed=metric<10?4:metric<20?5:6;
  next_velocity=velocity+8;next_bottom=bottom+next_velocity;
  if(bottom==6400&&(jump_q||held[4]||held[0]||held[7])) begin next_velocity=-128;next_bottom=bottom-128;end
  if(next_bottom>=6400) begin next_bottom=6400;next_velocity=0;end
  collision=0;earned=0;near_x=0;height_at_player=0;
  for(i=0;i<3;i=i+1) begin
   near_x=obstacle[i]-speed+16-110;if(near_x<0) near_x=-near_x;
   near_x=near_x-12;if(near_x<0) near_x=0;
   height_at_player=32-near_x*2;
   if(height_at_player>0&&(next_bottom>>>4)>=400-height_at_player) collision=1;
   if(!passed[i]&&obstacle[i]-speed+32<98) earned=earned+1;
  end
 end
 always @(posedge clk) begin
  award<=0;
  if(rst||(go&&phase!=1)) begin
   phase<=rst?0:1;metric<=0;bottom<=6400;velocity<=0;passed<=0;jump_q<=0;scroll<=0;
   obstacle[0]<=500;obstacle[1]<=800;obstacle[2]<=1100;
  end else if(phase==1) begin
   if(press[4]||press[0]||press[7]) jump_q<=1;
   if(tick) begin
    bottom<=next_bottom;velocity<=next_velocity;jump_q<=0;scroll<=scroll+speed;
    for(j=0;j<3;j=j+1) begin
     if(obstacle[j]<-32) begin obstacle[j]<=obstacle[j]+900-speed;passed[j]<=0;end
     else obstacle[j]<=obstacle[j]-speed;
     if(!passed[j]&&obstacle[j]-speed+32<98) passed[j]<=1;
    end
    if(collision) phase<=3;
    else if(earned!=0) begin
     metric<=metric+earned;award<=10*earned;
     if(metric+earned>=30) begin phase<=2;award<=100+10*earned;end
    end
   end
  end
 end
 integer r;reg signed [13:0] dx,dy;
 always @* begin
  rgb=12'h124;dx=0;dy=0;
  if((x+scroll)%64<2||y%64<2) rgb=12'h235;
  if(y>=400) rgb=y<405?12'h4ef:12'h246;
  for(r=0;r<3;r=r+1) begin
   dx=$signed({1'b0,x})-obstacle[r]-16;if(dx<0) dx=-dx;
   if(y<400&&y>=368&&dx*2<=y-368) rgb=12'hf58;
  end
  dx=$signed({1'b0,x})-110;dy=$signed({1'b0,y})-((bottom>>>4)-12);
  if(dx>=-12&&dx<12&&dy>=-12&&dy<12) begin
   rgb=(dx<-8||dx>8||dy<-8||dy>8)?12'hfff:12'h4df;
   if((dx==-4||dx==4)&&dy>=-4&&dy<=0) rgb=12'h124;
  end
  if(y>=114&&y<120&&x>=20&&x<20+metric[4:0]*20) rgb=12'h4ef;
 end
endmodule
