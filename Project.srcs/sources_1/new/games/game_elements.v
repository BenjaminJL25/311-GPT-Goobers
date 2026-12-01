// ELEMENTAL DUO — two-player, three-level co-operative platform game.
// Native 640x480 raster art; active playfield y=104..433.
// P1: A/D movement, W jump. P2: Left/Right movement, Up jump.
// Board BTNL/BTNR/BTNU may provide P2 controls via arcade_top.
// Collect all three coins and bring BOTH players to the green exit.
// Non-wagering game; coins and level clears give shared points.
module game_elements(
 input wire clk,rst,tick,go,
 input wire p1_left,p1_right,p1_jump,
 input wire p2_left,p2_right,p2_jump,
 input wire [9:0] x,y,
 output reg [15:0] award,
 output reg [1:0] phase, output reg [15:0] metric,
 output reg [11:0] rgb
);
 localparam integer GROUND=408;
 localparam integer HEIGHT=20;
 reg [1:0] level;
 reg [2:0] coin_mask, lives;
 reg [4:0] total_coins;
 reg [9:0] ax,ay,bx,by;
 reg signed [5:0] av,bv;
 reg on_a,on_b;
 reg jump_q_a,jump_q_b;
 reg [5:0] immunity;
 reg [7:0] anim;

 // Three different obstacle courses: platforms, coins, and spike pits.
 integer pl0a,pl0b,pl0y,pl1a,pl1b,pl1y,pl2a,pl2b,pl2y;
 integer cx0,cy0,cx1,cy1,cx2,cy2;
 integer hz0a,hz0b,hz1a,hz1b;
 always @* begin
  pl0a=116;pl0b=213;pl0y=356;
  pl1a=265;pl1b=367;pl1y=307;
  pl2a=414;pl2b=522;pl2y=358;
  cx0=163;cy0=328;cx1=314;cy1=279;cx2=465;cy2=330;
  hz0a=232;hz0b=260;hz1a=374;hz1b=400;
  case(level)
   2'd1: begin
    pl0a=120;pl0b=218;pl0y=350;
    pl1a=270;pl1b=364;pl1y=295;
    pl2a=418;pl2b=515;pl2y=351;
    cx0=168;cy0=322;cx1=316;cy1=267;cx2=463;cy2=323;
    hz0a=234;hz0b=267;hz1a=374;hz1b=409;
   end
   2'd2: begin
    pl0a=111;pl0b=207;pl0y=357;
    pl1a=259;pl1b=349;pl1y=309;
    pl2a=401;pl2b=510;pl2y=263;
    cx0=155;cy0=329;cx1=305;cy1=281;cx2=453;cy2=235;
    hz0a=213;hz0b=251;hz1a=356;hz1b=395;
   end
   default: begin end
  endcase
 end

 function near_coin;
  input integer px,py,cx,cy;
  begin
   near_coin=(px+16>cx-12 && px<cx+12 && py+20>cy-13 && py<cy+13);
  end
 endfunction

 integer next_ax,next_ay,next_av,next_bx,next_by,next_bv;
 reg next_on_a,next_on_b;
 reg [2:0] pickups;
 reg hit_spikes,exit_reached;
 integer coin_count;
 always @* begin
  // Compute the NEXT state once, then commit it on the 60-Hz enable.
  // 4 px/frame horizontally, gravity 1 px/frame^2, jump velocity -12.
  next_ax=ax;next_bx=bx;
  if(p1_left && !p1_right && ax>16) next_ax=ax-4;
  else if(p1_right && !p1_left && ax<606) next_ax=ax+4;
  if(p2_left && !p2_right && bx>16) next_bx=bx-4;
  else if(p2_right && !p2_left && bx<606) next_bx=bx+4;
  next_ay=ay;next_by=by;
  next_av=av;next_bv=bv;
  next_on_a=0;next_on_b=0;
  if(on_a && !(jump_q_a || p1_jump)) next_av=0;
  else if(on_a && (jump_q_a || p1_jump)) next_av=-14;
  else if(next_av<10) next_av=next_av+1;
  if(on_b && !(jump_q_b || p2_jump)) next_bv=0;
  else if(on_b && (jump_q_b || p2_jump)) next_bv=-14;
  else if(next_bv<10) next_bv=next_bv+1;
  next_ay=$signed({1'b0,ay})+next_av;
  next_by=$signed({1'b0,by})+next_bv;
  // Ground and platforms are one-way: land on top; jump up through them.
  if(next_ay+HEIGHT>=GROUND) begin
   next_ay=GROUND-HEIGHT;next_av=0;next_on_a=1;
  end else if(next_av>=0) begin
   if(ay+HEIGHT<=pl0y && next_ay+HEIGHT>=pl0y && next_ax+16>pl0a && next_ax<pl0b) begin
    next_ay=pl0y-HEIGHT;next_av=0;next_on_a=1;
   end else if(ay+HEIGHT<=pl1y && next_ay+HEIGHT>=pl1y && next_ax+16>pl1a && next_ax<pl1b) begin
    next_ay=pl1y-HEIGHT;next_av=0;next_on_a=1;
   end else if(ay+HEIGHT<=pl2y && next_ay+HEIGHT>=pl2y && next_ax+16>pl2a && next_ax<pl2b) begin
    next_ay=pl2y-HEIGHT;next_av=0;next_on_a=1;
   end
  end
  if(next_by+HEIGHT>=GROUND) begin
   next_by=GROUND-HEIGHT;next_bv=0;next_on_b=1;
  end else if(next_bv>=0) begin
   if(by+HEIGHT<=pl0y && next_by+HEIGHT>=pl0y && next_bx+16>pl0a && next_bx<pl0b) begin
    next_by=pl0y-HEIGHT;next_bv=0;next_on_b=1;
   end else if(by+HEIGHT<=pl1y && next_by+HEIGHT>=pl1y && next_bx+16>pl1a && next_bx<pl1b) begin
    next_by=pl1y-HEIGHT;next_bv=0;next_on_b=1;
   end else if(by+HEIGHT<=pl2y && next_by+HEIGHT>=pl2y && next_bx+16>pl2a && next_bx<pl2b) begin
    next_by=pl2y-HEIGHT;next_bv=0;next_on_b=1;
   end
  end
  pickups=3'b000;
  if(!coin_mask[0] && near_coin(next_ax,next_ay,cx0,cy0)) pickups[0]=1;
  if(!coin_mask[1] && near_coin(next_bx,next_by,cx1,cy1)) pickups[1]=1;
  if(!coin_mask[2] && (near_coin(next_ax,next_ay,cx2,cy2) || near_coin(next_bx,next_by,cx2,cy2))) pickups[2]=1;
  coin_count=(pickups[0]?1:0)+(pickups[1]?1:0)+(pickups[2]?1:0);
  // Water (blue player) is safe in the left pool; fire is safe in the right pool.
  hit_spikes=(next_ax+15>hz1a && next_ax<hz1b && next_ay+20>401) ||
             (next_bx+15>hz0a && next_bx<hz0b && next_by+20>401);
  // Coin collection, a co-op gate, and three escalating levels.
  exit_reached=((coin_mask | pickups)==3'b111) &&
               next_ax>=566 && next_bx>=566 &&
               next_ay>=GROUND-HEIGHT && next_by>=GROUND-HEIGHT;
 end

 always @(posedge clk) begin
  award<=0;
  if(rst) begin
   phase<=0;level<=0;coin_mask<=0;total_coins<=0;lives<=5;
   ax<=42;ay<=GROUND-HEIGHT;bx<=77;by<=GROUND-HEIGHT;
   av<=0;bv<=0;on_a<=1;on_b<=1;
   jump_q_a<=0;jump_q_b<=0;immunity<=0;anim<=0;
  end else if(phase!=1 && go) begin
   phase<=1;level<=0;coin_mask<=0;total_coins<=0;lives<=5;
   ax<=42;ay<=GROUND-HEIGHT;bx<=77;by<=GROUND-HEIGHT;
   av<=0;bv<=0;on_a<=1;on_b<=1;
   jump_q_a<=0;jump_q_b<=0;immunity<=45;anim<=0;
  end else if(phase==1) begin
   if(p1_jump) jump_q_a<=1;
   if(p2_jump) jump_q_b<=1;
   if(tick) begin
    anim<=anim+1'b1;
    jump_q_a<=0;jump_q_b<=0;
    if(immunity!=0) immunity<=immunity-1'b1;
    if(hit_spikes && immunity==0) begin
     if(lives==1) begin lives<=0;phase<=3;end
     else begin
      lives<=lives-1'b1;
      ax<=42;ay<=GROUND-HEIGHT;bx<=77;by<=GROUND-HEIGHT;
      av<=0;bv<=0;on_a<=1;on_b<=1;
      immunity<=60;
     end
    end else if(exit_reached) begin
     if(level==2) begin
      total_coins<=total_coins+coin_count;
      coin_mask<=coin_mask|pickups;
      award<=coin_count*10+100;
      phase<=2;
     end else begin
      total_coins<=total_coins+coin_count;
      award<=coin_count*10+50;
      level<=level+1'b1;
      coin_mask<=0;
      ax<=42;ay<=GROUND-HEIGHT;bx<=77;by<=GROUND-HEIGHT;
      av<=0;bv<=0;on_a<=1;on_b<=1;
      immunity<=45;
     end
    end else begin
     ax<=next_ax;ay<=next_ay;av<=next_av;on_a<=next_on_a;
     bx<=next_bx;by<=next_by;bv<=next_bv;on_b<=next_on_b;
     if(pickups!=0) begin
      coin_mask<=coin_mask|pickups;
      total_coins<=total_coins+coin_count;
      award<=coin_count*10;
     end
    end
   end
  end
 end

 // Render only within the existing game window; RGB is combined by arcade_top.
 integer dx,dy,coin_dx,coin_dy,abs_cx,abs_cy;
 integer i,plat_left,plat_right,plat_y,coin_x,coin_y;
 reg [2:0] coin_bits;
 reg hazard_here;
 always @* begin
  metric=(level+1)*100+total_coins;
  rgb=12'h013;
  if(y>=104 && y<434) begin
   // Three-color gradient sky, scalloped moving clouds, distant mountains.
   if(y<175) rgb=12'h236;
   else if(y<255) rgb=12'h348;
   else if(y<335) rgb=12'h459;
   else rgb=12'h477;
   if(level==1) begin
    if(y<175) rgb=12'h624;
    else if(y<255) rgb=12'h846;
    else if(y<335) rgb=12'ha76;
    else rgb=12'h987;
   end else if(level==2) begin
    if(y<175) rgb=12'h213;
    else if(y<255) rgb=12'h426;
    else if(y<335) rgb=12'h648;
    else rgb=12'h657;
   end
   if(y>255+(x[6]?x[5:0]:(63-x[5:0]))) rgb=12'h356;
   if(y>315+(x[5]?x[4:0]:(31-x[4:0]))) rgb=12'h254;
   if((x>=95+anim[5:2] && x<155+anim[5:2] && y>=161 && y<173) ||
      (x>=330+anim[6:3] && x<412+anim[6:3] && y>=189 && y<200) ||
      (x>=520-anim[5:2] && x<578-anim[5:2] && y>=148 && y<161)) rgb=12'hbde;
   // Ground with a top grass lip and pixelated dirt texture.
   if(y>=408) rgb=((x[4]^y[3])?12'h563:12'h452);
   if(y>=408 && y<=413) rgb=12'h7d4;
   if(y>=414 && x[4:0]<5 && y[4:0]>12) rgb=12'h785;
   // Platforms, with solid supporting surface and shimmering grass.
   for(i=0;i<3;i=i+1) begin
    plat_left=pl0a;plat_right=pl0b;plat_y=pl0y;
    if(i==1) begin plat_left=pl1a;plat_right=pl1b;plat_y=pl1y;end
    else if(i==2) begin plat_left=pl2a;plat_right=pl2b;plat_y=pl2y;end
    if(x>=plat_left && x<plat_right && y>=plat_y && y<plat_y+12) begin
     rgb=(y<plat_y+4)?12'h9e6:((x[4]^y[2])?12'h576:12'h685);
     if(y==plat_y+4) rgb=12'hcf9;
     if(x<plat_left+3 || x>=plat_right-3) rgb=12'h364;
    end
   end
   // Coin badges: gold diamond rings with small animated sparkle.
   for(i=0;i<3;i=i+1) begin
    coin_x=cx0;coin_y=cy0;
    if(i==1) begin coin_x=cx1;coin_y=cy1;end
    else if(i==2) begin coin_x=cx2;coin_y=cy2;end
    coin_bits=coin_mask;
    dx=$signed({1'b0,x})-coin_x;dy=$signed({1'b0,y})-coin_y;
    abs_cx=dx<0?-dx:dx;abs_cy=dy<0?-dy:dy;
    if(!coin_bits[i]) begin
     if(abs_cx+abs_cy<=14) rgb=12'hc80;
     if(abs_cx+abs_cy<=11) rgb=(i==0)?12'h3cf:(i==1)?12'hf75:12'hfd2;
     if(abs_cx+abs_cy<=7) rgb=12'hff8;
     if(abs_cx<=2 && abs_cy<=8) rgb=12'hfff;
     if(anim[3] && abs_cx+abs_cy>=15 && abs_cx+abs_cy<=17 && abs_cx<=2) rgb=12'hffc;
    end
   end
   // Animated elemental pools: cyan water and orange lava.
   if(y>=401 && y<414 && x>=hz0a && x<hz0b)
    rgb=(y==401+((x[3:1]+anim[4:2])&3))?12'hbff:12'h079;
   if(y>=401 && y<414 && x>=hz1a && x<hz1b)
    rgb=(y==401+((x[3:1]+anim[4:2])&3))?12'hff5:12'hd40;
   // Co-op exit. Both characters must touch it after collecting 3 coins.
   if(x>=573 && x<621 && y>=356 && y<408) begin
    rgb=((coin_mask==3'b111)?12'h194:12'h421);
    if(x>=578 && x<615 && y>=361 && y<405)
     rgb=((coin_mask==3'b111)?12'h3c7:12'h814);
    if(x>=585 && x<608 && y>=370 && y<405)
     rgb=((coin_mask==3'b111)?(anim[4]?12'h8fc:12'h4a7):12'h332);
    if(x>=608 && x<613 && y>=383 && y<390) rgb=12'hff8;
    if(y>=353 && y<359) rgb=12'hffe;
   end
   // HUD in the playfield: coin progress (3 circles) and 5 hearts/lives.
   for(i=0;i<3;i=i+1) begin
    dx=$signed({1'b0,x})-(32+i*23);dy=$signed({1'b0,y})-130;
    if((dx<0?-dx:dx)+(dy<0?-dy:dy)<11)
      rgb=coin_mask[i]?12'hfd3:12'h456;
   end
   for(i=0;i<5;i=i+1) begin
    dx=$signed({1'b0,x})-(483+i*24);dy=$signed({1'b0,y})-128;
    if((dx<0?-dx:dx)+(dy<0?-dy:dy)<9)
     rgb=i<lives?12'hf68:12'h434;
   end
   // Pixel-art player 1: teal explorer (P1, A/D/W).
   if(x>=ax && x<ax+16 && y>=ay && y<ay+HEIGHT && (immunity==0 || anim[2])) begin
    dx=$signed({1'b0,x})-ax;dy=$signed({1'b0,y})-ay;
    if(dy<=6 && dx>=2 && dx<=13) rgb=12'h9ff;
    else if(dy<=16 && dx>=1 && dx<=14) rgb=12'h0ba;
    else if(dy>16 && (dx<5 || dx>10)) rgb=12'h135;
    if(dy>=2 && dy<=5 && dx>=9 && dx<=11) rgb=12'h124;
    if(dy>=11 && dy<=14 && dx>=4 && dx<=7) rgb=12'h5de;
    if(dy>=17 && anim[3] && (p1_left||p1_right)) rgb=12'h2ef;
   end
   // Pixel-art player 2: coral explorer (arrows or board buttons).
   if(x>=bx && x<bx+16 && y>=by && y<by+HEIGHT && (immunity==0 || anim[2])) begin
    dx=$signed({1'b0,x})-bx;dy=$signed({1'b0,y})-by;
    if(dy<=6 && dx>=2 && dx<=13) rgb=12'hffd;
    else if(dy<=16 && dx>=1 && dx<=14) rgb=12'hf75;
    else if(dy>16 && (dx<5 || dx>10)) rgb=12'h513;
    if(dy>=2 && dy<=5 && dx>=9 && dx<=11) rgb=12'h321;
    if(dy>=11 && dy<=14 && dx>=4 && dx<=7) rgb=12'hfa3;
    if(dy>=17 && anim[3] && (p2_left||p2_right)) rgb=12'hfbb;
   end
   // Victory fireworks; use simple patterned particles to save logic.
   if(phase==2 && y>175 && y<340 && (x[4:0]==anim[4:0] || x[4:0]==31-anim[4:0]))
    rgb=x[6]?12'hff5:12'h6ff;
  end
 end
endmodule
