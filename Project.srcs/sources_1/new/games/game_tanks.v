// Tank Duel: P1 WASD + Space, P2 arrows + Enter. Forward/reverse tank drive, rotating hull, four ricochets per shell.
module game_tanks(input wire clk,rst,tick,go,input wire [17:0] held,press,
 input wire [9:0] x,y,output reg [15:0] award,metric,
 output reg [1:0] phase,output reg [11:0] rgb);
 reg [9:0] px[0:1],py[0:1];
 reg [2:0] dir[0:1],turn_cd[0:1];
 reg [1:0] hp[0:1];
 reg [8:0] cooldown[0:1];
 reg [5:0] flash[0:1];
 reg [1:0] queued;
 reg [3:0] active;reg [2:0] bounced[0:3];
 reg [9:0] bx[0:3],by[0:3];
 reg [2:0] bd[0:3],reflected[0:3];
 reg signed [12:0] nx[0:1],ny[0:1],sx[0:3],sy[0:3];
 reg [2:0] facing[0:1];
 reg [1:0] damage;
 reg [3:0] bounce_now;
 reg [3:0] remove;
 integer i,j,enemy,slot;reg signed [2:0] drive;
 reg turn_left,turn_right,wall_x,wall_y;
 // Shared geometry for tank, shell, and raster collisions.
 function blocked(input signed [12:0] xx,yy,r);
 begin
  blocked=xx-r<16||xx+r>623||yy-r<128||yy+r>419||
   (xx+r>=176&&xx-r<=223&&yy+r>=176&&yy-r<=239)||
   (xx+r>=176&&xx-r<=223&&yy+r>=308&&yy-r<=371)||
   (xx+r>=416&&xx-r<=463&&yy+r>=176&&yy-r<=239)||
   (xx+r>=416&&xx-r<=463&&yy+r>=308&&yy-r<=371)||
   (xx+r>=296&&xx-r<=343&&yy+r>=244&&yy-r<=303);
 end endfunction
 function [12:0] ab(input signed [12:0] v);begin ab=v<0?-v:v;end endfunction
 // Eight clockwise headings: E, SE, S, SW, W, NW, N, NE.
 function signed [2:0] ux(input [2:0] d);begin
  case(d) 0:ux=2;1,7:ux=1;3,5:ux=-1;4:ux=-2;default:ux=0;endcase
 end endfunction
 function signed [2:0] uy(input [2:0] d);begin
  case(d) 2:uy=2;1,3:uy=1;5,7:uy=-1;6:uy=-2;default:uy=0;endcase
 end endfunction
 always @* begin
  drive=0;turn_left=0;turn_right=0;
  for(i=0;i<2;i=i+1) begin
   nx[i]=px[i];ny[i]=py[i];facing[i]=dir[i];
   turn_left=held[i==0?9:2];turn_right=held[i==0?10:3];
   if(turn_cd[i]==0 && turn_left!=turn_right)
    facing[i]=turn_left?dir[i]-3'd1:dir[i]+3'd1;
   drive=(held[i==0?7:0]?1:0)-(held[i==0?8:1]?1:0);
   nx[i]=nx[i]+(drive==1?ux(facing[i]):drive==-1?-ux(facing[i]):3'sd0);ny[i]=ny[i]+(drive==1?uy(facing[i]):drive==-1?-uy(facing[i]):3'sd0);
  end
  for(i=0;i<2;i=i+1) if(blocked(nx[i],ny[i],12)) begin nx[i]=px[i];ny[i]=py[i];end
  if(ab(nx[0]-nx[1])<26&&ab(ny[0]-ny[1])<26)
   for(i=0;i<2;i=i+1) begin nx[i]=px[i];ny[i]=py[i];end
  damage=0;remove=0;bounce_now=0;wall_x=0;wall_y=0;
  for(i=0;i<4;i=i+1) begin
   sx[i]=$signed({1'b0,bx[i]})+13'sd3*ux(bd[i]);sy[i]=$signed({1'b0,by[i]})+13'sd3*uy(bd[i]);reflected[i]=bd[i];
   enemy=i<2?1:0;
   if(active[i]) begin
    if(blocked(sx[i],sy[i],3)) begin
     if(bounced[i]==4) remove[i]=1;
     else begin
      bounce_now[i]=1;
      wall_x=blocked(sx[i],by[i],3);wall_y=blocked(bx[i],sy[i],3);
      if(wall_x) reflected[i]=3'd4-reflected[i];
      if(wall_y) reflected[i]=3'd0-reflected[i];
      if(!wall_x&&!wall_y) reflected[i]=bd[i]+3'd4;
      sx[i]=bx[i];sy[i]=by[i];
     end
    end
    else if(ab(sx[i]-nx[enemy])<=15&&ab(sy[i]-ny[enemy])<=15) begin
     remove[i]=1;if(flash[enemy]==0) damage[enemy]=1;
    end
   end
  end
 end
 always @(posedge clk) begin
  award<=0;
  if(rst||(go&&phase!=1)) begin
   phase<=rst?0:1;metric<=0;active<=0;queued<=0;
   px[0]<=72;py[0]<=274;dir[0]<=0;
   px[1]<=568;py[1]<=274;dir[1]<=4;
   for(j=0;j<2;j=j+1) begin hp[j]<=3;cooldown[j]<=0;flash[j]<=0;turn_cd[j]<=0;end
   for(j=0;j<4;j=j+1) begin bx[j]<=0;by[j]<=0;bd[j]<=0;bounced[j]<=0;end
  end else if(phase==1) begin
   if(press[4]) queued[0]<=1;
   if(press[5]) queued[1]<=1;
   if(tick) begin
    queued<=0;
    for(j=0;j<4;j=j+1) if(active[j]) begin
     if(remove[j]) active[j]<=0;else begin bx[j]<=sx[j];by[j]<=sy[j];
      if(bounce_now[j]) begin bounced[j]<=bounced[j]+1'b1;bd[j]<=reflected[j];end
     end
    end
    for(j=0;j<2;j=j+1) begin
     px[j]<=nx[j];py[j]<=ny[j];dir[j]<=facing[j];
     if(turn_cd[j]!=0) turn_cd[j]<=turn_cd[j]-1'b1;
     else if(facing[j]!=dir[j]) turn_cd[j]<=5;
     if(cooldown[j]!=0) cooldown[j]<=cooldown[j]-1'b1;
     if(flash[j]!=0) flash[j]<=flash[j]-1'b1;
     if(damage[j]) begin hp[j]<=hp[j]-1'b1;flash[j]<=30;end
     // Each tank owns two shell slots; 299 intervening frames give exactly 300 frames between shots.
     if((queued[j]||held[j==0?4:5]||press[j==0?4:5])&&cooldown[j]==0) begin
      slot=-1;
      if(!active[j*2]) slot=j*2;
      else if(!active[j*2+1]) slot=j*2+1;
      if(slot>=0) begin
       active[slot]<=1;bounced[slot]<=0;bd[slot]<=facing[j];cooldown[j]<=299;
       bx[slot]<=nx[j];by[slot]<=ny[j];
      end
     end
    end
    if((damage[0]&&hp[0]==1)||(damage[1]&&hp[1]==1)) begin
     phase<=2;award<=100;active<=0;
     if(damage[0]&&hp[0]==1&&damage[1]&&hp[1]==1) metric<=3;
     else metric<=damage[1]&&hp[1]==1?1:2;
    end
   end
  end
 end
 integer r;reg signed [12:0] dx,dy,forward,side;reg [5:0] body_size;
 function signed [12:0] scale_dir(input signed [12:0] v,input signed [2:0] factor);
  begin case(factor)
   -3'sd2:scale_dir=-(v<<<1);-3'sd1:scale_dir=-v;
   3'sd1:scale_dir=v;3'sd2:scale_dir=v<<<1;default:scale_dir=0;
  endcase end
 endfunction
 // Register pixel coordinates and sprite offsets before rotation/coverage.
 reg [9:0] rx=0,ry=0;
 reg wall_pixel=0;
 reg signed [12:0] tdx[0:1],tdy[0:1],sdx[0:3],sdy[0:3];
 integer q;
 always @(posedge clk) begin
  rx<=x;ry<=y;wall_pixel<=blocked(x,y,0);
  for(q=0;q<2;q=q+1)begin tdx[q]<=$signed({1'b0,x})-$signed({1'b0,px[q]});tdy[q]<=$signed({1'b0,y})-$signed({1'b0,py[q]});end
  for(q=0;q<4;q=q+1)begin sdx[q]<=$signed({1'b0,x})-$signed({1'b0,bx[q]});sdy[q]<=$signed({1'b0,y})-$signed({1'b0,by[q]});end
 end
 always @* begin
  rgb=(rx[5]^ry[5])?12'h243:12'h253;
  if(wall_pixel) rgb=(rx[3:0]==0||ry[3:0]==0)?12'h899:12'h567;
  forward=0;side=0;body_size=0;
  for(r=0;r<2;r=r+1) begin
   dx=tdx[r];dy=tdy[r];
   if(hp[r]!=0&&(flash[r]==0||flash[r][2])) begin
    forward=scale_dir(dx,ux(dir[r]))+scale_dir(dy,uy(dir[r]));side=-scale_dir(dx,uy(dir[r]))+scale_dir(dy,ux(dir[r]));
    body_size=dir[r][0]?18:24;
    if(ab(forward)<=body_size&&ab(side)<=body_size) rgb=12'h112;
    if(ab(forward)<=body_size-3&&ab(side)<=body_size-6) rgb=r==0?12'h3cf:12'hf84;
    if(ab(dx)<=5&&ab(dy)<=5) rgb=r==0?12'h9ef:12'hfc9;
    if(ab(side)<=3&&forward>=0&&forward<=(dir[r][0]?24:34)) rgb=12'hddd;
   end
  end
  for(r=0;r<4;r=r+1)
   if(active[r]&&ab(sdx[r])<=3&&ab(sdy[r])<=3) rgb=r<2?12'h8ff:12'hfc5;
  if(ry<128||ry>419) rgb=12'h112;
  if(ry>=122&&ry<125) begin
   if(rx>=24&&rx<84) rgb=cooldown[0]==0?12'h3cf:12'h534;
   if(rx>=544&&rx<604) rgb=cooldown[1]==0?12'hf84:12'h534;
  end
  if(ry>=110&&ry<120) begin
   for(r=0;r<3;r=r+1) begin
    if(r<hp[0]&&rx>=24+r*24&&rx<42+r*24) rgb=12'h3cf;
    if(r<hp[1]&&rx>=544+r*24&&rx<562+r*24) rgb=12'hf84;
   end
  end
 end
endmodule
