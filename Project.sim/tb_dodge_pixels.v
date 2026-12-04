`timescale 1ns/1ps
// Compare the pipelined renderer against the original integer pixel rules.
module tb_dodge_pixels;
 reg clk=0,rst=1;reg [9:0] x=0,y=0;
 wire [11:0] rgb;wire [15:0] award,metric;wire [1:0] phase;
 game_dodge d(clk,rst,1'b0,1'b0,18'd0,18'd0,x,y,award,metric,phase,rgb);
 always #5 clk=~clk;
 function integer absolute(input integer v);begin absolute=v<0?-v:v;end endfunction
 function [11:0] reference_pixel;
  integer xx,yy,dx,dy,shot,n,count,l0,l1;
  reg [11:0] c;
  begin
   xx=x;yy=y;dx=xx-d.px;dy=yy-d.py;l0=d.lane0;l1=d.lane1;
   shot=(d.age-42)*(5+(d.wave>=32?4:(d.wave>>3)));
   count=d.wave>=30?16:1+(d.wave>>1);
   c=12'h132;
   if(x[5:0]==0||y[5:0]==0) c=12'h243;
   if(xx<15||xx>624||yy<115||yy>426) c=12'h354;
   if((x[6:0]<4&&y[6:0]<4)||(x[6:0]>122&&y[6:0]>122)) c=12'h586;
   if(d.phase==1) begin
    if(d.age<42) begin
     if((!d.vertical&&(absolute(yy-l0)<6||absolute(yy-l1)<6))||
        (d.vertical&&(absolute(xx-l0)<6||absolute(xx-l1)<6))) c=d.age[3]?12'h932:12'h642;
    end else begin
     if(!d.vertical&&xx>=shot&&xx<shot+18&&(absolute(yy-l0)<5||absolute(yy-l1)<5)) c=xx>shot+12?12'hfff:12'hf53;
     if(d.vertical&&yy>=110+shot&&yy<128+shot&&(absolute(xx-l0)<5||absolute(xx-l1)<5)) c=yy>122+shot?12'hfff:12'hb5f;
    end
    for(n=0;n<16;n=n+1) begin
     if(n<count&&d.age<30+n*3&&absolute(xx-(n%2?610:30))+absolute(yy-(132+(n/2)*38))<9) c=d.age[2]?12'hf5b:12'h713;
     if(d.life[n]!=0&&absolute(xx-d.sx[n])+absolute(yy-d.sy[n])<5) c=12'hf3b;
     if(d.life[n]!=0&&absolute(xx-d.sx[n])+absolute(yy-d.sy[n])<2) c=12'hfff;
    end
   end
   if(absolute(dx)+absolute(dy)<20) c=12'h265;
   if((d.flash==0||d.flash[2])&&absolute(dx)+absolute(dy)<13) c=d.dash_cd>52?12'hfff:12'h3df;
   if(absolute(dx)<4&&absolute(dy)<4) c=12'hdff;
   if(yy>=118&&yy<126&&xx>=22&&xx<22+d.hp*30) c=12'hf57;
   if(yy>=118&&yy<126&&xx>=530&&xx<590) c=xx<590-d.dash_cd?12'h3df:12'h345;
   reference_pixel=c;
  end
 endfunction
 reg [11:0] expected;integer sample,n;
 initial begin
  repeat(3) @(negedge clk);rst=0;
  for(sample=0;sample<4096;sample=sample+1) begin
   @(negedge clk);
   d.phase=sample%4;d.age=$urandom_range(255,0);d.wave=$urandom_range(63,0);
   d.px=$urandom_range(610,30);d.py=$urandom_range(414,132);
   d.lane0=$urandom_range(639,0);d.lane1=$urandom_range(639,0);
   d.vertical=sample%2;d.hp=$urandom_range(3,0);
   d.flash=$urandom_range(48,0);d.dash_cd=$urandom_range(60,0);
   for(n=0;n<16;n=n+1) begin
    d.sx[n]=$signed($urandom_range(1380,0))-370;
    d.sy[n]=$signed($urandom_range(1066,0))-268;
    d.life[n]=$urandom_range(100,0);
   end
   x=$urandom_range(799,0);y=$urandom_range(524,0);
   // Exercise overlapping sprites, the player, bars and emitter markers too.
   case(sample%8)
    0:begin x=d.px;y=d.py;end
    1:begin x=300;y=200;d.sx[0]=300;d.sy[0]=200;d.sx[15]=302;d.sy[15]=200;end
    2:begin x=30;y=132;d.age=4;end
    3:begin x=550;y=122;end
    4:begin x=60;y=122;end
    5:begin x=0;y=200;d.sx[0]=-1;d.sy[0]=200;end
   endcase
   #1;expected=reference_pixel();
   @(posedge clk);#1;
   if(rgb!==expected) $fatal(1,"pixel %0d (%0d,%0d): got %h expected %h",sample,x,y,rgb,expected);
  end
  $display("PASS 4096 dodge pixel comparisons including one-clock latency");$finish;
 end
endmodule
