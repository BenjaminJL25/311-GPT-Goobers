module td_scene import td_pkg::*; (
  input logic clk,rst,frame_tick,shot_valid,input logic [7:0] shot_site,input logic [8:0] shot_x,shot_y,
  input logic [9:0] x,y,input logic [5:0] anim,input hud_t h,
  output logic [7:0] draw_site,input unit_t draw_kind,input logic [1:0] draw_tier,input logic draw_flash,
  input logic [ENEMIES-1:0] active,hit,input logic [8:0] ex[0:ENEMIES-1],ey[0:ENEMIES-1],
  input logic [1:0] enemy_kind[0:ENEMIES-1],output logic [11:0] rgb
);
  import td_art::*;
  wire [8:0] wx=x-8,wy=y-56;
  assign draw_site={wy[8:5],wx[8:5]};
  wire [2:0] trace_age;
  td_traces shots(.clk(clk),.rst(rst || h.phase==LOADING),.frame_tick(frame_tick),.paused(h.paused),
    .shot_valid(shot_valid),.shot_site(shot_site),.shot_x(shot_x),.shot_y(shot_y),
    .pixel_x(wx),.pixel_y(wy),.age(trace_age));
  wire [7:0] sym=symbol(h.map_id,draw_site);
  logic [8:0] dx[0:ENEMIES-1],dy[0:ENEMIES-1];
  for(genvar e=0;e<ENEMIES;e=e+1) begin: bounds
    assign dx[e]=wx+9'd8-ex[e]; assign dy[e]=wy+9'd8-ey[e];
  end
  logic found,hit_pixel; logic [1:0] look;
  logic [2:0] sx,sy;
  integer i;
  always_comb begin
    found=0; hit_pixel=0; look=0; sx=0; sy=0;
    for(i=ENEMIES-1;i>=0;i=i-1) if(active[i] && dx[i][8:4]==0 && dy[i][8:4]==0) begin
      found=1; hit_pixel=hit[i]; look=enemy_kind[i]; sx=dx[i][3:1]; sy=dy[i][3:1];
    end
  end
  terrain_t tile;
  logic [4:0] px,py;
  logic [1:0] map_q,k,level,en;
  logic outer_left,outer_right,outer_top,outer_bottom;
  logic varied,vertical_deck,selected,allowed,range_edge,muzzle,foe,hurt;
  logic [2:0] fx,fy,ripple_phase;
  wire show_preview=!h.occupied && legal(h.blueprint,h.terrain);
  wire range_shown=(h.phase==PLANNING || h.phase==ASSAULT) && (h.inspecting || show_preview);
  wire [1:0] range_kind=h.inspecting ? h.selected_kind : h.blueprint;
  always_ff @(posedge clk) begin
    tile<=ground(sym); px<=wx[4:0]; py<=wy[4:0]; varied<=draw_site[0]^draw_site[4];
    map_q<=h.map_id; vertical_deck<=sym=="u" || sym=="d"; selected<=draw_site==h.cursor;
    allowed<=draw_tier!=0 || legal(h.blueprint,ground(sym));
    range_edge<=range_shown && distance_tiles(draw_site,h.cursor)==reach(range_kind);
    outer_left<=draw_site[3:0]<=h.cursor[3:0];
    outer_right<=draw_site[3:0]>=h.cursor[3:0];
    outer_top<=draw_site[7:4]<=h.cursor[7:4];
    outer_bottom<=draw_site[7:4]>=h.cursor[7:4];
    k<=draw_kind; level<=draw_tier; muzzle<=draw_flash; ripple_phase<=anim[4:2];
    foe<=found; hurt<=hit_pixel; en<=look; fx<=sx; fy<=sy;
  end
  wire [1:0] land=ink(tile==HILL?RIDGE:tile==BASE?KEEP:PINE,px[4:1],py[4:1]);
  wire [1:0] tower=ink(BOW+{1'b0,k},px[4:1],py[4:1]);
  wire [4:0] across=vertical_deck?px:py,along=vertical_deck?py:px;
  wire [3:0] ripple=px[3:0]+ripple_phase+{py[4:3],2'b00};
  wire brackets=((px==1||px==2||px==29||px==30)&&(py<9||py>22)) ||
                ((py==1||py==2||py==29||py==30)&&(px<9||px>22));
  logic [11:0] paint;
  always_comb begin
    case(map_q)
      0: paint=varied?12'h597:12'h697; 1: paint=varied?12'h487:12'h587;
      default: paint=varied?12'h997:12'ha97;
    endcase
    if(px==31 || py==31) paint=map_q==2?12'h887:12'h486;
    if((px==6 && py==8)||(px==8 && py==7)||(px==23 && py==24)) paint=map_q==2?12'hcb8:12'h8b7;
    case(tile)
      ROAD,BASE: begin paint=varied?12'hc98:12'hca8; if(px[3:0]==5 && py[2:0]==5) paint=12'hb87; end
      WATER: begin paint=varied?12'h368:12'h378; if(py[2:0]==3 && ripple<6) paint=12'h69a; end
      BRIDGE: begin
        paint=along[2:0]==0?12'h764:12'hb86;
        if(along[2:0]==1) paint=12'hda8;
        if(across<=2 || across>=29) paint=12'h654;
        if(across==3 || across==28) paint=12'heba;
      end
      default: ;
    endcase
    if(tile==FOREST || tile==HILL || tile==BASE) case(land)
      1: paint=tile==BASE?12'h344:tile==FOREST?12'h254:12'h674;
      2: paint=tile==BASE?12'h789:tile==FOREST?12'h376:12'h9a7;
      3: paint=tile==BASE?12'hfc7:tile==FOREST?12'h7a6:12'hdc9;
      default: ;
    endcase
    if(range_edge && ((((outer_left && px<2)||(outer_right && px>=30)) && py[2:0]<5) ||
                      (((outer_top && py<2)||(outer_bottom && py>=30)) && px[2:0]<5))) paint=12'h9ef;
    if(level!=0) begin
      case(tower)
        1: paint=12'h233;
        2: case(k) ARCHER: paint=12'h486; CANNON: paint=12'h667; SNIPER: paint=12'h357; default: paint=12'h856; endcase
        3: paint=muzzle?12'hfff:k==SNIPER?12'h8df:k==ARCHER?12'hce8:12'hfc8;
        default: ;
      endcase
      if(py>=28 && py<=29 && px>=10 && px<10+4*level && px[1:0]!=1) paint=12'hfe9;
    end
    if(foe && fx>=1 && fx<=6 && fy>=1 && fy<=6 &&
       !((fx==1 || fx==6)&&(fy==1 || fy==6))) begin
      if(fx==1 || fx==6 || fy==6) paint=12'h423;
      else if(hurt || fy==2) paint=12'hffb;
      else paint=en==GUARD?12'h856:en==RUNNER?12'hf96:12'hc56;
    end
    if(trace_age!=0) paint=trace_age>=4 ? 12'hfff : trace_age>=2 ? 12'hfe8 : 12'hea5;
    if(selected && brackets) paint=allowed?12'hffb:12'hf86;
  end
  always_ff @(posedge clk) rgb<=paint;
endmodule

// A 2x2-screen-pixel overlay. Update it only in vertical blanking so the
// visible-pixel pipeline needs one synchronous RAM read and no line multipliers.
module td_traces(
  input logic clk,rst,frame_tick,paused,shot_valid,
  input logic [7:0] shot_site,input logic [8:0] shot_x,shot_y,pixel_x,pixel_y,
  output logic [2:0] age
);
  localparam int LAST_ADDRESS=192*256-1;
  typedef enum logic [2:0] {IDLE,SWEEP,DRAIN,FETCH,SETUP,LINE,SPARK} state_t;
  state_t state;

  // Up to 20 towers x 12 victims per frame. A hit stores its coordinates
  // before the enemy slot can disappear, move or be used for a new spawn.
  logic [23:0] events[0:255];
  logic [7:0] queued,consumed;
  always_ff @(posedge clk)
    if(shot_valid) events[queued]<={shot_site,shot_x[8:1],shot_y[8:1]};

  logic [15:0] sweep_addr,prev_addr;
  logic sweep_write,clear_map;
  logic [7:0] lx,ly,tx,ty,dx,dy;
  wire [7:0] span_x=tx>=lx ? tx-lx : lx-tx;
  wire [7:0] span_y=ty>=ly ? ty-ly : ly-ty;
  logic rightward,downward;
  logic signed [10:0] err;
  wire signed [10:0] step_x=$signed({3'b000,dx}),step_y=$signed({3'b000,dy});
  wire signed [11:0] twice_err=$signed({err[10],err}) <<< 1;
  wire move_x=twice_err > -step_y, move_y=twice_err < step_x;
  logic [1:0] arm;
  logic [7:0] mark_x,mark_y;
  always_comb begin
    mark_x=tx; mark_y=ty;
    case(arm)
      0: if(tx!=0) mark_x=tx-1'b1;
      1: if(tx<223) mark_x=tx+1'b1;
      2: if(ty!=0) mark_y=ty-1'b1;
      3: if(ty<191) mark_y=ty+1'b1;
    endcase
  end

  (* ram_style="block" *) logic [2:0] pixels[0:LAST_ADDRESS];
  logic [2:0] ram_q;
  wire [15:0] display_addr=pixel_y<384 ? {pixel_y[8:1],pixel_x[8:1]} : 16'd0;
  wire [15:0] read_addr=state==SWEEP ? sweep_addr : display_addr;
  wire [15:0] write_addr=sweep_write ? prev_addr : state==SPARK ? {mark_y,mark_x} : {ly,lx};
  wire [2:0] write_age=sweep_write ? ((clear_map || ram_q==0) ? 3'd0 : ram_q-1'b1) : 3'd5;
  always_ff @(posedge clk) begin
    ram_q<=pixels[read_addr];
    if(!rst && (sweep_write || state==LINE || state==SPARK))
      pixels[write_addr]<=write_age;
  end
  assign age=clear_map ? 3'd0 : ram_q;

  always_ff @(posedge clk) begin
    if(rst) begin
      state<=IDLE; clear_map<=1; sweep_write<=0; queued<=0; consumed<=0;
    end else begin
      sweep_write<=state==SWEEP;
      if(state==SWEEP) prev_addr<=sweep_addr;
      if(shot_valid) queued<=queued+1'b1;
      case(state)
        IDLE: if(frame_tick && (!paused || clear_map)) begin
          sweep_addr<=0; queued<=0; consumed<=0; state<=SWEEP;
        end
        SWEEP: if(sweep_addr==LAST_ADDRESS) state<=DRAIN;
               else sweep_addr<=sweep_addr+1'b1;
        DRAIN: begin clear_map<=0; state<=FETCH; end
        FETCH: if(consumed==queued) state<=IDLE;
               else begin
                 {ly,lx,tx,ty}<={events[consumed][23:20],4'd8,events[consumed][19:16],4'd8,events[consumed][15:0]};
                 consumed<=consumed+1'b1; state<=SETUP;
               end
        SETUP: begin
          dx<=span_x; dy<=span_y; rightward<=tx>=lx; downward<=ty>=ly;
          err<=$signed({3'b000,span_x})-$signed({3'b000,span_y}); state<=LINE;
        end
        LINE: if(lx==tx && ly==ty) begin arm<=0; state<=SPARK; end
              else begin
                if(move_x) lx<=rightward ? lx+1'b1 : lx-1'b1;
                if(move_y) ly<=downward ? ly+1'b1 : ly-1'b1;
                err<=err-(move_x ? step_y : 11'sd0)+(move_y ? step_x : 11'sd0);
              end
        SPARK: if(arm==3) state<=FETCH; else arm<=arm+1'b1;
        default: state<=IDLE;
      endcase
    end
  end
endmodule
