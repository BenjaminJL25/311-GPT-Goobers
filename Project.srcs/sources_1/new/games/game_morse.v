// Morse Lab: F1 toggles text-to-Morse and timed Space-key decoding.
module game_morse(input wire clk,rst,tick,input wire [17:0] held,
 input wire [7:0] ascii,input wire ascii_valid,input wire [9:0] x,y,
 output reg [15:0] award,metric,output reg [1:0] phase,output reg [11:0] rgb);
 function [5:0] encode(input [7:0] ch);begin
  case(ch>=65&&ch<=90?ch+8'd32:ch)
   8'd97: encode=6'd5;
   8'd98: encode=6'd24;
   8'd99: encode=6'd26;
   8'd100: encode=6'd12;
   8'd101: encode=6'd2;
   8'd102: encode=6'd18;
   8'd103: encode=6'd14;
   8'd104: encode=6'd16;
   8'd105: encode=6'd4;
   8'd106: encode=6'd23;
   8'd107: encode=6'd13;
   8'd108: encode=6'd20;
   8'd109: encode=6'd7;
   8'd110: encode=6'd6;
   8'd111: encode=6'd15;
   8'd112: encode=6'd22;
   8'd113: encode=6'd29;
   8'd114: encode=6'd10;
   8'd115: encode=6'd8;
   8'd116: encode=6'd3;
   8'd117: encode=6'd9;
   8'd118: encode=6'd17;
   8'd119: encode=6'd11;
   8'd120: encode=6'd25;
   8'd121: encode=6'd27;
   8'd122: encode=6'd28;
   8'd48: encode=6'd63;
   8'd49: encode=6'd47;
   8'd50: encode=6'd39;
   8'd51: encode=6'd35;
   8'd52: encode=6'd33;
   8'd53: encode=6'd32;
   8'd54: encode=6'd48;
   8'd55: encode=6'd56;
   8'd56: encode=6'd60;
   8'd57: encode=6'd62;
   default:encode=0;
  endcase
 end endfunction
 function [7:0] decode(input [5:0] code);begin
  case(code)
   6'd5: decode=8'd97;
   6'd24: decode=8'd98;
   6'd26: decode=8'd99;
   6'd12: decode=8'd100;
   6'd2: decode=8'd101;
   6'd18: decode=8'd102;
   6'd14: decode=8'd103;
   6'd16: decode=8'd104;
   6'd4: decode=8'd105;
   6'd23: decode=8'd106;
   6'd13: decode=8'd107;
   6'd20: decode=8'd108;
   6'd7: decode=8'd109;
   6'd6: decode=8'd110;
   6'd15: decode=8'd111;
   6'd22: decode=8'd112;
   6'd29: decode=8'd113;
   6'd10: decode=8'd114;
   6'd8: decode=8'd115;
   6'd3: decode=8'd116;
   6'd9: decode=8'd117;
   6'd17: decode=8'd118;
   6'd11: decode=8'd119;
   6'd25: decode=8'd120;
   6'd27: decode=8'd121;
   6'd28: decode=8'd122;
   6'd63: decode=8'd48;
   6'd47: decode=8'd49;
   6'd39: decode=8'd50;
   6'd35: decode=8'd51;
   6'd33: decode=8'd52;
   6'd32: decode=8'd53;
   6'd48: decode=8'd54;
   6'd56: decode=8'd55;
   6'd60: decode=8'd56;
   6'd62: decode=8'd57;
   default:decode=8'd63;
  endcase
 end endfunction
 function [2:0] code_length(input [5:0] code);begin
  if(code[5]) code_length=5;else if(code[4]) code_length=4;
  else if(code[3]) code_length=3;else if(code[2]) code_length=2;
  else if(code[1]) code_length=1;else code_length=0;
 end endfunction
 reg key_mode,busy,down,invalid;
 reg [319:0] input_text,decoded,current;
 reg [959:0] output_text;
 reg [5:0] input_len,decoded_len,node;
 reg [2:0] symbols,bit_index;
 reg [6:0] duration,gap,out_index;
 reg [4:0] input_index;
 wire [7:0] letter=input_text[((6'd39-input_index)*9'd8)+:8];
 wire [5:0] code=encode(letter);
 wire [2:0] count=code_length(code);
 always @(posedge clk) begin
  award<=0;phase<=1;
  if(rst||(ascii_valid&&ascii==8'h81)) begin
   if(rst) key_mode<=0;else key_mode<=!key_mode;
   busy<=0;down<=0;invalid<=0;input_len<=0;decoded_len<=0;
   input_text<={40{8'd32}};decoded<={40{8'd32}};current<={40{8'd32}};output_text<={120{8'd32}};
   node<=1;symbols<=0;duration<=0;gap<=0;metric<=0;input_index<=0;out_index<=0;bit_index<=0;
  end else if(!key_mode) begin
   if(busy) begin
    if(input_index>=input_len||out_index>=120) begin busy<=0;metric<=input_len;end
    else if(letter==32) begin
     output_text[((7'd119-out_index)*10'd8)+:8]<=8'd47;out_index<=out_index+1'b1;input_index<=input_index+1'b1;
    end else if(bit_index<count) begin
     output_text[((7'd119-out_index)*10'd8)+:8]<=code[count-1-bit_index]?8'd45:8'd46;
     out_index<=out_index+1'b1;bit_index<=bit_index+1'b1;
    end else begin
     output_text[((7'd119-out_index)*10'd8)+:8]<=8'd32;out_index<=out_index+1'b1;input_index<=input_index+1'b1;bit_index<=0;
    end
   end else if(ascii_valid) begin
    if(ascii==8&&input_len!=0) begin input_text[((6'd40-input_len)*9'd8)+:8]<=32;input_len<=input_len-1'b1;end
    else if(ascii==13) begin busy<=1;input_index<=0;out_index<=0;bit_index<=0;output_text<={120{8'd32}};end
    else if((encode(ascii)!=0||ascii==32)&&input_len<20) begin input_text[((6'd39-input_len)*9'd8)+:8]<=ascii;input_len<=input_len+1'b1;end
   end
  end else begin
   if(ascii_valid&&ascii==8) begin
    node<=1;symbols<=0;invalid<=0;current<={40{8'd32}};gap<=0;
    if(symbols==0&&decoded_len!=0) begin decoded[((6'd40-decoded_len)*9'd8)+:8]<=32;decoded_len<=decoded_len-1'b1;end
   end else if(tick) begin
    down<=held[4];
    if(held[4]) begin if(duration<127) duration<=duration+1'b1;gap<=0;end
    else if(down) begin
     duration<=0;gap<=0;
     if(symbols<5) begin node<={node[4:0],duration>=12};current[((6'd39-symbols)*9'd8)+:8]<=duration>=12?8'd45:8'd46;symbols<=symbols+1'b1;end
     else invalid<=1;
    end else begin
     if(gap<127) gap<=gap+1'b1;
     if(gap==29&&symbols!=0) begin
      if(decoded_len<40) begin decoded[((6'd39-decoded_len)*9'd8)+:8]<=invalid?8'd63:decode(node);decoded_len<=decoded_len+1'b1;end
      else decoded<={decoded[311:0],invalid?8'd63:decode(node)};
      node<=1;symbols<=0;invalid<=0;current<={40{8'd32}};if(metric!=65535) metric<=metric+1'b1;
     end
     if(gap==69&&decoded_len!=0) begin
      if(decoded_len<40) begin decoded[((6'd39-decoded_len)*9'd8)+:8]<=32;decoded_len<=decoded_len+1'b1;end
      else decoded<={decoded[311:0],8'd32};
     end
    end
   end
  end
 end
 reg [319:0] line;wire lit;
 text_line_pipe display_line(.clk(clk),.x(x),.text(line),.row(y[3:0]),.lit(lit));
 always @* begin
  line={40{8'd32}};
  case(y[8:4])
   8:line=key_mode?"SPACE KEY TO TEXT                       ":"TEXT TO MORSE / A-Z 0-9 / MAX 20 CHARS  ";
   10:line=key_mode?"TAP: DOT / HOLD 0.2 SEC: DASH           ":"TYPE A MESSAGE THEN PRESS ENTER         ";
   12:line=key_mode?current:input_text;
   15:line=key_mode?"DECODED / PAUSE 0.5 SEC BETWEEN LETTERS ":"MORSE OUTPUT / SLASH SEPARATES WORDS    ";
   17:line=key_mode?decoded:output_text[959:640];
   18:if(!key_mode) line=output_text[639:320];
   19:if(!key_mode) line=output_text[319:0];
   23:line=key_mode?"LONG PAUSE ADDS SPACE / INVALID = ?     ":"BACKSPACE EDITS / ENTER TRANSLATES      ";
   25:line="F1 SWITCH DIRECTION / ESC CLEAR         ";
  endcase
 end
 reg key1=0,key2=0;
 always @(posedge clk) begin
  key1<=key_mode&&held[4]&&x>=580&&x<620&&y>=180&&y<212;key2<=key1;
 end
 always @* rgb=key2?12'hfc4:lit?12'h8ef:12'h112;
endmodule
