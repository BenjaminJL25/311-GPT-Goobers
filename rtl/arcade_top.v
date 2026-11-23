// Pixel Arcade V5 | Nexys 4 DDR Artix-7 | six modular games.
// SW[2:0] selects a game. PS/2 keyboard via the USB-A HOST socket.
module arcade_top(
 input wire CLK100MHZ, input wire [2:0] SW, input wire BTNC,
 input wire PS2_CLK,PS2_DATA,
 output wire [3:0] VGA_R,VGA_G,VGA_B,
 output wire VGA_HS,VGA_VS,
 output wire [7:0] LED
);
 reg [4:0] boot=0;
 always @(posedge CLK100MHZ) if(!boot[4]) boot<=boot+1'b1;
 wire global_rst=BTNC || !boot[4];
 reg [2:0] sw_meta=0,sw_sync=0;
 always @(posedge CLK100MHZ) begin sw_meta<=SW;sw_sync<=sw_meta;end
 wire [2:0] selection=sw_sync;
 wire [17:0] held,press;
 wire kb_received;
 ps2_keyboard kb(.clk(CLK100MHZ),.rst(global_rst),
  .ps2_clk(PS2_CLK),.ps2_data(PS2_DATA),
  .held(held),.press(press),.received(kb_received));
 wire [9:0] pixel_x,pixel_y;
 wire visible,tick60,tick30;
 vga_timing vga(.clk(CLK100MHZ),.rst(global_rst),
  .x(pixel_x),.y(pixel_y),.visible(visible),
  .hs(VGA_HS),.vs(VGA_VS),.tick60(tick60),.tick30(tick30));
 reg [15:0] rng=16'hacd5;
 always @(posedge CLK100MHZ)
  if(global_rst) rng<=16'hacd5;
  else if(tick60) rng<={rng[14:0],rng[15]^rng[13]^rng[12]^rng[10]};
 reg paused=0;
 reg [2:0] last_sel=0;
 always @(posedge CLK100MHZ) begin
  if(global_rst) begin paused<=0;last_sel<=0;end
  else begin
   last_sel<=selection;
   if(selection!=last_sel || press[6] || press[15]) paused<=0;
   else if(press[11]) paused<=~paused;
  end
 end
 wire reset_game=global_rst || press[6] || press[15];
 wire frame_step=tick60 && !paused;
 wire go=(press[4]||press[5]) && !paused;
 wire up=(press[0]||press[7]) && !paused;
 wire down=(press[1]||press[8]) && !paused;
 wire left=(press[2]||press[9]) && !paused;
 wire right=(press[3]||press[10]) && !paused;
 wire cash=(press[1]||press[8]||press[12]) && !paused;
 wire [5:0] debit;
 wire [15:0] pay0,pay1,pay2,pay3,pay4,pay5;
 wire [1:0] phase0,phase1,phase2,phase3,phase4,phase5;
 wire [15:0] metric0,metric1,metric2,metric3,metric4,metric5;
 wire [11:0] rgb0,rgb1,rgb2,rgb3,rgb4,rgb5;
 reg [15:0] wallet=200;
 wire can_bet=(wallet>=10);
 game_crash g0(.clk(CLK100MHZ),.rst(reset_game || selection!=0),
  .tick(frame_step),.go(go),.cash(cash),.rng(rng),.can_bet(can_bet),
  .x(pixel_x),.y(pixel_y),.debit(debit[0]),.award(pay0),
  .phase(phase0),.metric(metric0),.rgb(rgb0));
 game_plinko g1(.clk(CLK100MHZ),.rst(reset_game || selection!=1),
  .tick(frame_step),.go(go),.rng(rng),.can_bet(can_bet),
  .x(pixel_x),.y(pixel_y),.debit(debit[1]),.award(pay1),
  .phase(phase1),.metric(metric1),.rgb(rgb1));
 game_crossy g2(.clk(CLK100MHZ),.rst(reset_game || selection!=2),
  .tick(frame_step),.go(go),.up(up),.down(down),.left(left),.right(right),
  .can_bet(can_bet),.x(pixel_x),.y(pixel_y),.debit(debit[2]),
  .award(pay2),.phase(phase2),.metric(metric2),.rgb(rgb2));
 game_slots g3(.clk(CLK100MHZ),.rst(reset_game || selection!=3),
  .tick(frame_step),.go(go),.rng(rng),.can_bet(can_bet),
  .x(pixel_x),.y(pixel_y),.debit(debit[3]),.award(pay3),
  .phase(phase3),.metric(metric3),.rgb(rgb3));
 game_snake g4(.clk(CLK100MHZ),.rst(reset_game || selection!=4),
  .tick(frame_step),.go(go),.up(up),.down(down),.left(left),.right(right),
  .rng(rng),.x(pixel_x),.y(pixel_y),.debit(debit[4]),
  .award(pay4),.phase(phase4),.metric(metric4),.rgb(rgb4));
 game_pong g5(.clk(CLK100MHZ),.rst(reset_game || selection!=5),
   .tick(frame_step),.go(go),.up(held[7]&&!paused),
  .down(held[8]&&!paused),.p2up(held[0]&&!paused),
  .p2down(held[1]&&!paused),.toggle(press[17]&&!paused),
  .x(pixel_x),.y(pixel_y),.debit(debit[5]),.award(pay5),
  .phase(phase5),.metric(metric5),.rgb(rgb5));
 reg [15:0] active_pay,active_metric;
 reg active_debit;
 reg [1:0] active_phase;
 reg [11:0] game_rgb;
 always @* begin
  active_pay=0;active_metric=0;active_debit=0;active_phase=0;game_rgb=12'h112;
  case(selection)
   0: begin active_pay=pay0;active_metric=metric0;active_debit=debit[0];active_phase=phase0;game_rgb=rgb0;end
   1: begin active_pay=pay1;active_metric=metric1;active_debit=debit[1];active_phase=phase1;game_rgb=rgb1;end
   2: begin active_pay=pay2;active_metric=metric2;active_debit=debit[2];active_phase=phase2;game_rgb=rgb2;end
   3: begin active_pay=pay3;active_metric=metric3;active_debit=debit[3];active_phase=phase3;game_rgb=rgb3;end
   4: begin active_pay=pay4;active_metric=metric4;active_debit=debit[4];active_phase=phase4;game_rgb=rgb4;end
   5: begin active_pay=pay5;active_metric=metric5;active_debit=debit[5];active_phase=phase5;game_rgb=rgb5;end
  endcase
 end
 // Debit/award pulses are a one-100MHz-cycle transaction per round.
 // The saturating case protects against fake-credit wraparound.
 wire [16:0] next_balance={1'b0,wallet} - (active_debit?17'd10:17'd0) + {1'b0,active_pay};
 always @(posedge CLK100MHZ) begin
  if(global_rst) wallet<=200;
  else if(active_debit||active_pay!=0) begin
   if(next_balance[16] || next_balance>17'd65535) wallet<=16'd65535;
   else wallet<=next_balance[15:0];
  end
 end
 wire [19:0] wallet_bcd,metric_bcd;
 binary_bcd cv0(.binary(wallet),.bcd(wallet_bcd));
 binary_bcd cv1(.binary(active_metric),.bcd(metric_bcd));
 wire ui_pixel;
 wire [11:0] ui_color;
 ui_text ui(.x(pixel_x),.y(pixel_y),.game(selection),
  .phase(active_phase),.paused(paused),.wallet(wallet_bcd),
  .metric(metric_bcd),.pixel(ui_pixel),.color(ui_color));
 reg [11:0] base_rgb;
 always @* begin
  base_rgb=game_rgb;
  if(pixel_y<104) begin
   base_rgb=(pixel_y<6)?12'h3ee:(pixel_y<54)?12'h112:12'h123;
   if(pixel_y>=92 && pixel_y<96) base_rgb=12'h27a;
   if(pixel_x>480 && pixel_y>57 && pixel_y<88) base_rgb=12'h134;
  end else if(pixel_y>=434) begin
   base_rgb=(pixel_y<438)?12'h27a:12'h112;
  end
  if(selection>5 && pixel_y>=104 && pixel_y<434)
   base_rgb=(pixel_x[5]^pixel_y[5])?12'h112:12'h123;
  if(paused && pixel_y>=206 && pixel_y<270 && pixel_x>110 && pixel_x<530)
   base_rgb=(pixel_y[4])?12'h234:12'h123;
 end
 wire [11:0] out_rgb=!visible ?12'h000:(ui_pixel?ui_color:base_rgb);
 assign {VGA_R,VGA_G,VGA_B}=out_rgb;
 reg [21:0] activity=0;
 always @(posedge CLK100MHZ) begin
  if(global_rst) activity<=0;
  else if(kb_received) activity<=22'd3000000;
  else if(activity!=0) activity<=activity-1'b1;
 end
 assign LED={paused,(activity!=0),active_phase,selection,can_bet};
endmodule
