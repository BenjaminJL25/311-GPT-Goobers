`timescale 1ns/1ps
// Generated input-driven maze playthrough.
module tb_maze_playthrough;
reg clk=0,rst=1,tick=0,go=0;reg [17:0] held=0;
wire [15:0] award,metric;wire [1:0] phase;wire [11:0] rgb;
always #5 clk=~clk;
game_maze m(clk,rst,tick,go,held,18'd0,10'd320,10'd270,award,metric,phase,rgb);
integer total=0;
always @(negedge clk) total=total+award;
task step(input integer dir);begin
 held=18'd1<<dir;repeat(4) @(negedge clk);tick=1;@(negedge clk);tick=0;repeat(4) @(negedge clk);
 if(phase==3) $fatal(1,"maze playthrough lost");
 if(m.camx<0||m.camx>352||m.camy<0||m.camy>240) $fatal(1,"camera bounds");
end endtask
initial begin
repeat(4) @(negedge clk);rst=0;go=1;@(negedge clk);go=0;
repeat(32) step(1);
repeat(32) step(3);
repeat(32) step(0);
repeat(48) step(3);
repeat(16) step(1);
repeat(16) step(3);
repeat(48) step(1);
repeat(32) step(2);
repeat(16) step(1);
repeat(16) step(2);
repeat(16) step(1);
repeat(16) step(2);
repeat(16) step(1);
repeat(16) step(2);
repeat(16) step(3);
repeat(16) step(0);
repeat(16) step(3);
repeat(16) step(0);
repeat(8) step(3);
repeat(32) step(1);
repeat(32) step(3);
repeat(16) step(0);
repeat(32) step(3);
repeat(48) step(1);
repeat(32) step(3);
repeat(32) step(1);
repeat(64) step(3);
repeat(16) step(1);
repeat(64) step(3);
repeat(112) step(0);
if(phase!==2||metric!==5||total!==250) $fatal(1,"maze win or scoring failed");
$display("PASS maze playthrough");$finish;
end
endmodule
