// Elemental Duo V8: eight cooperative tile-map puzzle rooms.
// Same public interface as V7; geometry shared by physics and raster renderer.
module game_elements(
 input wire clk,rst,tick,go,
 input wire p1_left,p1_right,p1_jump,
 input wire p2_left,p2_right,p2_jump,
 input wire [9:0] x,y,
 output reg [15:0] award,
 output reg [1:0] phase, output reg [15:0] metric,
 output reg [11:0] rgb
);
 localparam integer TOP=144, GROUND=400, WIDTH=16, HEIGHT=20;
 localparam [3:0] AIR=0,STONE=1,WATER=2,LAVA=3,TOXIC=4,GA=5,GB=6,BLUE=7,FIRE=8;
 localparam [6:0] TIMER=7'd85;
 reg [2:0] level,coin_mask,lives;
 reg [5:0] total_coins;
 reg [9:0] ax,ay,bx,by;
 reg signed [5:0] av,bv;
 reg jump_q_a,jump_q_b;
 reg latch_a,latch_b;
 reg [6:0] timer_a,timer_b;
 reg [7:0] anim;
 reg [5:0] immunity; // respawn flash only, never allows hazard traversal
 wire [719:0] tiles;
 reg [719:0] tiles_q=0;
 always @(posedge clk) tiles_q<=tiles;
 wire [1:0] mode_a,mode_b,owner0,owner1,owner2;
 wire [2:0] plate_valid;
 wire [9:0] p0x,p0y,p1x,p1y,p2x,p2y,g0x,g0y,g1x,g1y,g2x,g2y;
 wire [319:0] room_title,room_hint;
 elemental_rooms rooms(.level(level),.tiles(tiles),.mode_a(mode_a),.mode_b(mode_b),.plate_valid(plate_valid),
 .p0x(p0x),.p0y(p0y),.p1x(p1x),.p1y(p1y),.p2x(p2x),.p2y(p2y),.owner0(owner0),.owner1(owner1),.owner2(owner2),
 .g0x(g0x),.g0y(g0y),.g1x(g1x),.g1y(g1y),.g2x(g2x),.g2y(g2y),.room_title(room_title),.room_hint(room_hint));
 // Nine 80-bit rows instead of a 720-bit variable barrel shift.
 function [3:0] tile_at;
  input [719:0] map; input signed [11:0] px,py;
  reg [4:0] col;reg [3:0] row;reg [11:0] rel_y;reg [79:0] map_row;
  begin
   rel_y=py-12'sd144;col=px[9:5];row=rel_y[8:5];
   case(row)
    0:map_row=map[79:0];1:map_row=map[159:80];2:map_row=map[239:160];
    3:map_row=map[319:240];4:map_row=map[399:320];5:map_row=map[479:400];
    6:map_row=map[559:480];7:map_row=map[639:560];8:map_row=map[719:640];
    default:map_row=0;
   endcase
   if(px<0||px>=12'sd640||py<12'sd144||py>=12'sd432) tile_at=STONE;
   else tile_at=map_row[{col,2'b00}+:4];
  end
 endfunction
 function is_solid;
  input [3:0] t; input who,oa,ob;
  begin is_solid=(t==STONE)||(t==GA&&!oa)||(t==GB&&!ob)||(t==BLUE&&who)||(t==FIRE&&!who);end
 endfunction
 function on_plate;
  input signed [11:0] px,py,sx,sy;
  begin on_plate=(py+HEIGHT==sy)&&(px+WIDTH>sx-13)&&(px<sx+13);end
 endfunction
 function plate_pressed;
  input signed [11:0] px,py,qx,qy,sx,sy;input [1:0] owner;
  begin plate_pressed=((owner!=1)&&on_plate(px,py,sx,sy))||((owner!=0)&&on_plate(qx,qy,sx,sy));end
 endfunction
 wire plate0=plate_valid[0]&&plate_pressed(ax,ay,bx,by,p0x,p0y,owner0);
 wire plate1=plate_valid[1]&&plate_pressed(ax,ay,bx,by,p1x,p1y,owner1);
 wire plate2=plate_valid[2]&&plate_pressed(ax,ay,bx,by,p2x,p2y,owner2);
 wire trigger_a=mode_a==3?(plate0&&plate1):plate0;
 wire trigger_b=level==7?plate2:plate1;
 // Frame physics uses one shared tile-read port, one corner per clock.
 // Sequence: gate occupancy, horizontal collision, ground support,
 // vertical collision, hazard test, then atomic state commit in VBLANK.
 localparam [2:0] IDLE=0,OCCUPANCY=1,HORIZONTAL=2,SUPPORT=3,VERTICAL=4,HAZARD=5,COMMIT=6;
 reg [2:0] sim_state=IDLE;
 reg [2:0] corner=0;
 reg [2:0] read_corner=0;
 reg read_valid=0;
 reg [3:0] tile_q=AIR;
 reg solid_a,solid_b,gate_a,gate_b,bad_a,bad_b;
 reg open_a,open_b;
 reg ta,tb;
 reg jump_a,jump_b;
 reg signed [11:0] work_ax,work_ay,work_bx,work_by,trial_a,trial_b;
 reg signed [6:0] work_av,work_bv;
 reg signed [11:0] probe_x,probe_y;
 always @* begin
  if(corner[2]) begin probe_x=work_bx;probe_y=work_by;end
  else begin probe_x=work_ax;probe_y=work_ay;end
  if(sim_state==OCCUPANCY) begin
   if(corner[2]) begin probe_x=$signed({2'b0,bx});probe_y=$signed({2'b0,by});end
   else begin probe_x=$signed({2'b0,ax});probe_y=$signed({2'b0,ay});end
  end else if(sim_state==SUPPORT) probe_y=probe_y+12'sd1;
  else if(sim_state==VERTICAL) probe_y=corner[2]?trial_b:trial_a;
  if(corner[0]) probe_x=probe_x+12'sd15;
  if(corner[1]) probe_y=probe_y+12'sd19;
 end
 wire sample_tile=(sim_state>=OCCUPANCY&&sim_state<=HAZARD);
 wire [3:0] tile_now=tile_at(tiles_q,probe_x,probe_y);
 wire sample_solid=is_solid(tile_q,read_corner[2],open_a,open_b);
 wire sample_bad=(tile_q==TOXIC)||(tile_q==(read_corner[2]?WATER:LAVA));
 function signed [11:0] horizontal(input [9:0] pos,input left,right);
  reg signed [11:0] n;
  begin
   n=$signed({2'b0,pos});
   if(left&&!right)n=n-12'sd4;else if(right&&!left)n=n+12'sd4;
   if(n<0)n=0;else if(n>12'sd624)n=12'sd624;
   horizontal=n;
  end
 endfunction
 function signed [6:0] gravity(input signed [6:0] v,input support,jump);
  begin
   if(support&&jump)gravity=-7'sd14;
   else if(support&&v>=0)gravity=0;
   else if(v<7'sd10)gravity=v+7'sd1;
   else gravity=v;
  end
 endfunction
 function signed [11:0] landing(input signed [11:0] trial,input signed [6:0] vel,input blocked);
  reg signed [11:0] offset;
  begin
   if(trial<12'sd144)landing=12'sd144;
   else if(blocked&&vel>0)begin offset=trial+12'sd19-12'sd144;landing=12'sd144+((offset>>>5)<<<5)-12'sd20;end
   else if(blocked&&vel<0)begin offset=trial-12'sd144;landing=12'sd176+((offset>>>5)<<<5);end
   else landing=trial;
  end
 endfunction
 wire signed [6:0] gravity_a=gravity(work_av,solid_a,jump_a);
 // Final corner belongs to player B; fold in its result before transition.
 wire signed [6:0] gravity_b=gravity(work_bv,solid_b||sample_solid,jump_b);
 wire [9:0] next_ax=work_ax[9:0],next_ay=work_ay[9:0],next_bx=work_bx[9:0],next_by=work_by[9:0];
 function near_gem;
  input signed [11:0] px,py,cx,cy;
  begin near_gem=px+WIDTH>cx-10&&px<cx+10&&py+HEIGHT>cy-10&&py<cy+10;end
 endfunction
 wire [2:0] pickups;
 assign pickups[0]=!coin_mask[0]&&near_gem(next_ax,next_ay,g0x,g0y);
 assign pickups[1]=!coin_mask[1]&&near_gem(next_bx,next_by,g1x,g1y);
 assign pickups[2]=!coin_mask[2]&&(near_gem(next_ax,next_ay,g2x,g2y)||near_gem(next_bx,next_by,g2x,g2y));
 wire [2:0] coin_count={2'b0,pickups[0]}+{2'b0,pickups[1]}+{2'b0,pickups[2]};
 wire hurt=bad_a||bad_b;
 wire exit_a=next_ax+8>=576&&next_ax+8<608&&next_ay+HEIGHT==GROUND;
 wire exit_b=next_bx+8>=608&&next_by+HEIGHT==GROUND;
 wire exit_reached=(coin_mask|pickups)==3'b111&&exit_a&&exit_b;
 always @(posedge clk) begin
  award<=0;
  if(rst||(phase!=1&&go))begin
   phase<=rst?0:1;level<=0;coin_mask<=0;lives<=5;total_coins<=0;
   ax<=42;ay<=GROUND-HEIGHT;bx<=77;by<=GROUND-HEIGHT;av<=0;bv<=0;
   jump_q_a<=0;jump_q_b<=0;latch_a<=0;latch_b<=0;timer_a<=0;timer_b<=0;anim<=0;immunity<=0;
   sim_state<=IDLE;corner<=0;read_corner<=0;read_valid<=0;tile_q<=AIR;
   solid_a<=0;solid_b<=0;gate_a<=0;gate_b<=0;bad_a<=0;bad_b<=0;
   open_a<=1;open_b<=1;ta<=0;tb<=0;jump_a<=0;jump_b<=0;
   work_ax<=0;work_ay<=0;work_bx<=0;work_by<=0;work_av<=0;work_bv<=0;trial_a<=0;trial_b<=0;
  end else if(phase==1)begin
   if(p1_jump)jump_q_a<=1;if(p2_jump)jump_q_b<=1;
   if(sim_state==IDLE&&tick)begin
    anim<=anim+1'b1;jump_q_a<=0;jump_q_b<=0;if(immunity!=0)immunity<=immunity-1'b1;
    jump_a<=jump_q_a||p1_jump;jump_b<=jump_q_b||p2_jump;
    ta<=trigger_a;tb<=trigger_b;
    work_ax<=horizontal(ax,p1_left,p1_right);work_bx<=horizontal(bx,p2_left,p2_right);
    work_ay<=$signed({2'b0,ay});work_by<=$signed({2'b0,by});work_av<=av;work_bv<=bv;
    sim_state<=OCCUPANCY;corner<=0;read_valid<=0;
    solid_a<=0;solid_b<=0;gate_a<=0;gate_b<=0;bad_a<=0;bad_b<=0;
   end else if(sample_tile)begin
    // Alternate address/read and consume cycles, removing the long
    // tile-lookup -> collision -> movement dependency from one clock.
    if(!read_valid)begin tile_q<=tile_now;read_corner<=corner;read_valid<=1;end
    else begin
     read_valid<=0;
     if(tile_q==GA)gate_a<=1;if(tile_q==GB)gate_b<=1;
     if(read_corner[2])begin if(sample_solid)solid_b<=1;if(sample_bad)bad_b<=1;end
     else begin if(sample_solid)solid_a<=1;if(sample_bad)bad_a<=1;end
     if(corner!=7)corner<=corner+1'b1;
     else begin
      corner<=0;solid_a<=0;solid_b<=0;
      case(sim_state)
       OCCUPANCY:begin
        open_a<=mode_a==0||latch_a||ta||(mode_a==2&&(timer_a!=0||gate_a||tile_q==GA));
        open_b<=mode_b==0||latch_b||tb||(mode_b==2&&(timer_b!=0||gate_b||tile_q==GB));
        sim_state<=HORIZONTAL;
       end
       HORIZONTAL:begin
        if(solid_a)work_ax<=$signed({2'b0,ax});
        if(solid_b||sample_solid)work_bx<=$signed({2'b0,bx});
        sim_state<=SUPPORT;
       end
       SUPPORT:begin
        work_av<=gravity_a;work_bv<=gravity_b;
        trial_a<=work_ay+gravity_a;trial_b<=work_by+gravity_b;
        sim_state<=VERTICAL;
       end
       VERTICAL:begin
        work_ay<=landing(trial_a,work_av,solid_a);
        work_by<=landing(trial_b,work_bv,solid_b||sample_solid);
        if(trial_a<12'sd144||solid_a)work_av<=0;
        if(trial_b<12'sd144||solid_b||sample_solid)work_bv<=0;
        bad_a<=0;bad_b<=0;sim_state<=HAZARD;
       end
       HAZARD:sim_state<=COMMIT;
       default:sim_state<=IDLE;
      endcase
     end
    end
   end else if(sim_state==COMMIT)begin
    sim_state<=IDLE;
    if((mode_a==1||mode_a==3)&&ta)latch_a<=1;
    if((mode_b==1||mode_b==3)&&tb)latch_b<=1;
    if(mode_a==2&&ta)timer_a<=TIMER;else if(timer_a!=0)timer_a<=timer_a-1'b1;
    if(mode_b==2&&tb)timer_b<=TIMER;else if(timer_b!=0)timer_b<=timer_b-1'b1;
    if(hurt)begin
     if(lives==1)begin lives<=0;phase<=3;end
     else begin lives<=lives-1'b1;ax<=42;ay<=GROUND-HEIGHT;bx<=77;by<=GROUND-HEIGHT;av<=0;bv<=0;
      latch_a<=0;latch_b<=0;timer_a<=0;timer_b<=0;immunity<=30;open_a<=mode_a==0;open_b<=mode_b==0;end
    end else if(exit_reached)begin
     total_coins<=total_coins+coin_count;award<=coin_count*10+(level==7?200:50+level*10);
     if(level==7)begin phase<=2;coin_mask<=coin_mask|pickups;end
     else begin level<=level+1'b1;coin_mask<=0;ax<=42;ay<=GROUND-HEIGHT;bx<=77;by<=GROUND-HEIGHT;av<=0;bv<=0;
      latch_a<=0;latch_b<=0;timer_a<=0;timer_b<=0;immunity<=0;open_a<=0;open_b<=0;end
    end else begin
     ax<=next_ax;ay<=next_ay;av<=work_av[5:0];bx<=next_bx;by<=next_by;bv<=work_bv[5:0];
     if(pickups!=0)begin coin_mask<=coin_mask|pickups;total_coins<=total_coins+coin_count;award<=coin_count*10;end
    end
   end
  end else if(tick)anim<=anim+1'b1;
 end
 // Native raster artwork: matching colored gate/plate pairs, striped elemental
 // barriers, animated pools, gem indicators, timer bars, room titles and hints.
 wire [319:0] room_line=y<128?room_title:room_hint;
 wire room_lit;
 text_line_pipe room_text(.clk(clk),.x(x),.text(room_line),.row(y[3:0]),.lit(room_lit));
 reg [3:0] pixel_tile=AIR;
 reg [9:0] pixel_x=0,pixel_y=0;
 always @(posedge clk)begin pixel_tile<=tile_at(tiles_q,$signed({2'b0,x}),$signed({2'b0,y}));pixel_x<=x;pixel_y<=y;end
 reg [11:0] render_rgb,base_q=0;
 reg [9:0] overlay_y=0;
 always @(posedge clk)begin base_q<=render_rgb;overlay_y<=pixel_y;end
 always @* rgb=(overlay_y>=112&&overlay_y<144&&room_lit)?(overlay_y<128?12'hffd:12'hadc):base_q;
 integer i;reg signed [12:0] dx,dy,dist,cx,cy,px,py;reg [1:0] owner;reg [4:0] local_y;
 reg pressed,gate_open;
 reg [11:0] tint,stone,highlight,pc;
 always @* metric=({1'b0,level}+4'd1)*16'd100+{10'd0,total_coins};
 always @* begin
  dx=0;dy=0;dist=0;cx=0;cy=0;px=0;py=0;owner=0;pressed=0;gate_open=0;pc=0;
  local_y=(pixel_y-TOP)&31;
  case(level)
   0:begin tint=12'h254;stone=12'h465;highlight=12'h8c6;end
   1:begin tint=12'h235;stone=12'h457;highlight=12'h9bd;end
   2:begin tint=12'h344;stone=12'h576;highlight=12'hbd8;end
   3:begin tint=12'h432;stone=12'h754;highlight=12'hdb8;end
   4:begin tint=12'h142;stone=12'h364;highlight=12'h9c6;end
   5:begin tint=12'h324;stone=12'h645;highlight=12'hb9b;end
   6:begin tint=12'h224;stone=12'h446;highlight=12'h9af;end
   default:begin tint=12'h423;stone=12'h746;highlight=12'hfba;end
  endcase
  render_rgb=12'h112;
  if(pixel_y>=104&&pixel_y<144)begin
   render_rgb=pixel_y<112?12'h223:pixel_y<128?12'h112:12'h223;

  end
  if(pixel_y>=TOP&&pixel_y<432)begin
   render_rgb=tint;
   // Recessed temple blocks, arches and distant columns.
   if(pixel_x[6:0]<5||pixel_y[5:0]<2)render_rgb=12'h223;
   if((pixel_x[6:0]<15||pixel_x[6:0]>112)&&pixel_y>175)render_rgb=12'h233;
   if(pixel_y[5:0]==3&&pixel_x[6:0]>16&&pixel_x[6:0]<112)render_rgb=12'h345;
   case(pixel_tile)
    STONE:begin render_rgb=stone;if(local_y<4)render_rgb=highlight;else if(pixel_x[4:0]==0||local_y==31)render_rgb=12'h223;else if(local_y==16||((pixel_x[3:0]==0)&&local_y>16))render_rgb=12'h344;end
    WATER,LAVA,TOXIC:begin
     render_rgb=pixel_tile==WATER?12'h068:pixel_tile==LAVA?12'hb30:12'h285;
     if(local_y==((pixel_x[3:1]+anim[4:2])&7)||((pixel_x[3:0]+anim[5:2])&15)==0&&local_y>9)render_rgb=pixel_tile==WATER?12'h8ff:pixel_tile==LAVA?12'hfc4:12'h9f6;
     if(local_y>26)render_rgb=pixel_tile==WATER?12'h046:pixel_tile==LAVA?12'h930:12'h164;
    end
    BLUE,FIRE:begin
     render_rgb=pixel_tile==BLUE?12'h147:12'h731;
     if((pixel_x[2:0]+pixel_y[2:0])&4)render_rgb=pixel_tile==BLUE?12'h28b:12'hb52;
     if(pixel_x[4:0]<2||pixel_x[4:0]>29)render_rgb=pixel_tile==BLUE?12'h6df:12'hfa6;
     if(pixel_y[4:0]>13&&pixel_y[4:0]<19&&pixel_x[4:0]>8&&pixel_x[4:0]<24)render_rgb=12'hfff;
    end
    GA,GB:begin
     gate_open=pixel_tile==GA?(mode_a==0||open_a):(mode_b==0||open_b);
     pc=pixel_tile==GA?12'hfc4:12'hb8f;
     if(!gate_open)begin render_rgb=12'h323;if(pixel_x[2:0]<3||local_y<3||local_y>28)render_rgb=pc;end
     else if(pixel_x[4:0]<3||pixel_x[4:0]>28||local_y==0)render_rgb=pc;
    end
    default:begin end
   endcase
   // Separate blue and orange exits; both require all three gems.
   if(pixel_y>=352&&pixel_y<400&&pixel_x>=576)begin
    pc=pixel_x<608?12'h3cf:12'hf85;
    render_rgb=12'h213;
    if(pixel_x[4:0]<3||pixel_x[4:0]>28||pixel_y<356)render_rgb=pc;
    else if(coin_mask==7)render_rgb=anim[4]?12'h497:12'h386;
    else if(pixel_y>=370&&pixel_y<382&&pixel_x[4:0]>=11&&pixel_x[4:0]<=20)render_rgb=12'hfca;
   end
   // Pressure plates rendered at their actual collision surfaces.
   for(i=0;i<3;i=i+1)begin
    case(i)
     0:begin px=p0x;py=p0y;owner=owner0;pressed=plate0;end
     1:begin px=p1x;py=p1y;owner=owner1;pressed=plate1;end
     default:begin px=p2x;py=p2y;owner=owner2;pressed=plate2;end
    endcase
    if(plate_valid[i]&&$signed({1'b0,pixel_x})>=px-13'sd14&&$signed({1'b0,pixel_x})<px+13'sd14&&$signed({1'b0,pixel_y})>=py-13'sd7&&$signed({1'b0,pixel_y})<py)begin
     render_rgb=12'h222;
     if($signed({1'b0,pixel_y})>=py-(pressed?13'sd3:13'sd6)&&$signed({1'b0,pixel_x})>px-13'sd13&&$signed({1'b0,pixel_x})<px+13'sd13)render_rgb=pressed?12'h9f5:(owner==0?12'h3cf:owner==1?12'hf85:12'hfd5);
     if(pixel_y==py-1)render_rgb=(i==2||(i==1&&mode_a!=3))?12'hb8f:12'hfc4;
    end
   end
   for(i=0;i<3;i=i+1)begin
    case(i)0:begin cx=g0x;cy=g0y;end 1:begin cx=g1x;cy=g1y;end default:begin cx=g2x;cy=g2y;end endcase
    dx=$signed({1'b0,pixel_x})-cx;dy=$signed({1'b0,pixel_y})-cy;dist=(dx<0?-dx:dx)+(dy<0?-dy:dy);
    if(!coin_mask[i]&&dist<=12)begin render_rgb=i==0?12'h3cf:i==1?12'hf75:12'hfd3;if(dist<=7)render_rgb=i==0?12'hbff:i==1?12'hffd:12'hffa;if(anim[3]&&dx==0)render_rgb=12'hfff;end
   end
   // Player sprites with eyes, elemental hair and walking feet.
   for(i=0;i<2;i=i+1)begin
    px=i==0?ax:bx;py=i==0?ay:by;dx=$signed({1'b0,pixel_x})-px;dy=$signed({1'b0,pixel_y})-py;
    if(dx>=0&&dx<WIDTH&&dy>=0&&dy<HEIGHT&&(immunity==0||anim[2]))begin
     pc=i==0?12'h2de:12'hf64;
     if(dy<5&&dx>=4&&dx<12)render_rgb=i==0?12'h9ff:12'hfd7;
     else if(dy>=5&&dy<11&&dx>=2&&dx<14)render_rgb=i==0?12'hbff:12'hffd;
     else if(dy>=11&&dy<17&&dx>=1&&dx<15)render_rgb=pc;
     else if(dy>=17&&(dx<6||dx>=10))render_rgb=anim[3]?pc:12'h224;
     if(dy>=6&&dy<=8&&(dx==5||dx==10))render_rgb=12'h123;
    end
   end
   // Bottom status strip: collected gems, lives, amber/violet gate timers.
   if(pixel_y>=412)begin
    render_rgb=12'h112;
    for(i=0;i<3;i=i+1)begin dx=$signed({1'b0,pixel_x})-(20+i*23);dy=$signed({1'b0,pixel_y})-422;dist=(dx<0?-dx:dx)+(dy<0?-dy:dy);if(dist<9)render_rgb=coin_mask[i]?(i==0?12'h3cf:i==1?12'hf85:12'hfd5):12'h345;end
    for(i=0;i<5;i=i+1)begin dx=$signed({1'b0,pixel_x})-(500+i*23);dy=$signed({1'b0,pixel_y})-422;dist=(dx<0?-dx:dx)+(dy<0?-dy:dy);if(dist<8)render_rgb=i<lives?12'hf68:12'h345;end
    if(mode_a==2&&pixel_x>=110&&pixel_x<280&&pixel_y>=417&&pixel_y<427)render_rgb=pixel_x<110+timer_a*2?12'hfc4:12'h334;
    if(mode_b==2&&pixel_x>=300&&pixel_x<470&&pixel_y>=417&&pixel_y<427)render_rgb=pixel_x<300+timer_b*2?12'hb8f:12'h334;
   end
  end
 end
endmodule
