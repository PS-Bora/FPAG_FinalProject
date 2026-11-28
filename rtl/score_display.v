module score_display(clk, rst, dig1, dig0, ssd, ssdcat);
    input clk, rst;
    input [3:0] dig1, dig0;
    output [6:0] ssd;
    output reg ssdcat;
    wire scan_en;
    wire [3:0] digit;
    // Approx. 1 ms per digit at 25.175 MHz.
    gen_counter_en #(.SIZE(25175)) u_scan(clk, rst, scan_en);
    always @(posedge clk or posedge rst) begin
        if (rst) ssdcat <= 0;
        else if (scan_en) ssdcat <= ~ssdcat;
    end
    assign digit = ssdcat ? dig1 : dig0;
    dec7 u_dec7(digit, ssd);
endmodule
