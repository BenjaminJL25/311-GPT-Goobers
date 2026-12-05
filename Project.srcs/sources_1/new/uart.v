// 100 MHz, 115200 baud, 8-N-1, no hardware flow control.
module uart(input wire clk,rst,rx,input wire tx_valid,input wire [7:0] tx_data,
 output wire tx,output reg tx_busy,output reg [7:0] rx_data,output reg rx_valid);
 localparam integer DIV=868;
 reg [9:0] tx_shift;reg [3:0] tx_bits;reg [9:0] tx_count;
 (* ASYNC_REG = "TRUE" *) reg [1:0] rs=3;reg [9:0] rx_count;reg [3:0] rx_bits;reg [7:0] rx_shift;reg rx_busy;
 assign tx=tx_busy?tx_shift[0]:1'b1;
 always @(posedge clk) begin
  rs<={rs[0],rx};rx_valid<=0;
  if(rst) begin tx_busy<=0;tx_shift<=10'h3ff;tx_bits<=0;tx_count<=0;rx_busy<=0;rx_count<=0;rx_bits<=0;rx_shift<=0;rx_data<=0;end
  else begin
   if(!tx_busy) begin if(tx_valid) begin tx_shift<={1'b1,tx_data,1'b0};tx_busy<=1;tx_bits<=0;tx_count<=DIV-1;end end
   else if(tx_count!=0) tx_count<=tx_count-1'b1;
   else if(tx_bits==9) tx_busy<=0;
   else begin tx_shift<={1'b1,tx_shift[9:1]};tx_bits<=tx_bits+1'b1;tx_count<=DIV-1;end
   if(!rx_busy) begin if(!rs[1]) begin rx_busy<=1;rx_bits<=0;rx_count<=DIV/2-1;end end
   else if(rx_count!=0) rx_count<=rx_count-1'b1;
   else begin
    rx_count<=DIV-1;
    if(rx_bits==0) begin if(rs[1]) rx_busy<=0;else rx_bits<=1;end
    else if(rx_bits<=8) begin rx_shift<={rs[1],rx_shift[7:1]};rx_bits<=rx_bits+1'b1;end
    else begin rx_busy<=0;if(rs[1]) begin rx_data<=rx_shift;rx_valid<=1;end end
   end
  end
 end
endmodule
