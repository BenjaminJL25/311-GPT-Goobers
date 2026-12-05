// Run from Verity: scrolling 31x17 maze, BFS next-hop ROM, animated smiley pursuer.
module game_maze(input wire clk,rst,tick,go,input wire [17:0] held,press,
 input wire [9:0] x,y,output reg [15:0] award,metric,output reg [1:0] phase,output reg [11:0] rgb);
 localparam [543:0] WALL=544'hffffffffc0010101dd5dddddc0401111ddddd555d1114451d5555dddc4450105ddddddd5c1041111ddd5d55dc1014441dd5d5dddd0450405ddddd5d5c1001015ffffffff;
 reg [9:0] pc,ec,oldp,olde;reg [3:0] pf,ef;reg [4:0] coins;reg [2:0] lives;reg [7:0] anim,grace;
 // A slower right-hand-wall patrol wakes after the first pickup.
 reg patrol_active;reg [9:0] fc,oldf;reg [4:0] ff;
 reg [1:0] fd;reg [6:0] patrol_wait;
 reg [9:0] fn;reg [1:0] fdir,right_dir,left_dir;
 function [1:0] clockwise(input [1:0] d);begin
  case(d) 0:clockwise=3;3:clockwise=1;1:clockwise=2;default:clockwise=0;endcase
 end endfunction
 wire [1:0] route;maze_routes nav(.clk(clk),.target(pc),.source(ec),.direction(route));
 function [9:0] next_cell(input [9:0] c,input [1:0] d);reg [9:0] n;begin
  case(d) 0:n=c-32;1:n=c+32;2:n=c-1;default:n=c+1;endcase
  if(n<544 && !WALL[n]) next_cell=n;else next_cell=c;
 end endfunction
 function [9:0] coin_pos(input integer i);begin case(i) 0:coin_pos=39;1:coin_pos=61;2:coin_pos=269;3:coin_pos=483;4:coin_pos=509; default:coin_pos=0;endcase end endfunction
 reg [9:0] pn,en;reg [4:0] pickups;integer i,earned;
 always @* begin
  pn=pc;en=ec;pickups=0;earned=0;
  fn=fc;fdir=fd;right_dir=clockwise(fd);left_dir=clockwise(clockwise(right_dir));
  if(patrol_active&&ff==31&&grace==0&&patrol_wait==0) begin
   if(next_cell(fc,right_dir)!=fc) fdir=right_dir;
   else if(next_cell(fc,fd)!=fc) fdir=fd;
   else if(next_cell(fc,left_dir)!=fc) fdir=left_dir;
   else fdir=clockwise(right_dir);
   fn=next_cell(fc,fdir);
  end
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
  if(rst) begin phase<=0;pc<=33;oldp<=33;ec<=493;olde<=493;pf<=0;ef<=0;coins<=0;lives<=3;anim<=0;grace<=90;metric<=0;patrol_active<=0;fc<=61;oldf<=61;ff<=0;fd<=2;patrol_wait<=0;end
  else if(go&&phase!=1) begin phase<=1;pc<=33;oldp<=33;ec<=493;olde<=493;pf<=0;ef<=0;coins<=0;lives<=3;anim<=0;grace<=90;metric<=0;patrol_active<=0;fc<=61;oldf<=61;ff<=0;fd<=2;patrol_wait<=0;end
  else if(tick&&phase==1) begin
   if(patrol_wait!=0) patrol_wait<=patrol_wait-1'b1;
   if(patrol_active) ff<=ff+1'b1;
   if(ff==31) begin oldf<=fc;fc<=fn;fd<=fdir;end
   anim<=anim+1'b1;pf<=pf==7?0:pf+1'b1;ef<=ef+1'b1;
   if(grace!=0) grace<=grace-1'b1;
   if(pf==7) begin oldp<=pc;pc<=pn;end
   if(ef==15) begin olde<=ec;ec<=en;end
   if(grace==0&&(pn==en||(pn==ec&&en==pc)||(patrol_active&&patrol_wait==0&&(pn==fn||(pn==fc&&fn==pc))))) begin
    if(lives==1) begin phase<=3;lives<=0;end
    else begin lives<=lives-1'b1;pc<=33;oldp<=33;ec<=493;olde<=493;pf<=0;ef<=0;grace<=120;fc<=61;oldf<=61;ff<=0;fd<=2;patrol_wait<=90;end
   end else begin
    if(earned!=0) begin
     if(!patrol_active) begin patrol_active<=1;patrol_wait<=90;ff<=0;end
     coins<=coins|pickups;metric<=metric+earned;award<=earned*20;end
    if((coins|pickups)==5'b11111 && pn==61) begin phase<=2;award<=150+earned*20;end
   end
  end
 end
 function [12:0] ab(input signed [12:0] n);begin ab=n<0?-n:n;end endfunction
 reg signed [12:0] cx,cy,ex,ey,dx,dy,tx,ty,opx,opy,oex,oey,ptx,pty,etx,ety,camx,camy,wx,wy,fx,fy,ofx,ofy,ftx,fty;
 integer k;reg [9:0] tile;
 reg signed [12:0] cx_q=0,cy_q=0,ex_q=0,ey_q=0,fx_q=0,fy_q=0,camx_q=0,camy_q=0;
 always @* begin
  opx=oldp[4:0]*32+16;opy=oldp[9:5]*32+16;
  oex=olde[4:0]*32+16;oey=olde[9:5]*32+16;
  ptx=pc[4:0]*32+16;pty=pc[9:5]*32+16;etx=ec[4:0]*32+16;ety=ec[9:5]*32+16;
  cx=ptx>opx?opx+pf*4:ptx<opx?opx-pf*4:opx;cy=pty>opy?opy+pf*4:pty<opy?opy-pf*4:opy;
  ex=etx>oex?oex+ef*2:etx<oex?oex-ef*2:oex;ey=ety>oey?oey+ef*2:ety<oey?oey-ef*2:oey;
  ofx=oldf[4:0]*32+16;ofy=oldf[9:5]*32+16;
  ftx=fc[4:0]*32+16;fty=fc[9:5]*32+16;
  fx=ftx>ofx?ofx+ff:ftx<ofx?ofx-ff:ofx;fy=fty>ofy?ofy+ff:fty<ofy?ofy-ff:ofy;
  camx=cx-320;camy=cy-152;
  if(camx<0) camx=0;if(camx>352) camx=352;
  if(camy<0) camy=0;if(camy>240) camy=240;
  cx=cx-camx;cy=cy-camy+120;ex=ex-camx;ey=ey-camy+120;
  fx=fx-camx;fy=fy-camy+120;
 end
 always @(posedge clk) begin
  cx_q<=cx;cy_q<=cy;ex_q<=ex;ey_q<=ey;fx_q<=fx;fy_q<=fy;camx_q<=camx;camy_q<=camy;
 end
 always @* begin
  wx=$signed({3'b0,x})+camx_q;wy=$signed({3'b0,y})-13'sd120+camy_q;
  rgb=12'h112;tile=0;tx=0;ty=0;
  if(x<640&&y>=120&&y<424) begin
   tile={wy[9:5],wx[9:5]};
   if(WALL[tile]) begin rgb=12'h456;if(wx[4:0]<3||wy[4:0]<3) rgb=12'h789;else if(wx[4:0]>28||wy[4:0]>28) rgb=12'h234;end
   else rgb=(wx[4]^wy[4])?12'h123:12'h134;
   if(tile==61) rgb=coins==31?12'h2d7:12'h853;
  end
  for(k=0;k<5;k=k+1) begin
   tx=(coin_pos(k)&31)*32+16-camx_q;ty=(coin_pos(k)>>5)*32+16-camy_q+120;
   if(!coins[k]&&ab($signed({1'b0,x})-tx)+ab($signed({1'b0,y})-ty)<9) rgb=anim[3]?12'hff8:12'hfc3;
  end
  dx=$signed({1'b0,x})-cx_q;dy=$signed({1'b0,y})-cy_q;
  if(ab(dx)+ab(dy)<15) rgb=12'h3cf;
  if(ab(dx)<5&&ab(dy)<5) rgb=12'hfff;
  dx=$signed({1'b0,x})-ex_q;dy=$signed({1'b0,y})-ey_q;
  if(ab(dx)<13&&ab(dy)<13&&ab(dx)+ab(dy)<21) begin
   rgb=12'hfd3;if((dx==-5||dx==5)&&dy>=-6&&dy<=-2) rgb=12'h322;
   if((ab(dx)<8&&dy==6)||(ab(dx)==7&&dy>=2&&dy<=5)) rgb=12'h322;
  end
  dx=$signed({1'b0,x})-fx_q;dy=$signed({1'b0,y})-fy_q;
  if(patrol_active&&(patrol_wait==0||anim[3])&&ab(dx)<12&&ab(dy)<12) begin
   rgb=patrol_wait!=0?12'h853:12'hf45;
   if((dx==-4||dx==4)&&dy>=-5&&dy<=-2) rgb=12'hfff;
   if(ab(dx)<6&&dy==5) rgb=12'h411;
  end
  if(y<120||y>=424) rgb=12'h112;
  if(x>=20&&x<20+lives*24&&y>=112&&y<118) rgb=12'hf57;
  if(x>=500&&x<500+metric[2:0]*24&&y>=112&&y<118) rgb=12'hfd4;
 end
endmodule
