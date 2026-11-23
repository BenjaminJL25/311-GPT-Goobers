// SNAKE: sub-frame animated head, food shimmer, body geometry,
// input direction memory, self/wall collision. 2 fake credits per food.
module game_snake(
 input wire clk,rst,tick,go,up,down,left,right,
 input wire [15:0] rng,input wire [9:0] x,y,
 output reg debit,output reg [15:0] award,
 output reg [1:0] phase,output reg [15:0] metric,
 output reg [11:0] rgb
);
 reg [4:0] bodyx[0:31],bodyy[0:31];
 reg [4:0] head_prev_x,head_prev_y;
 reg [5:0] length;
 reg [1:0] dir,wanted;
 reg [2:0] subframe;
 reg [4:0] foodx,foody;
 reg [15:0] points;
 reg [5:0] food_glow;
 integer i,j,rj,nx,ny,bx,by,dx,dy,hx,hy;
 reg hit,eat;
 reg [1:0] used_dir;
 always @* begin
  used_dir=wanted;
  nx=bodyx[0];ny=bodyy[0];
  case(used_dir)
   0:nx=nx+1;
   1:ny=ny+1;
   2:nx=nx-1;
   3:ny=ny-1;
  endcase
  hit=(nx<0 || nx>=30 || ny<0 || ny>=18);
  eat=(nx==foodx && ny==foody);
  for(j=0;j<32;j=j+1) begin
   // Last tail cell vacates when not growing.
   if(j<length && (eat || j<length-1) && bodyx[j]==nx && bodyy[j]==ny)
    hit=1;
  end
 end
 always @(posedge clk) begin
  debit<=0;award<=0;
  if(rst) begin
   phase<=0;length<=4;dir<=0;wanted<=0;subframe<=0;
   foodx<=21;foody<=9;food_glow<=0;points<=0;
   head_prev_x<=15;head_prev_y<=9;
   for(i=0;i<32;i=i+1) begin bodyx[i]<=15;bodyy[i]<=9;end
  end else if(phase!=1 && go) begin
   phase<=1;length<=4;dir<=0;wanted<=0;subframe<=0;
   points<=0;food_glow<=0;head_prev_x<=15;head_prev_y<=9;
   for(i=0;i<32;i=i+1) begin
    bodyx[i]<=i<4?(15-i):0;bodyy[i]<=9;
   end
   foodx<=rng[4:0]%30;foody<=rng[9:5]%18;
  end else if(phase==1) begin
   if(up && dir!=1) wanted<=3;
   else if(down && dir!=3) wanted<=1;
   else if(left && dir!=0) wanted<=2;
   else if(right && dir!=2) wanted<=0;
   if(tick) begin
    food_glow<=food_glow+1'b1;
    if(subframe==5) begin
     subframe<=0;
     dir<=wanted;
     if(hit) phase<=3;
     else begin
      head_prev_x<=bodyx[0];head_prev_y<=bodyy[0];
      for(i=31;i>0;i=i-1) begin bodyx[i]<=bodyx[i-1];bodyy[i]<=bodyy[i-1];end
      bodyx[0]<=nx[4:0];bodyy[0]<=ny[4:0];
      if(eat) begin
       if(length<32) length<=length+1'b1;
       points<=points+1'b1;award<=2;
       foodx<=rng[4:0]%30;foody<=rng[9:5]%18;
      end
     end
    end else subframe<=subframe+1'b1;
   end
  end
 end
 always @* begin
  metric=points;
  rgb=12'h011;
  if(y>=104 && y<434) begin
   rgb=12'h012;
   if(x>=79 && x<561 && y>=119 && y<410) begin
    rgb=((x[4]^y[4]))?12'h123:12'h132;
    if(x<81 || x>=559 || y<121 || y>=407) rgb=12'h4b8;
    // Pulsating fruit with highlight, leaves and tiny drop shadow.
    dx=$signed({1'b0,x})-(88+foodx*16);
    dy=$signed({1'b0,y})-(128+foody*16);
    if((dx>=0?dx:-dx)+(dy>=0?dy:-dy) < (food_glow[3]?16:13)) rgb=12'hc23;
    if((dx>=0?dx:-dx)+(dy>=0?dy:-dy)<10) rgb=12'hf45;
    if(dx>=-4 && dx<=-1 && dy>=-5 && dy<=-2) rgb=12'hffa;
    if(dx>=0 && dx<=5 && dy>=-12 && dy<=-7) rgb=12'h6d6;
    for(rj=31;rj>=0;rj=rj-1) begin
     if(rj<length) begin
      bx=80+bodyx[rj]*16;
      by=120+bodyy[rj]*16;
      if(rj==0) begin
       hx=80+head_prev_x*16+
          (($signed({1'b0,bodyx[0]})-$signed({1'b0,head_prev_x}))*16)*(subframe+1)/6;
       hy=120+head_prev_y*16+
          (($signed({1'b0,bodyy[0]})-$signed({1'b0,head_prev_y}))*16)*(subframe+1)/6;
       bx=hx;by=hy;
      end
      if(x>=bx+1 && x<bx+15 && y>=by+1 && y<by+15) begin
       rgb=(rj==0)?12'h9f4:((rj[0])?12'h3b8:12'h2d9);
       if(x>=bx+3 && x<bx+12 && y>=by+2 && y<by+5) rgb=(rj==0)?12'hcfa:12'h5ca;
      end
      if(rj==0) begin
       if(x>=bx+10 && x<bx+13 && y>=by+4 && y<by+7) rgb=12'h132;
       if(x>=bx+10 && x<bx+13 && y>=by+10 && y<by+13) rgb=12'h132;
      end
     end
    end
   end
  end
 end
endmodule
