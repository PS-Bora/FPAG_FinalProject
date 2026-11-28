module dec7(input [3:0] dec_in, output reg [6:0] dec_out);
 // active-high abcdefg, matching existing 0 = 7'b1111110
    always @(*) begin
        case(dec_in)    // abcdefg | 7bits
            0:dec_out=7'b1111110; 
            1:dec_out=7'b0110000;
            2:dec_out=7'b1101101; 
            3:dec_out=7'b1111001;
            4:dec_out=7'b0110011; 
            5:dec_out=7'b1011011;
            6:dec_out=7'b1011111; 
            7:dec_out=7'b1110000;
            8:dec_out=7'b1111111; 
            9:dec_out=7'b1111011;
            default:dec_out=7'b0000000;
        endcase
    end
endmodule
