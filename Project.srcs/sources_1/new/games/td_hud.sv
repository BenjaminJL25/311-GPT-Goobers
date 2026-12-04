module td_hud import td_pkg::*; (
  input logic clk,rst,input logic [9:0] x,y,input hud_t h, output logic opaque,output logic [11:0] rgb
);
  function automatic logic [47:0] title(input unit_t k);
    case(k) ARCHER:title="ARCHER"; CANNON:title="CANNON"; SNIPER:title="SNIPER"; default:title="MORTAR"; endcase
  endfunction
  function automatic logic [55:0] terrain_name(input terrain_t t);
    case(t)
      GRASS:terrain_name="MEADOW "; FOREST:terrain_name="FOREST "; HILL:terrain_name="HILL   ";
      WATER:terrain_name="WATER  "; BRIDGE:terrain_name="BRIDGE "; ROAD:terrain_name="ROAD   ";
      default:terrain_name="GATE   ";
    endcase
  endfunction
  function automatic logic [7:0] digit(input logic [3:0] n);
    digit=8'd48+n;
  endfunction
  function automatic logic [15:0] num2(input logic [7:0] n);
    logic [7:0] tens,ones;
    tens=n>=10 ? 8'd48+n/10 : 8'd32; ones=8'd48+n%10; num2={tens,ones};
  endfunction
  function automatic logic [23:0] num3(input logic [7:0] n);
    logic [7:0] hundreds,tens,ones;
    hundreds=n>=100?8'd48+n/100:8'd32; tens=n>=10?8'd48+(n/10)%10:8'd32; ones=8'd48+n%10;
    num3={hundreds,tens,ones};
  endfunction
  logic [11:0] seen,shifter;
  logic [15:0] bcd,adjusted,shifted,shown;
  logic [3:0] remaining;
  integer d;
  always_comb begin
    adjusted=bcd;
    for(d=0;d<4;d=d+1) if(bcd[4*d +: 4]>=5) adjusted[4*d +: 4]=bcd[4*d +: 4]+4'd3;
    shifted={adjusted[14:0],shifter[11]};
  end
  always_ff @(posedge clk) begin
    if(rst) begin seen<=0; shifter<=0; bcd<=0; shown<=0; remaining<=0; end
    else if(remaining!=0) begin
      bcd<=shifted; shifter<=shifter<<1; remaining<=remaining-1'b1;
      if(remaining==1) shown<=shifted;
    end else if(seen!=h.gold) begin seen<=h.gold; shifter<=h.gold; bcd<=0; remaining<=12; end
  end
  wire [31:0] wallet={shown[15:12]==0 ? 8'h20 : digit(shown[15:12]),shown[15:8]==0 ? 8'h20 : digit(shown[11:8]),
                       shown[15:4]==0 ? 8'h20 : digit(shown[7:4]),digit(shown[3:0])};
  wire [9:0] sx=x-472,sy=y-56;
  wire [4:0] row_no=sy[8:4];
  wire [1:0] list_kind=row_no[1:0]-2'd3;
  wire focus_row=row_no>=3 && row_no<=6 && list_kind==h.blueprint;
  wire locked=list_kind>h.map_id+1;
  wire [7:0] marker=focus_row?">":" ";
  wire [1:0] tier=h.selected_tier,next_tier=tier+1'b1;
  wire maxed=tier==3;
  wire [15:0] cur_power=num2(power_at(h.selected_kind,tier)),next_power=maxed?"--":num2(power_at(h.selected_kind,next_tier));
  wire [15:0] cur_range=num2(reach(h.selected_kind)),next_range=maxed?"--":cur_range;
  wire [15:0] cur_reload=num2(reload_frames(h.selected_kind)),next_reload=maxed?"--":cur_reload;
  wire [7:0] price=upgrade_cost(h.selected_kind,tier);
  wire result_screen=h.phase==MAP_CLEAR || h.phase==VICTORY || h.phase==DEFEAT;
  wire [11:0] accent=h.map_id==0?12'hce8:h.map_id==1?12'h9dc:12'hfd8;
  logic [167:0] panel,heading,resources;
  logic [11:0] panel_ink;
  always_comb begin
    panel="                     "; panel_ink=12'heec;
    if(h.paused || result_screen) case(row_no)
      0: panel="FIELD REPORT         ";
      3: if(h.paused) panel="PAUSED               "; else case(h.phase)
        MAP_CLEAR:panel="MAP CLEARED          "; DEFEAT:panel="GATE LOST            "; default:panel="CAMPAIGN COMPLETE    ";
      endcase
      6: if(h.phase==MAP_CLEAR) panel={"UNLOCKED  ",title(h.map_id+2'd2),"     "};
      10: if(h.paused) panel="P  RESUME            "; else case(h.phase)
        MAP_CLEAR:panel="ENTER  NEXT MAP      "; DEFEAT:panel="ENTER  RETRY MAP     "; default:panel="ENTER  NEW CAMPAIGN  ";
      endcase
      default: ;
    endcase
    else if(h.inspecting) case(row_no)
      0: panel="TOWER UPGRADE        ";
      1: panel="Z/X  CYCLE TOWERS    ";
      3: panel={title(h.selected_kind),"   TIER ",digit(tier),"/3","    "};
      5: panel="STAT       NOW   NEXT";
      6: panel={"DAMAGE     ",cur_power,"    ",next_power,"  "};
      7: panel={"RANGE      ",cur_range,"    ",next_range,"  "};
      8: panel={"RELOAD     ",cur_reload,"    ",next_reload,"  "};
      9: panel={"TIER       ",num2(tier),"    ",(maxed ? 16'h2d2d : num2(next_tier)),"  "};
      11: panel="RANGE IN TILES       "; 12: panel="RELOAD IN FRAMES     ";
      14: if(maxed) panel="MAXIMUM TIER         "; else panel={"PRICE   ",num3(price)," GOLD","     "};
      15: if(!maxed && h.gold>=price) panel="ENTER  BUY UPGRADE   "; else if(!maxed) panel="NEED MORE GOLD       ";
      17: panel="ESC  CLOSE           ";
      20: if(h.selected_kind==MORTAR) panel="SPLASH  1 TILE       ";
      default: ;
    endcase
    else case(row_no)
      0: panel="BUILD MENU           "; 1: panel="Q/E  SELECT TYPE     ";
      3,4,5,6: if(locked) panel={"  ",title(list_kind),"    MAP ",digit(list_kind==SNIPER ? 2 : 3),"    "};
               else panel={marker," ",title(list_kind),"    ",num3(build_cost(list_kind))," G","    "};
      8: panel={"TILE    ",terrain_name(h.terrain),"      "};
      9: if(h.blueprint>=SNIPER) panel="NEEDS HILL OR BRIDGE "; else panel="NEEDS MEADOW         ";
      11: panel={"DAMAGE   ",num2(base_damage(h.blueprint)),"          "};
      12: panel={"RANGE    ",num2(reach(h.blueprint))," TILES","    "};
      13: panel={"RELOAD   ",num2(reload_frames(h.blueprint))," FRAMES","   "};
      15: if(h.occupied) panel="ENTER  VIEW TOWER    ";
          else if(legal(h.blueprint,h.terrain)) panel="ENTER  PLACE TOWER   "; else panel="SITE UNAVAILABLE     ";
      17: panel="Z/X    CYCLE TOWERS  "; 18: panel="U      INSPECT       ";
      20: if(h.phase==PLANNING) panel="SPACE  START WAVE    "; else panel="WAVE IN PROGRESS     ";
      21: panel="P      PAUSE         "; default: ;
    endcase
    if(row_no==0 || row_no==20 || (h.inspecting && row_no==14) || (!h.inspecting && focus_row)) panel_ink=accent;
    if(!h.inspecting && row_no>=3 && row_no<=6 && locked && !result_screen && !h.paused) panel_ink=12'haaa;
    if(y<24) case(h.map_id)
      0: heading="01 / WILLOW BEND     "; 1: heading="02 / SPLITWATER      "; default: heading="03 / CROWN RIDGE     ";
    endcase
    else heading={"WAVE ",digit(h.wave_no),"/",digit(waves_on_map(h.map_id)),"             "};
    if(y<24) resources={"GOLD ",wallet,"  BASE ",num2(h.lives),"/8"," "};
    else resources={"TOWERS   ",num2(h.tower_count),"/20","       "};
  end
  logic [623:0] footer;
  always_comb begin
    if(y>=464) footer="ARROWS/WASD MOVE   Q/E TYPE   Z/X TOWER   ENTER ACT   U STATS   SPACE WAVE    ";
    else case(h.notice)
      BUILT: footer="TOWER PLACED   PRESS U TO INSPECT                                             ";
      UPGRADED: footer="UPGRADE PURCHASED                                                             ";
      NEED_GOLD: footer="MORE GOLD NEEDED                                                              ";
      ILLEGAL_SITE: footer="CANNOT BUILD HERE   CHECK THE TERRAIN REQUIREMENT                             ";
      AT_CAP: footer="20 TOWERS DEPLOYED   SELECT A TOWER TO UPGRADE                                ";
      MAX_TIER: footer="MAXIMUM TIER REACHED                                                          ";
      WAVE_CLEAR: footer="WAVE CLEARED   +30 GOLD                                                       ";
      RELEASED: footer="WAVE APPROACHING                                                              ";
      EMPTY_TILE: footer="NO TOWER ON THIS TILE                                                         ";
      NO_DEFENSES: footer="PLACE A TOWER FIRST                                                           ";
      INSPECTING: footer="ENTER CONFIRMS ONE UPGRADE                                                    ";
      default: footer="DEFEND THE GATE   CHOOSE A TILE AND PRESS ENTER                               ";
    endcase
    if(y<464 && (result_screen || h.paused)) footer="SEE FIELD REPORT                                                              ";
  end
  localparam [79:0] BRAND="RIVERWATCH";
  logic [7:0] ch,ch_q; logic [2:0] gx,gy,gx_q,gy_q;
  logic [11:0] fg,bg,fg_q,bg_q;
  logic overlay,overlay_q; logic [9:0] rel;
  always_comb begin
    ch=" "; gx=0; gy=0; rel=0; fg=12'heec; bg=12'h123; overlay=1;
    if(y<48) begin
      if(y==45 || y==46) bg=accent;
      if(x>=8 && x<168 && y>=12 && y<28) begin
        rel=x-8; ch=BRAND[(9-rel[7:4])*8 +: 8]; gx=rel[3:1]; gy=(y-12)>>1; fg=accent;
      end else if((y>=8 && y<16)||(y>=28 && y<36)) begin
        gy=y>=28?y-28:y-8;
        if(x>=184 && x<352) begin rel=x-184; ch=heading[(20-rel[7:3])*8 +: 8]; gx=rel[2:0]; end
        else if(x>=472 && x<640) begin rel=x-472; ch=resources[(20-rel[7:3])*8 +: 8]; gx=rel[2:0]; fg=12'hfe9; end
      end
    end else if(y>=448) begin
      if(y==448) bg=accent;
      if(x>=8 && x<632 && ((y>=452 && y<460)||(y>=468 && y<476))) begin
        rel=x-8; ch=footer[(77-rel[9:3])*8 +: 8]; gx=rel[2:0]; gy=y-4;
      end
    end else if(x>=464 && y>=56 && y<440) begin
      bg=12'h234;
      if(focus_row && !h.inspecting && !result_screen && !h.paused) bg=12'h354;
      if(x==464) bg=accent;
      if(x>=472 && x<640 && sy[3:0]>=4 && sy[3:0]<12) begin
        ch=panel[(20-sx[7:3])*8 +: 8]; gx=sx[2:0]; gy=sy-4; fg=panel_ink;
      end
    end else if(x>=8 && x<456 && y>=56 && y<440) overlay=0;
  end
  wire lit;
  td_font bitmap(.ch(ch_q),.gx(gx_q),.gy(gy_q),.lit(lit));
  always_ff @(posedge clk) begin
    ch_q<=ch; gx_q<=gx; gy_q<=gy; fg_q<=fg; bg_q<=bg; overlay_q<=overlay;
    opaque<=overlay_q; rgb<=lit?fg_q:bg_q;
  end
endmodule
