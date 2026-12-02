// Rift Dodge: survive telegraphed lane skillshots. Every wave and clear earns points.
module game_dodge(input wire clk,rst,tick,go,input wire [17:0] held,press,
 input wire [9:0] x,y, output reg [15:0] award,metric,
 output reg [1:0] phase,output reg [11:0] rgb);
 reg [9:0] px,py;
 reg [7:0] age,flash,dash_cd;
 reg [5:0] wave;
 reg [2:0] hp;
 reg [15:0] lfsr;
 reg [9:0] lane0,lane1;
 reg vertical, dash_q;
 // Two seekers accelerate toward the player every eight frames. Limited
 // turning and lifetime let the player bait them, sidestep, or dash through.
 reg [6:0] life [0:1];
 integer sx [0:1];integer sy [0:1];
 integer vx [0:1];integer vy [0:1];
 integer j,k,limit;
 reg seeker_hit;
 integer nx,ny,step,shot,dx,dy;
 reg hit;
 always @* begin
  step=(dash_cd>52)?10:3;
  nx=px;ny=py;
  if(held[2]||held[9]) nx=nx-step;
  if(held[3]||held[10]) nx=nx+step;
  if(held[0]||held[7]) ny=ny-step;
  if(held[1]||held[8]) ny=ny+step;
  if(nx<30) nx=30;if(nx>610) nx=610;
  if(ny<132) ny=132;if(ny>414) ny=414;
  shot=(age-42)*(5+(wave>>2));
  hit=0;
  seeker_hit=0;limit=wave>=8?4:3;
  for(j=0;j<2;j=j+1)
   if(life[j]!=0 && nx+17>=sx[j] && nx-17<=sx[j] && ny+17>=sy[j] && ny-17<=sy[j]) seeker_hit=1;
  if(age>=42 && flash==0 && dash_cd<=52) begin
   if(!vertical) hit=(nx+10>=shot && nx-10<=shot+46 && ((ny+10>=lane0-9 && ny-10<=lane0+9)||(ny+10>=lane1-9 && ny-10<=lane1+9)));
   else hit=(ny+10>=110+shot && ny-10<=110+shot+46 && ((nx+10>=lane0-9 && nx-10<=lane0+9)||(nx+10>=lane1-9 && nx-10<=lane1+9)));
  end
  if(seeker_hit && flash==0 && dash_cd<=52) hit=1;
 end
 always @(posedge clk) begin
  award<=0;
  if(rst) begin phase<=0;px<=320;py<=270;age<=0;wave<=0;hp<=3;flash<=0;dash_cd<=0;dash_q<=0;lfsr<=16'hcafe;lane0<=250;lane1<=340;vertical<=0;metric<=0;
   for(k=0;k<2;k=k+1) begin life[k]<=0;sx[k]<=0;sy[k]<=0;vx[k]<=0;vy[k]<=0;end
  end
  else begin
   if(press[4]||press[14]) dash_q<=1;
   if(go && phase!=1) begin phase<=1;px<=320;py<=270;age<=0;wave<=0;hp<=3;flash<=0;dash_cd<=0;dash_q<=0;lane0<=250;lane1<=340;vertical<=0;metric<=0;
    for(k=0;k<2;k=k+1) begin life[k]<=0;sx[k]<=0;sy[k]<=0;vx[k]<=0;vy[k]<=0;end
   end
   else if(tick && phase==1) begin
    px<=nx;py<=ny;dash_q<=0;
    for(k=0;k<2;k=k+1) begin
     if(life[k]!=0) begin
      life[k]<=life[k]-1'b1;sx[k]<=sx[k]+vx[k];sy[k]<=sy[k]+vy[k];
      if(age[2:0]==0) begin
       if($signed({1'b0,px})>sx[k] && vx[k]<limit) vx[k]<=vx[k]+1;
       else if($signed({1'b0,px})<sx[k] && vx[k]>-limit) vx[k]<=vx[k]-1;
       if($signed({1'b0,py})>sy[k] && vy[k]<limit) vy[k]<=vy[k]+1;
       else if($signed({1'b0,py})<sy[k] && vy[k]>-limit) vy[k]<=vy[k]-1;
      end
     end
     if((k==0 && age==30)||(k==1 && age==60 && wave>=4)) begin
      life[k]<=100;
      sx[k]<=k==0?30:610;sy[k]<=vertical?414:132;
      vx[k]<=k==0?2:-2;vy[k]<=vertical?-2:2;
     end
    end
    if(dash_cd!=0) dash_cd<=dash_cd-1'b1;
    if((dash_q||press[4]||press[14]) && dash_cd==0) dash_cd<=60;
    if(flash!=0) flash<=flash-1'b1;
    if(hit) begin flash<=48;hp<=hp-1'b1;if(hp==1) phase<=3;end
    if((!vertical && shot>650 && age>=42) || (vertical && shot>330 && age>=42)) begin
     age<=0;wave<=wave+1'b1;metric<=metric+1'b1;
     lfsr<={lfsr[14:0],lfsr[15]^lfsr[13]^lfsr[12]^lfsr[10]};vertical<=!vertical;
     if(!vertical) begin lane0<=64+{lfsr[7:0],1'b0};lane1<=350+{2'b0,lfsr[15:8]};end
     else begin lane0<=140+lfsr[6:0];lane1<=270+lfsr[13:7];end
     if(!hit || hp>1) begin award<=10;if(wave==14) begin phase<=2;award<=100;end end
    end else age<=age+1'b1;
   end
  end
 end
 function integer absval(input integer v);begin absval=v<0?-v:v;end endfunction
 integer r;
 always @* begin
  rgb=12'h132;dx=$signed({1'b0,x})-px;dy=$signed({1'b0,y})-py;
  if(x[5:0]==0||y[5:0]==0) rgb=12'h243;
  if(x<15||x>624||y<115||y>426) rgb=12'h354;
  if((x[6:0]<4 && y[6:0]<4)||(x[6:0]>122 && y[6:0]>122)) rgb=12'h586;
  if(phase==1) begin
   if(age<42) begin
    if((!vertical&&(absval($signed({1'b0,y})-lane0)<12||absval($signed({1'b0,y})-lane1)<12))||(vertical&&(absval($signed({1'b0,x})-lane0)<12||absval($signed({1'b0,x})-lane1)<12))) rgb=age[3]?12'h932:12'h642;
   end else begin
    if(!vertical && x>=shot && x<shot+46 && (absval($signed({1'b0,y})-lane0)<10||absval($signed({1'b0,y})-lane1)<10)) rgb=(x>shot+32)?12'hfff:12'hf53;
    if(vertical && y>=110+shot && y<156+shot && (absval($signed({1'b0,x})-lane0)<10||absval($signed({1'b0,x})-lane1)<10)) rgb=(y>140+shot)?12'hfff:12'hb5f;
   end
  end
  if(phase==1) begin
   // Pulsing spawn markers warn before each launch.
   if(age<30 && absval($signed({1'b0,x})-30)+absval($signed({1'b0,y})-(vertical?414:132))<18) rgb=age[2]?12'hf5b:12'h713;
   if(wave>=4 && age>=30 && age<60 && absval($signed({1'b0,x})-610)+absval($signed({1'b0,y})-(vertical?414:132))<18) rgb=age[2]?12'hf5b:12'h713;
   for(r=0;r<2;r=r+1) begin
    if(life[r]!=0 && absval($signed({1'b0,x})-sx[r])+absval($signed({1'b0,y})-sy[r])<11) rgb=12'hf3b;
    if(life[r]!=0 && absval($signed({1'b0,x})-sx[r])+absval($signed({1'b0,y})-sy[r])<5) rgb=12'hfff;
   end
  end
  if(absval(dx)+absval(dy)<20) rgb=12'h265;
  if((flash==0||flash[2]) && absval(dx)+absval(dy)<13) rgb=(dash_cd>52)?12'hfff:12'h3df;
  if(absval(dx)<4&&absval(dy)<4) rgb=12'hdff;
  if(y>=118&&y<126&&x>=22&&x<22+hp*30) rgb=12'hf57;
  if(y>=118&&y<126&&x>=530&&x<590) rgb=(x<590-dash_cd)?12'h3df:12'h345;
 end
endmodule
