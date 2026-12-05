// 40 characters, 16x16 pixels each (2x font scale). Text is left aligned.
module text_line(input wire [9:0] x, input wire [319:0] text, input wire [3:0] row,output wire lit);
 wire [5:0] col=x[9:4];
 wire [5:0] index=6'd39-col;
 wire [7:0] ch=(col<40)?text[{index,3'b000}+:8]:8'd32;
 font8 font(.ch(ch),.gx(x[3:1]),.gy(row[3:1]),.lit(lit));
endmodule

// Two registered stages: character selection, then glyph lookup.
// Coordinates and color overlays must be delayed by exactly two clocks.
module text_line_pipe(input wire clk, input wire [9:0] x,
 input wire [319:0] text,input wire [3:0] row,output reg lit=0);
 wire [5:0] col=x[9:4];
 wire [5:0] index=6'd39-col;
 reg [7:0] ch=8'd32;
 reg [2:0] gx=0,gy=0;
 wire pixel;
 font8 font(.ch(ch),.gx(gx),.gy(gy),.lit(pixel));
 always @(posedge clk) begin
  ch <= col<40 ? text[{index,3'b000}+:8] : 8'd32;
  gx <= x[3:1]; gy <= row[3:1];
  lit <= pixel;
 end
endmodule
