`timescale 1ns / 1ps
// Compare the physical VGA outputs, including both syncs and blanking,
// with the same pixel before the four register stages.
module tb_v14_scan;
    parameter RIDING=0;
    reg clk_board,rst;
    wire [7:0] key_io;
    wire [3:0] r,g,b,led;
    wire vs,hs,cat;
    wire [6:0] ssd;
    top u_top(clk_board,rst,key_io,r,g,b,vs,hs,ssd,cat,led);
    assign key_io[7:4]=4'b1111;
    wire [11:0] reference_rgb;
    graph_mod u_reference(u_top.clk,u_top.rst,u_top.x,u_top.y,
        u_top.key,u_top.key_pulse,reference_rgb,,,);
    reg [17:0] first,second,third,fourth;
    reg [3:0] valid;
    reg capturing;
    integer fd,errors,pixels,clocks;
    wire first_pixel,last_pixel;
    assign first_pixel=u_top.video_on && u_top.x==0 && u_top.y==0;
    assign last_pixel=u_top.u_sync_mod.c_h==799 && u_top.u_sync_mod.c_v==523;
    always #4 clk_board=~clk_board;
    initial begin
        clk_board=0; rst=1; errors=0; pixels=0; clocks=0; capturing=0;
        fd=$fopen("v14_frame.hex","w");
        force u_top.u_graph.u_game.state=1; force u_reference.u_game.state=1;
        force u_top.u_graph.u_game.player_y=(RIDING ? 3 : 9); force u_reference.u_game.player_y=(RIDING ? 3 : 9);
        force u_top.u_graph.u_game.started=1; force u_reference.u_game.started=1;
        force u_top.u_graph.u_game.train_count=(RIDING ? 226 : 140); force u_reference.u_game.train_count=(RIDING ? 226 : 140);
        #1000 rst=0;
        @(negedge u_top.rst);
        // Exercise a leftward road (10) and a rightward road (1) in this frame.
        u_top.u_graph.u_game.direction[10]=0;
        u_reference.u_game.direction[10]=0;
        #40000000 $display("FAIL scan timeout"); $finish;
    end
    always @(posedge u_top.clk or posedge u_top.rst) begin
        if (u_top.rst) valid<=0;
        else begin
            valid<={valid[2:0],1'b1};
            first<={first_pixel,last_pixel,u_top.video_on,u_top.scan_vs,u_top.scan_hs,1'b0,
                   (u_top.video_on ? reference_rgb : 12'd0)};
            second<=first; third<=second; fourth<=third;
        end
    end
    always @(negedge u_top.clk) begin
        if (valid==15) begin
            if (fourth[17]) capturing=1;
            if (capturing) begin
                clocks=clocks+1;
                if ({vs,hs,r,g,b}!=={fourth[14:13],fourth[11:0]} ||
                    (^fourth[11:0])===1'bx) errors=errors+1;
                if (fourth[15]) begin pixels=pixels+1; $fdisplay(fd,"%03h",{r,g,b}); end
                if (fourth[16]) begin
                    $fclose(fd);
                    if (errors!=0 || pixels!=307200 || clocks!=419200)
                        $display("FAIL scan errors=%d pixels=%d clocks=%d",errors,pixels,clocks);
                    $display("tb_v14_scan complete errors=%d pixels=%d clocks=%d",errors,pixels,clocks);
                    $finish;
                end
            end
        end
    end
endmodule
