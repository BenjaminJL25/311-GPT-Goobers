// PONG: smooth 60 Hz ball/paddle movement, predictive AI with limited speed,
// spin based on paddle impact, motion trail, serve countdown, first to seven.
module game_pong(
 input wire clk,rst,tick,go,up,down,p2up,p2down,toggle,
 input wire [9:0] x,y,
 output reg debit,output reg [15:0] award,
 output reg [1:0] phase,output reg [15:0] metric,
 output reg [11:0] rgb
);
 reg [9:0] player_y,ai_y,ball_x,ball_y;
 reg vx_positive;
 reg signed [4:0] vy;
 reg [3:0] player_score,ai_score;
 reg [5:0] serve;
 reg pvp;
 reg [9:0] trail_x[0:3],trail_y[0:3];
 integer i,dx,dy,j,impact;
 always @(posedge clk) begin
  debit<=0;award<=0;
  if(rst) begin
   phase<=0;player_y<=268;ai_y<=268;ball_x<=320;ball_y<=267;
   vx_positive<=0;vy<=3;player_score<=0;ai_score<=0;serve<=30;pvp<=0;
   for(i=0;i<4;i=i+1) begin trail_x[i]<=320;trail_y[i]<=267;end
  end else if(toggle) begin pvp<=~pvp;
  end else if(phase!=1 && go) begin
   phase<=1;player_y<=268;ai_y<=268;ball_x<=320;ball_y<=267;
   vx_positive<=0;vy<=3;player_score<=0;ai_score<=0;serve<=30;
   for(i=0;i<4;i=i+1) begin trail_x[i]<=320;trail_y[i]<=267;end
  end else if(phase==1 && tick) begin
   if(up && player_y>151) player_y<=player_y-6;
   if(down && player_y<391) player_y<=player_y+6;
   if(pvp) begin
    if(p2up && ai_y>151) ai_y<=ai_y-6;
    else if(p2down && ai_y<391) ai_y<=ai_y+6;
   end else begin
    if(ball_y+3<ai_y && ai_y>152) ai_y<=ai_y-4;
    else if(ball_y>ai_y+3 && ai_y<391) ai_y<=ai_y+4;
   end
   for(i=3;i>0;i=i-1) begin trail_x[i]<=trail_x[i-1];trail_y[i]<=trail_y[i-1];end
   trail_x[0]<=ball_x;trail_y[0]<=ball_y;
   if(serve!=0) serve<=serve-1'b1;
   else begin
    if(ball_y<=129 && vy<0) vy<=-vy;
    else if(ball_y>=416 && vy>0) vy<=-vy;
    if(ball_x<=69 && !vx_positive) begin
     if(ball_y+7>=player_y-34 && ball_y<=player_y+34) begin
      vx_positive<=1;
      impact=$signed({1'b0,ball_y})-$signed({1'b0,player_y});
      if(impact < -25) vy<=-5;
      else if(impact < -12) vy<=-3;
      else if(impact < 12) vy<=1;
      else if(impact < 25) vy<=3;
      else vy<=5;
     end else begin
      ai_score<=ai_score+1'b1;
      ball_x<=320;ball_y<=268;serve<=30;vx_positive<=0;vy<=3;
      if(ai_score==6) phase<=3;
     end
    end else if(ball_x>=571 && vx_positive) begin
     if(ball_y+7>=ai_y-34 && ball_y<=ai_y+34) begin
      vx_positive<=0;
      impact=$signed({1'b0,ball_y})-$signed({1'b0,ai_y});
      if(impact < -25) vy<=-5;
      else if(impact < -12) vy<=-3;
      else if(impact < 12) vy<=1;
      else if(impact < 25) vy<=3;
      else vy<=5;
     end else begin
      player_score<=player_score+1'b1;award<=2;
      ball_x<=320;ball_y<=268;serve<=30;vx_positive<=0;vy<=-3;
      if(player_score==6) phase<=2;
     end
    end else begin
     ball_x<=vx_positive?ball_x+5:ball_x-5;
     if(vy<0 && ball_y<130) ball_y<=130;
     else if(vy>0 && ball_y>416) ball_y<=416;
     else if(vy<0) ball_y<=ball_y-(-vy);
     else ball_y<=ball_y+vy;
    end
   end
  end
 end
 always @* begin
  metric=player_score*100+ai_score;
  rgb=12'h001;
  if(y>=104 && y<434) begin
   rgb=12'h012;
   if(y>=119 && y<=426) begin
    // stadium border, centerline and serve circle
    if(y>=120 && y<125 || y>=421 && y<427) rgb=12'h3d9;
    if((x>=318 && x<=321) && (y[4:0]<15)) rgb=12'h357;
    dx=$signed({1'b0,x})-320;
    dy=$signed({1'b0,y})-268;
    if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)>=78 && (dx>=0?dx:-dx)+(dy>=0?dy:-dy)<82) rgb=12'h135;
    if(pvp && x>=295 && x<345 && y>=137 && y<144) rgb=12'hf3a;
    // paddle shadows and central neon strips
    if(x>=46 && x<66 && y>=player_y-36 && y<=player_y+36) rgb=12'h184;
    if(x>=50 && x<61 && y>=player_y-33 && y<=player_y+33) rgb=12'h3fc;
    if(x>=54 && x<58 && y>=player_y-29 && y<=player_y+29) rgb=12'hfff;
    if(x>=575 && x<598 && y>=ai_y-36 && y<=ai_y+36) rgb=12'h521;
    if(x>=580 && x<591 && y>=ai_y-33 && y<=ai_y+33) rgb=12'hf65;
    if(x>=584 && x<588 && y>=ai_y-29 && y<=ai_y+29) rgb=12'hffe;
    // trailing neon particles, oldest to newest
    if(serve==0) begin
     for(j=3;j>=0;j=j-1) begin
      dx=$signed({1'b0,x})-trail_x[j];
      dy=$signed({1'b0,y})-trail_y[j];
      if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<11) rgb=(j[0])?12'h077:12'h0aa;
     end
     dx=$signed({1'b0,x})-ball_x;
     dy=$signed({1'b0,y})-ball_y;
     if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<18) rgb=12'h167;
     if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<13) rgb=12'h8ff;
     if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<8) rgb=12'hfff;
    end else begin
     if(x>=313 && x<327 && y>=261 && y<275) rgb=12'hff3;
    end
   end
  end
 end
endmodule
