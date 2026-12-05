// Rift Dodge: survive telegraphed lane skillshots. Endless waves earn points.
module game_dodge(input wire clk,rst,tick,go,input wire [17:0] held,press,
 input wire [9:0] x,y, output reg [15:0] award,metric,
 output reg [1:0] phase,output reg [11:0] rgb);
 reg [9:0] px,py;
 reg [7:0] age,flash,dash_cd;
 reg [5:0] wave;
 reg [2:0] hp;
 reg [15:0] lfsr;
 reg [9:0] lane0,lane1;
 reg vertical, dash_q;
 // Up to sixteen seekers accelerate toward the player every eight frames. Limited
 // turning and lifetime let the player bait them, sidestep, or dash through.
 reg [6:0] life [0:15];
 // A seeker lives 100 frames at at most 4 pixels/frame: -370..1010.
 reg signed [10:0] sx [0:15],sy [0:15];
 reg signed [3:0] vx [0:15],vy [0:15];
 integer j,k;
 reg signed [3:0] limit;
 reg [4:0] spawn_count;
 reg seeker_hit;
 reg signed [11:0] nx,ny,step;
 reg signed [12:0] shot;
 wire signed [12:0] shot_age=$signed({1'b0,age})-13'sd42;
 wire [3:0] shot_speed=wave>=32?4'd9:4'd5+{1'b0,wave[5:3]};
 wire signed [11:0] pixel_x=$signed({2'b0,x}),pixel_y=$signed({2'b0,y});
 reg signed [11:0] dx=0,dy=0;
 reg [9:0] raster_x=0,raster_y=0;
 reg signed [11:0] raster_px=0,raster_py=0;
 reg signed [12:0] shot_q=0;
 always @(posedge clk) begin
  raster_x<=x;raster_y<=y;raster_px<=pixel_x;raster_py<=pixel_y;
  dx<=pixel_x-$signed({2'b0,px});dy<=pixel_y-$signed({2'b0,py});
  shot_q<=shot;
 end
 reg hit;
 always @* begin
  step=(dash_cd>52)?10:3;
  nx=$signed({2'b0,px});ny=$signed({2'b0,py});
  if(held[2]||held[9]) nx=nx-step;
  if(held[3]||held[10]) nx=nx+step;
  if(held[0]||held[7]) ny=ny-step;
  if(held[1]||held[8]) ny=ny+step;
  if(nx<30) nx=30;if(nx>610) nx=610;    
  if(ny<132) ny=132;if(ny>414) ny=414;
  shot=shot_age*$signed({1'b0,shot_speed});
  spawn_count=wave>=30?16:1+(wave>>1);
  hit=0;
  seeker_hit=0;limit=wave>=8?4:3;
  for(j=0;j<16;j=j+1)
   if(life[j]!=0 && nx+13>=sx[j] && nx-13<=sx[j] && ny+13>=sy[j] && ny-13<=sy[j]) seeker_hit=1;
  if(age>=42 && flash==0 && dash_cd<=52) begin
   if(!vertical) hit=(nx+10>=shot && nx-10<=shot+18 && ((ny+10>=$signed({1'b0,lane0})-13'sd4 && ny-10<=$signed({1'b0,lane0})+13'sd4)||(ny+10>=$signed({1'b0,lane1})-13'sd4 && ny-10<=$signed({1'b0,lane1})+13'sd4)));
   else hit=(ny+10>=110+shot && ny-10<=110+shot+18 && ((nx+10>=$signed({1'b0,lane0})-13'sd4 && nx-10<=$signed({1'b0,lane0})+13'sd4)||(nx+10>=$signed({1'b0,lane1})-13'sd4 && nx-10<=$signed({1'b0,lane1})+13'sd4)));
  end
  if(seeker_hit && flash==0 && dash_cd<=52) hit=1;
 end
 always @(posedge clk) begin
  award<=0;
  if(rst) begin phase<=0;px<=320;py<=270;age<=0;wave<=0;hp<=3;flash<=0;dash_cd<=0;dash_q<=0;lfsr<=16'hcafe;lane0<=250;lane1<=340;vertical<=0;metric<=0;
   for(k=0;k<16;k=k+1) begin life[k]<=0;sx[k]<=0;sy[k]<=0;vx[k]<=0;vy[k]<=0;end
  end
  else begin
   if(press[4]||press[14]) dash_q<=1;
   if(go && phase!=1) begin phase<=1;px<=320;py<=270;age<=0;wave<=0;hp<=3;flash<=0;dash_cd<=0;dash_q<=0;lane0<=250;lane1<=340;vertical<=0;metric<=0;
    for(k=0;k<16;k=k+1) begin life[k]<=0;sx[k]<=0;sy[k]<=0;vx[k]<=0;vy[k]<=0;end
   end
   else if(tick && phase==1) begin
    px<=nx;py<=ny;dash_q<=0;
    for(k=0;k<16;k=k+1) begin
     if(life[k]!=0) begin
      life[k]<=life[k]-1'b1;sx[k]<=sx[k]+vx[k];sy[k]<=sy[k]+vy[k];
      if(age[2:0]==0) begin
       if($signed({1'b0,px})>sx[k] && vx[k]<limit) vx[k]<=vx[k]+1;
       else if($signed({1'b0,px})<sx[k] && vx[k]>-limit) vx[k]<=vx[k]-1;
       if($signed({1'b0,py})>sy[k] && vy[k]<limit) vy[k]<=vy[k]+1;
       else if($signed({1'b0,py})<sy[k] && vy[k]>-limit) vy[k]<=vy[k]-1;
      end
     end
     if(k<spawn_count && age==30+k*3) begin
      life[k]<=100;
      sx[k]<=k[0]?610:30;sy[k]<=132+(k>>1)*38;
      vx[k]<=k[0]?-2:2;vy[k]<=(k<8)?2:-2;
     end
    end
    if(dash_cd!=0) dash_cd<=dash_cd-1'b1;
    if((dash_q||press[4]||press[14]) && dash_cd==0) dash_cd<=60;
    if(flash!=0) flash<=flash-1'b1;
    if(hit) begin flash<=48;hp<=hp-1'b1;if(hp==1) phase<=3;end
    if((!vertical && shot>650 && age>=42) || (vertical && shot>330 && age>=42)) begin
     age<=0;if(wave!=63) wave<=wave+1'b1;if(metric!=65535) metric<=metric+1'b1;
     lfsr<={lfsr[14:0],lfsr[15]^lfsr[13]^lfsr[12]^lfsr[10]};vertical<=!vertical;
     if(!vertical) begin lane0<=64+{lfsr[7:0],1'b0};lane1<=350+{2'b0,lfsr[15:8]};end
     else begin lane0<=140+lfsr[6:0];lane1<=270+lfsr[13:7];end
     if(!hit || hp>1) award<=10;
    end else age<=age+1'b1;
   end
  end
 end
 // Sized arithmetic avoids synthesizing 32-bit subtract/abs/add chains per sprite.
 function [11:0] absval(input signed [11:0] v);
  begin absval=v<0?-v:v;end
 endfunction
 function diamond(input signed [11:0] ax,ay,input [5:0] radius);
  reg [12:0] distance;
  begin distance={1'b0,absval(ax)}+{1'b0,absval(ay)};diamond=distance<{7'd0,radius};end
 endfunction
 reg [11:0] background,foreground,background_q,foreground_q;
 reg foreground_on,foreground_on_q;
 // Evaluate sprites in parallel, then resolve their original drawing priority
 // through a balanced tree after the pixel registers (two-clock RGB latency).
 reg [2:0] sprite_q [0:15];
 genvar r;
 generate for(r=0;r<16;r=r+1) begin: sprite_pixels
  reg signed [11:0] sd_x=0,sd_y=0;
  always @(posedge clk) begin sd_x<=pixel_x-sx[r];sd_y<=pixel_y-sy[r];end
  wire emitter=r<spawn_count && age<30+r*3 &&
    diamond(raster_px-(r%2?12'sd610:12'sd30),raster_py-(12'sd132+(r/2)*12'sd38),6'd9);
  wire body=life[r]!=0 && diamond(sd_x,sd_y,6'd5);
  wire core=life[r]!=0 && diamond(sd_x,sd_y,6'd2);
  always @(posedge clk)
   if(rst || phase!=1) sprite_q[r]<=0;
   else sprite_q[r]<=core?3'd4:body?3'd3:emitter?(age[2]?3'd2:3'd1):3'd0;
 end endgenerate
 wire [2:0] pair [0:7];wire [2:0] quad [0:3];wire [2:0] octet [0:1];
 generate for(r=0;r<8;r=r+1) begin: resolve_pairs
  assign pair[r]=sprite_q[r*2+1]!=0?sprite_q[r*2+1]:sprite_q[r*2];
 end
 for(r=0;r<4;r=r+1) begin: resolve_quads
  assign quad[r]=pair[r*2+1]!=0?pair[r*2+1]:pair[r*2];
 end
 for(r=0;r<2;r=r+1) begin: resolve_octets
  assign octet[r]=quad[r*2+1]!=0?quad[r*2+1]:quad[r*2];
 end endgenerate
 wire [2:0] sprite=octet[1]!=0?octet[1]:octet[0];
 always @* begin
  background=12'h132;
  if(raster_x[5:0]==0||raster_y[5:0]==0) background=12'h243;
  if(raster_x<15||raster_x>624||raster_y<115||raster_y>426) background=12'h354;
  if((raster_x[6:0]<4 && raster_y[6:0]<4)||(raster_x[6:0]>122 && raster_y[6:0]>122)) background=12'h586;
  if(phase==1) begin
   if(age<42) begin
    if((!vertical&&(absval(raster_py-$signed({2'b0,lane0}))<6||absval(raster_py-$signed({2'b0,lane1}))<6))||(vertical&&(absval(raster_px-$signed({2'b0,lane0}))<6||absval(raster_px-$signed({2'b0,lane1}))<6))) background=age[3]?12'h932:12'h642;
   end else begin
    if(!vertical && raster_px>=shot_q && raster_px<shot_q+18 && (absval(raster_py-$signed({2'b0,lane0}))<5||absval(raster_py-$signed({2'b0,lane1}))<5)) background=(raster_px>shot_q+12)?12'hfff:12'hf53;
    if(vertical && raster_py>=13'sd110+shot_q && raster_py<13'sd128+shot_q && (absval(raster_px-$signed({2'b0,lane0}))<5||absval(raster_px-$signed({2'b0,lane1}))<5)) background=(raster_py>13'sd122+shot_q)?12'hfff:12'hb5f;
   end
  end
  foreground=0;foreground_on=0;
  if(diamond(dx,dy,6'd20)) begin foreground=12'h265;foreground_on=1;end
  if((flash==0||flash[2]) && diamond(dx,dy,6'd13)) begin foreground=(dash_cd>52)?12'hfff:12'h3df;foreground_on=1;end
  if(absval(dx)<4&&absval(dy)<4) begin foreground=12'hdff;foreground_on=1;end
  if(raster_y>=118&&raster_y<126&&raster_x>=22&&raster_x<22+hp*30) begin foreground=12'hf57;foreground_on=1;end
  if(raster_y>=118&&raster_y<126&&raster_x>=530&&raster_x<590) begin foreground=(raster_x<590-dash_cd)?12'h3df:12'h345;foreground_on=1;end
 end
 always @(posedge clk) begin
  background_q<=rst?12'd0:background;
  foreground_q<=foreground;foreground_on_q<=!rst && foreground_on;
 end
 always @* begin
  case(sprite)
   1:rgb=12'h713;2:rgb=12'hf5b;3:rgb=12'hf3b;4:rgb=12'hfff;
   default:rgb=background_q;
  endcase
  if(foreground_on_q) rgb=foreground_q;
 end
endmodule
