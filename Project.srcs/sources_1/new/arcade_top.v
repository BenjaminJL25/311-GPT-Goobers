// Pixel Arcade V7: no gambling, eight games and Morse Lab, shared saturating score.
module arcade_top(input wire CLK100MHZ,input wire [3:0] SW,input wire BTNC,BTNL,BTNR,BTNU,
 input wire PS2_CLK,PS2_DATA,input wire UART_RX,output wire UART_TX,
 output wire [3:0] VGA_R,VGA_G,VGA_B,output wire VGA_HS,VGA_VS,output wire [7:0] LED);
 reg [4:0] boot=0;always @(posedge CLK100MHZ) if(!boot[4]) boot<=boot+1'b1;
 (* ASYNC_REG = "TRUE" *) reg [1:0] reset_sync=2'b11;
 always @(posedge CLK100MHZ) reset_sync<={reset_sync[0],BTNC};
 wire reset=reset_sync[1]||!boot[4];
 (* ASYNC_REG = "TRUE" *) reg [3:0] sw_meta=0,sw_sync=0;
 reg [3:0] selection=0;
 (* ASYNC_REG = "TRUE" *) reg [2:0] buttons_meta=0,buttons=0;
 reg [2:0] buttons_prev=0;
 always @(posedge CLK100MHZ) begin sw_meta<=SW;sw_sync<=sw_meta;buttons_meta<={BTNU,BTNR,BTNL};buttons<=buttons_meta;buttons_prev<=buttons;end
 wire [17:0] held,press;wire received,ascii_valid;wire [7:0] ascii;
 ps2_keyboard kb(.clk(CLK100MHZ),.rst(reset),.ps2_clk(PS2_CLK),.ps2_data(PS2_DATA),.held(held),.press(press),.received(received),.ascii(ascii),.ascii_valid(ascii_valid));
 wire [9:0] x,y;wire visible,tick60,tick30,tower_tick,hs_raw,vs_raw;
 vga_timing timing(.clk(CLK100MHZ),.rst(reset),.x(x),.y(y),.visible(visible),.hs(hs_raw),.vs(vs_raw),.tick60(tick60),.tick30(tick30),.frame_tick(tower_tick));
 // Select only during vertical blanking: never change the RGB/sync path mid-scan.
 always @(posedge CLK100MHZ) begin
  if(reset) selection<=sw_sync;
  else if(tower_tick) selection<=sw_sync;
 end
 reg paused=0;reg [3:0] prev_selection=0;
 always @(posedge CLK100MHZ) begin
  if(reset) begin paused<=0;prev_selection<=0;end
  else begin prev_selection<=selection;
   if(selection!=prev_selection||(selection!=2&&press[15])||(selection!=5&&selection!=8&&press[6])) paused<=0;
   else if(selection!=2&&selection!=5&&selection<8&&press[11]) paused<=!paused;
  end
 end
 wire restart=reset||(selection!=2&&press[15])||(selection!=5&&selection!=8&&press[6]);
 wire tick=tower_tick&&!paused;wire go=(press[4]||press[5])&&!paused;
 reg start_pending=0,restart_pending=0;
 wire gameplay_mode=selection==0||selection==1||selection==3||selection==4||selection==6||selection==7;
 wire frame_go=tower_tick&&gameplay_mode&&sw_sync==selection&&(start_pending||go)&&!paused;
 wire frame_restart=reset||(tower_tick&&gameplay_mode&&(restart_pending||restart));
 always @(posedge CLK100MHZ) begin
  if(reset||tower_tick||!gameplay_mode) begin start_pending<=0;restart_pending<=0;end
  else begin
   if(go)start_pending<=1;
   if(restart)begin restart_pending<=1;start_pending<=0;end
  end
 end
 wire [17:0] game_held=paused?18'd0:held, game_press=paused?18'd0:press;
 wire tx_busy,tx_valid,rx_valid;wire [7:0] tx_data,rx_data;
 uart serial(.clk(CLK100MHZ),.rst(reset||selection!=5||press[15]),.rx(UART_RX),.tx(UART_TX),.tx_valid(tx_valid),.tx_data(tx_data),.tx_busy(tx_busy),.rx_data(rx_data),.rx_valid(rx_valid));
 wire [15:0] award0,metric0;wire [1:0] phase0;wire [11:0] rgb0;
 wire [15:0] award1,metric1;wire [1:0] phase1;wire [11:0] rgb1;
 wire [15:0] award2,metric2;wire [1:0] phase2;wire [11:0] rgb2;
 wire [15:0] award3,metric3;wire [1:0] phase3;wire [11:0] rgb3;
 wire [15:0] award4,metric4;wire [1:0] phase4;wire [11:0] rgb4;
 wire [15:0] award5,metric5;wire [1:0] phase5;wire [11:0] rgb5;
 wire [15:0] award6,metric6;wire [1:0] phase6;wire [11:0] rgb6;
 wire [15:0] award7,metric7,award8,metric8;wire [1:0] phase7,phase8;wire [11:0] rgb7,rgb8;
 game_dash g7(.clk(CLK100MHZ),.rst(frame_restart||selection!=7),.tick(tick),.go(frame_go),.held(game_held),.press(game_press),.x(x),.y(y),.award(award7),.metric(metric7),.phase(phase7),.rgb(rgb7));
 game_morse g8(.clk(CLK100MHZ),.rst(restart||selection!=8),.tick(tick),.held(game_held),.ascii(ascii),.ascii_valid(ascii_valid),.x(x),.y(y),.award(award8),.metric(metric8),.phase(phase8),.rgb(rgb8));
 game_tanks g6(.clk(CLK100MHZ),.rst(frame_restart||selection!=6),.tick(tick),.x(x),.y(y),.award(award6),.metric(metric6),.phase(phase6),.rgb(rgb6),.go(frame_go),.held(game_held),.press(game_press));
 game_dodge g0(.clk(CLK100MHZ),.rst(frame_restart||selection!=0),.tick(tick),.x(x),.y(y),.award(award0),.metric(metric0),.phase(phase0),.rgb(rgb0),.go(frame_go),.held(game_held),.press(game_press));
 game_elements g1(.clk(CLK100MHZ),.rst(frame_restart||selection!=1),.tick(tick),.x(x),.y(y),.award(award1),.metric(metric1),.phase(phase1),.rgb(rgb1),.go(frame_go),.p1_left(game_held[9]),.p1_right(game_held[10]),.p1_jump(game_press[7]),.p2_left(game_held[2]||(buttons[0]&&!paused)),.p2_right(game_held[3]||(buttons[1]&&!paused)),.p2_jump(game_press[0]||(buttons[2]&&!buttons_prev[2]&&!paused)));
 game_tower g2(.clk(CLK100MHZ),.rst(restart||selection!=2),.tick(tower_tick),.x(x),.y(y),.award(award2),.metric(metric2),.phase(phase2),.rgb(rgb2),.go(go),.held(game_held),.press(game_press),.ascii(ascii),.ascii_valid(ascii_valid&&!paused));
 game_flappy g3(.clk(CLK100MHZ),.rst(frame_restart||selection!=3),.tick(tick),.x(x),.y(y),.award(award3),.metric(metric3),.phase(phase3),.rgb(rgb3),.go(frame_go),.held(game_held),.press(game_press));
 game_maze g4(.clk(CLK100MHZ),.rst(frame_restart||selection!=4),.tick(tick),.x(x),.y(y),.award(award4),.metric(metric4),.phase(phase4),.rgb(rgb4),.go(frame_go),.held(game_held),.press(game_press));
 game_chat g5(.clk(CLK100MHZ),.rst(restart||selection!=5),.tick(tick),.x(x),.y(y),.award(award5),.metric(metric5),.phase(phase5),.rgb(rgb5),.ascii(ascii),.ascii_valid(ascii_valid),.tx_busy(tx_busy),.tx_valid(tx_valid),.tx_data(tx_data),.rx_valid(rx_valid),.rx_data(rx_data));
 // Each game emits a one-clock award pulse. Sum all pulses to preserve a reward
 // even if a switch changes on the exact frame of that reward.
 // Two-stage balanced award reduction, retaining simultaneous awards.
 reg [17:0] awards_a=0,awards_b=0,awards_c=0;
 reg [19:0] total_award=0;
 always @(posedge CLK100MHZ) begin
  if(reset) begin awards_a<=0;awards_b<=0;awards_c<=0;total_award<=0;end
  else begin
   awards_a<={2'b0,award0}+{2'b0,award1}+{2'b0,award2};
   awards_b<={2'b0,award3}+{2'b0,award4}+{2'b0,award5};
   awards_c<={2'b0,award6}+{2'b0,award7}+{2'b0,award8};
   total_award<={2'b0,awards_a}+{2'b0,awards_b}+{2'b0,awards_c};
  end
 end
 reg [15:0] points=0;
 wire [19:0] sum={4'b0,points}+total_award;
 always @(posedge CLK100MHZ) if(reset) points<=0;else if(total_award!=0) points<=sum>65535?16'hffff:sum[15:0];
 reg [15:0] metric;reg [1:0] phase;
 always @* begin metric=0;phase=0;case(selection)
 0:begin metric=metric0;phase=phase0;end
 1:begin metric=metric1;phase=phase1;end
 2:begin metric=metric2;phase=phase2;end
 3:begin metric=metric3;phase=phase3;end
 4:begin metric=metric4;phase=phase4;end
 5:begin metric=metric5;phase=phase5;end
 6:begin metric=metric6;phase=phase6;end
 7:begin metric=metric7;phase=phase7;end
 8:begin metric=metric8;phase=phase8;end
 default: begin end
 endcase end
 wire [19:0] score_bcd_live,metric_bcd_live;
 reg [19:0] score_bcd=0,metric_bcd=0;
 reg [1:0] hud_phase=0;reg hud_paused=0;reg [15:0] hud_metric=0;
 binary_bcd_pipe bcd1(.clk(CLK100MHZ),.binary(points),.bcd(score_bcd_live));
 binary_bcd_pipe bcd2(.clk(CLK100MHZ),.binary(metric),.bcd(metric_bcd_live));
 // Freeze decimal text across a visible frame.
 always @(posedge CLK100MHZ) begin
  if(reset) begin score_bcd<=0;metric_bcd<=0;hud_phase<=0;hud_paused<=0;hud_metric<=0;end
  else if(tick60) begin score_bcd<=score_bcd_live;metric_bcd<=metric_bcd_live;hud_phase<=phase;hud_paused<=paused;hud_metric<=metric;end
 end
 reg [319:0] row_text;reg [11:0] color;wire text_lit;
 text_line_pipe hud(.clk(CLK100MHZ),.x(x),.text(row_text),.row(y[3:0]),.lit(text_lit));
 reg [319:0] title,help1,help2;reg [11:0] accent;
 always @* begin
  title="SELECT SW3-SW0: 0000 TO 1000            ";help1="EIGHT GAMES AND MORSE LAB               ";help2="BTNC RESET SCORE / ESC RESTART          ";accent=12'h3ce;
  case(selection)
 0:begin title="01 / RIFT DODGE                         ";help1="WASD / ARROWS MOVE   SPACE / E DASH     ";help2="ENDLESS / SMALL SHOTS / MORE EACH WAVE  ";accent=12'h4df;end
 1:begin title="02 / ELEMENTAL DUO                      ";help1="P1 A D W   P2 ARROWS / BOARD BUTTONS    ";help2="BLUE: WATER / RED: LAVA / BOTH EXIT     ";accent=12'hfa6;end
 2:begin title="03 / RIVERWATCH                         ";help1="1-8 SELECT   B/Z BUILD   U UPGRADE      ";help2="X/ENTER START WAVE / BUILD BETWEEN      ";accent=12'h9e6;end
 3:begin title="04 / SKY HOP                            ";help1="SPACE / UP / W FLAP    ENTER REPLAY     ";help2="PASS PIPES / SPEED INCREASES            ";accent=12'hfd5;end
 4:begin title="05 / RUN FROM VERITY                    ";help1="WASD / ARROWS   COLLECT ALL 5 GEMS      ";help2="GEMS WAKE RED PATROL / GREEN EXIT       ";accent=12'hf68;end
 5:begin title="06 / ARCADE CHAT                        ";help1="TYPE / ENTER SEND / BACKSPACE EDIT      ";help2="F1 LOCAL OR PC LLM   ESC CLEAR          ";accent=12'h5ef;end
 7:begin title="08 / PULSE DASH                         ";help1="SPACE / UP / W JUMP / HOLD TO HOP       ";help2="CLEAR 30 SPIKES / SPEED INCREASES       ";accent=12'h4ef;end
 8:begin title="09 / MORSE LAB                          ";help1="F1 TEXT OR SPACE KEY / ESC CLEAR        ";help2="TYPE + ENTER / OR TAP DOT HOLD DASH     ";accent=12'h8ef;end
 6:begin title="07 / TANK DUEL                          ";help1="W/S DRIVE A/D TURN / ARROWS P2 DRIVE    ";help2="SPACE/ENTER FIRE / 5 SEC / 4 BOUNCES    ";accent=12'hfc5;end
 endcase end
 always @* begin
  row_text={40{8'd32}};color=12'h112;
  if(y<104) begin
   color=(y<5||y>=100)?accent:(y<32)?12'h112:12'h123;
   case(y[8:4])
    1:row_text=title;
    3:row_text={" POINTS ",4'h3,score_bcd[19:16],4'h3,score_bcd[15:12],4'h3,score_bcd[11:8],4'h3,score_bcd[7:4],4'h3,score_bcd[3:0],"   GAME ",4'h3,metric_bcd[19:16],4'h3,metric_bcd[15:12],4'h3,metric_bcd[11:8],4'h3,metric_bcd[7:4],4'h3,metric_bcd[3:0],{14{8'd32}}};
    5:begin
     if(selection==5) row_text="OFFLINE CHAT / OPTIONAL PC MODEL        ";
     else if(selection==8) row_text="MORSE LAB / F1 SWITCH INPUT MODE        ";
     else if(selection==6&&hud_phase==2) begin
      if(hud_metric==1) row_text="BLUE P1 WINS! SPACE / ENTER REMATCH     ";
      else if(hud_metric==2) row_text="ORANGE P2 WINS! SPACE / ENTER REMATCH   ";
      else row_text="DRAW! SPACE / ENTER TO REMATCH          ";
     end
     else if(hud_paused) row_text="PAUSED - PRESS P TO RESUME              ";
     else case(hud_phase)
      0:row_text="PRESS SPACE OR ENTER TO START           ";
      2:row_text="YOU WIN!  SPACE OR ENTER TO REPLAY      ";
      3:row_text="GAME OVER - SPACE OR ENTER TO RETRY     ";
      default:row_text="PLAYING / P PAUSE / R RESTART           ";
     endcase
    end
   endcase
  end else if(y>=432) begin color=(y<436)?accent:12'h112;if(y[8:4]==28) row_text=help1;else if(y[8:4]==29) row_text=help2;end
 end
 // All renderers have a two-clock latency at this boundary. The HUD glyph
 // pipeline, blanking, sync, selection and base colors use the same delay.
 reg [11:0] d3a=0,d3b=0,d4a=0,d4b=0,d6a=0,d7a=0,d7b=0;
 reg [11:0] fallback_a=0,fallback_b=0,hud_a=0,hud_b=0,accent_a=0,accent_b=0;
 reg [1:0] visible_pipe=0,hs_pipe=3,vs_pipe=3,hud_pipe=0,title_pipe=0;
 reg [3:0] sel_a=0,sel_b=0;
 reg [11:0] aligned_rgb;
 always @(posedge CLK100MHZ) begin
  d3a<=rgb3;d3b<=d3a;d4a<=rgb4;d4b<=d4a;
  d6a<=rgb6;d7a<=rgb7;d7b<=d7a;
  fallback_a<=(x[5]^y[5])?12'h123:12'h234;fallback_b<=fallback_a;
  hud_a<=color;hud_b<=hud_a;accent_a<=accent;accent_b<=accent_a;
  visible_pipe<={visible_pipe[0],visible};hs_pipe<={hs_pipe[0],hs_raw};vs_pipe<={vs_pipe[0],vs_raw};
  hud_pipe<={hud_pipe[0],(y<104||y>=432)};
  title_pipe<={title_pipe[0],(y[8:4]==1)};
  sel_a<=selection;sel_b<=sel_a;
 end
 always @* begin
  case(sel_b)
   0:aligned_rgb=rgb0;1:aligned_rgb=rgb1;2:aligned_rgb=rgb2;
   3:aligned_rgb=d3b;4:aligned_rgb=d4b;5:aligned_rgb=rgb5;
   6:aligned_rgb=d6a;7:aligned_rgb=d7b;8:aligned_rgb=rgb8;
   default:aligned_rgb=fallback_b;
  endcase
  // Tower has its own HUD and (per the original top) two internal stages.
  if(sel_b!=2 && hud_pipe[1]) aligned_rgb=text_lit?(title_pipe[1]?accent_b:12'hfff):hud_b;
 end
 reg [11:0] rgb_q=0;reg hs_q=1,vs_q=1;
 always @(posedge CLK100MHZ) begin
  if(reset) begin rgb_q<=0;hs_q<=1;vs_q<=1;end
  else begin rgb_q<=visible_pipe[1]?aligned_rgb:12'h000;hs_q<=hs_pipe[1];vs_q<=vs_pipe[1];end
 end
 assign {VGA_R,VGA_G,VGA_B}=rgb_q;assign VGA_HS=hs_q;assign VGA_VS=vs_q;
 assign LED={paused,received,phase,selection};
endmodule
