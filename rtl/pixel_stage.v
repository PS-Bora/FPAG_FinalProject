// PIPE=0 exposes the same combinational sample to the unit benches.
module pixel_stage(clk,d,q);
    parameter WIDTH=1, PIPE=1;
    input clk;
    input [WIDTH-1:0] d;
    output [WIDTH-1:0] q;
    reg [WIDTH-1:0] sample;
    always @(posedge clk) sample<=d;
    assign q=PIPE ? sample : d;
endmodule
