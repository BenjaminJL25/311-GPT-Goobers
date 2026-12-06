// Nexys 4 DDR USB-A HOST (J5) keyboard -> onboard HID bridge -> PS/2 set 2.
// Held is asserted between make/break, press pulses only on the first make.
// Keys: 0 Up,1 Down,2 Left,3 Right,4 Space,5 Enter,6 R,7 W,8 S,
// 9 A,10 D,11 P,12 X,13 Q,14 E,15 Esc,16 Z,17 C.
module ps2_keyboard(
    input wire clk, rst, ps2_clk, ps2_data,
    output reg [17:0] held = 0,
    output reg [17:0] press = 0,
    output reg received = 0,
    output reg [7:0] ascii = 0, output reg ascii_valid = 0
);
    (* ASYNC_REG = "TRUE" *) reg [2:0] cs = 3'b111, ds = 3'b111;
    reg [10:0] frame = 11'h7ff;
    reg [3:0] bitno = 0;
    reg [19:0] timeout = 0;
    reg ext = 0, breaking = 0;
    reg [7:0] code = 0;
    reg valid = 0;
    reg [4:0] idx;
    reg [7:0] decoded;
    always @* begin
      decoded=0;
      if(!ext) case(code)
        8'h1c: decoded=8'd97;
        8'h32: decoded=8'd98;
        8'h21: decoded=8'd99;
        8'h23: decoded=8'd100;
        8'h24: decoded=8'd101;
        8'h2b: decoded=8'd102;
        8'h34: decoded=8'd103;
        8'h33: decoded=8'd104;
        8'h43: decoded=8'd105;
        8'h3b: decoded=8'd106;
        8'h42: decoded=8'd107;
        8'h4b: decoded=8'd108;
        8'h3a: decoded=8'd109;
        8'h31: decoded=8'd110;
        8'h44: decoded=8'd111;
        8'h4d: decoded=8'd112;
        8'h15: decoded=8'd113;
        8'h2d: decoded=8'd114;
        8'h1b: decoded=8'd115;
        8'h2c: decoded=8'd116;
        8'h3c: decoded=8'd117;
        8'h2a: decoded=8'd118;
        8'h1d: decoded=8'd119;
        8'h22: decoded=8'd120;
        8'h35: decoded=8'd121;
        8'h1a: decoded=8'd122;
        8'h45: decoded=8'd48;
        8'h16: decoded=8'd49;
        8'h1e: decoded=8'd50;
        8'h26: decoded=8'd51;
        8'h25: decoded=8'd52;
        8'h2e: decoded=8'd53;
        8'h36: decoded=8'd54;
        8'h3d: decoded=8'd55;
        8'h3e: decoded=8'd56;
        8'h46: decoded=8'd57;
        8'h29: decoded=8'd32;
        8'h5a: decoded=13;
        8'h05: decoded=8'h81;
        8'h66: decoded=8;
        8'h49: decoded=46;
        8'h41: decoded=44;
        8'h4a: decoded=63;
        default: decoded=0;
      endcase
    end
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
        ascii_valid<=0;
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
            else if(bitno!=0) begin bitno<=0;ext<=0;breaking<=0;end
            if(valid) begin
                received<=1'b1;
                if(code==8'he0) ext<=1'b1;
                else if(code==8'hf0) breaking<=1'b1;
                else begin
                    if(!breaking && decoded!=0) begin ascii<=decoded; ascii_valid<=1; end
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
