// Snapshot a HUD value, shift one bit per clock, then publish all digits together.
module binary_bcd(input wire clk,rst,input wire [15:0] binary,output reg [19:0] bcd);
 reg [15:0] bits;
 reg [19:0] digits;
 reg [4:0] remaining;
 reg [19:0] adjusted;
 integer i;
 always @* begin
  adjusted=digits;
  for(i=0;i<5;i=i+1)
   if(digits[i*4+:4]>=5)
    adjusted[i*4+:4]=digits[i*4+:4]+4'd3;
 end
 wire [19:0] shifted={adjusted[18:0],bits[15]};
 always @(posedge clk) begin
  if(rst) begin remaining<=0;bcd<=0;digits<=0;bits<=0;end
  else if(remaining==0) begin
   bits<=binary;digits<=0;remaining<=16;
  end else begin
   digits<=shifted;bits<={bits[14:0],1'b0};remaining<=remaining-1'b1;
   if(remaining==1) bcd<=shifted;
  end
 end
endmodule
