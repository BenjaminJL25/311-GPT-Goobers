// Run from Verity: fixed maze, BFS next-hop ROM, animated smiley pursuer.
module game_maze(input wire clk,rst,tick,go,input wire [17:0] held,press,
 input wire [9:0] x,y,output reg [15:0] award,metric,output reg [1:0] phase,output reg [11:0] rgb);
 localparam [143:0] WALL=144'hffffc001d77dd101ddddc441f77fc101ffff;
 reg [7:0] pc,ec,oldp,olde;reg [3:0] pf,ef;reg [4:0] coins;reg [2:0] lives;reg [7:0] anim,grace;
 wire [1:0] route;maze_routes nav(.clk(clk),.target(pc),.source(ec),.direction(route));
 function [7:0] next_cell(input [7:0] c,input [1:0] d);reg [7:0] n;begin
  case(d) 0:n=c-16;1:n=c+16;2:n=c-1;default:n=c+1;endcase
  if(n<144 && !WALL[n]) next_cell=n;else next_cell=c;
 end endfunction
 function [7:0] coin_pos(input integer i);begin case(i) 0:coin_pos=19;1:coin_pos=27;2:coin_pos=83;3:coin_pos=117;4:coin_pos=109; default:coin_pos=0;endcase end endfunction
 reg [7:0] pn,en;reg [4:0] pickups;integer i,earned;
 always @* begin
  pn=pc;en=ec;pickups=0;earned=0;
  if(pf==7) begin
   if(held[0]||held[7]) pn=next_cell(pc,0);
   else if(held[1]||held[8]) pn=next_cell(pc,1);
   else if(held[2]||held[9]) pn=next_cell(pc,2);
   else if(held[3]||held[10]) pn=next_cell(pc,3);
  end
  if(ef==15&&grace==0) en=next_cell(ec,route);
  for(i=0;i<5;i=i+1) if(!coins[i]&&pn==coin_pos(i)) begin pickups[i]=1;earned=earned+1;end
 end
 always @(posedge clk) begin
  award<=0;
  if(rst) begin phase<=0;pc<=17;oldp<=17;ec<=125;olde<=125;pf<=0;ef<=0;coins<=0;lives<=3;anim<=0;grace<=90;metric<=0;end
  else if(go&&phase!=1) begin phase<=1;pc<=17;oldp<=17;ec<=125;olde<=125;pf<=0;ef<=0;coins<=0;lives<=3;grace<=90;metric<=0;end
  else if(tick&&phase==1) begin
   anim<=anim+1'b1;pf<=pf==7?0:pf+1'b1;ef<=ef+1'b1;
   if(grace!=0) grace<=grace-1'b1;
   if(pf==7) begin oldp<=pc;pc<=pn;end
   if(ef==15) begin olde<=ec;ec<=en;end
   if(grace==0&&(pn==en||(pn==ec&&en==pc))) begin
    if(lives==1) begin phase<=3;lives<=0;end
    else begin lives<=lives-1'b1;pc<=17;oldp<=17;ec<=125;olde<=125;pf<=0;ef<=0;grace<=120;end
   end else begin
    if(earned!=0) begin coins<=coins|pickups;metric<=metric+earned;award<=earned*20;end
    if((coins|pickups)==5'b11111 && pn==29) begin phase<=2;award<=150+earned*20;end
   end
  end
 end
 function integer ab(input integer n);begin ab=n<0?-n:n;end endfunction
 integer cx,cy,ex,ey,dx,dy,k,tile,tx,ty,opx,opy,oex,oey,ptx,pty,etx,ety;
 always @* begin
  opx=oldp[3:0]*32+80;opy=oldp[7:4]*32+144;
  oex=olde[3:0]*32+80;oey=olde[7:4]*32+144;
  ptx=pc[3:0]*32+80;pty=pc[7:4]*32+144;etx=ec[3:0]*32+80;ety=ec[7:4]*32+144;
  cx=ptx>opx?opx+pf*4:ptx<opx?opx-pf*4:opx;cy=pty>opy?opy+pf*4:pty<opy?opy-pf*4:opy;
  ex=etx>oex?oex+ef*2:etx<oex?oex-ef*2:oex;ey=ety>oey?oey+ef*2:ety<oey?oey-ef*2:oey;
  rgb=12'h112;tile=0;tx=0;ty=0;
  if(x>=64&&x<544&&y>=128&&y<416) begin
   tile=((y>>5)-4)*16+(x>>5)-2;
   if(WALL[tile]) begin rgb=12'h456;if(x[4:0]<3||y[4:0]<3) rgb=12'h789;else if(x[4:0]>28||y[4:0]>28) rgb=12'h234;end
   else rgb=(x[4]^y[4])?12'h123:12'h134;
   if(tile==29&&coins==31) rgb=(x[4]^y[4])?12'h2a7:12'h1c6;
  end
  for(k=0;k<5;k=k+1) begin
   tx=(coin_pos(k)&15)*32+80;ty=(coin_pos(k)>>4)*32+144;
   if(!coins[k]&&ab($signed({1'b0,x})-tx)+ab($signed({1'b0,y})-ty)<9) rgb=anim[3]?12'hff8:12'hfc3;
  end
  dx=$signed({1'b0,x})-cx;dy=$signed({1'b0,y})-cy;
  if(ab(dx)+ab(dy)<15) rgb=12'h3cf;
  if(ab(dx)<5&&ab(dy)<5) rgb=12'hfff;
  dx=$signed({1'b0,x})-ex;dy=$signed({1'b0,y})-ey;
  if(ab(dx)<13&&ab(dy)<13&&ab(dx)+ab(dy)<21) begin
   rgb=12'hfd3;if((dx==-5||dx==5)&&dy>=-6&&dy<=-2) rgb=12'h322;
   if((ab(dx)<8&&dy==6)||(ab(dx)==7&&dy>=2&&dy<=5)) rgb=12'h322;
  end
  if(x>=565&&x<620&&y>=145&&y<145+lives*24&&y[2:0]<5) rgb=12'hf57;
  if(x>=565&&x<620&&y>=255&&y<255+metric*18&&y[2:0]<5) rgb=12'hfd4;
 end
endmodule
