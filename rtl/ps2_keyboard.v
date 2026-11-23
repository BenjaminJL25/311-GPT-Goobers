// Nexys 4 DDR USB-A HOST (J5) keyboard -> onboard HID bridge -> PS/2 set 2.
// Held is asserted between make/break, press pulses only on the first make.
// Keys: 0 Up,1 Down,2 Left,3 Right,4 Space,5 Enter,6 R,7 W,8 S,
// 9 A,10 D,11 P,12 X,13 Q,14 E,15 Esc,16 Z,17 C.
module ps2_keyboard(
    input wire clk, rst, ps2_clk, ps2_data,
    output reg [17:0] held = 0,
    output reg [17:0] press = 0,
    output reg received = 0
);
    reg [2:0] cs = 3'b111, ds = 3'b111;
    reg [10:0] frame = 11'h7ff;
    reg [3:0] bitno = 0;
    reg [19:0] timeout = 0;
    reg ext = 0, breaking = 0;
    reg [7:0] code = 0;
    reg valid = 0;
    reg [4:0] idx;
    always @* begin
        idx=5'd31;
        case (code)
          8'h75: if(ext) idx=0;  // arrows carry E0 prefix
          8'h72: if(ext) idx=1;
          8'h6b: if(ext) idx=2;
          8'h74: if(ext) idx=3;
          8'h29: idx=4;
          8'h5a: idx=5;
          8'h2d: idx=6;
          8'h1d: idx=7;
          8'h1b: idx=8;
          8'h1c: idx=9;
          8'h23: idx=10;
          8'h4d: idx=11;
          8'h22: idx=12;
          8'h15: idx=13;
          8'h24: idx=14;
          8'h76: idx=15;
          8'h1a: idx=16;
          8'h21: idx=17;
          default: idx=31;
        endcase
    end
    always @(posedge clk) begin
        cs <= {cs[1:0],ps2_clk};
        ds <= {ds[1:0],ps2_data};
        press <= 18'b0;
        received <= 1'b0;
        valid <= 1'b0;
        if(rst) begin
            bitno<=0; timeout<=0; ext<=0; breaking<=0;
            held<=0;
        end else begin
            if(cs[2:1]==2'b10) begin
                timeout<=0;
                frame[bitno]<=ds[2];
                if(bitno==10) begin
                    bitno<=0;
                    // start=0 stop=1, odd parity over 8 data + parity.
                    if(frame[0]==0 && ds[2] && (^frame[9:1])) begin
                        code<=frame[8:1];valid<=1'b1;
                    end
                end else bitno<=bitno+1'b1;
            end else if(timeout<20'd500000) timeout<=timeout+1'b1;
            else bitno<=0;
            if(valid) begin
                received<=1'b1;
                if(code==8'he0) ext<=1'b1;
                else if(code==8'hf0) breaking<=1'b1;
                else begin
                    if(idx<18) begin
                        if(!breaking && !held[idx]) press[idx]<=1'b1;
                        held[idx]<=!breaking;
                    end
                    breaking<=1'b0;
                    ext<=1'b0;
                end
            end
        end
    end
endmodule
