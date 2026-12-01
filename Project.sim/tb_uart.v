`timescale 1ns/1ps
module tb_uart;
 reg clk=0,rst=1,send=0;always #5 clk=~clk;
 wire tx,busy,valid;wire [7:0] data;
 uart dut(.clk(clk),.rst(rst),.rx(tx),.tx_valid(send),.tx_data(8'hA5),.tx(tx),.tx_busy(busy),.rx_data(data),.rx_valid(valid));
 initial begin repeat(8) @(negedge clk);rst=0;@(negedge clk);send=1;@(negedge clk);send=0;wait(valid);#1;if(data!==8'hA5)$fatal(1,"UART loopback failed");$display("PASS UART");$finish;end
 initial begin #200000;$fatal(1,"timeout");end
endmodule
