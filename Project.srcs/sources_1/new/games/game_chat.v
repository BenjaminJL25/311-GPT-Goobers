// Arcade Chat. Offline intent-based responses + optional real PC LLM over UART.
module game_chat(input wire clk,rst,tick,input wire [7:0] ascii,input wire ascii_valid,
 input wire tx_busy,input wire [7:0] rx_data,input wire rx_valid,
 output wire tx_valid,output reg [7:0] tx_data,
 input wire [9:0] x,y, output reg [15:0] award,metric,output reg [1:0] phase,output reg [11:0] rgb);
 localparam [959:0] HELLO_TEXT="Hello! I am the local arcade assistant. Ask about FPGA, games, controls, or a   joke. F1 enables PC LLM mode.           ";
 localparam [959:0] FPGA_TEXT="An FPGA runs parallel digital logic.    This arcade uses Verilog, VGA and a PS/2keyboard.                               ";
 localparam [959:0] GAME_TEXT="SW3-SW0 select 0-8. Space starts games.   Mode 8 is Morse Lab. Points carry over.                                       ";
 localparam [959:0] JOKE_TEXT="Why did the flip-flop go to therapy? It had trouble committing to a stable      state.                                  ";
 localparam [959:0] WHO_TEXT="I am a rule-based FPGA chatbot, not an  LLM. Press F1 for a real model on a PC.                                         ";
 localparam [959:0] OTHER_TEXT="Try hello, FPGA, game, score or joke. F1enables the optional PC language model.                                         ";
 localparam [959:0] TIMEOUT_TEXT="No PC response received. Check the USB  serial bridge and local model. F1       returns to offline mode.                ";
 localparam [959:0] EMPTY_TEXT="Type a message and press Enter.                                                                                         ";
 localparam [959:0] WAIT_TEXT="Waiting for the PC language model...                                                                                    ";
 localparam IDLE=0,SCAN=1,RESPOND=2,SEND=3,WAIT_RX=4;
 reg [2:0] state;
 reg pc_mode;reg [5:0] length,index;reg [6:0] recv_count;
 reg [319:0] prompt,last_prompt;reg [959:0] reply;
 reg [31:0] window;reg [4:0] flags;
 reg [11:0] timeout;reg [7:0] anim;
 wire [7:0] scan_char=last_prompt[((6'd39-index)*9'd8)+:8];
 wire [31:0] next_window={window[23:0],scan_char};
 assign tx_valid=(state==SEND)&&!tx_busy;
 always @* begin
  tx_data=10;
  if(index==0) tx_data=8'd64;
  else if(index<=length) tx_data=last_prompt[((6'd40-index)*9'd8)+:8];
 end
 always @(posedge clk) begin
  award<=0;
  if(rst) begin phase<=1;metric<=0;state<=IDLE;pc_mode<=0;length<=0;index<=0;recv_count<=0;prompt<={40{8'd32}};last_prompt<={40{8'd32}};window<=0;flags<=0;timeout<=0;anim<=0;
   reply<=HELLO_TEXT;
  end else begin
   if(tick) anim<=anim+1'b1;
   case(state)
    IDLE: if(ascii_valid) begin
     if(ascii==8'h81) pc_mode<=!pc_mode;
     else if(ascii==8) begin if(length!=0) begin prompt[((6'd40-length)*9'd8)+:8]<=8'd32;length<=length-1'b1;end end
     else if(ascii==13) begin
      if(length!=0) begin last_prompt<=prompt;index<=0;window<=0;flags<=0;state<=pc_mode?SEND:SCAN;timeout<=0;recv_count<=0;reply<=pc_mode?WAIT_TEXT:{120{8'd32}};end
      else reply<=EMPTY_TEXT;
     end else if(ascii>=32&&ascii<=126&&length<38) begin prompt[((6'd39-length)*9'd8)+:8]<=ascii;length<=length+1'b1;end
    end
    SCAN: begin
     window<=next_window;
     if(next_window[23:0]=="hey"||next_window=="hell"||next_window[15:0]==                   "hi") flags[0]<=1;
     if(next_window=="fpga"||next_window=="veri") flags[1]<=1;
     if(next_window=="game"||next_window=="scor"||next_window=="help"||next_window=="play") flags[2]<=1;
     if(next_window=="joke") flags[3]<=1;
     if(next_window[23:0]=="who"||next_window[23:0]==                   "llm") flags[4]<=1;
     if(index+1>=length) state<=RESPOND;else index<=index+1'b1;
    end
    RESPOND: begin
     if(flags[1]) reply<=FPGA_TEXT;else if(flags[2]) reply<=GAME_TEXT;else if(flags[3]) reply<=JOKE_TEXT;else if(flags[4]) reply<=WHO_TEXT;else if(flags[0]) reply<=HELLO_TEXT;else reply<=OTHER_TEXT;
     state<=IDLE;length<=0;prompt<={40{8'd32}};metric<=metric+1'b1;if(metric==0) award<=5;
    end
    SEND: if(tx_valid) begin if(index==length+1) begin state<=WAIT_RX;timeout<=0;recv_count<=0;reply<={120{8'd32}};end else index<=index+1'b1;end
    WAIT_RX: begin
     if(tick) timeout<=timeout+1'b1;
     if(rx_valid) begin
      if(rx_data==10) begin state<=IDLE;prompt<={40{8'd32}};length<=0;metric<=metric+1'b1;if(metric==0) award<=5;end
      else if(rx_data>=32&&rx_data<=126&&recv_count<120) begin reply[((7'd119-recv_count)*10'd8)+:8]<=rx_data;recv_count<=recv_count+1'b1;end
     end else if(timeout==3600) begin state<=IDLE;prompt<={40{8'd32}};length<=0;reply<=TIMEOUT_TEXT;end
    end
    default: state<=IDLE;
   endcase
  end
 end
 reg [319:0] row_text;wire lit;
 text_line_pipe line(.clk(clk),.x(x),.text(row_text),.row(y[3:0]),.lit(lit));
 always @* begin
  row_text={40{8'd32}};
  case(y[8:4])
   8: row_text=pc_mode?"PC LLM / F1: OFFLINE                    ":"LOCAL CHAT / F1: PC LLM                 ";
   10: row_text="YOU (LAST MESSAGE)                      ";
   11: row_text=last_prompt;
   13: row_text="ARCADE ASSISTANT                        ";
   14: row_text=reply[959:640];
   15: row_text=reply[639:320];
   16: row_text=reply[319:0];
   20: row_text="TYPE A MESSAGE / ENTER TO SEND          ";
   22: row_text=prompt;
   24: row_text=state==WAIT_RX?"WAITING FOR PC...                       ":"BACKSPACE EDITS / ESC CLEARS            ";
   default: row_text={40{8'd32}};
  endcase
  if(y[8:4]==22&&length<38&&anim[4]&&state==IDLE) row_text[((6'd39-length)*9'd8)+:8]=8'd95;
 end
 reg [11:0] base,base1=0,base2=0;
 reg response1=0,response2=0;
 always @* begin
  base=12'h112;
  if(y>=128&&y<144) base=12'h246;
  if(y>=160&&y<194) base=12'h234;
  if(y>=208&&y<274) base=12'h135;
  if(y>=320&&y<336) base=12'h235;
  if(y>=350&&y<370) base=12'h245;
 end
 always @(posedge clk) begin base1<=base;base2<=base1;response1<=y>=208&&y<274;response2<=response1;end
 always @* rgb=lit?(response2?12'h9ef:12'hfff):base2;
endmodule
