module game_flappy(input wire clk,rst,tick,go,input wire [17:0] held,press,
 input wire [9:0] x,y,output reg [15:0] award,metric,output reg [1:0] phase,output reg [11:0] rgb);
 // Q4 vertical position and velocity; 3 independently scrolling pipes.
 reg signed [15:0] by,v;
 reg signed [11:0] pipe_x[0:2];
 reg [9:0] gap[0:2];reg [2:0] passed;
 reg [15:0] random;reg flap;reg [7:0] anim;
 integer i,j;reg signed [16:0] ny;reg signed [8:0] nv;reg signed [3:0] speed;reg signed [12:0] dx,dy;reg collision;
 reg [2:0] scored;
 always @* begin
  nv=v+5;if(nv>104) nv=104;if(flap||press[4]||press[0]||press[7]) nv=-76;
  ny=by+nv;speed=4'sd3+(metric>=10?4'sd1:4'sd0)+(metric>=25?4'sd1:4'sd0);collision=(ny<119*16||ny>410*16);scored=0;
  for(i=0;i<3;i=i+1) begin
   if(pipe_x[i]-speed<146 && pipe_x[i]-speed+48>112 && ((ny>>>4)-10<$signed({1'b0,gap[i]})-13'sd63||(ny>>>4)+10>$signed({1'b0,gap[i]})+13'sd63)) collision=1;
   if(!passed[i]&&pipe_x[i]-speed+48<112) scored[i]=1;
  end
 end
 always @(posedge clk) begin
  award<=0;
  if(rst) begin phase<=0;metric<=0;by<=256*16;v<=0;flap<=0;anim<=0;random<=16'h9fa2;passed<=0;pipe_x[0]<=350;pipe_x[1]<=570;pipe_x[2]<=790;gap[0]<=245;gap[1]<=290;gap[2]<=220;end
  else if(go&&phase!=1) begin phase<=1;metric<=0;by<=250*16;v<=-45;flap<=0;passed<=0;pipe_x[0]<=350;pipe_x[1]<=570;pipe_x[2]<=790;gap[0]<=245;gap[1]<=290;gap[2]<=220;end
  else if(phase==1) begin
   if(press[4]||press[0]||press[7]) flap<=1;
   if(tick) begin
    flap<=0;anim<=anim+1'b1;by<=ny;v<=nv;
    random<={random[14:0],random[15]^random[13]^random[12]^random[10]};
    if(collision) phase<=3;
    else begin
     for(j=0;j<3;j=j+1) begin
      if(pipe_x[j]<-52) begin pipe_x[j]<=pipe_x[j]+660-speed;gap[j]<=200+random[6:0];passed[j]<=0;end
      else begin pipe_x[j]<=pipe_x[j]-speed;if(scored[j]) passed[j]<=1;end
     end
     if(scored!=0) begin metric<=metric+1'b1;award<=10;end
    end
   end
  end
 end
 function [12:0] ab(input signed [12:0] v0);begin ab=v0<0?-v0:v0;end endfunction
 integer k;
 always @* begin
  rgb=(y<205)?12'h49d:(y<310)?12'h6be:12'h9df;
  if((x+anim[7:2])%128<66 && (y==165||y==166||y==167||y==168||y==169||y==170)) rgb=12'hdef;
  if(y>350+(x[6]?x[5:0]:63-x[5:0])) rgb=12'h6b8;
  if(y>=421) rgb=y<428?12'hbf5:12'h974;
  for(k=0;k<3;k=k+1) begin
   if($signed({1'b0,x})>=pipe_x[k] && $signed({1'b0,x})<pipe_x[k]+48 && ($signed({1'b0,y})<$signed({1'b0,gap[k]})-13'sd63 || $signed({1'b0,y})>$signed({1'b0,gap[k]})+13'sd63)) begin
    rgb=($signed({1'b0,x})<pipe_x[k]+7)?12'h285:($signed({1'b0,x})<pipe_x[k]+14)?12'h9e5:12'h4b5;
    if(($signed({1'b0,y})>=$signed({1'b0,gap[k]})-13'sd76&&$signed({1'b0,y})<$signed({1'b0,gap[k]})-13'sd63)||($signed({1'b0,y})>$signed({1'b0,gap[k]})+13'sd63&&$signed({1'b0,y})<=$signed({1'b0,gap[k]})+13'sd76)) rgb=12'h296;
   end
  end
  dx=$signed({1'b0,x})-128;dy=$signed({1'b0,y})-(by>>>4);
  if(ab(dx)+ab(dy)<22) rgb=12'h974;
  if(ab(dx)+ab(dy)<19) rgb=12'hfd4;
  if(dx>-12&&dx<0&&dy>=-3&&dy< (anim[2]?9:4)) rgb=12'hf92;
  if(dx>=3&&dx<=12&&dy>=-9&&dy<=1) rgb=12'hfff;
  if(dx>=8&&dx<=11&&dy>=-6&&dy<=-2) rgb=12'h123;
  if(dx>=12&&dx<=20&&dy>=1&&dy<=5) rgb=12'hf63;
 end
endmodule
