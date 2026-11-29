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
    wire [2:0] difficulty;
    wire [1:0] rank_game;
    wire [3:0] lane_style;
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
    // 다이아몬드 투영의 역변환. 음수는 12비트 범위 검사에서 제외한다.
    wire [11:0] world_x,world_y;
    wire land_visible;
    // Follow the player. Tile axes project to (64,16) and (0,32).
    assign world_x={2'b0,player_x}+{3'b0,x[9:1]}-12'd160;
    assign world_y={2'b0,y}+player_top+12'd16+12'd80-12'd340-{4'b0,x[9:2]};
    assign land_visible=(world_x<640 && world_y<480);
    wire [9:0] px,py,cx,cy;
    assign px=320;
    assign py=316;
    wire cpu_in_view;
    assign cpu_in_view=cpu_visible && cpu_x+11'd160>=player_x && player_x+11'd159>=cpu_x;
    assign cx=320+((cpu_x-player_x)<<1);
    assign cy=316+cpu_top-player_top+(cx>>2)-80;

    reg [9:0] prev_x,prev_top;
    reg [2:0] hop;
    wire [3:0] lift;
    assign lift=(hop==3 || hop==4) ? 8 : (hop==2 || hop==5) ? 5 : (hop!=0) ? 2 : 0;
    always @(posedge clk or posedge rst) begin
        if (rst) begin prev_x<=336; prev_top<=448; hop<=0; end
        else begin
            prev_x<=player_x; prev_top<=player_top;
            if (state!=1 && state!=2) hop<=0;
            else if (state==1) begin
                if (prev_x+11'd12<player_x || player_x+11'd12<prev_x ||
                    prev_top+11'd12<player_top || player_top+11'd12<prev_top) hop<=6;
                else if (frame_tick && hop!=0) hop<=hop-1'b1;
            end
        end
    end
    assign rank_index=rank_scroll+y[8:5]-4'd5;
    input_ctrl u_input(clk,rst,frame_tick,key,key_pulse,command);
    game_core #(.SCROLL_FRAMES(SCROLL_FRAMES)) u_game(clk,rst,frame_tick,key,command,world_x[9:0],world_y,state,difficulty,
        player_x,player_y,player_top,terrain,object_on,small_car_on,warning_on,row_pixel,object_pixel,
        started,rank_scroll,record_score,dig3,dig2,dig1,dig0,rank_game,cpu_visible,cpu_x,cpu_top,caught,lane_style);
    reg [2:0] rank_mode;
    always @(posedge clk or posedge rst) begin
        if (rst) rank_mode<=0;
        else if (state!=5) rank_mode<=0;
        else if (frame_tick && rank_game==0) begin
            case (command)
                5'h11: rank_mode<=0;
                5'h12: rank_mode<=1;
                5'h13: rank_mode<=3;
                5'h14: rank_mode<=4;
                5'h15: rank_mode<=2;
                default: begin end
            endcase
        end
    end
    wire [15:0] rank_score_0;
    wire rank_valid_0;
    rank_table u_rank(clk,rst,record_score && difficulty==0,current_score,rank_index,rank_score_0,rank_valid_0);
    wire [15:0] rank_score_1;
    wire rank_valid_1;
    rank_table u_rank_1(clk,rst,record_score && difficulty==1,current_score,rank_index,rank_score_1,rank_valid_1);
    wire [15:0] rank_score_2;
    wire rank_valid_2;
    rank_table u_rank_2(clk,rst,record_score && difficulty==2,current_score,rank_index,rank_score_2,rank_valid_2);
    wire [15:0] rank_score_3;
    wire rank_valid_3;
    rank_table u_rank_3(clk,rst,record_score && difficulty==3,current_score,rank_index,rank_score_3,rank_valid_3);
    wire [15:0] rank_score_4;
    wire rank_valid_4;
    rank_table u_rank_4(clk,rst,record_score && difficulty==4,current_score,rank_index,rank_score_4,rank_valid_4);
    assign human_rank_score=(rank_mode==0) ? rank_score_0 : (rank_mode==1) ? rank_score_1 : (rank_mode==2) ? rank_score_2 : (rank_mode==3) ? rank_score_3 : rank_score_4;
    assign rank_valid_raw=(rank_mode==0) ? rank_valid_0 : (rank_mode==1) ? rank_valid_1 : (rank_mode==2) ? rank_valid_2 : (rank_mode==3) ? rank_valid_3 : rank_valid_4;
    assign rank_valid=(rank_game==0 && rank_valid_raw);
    vga_renderer u_renderer(x,y,state,(state==5 ? rank_mode : difficulty),px,py,terrain,object_on,small_car_on,warning_on,
        row_pixel,object_pixel,started,dig3,dig2,dig1,dig0,rank_index,rank_score,rank_valid,rgb,rank_game,cpu_in_view,cx,cy,caught,land_visible,lift,world_x[9:0],lane_style,(world_x<640 && (world_y<1040 || world_y>=3520)));
    score_display u_score(clk,rst,dig1,dig0,ssd,ssdcat);
    assign led[0]=(state==1);
    assign led[1]=(state==2);
    assign led[2]=(state==3);
    assign led[3]=(state==0 || state==4 || state==5 || state==6);
endmodule
