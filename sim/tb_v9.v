`timescale 1ns / 1ps
module tb_v9;
    reg clk,rst;
    reg [9:0] x,y;
    reg [4:0] key;
    wire [11:0] rgb;
    wire [6:0] ssd;
    wire cat;
    wire [3:0] led;
    reg [31:0] cars,blue;
    reg rightward;
    reg [6:0] sample_bits;
    reg [2:0] level;
    wire [31:0] next_cars,next_blue;
    reg [86:0] snapshot;
    graph_mod u_graph(clk,rst,x,y,key,key,rgb,ssd,cat,led);
    traffic_step u_traffic(cars,blue,rightward,sample_bits,level,next_cars,next_blue);
    always #10 clk=~clk;
    initial begin
        clk=0; rst=1; x=0; y=0; key=0;
        cars=0; blue=0; rightward=1; level=0; sample_bits=7'h63;
        #20 rst=0;
        #1 if (next_cars[26] || next_blue[26]) $display("FAIL low density");
        level=6;
        #1 if (!next_cars[26] || next_blue[26]) $display("FAIL larger car at high score");
        sample_bits=7'h70;
        #1 if (next_cars[26] || !next_blue[26]) $display("FAIL small car");
        cars[26]=1;
        #1 if (!next_cars[26] || !next_cars[27]) $display("FAIL complete large car");
        cars[27]=1;
        #1 if (next_cars[26] || next_blue[26]) $display("FAIL car clearance");
        rightward=0; cars[27]=0;
        #1 if (!next_cars[26] || !next_cars[25]) $display("FAIL leftward complete car");
        // Write one distinct score per mode through the common record pulse.
        @(negedge clk);
        force u_graph.record_score=1;
        u_graph.u_game.difficulty=0; u_graph.u_game.dig0=1;
        #20;
        u_graph.u_game.difficulty=1; u_graph.u_game.dig0=2;
        #20;
        u_graph.u_game.difficulty=3; u_graph.u_game.dig0=4;
        #20;
        u_graph.u_game.difficulty=4; u_graph.u_game.dig0=5;
        #20;
        u_graph.u_game.difficulty=2; u_graph.u_game.dig0=3;
        #20;

        release u_graph.record_score;
        u_graph.u_game.state=5;
        x=639; y=479; key=5'h11;
        #20 x=172; y=176; key=0;
        #1 if (u_graph.rank_mode!==0 || !u_graph.rank_valid || u_graph.rank_score!==16'h0001 || rgb!==12'hFD4)
            $display("FAIL mode 1 scores or crown");
        #99;
        x=639; y=479; key=5'h12;
        #20 x=172; y=176; key=0;
        #1 if (u_graph.rank_mode!==1 || !u_graph.rank_valid || u_graph.rank_score!==16'h0002 || rgb!==12'hFD4)
            $display("FAIL mode 2 scores or crown");
        #99;
        x=639; y=479; key=5'h13;
        #20 x=172; y=176; key=0;
        #1 if (u_graph.rank_mode!==3 || !u_graph.rank_valid || u_graph.rank_score!==16'h0004 || rgb!==12'hFD4)
            $display("FAIL mode 3 scores or crown");
        #99;
        x=639; y=479; key=5'h14;
        #20 x=172; y=176; key=0;
        #1 if (u_graph.rank_mode!==4 || !u_graph.rank_valid || u_graph.rank_score!==16'h0005 || rgb!==12'hFD4)
            $display("FAIL mode 4 scores or crown");
        #99;
        x=639; y=479; key=5'h15;
        #20 x=172; y=176; key=0;
        #1 if (u_graph.rank_mode!==2 || !u_graph.rank_valid || u_graph.rank_score!==16'h0003 || rgb!==12'hFD4)
            $display("FAIL mode 5 scores or crown");
        #99;

        // Preview at world (336,-40), then scroll the same planned lane into row 0.
        u_graph.u_game.state=1; u_graph.u_game.started=1;
        u_graph.u_game.preview[0]=2;
        u_graph.u_game.player_y=3; u_graph.u_game.player_x=336;
        x=320; y=220;
        #1 if (u_graph.terrain!==2 || u_graph.object_on!==0 || u_graph.small_car_on!==0)
            $display("FAIL empty upcoming river");
        @(negedge clk);
        u_graph.u_game.player_y=3; u_graph.u_game.player_x=336;
        u_graph.u_game.kind[3]=0; u_graph.u_game.mask[3]=0;
        u_graph.u_game.kind[15]=1; u_graph.u_game.offset[15]=30;
        u_graph.u_game.direction[15]=1; u_graph.u_game.mask[15]=3;
        x=639; y=479;
        #20 u_graph.u_game.player_y=3; u_graph.u_game.player_x=336;
        x=320; y=220;
        #100;
        snapshot=u_graph.u_game.exit_row;
        if (u_graph.u_game.departing_valid!==1 || u_graph.u_game.offset[15]!==0 ||
            u_graph.u_game.mask[15][2:1]!==2'b11) $display("FAIL freeze at tile crossing");
        u_graph.u_game.scroll_px=30;
        x=639; y=479;
        #20 u_graph.u_game.player_y=3; u_graph.u_game.player_x=336;
        x=320; y=220;
        #100;
        if (u_graph.u_game.kind[0]!==2 || u_graph.u_game.history_count!==1 ||
            u_graph.u_game.history[0]!==snapshot) $display("FAIL scroll preview or frozen lane");
        $display("tb_v9 complete");
        $finish;
    end
endmodule
