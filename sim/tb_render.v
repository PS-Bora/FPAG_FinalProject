`timescale 1ns / 1ps
module tb_render;
    reg [9:0] x,y,player_x,player_top;
    reg [2:0] state,terrain;
    reg [2:0] difficulty;
    reg [1:0] rank_game;
    reg cpu_visible,caught;
    reg [9:0] cpu_x,cpu_top;
    reg object_on,small_car_on,warning_on,started,rank_valid;
    reg [4:0] row_pixel,object_pixel;
    reg [3:0] dig3,dig2,dig1,dig0,rank_index;
    reg [15:0] rank_score;
    reg [3:0] lift,lane_style;
    wire [11:0] rgb;
    vga_renderer u_renderer(x,y,state,difficulty,player_x,player_top,terrain,object_on,small_car_on,warning_on,
        row_pixel,object_pixel,started,dig3,dig2,dig1,dig0,rank_index,rank_score,rank_valid,rgb,rank_game,cpu_visible,cpu_x,cpu_top,caught,1'b1,lift,x,lane_style,1'b0);
    initial begin
        lane_style=4'b1111; lift=0; rank_game=0; cpu_visible=0; caught=0; cpu_x=300; cpu_top=192;
        x=100; y=200; player_x=336; player_top=448;
        state=1; difficulty=0; terrain=1; object_on=1; small_car_on=0; warning_on=0;
        started=1; rank_valid=0; row_pixel=20; object_pixel=10;
        dig3=0; dig2=0; dig1=0; dig0=0; rank_index=0; rank_score=0;
        #10 if (rgb!=12'hE94) $display("FAIL orange car");
        object_on=0; small_car_on=1;
        #10 if (rgb!=12'h39D) $display("FAIL blue car");
        terrain=3; small_car_on=0; x=320; row_pixel=8; warning_on=1;
        #10 if (rgb!=12'hF22) $display("FAIL red signal");
        x=100;
        #10 if (rgb==12'hF22) $display("FAIL whole row red");
        x=320; row_pixel=19; warning_on=0;
        #10 if (rgb!=12'h2F3) $display("FAIL green signal");
        terrain=4; x=100; object_on=1; row_pixel=10;
        #10 if (rgb!=12'h6E4) $display("FAIL leaf");
        // HUD D: PAUSE begins at column 30 (x=480), at y=32.
        state=1; difficulty=0; x=480; y=38;
        #10 if (u_renderer.char_addr!=7'h44 || !u_renderer.panel_on) $display("FAIL pause HUD D");
        x=240;
        #10 if (u_renderer.char_addr!=7'h4D) $display("FAIL general mode HUD");
        x=300; y=208; cpu_visible=1;
        #10 if (rgb!=12'h26F) $display("FAIL blue chicken");
        player_x=300; player_top=190;
        #1 if (rgb!==12'h26F) $display("FAIL nearer CPU depth");
        player_top=194;
        #1 if (rgb!==12'hFFF) $display("FAIL nearer human depth");
        cpu_visible=0; y=194; lift=8;
        #1 if (!u_renderer.player_on) $display("FAIL raised sprite");
        lift=0;
        #1 if (u_renderer.player_on) $display("FAIL grounded sprite");
        state=5; rank_game=1; x=10*16; y=32;
        #10 if (u_renderer.char_addr!=7'h47) $display("FAIL game 2 rank title");
        state=3; terrain=2; x=20; y=420; object_on=1;
        row_pixel=14; object_pixel=1; lane_style=4'b1000;
        #1 if (rgb!==12'hB85) $display("FAIL continuous log top or obscured background");
        lane_style=4'b1010;
        #1 if (rgb!==12'hA74) $display("FAIL log end grain");
        object_pixel=10; lane_style=0;
        #1 if (rgb!==12'h754) $display("FAIL log side");
        terrain=1; small_car_on=1; row_pixel=24; object_pixel=6; lane_style=4'b0011;
        #1 if (rgb!==12'h223) $display("FAIL car wheel");
        $display("tb_render complete: check FAIL messages");
        $finish;
    end
endmodule
