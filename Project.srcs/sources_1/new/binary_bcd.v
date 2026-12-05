// Unsigned 16-bit binary to five BCD digits; no divider required.
module binary_bcd(input wire [15:0] binary, output reg [19:0] bcd);
    integer i,j;
    always @* begin
        bcd=20'd0;
        for(i=15;i>=0;i=i-1) begin
            for(j=0;j<5;j=j+1) begin
                if (bcd[j*4 +: 4] >= 5)
                    bcd[j*4 +: 4] = bcd[j*4 +: 4] + 4'd3;
            end
            bcd = {bcd[18:0],binary[i]};
        end
    end
endmodule

// Four stages of four double-dabble steps each; no 16-step critical path.
module binary_bcd_pipe(input wire clk,input wire [15:0] binary,output wire [19:0] bcd);
 function [35:0] advance4(input [35:0] state_in);
  reg [35:0] t; integer i,j;
  begin
   t=state_in;
   for(i=0;i<4;i=i+1) begin
    for(j=0;j<5;j=j+1)
     if(t[16+j*4+:4]>=4'd5) t[16+j*4+:4]=t[16+j*4+:4]+4'd3;
    t=t<<1;
   end
   advance4=t;
  end
 endfunction
 reg [35:0] s1=0,s2=0,s3=0,s4=0;
 always @(posedge clk) begin
  s1<=advance4({20'd0,binary}); s2<=advance4(s1);
  s3<=advance4(s2); s4<=advance4(s3);
 end
 assign bcd=s4[35:16];
endmodule
