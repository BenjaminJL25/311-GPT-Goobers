module td_game import td_pkg::*; (
  input logic clk,rst,frame_tick,key_valid, input command_t key_cmd,
  output logic [15:0] award,
  input logic [7:0] draw_site, output hud_t h, output unit_t draw_kind,
  output logic [1:0] draw_tier, output logic draw_flash,
  output logic shot_valid,output logic [7:0] shot_site,output logic [8:0] shot_x,shot_y,
  output logic [ENEMIES-1:0] active,hit,
  output logic [8:0] ex[0:ENEMIES-1],ey[0:ENEMIES-1],
  output logic [1:0] enemy_kind[0:ENEMIES-1]
);
  // The grid holds slot+1. Zero is vacant. Slots are appended in build order.
  logic [4:0] grid[0:255];
  logic [7:0] tower_site[0:MAX_TOWERS-1],enemy_site[0:ENEMIES-1];
  unit_t kind[0:MAX_TOWERS-1];
  logic [1:0] tier[0:MAX_TOWERS-1];
  logic [6:0] cooldown[0:MAX_TOWERS-1],hp[0:ENEMIES-1];
  logic [2:0] flash[0:MAX_TOWERS-1];
  logic [9:0] progress[0:ENEMIES-1];
  logic [7:0] clear_site,cursor;
  phase_t phase;
  notice_t notice;
  logic paused,inspecting;
  logic [1:0] map_id;
  logic [2:0] wave_no;
  logic [3:0] lives;
  logic [11:0] gold;
  logic [4:0] tower_count,spawned;
  logic [6:0] spawn_wait;
  unit_t blueprint;
  wire [4:0] entry=grid[cursor],pixel_entry=grid[draw_site];
  wire occupied=entry!=0 && phase!=LOADING;
  wire [4:0] selected=occupied ? entry-1'b1 : 0;
  wire [4:0] pixel_slot=pixel_entry!=0 ? pixel_entry-1'b1 : 0;
  wire pixel_used=pixel_entry!=0 && phase!=LOADING;
  assign draw_kind=pixel_used ? kind[pixel_slot] : ARCHER;
  assign draw_tier=pixel_used ? tier[pixel_slot] : 0;
  assign draw_flash=pixel_used && phase==ASSAULT && flash[pixel_slot]!=0;
  always_comb begin
    h.phase=phase; h.notice=notice; h.paused=paused; h.inspecting=inspecting; h.occupied=occupied;
    h.map_id=map_id; h.wave_no=wave_no; h.lives=lives; h.gold=gold; h.tower_count=tower_count;
    h.cursor=cursor; h.blueprint=blueprint; h.selected_kind=occupied?kind[selected]:blueprint;
    h.selected_tier=occupied?tier[selected]:0; h.terrain=ground(symbol(map_id,cursor));
  end

  typedef enum logic [3:0] {IDLE,MOVE,TOWER_START,SCAN,FIRE,SPLASH,NEXT_TOWER,SPAWN} work_t;
  work_t work;
  logic [4:0] ti;
  logic [3:0] ei,best_slot;
  logic [9:0] best_progress;
  logic best_valid;
  wire [7:0] site=enemy_site[ei], heading=symbol(map_id,site), dest=neighbor(site,heading);
  wire [5:0] offset_sum={1'b0,progress[ei][4:0]}+stride(enemy_kind[ei],map_id);
  wire [8:0] cx={site[3:0],5'd16},cy={site[7:4],5'd16};
  wire [7:0] start_site=entrance(map_id);
  wire [1:0] incoming=spawn_kind(spawned,map_id,wave_no);
  wire [5:0] damage=power_at(kind[ti],tier[ti]);
  wire [7:0] price=upgrade_cost(h.selected_kind,h.selected_tier);
  wire [1:0] last_type=map_id+2'd1;
  logic [3:0] free_slot;
  integer i;
  always_comb begin
    free_slot=0;
    for (i=ENEMIES-1;i>=0;i=i-1) if (!active[i]) free_slot=i[3:0];
  end
  // Publish exactly the hits that modify HP, including lethal and splash hits.
  wire direct_hit=work==FIRE && best_valid && kind[ti]!=MORTAR;
  wire splash_hit=work==SPLASH && active[ei] && distance_tiles(enemy_site[best_slot],enemy_site[ei])<=1;
  wire [3:0] victim=work==SPLASH ? ei : best_slot;
  assign shot_valid=direct_hit || splash_hit;
  assign shot_site=tower_site[ti];
  assign shot_x=ex[victim];
  assign shot_y=ey[victim];
  task automatic apply_hit(input logic [3:0] target);
    if (hp[target]<=damage) begin
      active[target]<=0;
      gold<=gold+bounty(enemy_kind[target]);
      award<=5;
    end else begin hp[target]<=hp[target]-damage; hit[target]<=1; end
  endtask

  command_t pending_cmd;
  logic pending;
  wire start_frame=frame_tick && phase==ASSAULT && !paused;
  always_ff @(posedge clk) begin
    if (rst || phase==LOADING) begin pending<=0; pending_cmd<=NO_KEY; end
    else if (key_valid) begin pending<=1; pending_cmd<=key_cmd; end
    else if (work==IDLE && !start_frame) pending<=0;
  end
  always_ff @(posedge clk) begin
    award<=0;
    if (rst) begin
      phase<=LOADING; map_id<=0; clear_site<=0; work<=IDLE; active<=0; hit<=0;
      tower_count<=0; cursor<=first_cursor(0); blueprint<=ARCHER; wave_no<=1;
      gold<=starting_gold(0); lives<=8; inspecting<=0; paused<=0; notice<=READY;
      ei<=0; ti<=0; best_slot<=0; best_valid<=0; best_progress<=0; spawned<=0; spawn_wait<=0;
    end else if (phase==LOADING) begin
      grid[clear_site]<=0; clear_site<=clear_site+1'b1;
      if (clear_site==255) begin
        phase<=PLANNING; work<=IDLE; active<=0; hit<=0; tower_count<=0;
        cursor<=first_cursor(map_id); blueprint<=ARCHER; wave_no<=1; gold<=starting_gold(map_id);
        lives<=8; inspecting<=0; paused<=0; notice<=READY;
      end
    end else case(work)
      IDLE: if (start_frame) begin ei<=0; ti<=0; hit<=0; work<=MOVE; end
      else if (pending) begin
        if (phase==MAP_CLEAR || phase==VICTORY || phase==DEFEAT) begin
          if (pending_cmd==ACT) begin
            if (phase==MAP_CLEAR) map_id<=map_id+1'b1;
            if (phase==VICTORY) map_id<=0;
            clear_site<=0; active<=0; phase<=LOADING;
          end
        end else if (pending_cmd==PAUSE_GAME) paused<=!paused;
        else if (!paused) case(pending_cmd)
          MOVE_UP,MOVE_DOWN,MOVE_LEFT,MOVE_RIGHT: begin
            inspecting<=0; notice<=READY;
            case(pending_cmd)
              MOVE_UP: if (cursor[7:4]!=0) cursor<=cursor-16;
              MOVE_DOWN: if (cursor[7:4]<ROWS-1) cursor<=cursor+16;
              MOVE_LEFT: if (cursor[3:0]!=0) cursor<=cursor-1'b1;
              MOVE_RIGHT: if (cursor[3:0]<COLS-1) cursor<=cursor+1'b1;
              default: ;
            endcase
          end
          TYPE_PREV,TYPE_NEXT: begin
            inspecting<=0; notice<=READY;
            if (pending_cmd==TYPE_NEXT) blueprint<=blueprint==last_type?ARCHER:blueprint+1'b1;
            else blueprint<=blueprint==ARCHER?last_type:blueprint-1'b1;
          end
          TOWER_PREV,TOWER_NEXT: if (tower_count==0) notice<=NO_DEFENSES;
          else begin
            inspecting<=1; notice<=INSPECTING;
            if (pending_cmd==TOWER_NEXT) cursor<=(!occupied || entry==tower_count)?tower_site[0]:tower_site[entry];
            else cursor<=(!occupied || selected==0)?tower_site[tower_count-1'b1]:tower_site[selected-1'b1];
          end
          CLOSE_PANEL: begin inspecting<=0; notice<=READY; end
          INSPECT: begin inspecting<=occupied; if (occupied) notice<=INSPECTING; else notice<=EMPTY_TILE; end
          ACT: if (occupied && !inspecting) begin inspecting<=1; notice<=INSPECTING; end
          else if (occupied) begin
            if (tier[selected]==3) notice<=MAX_TIER;
            else if (gold<price) notice<=NEED_GOLD;
            else begin tier[selected]<=tier[selected]+1'b1; gold<=gold-price; notice<=UPGRADED; end
          end else if (!legal(blueprint,h.terrain)) notice<=ILLEGAL_SITE;
          else if (tower_count==MAX_TOWERS) notice<=AT_CAP;
          else if (gold<build_cost(blueprint)) notice<=NEED_GOLD;
          else begin
            grid[cursor]<=tower_count+1'b1; tower_site[tower_count]<=cursor; kind[tower_count]<=blueprint;
            tier[tower_count]<=1; cooldown[tower_count]<=0; flash[tower_count]<=0;
            tower_count<=tower_count+1'b1; gold<=gold-build_cost(blueprint); notice<=BUILT;
          end
          START_WAVE: if (phase==PLANNING) begin
            phase<=ASSAULT; inspecting<=0; spawned<=0; spawn_wait<=0; notice<=RELEASED;
          end
          default: ;
        endcase
      end
      MOVE: begin
        if (ei==ENEMIES-1) work<=TOWER_START; else ei<=ei+1'b1;
        if (active[ei]) begin
          if (heading=="X") begin
            active[ei]<=0; lives<=lives-1'b1;
            if (lives==1) begin phase<=DEFEAT; inspecting<=0; work<=IDLE; end
          end else if (offset_sum>=32) begin
            enemy_site[ei]<=dest; progress[ei]<={progress[ei][9:5]+5'd1,5'd0};
            ex[ei]<={dest[3:0],5'd16}; ey[ei]<={dest[7:4],5'd16};
          end else begin
            progress[ei][4:0]<=offset_sum[4:0];
            case(heading)
              "R","r": ex[ei]<=cx+offset_sum; "L","l": ex[ei]<=cx-offset_sum;
              "D","d": ey[ei]<=cy+offset_sum; "U","u": ey[ei]<=cy-offset_sum;
              default: ;
            endcase
          end
        end
      end
      TOWER_START: if (ti==tower_count) work<=SPAWN;
      else begin
        if (flash[ti]!=0) flash[ti]<=flash[ti]-1'b1;
        if (cooldown[ti]!=0) begin cooldown[ti]<=cooldown[ti]-1'b1; work<=NEXT_TOWER; end
        else begin ei<=0; best_valid<=0; best_progress<=0; work<=SCAN; end
      end
      SCAN: begin
        if (active[ei] && distance_tiles(tower_site[ti],enemy_site[ei])<=reach(kind[ti]) &&
            (!best_valid || progress[ei]>best_progress)) begin
          best_valid<=1; best_progress<=progress[ei]; best_slot<=ei;
        end
        if (ei==ENEMIES-1) work<=FIRE; else ei<=ei+1'b1;
      end
      FIRE: begin
        work<=NEXT_TOWER;
        if (best_valid) begin
          flash[ti]<=5; cooldown[ti]<=reload_frames(kind[ti])-1'b1;
          if (kind[ti]==MORTAR) begin ei<=0; work<=SPLASH; end
          else if (direct_hit) apply_hit(victim);
        end
      end
      SPLASH: begin
        if (splash_hit) apply_hit(victim);
        if (ei==ENEMIES-1) work<=NEXT_TOWER; else ei<=ei+1'b1;
      end
      NEXT_TOWER: begin ti<=ti+1'b1; work<=TOWER_START; end
      SPAWN: begin
        work<=IDLE;
        if (spawned==wave_size(map_id,wave_no) && active==0) begin
          inspecting<=0;
          if (wave_no==waves_on_map(map_id)) begin
            if (map_id==2) begin phase<=VICTORY;award<=500;end
            else begin phase<=MAP_CLEAR;award<=200;end
          end else begin phase<=PLANNING; wave_no<=wave_no+1'b1; gold<=gold+30; notice<=WAVE_CLEAR;award<=50;end
        end else if (spawn_wait!=0) spawn_wait<=spawn_wait-1'b1;
        else if (spawned<wave_size(map_id,wave_no) && !(&active)) begin
          active[free_slot]<=1; hit[free_slot]<=0; enemy_kind[free_slot]<=incoming; enemy_site[free_slot]<=start_site;
          ex[free_slot]<={start_site[3:0],5'd16}; ey[free_slot]<={start_site[7:4],5'd16};
          progress[free_slot]<=0; hp[free_slot]<=starting_hp(incoming,map_id,wave_no);
          spawned<=spawned+1'b1; spawn_wait<=spawn_gap(map_id,wave_no,spawned)-1'b1;
        end
      end
      default: work<=IDLE;
    endcase
  end
endmodule
