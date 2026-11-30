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
    reg land,extended,retired,edge_on;
    reg platform; reg [11:0] test_sprite;
    vga_renderer u_renderer(x,y,state,difficulty,player_x,player_top,terrain,object_on,small_car_on,warning_on,
        row_pixel,object_pixel,started,dig3,dig2,dig1,dig0,rank_index,rank_score,rank_valid,rgb,rank_game,cpu_visible,cpu_x,cpu_top,caught,land,lift,{2'b0,x},lane_style,extended,test_sprite,10'd40,platform,retired,edge_on);
    reg [2:0] art_kind;
    wire [11:0] art;
    scenery_rom u_art(art_kind,6'd16,6'd40,art);
    reg [9:0] rail_x;
    reg [4:0] rail_y;
    reg roof;
    reg [8:0] train_time;
    wire [11:0] rail_rgb;
    wire [9:0] rail_foot;
    scenery_lane u_rail(rail_x,rail_y,roof,3'd3,32'd0,32'd0,10'd0,1'b0,
        train_time,rail_rgb,rail_foot,1'b0,);
    initial begin
        land=1; extended=0; retired=0; edge_on=0; platform=0; test_sprite=0;
        lane_style=4'b1111; lift=0; rank_game=0; cpu_visible=0; caught=0; cpu_x=300; cpu_top=192;
        x=100; y=200; player_x=336; player_top=448;
        state=1; difficulty=0; terrain=1; object_on=1; small_car_on=0; warning_on=0;
        started=1; rank_valid=0; row_pixel=20; object_pixel=10;
        dig3=0; dig2=0; dig1=0; dig0=0; rank_index=0; rank_score=0;
        #10 if (rgb!=12'h445) $display("FAIL road");
        roof=1; rail_y=10; rail_x=298; train_time=125;
        #1 if (rail_rgb!==12'hF32) $display("FAIL raised red signal");
        rail_y=18; rail_x=306; train_time=0;
        #1 if (rail_rgb!==12'h3E5) $display("FAIL raised green signal");
        terrain=4; x=100; object_on=1; row_pixel=10;
        #10 if (rgb!=12'h5B3) $display("FAIL leaf");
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
        art_kind=1; #1 if (art!==12'h264) $display("FAIL sprite 1");
        art_kind=2; #1 if (art!==12'hC71) $display("FAIL sprite 2");
        art_kind=3; #1 if (art!==12'h247) $display("FAIL sprite 3");
        art_kind=4; #1 if (art!==12'h854) $display("FAIL sprite 4");
        // Same carriage column, roof above the rail row and wheels at its foot.
        train_time=226; roof=1; rail_x=283; rail_y=26;
        #1 if (rail_rgb!==12'hCCA) $display("FAIL raised train roof");
        roof=0; rail_x=305; rail_y=16;
        #1 if (rail_rgb!==12'h334) $display("FAIL train wheel");
        train_time=179;
        #1 if (rail_rgb!==0) $display("FAIL train before arrival");
        train_time=276;
        #1 if (rail_rgb!==0) $display("FAIL train after departure");
        // The head and both feet stay above a platform; upright scenery can occlude them.
        state=1; difficulty=0; player_x=300; player_top=190; cpu_visible=0;
        test_sprite=12'h854; platform=1; x=300; y=202;
        #1 if (rgb!==12'hFFF) $display("FAIL log through player head");
        x=305; y=214;
        #1 if (rgb!==12'hF92) $display("FAIL log through player foot");
        platform=0;
        #1 if (rgb!==12'h854) $display("FAIL upright scenery depth");
        // Train crosses the lit post at col 336 (front=368, train column=96).
        roof=0; rail_y=16; rail_x=336; train_time=226;
        #1 if (rail_rgb!==u_rail.train_rgb || rail_rgb===0) $display("FAIL train crossing post");
        // Uniform neighbouring grass tiles, one dot and a two-pixel gap.
        test_sprite=0; player_x=500; x=33; y=250; terrain=0;
        row_pixel=0; object_pixel=1;
        #1 if (rgb!==12'h563) $display("FAIL grass dot");
        x=34; #1 if (rgb!==12'h684) $display("FAIL dot gap");
        x=35; lane_style[3]=!lane_style[3];
        #1 if (rgb!==12'h684) $display("FAIL alternating grass");
        // Both diagonal families must survive a skipped zero on the right.
        x=501; y=120; row_pixel=1;
        #1 if (rgb!==12'h563) $display("FAIL upper right grass crossing");
        y=121; #1 if (rgb!==12'h684) $display("FAIL two-pixel thick edge");
        x=513; y=330; row_pixel=16;
        #1 if (rgb!==12'h563) $display("FAIL lower right grass crossing");
        x=514; #1 if (rgb!==12'h684) $display("FAIL right grass dot gap");
        land=0; extended=1; retired=1;
        #1 if (rgb!==12'h342) $display("FAIL retired grass");
        test_sprite=12'hA86;
        #1 if (rgb!==12'h543) $display("FAIL retired object");
        edge_on=1;
        #1 if (rgb!==12'h243) $display("FAIL exit boundary");
        $display("tb_render complete: check FAIL messages");
        $finish;
    end
endmodule
