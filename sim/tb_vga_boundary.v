`timescale 1ns / 1ps
module tb_vga_boundary;
    reg clk_board, rst;
    wire [7:0] key_io;
    wire [3:0] r,g,b,led;
    wire vsync,hsync,cat;
    wire [6:0] ssd;
    reg committed, active_commit;
    top u_top(clk_board,rst,key_io,r,g,b,vsync,hsync,ssd,cat,led);
    assign key_io[7:4]=4'b1111;
    always #4 clk_board=~clk_board;
    always @(posedge u_top.clk) begin
        if (!u_top.rst && u_top.u_graph.u_game.frame_commit) begin
            committed<=1;
            active_commit<=u_top.video_on;
        end
    end
    initial begin
        clk_board=0; rst=1; committed=0; active_commit=0;
        #1000 rst=0;
        #100001;
        if (u_top.rst !== 1'b0 || u_top.locked !== 1'b1) $display("FAIL MMCM lock");
        u_top.u_sync_mod.c_h=639;
        u_top.u_sync_mod.c_v=479;
        #1;
        if (u_top.video_on !== 1'b1 || u_top.u_graph.frame_tick !== 1'b1) $display("FAIL VGA last pixel");
        #250;
        if (committed !== 1'b1 || active_commit !== 1'b0 ||
            u_top.u_graph.u_game.train_count !== 9'd1) $display("FAIL VGA boundary commit");
        $display("VGA boundary test complete");
        $finish;
    end
endmodule
