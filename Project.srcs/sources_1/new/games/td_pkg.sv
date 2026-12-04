package td_pkg;
  localparam int COLS=14, ROWS=12, MAX_TOWERS=20, ENEMIES=12;
  typedef logic [1:0] unit_t;
  localparam unit_t ARCHER=0,CANNON=1,SNIPER=2,MORTAR=3;
  typedef enum logic [2:0] {LOADING,PLANNING,ASSAULT,MAP_CLEAR,DEFEAT,VICTORY} phase_t;
  typedef enum logic [2:0] {GRASS,FOREST,WATER,HILL,BRIDGE,ROAD,BASE} terrain_t;
  typedef enum logic [3:0] {NO_KEY,MOVE_UP,MOVE_DOWN,MOVE_LEFT,MOVE_RIGHT,TYPE_PREV,TYPE_NEXT,
                             TOWER_PREV,TOWER_NEXT,ACT,INSPECT,CLOSE_PANEL,START_WAVE,PAUSE_GAME} command_t;
  typedef enum logic [3:0] {READY,BUILT,UPGRADED,NEED_GOLD,ILLEGAL_SITE,AT_CAP,EMPTY_TILE,
                            MAX_TIER,RELEASED,WAVE_CLEAR,INSPECTING,NO_DEFENSES} notice_t;
  typedef struct packed {
    phase_t phase;
    logic paused,inspecting,occupied;
    logic [1:0] map_id;
    logic [2:0] wave_no;
    logic [3:0] lives;
    logic [11:0] gold;
    logic [4:0] tower_count;
    logic [7:0] cursor;
    unit_t blueprint,selected_kind;
    logic [1:0] selected_tier;
    terrain_t terrain;
    notice_t notice;
  } hud_t;

  // Uppercase direction letters are roads. Lowercase letters are bridge decks
  // on the same route. X is the gate. One map drives movement and rendering.
  function automatic logic [7:0] symbol(input logic [1:0] m,input logic [7:0] site);
    logic [111:0] tiles;
    case({m,site[7:4]})
      6'h00: tiles="TT...H~.....TT";
      6'h01: tiles="T....H~..T..HT";
      6'h02: tiles="...HH.~~RRRD.H";
      6'h03: tiles="RRRRD.~~U..D..";
      6'h04: tiles="....D.~.U.HD..";
      6'h05: tiles=".T..D.~.UHTD..";
      6'h06: tiles="TT.HD.~.U..RRX";
      6'h07: tiles="..HHD.~.U.TT..";
      6'h08: tiles="....RRrRU.TT..";
      6'h09: tiles="...T..~.HH....";
      6'h0a: tiles="..TT..~~H....T";
      6'h0b: tiles="......~~....TT";
      6'h10: tiles="TTT.HH......TT";
      6'h11: tiles=".T..HH..TT...H";
      6'h12: tiles="....H...T...HH";
      6'h13: tiles="..T.......RRRX";
      6'h14: tiles="~..RRRRD..UTT.";
      6'h15: tiles="~~~u..HD~.U.~~";
      6'h16: tiles="..~u~~~d~.U~~.";
      6'h17: tiles="..HU..~d~~u~H.";
      6'h18: tiles="RRRU.HHD..UHH.";
      6'h19: tiles="...T...RRRU...";
      6'h1a: tiles="..TT...H.....T";
      6'h1b: tiles="TT....HH...TTT";
      6'h20: tiles="TTHH..~...HHTT";
      6'h21: tiles="T.HH..~..HH..T";
      6'h22: tiles="..THRRrrDH....";
      6'h23: tiles=".HH.U.~~D..HTT";
      6'h24: tiles=".HH.U..~DH.HTT";
      6'h25: tiles="....U..~DHH...";
      6'h26: tiles="RRRRU..~RRDH..";
      6'h27: tiles="..THH.~~..DHH.";
      6'h28: tiles="T..HH.~..HRRRX";
      6'h29: tiles="TT..~~~.HH...T";
      6'h2a: tiles="...~~..HHH..TT";
      6'h2b: tiles="..~~...TT..TTT";
      default: tiles={14{"T"}};
    endcase
    symbol=site[3:0]<COLS ? tiles[(13-site[3:0])*8 +: 8] : "T";
  endfunction
  function automatic terrain_t ground(input logic [7:0] s);
    case(s)
      ".": ground=GRASS; "H": ground=HILL; "~": ground=WATER;
      "r","l","u","d": ground=BRIDGE; "R","L","U","D": ground=ROAD;
      "X": ground=BASE; default: ground=FOREST;
    endcase
  endfunction
  function automatic logic [7:0] neighbor(input logic [7:0] site,s);
    case(s)
      "R","r": neighbor=site+1; "L","l": neighbor=site-1;
      "U","u": neighbor=site-16; "D","d": neighbor=site+16;
      default: neighbor=site;
    endcase
  endfunction
  function automatic logic [4:0] distance_tiles(input logic [7:0] a,b);
    logic [3:0] dx,dy;
    dx=a[3:0]>b[3:0]?a[3:0]-b[3:0]:b[3:0]-a[3:0];
    dy=a[7:4]>b[7:4]?a[7:4]-b[7:4]:b[7:4]-a[7:4];
    distance_tiles={1'b0,dx}+{1'b0,dy};
  endfunction
  function automatic logic legal(input unit_t k,input terrain_t t);
    legal=k>=SNIPER ? (t==HILL || t==BRIDGE) : t==GRASS;
  endfunction
  function automatic logic [7:0] build_cost(input unit_t k);
    case(k)
      ARCHER: build_cost=25;
      CANNON: build_cost=45;
      SNIPER: build_cost=65;
      default: build_cost=85;
    endcase
  endfunction
  function automatic logic [7:0] first_upgrade(input unit_t k);
    case(k)
      ARCHER: first_upgrade=20;
      CANNON: first_upgrade=35;
      SNIPER: first_upgrade=50;
      default: first_upgrade=65;
    endcase
  endfunction
  function automatic logic [7:0] base_damage(input unit_t k);
    case(k)
      ARCHER: base_damage=2;
      CANNON: base_damage=5;
      SNIPER: base_damage=8;
      default: base_damage=10;
    endcase
  endfunction
  function automatic logic [7:0] reach(input unit_t k);
    case(k)
      ARCHER: reach=3;
      CANNON: reach=2;
      SNIPER: reach=5;
      default: reach=4;
    endcase
  endfunction
  function automatic logic [7:0] reload_frames(input unit_t k);
    case(k)
      ARCHER: reload_frames=24;
      CANNON: reload_frames=42;
      SNIPER: reload_frames=54;
      default: reload_frames=60;
    endcase
  endfunction
  function automatic logic [7:0] upgrade_cost(input unit_t k,input logic [1:0] tier);
    upgrade_cost=tier==1 ? first_upgrade(k) : tier==2 ? first_upgrade(k)<<1 : 0;
  endfunction
  function automatic logic [5:0] power_at(input unit_t k,input logic [1:0] tier);
    power_at=base_damage(k)*tier;
  endfunction
  function automatic logic [7:0] entrance(input logic [1:0] m);
    entrance=m==0?8'h30:m==1?8'h80:8'h60;
  endfunction
  function automatic logic [7:0] first_cursor(input logic [1:0] m);
    first_cursor=m==0?8'h42:m==1?8'h71:8'h52;
  endfunction
  function automatic logic [11:0] starting_gold(input logic [1:0] m);
    starting_gold=m==0?100:m==1?120:180;
  endfunction
  function automatic logic [2:0] waves_on_map(input logic [1:0] m);
    waves_on_map=3+m;
  endfunction
  function automatic logic [4:0] wave_size(input logic [1:0] m,input logic [2:0] w);
    wave_size=4+2*m+2*w;
  endfunction
  function automatic logic [6:0] spawn_gap(input logic [1:0] m,input logic [2:0] w,input logic [4:0] n);
    spawn_gap=m==2 ? (n[1:0]==3 ? 96-4*w : 8) : 58-8*m-3*w;
  endfunction
  localparam logic [1:0] RAIDER=0,RUNNER=1,GUARD=2;
  function automatic logic [1:0] spawn_kind(input logic [4:0] n,input logic [1:0] m,input logic [2:0] w);
    spawn_kind=n[1:0]==1 ? RUNNER : n[1:0]==3 && (m!=0 || w>1) ? GUARD : RAIDER;
  endfunction
  function automatic logic [6:0] starting_hp(input logic [1:0] k,m,input logic [2:0] w);
    starting_hp=6+5*m+3*w+(k==RUNNER ? -2 : k==GUARD ? 8+w : 0);
  endfunction
  function automatic logic [2:0] stride(input logic [1:0] k,m);
    stride=k==RUNNER ? (m==2?4:3) : k==GUARD ? (m==0?1:2) : (m==2?3:2);
  endfunction
  function automatic logic [3:0] bounty(input logic [1:0] k);
    bounty=k==RUNNER?7:k==GUARD?12:8;
  endfunction
endpackage
