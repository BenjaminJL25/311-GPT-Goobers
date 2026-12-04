// Arcade adapter for the supplied Riverwatch campaign. The game owns its HUD,
// pause and Escape handling; shared score/reset and keyboard remain in arcade_top.
module game_tower import td_pkg::*; (
 input wire clk,rst,tick,go,input wire [17:0] held,press,
 input wire [7:0] ascii,input wire ascii_valid,input wire [9:0] x,y,
 output wire [15:0] award,metric,output logic [1:0] phase,output wire [11:0] rgb
);
 hud_t h;
 command_t cmd;
 logic key_valid;
 logic [3:0] repeat_wait;
 wire moving=held[0]||held[1]||held[2]||held[3]||held[7]||held[8]||held[9]||held[10];
 wire repeat_move=tick&&repeat_wait==0&&moving;
 always_ff @(posedge clk) begin
  if(rst||!moving) repeat_wait<=0;
  else if(|(press & 18'h0078f)) repeat_wait<=8;
  else if(tick) repeat_wait<=repeat_wait==0?8:repeat_wait-1'b1;
 end
 always_comb begin
  cmd=NO_KEY;
  if(press[15]) cmd=CLOSE_PANEL;
  else if(press[11]) cmd=PAUSE_GAME;
  else if(press[5]) cmd=ACT;
  else if(press[4]) cmd=START_WAVE;
  else if(ascii_valid&&ascii==8'd117) cmd=INSPECT;
  else if(press[13]) cmd=TYPE_PREV;
  else if(press[14]) cmd=TYPE_NEXT;
  else if(press[16]) cmd=TOWER_PREV;
  else if(press[12]) cmd=TOWER_NEXT;
  else if(press[0]||press[7]||(repeat_move&&(held[0]||held[7]))) cmd=MOVE_UP;
  else if(press[1]||press[8]||(repeat_move&&(held[1]||held[8]))) cmd=MOVE_DOWN;
  else if(press[2]||press[9]||(repeat_move&&(held[2]||held[9]))) cmd=MOVE_LEFT;
  else if(press[3]||press[10]||(repeat_move&&(held[3]||held[10]))) cmd=MOVE_RIGHT;
  key_valid=cmd!=NO_KEY;
  case(h.phase) VICTORY:phase=2;DEFEAT:phase=3;default:phase=1;endcase
 end
 assign metric=(h.map_id+16'd1)*16'd10+h.wave_no;
 wire [7:0] draw_site,shot_site;
 wire [1:0] draw_kind,draw_tier;
 wire draw_flash,shot_valid,opaque;
 wire [8:0] shot_x,shot_y;
 wire [ENEMIES-1:0] active,hit;
 wire [8:0] ex[0:ENEMIES-1],ey[0:ENEMIES-1];
 wire [1:0] enemy_kind[0:ENEMIES-1];
 td_game game(.clk(clk),.rst(rst),.frame_tick(tick),.key_valid(key_valid),.key_cmd(cmd),
  .draw_site(draw_site),.h(h),.draw_kind(draw_kind),.draw_tier(draw_tier),.draw_flash(draw_flash),
  .shot_valid(shot_valid),.shot_site(shot_site),.shot_x(shot_x),.shot_y(shot_y),
  .active(active),.hit(hit),.ex(ex),.ey(ey),.enemy_kind(enemy_kind),.award(award));
 logic [5:0] anim;
 always_ff @(posedge clk) if(rst) anim<=0;else if(tick&&!h.paused) anim<=anim+1'b1;
 wire [11:0] scene_rgb,hud_rgb;
 td_scene scene(.clk(clk),.rst(rst),.frame_tick(tick),.shot_valid(shot_valid),.shot_site(shot_site),
  .shot_x(shot_x),.shot_y(shot_y),.x(x),.y(y),.anim(anim),.h(h),.draw_site(draw_site),
  .draw_kind(draw_kind),.draw_tier(draw_tier),.draw_flash(draw_flash),.active(active),.hit(hit),
  .ex(ex),.ey(ey),.enemy_kind(enemy_kind),.rgb(scene_rgb));
 td_hud display(.clk(clk),.rst(rst),.x(x),.y(y),.h(h),.opaque(opaque),.rgb(hud_rgb));
 assign rgb=opaque?hud_rgb:scene_rgb;
endmodule
