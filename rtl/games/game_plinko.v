// Eight independent left/right steps. Smooth sub-step motion at 60Hz.
// 10-credit stake, nine pockets; palette / motion independent of payout.
module game_plinko(
 input wire clk,rst,tick,go,input wire [15:0] rng,
 input wire can_bet,input wire [9:0] x,y,
 output reg debit,output reg [15:0] award,
 output reg [1:0] phase,output reg [15:0] metric,
 output reg [11:0] rgb
);
 reg [7:0] path;
 reg [3:0] row_idx,rights;
 reg [3:0] subframe;
 reg [6:0] celebration;
 reg [15:0] last_prize;
 function [15:0] prize;
  input [3:0] bin;
  begin
   case(bin)
    0,8: prize=80;
    1,7: prize=25;
    2,6: prize=15;
    3,5: prize=10;
    default: prize=0;
   endcase
  end
 endfunction
 integer i,j,k,pegx,pegy,binx,ballx,bally,dx,dy;
 always @(posedge clk) begin
  debit<=0;award<=0;
  if(rst) begin
   phase<=0;path<=0;row_idx<=0;rights<=0;subframe<=0;
   celebration<=0;last_prize<=0;
  end else begin
   if(tick && celebration!=0) celebration<=celebration-1'b1;
   if(phase!=1 && go && can_bet) begin
    debit<=1;phase<=1;path<=rng[7:0];row_idx<=0;rights<=0;
    subframe<=0;celebration<=0;last_prize<=0;
   end else if(tick && phase==1) begin
    if(subframe==11) begin
     subframe<=0;
     if(row_idx==8) begin
      award<=prize(rights);last_prize<=prize(rights);
      phase<=prize(rights)!=0?2:3;celebration<=55;
     end else begin
      rights<=rights+path[row_idx];
      row_idx<=row_idx+1'b1;
     end
    end else subframe<=subframe+1'b1;
   end
  end
 end
 always @* begin
  metric=(phase==1)?{12'd0,row_idx}:last_prize;
  ballx=320+rights*42-row_idx*21;
  bally=131+row_idx*31;
  if(row_idx<8) begin
   if(path[row_idx]) ballx=ballx+(subframe*21)/12;
   else ballx=ballx-(subframe*21)/12;
   bally=bally+(subframe*31)/12;
  end else if(row_idx==8) bally=bally+subframe*2;
  rgb=12'h102;
  if(y>=104 && y<434) begin
   rgb=12'h112;
   if(x>=95 && x<=545 && y>=120 && y<=425) begin
    rgb=12'h102;
    // Pegs with bright centers and colored shadows.
    for(i=0;i<8;i=i+1) begin
     for(j=0;j<=i;j=j+1) begin
      pegx=320+j*42-i*21;
      pegy=165+i*31;
      dx=$signed({1'b0,x})-pegx;
      dy=$signed({1'b0,y})-pegy;
      if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<=10) rgb=12'h137;
      if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<=7) rgb=12'h6bf;
      if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<=3) rgb=12'hfff;
     end
    end
    for(k=0;k<9;k=k+1) begin
     binx=152+k*42;
     if(x>=binx-20 && x<binx+20 && y>=387 && y<=419) begin
      case(k)
       0,8: rgb=12'hf48;
       1,7: rgb=12'hc8e;
       2,6: rgb=12'h48e;
       3,5: rgb=12'h2b9;
       default:rgb=12'h375;
      endcase
      if(y<=391 || (x>=binx-19 && x<=binx-17) || (x>=binx+16 && x<=binx+19)) rgb=12'hfff;
      if(phase!=1 && celebration!=0 && rights==k && celebration[3]) rgb=12'hffd;
     end
    end
    if(phase==1) begin
     dx=$signed({1'b0,x})-ballx;
     dy=$signed({1'b0,y})-bally;
     if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<=18) rgb=12'h856;
     if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<=12) rgb=12'hff3;
     if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<=7) rgb=12'hfff;
    end
   end
  end
 end
endmodule
