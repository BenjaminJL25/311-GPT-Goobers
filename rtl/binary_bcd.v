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
