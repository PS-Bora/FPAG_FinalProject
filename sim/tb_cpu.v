`timescale 1ns / 1ps
module tb_cpu;
    reg clk,rst,frame_tick;
    reg [4:0] key,command;
    reg [9:0] x,y;
    wire [2:0] state,terrain;
    wire [1:0] difficulty,rank_game;
    wire [9:0] player_x,player_top,cpu_x,cpu_top;
    wire [3:0] player_y,dig3,dig2,dig1,dig0,rank_scroll;
    wire object_on,small_car_on,warning_on,started,record_score,cpu_visible,caught;
    wire [4:0] row_pixel,object_pixel;
    game_core u_game(clk,rst,frame_tick,key,command,x,y,state,difficulty,
        player_x,player_y,player_top,terrain,object_on,small_car_on,warning_on,row_pixel,object_pixel,
        started,rank_scroll,record_score,dig3,dig2,dig1,dig0,rank_game,cpu_visible,cpu_x,cpu_top,caught);
    always #20 clk=~clk;
    initial begin
        clk=0; rst=1; frame_tick=0; key=0; command=0; x=0; y=0;
        #80 rst=0;
        // Simulation-only setup: player ahead on grass, CPU behind.
        #1;
        u_game.state=1; u_game.difficulty=1; u_game.started=1;
        u_game.player_y=11; u_game.player_x=336;
        u_game.cpu_active=1; u_game.cpu_y=13; u_game.cpu_x=336; u_game.cpu_timer=7;
        frame_tick=1;
        #40 frame_tick=0;
        #160;
        #1 if (u_game.cpu_y!=12 || cpu_x!=336 || state!=1) $display("FAIL pursue up");
        // Obstacle directly ahead: choose a lateral detour, not the tree.
        u_game.cpu_y=13; u_game.cpu_x=336; u_game.cpu_timer=7;
        u_game.kind[12]=0; u_game.mask[12]=20'h00400;
        frame_tick=1;
        #40 frame_tick=0;
        #160;
        #1 if (u_game.cpu_y!=13 || (cpu_x!=304 && cpu_x!=368)) $display("FAIL tree detour");
        // Paused CPU should remain stationary.
        command=5'h1D; frame_tick=1;
        #40 frame_tick=0; command=0;
        #160;
        #1 if (state!=2 || cpu_visible) $display("FAIL pause");
        frame_tick=1;
        #40 frame_tick=0;
        #160;
        #1 if (u_game.cpu_y!=13 || (cpu_x!=304 && cpu_x!=368)) $display("FAIL pause freeze");
        command=5'h1B; frame_tick=1;
        #40 frame_tick=0; command=0;
        #160;
        #1 if (state!=1 || !cpu_visible) $display("FAIL resume");
        // Touch player: record the score and set capture reason.
        u_game.cpu_y=11; u_game.cpu_x=336; u_game.cpu_timer=7;
        frame_tick=1;
        #40 frame_tick=0;
        #160;
        #1 if (state!=3 || !caught) $display("FAIL capture state");
        // Restart same mode; clear capture and CPU state.
        command=5'h1C; frame_tick=1;
        #40 frame_tick=0; command=0;
        #160;
        #1 if (state!=1 || difficulty!=1 || caught || cpu_visible || started) $display("FAIL easy restart");
        u_game.state=1; u_game.difficulty=2; u_game.player_y=13;
        u_game.player_x=80; u_game.cpu_timer=7; u_game.cpu_last=0;
        u_game.kind[12]=0; u_game.mask[12]=0;
        #81 if (u_game.cpu_choice!==4) $display("FAIL smart recenter from left");
        u_game.player_x=560;
        #81 if (u_game.cpu_choice!==3) $display("FAIL smart recenter from right");
        // 다섯 칸 벽을 따라 왼쪽 끝으로 이동한 뒤 열린 앞 행으로 진입한다.
        u_game.player_x=336; u_game.player_y=13;
        u_game.kind[13]=0; u_game.mask[13]=0;
        u_game.mask[12]=20'h01F00; u_game.following_wall=0; u_game.cpu_last=1;
        u_game.cpu_timer=7;
        #80 frame_tick=1;
        #40 frame_tick=0;
        #161;
        if (player_x!==304 || player_y!==13) $display("FAIL wall traversal 304,13");
        u_game.cpu_timer=7;
        #80 frame_tick=1;
        #40 frame_tick=0;
        #161;
        if (player_x!==272 || player_y!==13) $display("FAIL wall traversal 272,13");
        u_game.cpu_timer=7;
        #80 frame_tick=1;
        #40 frame_tick=0;
        #161;
        if (player_x!==240 || player_y!==13) $display("FAIL wall traversal 240,13");
        u_game.cpu_timer=7;
        #80 frame_tick=1;
        #40 frame_tick=0;
        #161;
        if (player_x!==240 || player_y!==12) $display("FAIL wall traversal 240,12");
        $display("tb_cpu complete: check FAIL messages");
        $finish;
    end
endmodule
