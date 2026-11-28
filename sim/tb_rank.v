`timescale 1ns / 1ps
module tb_rank;
    reg clk,rst,record;
    reg [15:0] score;
    reg [3:0] read_index;
    wire [15:0] read_score;
    wire valid;
    rank_table u_rank(clk,rst,record,score,read_index,read_score,valid);
    always #20 clk=~clk;
    initial begin
        clk=0; rst=1; record=0; score=0; read_index=0;
        #80 rst=0;
        if (valid) $display("FAIL empty");
        record=1; score=16'h0010;
        #40 score=16'h0020;
        #40 score=16'h0005;
        #40 score=16'h0020;
        #40 record=0;
        #40 if (!valid || read_score!=16'h0020) $display("FAIL rank 1");
        read_index=1;
        #40 if (!valid || read_score!=16'h0020) $display("FAIL rank 2");
        read_index=2;
        #40 if (!valid || read_score!=16'h0010) $display("FAIL rank 3");
        read_index=3;
        #40 if (!valid || read_score!=16'h0005) $display("FAIL rank 4");
        read_index=4;
        #40 if (valid) $display("FAIL rank empty");
        $display("tb_rank complete: check FAIL messages");
        $finish;
    end
endmodule
