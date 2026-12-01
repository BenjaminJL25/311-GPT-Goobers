// 40 characters, 16x16 pixels each (2x font scale). Text is left aligned.
module text_line(input wire [9:0] x, input wire [319:0] text, input wire [3:0] row,output wire lit);
 wire [5:0] col=x[9:4];
 wire [7:0] ch=(col<40)?text[(39-col)*8+:8]:8'd32;
 font8 font(.ch(ch),.gx(x[3:1]),.gy(row[3:1]),.lit(lit));
endmodule
