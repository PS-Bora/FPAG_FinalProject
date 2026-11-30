`timescale 1ns / 1ps
module tb_v14_cars;
    reg clk, leftward;
    reg [6:0] col;
    reg [5:0] line;
    wire [9:0] scan_x;
    // Place a two-tile bus across ring slots 31 and 0; leave slot 1 empty.
    // At col 96 the next vehicle occupies slot 2.
    assign scan_x=10'd180+col-16-(line[5] ? 0 : 32)+line[4:0];
    wire [11:0] actual,expected_art;
    wire [9:0] foot;
    scenery_lane u_lane(scan_x,line[4:0],!line[5],3'd1,32'h80000001,
        32'h00000004,10'd212,!leftward,9'd0,actual,foot,clk,);
    wire [2:0] kind;
    assign kind=(col<64) ? (leftward ? 5 : 2) : (leftward ? 6 : 3);
    scenery_rom u_expected(kind,col<64 ? col[5:0] : {1'b0,col[4:0]},line,expected_art);
    integer errors,samples;
    initial begin clk=0; col=0; line=0; leftward=0; errors=0; samples=0; end
    always #5 clk=~clk;
    always @(posedge clk) begin
        samples=samples+1;
        if (actual!==(col>=64 && col<96 ? 12'd0 : expected_art)) errors=errors+1;
        if (col==127) begin
            if (line==63 && leftward) begin
                if (errors!=0) $display("FAIL vehicle addressing");
                $display("tb_v14_cars complete errors=%d samples=%d",errors,samples);
                $finish;
            end
            if (line==63) leftward<=1;
            line<=line+1'b1;
        end
        col<=col+1'b1;
    end
endmodule
