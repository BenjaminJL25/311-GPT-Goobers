// 40 characters, 16x16 pixels each (2x font scale). Text is left aligned.
module text_line(input wire [9:0] x, input wire [319:0] text, input wire [3:0] row,output wire lit);
 wire [5:0] col=x[9:4];
 // Wire the bytes in screen order so the column directly selects a glyph.
 wire [7:0] characters [0:39];
 genvar i;
 generate for(i=0;i<40;i=i+1) begin: column
  assign characters[i]=text[(39-i)*8+:8];
 end endgenerate
 wire [7:0] ch=(col<40)?characters[col]:8'd32;
 font8 font(.ch(ch),.gx(x[3:1]),.gy(row[3:1]),.lit(lit));
endmodule
