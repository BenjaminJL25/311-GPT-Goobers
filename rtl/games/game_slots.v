// Original 3-reel slot game with reel scroll, staggered braking, glow and
// win flashes. 10-credit entry; 4-symbol outcomes (80/8/0 returns).
module game_slots(
 input wire clk,rst,tick,go,input wire [15:0] rng,
 input wire can_bet,input wire [9:0] x,y,
 output reg debit,output reg [15:0] award,
 output reg [1:0] phase,output reg [15:0] metric,
 output reg [11:0] rgb
);
 reg [7:0] frames;
 reg [1:0] a,b,c,ta,tb,tc;
 reg [15:0] last_prize;
 reg [15:0] payout;
 reg [7:0] blink;
 integer i,cx,dx,dy,sdx,sdy,icon_y;
 reg [1:0] symbol;
 reg [11:0] col;
 reg stopped;
 always @* begin
  if(a==b && b==c) payout=80;
  else if(a==b || b==c || a==c) payout=8;
  else payout=0;
 end
 function [11:0] color_for;
  input [1:0] t;
  begin
   case(t)
    0:color_for=12'hf45;
    1:color_for=12'hff4;
    2:color_for=12'h4ef;
    default:color_for=12'hd7f;
   endcase
  end
 endfunction
 always @(posedge clk) begin
  debit<=0;award<=0;
  if(rst) begin
   phase<=0;frames<=0;blink<=0;
   a<=0;b<=1;c<=2;ta<=0;tb<=1;tc<=2;last_prize<=0;
  end else begin
   if(tick && blink!=0) blink<=blink-1'b1;
   if(go && phase!=1 && can_bet) begin
    debit<=1;phase<=1;frames<=0;blink<=0;last_prize<=0;
    ta<=rng[1:0];tb<=rng[5:4];tc<=rng[9:8];
   end else if(phase==1 && tick) begin
    frames<=frames+1'b1;
    if(frames<40) a<=a+1'b1;
    if(frames<60) b<=b+1'b1;
    if(frames<82) c<=c+1'b1;
    if(frames==40) a<=ta;
    if(frames==60) b<=tb;
    if(frames==82) c<=tc;
    if(frames==86) begin
     last_prize<=payout;award<=payout;
     phase<=payout!=0?2:3;blink<=90;
    end
   end
  end
 end
 always @* begin
  metric=last_prize;
  rgb=12'h211;
  if(y>=104 && y<434) begin
   rgb=(y[4])?12'h211:12'h112;
   // cabinet shadow, beveled brass, outer glowing marquee
   if(x>=83 && x<557 && y>=139 && y<397) rgb=12'h432;
   if(x>=90 && x<550 && y>=145 && y<391) rgb=12'hd96;
   if(x>=98 && x<542 && y>=151 && y<385) rgb=12'h321;
   if(x>=114 && x<526 && y>=169 && y<361) rgb=12'h161;
   if(y>=166 && y<172 && x>=110 && x<530) rgb=12'hffa;
   if(y>=360 && y<369 && x>=112 && x<530) rgb=12'hb64;
   if(y>=257 && y<265 && x>=112 && x<528) rgb=12'hf5b;
   for(i=0;i<3;i=i+1) begin
    cx=188+i*132;
    if(i==0) begin symbol=a;stopped=frames>=40;end
    else if(i==1) begin symbol=b;stopped=frames>=60;end
    else begin symbol=c;stopped=frames>=82;end
    col=color_for(symbol);
    if(x>=cx-55 && x<cx+55 && y>=181 && y<349) begin
     rgb=12'h223;
     if(x<cx-50 || x>cx+50) rgb=12'h8a6;
     if(y<188 || y>341) rgb=12'h456;
     if(phase==1 && !stopped && ((y+(frames*7))&5'h1f)<4) rgb=12'h556;
     dx=$signed({1'b0,x})-cx;
     dy=$signed({1'b0,y})-265;
     // LED-styled four graphic symbols with a small bounce while spinning.
     icon_y=(phase==1 && !stopped)?(($signed({1'b0,frames[1:0]})*2)-3):0;
     sdy=dy-icon_y;
     sdx=dx;
     case(symbol)
       0: begin // double cherry
         if(((sdx+18>=0?sdx+18:-(sdx+18))+(sdy-6>=0?sdy-6:-(sdy-6)))<29 ||
            ((sdx-18>=0?sdx-18:-(sdx-18))+(sdy-6>=0?sdy-6:-(sdy-6)))<29) rgb=col;
         if(((sdx+18>=0?sdx+18:-(sdx+18))+(sdy-6>=0?sdy-6:-(sdy-6)))<16 ||
            ((sdx-18>=0?sdx-18:-(sdx-18))+(sdy-6>=0?sdy-6:-(sdy-6)))<16) rgb=12'hf9a;
         if(sdx>=-5 && sdx<=5 && sdy>=-33 && sdy<=3) rgb=12'h6d5;
       end
       1: begin // golden seven
         if((sdy>=-29 && sdy<=-17 && sdx>=-29 && sdx<=31) ||
            (sdy>-17 && sdy<33 && sdx>=8-(sdy/2) && sdx<=19-(sdy/2))) rgb=col;
         if(sdy>=-29 && sdy<=-25 && sdx>=-22 && sdx<=23) rgb=12'hfff;
       end
       2: begin // diamond
         if((sdx>=0?sdx:-sdx)+(sdy>=0?sdy:-sdy)<43) rgb=col;
         if((sdx>=0?sdx:-sdx)+(sdy>=0?sdy:-sdy)<24) rgb=12'h9ff;
         if(sdx>=-2 && sdx<=2 && sdy>=-40 && sdy<40) rgb=12'hfff;
       end
       3: begin // star-shaped neon icon
         if(((sdx>=-9 && sdx<=9 && sdy>=-39 && sdy<=39) ||
             (sdy>=-9 && sdy<=9 && sdx>=-39 && sdx<=39) ||
             ((sdx>=0?sdx:-sdx)+(sdy>=0?sdy:-sdy)<36))) rgb=col;
         if(sdx>=-6 && sdx<=6 && sdy>=-6 && sdy<=6) rgb=12'hfff;
       end
     endcase
     if(phase==2 && blink[3] && y>=336 && y<345) rgb=12'hff8;
    end
   end
   if(phase==1 && y>=376 && y<384 && x>=106 && x<106+frames*5)
    rgb=12'h3ff;
  end
 end
endmodule
