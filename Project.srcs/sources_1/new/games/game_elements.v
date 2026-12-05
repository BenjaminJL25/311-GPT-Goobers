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
 wire [1:0] mode_a,mode_b,owner0,owner1,owner2;
 wire [2:0] plate_valid;
 wire [9:0] p0x,p0y,p1x,p1y,p2x,p2y,g0x,g0y,g1x,g1y,g2x,g2y;
 wire [319:0] room_title,room_hint;
 elemental_rooms rooms(.level(level),.tiles(tiles),.mode_a(mode_a),.mode_b(mode_b),.plate_valid(plate_valid),
 .p0x(p0x),.p0y(p0y),.p1x(p1x),.p1y(p1y),.p2x(p2x),.p2y(p2y),.owner0(owner0),.owner1(owner1),.owner2(owner2),
 .g0x(g0x),.g0y(g0y),.g1x(g1x),.g1y(g1y),.g2x(g2x),.g2y(g2y),.room_title(room_title),.room_hint(room_hint));
 function [3:0] tile_at;
  input [719:0] map; input integer px,py;
  // Nine constant row slices avoid a multiply/add ahead of the tile mux.
  reg [79:0] tile_row;
  reg [3:0] row;
  begin
   row=(py-TOP)>>5;
   case(row)
    4'd0: tile_row=map[0 +: 80];
    4'd1: tile_row=map[80 +: 80];
    4'd2: tile_row=map[160 +: 80];
    4'd3: tile_row=map[240 +: 80];
    4'd4: tile_row=map[320 +: 80];
    4'd5: tile_row=map[400 +: 80];
    4'd6: tile_row=map[480 +: 80];
    4'd7: tile_row=map[560 +: 80];
    4'd8: tile_row=map[640 +: 80];
    default: tile_row=0;
   endcase
   if(px<0||px>=640||py<TOP||py>=432) tile_at=STONE;
   else tile_at=tile_row[{px[9:5],2'b00} +: 4];
  end
 endfunction
 function is_solid;
  input [3:0] t; input who,open_a,open_b;
  begin is_solid=(t==STONE)||(t==GA&&!open_a)||(t==GB&&!open_b)||(t==BLUE&&who)||(t==FIRE&&!who);end
 endfunction
 function blocked;
  input [719:0] map; input integer px,py; input who,open_a,open_b;
  begin
   blocked=is_solid(tile_at(map,px,py),who,open_a,open_b)||
    is_solid(tile_at(map,px+WIDTH-1,py),who,open_a,open_b)||
    is_solid(tile_at(map,px,py+HEIGHT-1),who,open_a,open_b)||
    is_solid(tile_at(map,px+WIDTH-1,py+HEIGHT-1),who,open_a,open_b);
  end
 endfunction
 function overlaps_tile;
  input [719:0] map; input integer px,py; input [3:0] t;
  begin overlaps_tile=tile_at(map,px,py)==t||tile_at(map,px+WIDTH-1,py)==t||tile_at(map,px,py+HEIGHT-1)==t||tile_at(map,px+WIDTH-1,py+HEIGHT-1)==t;end
 endfunction
 function dangerous;
  input [719:0] map; input integer px,py;input who;
  begin dangerous=overlaps_tile(map,px,py,TOXIC)||overlaps_tile(map,px,py,who?WATER:LAVA);end
 endfunction
 function on_plate;
  input integer px,py,sx,sy;
  begin on_plate=(py+HEIGHT==sy)&&(px+WIDTH>sx-13)&&(px<sx+13);end
 endfunction
 function plate_pressed;
  input integer px,py,qx,qy,sx,sy;input [1:0] owner;
  begin plate_pressed=((owner!=1)&&on_plate(px,py,sx,sy))||((owner!=0)&&on_plate(qx,qy,sx,sy));end
 endfunction
 wire plate0=plate_valid[0]&&plate_pressed(ax,ay,bx,by,p0x,p0y,owner0);
 wire plate1=plate_valid[1]&&plate_pressed(ax,ay,bx,by,p1x,p1y,owner1);
 wire plate2=plate_valid[2]&&plate_pressed(ax,ay,bx,by,p2x,p2y,owner2);
 wire trigger_a=mode_a==3?(plate0&&plate1):plate0;
 wire trigger_b=level==7?plate2:plate1;
 // A timed shutter stays open while occupied, avoiding crushing or trapping a player.
 wire inside_a=overlaps_tile(tiles,ax,ay,GA)||overlaps_tile(tiles,bx,by,GA);
 wire inside_b=overlaps_tile(tiles,ax,ay,GB)||overlaps_tile(tiles,bx,by,GB);
 wire open_a=mode_a==0||latch_a||trigger_a||(mode_a==2&&(timer_a!=0||inside_a));
 wire open_b=mode_b==0||latch_b||trigger_b||(mode_b==2&&(timer_b!=0||inside_b));
 // Pure next-state function: horizontal movement, support, gravity, vertical collision.
 // Hitbox is smaller than a tile; max displacement 14px < tile size, no tunneling.
 function [25:0] move_player;
  input [719:0] map;input [9:0] px,py;input signed [5:0] vel;
  input left,right,jump,who,oa,ob;
  integer nx,ny,nv,trial; reg ground;
  begin
   nx=px;ny=py;nv=vel;
   if(left&&!right) nx=nx-4;else if(right&&!left) nx=nx+4;
   if(nx<0)nx=0;else if(nx>640-WIDTH)nx=640-WIDTH;
   if(blocked(map,nx,ny,who,oa,ob))nx=px;
   ground=blocked(map,nx,ny+1,who,oa,ob);
   if(ground&&jump)nv=-14;
   else if(ground&&nv>=0)nv=0;
   else if(nv<10)nv=nv+1;
   trial=ny+nv;
   if(trial<TOP)begin ny=TOP;nv=0;end
   else if(blocked(map,nx,trial,who,oa,ob))begin
    if(nv>0)ny=TOP+(((trial+HEIGHT-1-TOP)>>5)<<5)-HEIGHT;
    else if(nv<0)ny=TOP+((((trial-TOP)>>5)+1)<<5);
    nv=0;
   end else ny=trial;
   move_player={nx[9:0],ny[9:0],nv[5:0]};
  end
 endfunction
 wire [25:0] move_a=move_player(tiles,ax,ay,av,p1_left,p1_right,jump_q_a||p1_jump,1'b0,open_a,open_b);
 wire [25:0] move_b=move_player(tiles,bx,by,bv,p2_left,p2_right,jump_q_b||p2_jump,1'b1,open_a,open_b);
 wire [9:0] next_ax=move_a[25:16],next_ay=move_a[15:6],next_bx=move_b[25:16],next_by=move_b[15:6];
 function near_gem;
  input integer px,py,cx,cy;
  begin near_gem=px+WIDTH>cx-10&&px<cx+10&&py+HEIGHT>cy-10&&py<cy+10;end
 endfunction
 wire [2:0] pickups;
 assign pickups[0]=!coin_mask[0]&&near_gem(next_ax,next_ay,g0x,g0y);
 assign pickups[1]=!coin_mask[1]&&near_gem(next_bx,next_by,g1x,g1y);
 assign pickups[2]=!coin_mask[2]&&(near_gem(next_ax,next_ay,g2x,g2y)||near_gem(next_bx,next_by,g2x,g2y));
 wire [2:0] coin_count={2'b0,pickups[0]}+{2'b0,pickups[1]}+{2'b0,pickups[2]};
 wire hurt=dangerous(tiles,next_ax,next_ay,1'b0)||dangerous(tiles,next_bx,next_by,1'b1);
 wire exit_a=next_ax+8>=576&&next_ax+8<608&&next_ay+HEIGHT==GROUND;
 wire exit_b=next_bx+8>=608&&next_by+HEIGHT==GROUND;
 wire exit_reached=(coin_mask|pickups)==3'b111&&exit_a&&exit_b;
 always @(posedge clk) begin
  award<=0;
  if(rst||(phase!=1&&go))begin
   phase<=rst?0:1;level<=0;coin_mask<=0;lives<=5;total_coins<=0;
   ax<=42;ay<=GROUND-HEIGHT;bx<=77;by<=GROUND-HEIGHT;av<=0;bv<=0;
   jump_q_a<=0;jump_q_b<=0;latch_a<=0;latch_b<=0;timer_a<=0;timer_b<=0;anim<=0;immunity<=0;
  end else if(phase==1)begin
   if(p1_jump)jump_q_a<=1;if(p2_jump)jump_q_b<=1;
   if(tick)begin
    anim<=anim+1'b1;jump_q_a<=0;jump_q_b<=0;if(immunity!=0)immunity<=immunity-1'b1;
    if((mode_a==1||mode_a==3)&&trigger_a)latch_a<=1;
    if((mode_b==1||mode_b==3)&&trigger_b)latch_b<=1;
    if(mode_a==2&&trigger_a)timer_a<=TIMER;else if(timer_a!=0)timer_a<=timer_a-1'b1;
    if(mode_b==2&&trigger_b)timer_b<=TIMER;else if(timer_b!=0)timer_b<=timer_b-1'b1;
    if(hurt)begin
     if(lives==1)begin lives<=0;phase<=3;end
     else begin lives<=lives-1'b1;ax<=42;ay<=GROUND-HEIGHT;bx<=77;by<=GROUND-HEIGHT;av<=0;bv<=0;
      latch_a<=0;latch_b<=0;timer_a<=0;timer_b<=0;immunity<=30;end
     // Gems already earned stay collected after a death, gates reset.
    end else if(exit_reached)begin
     total_coins<=total_coins+coin_count;award<=coin_count*10+(level==7?200:50+level*10);
     if(level==7)begin phase<=2;coin_mask<=coin_mask|pickups;end
     else begin level<=level+1'b1;coin_mask<=0;ax<=42;ay<=GROUND-HEIGHT;bx<=77;by<=GROUND-HEIGHT;av<=0;bv<=0;
      latch_a<=0;latch_b<=0;timer_a<=0;timer_b<=0;immunity<=0;end
    end else begin
     ax<=next_ax;ay<=next_ay;av<=move_a[5:0];bx<=next_bx;by<=next_by;bv<=move_b[5:0];
     if(pickups!=0)begin coin_mask<=coin_mask|pickups;total_coins<=total_coins+coin_count;award<=coin_count*10;end
    end
   end
  end else if(tick) anim<=anim+1'b1;
 end
 // Native raster artwork: matching colored gate/plate pairs, striped elemental
 // barriers, animated pools, gem indicators, timer bars, room titles and hints.
 wire [319:0] room_line=y<128?room_title:room_hint;
 wire room_lit;
 text_line room_text(.x(x),.text(room_line),.row(y[3:0]),.lit(room_lit));
 wire [3:0] pixel_tile=tile_at(tiles,x,y);
 integer dx,dy,gem_distance,i,cx,cy,px,py,owner,local_y;
 reg pressed,gate_open;
 reg [11:0] tint,stone,highlight,pc;
 always @* begin
  metric=(level+1)*100+total_coins;
  dx=0;dy=0;gem_distance=0;cx=0;cy=0;px=0;py=0;owner=0;pressed=0;gate_open=0;pc=0;
  local_y=(y-TOP)&31;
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
  rgb=12'h112;
  if(y>=104&&y<144)begin
   rgb=y<112?12'h223:y<128?12'h112:12'h223;
   if(y>=112&&room_lit)rgb=y<128?12'hffd:12'hadc;
  end
  if(y>=TOP&&y<432)begin
   rgb=tint;
   // Recessed temple blocks, arches and distant columns.
   if(x[6:0]<5||y[5:0]<2)rgb=12'h223;
   if((x[6:0]<15||x[6:0]>112)&&y>175)rgb=12'h233;
   if(y[5:0]==3&&x[6:0]>16&&x[6:0]<112)rgb=12'h345;
   case(pixel_tile)
    STONE:begin rgb=stone;if(local_y<4)rgb=highlight;else if(x[4:0]==0||local_y==31)rgb=12'h223;else if(local_y==16||((x[3:0]==0)&&local_y>16))rgb=12'h344;end
    WATER,LAVA,TOXIC:begin
     rgb=pixel_tile==WATER?12'h068:pixel_tile==LAVA?12'hb30:12'h285;
     if(local_y==((x[3:1]+anim[4:2])&7)||((x[3:0]+anim[5:2])&15)==0&&local_y>9)rgb=pixel_tile==WATER?12'h8ff:pixel_tile==LAVA?12'hfc4:12'h9f6;
     if(local_y>26)rgb=pixel_tile==WATER?12'h046:pixel_tile==LAVA?12'h930:12'h164;
    end
    BLUE,FIRE:begin
     rgb=pixel_tile==BLUE?12'h147:12'h731;
     if((x[2:0]+y[2:0])&4)rgb=pixel_tile==BLUE?12'h28b:12'hb52;
     if(x[4:0]<2||x[4:0]>29)rgb=pixel_tile==BLUE?12'h6df:12'hfa6;
     if(y[4:0]>13&&y[4:0]<19&&x[4:0]>8&&x[4:0]<24)rgb=12'hfff;
    end
    GA,GB:begin
     gate_open=pixel_tile==GA?open_a:open_b;
     pc=pixel_tile==GA?12'hfc4:12'hb8f;
     if(!gate_open)begin rgb=12'h323;if(x[2:0]<3||local_y<3||local_y>28)rgb=pc;end
     else if(x[4:0]<3||x[4:0]>28||local_y==0)rgb=pc;
    end
    default:begin end
   endcase
   // Separate blue and orange exits; both require all three gems.
   if(y>=352&&y<400&&x>=576)begin
    pc=x<608?12'h3cf:12'hf85;
    rgb=12'h213;
    if(x[4:0]<3||x[4:0]>28||y<356)rgb=pc;
    else if(coin_mask==7)rgb=anim[4]?12'h497:12'h386;
    else if(y>=370&&y<382&&x[4:0]>=11&&x[4:0]<=20)rgb=12'hfca;
   end
   // Pressure plates rendered at their actual collision surfaces.
   for(i=0;i<3;i=i+1)begin
    case(i)
     0:begin px=p0x;py=p0y;owner=owner0;pressed=plate0;end
     1:begin px=p1x;py=p1y;owner=owner1;pressed=plate1;end
     default:begin px=p2x;py=p2y;owner=owner2;pressed=plate2;end
    endcase
    if(plate_valid[i]&&x>=px-14&&x<px+14&&y>=py-7&&y<py)begin
     rgb=12'h222;
     if(y>=py-(pressed?3:6)&&x>px-13&&x<px+13)rgb=pressed?12'h9f5:(owner==0?12'h3cf:owner==1?12'hf85:12'hfd5);
     if(y==py-1)rgb=(i==2||(i==1&&mode_a!=3))?12'hb8f:12'hfc4;
    end
   end
   for(i=0;i<3;i=i+1)begin
    case(i)0:begin cx=g0x;cy=g0y;end 1:begin cx=g1x;cy=g1y;end default:begin cx=g2x;cy=g2y;end endcase
    dx=$signed({1'b0,x})-cx;dy=$signed({1'b0,y})-cy;gem_distance=(dx<0?-dx:dx)+(dy<0?-dy:dy);
    if(!coin_mask[i]&&gem_distance<=12)begin rgb=i==0?12'h3cf:i==1?12'hf75:12'hfd3;if(gem_distance<=7)rgb=i==0?12'hbff:i==1?12'hffd:12'hffa;if(anim[3]&&dx==0)rgb=12'hfff;end
   end
   // Player sprites with eyes, elemental hair and walking feet.
   for(i=0;i<2;i=i+1)begin
    px=i==0?ax:bx;py=i==0?ay:by;dx=$signed({1'b0,x})-px;dy=$signed({1'b0,y})-py;
    if(dx>=0&&dx<WIDTH&&dy>=0&&dy<HEIGHT&&(immunity==0||anim[2]))begin
     pc=i==0?12'h2de:12'hf64;
     if(dy<5&&dx>=4&&dx<12)rgb=i==0?12'h9ff:12'hfd7;
     else if(dy>=5&&dy<11&&dx>=2&&dx<14)rgb=i==0?12'hbff:12'hffd;
     else if(dy>=11&&dy<17&&dx>=1&&dx<15)rgb=pc;
     else if(dy>=17&&(dx<6||dx>=10))rgb=anim[3]?pc:12'h224;
     if(dy>=6&&dy<=8&&(dx==5||dx==10))rgb=12'h123;
    end
   end
   // Bottom status strip: collected gems, lives, amber/violet gate timers.
   if(y>=412)begin
    rgb=12'h112;
    for(i=0;i<3;i=i+1)begin dx=$signed({1'b0,x})-(20+i*23);dy=$signed({1'b0,y})-422;gem_distance=(dx<0?-dx:dx)+(dy<0?-dy:dy);if(gem_distance<9)rgb=coin_mask[i]?(i==0?12'h3cf:i==1?12'hf85:12'hfd5):12'h345;end
    for(i=0;i<5;i=i+1)begin dx=$signed({1'b0,x})-(500+i*23);dy=$signed({1'b0,y})-422;gem_distance=(dx<0?-dx:dx)+(dy<0?-dy:dy);if(gem_distance<8)rgb=i<lives?12'hf68:12'h345;end
    if(mode_a==2&&x>=110&&x<280&&y>=417&&y<427)rgb=x<110+timer_a*2?12'hfc4:12'h334;
    if(mode_b==2&&x>=300&&x<470&&y>=417&&y<427)rgb=x<300+timer_b*2?12'hb8f:12'h334;
   end
  end
 end
endmodule
