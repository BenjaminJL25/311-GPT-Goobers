`timescale 1ns/1ps
module tb_gameplay;
 reg clk=0,rst=1,tick=0,go=0;reg [17:0] held=0,press=0;reg [7:0] ascii=0;reg av=0;
 always #5 clk=~clk;
 wire [15:0] da,dm,fa,fm,ta,tm,ma,mm,ea,em,ca,cm;
 wire [1:0] dp,fp,tp,mp,ep,cp;
 wire [11:0] dr,fr,tr,mr,er,cr;
 game_dodge d(.clk(clk),.rst(rst),.tick(tick),.go(go),.held(held),.press(press),.x(10'd320),.y(10'd270),.award(da),.metric(dm),.phase(dp),.rgb(dr));
 game_flappy f(.clk(clk),.rst(rst),.tick(tick),.go(go),.held(held),.press(press),.x(10'd128),.y(10'd250),.award(fa),.metric(fm),.phase(fp),.rgb(fr));
 game_tower t(.clk(clk),.rst(rst),.tick(tick),.go(go),.held(held),.press(press),.ascii(ascii),.ascii_valid(av),.x(10'd92),.y(10'd225),.award(ta),.metric(tm),.phase(tp),.rgb(tr));
 game_maze m(.clk(clk),.rst(rst),.tick(tick),.go(go),.held(held),.press(press),.x(10'd112),.y(10'd176),.award(ma),.metric(mm),.phase(mp),.rgb(mr));
 game_elements e(.clk(clk),.rst(rst),.tick(tick),.go(go),.p1_left(held[9]),.p1_right(held[10]),.p1_jump(press[7]),.p2_left(held[2]),.p2_right(held[3]),.p2_jump(press[0]),.x(10'd42),.y(10'd388),.award(ea),.metric(em),.phase(ep),.rgb(er));
 game_chat c(.clk(clk),.rst(rst),.tick(tick),.ascii(ascii),.ascii_valid(av),.tx_busy(1'b0),.rx_data(8'd0),.rx_valid(1'b0),.tx_valid(),.tx_data(),.x(10'd16),.y(10'd350),.award(ca),.metric(cm),.phase(cp),.rgb(cr));
 task frame;begin @(negedge clk);tick=1;@(negedge clk);tick=0;end endtask
 task char_in(input [7:0] b);begin @(negedge clk);ascii=b;av=1;@(negedge clk);av=0;end endtask
 initial begin
  repeat(5) @(negedge clk);rst=0;go=1;@(negedge clk);go=0;
  if(dp!==1||fp!==1||tp!==1||mp!==1||ep!==1)$fatal(1,"start failed");
  held[10]=1;frame;held=0;if(d.px<=320||e.ax<=42)$fatal(1,"movement failed");
  @(negedge clk);press[7]=1;@(negedge clk);press=0;frame;if(e.ay>=380||f.v>=0)$fatal(1,"jump/flap failed");
  char_in(8'd98);if(t.level[0]!==1||t.money!==80)$fatal(1,"tower build failed");
  char_in(8'd117);if(t.level[0]!==2||t.money!==45)$fatal(1,"upgrade failed");
  @(negedge clk);press[12]=1;@(negedge clk);press=0;frame;if(!t.wave_running||t.hp[0]==0)$fatal(1,"wave spawn failed");
  held[3]=1;repeat(8) frame;held=0;if(m.pc==17)$fatal(1,"maze move failed");
  // Directed state injection tests the event and award path, not full gameplay.
  @(negedge clk);f.pipe_x[0]=60;f.gap[0]=250;f.passed=0;f.by=4000;f.v=0;frame;
  if(fa!==10||fm!==1)$fatal(1,"pipe scoring failed");
  // Chat: clear input accumulated during tower testing, then submit FPGA keyword.
  char_in(8);char_in(8);char_in(102);char_in(112);char_in(103);char_in(97);char_in(13);repeat(15) @(negedge clk);
  if(cm!==1||c.state!==0||c.reply!==c.FPGA_TEXT)$fatal(1,"chat classifier failed");
  $display("PASS directed gameplay tests");$finish;
 end
endmodule
