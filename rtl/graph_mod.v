module graph_mod(clk,rst,x,y,key,key_pulse,rgb,ssd,ssdcat,led);
    parameter SCROLL_FRAMES=384;
    input clk,rst;
    input [9:0] x,y;
    input [4:0] key,key_pulse;
    output [11:0] rgb;
    output [6:0] ssd;
    output ssdcat;
    output [3:0] led;
    wire frame_tick,object_on,small_car_on,warning_on,started,record_score,rank_valid;
    wire [4:0] command,row_pixel,object_pixel;
    wire [2:0] state,terrain;
    wire [1:0] difficulty,rank_game;
    wire cpu_visible,caught;
    wire [9:0] cpu_x,cpu_top;
    wire [9:0] player_x,player_top;
    wire [3:0] player_y,dig3,dig2,dig1,dig0,rank_scroll,rank_index;
    wire [15:0] rank_score, human_rank_score;
    reg [15:0] smart_best;
    wire [15:0] current_score;
    assign current_score={dig3,dig2,dig1,dig0};
    // Smart 기록은 사람의 기존 순위와 분리하여 저장.
    always @(posedge clk or posedge rst) begin
        if (rst) smart_best<=0;
        else if (record_score && difficulty==2 && current_score>smart_best) smart_best<=current_score;
    end
    assign rank_score=(difficulty==2 && state==3) ? smart_best : human_rank_score;
    wire rank_valid_raw;
    assign frame_tick=(x==639 && y==479);
    assign rank_index=rank_scroll+y[8:5]-4'd5;
    input_ctrl u_input(clk,rst,frame_tick,key,key_pulse,command);
    game_core #(.SCROLL_FRAMES(SCROLL_FRAMES)) u_game(clk,rst,frame_tick,key,command,x,y,state,difficulty,
        player_x,player_y,player_top,terrain,object_on,small_car_on,warning_on,row_pixel,object_pixel,
        started,rank_scroll,record_score,dig3,dig2,dig1,dig0,rank_game,cpu_visible,cpu_x,cpu_top,caught);
    rank_table u_rank(clk,rst,(record_score && difficulty!=2),current_score,rank_index,human_rank_score,rank_valid_raw);
    assign rank_valid=(rank_game==0 && rank_valid_raw);
    vga_renderer u_renderer(x,y,state,difficulty,player_x,player_top,terrain,object_on,small_car_on,warning_on,
        row_pixel,object_pixel,started,dig3,dig2,dig1,dig0,rank_index,rank_score,rank_valid,rgb,rank_game,cpu_visible,cpu_x,cpu_top,caught);
    score_display u_score(clk,rst,dig1,dig0,ssd,ssdcat);
    assign led[0]=(state==1);
    assign led[1]=(state==2);
    assign led[2]=(state==3);
    assign led[3]=(state==0 || state==4 || state==5 || state==6);
endmodule
