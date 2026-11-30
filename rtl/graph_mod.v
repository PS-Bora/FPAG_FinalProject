module graph_mod(clk,rst,x,y,key,key_pulse,rgb,ssd,ssdcat,led);
    parameter PIPE=0;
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
    // Both tile axes have the same length and opposite horizontal slopes.
    wire [11:0] anchor_x,anchor_y;
    assign anchor_x=168+(player_x>>1);
    assign anchor_y=16+(player_top>>1)+192;
    // A 48 x 24 diamond leaves both sides of the continuous valley in view.
    wire [11:0] view_col,view_row;
    assign view_col=(x*2)/3;
    assign view_row=(y*4)/3;
    wire [11:0] wx,wy;
    assign wx=anchor_x+view_col+view_row-586;
    assign wy=anchor_y+view_row-view_col-160;
    wire [9:0] scan_x,scan_y;
    pixel_stage #(.WIDTH(44),.PIPE(PIPE)) u_projection(clk,{wx,wy,x,y},{world_x,world_y,scan_x,scan_y});
    assign land_visible=(world_x<640 && world_y<480);
    wire [9:0] px,py,cx,cy;
    wire [11:0] cpu_screen_x,cpu_screen_y;
    // Positive biases keep subtraction and division valid at both map edges.
    assign px=((12'd1024+player_x-anchor_x-player_top-16+anchor_y)*3)/4-448;
    assign py=((12'd1024+player_x+player_top+16-anchor_x-anchor_y)*3)/8-128;
    assign cpu_screen_x=((12'd1024+cpu_x-anchor_x-cpu_top-16+anchor_y)*3)/4-448;
    assign cpu_screen_y=((12'd1024+cpu_x+cpu_top+16-anchor_x-anchor_y)*3)/8-128;
    assign cx=cpu_screen_x[9:0];
    assign cy=cpu_screen_y[9:0];
    wire cpu_in_view;
    assign cpu_in_view=cpu_visible && cpu_screen_x<650 && cpu_screen_y<480;
    wire [11:0] sprite;
    wire [9:0] sprite_foot;
    wire sprite_log;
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
    wire [9:0] draw_x,draw_y;
    assign rank_index=rank_scroll+draw_y[8:5]-4'd5;
    input_ctrl u_input(clk,rst,frame_tick,key,key_pulse,command);
    game_core #(.SCROLL_FRAMES(SCROLL_FRAMES),.PIPE(PIPE)) u_game(clk,rst,frame_tick,key,command,world_x[9:0],world_y,state,difficulty,
        player_x,player_y,player_top,terrain,object_on,small_car_on,warning_on,row_pixel,object_pixel,
        started,rank_scroll,record_score,dig3,dig2,dig1,dig0,rank_game,cpu_visible,cpu_x,cpu_top,caught,lane_style,sprite,sprite_foot,sprite_log);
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
    // Keep ground, HUD coordinates and sprite lookup on the same pixel.
    wire [55:0] ground_1,ground_2;

    wire [11:0] draw_world;
    wire [2:0] draw_terrain;
    wire draw_object,draw_small,draw_warning,draw_land,draw_extended,draw_retired,draw_edge;
    wire [4:0] draw_row,draw_col;
    wire [3:0] draw_style;
    pixel_stage #(.WIDTH(56),.PIPE(PIPE)) u_ground_1(clk,
        {scan_x,scan_y,world_x,terrain,object_on,small_car_on,warning_on,land_visible,
         (world_x<640 && (world_y<1040 || world_y>=3520)),(world_y>=480 && world_y<1040),(world_y>=480 && world_y<483),row_pixel,object_pixel,lane_style},ground_1);
    pixel_stage #(.WIDTH(56),.PIPE(PIPE)) u_ground_2(clk,ground_1,ground_2);
    assign {draw_x,draw_y,draw_world,draw_terrain,draw_object,draw_small,draw_warning,
            draw_land,draw_extended,draw_retired,draw_edge,draw_row,draw_col,draw_style}=ground_2;
    vga_renderer u_renderer(draw_x,draw_y,state,(state==5 ? rank_mode : difficulty),px,py,draw_terrain,draw_object,draw_small,draw_warning,
        draw_row,draw_col,started,dig3,dig2,dig1,dig0,rank_index,rank_score,rank_valid,rgb,rank_game,cpu_in_view,cx,cy,caught,draw_land,lift,draw_world,draw_style,draw_extended,sprite,sprite_foot,sprite_log,draw_retired,draw_edge);
    score_display u_score(clk,rst,dig1,dig0,ssd,ssdcat);
    assign led[0]=(state==1);
    assign led[1]=(state==2);
    assign led[2]=(state==3);
    assign led[3]=(state==0 || state==4 || state==5 || state==6);
endmodule
