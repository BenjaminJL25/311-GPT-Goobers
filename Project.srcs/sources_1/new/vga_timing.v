// 640x480 60 Hz VGA (actual 59.52 Hz at 25 MHz derived from 100 MHz).
// A single 100 MHz clock domain; pixel and frame signals are clock enables.
module vga_timing(input wire clk,rst,
  output reg [9:0] x=0,y=0,
  output wire visible,hs,vs,tick60,tick30,frame_tick,pixel_commit);
  reg [1:0] div4=0;
  reg half=0;
  wire end_frame=(div4==3 && x==799 && y==524);
  always @(posedge clk) begin
    if(rst) begin x<=0;y<=0;div4<=0;half<=0;end
    else begin
      div4<=div4+1'b1;
      if(div4==3) begin
        if(x==799) begin
          x<=0;
          if(y==524) begin y<=0;half<=~half;end
          else y<=y+1'b1;
        end else x<=x+1'b1;
      end
    end
  end
  // Commit after every renderer has seen the current pixel for three clocks.
  assign pixel_commit=(div4==3);
  assign visible=(x<640 && y<480);
  assign hs=!(x>=656 && x<752);
  assign vs=!(y>=490 && y<492);
  assign tick60=end_frame;
  assign tick30=end_frame && half;
  // Riverwatch sweeps its trace RAM during vertical blanking.
  assign frame_tick=(div4==3 && x==799 && y==479);
endmodule
