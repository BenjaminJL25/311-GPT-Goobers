// Tank Duel: P1 WASD + Space, P2 arrows + Enter. Last facing aims gun.
module game_tanks(input wire clk,rst,tick,go,input wire [17:0] held,press,
 input wire [9:0] x,y,output reg [15:0] award,metric,
 output reg [1:0] phase,output reg [11:0] rgb);
 reg [9:0] px[0:1],py[0:1];
 reg [1:0] dir[0:1],hp[0:1];
 reg [5:0] cooldown[0:1],flash[0:1];
 reg [1:0] queued;
 reg [3:0] active;
 reg [9:0] bx[0:3],by[0:3];
 reg [1:0] bd[0:3];
 integer nx[0:1],ny[0:1],sx[0:3],sy[0:3];
 reg [1:0] facing[0:1],damage;
 reg [3:0] remove;
 integer i,j,enemy,slot;
 // Shared geometry for tank, shell, and raster collisions.
 function blocked(input integer xx,yy,r);
 begin
  blocked=xx-r<16||xx+r>623||yy-r<128||yy+r>419||
   (xx+r>=176&&xx-r<=223&&yy+r>=176&&yy-r<=239)||
   (xx+r>=176&&xx-r<=223&&yy+r>=308&&yy-r<=371)||
   (xx+r>=416&&xx-r<=463&&yy+r>=176&&yy-r<=239)||
   (xx+r>=416&&xx-r<=463&&yy+r>=308&&yy-r<=371)||
   (xx+r>=296&&xx-r<=343&&yy+r>=244&&yy-r<=303);
 end endfunction
 function integer ab(input integer v);begin ab=v<0?-v:v;end endfunction
 always @* begin
  for(i=0;i<2;i=i+1) begin nx[i]=px[i];ny[i]=py[i];facing[i]=dir[i];end
  if(held[7]) begin ny[0]=ny[0]-2;facing[0]=0;end
  else if(held[8]) begin ny[0]=ny[0]+2;facing[0]=1;end
  else if(held[9]) begin nx[0]=nx[0]-2;facing[0]=2;end
  else if(held[10]) begin nx[0]=nx[0]+2;facing[0]=3;end
  if(held[0]) begin ny[1]=ny[1]-2;facing[1]=0;end
  else if(held[1]) begin ny[1]=ny[1]+2;facing[1]=1;end
  else if(held[2]) begin nx[1]=nx[1]-2;facing[1]=2;end
  else if(held[3]) begin nx[1]=nx[1]+2;facing[1]=3;end
  for(i=0;i<2;i=i+1) if(blocked(nx[i],ny[i],12)) begin nx[i]=px[i];ny[i]=py[i];end
  if(ab(nx[0]-nx[1])<26&&ab(ny[0]-ny[1])<26)
   for(i=0;i<2;i=i+1) begin nx[i]=px[i];ny[i]=py[i];end
  damage=0;remove=0;
  for(i=0;i<4;i=i+1) begin
   sx[i]=bx[i];sy[i]=by[i];
   case(bd[i]) 0:sy[i]=sy[i]-6;1:sy[i]=sy[i]+6;2:sx[i]=sx[i]-6;3:sx[i]=sx[i]+6;endcase
   enemy=i<2?1:0;
   if(active[i]) begin
    if(blocked(sx[i],sy[i],3)) remove[i]=1;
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
   px[0]<=72;py[0]<=274;dir[0]<=3;
   px[1]<=568;py[1]<=274;dir[1]<=2;
   for(j=0;j<2;j=j+1) begin hp[j]<=3;cooldown[j]<=0;flash[j]<=0;end
   for(j=0;j<4;j=j+1) begin bx[j]<=0;by[j]<=0;bd[j]<=0;end
  end else if(phase==1) begin
   if(press[4]) queued[0]<=1;
   if(press[5]) queued[1]<=1;
   if(tick) begin
    queued<=0;
    for(j=0;j<4;j=j+1) if(active[j]) begin
     if(remove[j]) active[j]<=0;else begin bx[j]<=sx[j];by[j]<=sy[j];end
    end
    for(j=0;j<2;j=j+1) begin
     px[j]<=nx[j];py[j]<=ny[j];dir[j]<=facing[j];
     if(cooldown[j]!=0) cooldown[j]<=cooldown[j]-1'b1;
     if(flash[j]!=0) flash[j]<=flash[j]-1'b1;
     if(damage[j]) begin hp[j]<=hp[j]-1'b1;flash[j]<=30;end
     // Each tank owns two shell slots; holding fire repeats at a fixed rate.
     if((queued[j]||held[j==0?4:5]||press[j==0?4:5])&&cooldown[j]==0) begin
      slot=-1;
      if(!active[j*2]) slot=j*2;
      else if(!active[j*2+1]) slot=j*2+1;
      if(slot>=0) begin
       active[slot]<=1;bd[slot]<=facing[j];cooldown[j]<=20;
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
 integer r,dx,dy;
 always @* begin
  rgb=(x[5]^y[5])?12'h243:12'h253;
  if(blocked(x,y,0)) rgb=(x[3:0]==0||y[3:0]==0)?12'h899:12'h567;
  for(r=0;r<2;r=r+1) begin
   dx=$signed({1'b0,x})-$signed({1'b0,px[r]});dy=$signed({1'b0,y})-$signed({1'b0,py[r]});
   if(hp[r]!=0&&(flash[r]==0||flash[r][2])) begin
    if(ab(dx)<=12&&ab(dy)<=12) rgb=12'h112;
    if(ab(dx)<=9&&ab(dy)<=10) rgb=r==0?12'h3cf:12'hf84;
    if(ab(dx)<=5&&ab(dy)<=5) rgb=r==0?12'h9ef:12'hfc9;
    if((dir[r]==0&&ab(dx)<=2&&dy>=-17&&dy<=0)||
       (dir[r]==1&&ab(dx)<=2&&dy<=17&&dy>=0)||
       (dir[r]==2&&ab(dy)<=2&&dx>=-17&&dx<=0)||
       (dir[r]==3&&ab(dy)<=2&&dx<=17&&dx>=0)) rgb=12'hddd;
   end
  end
  for(r=0;r<4;r=r+1)
   if(active[r]&&ab($signed({1'b0,x})-$signed({1'b0,bx[r]}))<=3&&ab($signed({1'b0,y})-$signed({1'b0,by[r]}))<=3) rgb=r<2?12'h8ff:12'hfc5;
  if(y<128||y>419) rgb=12'h112;
  if(y>=110&&y<120) begin
   if(x>=24&&x<24+hp[0]*24&&x%24<18) rgb=12'h3cf;
   if(x>=544&&x<544+hp[1]*24&&(x-544)%24<18) rgb=12'hf84;
  end
 end
endmodule
