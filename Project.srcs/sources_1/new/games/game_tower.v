// Balloon Bastion: 8 tower pads, 6 waves, local build cash, upgradeable towers.
module game_tower(input wire clk,rst,tick,go,input wire [17:0] held,press,
 input wire [7:0] ascii,input wire ascii_valid,
 input wire [9:0] x,y,output reg [15:0] award,metric,output reg [1:0] phase,output reg [11:0] rgb);
 reg [1:0] level[0:7];reg [5:0] cooldown[0:7];reg [2:0] selected;
 reg [10:0] progress[0:5];reg [5:0] hp[0:5];reg [5:0] lives;
 reg [8:0] money;reg [3:0] wave;reg wave_running;reg [5:0] spawned;
 reg [5:0] delay_spawn;reg [7:0] anim;reg [2:0] shot_target[0:7];reg [3:0] shot_flash[0:7];
 integer i,j,k,t,b,idx,firstfree,active_count,kills,leaks;
 integer tx,ty,ex,ey,dx,dy;reg [5:0] damage[0:5];reg [2:0] target[0:7];
 integer best;reg [5:0] damage_amount;
 function integer pad_x(input integer n); begin pad_x=92+(n%4)*150;end endfunction
 function integer pad_y(input integer n); begin pad_y=n<4?225:335;end endfunction
 function integer path_x(input integer d); begin
  if(d<560) path_x=40+d;else if(d<670) path_x=600;
  else if(d<1230) path_x=600-(d-670);else if(d<1340) path_x=40;else path_x=40+(d-1340);
 end endfunction
 function integer path_y(input integer d);begin
  if(d<560) path_y=170;else if(d<670) path_y=170+d-560;
  else if(d<1230) path_y=280;else if(d<1340) path_y=280+d-1230;else path_y=390;
 end endfunction
 function integer ab(input integer n);begin ab=n<0?-n:n;end endfunction
 always @* begin
  firstfree=-1;active_count=0;kills=0;leaks=0;
  for(i=0;i<6;i=i+1) begin damage[i]=0;if(hp[i]==0 && firstfree==-1) firstfree=i;if(hp[i]!=0) active_count=active_count+1;end
  for(j=0;j<8;j=j+1) begin
   target[j]=7;best=-1;
   if(level[j]!=0&&cooldown[j]==0) begin
    for(k=0;k<6;k=k+1) begin
     if(hp[k]!=0 && ab(path_x(progress[k])-pad_x(j))+ab(path_y(progress[k])-pad_y(j))<95+level[j]*17 && $signed({1'b0,progress[k]})>best) begin best=progress[k];target[j]=k;end
    end
    if(target[j]!=7) damage[target[j]]=damage[target[j]]+level[j];
   end
  end
  for(i=0;i<6;i=i+1) if(hp[i]!=0) begin
   if(damage[i]>=hp[i]) kills=kills+1;else if(progress[i]>=1900) leaks=leaks+1;
  end
 end
 always @(posedge clk) begin
  award<=0;
  if(rst) begin phase<=0;wave<=1;metric<=1;lives<=20;money<=120;selected<=0;spawned<=0;delay_spawn<=0;wave_running<=0;anim<=0;
   for(t=0;t<8;t=t+1) begin level[t]<=0;cooldown[t]<=0;shot_flash[t]<=0;shot_target[t]<=7;end
   for(t=0;t<6;t=t+1) begin hp[t]<=0;progress[t]<=0;end
  end else if(go&&phase!=1) begin phase<=1;wave<=1;metric<=1;lives<=20;money<=120;selected<=0;spawned<=0;delay_spawn<=0;wave_running<=0;
   for(t=0;t<8;t=t+1) begin level[t]<=0;cooldown[t]<=0;shot_flash[t]<=0;shot_target[t]<=7;end
   for(t=0;t<6;t=t+1) begin hp[t]<=0;progress[t]<=0;end
  end else if(phase==1) begin
   // Build and upgrade only between waves. Z/B builds, U upgrades; X starts wave.
   if(ascii_valid && ascii>=49&&ascii<=56) selected<=ascii-49;
   else if(press[2]) selected<=selected-1'b1;
   else if(press[3]) selected<=selected+1'b1;
   if(!wave_running) begin
    if((press[16]||(ascii_valid&&ascii==98)) && level[selected]==0 && money>=40) begin level[selected]<=1;money<=money-40;end
    else if(ascii_valid&&ascii==117&&level[selected]!=0&&level[selected]<3&&money>=35) begin level[selected]<=level[selected]+1'b1;money<=money-35;end
    else if(press[12]||go) begin wave_running<=1;spawned<=0;delay_spawn<=0;end
   end
   if(tick) begin
    anim<=anim+1'b1;
    for(t=0;t<8;t=t+1) begin
     if(shot_flash[t]!=0) shot_flash[t]<=shot_flash[t]-1'b1;
     if(cooldown[t]!=0) cooldown[t]<=cooldown[t]-1'b1;
     else if(wave_running && target[t]!=7) begin cooldown[t]<=36-level[t]*7;shot_flash[t]<=5;shot_target[t]<=target[t];end
    end
    if(wave_running) begin
     for(t=0;t<6;t=t+1) if(hp[t]!=0) begin
      if(damage[t]>=hp[t]||progress[t]>=1900) hp[t]<=0;
      else begin hp[t]<=hp[t]-damage[t];progress[t]<=progress[t]+1+(wave>=3)+(wave>=5);end
     end
     if(delay_spawn!=0) delay_spawn<=delay_spawn-1'b1;
     else if(firstfree!=-1&&spawned<6+wave*2) begin hp[firstfree]<=2+wave;progress[firstfree]<=0;spawned<=spawned+1'b1;delay_spawn<=35-wave*3;end
     if(kills!=0) begin money<=(money+ kills*12>500)?9'd500:money+kills*12;award<=kills*5;end
     if(leaks!=0) begin if(lives<=leaks) begin lives<=0;phase<=3;wave_running<=0;end else lives<=lives-leaks;end
     if(active_count==0&&spawned==6+wave*2) begin
      wave_running<=0;award<=50;
      if(wave==6) begin phase<=2;award<=200;end
      else begin wave<=wave+1'b1;metric<=wave+1'b1;money<=(money>440)?9'd500:money+60;end
     end
    end
   end
  end
 end
 wire [19:0] money_bcd,lives_bcd;
 binary_bcd cb(.binary({7'b0,money}),.bcd(money_bcd));
 binary_bcd cl(.binary({10'b0,lives}),.bcd(lives_bcd));
 reg [319:0] local_text;wire local_lit;
 text_line line(.x(x),.text(local_text),.row(y[3:0]),.lit(local_lit));
 always @* begin
  // explicit 40-character text (remaining characters blank); leading bytes fixed.
  local_text={" CASH ",4'h3,money_bcd[11:8],4'h3,money_bcd[7:4],4'h3,money_bcd[3:0],"  HP ",4'h3,lives_bcd[7:4],4'h3,lives_bcd[3:0],"  ", {22{8'd32}}};
  if(wave_running) local_text[175:0]="      WAVE IN PROGRESS";
  else local_text[175:0]="      X: START WAVE   ";
 end
 integer n,m,rx,ry,px0,py0;
 reg [7:0] pad_char;reg [2:0] pad_gx,pad_gy;wire pad_lit;
 font8 pad_font(.ch(pad_char),.gx(pad_gx),.gy(pad_gy),.lit(pad_lit));
 integer pad_i,pdx,pdy;
 always @* begin pad_char=32;pad_gx=0;pad_gy=0;
 for(pad_i=0;pad_i<8;pad_i=pad_i+1) begin
  pdx=$signed({1'b0,x})-pad_x(pad_i);pdy=$signed({1'b0,y})-pad_y(pad_i);
  if(pdx>=-4&&pdx<4&&pdy>=25&&pdy<33) begin pad_char=49+pad_i;pad_gx=pdx+4;pad_gy=pdy-25;end
 end end
 always @* begin
  rgb=(x[5]^y[5])?12'h263:12'h253;
  if((x>=40&&x<=600&&(ab($signed({1'b0,y})-170)<17||ab($signed({1'b0,y})-280)<17||ab($signed({1'b0,y})-390)<17))||(ab($signed({1'b0,x})-600)<17&&y>=170&&y<=280)||(ab($signed({1'b0,x})-40)<17&&y>=280&&y<=390)) rgb=12'hba7;
  if(y==170||y==280||y==390) if(x>=40&&x<=600&&x[4]) rgb=12'hfdc;
  for(n=0;n<8;n=n+1) begin
   rx=$signed({1'b0,x})-pad_x(n);ry=$signed({1'b0,y})-pad_y(n);
   if(ab(rx)<25&&ab(ry)<24) begin
    rgb=(selected==n)?12'hfd4:12'h375;
    if(ab(rx)<22&&ab(ry)<21) rgb=12'h132;
    if(level[n]==0 && (ab(rx)<2||ab(ry)<2)&&ab(rx)<12&&ab(ry)<12) rgb=12'h7a8;
    if(level[n]!=0 && ab(rx)+ab(ry)<18) rgb=level[n]==1?12'h3bf:level[n]==2?12'hb5f:12'hfc3;
    if(level[n]!=0 && ab(rx)<4&&ry<8&&ry>-17) rgb=12'hdef;
    if(shot_flash[n]!=0 && ab(rx)+ab(ry)<9) rgb=12'hfff;
    if(level[n]!=0&&ry>=13&&ry<17&&rx>=-15&&rx< -15+level[n]*10) rgb=12'hfff;
   end
  end
  for(m=0;m<6;m=m+1) if(hp[m]!=0) begin
   px0=path_x(progress[m]);py0=path_y(progress[m]);rx=$signed({1'b0,x})-px0;ry=$signed({1'b0,y})-py0;
   if(ab(rx)+ab(ry)<17) rgb=12'h624;
   if(ab(rx)+ab(ry)<14) rgb=hp[m]>5?12'hc5f:hp[m]>3?12'h3af:12'hf56;
   if(rx>=-6&&rx<=-2&&ry>=-7&&ry<=-3) rgb=12'hfff;
   if(ry>=14&&ry<17&&ab(rx)<10) rgb=12'h321;
   if(ry>=14&&ry<17&&rx>=-9&&rx< -9+hp[m]*2) rgb=12'h9f5;
  end
  if(pad_lit) rgb=12'hfff;
  // HUD inside playfield, above the track.
  if(y>=112&&y<128) begin rgb=12'h132;if(local_lit) rgb=12'hfff;end
 end
endmodule
