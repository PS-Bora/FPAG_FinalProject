`timescale 1ns / 1ps
module tb_progress;
    reg clk,rst,frame_tick;
    reg [4:0] key,command;
    reg [9:0] x,y;
    wire [2:0] state,terrain;
    wire [2:0] difficulty;
    wire [1:0] rank_game;
    wire [9:0] player_x,player_top,cpu_x,cpu_top;
    wire [3:0] player_y,dig3,dig2,dig1,dig0,rank_scroll;
    wire object_on,small_car_on,warning_on,started,record_score,cpu_visible,caught;
    wire [4:0] row_pixel,object_pixel;
    game_core u_game(clk,rst,frame_tick,key,command,x,{2'b0,y},state,difficulty,
        player_x,player_y,player_top,terrain,object_on,small_car_on,warning_on,row_pixel,object_pixel,
        started,rank_scroll,record_score,dig3,dig2,dig1,dig0,rank_game,cpu_visible,cpu_x,cpu_top,caught,,,,);
    always #20 clk=~clk;
    initial begin
        clk=0; rst=1; frame_tick=0; key=0; command=0; x=0; y=0;
        #80 rst=0;
        // 점수 구간 경계와 확률 비교.
        u_game.random_reg=16'h0003;
        #10;
        if (u_game.chance_level!=0 || u_game.new_fast || u_game.new_dense || u_game.new_short) $display("FAIL zero score");
        if (u_game.new_mask!==u_game.seed_cars || u_game.new_blue!==u_game.seed_blue) $display("FAIL sparse road");
        if (u_game.speed[10]!=2 || u_game.speed[3]!=1 || u_game.speed[5]!=0) $display("FAIL initial speed");
        u_game.dig3=0; u_game.dig2=0; u_game.dig1=2; u_game.dig0=9;
        #10 if (u_game.chance_level!=0) $display("FAIL 29 score");
        u_game.dig3=0; u_game.dig2=0; u_game.dig1=3; u_game.dig0=0;
        #10 if (u_game.chance_level!=1) $display("FAIL 30 score");
        u_game.dig3=0; u_game.dig2=0; u_game.dig1=5; u_game.dig0=9;
        #10 if (u_game.chance_level!=1) $display("FAIL 59 score");
        u_game.dig3=0; u_game.dig2=0; u_game.dig1=6; u_game.dig0=0;
        #10 if (u_game.chance_level!=2) $display("FAIL 60 score");
        u_game.dig3=0; u_game.dig2=0; u_game.dig1=9; u_game.dig0=0;
        #10 if (u_game.chance_level!=3) $display("FAIL 90 score");
        u_game.dig3=0; u_game.dig2=1; u_game.dig1=2; u_game.dig0=0;
        #10 if (u_game.chance_level!=4) $display("FAIL 120 score");
        u_game.dig3=0; u_game.dig2=1; u_game.dig1=5; u_game.dig0=0;
        #10 if (u_game.chance_level!=5) $display("FAIL 150 score");
        u_game.dig3=0; u_game.dig2=1; u_game.dig1=7; u_game.dig0=9;
        #10 if (u_game.chance_level!=5) $display("FAIL 179 score");
        u_game.dig3=0; u_game.dig2=1; u_game.dig1=8; u_game.dig0=0;
        #10 if (u_game.chance_level!=6) $display("FAIL 180 score");
        u_game.dig3=9; u_game.dig2=9; u_game.dig1=9; u_game.dig0=9;
        #10 if (u_game.chance_level!=6) $display("FAIL 9999 score");
        u_game.random_reg=16'h0003;
        #10 if (!u_game.new_fast || !u_game.new_dense || !u_game.new_short || u_game.new_mask!==u_game.seed_cars) $display("FAIL dense fast");
        // Top row ROAD/RIVER can continue up to eight, then GRASS.
        u_game.preview[19]=1; u_game.run_length=7; u_game.random_reg=16'h0010;
        #10 if (u_game.queued_kind!=1) $display("FAIL road 8");
        u_game.run_length=8;
        #10 if (u_game.queued_kind!=0) $display("FAIL road cap");
        u_game.preview[19]=2; u_game.preview[0]=2; u_game.run_length=7;
        #10 if (u_game.queued_kind!=2 || u_game.new_mask!=20'h66798) $display("FAIL river 8 short");
        u_game.run_length=8;
        #10 if (u_game.queued_kind!=0) $display("FAIL river cap");
        u_game.preview[19]=0; u_game.random_reg=16'hE005;
        #10 if (u_game.queued_kind!=2 || u_game.new_short || u_game.new_mask!=20'h79E66) $display("FAIL long logs");
        u_game.random_reg=16'h0005;
        #10 if (!u_game.new_short || u_game.new_mask!=20'h66798) $display("FAIL short logs");
        u_game.random_reg=16'h3F03;
        #10 if (u_game.new_fast || u_game.new_dense) $display("FAIL probability cap");
        // Test independence: speed sample 0, density sample 7.
        u_game.random_reg=16'h3803;
        #10 if (!u_game.new_fast || u_game.new_dense) $display("FAIL independent samples");
        // Test real lane speeds with stored fast flag.
        u_game.lane_fast[10]=1; u_game.lane_fast[3]=1; u_game.lane_fast[5]=1;
        #10 if (u_game.speed[10]!=4 || u_game.speed[3]!=3 || u_game.speed[5]!=0) $display("FAIL fast lane speed");
        // Simulate entering a static leaf after having a non-grid X position.
        // Set up on negedge; do not race the DUT's posedge.
        rst=1;
        #80;
        @(negedge clk); rst=0;
        #1;
        u_game.state=1; u_game.started=1; u_game.player_y=6; u_game.player_x=329;
        frame_tick=1; command=5'h18;
        #40 frame_tick=0; command=0;
        #160;
        #1;
        if (state!=1 || player_y!=5 || player_x!=336 || u_game.offset[5]!=0) $display("FAIL enter leaf");
        frame_tick=1;
        #40 frame_tick=0;
        #160;
        #1;
        if (state!=1 || player_x!=336 || u_game.offset[5]!=0) $display("FAIL leaf drift");
        frame_tick=1; command=5'h1E;
        #40 frame_tick=0; command=0;
        #160;
        #1;
        if (state!=3) $display("FAIL water collision");
        // 통나무에서 초원으로 이동할 때 중심을 정렬한 뒤 충돌을 검사한다.
        u_game.state=1; u_game.started=1; u_game.player_y=8; u_game.player_x=319;
        u_game.kind[8]=2; u_game.mask[8]=20'hFFFFF;
        u_game.kind[7]=0; u_game.mask[7]=0;
        command=5'h18; frame_tick=1;
        #40 frame_tick=0; command=0;
        #161;
        if (player_y!==7 || player_x!==304 || state!==1) $display("FAIL log dismount center");
        // The signal blocks a walking body, even with no active train.
        u_game.player_y=9; u_game.player_x=336; u_game.train_count=0;
        u_game.kind[8]=3; u_game.frame_command=5'h18;
        #1 if (u_game.move_y!==9 || u_game.move_distance!==u_game.distance)
            $display("FAIL player entered signal");
        u_game.cpu_y=9; u_game.cpu_x=336;
        #1 if (u_game.safe_up!==0) $display("FAIL CPU entered signal");
        u_game.player_x=304; u_game.cpu_x=304;
        #1 if (u_game.move_y!==8 || u_game.safe_up!==1)
            $display("FAIL empty rail next to signal");
        u_game.player_y=8; u_game.frame_command=5'h1E;
        #1 if (u_game.move_x!==304) $display("FAIL sideways into signal");
        $display("tb_progress complete: check FAIL messages");
        $finish;
    end
endmodule
