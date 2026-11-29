// Crossy Road V5 - Smart Mode. 모든 행의 회로를 직접 전개 (반복문 없음).
module game_core(clk,rst,frame_tick,key,command,x,y,state,difficulty,
    player_x,player_y,player_top,terrain,object_on,small_car_on,warning_on,
    row_pixel,object_pixel,started,rank_scroll,record_score,dig3,dig2,dig1,dig0,rank_game,cpu_visible,cpu_x,cpu_top,caught,lane_style);
    parameter SCROLL_FRAMES = 384; // 자동 스크롤 한 행에 걸리는 프레임
    parameter HOME=3'd0, PLAY=3'd1, PAUSE=3'd2, OVER=3'd3, MENU=3'd4, RANK=3'd5, MODE=3'd6;
    parameter CPU_MOVE_FRAMES=8;
    parameter GRASS=3'd0, ROAD=3'd1, RIVER=3'd2, RAIL=3'd3, LEAF=3'd4;
    output [3:0] lane_style;
    input clk,rst,frame_tick;
    input [4:0] key,command;
    input [9:0] x;
    input [11:0] y;
    output reg [2:0] state;
    output reg [2:0] difficulty; // 0 GENERAL, 1 EASY, 2 SMART, 3 NORMAL, 4 HARD
    output reg [9:0] player_x;
    output reg [3:0] player_y; // 1~15: 화면 행, 0: 위쪽 예비 행
    output [9:0] player_top;
    output [2:0] terrain;
    output object_on,small_car_on,warning_on;
    output [4:0] row_pixel,object_pixel;
    output reg started;
    output reg [3:0] rank_scroll;
    output record_score;
    output reg [3:0] dig3,dig2,dig1,dig0;

    output reg [1:0] rank_game;
    output cpu_visible;
    output reg [9:0] cpu_x;
    output [9:0] cpu_top;
    output reg caught;
    reg [3:0] cpu_y;
    reg cpu_active;
    reg [7:0] cpu_timer;
    reg [2:0] cpu_last;
    reg [3:0] run_length;
    // Smart 모드에서는 기존 CPU 판단기를 파란 닭 한 마리의 자동 조작에 재사용.
    reg [2:0] smart_choice, frame_smart_choice;
    reg [4:0] frame_command;
    reg frame_move, frame_cpu, frame_collision, frame_commit;
    reg [9:0] easy_target_x, chosen_cpu_x;
    reg [3:0] easy_target_y, chosen_cpu_y;
    reg [4:0] easy_scroll_step;
    reg [2:0] chosen_cpu_move;
    reg chosen_cpu_safe, frame_caught, frame_crash;

    reg [4:0] move_command;
    wire smart_mode;
    wire [9:0] ai_x, ai_target_x;
    wire [3:0] ai_y, ai_target_y;
    wire [4:0] ai_scroll_step;
    assign smart_mode=(difficulty==2);
    always @(*) begin
        move_command=frame_command;
        if (smart_mode && state==PLAY) begin
            case (frame_smart_choice)
                1: move_command=5'h18;
                2: move_command=5'h1F;
                3: move_command=5'h10;
                4: move_command=5'h1E;
                default: move_command=0;
            endcase
        end
    end
    wire new_short, player_crash, cpu_caught;
    reg [2:0] kind [0:15];
    reg [31:0] mask [0:15];
    reg [31:0] blue_mask [0:15];
    reg direction [0:15];
    reg lane_fast [0:15]; // 행 생성 시 결정한 속도, 스크롤과 함께 이동
    reg [9:0] offset [0:15];
    wire [9:0] next_offset [0:15];
    wire [2:0] speed [0:15];
    reg [15:0] random_reg;
    reg [15:0] scroll_count;
    reg [4:0] scroll_px;
    reg follow_camera;
    reg [8:0] train_count;
    reg [15:0] distance,best_distance;
    wire advance_row;
    reg [2:0] preview [0:19];
    reg [2:0] new_kind;
    reg [31:0] new_mask,new_blue;
    reg new_direction;
    reg [2:0] chance_level;
    wire [15:0] score_bcd;
    wire new_fast, new_dense, direction_key;
    wire [11:0] map_y;
    wire [5:0] render_row;
    wire [9:0] render_x,render_offset;
    wire [31:0] render_mask,render_blue;
    wire [10:0] train_pos,next_train_pos;
    wire [8:0] next_train_count;
    wire train_active,next_train_active;
    wire [10:0] move_center;
    wire auto_pixel,fast_camera,shift_row,begin_run,reset_map;
    wire [5:0] scroll_sum;
    wire [4:0] scroll_step,next_scroll_px;
    reg [9:0] move_x,final_x,tree_l,tree_r,test_l,test_r,check_l,check_r,test_offset;
    reg [3:0] move_y;
    reg [15:0] move_distance;
    reg [31:0] test_mask,test_blue,tree_mask;
    reg carry_out,crash;
    // BCD 숫자의 대소 비교: 30점마다 확률을 한 단계 올림 (최대 6/8).
    assign score_bcd = {dig3,dig2,dig1,dig0};
    always @(*) begin
        if (score_bcd>=16'h0180) chance_level=3'd6;
        else if (score_bcd>=16'h0150) chance_level=3'd5;
        else if (score_bcd>=16'h0120) chance_level=3'd4;
        else if (score_bcd>=16'h0090) chance_level=3'd3;
        else if (score_bcd>=16'h0060) chance_level=3'd2;
        else if (score_bcd>=16'h0030) chance_level=3'd1;
        else chance_level=3'd0;
    end
    // 서로 다른 LFSR 비트를 비교하여 행 단위로 선택.
    assign new_fast = (random_reg[10:8] < chance_level);
    assign new_dense = (random_reg[13:11] < chance_level);
    assign new_short = (random_reg[15:13] < chance_level);
    assign direction_key = (frame_command==5'h18 || frame_command==5'h10 ||
                            frame_command==5'h1F || frame_command==5'h1E);

    reg [15:0] traffic_rng;
    reg [31:0] seed_cars,seed_blue;
    wire [31:0] seed_next,seed_blue_next;
    traffic_step u_seed(seed_cars,seed_blue,1'b1,traffic_rng[10:4],chance_level,seed_next,seed_blue_next);
    always @(posedge clk or posedge rst) begin
        if (rst) begin traffic_rng<=16'h9B71; seed_cars<=32'h00000183; seed_blue<=32'h00004000; end
        else begin
            traffic_rng<={traffic_rng[14:0],traffic_rng[15]^traffic_rng[13]^traffic_rng[12]^traffic_rng[10]};
            seed_cars<=seed_next; seed_blue<=seed_blue_next;
        end
    end
    wire [31:0] moved_mask [0:15];
    wire [31:0] moved_blue [0:15];
    wire [9:0] stored_offset [0:15];
    wire [31:0] stream_mask_0,stream_blue_0;
    traffic_step u_stream_0(mask[0],blue_mask[0],direction[0],traffic_rng[6:0] ^ 7'd0,chance_level,stream_mask_0,stream_blue_0);
    assign moved_mask[0]=(kind[0]==ROAD && next_offset[0][9:5]!=0) ? stream_mask_0 : mask[0];
    assign moved_blue[0]=(kind[0]==ROAD && next_offset[0][9:5]!=0) ? stream_blue_0 : blue_mask[0];
    assign stored_offset[0]=(kind[0]==ROAD) ? {5'd0,next_offset[0][4:0]} : next_offset[0];
    wire [31:0] stream_mask_1,stream_blue_1;
    traffic_step u_stream_1(mask[1],blue_mask[1],direction[1],traffic_rng[7:1] ^ 7'd59,chance_level,stream_mask_1,stream_blue_1);
    assign moved_mask[1]=(kind[1]==ROAD && next_offset[1][9:5]!=0) ? stream_mask_1 : mask[1];
    assign moved_blue[1]=(kind[1]==ROAD && next_offset[1][9:5]!=0) ? stream_blue_1 : blue_mask[1];
    assign stored_offset[1]=(kind[1]==ROAD) ? {5'd0,next_offset[1][4:0]} : next_offset[1];
    wire [31:0] stream_mask_2,stream_blue_2;
    traffic_step u_stream_2(mask[2],blue_mask[2],direction[2],traffic_rng[8:2] ^ 7'd118,chance_level,stream_mask_2,stream_blue_2);
    assign moved_mask[2]=(kind[2]==ROAD && next_offset[2][9:5]!=0) ? stream_mask_2 : mask[2];
    assign moved_blue[2]=(kind[2]==ROAD && next_offset[2][9:5]!=0) ? stream_blue_2 : blue_mask[2];
    assign stored_offset[2]=(kind[2]==ROAD) ? {5'd0,next_offset[2][4:0]} : next_offset[2];
    wire [31:0] stream_mask_3,stream_blue_3;
    traffic_step u_stream_3(mask[3],blue_mask[3],direction[3],traffic_rng[9:3] ^ 7'd49,chance_level,stream_mask_3,stream_blue_3);
    assign moved_mask[3]=(kind[3]==ROAD && next_offset[3][9:5]!=0) ? stream_mask_3 : mask[3];
    assign moved_blue[3]=(kind[3]==ROAD && next_offset[3][9:5]!=0) ? stream_blue_3 : blue_mask[3];
    assign stored_offset[3]=(kind[3]==ROAD) ? {5'd0,next_offset[3][4:0]} : next_offset[3];
    wire [31:0] stream_mask_4,stream_blue_4;
    traffic_step u_stream_4(mask[4],blue_mask[4],direction[4],traffic_rng[10:4] ^ 7'd108,chance_level,stream_mask_4,stream_blue_4);
    assign moved_mask[4]=(kind[4]==ROAD && next_offset[4][9:5]!=0) ? stream_mask_4 : mask[4];
    assign moved_blue[4]=(kind[4]==ROAD && next_offset[4][9:5]!=0) ? stream_blue_4 : blue_mask[4];
    assign stored_offset[4]=(kind[4]==ROAD) ? {5'd0,next_offset[4][4:0]} : next_offset[4];
    wire [31:0] stream_mask_5,stream_blue_5;
    traffic_step u_stream_5(mask[5],blue_mask[5],direction[5],traffic_rng[11:5] ^ 7'd39,chance_level,stream_mask_5,stream_blue_5);
    assign moved_mask[5]=(kind[5]==ROAD && next_offset[5][9:5]!=0) ? stream_mask_5 : mask[5];
    assign moved_blue[5]=(kind[5]==ROAD && next_offset[5][9:5]!=0) ? stream_blue_5 : blue_mask[5];
    assign stored_offset[5]=(kind[5]==ROAD) ? {5'd0,next_offset[5][4:0]} : next_offset[5];
    wire [31:0] stream_mask_6,stream_blue_6;
    traffic_step u_stream_6(mask[6],blue_mask[6],direction[6],traffic_rng[12:6] ^ 7'd98,chance_level,stream_mask_6,stream_blue_6);
    assign moved_mask[6]=(kind[6]==ROAD && next_offset[6][9:5]!=0) ? stream_mask_6 : mask[6];
    assign moved_blue[6]=(kind[6]==ROAD && next_offset[6][9:5]!=0) ? stream_blue_6 : blue_mask[6];
    assign stored_offset[6]=(kind[6]==ROAD) ? {5'd0,next_offset[6][4:0]} : next_offset[6];
    wire [31:0] stream_mask_7,stream_blue_7;
    traffic_step u_stream_7(mask[7],blue_mask[7],direction[7],traffic_rng[13:7] ^ 7'd29,chance_level,stream_mask_7,stream_blue_7);
    assign moved_mask[7]=(kind[7]==ROAD && next_offset[7][9:5]!=0) ? stream_mask_7 : mask[7];
    assign moved_blue[7]=(kind[7]==ROAD && next_offset[7][9:5]!=0) ? stream_blue_7 : blue_mask[7];
    assign stored_offset[7]=(kind[7]==ROAD) ? {5'd0,next_offset[7][4:0]} : next_offset[7];
    wire [31:0] stream_mask_8,stream_blue_8;
    traffic_step u_stream_8(mask[8],blue_mask[8],direction[8],traffic_rng[14:8] ^ 7'd88,chance_level,stream_mask_8,stream_blue_8);
    assign moved_mask[8]=(kind[8]==ROAD && next_offset[8][9:5]!=0) ? stream_mask_8 : mask[8];
    assign moved_blue[8]=(kind[8]==ROAD && next_offset[8][9:5]!=0) ? stream_blue_8 : blue_mask[8];
    assign stored_offset[8]=(kind[8]==ROAD) ? {5'd0,next_offset[8][4:0]} : next_offset[8];
    wire [31:0] stream_mask_9,stream_blue_9;
    traffic_step u_stream_9(mask[9],blue_mask[9],direction[9],traffic_rng[15:9] ^ 7'd19,chance_level,stream_mask_9,stream_blue_9);
    assign moved_mask[9]=(kind[9]==ROAD && next_offset[9][9:5]!=0) ? stream_mask_9 : mask[9];
    assign moved_blue[9]=(kind[9]==ROAD && next_offset[9][9:5]!=0) ? stream_blue_9 : blue_mask[9];
    assign stored_offset[9]=(kind[9]==ROAD) ? {5'd0,next_offset[9][4:0]} : next_offset[9];
    wire [31:0] stream_mask_10,stream_blue_10;
    traffic_step u_stream_10(mask[10],blue_mask[10],direction[10],traffic_rng[6:0] ^ 7'd78,chance_level,stream_mask_10,stream_blue_10);
    assign moved_mask[10]=(kind[10]==ROAD && next_offset[10][9:5]!=0) ? stream_mask_10 : mask[10];
    assign moved_blue[10]=(kind[10]==ROAD && next_offset[10][9:5]!=0) ? stream_blue_10 : blue_mask[10];
    assign stored_offset[10]=(kind[10]==ROAD) ? {5'd0,next_offset[10][4:0]} : next_offset[10];
    wire [31:0] stream_mask_11,stream_blue_11;
    traffic_step u_stream_11(mask[11],blue_mask[11],direction[11],traffic_rng[7:1] ^ 7'd9,chance_level,stream_mask_11,stream_blue_11);
    assign moved_mask[11]=(kind[11]==ROAD && next_offset[11][9:5]!=0) ? stream_mask_11 : mask[11];
    assign moved_blue[11]=(kind[11]==ROAD && next_offset[11][9:5]!=0) ? stream_blue_11 : blue_mask[11];
    assign stored_offset[11]=(kind[11]==ROAD) ? {5'd0,next_offset[11][4:0]} : next_offset[11];
    wire [31:0] stream_mask_12,stream_blue_12;
    traffic_step u_stream_12(mask[12],blue_mask[12],direction[12],traffic_rng[8:2] ^ 7'd68,chance_level,stream_mask_12,stream_blue_12);
    assign moved_mask[12]=(kind[12]==ROAD && next_offset[12][9:5]!=0) ? stream_mask_12 : mask[12];
    assign moved_blue[12]=(kind[12]==ROAD && next_offset[12][9:5]!=0) ? stream_blue_12 : blue_mask[12];
    assign stored_offset[12]=(kind[12]==ROAD) ? {5'd0,next_offset[12][4:0]} : next_offset[12];
    wire [31:0] stream_mask_13,stream_blue_13;
    traffic_step u_stream_13(mask[13],blue_mask[13],direction[13],traffic_rng[9:3] ^ 7'd127,chance_level,stream_mask_13,stream_blue_13);
    assign moved_mask[13]=(kind[13]==ROAD && next_offset[13][9:5]!=0) ? stream_mask_13 : mask[13];
    assign moved_blue[13]=(kind[13]==ROAD && next_offset[13][9:5]!=0) ? stream_blue_13 : blue_mask[13];
    assign stored_offset[13]=(kind[13]==ROAD) ? {5'd0,next_offset[13][4:0]} : next_offset[13];
    wire [31:0] stream_mask_14,stream_blue_14;
    traffic_step u_stream_14(mask[14],blue_mask[14],direction[14],traffic_rng[10:4] ^ 7'd58,chance_level,stream_mask_14,stream_blue_14);
    assign moved_mask[14]=(kind[14]==ROAD && next_offset[14][9:5]!=0) ? stream_mask_14 : mask[14];
    assign moved_blue[14]=(kind[14]==ROAD && next_offset[14][9:5]!=0) ? stream_blue_14 : blue_mask[14];
    assign stored_offset[14]=(kind[14]==ROAD) ? {5'd0,next_offset[14][4:0]} : next_offset[14];
    wire [31:0] stream_mask_15,stream_blue_15;
    traffic_step u_stream_15(mask[15],blue_mask[15],direction[15],traffic_rng[11:5] ^ 7'd117,chance_level,stream_mask_15,stream_blue_15);
    assign moved_mask[15]=(kind[15]==ROAD && next_offset[15][9:5]!=0) ? stream_mask_15 : mask[15];
    assign moved_blue[15]=(kind[15]==ROAD && next_offset[15][9:5]!=0) ? stream_blue_15 : blue_mask[15];
    assign stored_offset[15]=(kind[15]==ROAD) ? {5'd0,next_offset[15][4:0]} : next_offset[15];
    // {terrain, orange/log mask, blue mask, pixel offset, direction, train time}
    reg [86:0] departing;
    reg [86:0] history [0:17];
    reg [4:0] history_count;
    reg departing_valid;
    wire [86:0] bottom,exit_row;
    assign bottom={kind[15],mask[15],blue_mask[15],offset[15],direction[15],train_count};
    assign exit_row=departing_valid ? departing : bottom;
    always @(posedge clk or posedge rst) begin
        if (rst) begin history_count<=0; departing_valid<=0; departing<=0; end
        else if (frame_commit && reset_map) begin history_count<=0; departing_valid<=0; end
        else if (advance_row) begin
            if (history_count<18) history_count<=history_count+1'b1;
            departing_valid<=(next_scroll_px!=0);
            departing<={kind[14],moved_mask[14],moved_blue[14],stored_offset[14],direction[14],next_train_count};
        end else if (frame_commit && state==PLAY && frame_command!=5'h1D && !player_crash &&
                     !departing_valid && scroll_step!=0) begin
            departing_valid<=1;
            departing<={kind[15],moved_mask[15],moved_blue[15],stored_offset[15],direction[15],next_train_count};
        end
    end
    always @(posedge clk) begin
        if (advance_row) begin
            history[0]<=exit_row;
            history[1]<=history[0];
            history[2]<=history[1];
            history[3]<=history[2];
            history[4]<=history[3];
            history[5]<=history[4];
            history[6]<=history[5];
            history[7]<=history[6];
            history[8]<=history[7];
            history[9]<=history[8];
            history[10]<=history[9];
            history[11]<=history[10];
            history[12]<=history[11];
            history[13]<=history[12];
            history[14]<=history[13];
            history[15]<=history[14];
            history[16]<=history[15];
            history[17]<=history[16];
        end
    end
    wire [2:0] view_kind [0:33];
    wire [31:0] view_mask [0:33],view_blue [0:33];
    wire [9:0] view_offset [0:33];
    wire view_dir [0:33];
    wire [8:0] view_train [0:33];
    assign {view_kind[0],view_mask[0],view_blue[0],view_offset[0],view_dir[0],view_train[0]}={kind[0],mask[0],blue_mask[0],offset[0],direction[0],train_count};
    assign {view_kind[1],view_mask[1],view_blue[1],view_offset[1],view_dir[1],view_train[1]}={kind[1],mask[1],blue_mask[1],offset[1],direction[1],train_count};
    assign {view_kind[2],view_mask[2],view_blue[2],view_offset[2],view_dir[2],view_train[2]}={kind[2],mask[2],blue_mask[2],offset[2],direction[2],train_count};
    assign {view_kind[3],view_mask[3],view_blue[3],view_offset[3],view_dir[3],view_train[3]}={kind[3],mask[3],blue_mask[3],offset[3],direction[3],train_count};
    assign {view_kind[4],view_mask[4],view_blue[4],view_offset[4],view_dir[4],view_train[4]}={kind[4],mask[4],blue_mask[4],offset[4],direction[4],train_count};
    assign {view_kind[5],view_mask[5],view_blue[5],view_offset[5],view_dir[5],view_train[5]}={kind[5],mask[5],blue_mask[5],offset[5],direction[5],train_count};
    assign {view_kind[6],view_mask[6],view_blue[6],view_offset[6],view_dir[6],view_train[6]}={kind[6],mask[6],blue_mask[6],offset[6],direction[6],train_count};
    assign {view_kind[7],view_mask[7],view_blue[7],view_offset[7],view_dir[7],view_train[7]}={kind[7],mask[7],blue_mask[7],offset[7],direction[7],train_count};
    assign {view_kind[8],view_mask[8],view_blue[8],view_offset[8],view_dir[8],view_train[8]}={kind[8],mask[8],blue_mask[8],offset[8],direction[8],train_count};
    assign {view_kind[9],view_mask[9],view_blue[9],view_offset[9],view_dir[9],view_train[9]}={kind[9],mask[9],blue_mask[9],offset[9],direction[9],train_count};
    assign {view_kind[10],view_mask[10],view_blue[10],view_offset[10],view_dir[10],view_train[10]}={kind[10],mask[10],blue_mask[10],offset[10],direction[10],train_count};
    assign {view_kind[11],view_mask[11],view_blue[11],view_offset[11],view_dir[11],view_train[11]}={kind[11],mask[11],blue_mask[11],offset[11],direction[11],train_count};
    assign {view_kind[12],view_mask[12],view_blue[12],view_offset[12],view_dir[12],view_train[12]}={kind[12],mask[12],blue_mask[12],offset[12],direction[12],train_count};
    assign {view_kind[13],view_mask[13],view_blue[13],view_offset[13],view_dir[13],view_train[13]}={kind[13],mask[13],blue_mask[13],offset[13],direction[13],train_count};
    assign {view_kind[14],view_mask[14],view_blue[14],view_offset[14],view_dir[14],view_train[14]}={kind[14],mask[14],blue_mask[14],offset[14],direction[14],train_count};
    assign {view_kind[15],view_mask[15],view_blue[15],view_offset[15],view_dir[15],view_train[15]}=exit_row;
    assign {view_kind[16],view_mask[16],view_blue[16],view_offset[16],view_dir[16],view_train[16]}=(history_count>0) ? history[0] : 87'd0;
    assign {view_kind[17],view_mask[17],view_blue[17],view_offset[17],view_dir[17],view_train[17]}=(history_count>1) ? history[1] : 87'd0;
    assign {view_kind[18],view_mask[18],view_blue[18],view_offset[18],view_dir[18],view_train[18]}=(history_count>2) ? history[2] : 87'd0;
    assign {view_kind[19],view_mask[19],view_blue[19],view_offset[19],view_dir[19],view_train[19]}=(history_count>3) ? history[3] : 87'd0;
    assign {view_kind[20],view_mask[20],view_blue[20],view_offset[20],view_dir[20],view_train[20]}=(history_count>4) ? history[4] : 87'd0;
    assign {view_kind[21],view_mask[21],view_blue[21],view_offset[21],view_dir[21],view_train[21]}=(history_count>5) ? history[5] : 87'd0;
    assign {view_kind[22],view_mask[22],view_blue[22],view_offset[22],view_dir[22],view_train[22]}=(history_count>6) ? history[6] : 87'd0;
    assign {view_kind[23],view_mask[23],view_blue[23],view_offset[23],view_dir[23],view_train[23]}=(history_count>7) ? history[7] : 87'd0;
    assign {view_kind[24],view_mask[24],view_blue[24],view_offset[24],view_dir[24],view_train[24]}=(history_count>8) ? history[8] : 87'd0;
    assign {view_kind[25],view_mask[25],view_blue[25],view_offset[25],view_dir[25],view_train[25]}=(history_count>9) ? history[9] : 87'd0;
    assign {view_kind[26],view_mask[26],view_blue[26],view_offset[26],view_dir[26],view_train[26]}=(history_count>10) ? history[10] : 87'd0;
    assign {view_kind[27],view_mask[27],view_blue[27],view_offset[27],view_dir[27],view_train[27]}=(history_count>11) ? history[11] : 87'd0;
    assign {view_kind[28],view_mask[28],view_blue[28],view_offset[28],view_dir[28],view_train[28]}=(history_count>12) ? history[12] : 87'd0;
    assign {view_kind[29],view_mask[29],view_blue[29],view_offset[29],view_dir[29],view_train[29]}=(history_count>13) ? history[13] : 87'd0;
    assign {view_kind[30],view_mask[30],view_blue[30],view_offset[30],view_dir[30],view_train[30]}=(history_count>14) ? history[14] : 87'd0;
    assign {view_kind[31],view_mask[31],view_blue[31],view_offset[31],view_dir[31],view_train[31]}=(history_count>15) ? history[15] : 87'd0;
    assign {view_kind[32],view_mask[32],view_blue[32],view_offset[32],view_dir[32],view_train[32]}=(history_count>16) ? history[16] : 87'd0;
    assign {view_kind[33],view_mask[33],view_blue[33],view_offset[33],view_dir[33],view_train[33]}=(history_count>17) ? history[17] : 87'd0;
    // 화면 위의 32픽셀짜리 예비 행을 포함해서 좌표 변환.
    assign map_y = y + 11'd32 - scroll_px;
    // 4픽셀 높은 초원의 윗면은 역투영에서 두 축을 8씩 이동한다.
    wire [11:0] high_y;
    wire high_grass;
    wire [9:0] surface_x;
    assign high_y=map_y+8;
    assign high_grass=(x<640 && high_y<1088 && view_kind[high_y[10:5]]==GRASS);
    // 차량과 통나무의 윗면을 4화면픽셀 높이에서 읽는다.
    wire [9:0] raised_x,raised_local,raised_offset;
    wire [5:0] raised_row;
    wire lane_top;
    assign raised_x=x;
    assign raised_row=high_y[10:5];
    assign raised_offset=view_offset[raised_row];
    assign raised_local=(raised_x>=raised_offset) ? raised_x-raised_offset : raised_x+((view_kind[raised_row]==ROAD) ? 11'd0 : 11'd640)-raised_offset;
    assign lane_top=(x<640 && high_y<1088 && high_y[4:0]>=4 && high_y[4:0]<26 &&
        ((view_kind[raised_row]==ROAD && (view_mask[raised_row][raised_local[9:5]] || view_blue[raised_row][raised_local[9:5]])) ||
         (view_kind[raised_row]==RIVER && view_mask[raised_row][raised_local[9:5]])));
    wire [4:0] tile_left,tile_right;
    assign tile_left=(render_x[9:5]==0 && view_kind[render_row]!=ROAD) ? 5'd19 : render_x[9:5]-1'b1;
    assign tile_right=(render_x[9:5]==19 && view_kind[render_row]!=ROAD) ? 5'd0 : render_x[9:5]+1'b1;
    assign lane_style={lane_top,view_dir[render_row],small_car_on || !render_mask[tile_left],
                       small_car_on || !render_mask[tile_right]};
    assign surface_x=x;
    assign render_row=(high_grass || lane_top) ? high_y[10:5] : map_y[10:5];
    // 수관의 윗면(14px)과 측면(8px)을 독립적으로 역투영한다.
    wire [10:0] crown_x,side_x;
    wire [11:0] crown_y,side_y;
    wire crown_on,side_on;
    assign crown_x=x; assign crown_y=map_y+11'd28;
    assign side_x=x; assign side_y=map_y+11'd16;
    assign crown_on=(crown_x<640 && crown_y<1088 && view_kind[crown_y[10:5]]==GRASS &&
        view_mask[crown_y[10:5]][crown_x[9:5]] && crown_x[4:0]>=4 && crown_x[4:0]<28 &&
        crown_y[4:0]>=4 && crown_y[4:0]<28 &&
        ((crown_x[4:0]>=9 && crown_x[4:0]<=23) || (crown_y[4:0]>=9 && crown_y[4:0]<=23)));
    assign side_on=(side_x<640 && side_y<1088 && view_kind[side_y[10:5]]==GRASS &&
        view_mask[side_y[10:5]][side_x[9:5]] && side_x[4:0]>=4 && side_x[4:0]<28 &&
        side_y[4:0]>=4 && side_y[4:0]<28 &&
        ((side_x[4:0]>=9 && side_x[4:0]<=23) || (side_y[4:0]>=9 && side_y[4:0]<=23)));
    assign row_pixel=y[11] ? map_y[4:0] : crown_on ? crown_y[4:0] : side_on ? side_y[4:0] :
                     (high_grass || lane_top) ? high_y[4:0] : map_y[4:0];
    wire incoming;
    wire [2:0] preview_kind;
    assign incoming=y[11];
    wire [4:0] preview_index;
    assign preview_index=~map_y[9:5];
    assign preview_kind=map_y[11] ? preview[preview_index] : kind[0];
    assign terrain=incoming ? ((preview_kind==LEAF) ? RIVER : preview_kind) : crown_on ? 3'd5 : side_on ? ((side_x[4:0]>side_y[4:0]) ? 3'd6 : 3'd7) : view_kind[render_row];
    assign render_offset = view_offset[render_row];
    assign render_mask = view_mask[render_row];
    assign render_blue = view_blue[render_row];
    assign render_x = (surface_x >= render_offset) ? surface_x-render_offset : surface_x+((view_kind[render_row]==ROAD) ? 11'd0 : 11'd640)-render_offset;
    assign object_pixel=incoming ? x[4:0] : crown_on ? crown_x[4:0] : side_on ? side_x[4:0] : render_x[4:0];
    assign player_top = ({1'b0,player_y,5'b0} - 10'd32) + scroll_px;
    wire [8:0] display_train;
    assign display_train=incoming ? 9'd0 : view_train[render_row];
    assign train_active = (display_train>=180 && display_train<276);
    assign train_pos = (display_train-11'd180)<<3;
    assign next_train_count = (train_count==299) ? 0 : train_count+1'b1;
    assign next_train_active = (next_train_count>=180 && next_train_count<276);
    wire frozen_train_active;
    wire [10:0] frozen_train_pos;
    assign frozen_train_active=departing[8:0]>=180 && departing[8:0]<276;
    assign frozen_train_pos=(departing[8:0]-11'd180)<<3;
    assign next_train_pos = (next_train_count-11'd180)<<3;
    // 빨간 신호는 경고 1초 + 기차 통과 동안 켜짐.
    assign warning_on = (terrain==GRASS && !high_grass) || (terrain==RAIL && display_train>=120 && display_train<276);
    assign object_on = !incoming && ((terrain==RAIL) ?
        (train_active && x+11'd128>=train_pos && x+11'd128<train_pos+11'd128) :
        render_mask[render_x[9:5]]);
    assign small_car_on = !incoming && (terrain==ROAD && render_blue[render_x[9:5]]);
    // 대기 구역을 벗어난 이후에만 자동 카메라가 작동.
    assign begin_run = (state==PLAY && !started && move_y<=11);
    assign auto_pixel = (scroll_count >= ((SCROLL_FRAMES+31)/32)-1);
    assign move_center = ({1'b0,move_y,5'b0}-11'd32)+scroll_px+11'd16;
    assign fast_camera = (move_center<=160 || (follow_camera && move_center<240));
    assign scroll_step = (state==PLAY && (started || begin_run)) ?
                         (fast_camera ? ((move_center<=96) ? 5'd8 : 5'd4) : (auto_pixel ? 5'd1 : 5'd0)) : 5'd0;
    assign scroll_sum = {1'b0,scroll_px}+{1'b0,scroll_step};
    assign shift_row = scroll_sum>=32;
    assign next_scroll_px = scroll_sum[4:0];
    // A는 홈, MODE의 1/2/5는 게임, C는 새 게임. B는 이전 페이지.
    assign reset_map = ((state==MODE && (frame_command==5'h11 || frame_command==5'h12 || frame_command==5'h13 || frame_command==5'h14 || frame_command==5'h15)) ||
                        ((state==PAUSE || state==OVER) && frame_command==5'h1C) ||
                        ((state!=HOME) && frame_command==5'h1A && state!=PLAY) ||
                        (state==MENU && frame_command==5'h1B));
    assign record_score = frame_commit && state==PLAY && started && player_crash && frame_command!=5'h1D;
    assign speed[0] = (kind[0]==ROAD) ? (lane_fast[0] ? 3'd4 : 3'd2) :
                      (kind[0]==RIVER) ? (lane_fast[0] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[0] = (kind[0]==ROAD) ? (direction[0] ? offset[0]+speed[0] : offset[0]-speed[0]) : direction[0] ?
        ((offset[0]+11'd0+speed[0]>=640) ? offset[0]+11'd0+speed[0]-640 : offset[0]+speed[0]) :
        ((offset[0]<speed[0]) ? offset[0]+11'd640-speed[0] : offset[0]-speed[0]);
    assign speed[1] = (kind[1]==ROAD) ? (lane_fast[1] ? 3'd4 : 3'd2) :
                      (kind[1]==RIVER) ? (lane_fast[1] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[1] = (kind[1]==ROAD) ? (direction[1] ? offset[1]+speed[1] : offset[1]-speed[1]) : direction[1] ?
        ((offset[1]+11'd0+speed[1]>=640) ? offset[1]+11'd0+speed[1]-640 : offset[1]+speed[1]) :
        ((offset[1]<speed[1]) ? offset[1]+11'd640-speed[1] : offset[1]-speed[1]);
    assign speed[2] = (kind[2]==ROAD) ? (lane_fast[2] ? 3'd4 : 3'd2) :
                      (kind[2]==RIVER) ? (lane_fast[2] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[2] = (kind[2]==ROAD) ? (direction[2] ? offset[2]+speed[2] : offset[2]-speed[2]) : direction[2] ?
        ((offset[2]+11'd0+speed[2]>=640) ? offset[2]+11'd0+speed[2]-640 : offset[2]+speed[2]) :
        ((offset[2]<speed[2]) ? offset[2]+11'd640-speed[2] : offset[2]-speed[2]);
    assign speed[3] = (kind[3]==ROAD) ? (lane_fast[3] ? 3'd4 : 3'd2) :
                      (kind[3]==RIVER) ? (lane_fast[3] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[3] = (kind[3]==ROAD) ? (direction[3] ? offset[3]+speed[3] : offset[3]-speed[3]) : direction[3] ?
        ((offset[3]+11'd0+speed[3]>=640) ? offset[3]+11'd0+speed[3]-640 : offset[3]+speed[3]) :
        ((offset[3]<speed[3]) ? offset[3]+11'd640-speed[3] : offset[3]-speed[3]);
    assign speed[4] = (kind[4]==ROAD) ? (lane_fast[4] ? 3'd4 : 3'd2) :
                      (kind[4]==RIVER) ? (lane_fast[4] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[4] = (kind[4]==ROAD) ? (direction[4] ? offset[4]+speed[4] : offset[4]-speed[4]) : direction[4] ?
        ((offset[4]+11'd0+speed[4]>=640) ? offset[4]+11'd0+speed[4]-640 : offset[4]+speed[4]) :
        ((offset[4]<speed[4]) ? offset[4]+11'd640-speed[4] : offset[4]-speed[4]);
    assign speed[5] = (kind[5]==ROAD) ? (lane_fast[5] ? 3'd4 : 3'd2) :
                      (kind[5]==RIVER) ? (lane_fast[5] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[5] = (kind[5]==ROAD) ? (direction[5] ? offset[5]+speed[5] : offset[5]-speed[5]) : direction[5] ?
        ((offset[5]+11'd0+speed[5]>=640) ? offset[5]+11'd0+speed[5]-640 : offset[5]+speed[5]) :
        ((offset[5]<speed[5]) ? offset[5]+11'd640-speed[5] : offset[5]-speed[5]);
    assign speed[6] = (kind[6]==ROAD) ? (lane_fast[6] ? 3'd4 : 3'd2) :
                      (kind[6]==RIVER) ? (lane_fast[6] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[6] = (kind[6]==ROAD) ? (direction[6] ? offset[6]+speed[6] : offset[6]-speed[6]) : direction[6] ?
        ((offset[6]+11'd0+speed[6]>=640) ? offset[6]+11'd0+speed[6]-640 : offset[6]+speed[6]) :
        ((offset[6]<speed[6]) ? offset[6]+11'd640-speed[6] : offset[6]-speed[6]);
    assign speed[7] = (kind[7]==ROAD) ? (lane_fast[7] ? 3'd4 : 3'd2) :
                      (kind[7]==RIVER) ? (lane_fast[7] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[7] = (kind[7]==ROAD) ? (direction[7] ? offset[7]+speed[7] : offset[7]-speed[7]) : direction[7] ?
        ((offset[7]+11'd0+speed[7]>=640) ? offset[7]+11'd0+speed[7]-640 : offset[7]+speed[7]) :
        ((offset[7]<speed[7]) ? offset[7]+11'd640-speed[7] : offset[7]-speed[7]);
    assign speed[8] = (kind[8]==ROAD) ? (lane_fast[8] ? 3'd4 : 3'd2) :
                      (kind[8]==RIVER) ? (lane_fast[8] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[8] = (kind[8]==ROAD) ? (direction[8] ? offset[8]+speed[8] : offset[8]-speed[8]) : direction[8] ?
        ((offset[8]+11'd0+speed[8]>=640) ? offset[8]+11'd0+speed[8]-640 : offset[8]+speed[8]) :
        ((offset[8]<speed[8]) ? offset[8]+11'd640-speed[8] : offset[8]-speed[8]);
    assign speed[9] = (kind[9]==ROAD) ? (lane_fast[9] ? 3'd4 : 3'd2) :
                      (kind[9]==RIVER) ? (lane_fast[9] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[9] = (kind[9]==ROAD) ? (direction[9] ? offset[9]+speed[9] : offset[9]-speed[9]) : direction[9] ?
        ((offset[9]+11'd0+speed[9]>=640) ? offset[9]+11'd0+speed[9]-640 : offset[9]+speed[9]) :
        ((offset[9]<speed[9]) ? offset[9]+11'd640-speed[9] : offset[9]-speed[9]);
    assign speed[10] = (kind[10]==ROAD) ? (lane_fast[10] ? 3'd4 : 3'd2) :
                      (kind[10]==RIVER) ? (lane_fast[10] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[10] = (kind[10]==ROAD) ? (direction[10] ? offset[10]+speed[10] : offset[10]-speed[10]) : direction[10] ?
        ((offset[10]+11'd0+speed[10]>=640) ? offset[10]+11'd0+speed[10]-640 : offset[10]+speed[10]) :
        ((offset[10]<speed[10]) ? offset[10]+11'd640-speed[10] : offset[10]-speed[10]);
    assign speed[11] = (kind[11]==ROAD) ? (lane_fast[11] ? 3'd4 : 3'd2) :
                      (kind[11]==RIVER) ? (lane_fast[11] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[11] = (kind[11]==ROAD) ? (direction[11] ? offset[11]+speed[11] : offset[11]-speed[11]) : direction[11] ?
        ((offset[11]+11'd0+speed[11]>=640) ? offset[11]+11'd0+speed[11]-640 : offset[11]+speed[11]) :
        ((offset[11]<speed[11]) ? offset[11]+11'd640-speed[11] : offset[11]-speed[11]);
    assign speed[12] = (kind[12]==ROAD) ? (lane_fast[12] ? 3'd4 : 3'd2) :
                      (kind[12]==RIVER) ? (lane_fast[12] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[12] = (kind[12]==ROAD) ? (direction[12] ? offset[12]+speed[12] : offset[12]-speed[12]) : direction[12] ?
        ((offset[12]+11'd0+speed[12]>=640) ? offset[12]+11'd0+speed[12]-640 : offset[12]+speed[12]) :
        ((offset[12]<speed[12]) ? offset[12]+11'd640-speed[12] : offset[12]-speed[12]);
    assign speed[13] = (kind[13]==ROAD) ? (lane_fast[13] ? 3'd4 : 3'd2) :
                      (kind[13]==RIVER) ? (lane_fast[13] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[13] = (kind[13]==ROAD) ? (direction[13] ? offset[13]+speed[13] : offset[13]-speed[13]) : direction[13] ?
        ((offset[13]+11'd0+speed[13]>=640) ? offset[13]+11'd0+speed[13]-640 : offset[13]+speed[13]) :
        ((offset[13]<speed[13]) ? offset[13]+11'd640-speed[13] : offset[13]-speed[13]);
    assign speed[14] = (kind[14]==ROAD) ? (lane_fast[14] ? 3'd4 : 3'd2) :
                      (kind[14]==RIVER) ? (lane_fast[14] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[14] = (kind[14]==ROAD) ? (direction[14] ? offset[14]+speed[14] : offset[14]-speed[14]) : direction[14] ?
        ((offset[14]+11'd0+speed[14]>=640) ? offset[14]+11'd0+speed[14]-640 : offset[14]+speed[14]) :
        ((offset[14]<speed[14]) ? offset[14]+11'd640-speed[14] : offset[14]-speed[14]);
    assign speed[15] = departing_valid ? 3'd0 : (kind[15]==ROAD) ? (lane_fast[15] ? 3'd4 : 3'd2) :
                      (kind[15]==RIVER) ? (lane_fast[15] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[15] = (kind[15]==ROAD) ? (direction[15] ? offset[15]+speed[15] : offset[15]-speed[15]) : direction[15] ?
        ((offset[15]+11'd0+speed[15]>=640) ? offset[15]+11'd0+speed[15]-640 : offset[15]+speed[15]) :
        ((offset[15]<speed[15]) ? offset[15]+11'd640-speed[15] : offset[15]-speed[15]);

    reg [2:0] queued_kind;
    assign advance_row=frame_commit && state==PLAY && frame_command!=5'h1D && !player_crash && shift_row;
    // 도로와 통나무 강은 각각 최대 8행. 고정 잎은 초원 사이 한 행만.
    always @(*) begin
        queued_kind=GRASS;
        if (preview[19]==GRASS) begin
            case (random_reg[2:0])
                0,1,2: queued_kind=GRASS;
                3,4: queued_kind=ROAD;
                5: queued_kind=RIVER;
                6: queued_kind=LEAF;
                7: queued_kind=RAIL;
                default: queued_kind=GRASS;
            endcase
        end else if (preview[19]==RIVER && run_length<8 && (random_reg[4] || random_reg[5])) begin
            queued_kind=RIVER;
        end else if (preview[19]==ROAD && run_length<8 && (random_reg[4] || random_reg[5])) begin
            queued_kind=ROAD;
        end
        new_kind=preview[0]; new_mask=0; new_blue=0;
        new_direction=(kind[0]==new_kind && (new_kind==ROAD || new_kind==RIVER)) ? ~direction[0] : random_reg[3];
        case (new_kind)
            GRASS: begin
                case (random_reg[7:6])
                    0: new_mask=20'h4C0CE;
                    1: new_mask=20'h72071;
                    2: new_mask=20'h8712C;
                    3: new_mask=20'h990B3;
                    default: new_mask=0;
                endcase
                // 빈 초원도 섞고 중앙 3칸 통로 유지.
                if (random_reg[8] || kind[0]==LEAF) new_mask=0;
            end
            ROAD: begin new_mask=seed_cars; new_blue=seed_blue; end
            RIVER: begin
                if (new_short) new_mask=random_reg[6] ? 20'hCCF30 : 20'h66798;
                else new_mask=random_reg[6] ? 20'hF3CCC : 20'h79E66;
            end
            LEAF: begin
                new_mask=random_reg[6] ? 20'hAAAAA : 20'h55555;
                new_direction=0; // 잎은 고정 발판
            end
            default: new_mask=0;
        endcase
    end

    // 키 입력, 나무 차단, 물 위 이동, 충돌을 다음 프레임 기준으로 계산.
    always @(*) begin
        move_x=player_x; move_y=player_y; move_distance=distance;
        if (move_command==5'h18 && player_y>1 && (state!=HOME || player_y>12)) begin
            move_y=player_y-1'b1;
            if (distance!=16'hFFFF) move_distance=distance+1'b1;
        end else if (move_command==5'h1F && player_y<15) begin
            move_y=player_y+1'b1;
            if (distance!=0) move_distance=distance-1'b1;
        end else if (move_command==5'h10 && player_x>=42) move_x=player_x-32;
        else if (move_command==5'h1E && player_x<=598) move_x=player_x+32;
        // 하차 목적 칸 중심을 먼저 정한 뒤 그 좌표로 나무와 충돌을 검사한다.
        if (move_y!=player_y && (kind[player_y]==RIVER || kind[move_y]==LEAF))
            move_x={move_x[9:5],5'b10000};
        tree_l=move_x-10; tree_r=move_x+9; tree_mask=mask[move_y];
        if (kind[move_y]==GRASS && (tree_mask[tree_l[9:5]] || tree_mask[tree_r[9:5]])) begin
            move_x=player_x; move_y=player_y; move_distance=distance;
        end
        final_x=move_x; carry_out=0;
        if (move_y==player_y && kind[move_y]==RIVER) begin
            if (direction[move_y]) begin
                if (move_x+11'd0+speed[move_y]>630) carry_out=1;
                else final_x=move_x+speed[move_y];
            end else begin
                if (move_x<10+speed[move_y]) carry_out=1;
                else final_x=move_x-speed[move_y];
            end
        end
        test_l=final_x-10; test_r=final_x+9;
        test_offset=next_offset[move_y]; test_mask=mask[move_y]; test_blue=blue_mask[move_y];
        if (test_l>=test_offset) check_l=test_l-test_offset;
        else check_l=test_l+((kind[move_y]==ROAD) ? 11'd0 : 11'd640)-test_offset;
        if (test_r>=test_offset) check_r=test_r-test_offset;
        else check_r=test_r+((kind[move_y]==ROAD) ? 11'd0 : 11'd640)-test_offset;
        crash=carry_out;
        if (kind[move_y]==ROAD) begin
            if (test_mask[check_l[9:5]] || test_mask[check_r[9:5]] ||
                test_blue[check_l[9:5]] || test_blue[check_r[9:5]]) crash=1;
        end else if (kind[move_y]==RIVER || kind[move_y]==LEAF) begin
            if (!test_mask[check_l[9:5]] || !test_mask[check_r[9:5]]) crash=1;
        end else if (kind[move_y]==RAIL) begin
            if ((departing_valid && move_y==15 ? frozen_train_active : next_train_active) && test_r+11'd128>=(departing_valid && move_y==15 ? frozen_train_pos : next_train_pos) && test_l+11'd128<(departing_valid && move_y==15 ? frozen_train_pos : next_train_pos)+11'd128) crash=1;
        end
        // 화면 아래로 캐릭터 중심이 사라지면 종료 (행 인덱스 overflow 방지).
        if (move_center+scroll_step>=480) crash=1;
    end

    // 페이지 FSM: 게임 선택과 모드 선택은 분리한다.
    always @(posedge clk or posedge rst) begin
        if (rst) begin state<=HOME; difficulty<=0; rank_scroll<=0; rank_game<=0; caught<=0; end
        else if (frame_commit) begin
            if (reset_map) caught<=0;
            case (state)
                HOME: begin
                    difficulty<=0;
                    if (frame_command==5'h1A) state<=MENU;
                    else if (direction_key) state<=PLAY;
                end
                MENU: begin
                    if (frame_command==5'h11) state<=MODE;
                    else if (frame_command==5'h17) begin state<=RANK; rank_scroll<=0; rank_game<=0; end
                    else if (frame_command==5'h1A || frame_command==5'h1B) state<=HOME;
                end
                MODE: begin
                    if (frame_command==5'h11) begin difficulty<=0; state<=PLAY; end
                    else if (frame_command==5'h12) begin difficulty<=1; state<=PLAY; end
                    else if (frame_command==5'h13) begin difficulty<=3; state<=PLAY; end
                    else if (frame_command==5'h14) begin difficulty<=4; state<=PLAY; end
                    else if (frame_command==5'h15) begin difficulty<=2; state<=PLAY; end
                    else if (frame_command==5'h1B) state<=MENU;
                    else if (frame_command==5'h1A) state<=HOME;
                end
                PLAY: begin
                    if (frame_command==5'h1D) state<=PAUSE;
                    else if (player_crash) begin state<=OVER; caught<=frame_caught && !frame_crash; end
                end
                PAUSE: begin
                    if (frame_command==5'h1B || frame_command==5'h1C) state<=PLAY;
                    else if (frame_command==5'h1A) begin state<=HOME; difficulty<=0; end
                end
                OVER: begin
                    if (frame_command==5'h1C) state<=PLAY;
                    else if (frame_command==5'h1A) begin state<=HOME; difficulty<=0; end
                    else if (frame_command==5'h1B) state<=MODE;
                end
                RANK: begin
                    if (frame_command==5'h1A) state<=HOME;
                    else if (frame_command==5'h1B) state<=MENU;
                    else if (frame_command==5'h10) begin
                        rank_game <= (rank_game==0) ? 2'd2 : rank_game-1'b1;
                        rank_scroll<=0;
                    end else if (frame_command==5'h1E) begin
                        rank_game <= (rank_game==2) ? 2'd0 : rank_game+1'b1;
                        rank_scroll<=0;
                    end else if (rank_game==0 && frame_command>=5'h11 && frame_command<=5'h15) rank_scroll<=0;
                    else if (frame_command==5'h18 && rank_scroll>0) rank_scroll<=rank_scroll-1'b1;
                    else if (frame_command==5'h1F && rank_scroll<7 && rank_game==0) rank_scroll<=rank_scroll+1'b1;
                end
                default: state<=HOME;
            endcase
        end
    end
    // 최상단의 같은 지형 연속 길이. 행이 실제 생성될 때만 변경한다.
    always @(posedge clk or posedge rst) begin
        if (rst) run_length<=1;
        else if (frame_commit) begin
            if (reset_map) run_length<=1;
            else if (state==PLAY && frame_command!=5'h1D && !player_crash && shift_row) begin
                if (queued_kind==preview[19] && (queued_kind==ROAD || queued_kind==RIVER))
                    run_length<=run_length+1'b1;
                else run_length<=1;
            end
        end
    end
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            preview[0]<=1;
            preview[1]<=1;
            preview[2]<=0;
            preview[3]<=2;
            preview[4]<=0;
            preview[5]<=4;
            preview[6]<=0;
            preview[7]<=3;
            preview[8]<=0;
            preview[9]<=1;
            preview[10]<=0;
            preview[11]<=2;
            preview[12]<=2;
            preview[13]<=0;
            preview[14]<=1;
            preview[15]<=0;
            preview[16]<=3;
            preview[17]<=0;
            preview[18]<=2;
            preview[19]<=0;
        end else if (frame_commit && reset_map) begin
            preview[0]<=1;
            preview[1]<=1;
            preview[2]<=0;
            preview[3]<=2;
            preview[4]<=0;
            preview[5]<=4;
            preview[6]<=0;
            preview[7]<=3;
            preview[8]<=0;
            preview[9]<=1;
            preview[10]<=0;
            preview[11]<=2;
            preview[12]<=2;
            preview[13]<=0;
            preview[14]<=1;
            preview[15]<=0;
            preview[16]<=3;
            preview[17]<=0;
            preview[18]<=2;
            preview[19]<=0;
        end else if (advance_row) begin
            preview[0]<=preview[1];
            preview[1]<=preview[2];
            preview[2]<=preview[3];
            preview[3]<=preview[4];
            preview[4]<=preview[5];
            preview[5]<=preview[6];
            preview[6]<=preview[7];
            preview[7]<=preview[8];
            preview[8]<=preview[9];
            preview[9]<=preview[10];
            preview[10]<=preview[11];
            preview[11]<=preview[12];
            preview[12]<=preview[13];
            preview[13]<=preview[14];
            preview[14]<=preview[15];
            preview[15]<=preview[16];
            preview[16]<=preview[17];
            preview[17]<=preview[18];
            preview[18]<=preview[19];
            preview[19]<=queued_kind;
        end
    end
    // 맵 초기화/이동. 두 초기화 경로의 내용은 동일하다.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            kind[0]<=GRASS; mask[0]<=20'h72071; blue_mask[0]<=20'h00000; direction[0]<=0; offset[0]<=0; lane_fast[0]<=0;
            kind[1]<=ROAD; mask[1]<=20'h0060C; blue_mask[1]<=20'h10000; direction[1]<=1; offset[1]<=0; lane_fast[1]<=0;
            kind[2]<=GRASS; mask[2]<=20'h4C0CE; blue_mask[2]<=20'h00000; direction[2]<=0; offset[2]<=0; lane_fast[2]<=0;
            kind[3]<=RIVER; mask[3]<=20'hF3CCC; blue_mask[3]<=20'h00000; direction[3]<=1; offset[3]<=0; lane_fast[3]<=0;
            kind[4]<=GRASS; mask[4]<=20'h00000; blue_mask[4]<=20'h00000; direction[4]<=0; offset[4]<=0; lane_fast[4]<=0;
            kind[5]<=LEAF; mask[5]<=20'h55555; blue_mask[5]<=20'h00000; direction[5]<=0; offset[5]<=0; lane_fast[5]<=0;
            kind[6]<=GRASS; mask[6]<=20'h00000; blue_mask[6]<=20'h00000; direction[6]<=0; offset[6]<=0; lane_fast[6]<=0;
            kind[7]<=GRASS; mask[7]<=20'h990B3; blue_mask[7]<=20'h00000; direction[7]<=0; offset[7]<=0; lane_fast[7]<=0;
            kind[8]<=RAIL; mask[8]<=20'h00000; blue_mask[8]<=20'h00000; direction[8]<=0; offset[8]<=0; lane_fast[8]<=0;
            kind[9]<=GRASS; mask[9]<=20'h00000; blue_mask[9]<=20'h00000; direction[9]<=0; offset[9]<=0; lane_fast[9]<=0;
            kind[10]<=ROAD; mask[10]<=20'h00183; blue_mask[10]<=20'h04000; direction[10]<=1; offset[10]<=0; lane_fast[10]<=0;
            kind[11]<=GRASS; mask[11]<=20'h00000; blue_mask[11]<=20'h00000; direction[11]<=0; offset[11]<=0; lane_fast[11]<=0;
            kind[12]<=GRASS; mask[12]<=20'h00000; blue_mask[12]<=20'h00000; direction[12]<=0; offset[12]<=0; lane_fast[12]<=0;
            kind[13]<=GRASS; mask[13]<=20'h00000; blue_mask[13]<=20'h00000; direction[13]<=0; offset[13]<=0; lane_fast[13]<=0;
            kind[14]<=GRASS; mask[14]<=20'h00000; blue_mask[14]<=20'h00000; direction[14]<=0; offset[14]<=0; lane_fast[14]<=0;
            kind[15]<=GRASS; mask[15]<=20'h00000; blue_mask[15]<=20'h00000; direction[15]<=0; offset[15]<=0; lane_fast[15]<=0;
        end else if (frame_commit) begin
            if (reset_map) begin
                kind[0]<=GRASS; mask[0]<=20'h72071; blue_mask[0]<=20'h00000; direction[0]<=0; offset[0]<=0; lane_fast[0]<=0;
                kind[1]<=ROAD; mask[1]<=20'h0060C; blue_mask[1]<=20'h10000; direction[1]<=1; offset[1]<=0; lane_fast[1]<=0;
                kind[2]<=GRASS; mask[2]<=20'h4C0CE; blue_mask[2]<=20'h00000; direction[2]<=0; offset[2]<=0; lane_fast[2]<=0;
                kind[3]<=RIVER; mask[3]<=20'hF3CCC; blue_mask[3]<=20'h00000; direction[3]<=1; offset[3]<=0; lane_fast[3]<=0;
                kind[4]<=GRASS; mask[4]<=20'h00000; blue_mask[4]<=20'h00000; direction[4]<=0; offset[4]<=0; lane_fast[4]<=0;
                kind[5]<=LEAF; mask[5]<=20'h55555; blue_mask[5]<=20'h00000; direction[5]<=0; offset[5]<=0; lane_fast[5]<=0;
                kind[6]<=GRASS; mask[6]<=20'h00000; blue_mask[6]<=20'h00000; direction[6]<=0; offset[6]<=0; lane_fast[6]<=0;
                kind[7]<=GRASS; mask[7]<=20'h990B3; blue_mask[7]<=20'h00000; direction[7]<=0; offset[7]<=0; lane_fast[7]<=0;
                kind[8]<=RAIL; mask[8]<=20'h00000; blue_mask[8]<=20'h00000; direction[8]<=0; offset[8]<=0; lane_fast[8]<=0;
                kind[9]<=GRASS; mask[9]<=20'h00000; blue_mask[9]<=20'h00000; direction[9]<=0; offset[9]<=0; lane_fast[9]<=0;
                kind[10]<=ROAD; mask[10]<=20'h00183; blue_mask[10]<=20'h04000; direction[10]<=1; offset[10]<=0; lane_fast[10]<=0;
                kind[11]<=GRASS; mask[11]<=20'h00000; blue_mask[11]<=20'h00000; direction[11]<=0; offset[11]<=0; lane_fast[11]<=0;
                kind[12]<=GRASS; mask[12]<=20'h00000; blue_mask[12]<=20'h00000; direction[12]<=0; offset[12]<=0; lane_fast[12]<=0;
                kind[13]<=GRASS; mask[13]<=20'h00000; blue_mask[13]<=20'h00000; direction[13]<=0; offset[13]<=0; lane_fast[13]<=0;
                kind[14]<=GRASS; mask[14]<=20'h00000; blue_mask[14]<=20'h00000; direction[14]<=0; offset[14]<=0; lane_fast[14]<=0;
                kind[15]<=GRASS; mask[15]<=20'h00000; blue_mask[15]<=20'h00000; direction[15]<=0; offset[15]<=0; lane_fast[15]<=0;
            end else if (state==OVER || state==HOME || (state==PLAY && frame_command!=5'h1D && !player_crash)) begin
                if (shift_row) begin
                    kind[15]<=kind[14]; mask[15]<=moved_mask[14]; blue_mask[15]<=moved_blue[14]; direction[15]<=direction[14]; offset[15]<=stored_offset[14]; lane_fast[15]<=lane_fast[14];
                    kind[14]<=kind[13]; mask[14]<=moved_mask[13]; blue_mask[14]<=moved_blue[13]; direction[14]<=direction[13]; offset[14]<=stored_offset[13]; lane_fast[14]<=lane_fast[13];
                    kind[13]<=kind[12]; mask[13]<=moved_mask[12]; blue_mask[13]<=moved_blue[12]; direction[13]<=direction[12]; offset[13]<=stored_offset[12]; lane_fast[13]<=lane_fast[12];
                    kind[12]<=kind[11]; mask[12]<=moved_mask[11]; blue_mask[12]<=moved_blue[11]; direction[12]<=direction[11]; offset[12]<=stored_offset[11]; lane_fast[12]<=lane_fast[11];
                    kind[11]<=kind[10]; mask[11]<=moved_mask[10]; blue_mask[11]<=moved_blue[10]; direction[11]<=direction[10]; offset[11]<=stored_offset[10]; lane_fast[11]<=lane_fast[10];
                    kind[10]<=kind[9]; mask[10]<=moved_mask[9]; blue_mask[10]<=moved_blue[9]; direction[10]<=direction[9]; offset[10]<=stored_offset[9]; lane_fast[10]<=lane_fast[9];
                    kind[9]<=kind[8]; mask[9]<=moved_mask[8]; blue_mask[9]<=moved_blue[8]; direction[9]<=direction[8]; offset[9]<=stored_offset[8]; lane_fast[9]<=lane_fast[8];
                    kind[8]<=kind[7]; mask[8]<=moved_mask[7]; blue_mask[8]<=moved_blue[7]; direction[8]<=direction[7]; offset[8]<=stored_offset[7]; lane_fast[8]<=lane_fast[7];
                    kind[7]<=kind[6]; mask[7]<=moved_mask[6]; blue_mask[7]<=moved_blue[6]; direction[7]<=direction[6]; offset[7]<=stored_offset[6]; lane_fast[7]<=lane_fast[6];
                    kind[6]<=kind[5]; mask[6]<=moved_mask[5]; blue_mask[6]<=moved_blue[5]; direction[6]<=direction[5]; offset[6]<=stored_offset[5]; lane_fast[6]<=lane_fast[5];
                    kind[5]<=kind[4]; mask[5]<=moved_mask[4]; blue_mask[5]<=moved_blue[4]; direction[5]<=direction[4]; offset[5]<=stored_offset[4]; lane_fast[5]<=lane_fast[4];
                    kind[4]<=kind[3]; mask[4]<=moved_mask[3]; blue_mask[4]<=moved_blue[3]; direction[4]<=direction[3]; offset[4]<=stored_offset[3]; lane_fast[4]<=lane_fast[3];
                    kind[3]<=kind[2]; mask[3]<=moved_mask[2]; blue_mask[3]<=moved_blue[2]; direction[3]<=direction[2]; offset[3]<=stored_offset[2]; lane_fast[3]<=lane_fast[2];
                    kind[2]<=kind[1]; mask[2]<=moved_mask[1]; blue_mask[2]<=moved_blue[1]; direction[2]<=direction[1]; offset[2]<=stored_offset[1]; lane_fast[2]<=lane_fast[1];
                    kind[1]<=kind[0]; mask[1]<=moved_mask[0]; blue_mask[1]<=moved_blue[0]; direction[1]<=direction[0]; offset[1]<=stored_offset[0]; lane_fast[1]<=lane_fast[0];
                    kind[0]<=new_kind; mask[0]<=new_mask; blue_mask[0]<=new_blue; direction[0]<=new_direction; offset[0]<=0; lane_fast[0]<=new_fast;
                end else begin
                    offset[0]<=stored_offset[0]; mask[0]<=moved_mask[0]; blue_mask[0]<=moved_blue[0];
                    offset[1]<=stored_offset[1]; mask[1]<=moved_mask[1]; blue_mask[1]<=moved_blue[1];
                    offset[2]<=stored_offset[2]; mask[2]<=moved_mask[2]; blue_mask[2]<=moved_blue[2];
                    offset[3]<=stored_offset[3]; mask[3]<=moved_mask[3]; blue_mask[3]<=moved_blue[3];
                    offset[4]<=stored_offset[4]; mask[4]<=moved_mask[4]; blue_mask[4]<=moved_blue[4];
                    offset[5]<=stored_offset[5]; mask[5]<=moved_mask[5]; blue_mask[5]<=moved_blue[5];
                    offset[6]<=stored_offset[6]; mask[6]<=moved_mask[6]; blue_mask[6]<=moved_blue[6];
                    offset[7]<=stored_offset[7]; mask[7]<=moved_mask[7]; blue_mask[7]<=moved_blue[7];
                    offset[8]<=stored_offset[8]; mask[8]<=moved_mask[8]; blue_mask[8]<=moved_blue[8];
                    offset[9]<=stored_offset[9]; mask[9]<=moved_mask[9]; blue_mask[9]<=moved_blue[9];
                    offset[10]<=stored_offset[10]; mask[10]<=moved_mask[10]; blue_mask[10]<=moved_blue[10];
                    offset[11]<=stored_offset[11]; mask[11]<=moved_mask[11]; blue_mask[11]<=moved_blue[11];
                    offset[12]<=stored_offset[12]; mask[12]<=moved_mask[12]; blue_mask[12]<=moved_blue[12];
                    offset[13]<=stored_offset[13]; mask[13]<=moved_mask[13]; blue_mask[13]<=moved_blue[13];
                    offset[14]<=stored_offset[14]; mask[14]<=moved_mask[14]; blue_mask[14]<=moved_blue[14];
                    offset[15]<=stored_offset[15]; mask[15]<=moved_mask[15]; blue_mask[15]<=moved_blue[15];
                end
            end
        end
    end
    // 플레이어, 카메라, 점수 레지스터.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            player_x<=336; player_y<=15; started<=0; scroll_count<=0; scroll_px<=0; follow_camera<=0;
            train_count<=0; random_reg<=16'hACE1; distance<=0; best_distance<=0;
            dig3<=0; dig2<=0; dig1<=0; dig0<=0;
        end else if (frame_commit) begin
            if (reset_map) begin
                player_x<=336; player_y<=15; started<=0; scroll_count<=0; scroll_px<=0; follow_camera<=0;
                train_count<=0; distance<=0; best_distance<=0; dig3<=0; dig2<=0; dig1<=0; dig0<=0;
            end else if (state==OVER) begin
                train_count<=next_train_count;
            end else if (state==HOME) begin
                player_x<=move_x; player_y<=move_y; distance<=move_distance;
                train_count<=next_train_count;
                random_reg<={random_reg[14:0],random_reg[15]^random_reg[13]^random_reg[12]^random_reg[10]};
            end else if (state==PLAY && frame_command!=5'h1D && !player_crash) begin
                player_x<=final_x;
                if (shift_row) player_y<=move_y+1'b1;
                else player_y<=move_y;
                scroll_px<=next_scroll_px;
                follow_camera<=fast_camera;
                train_count<=next_train_count;
                random_reg<={random_reg[14:0],random_reg[15]^random_reg[13]^random_reg[12]^random_reg[10]};
                if (begin_run) begin started<=1; scroll_count<=0; distance<=move_distance; best_distance<=move_distance; end
                else if (!started) distance<=move_distance;
                else if (started) begin
                    if (scroll_step!=0) scroll_count<=0;
                    else scroll_count<=scroll_count+1'b1;
                    distance<=move_distance;
                    if (move_distance>best_distance) begin
                        best_distance<=move_distance;
                        if (!(dig3==9 && dig2==9 && dig1==9 && dig0==9)) begin
                            if (dig0==9) begin
                                dig0<=0;
                                if (dig1==9) begin
                                    dig1<=0;
                                    if (dig2==9) begin dig2<=0; dig3<=dig3+1'b1; end
                                    else dig2<=dig2+1'b1;
                                end else dig1<=dig1+1'b1;
                            end else dig0<=dig0+1'b1;
                        end
                    end
                end
            end
        end
    end
    // 파란 닭: 5개 후보를 병렬 검사하고 거리/위험도 기준으로 선택한다.
    // CPU_MOVE_FRAMES만 변경해도 반응 속도를 조정할 수 있다.
    wire tag_mode;
    assign tag_mode=(difficulty==1 || difficulty==3 || difficulty==4);
    assign cpu_visible = (tag_mode && cpu_active && state==PLAY);
    assign cpu_top = ({1'b0,cpu_y,5'b0}-10'd32)+scroll_px;
    assign player_crash = frame_crash || frame_caught;
    // 술래잡기: CPU 좌표 -> 플레이어 다음 위치.
    // Smart: 플레이어 레지스터에 저장된 파란 닭 좌표 -> 화면 위쪽(0행).
    // 0행은 이동 불가한 예비 행이므로 목표의 방향만 나타낸다.
    assign ai_x=smart_mode ? player_x : cpu_x;
    assign ai_y=smart_mode ? player_y : cpu_y;
    assign ai_target_x=smart_mode ? ((kind[ai_y]==GRASS) ? 10'd320 : player_x) : easy_target_x;
    assign ai_target_y=smart_mode ? 4'd0 : easy_target_y;
    // 화면 이탈 검사는 15행에서만 가능. 그 행에는 빠른 카메라가 작동하지 않는다.
    assign ai_scroll_step=smart_mode ? ((started && auto_pixel) ? 5'd1 : 5'd0) : easy_scroll_step;
    wire cpu_move_due;
    assign cpu_move_due = (difficulty==1) ? (cpu_timer>=3*CPU_MOVE_FRAMES-1) :
                          (difficulty==3) ? (cpu_timer>=2*CPU_MOVE_FRAMES-1) :
                                            (cpu_timer>=CPU_MOVE_FRAMES-1);
    reg [9:0] cpu_next_x;
    reg [3:0] cpu_next_y;
    reg [2:0] cpu_choice;
    reg cpu_safe;
    reg [11:0] cpu_cost;
    wire [9:0] cand_wait_x, out_wait_x;
    wire [3:0] cand_wait_y;
    wire safe_wait;
    wire [11:0] cost_wait;
    assign cand_wait_x=ai_x;
    assign cand_wait_y=ai_y;
    cpu_candidate u_cpu_wait(cand_wait_x,cand_wait_y,ai_y,(1'b1),
        kind[cand_wait_y],mask[cand_wait_y],blue_mask[cand_wait_y],next_offset[cand_wait_y],
        direction[cand_wait_y],speed[cand_wait_y],(departing_valid && cand_wait_y==15 ? frozen_train_active : next_train_active),
        (departing_valid && cand_wait_y==15 ? frozen_train_pos : next_train_pos),
        scroll_px,ai_scroll_step,ai_target_x,ai_target_y,12'd40,
        out_wait_x,safe_wait,cost_wait);
    wire [9:0] cand_up_x, out_up_x;
    wire [3:0] cand_up_y;
    wire safe_up;
    wire [11:0] cost_up;
    wire [9:0] vertical_x;
    assign vertical_x=(kind[ai_y]==RIVER) ? {ai_x[9:5],5'b10000} : ai_x;
    assign cand_up_x=vertical_x;
    assign cand_up_y=ai_y-1'b1;
    cpu_candidate u_cpu_up(cand_up_x,cand_up_y,ai_y,(ai_y>1),
        kind[cand_up_y],mask[cand_up_y],blue_mask[cand_up_y],next_offset[cand_up_y],
        direction[cand_up_y],speed[cand_up_y],(departing_valid && cand_up_y==15 ? frozen_train_active : next_train_active),
        (departing_valid && cand_up_y==15 ? frozen_train_pos : next_train_pos),
        scroll_px,ai_scroll_step,ai_target_x,ai_target_y,(cpu_last==3'd2 ? 12'd12 : 12'd0),
        out_up_x,safe_up,cost_up);
    wire [9:0] cand_down_x, out_down_x;
    wire [3:0] cand_down_y;
    wire safe_down;
    wire [11:0] cost_down;
    assign cand_down_x=vertical_x;
    assign cand_down_y=ai_y+1'b1;
    cpu_candidate u_cpu_down(cand_down_x,cand_down_y,ai_y,(ai_y<15),
        kind[cand_down_y],mask[cand_down_y],blue_mask[cand_down_y],next_offset[cand_down_y],
        direction[cand_down_y],speed[cand_down_y],(departing_valid && cand_down_y==15 ? frozen_train_active : next_train_active),
        (departing_valid && cand_down_y==15 ? frozen_train_pos : next_train_pos),
        scroll_px,ai_scroll_step,ai_target_x,ai_target_y,(cpu_last==3'd1 ? 12'd12 : 12'd0),
        out_down_x,safe_down,cost_down);
    wire [9:0] cand_left_x, out_left_x;
    wire [3:0] cand_left_y;
    wire safe_left;
    wire [11:0] cost_left;
    assign cand_left_x=ai_x-10'd32;
    assign cand_left_y=ai_y;
    cpu_candidate u_cpu_left(cand_left_x,cand_left_y,ai_y,(ai_x>=42),
        kind[cand_left_y],mask[cand_left_y],blue_mask[cand_left_y],next_offset[cand_left_y],
        direction[cand_left_y],speed[cand_left_y],(departing_valid && cand_left_y==15 ? frozen_train_active : next_train_active),
        (departing_valid && cand_left_y==15 ? frozen_train_pos : next_train_pos),
        scroll_px,ai_scroll_step,ai_target_x,ai_target_y,(cpu_last==3'd4 ? 12'd12 : 12'd0),
        out_left_x,safe_left,cost_left);
    wire [9:0] cand_right_x, out_right_x;
    wire [3:0] cand_right_y;
    wire safe_right;
    wire [11:0] cost_right;
    assign cand_right_x=ai_x+10'd32;
    assign cand_right_y=ai_y;
    cpu_candidate u_cpu_right(cand_right_x,cand_right_y,ai_y,(ai_x<=598),
        kind[cand_right_y],mask[cand_right_y],blue_mask[cand_right_y],next_offset[cand_right_y],
        direction[cand_right_y],speed[cand_right_y],(departing_valid && cand_right_y==15 ? frozen_train_active : next_train_active),
        (departing_valid && cand_right_y==15 ? frozen_train_pos : next_train_pos),
        scroll_px,ai_scroll_step,ai_target_x,ai_target_y,(cpu_last==3'd3 ? 12'd12 : 12'd0),
        out_right_x,safe_right,cost_right);
    // 한 칸 옆으로 이동한 뒤 전진/후진 가능한지도 조사해 우회로에 가산점을 준다.
    wire [3:0] probe_y;
    wire probe_legal, direct_safe, probe_left_safe, probe_right_safe;
    wire [9:0] probe_left_x,probe_right_x;
    wire [11:0] probe_left_cost,probe_right_cost,adjust_left_cost,adjust_right_cost;
    assign probe_y=(ai_y>ai_target_y) ? ai_y-1'b1 : ai_y+1'b1;
    assign probe_legal=(ai_y>ai_target_y && ai_y>1) || (ai_y<ai_target_y && ai_y<15);
    assign direct_safe=(ai_y>ai_target_y) ? safe_up : safe_down;
    cpu_candidate u_probe_left(out_left_x,probe_y,ai_y,probe_legal,
        kind[probe_y],mask[probe_y],blue_mask[probe_y],next_offset[probe_y],
        direction[probe_y],speed[probe_y],(departing_valid && probe_y==15 ? frozen_train_active : next_train_active),
        (departing_valid && probe_y==15 ? frozen_train_pos : next_train_pos),
        scroll_px,ai_scroll_step,ai_target_x,ai_target_y,12'd0,probe_left_x,probe_left_safe,probe_left_cost);
    cpu_candidate u_probe_right(out_right_x,probe_y,ai_y,probe_legal,
        kind[probe_y],mask[probe_y],blue_mask[probe_y],next_offset[probe_y],
        direction[probe_y],speed[probe_y],(departing_valid && probe_y==15 ? frozen_train_active : next_train_active),
        (departing_valid && probe_y==15 ? frozen_train_pos : next_train_pos),
        scroll_px,ai_scroll_step,ai_target_x,ai_target_y,12'd0,probe_right_x,probe_right_safe,probe_right_cost);
    assign adjust_left_cost=(probe_legal && !direct_safe && probe_left_safe) ?
        ((cost_left>24) ? cost_left-12'd24 : 12'd0) : cost_left;
    assign adjust_right_cost=(probe_legal && !direct_safe && probe_right_safe) ?
        ((cost_right>24) ? cost_right-12'd24 : 12'd0) : cost_right;
    reg following_wall;
    reg [3:0] wall_row;
    wire forward_tree;
    assign forward_tree=(ai_y>1 && kind[cand_up_y]==GRASS && mask[cand_up_y][ai_x[9:5]]);
    always @(posedge clk or posedge rst) begin
        if (rst) begin following_wall<=0; wall_row<=0; end
        else if (frame_commit) begin
            if (reset_map || state!=PLAY) following_wall<=0;
            else if (frame_command!=5'h1D && !player_crash) begin
                if (!following_wall && forward_tree) begin
                    following_wall<=1;
                    wall_row<=ai_y+shift_row;
                end else if (following_wall && ai_y<wall_row && !forward_tree && safe_up)
                    following_wall<=0;
                else if (shift_row && wall_row<15) wall_row<=wall_row+1'b1;
            end
        end
    end
    reg [2:0] detour;
    always @(*) begin
        detour=0;
        // 벽을 오른손에 두고 오른쪽, 직진, 왼쪽, 후진 순서로 안전한 칸을 찾는다.
        case (cpu_last)
            1: begin
                if (safe_right) detour=4;
                else if (safe_up) detour=1;
                else if (safe_left) detour=3;
                else if (safe_down) detour=2;
            end
            2: begin
                if (safe_left) detour=3;
                else if (safe_down) detour=2;
                else if (safe_right) detour=4;
                else if (safe_up) detour=1;
            end
            3: begin
                if (safe_up) detour=1;
                else if (safe_left) detour=3;
                else if (safe_down) detour=2;
                else if (safe_right) detour=4;
            end
            4: begin
                if (safe_down) detour=2;
                else if (safe_right) detour=4;
                else if (safe_up) detour=1;
                else if (safe_left) detour=3;
            end
            default: begin
                if (safe_left) detour=3;
                else if (safe_right) detour=4;
                else if (safe_down) detour=2;
            end
        endcase
        if (following_wall && ai_y==wall_row && !forward_tree && safe_up) detour=1;
        // 긴 벽 옆에서는 같은 방향을 유지하고, 막힌 끝에서만 돌아선다.
        if (forward_tree && cpu_last!=2 && (safe_left || safe_right)) begin
            if (cpu_last==3 && safe_left) detour=3;
            else if (cpu_last==4 && safe_right) detour=4;
            else if (safe_left && (!safe_right || ai_x>=320)) detour=3;
            else detour=4;
        end
    end
    // 후보 계산과 최종 비교 사이에 픽셀 클럭 레지스터를 둔다.
    reg safe_wait_q, safe_up_q, safe_down_q, safe_left_q, safe_right_q;
    reg [9:0] out_wait_x_q, out_up_x_q, out_down_x_q, out_left_x_q, out_right_x_q;
    reg [11:0] cost_wait_q, cost_up_q, cost_down_q, adjust_left_cost_q, adjust_right_cost_q;
    reg [2:0] detour_q;
    reg use_detour_q,prefer_left_q,prefer_right_q;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            safe_wait_q<=0; safe_up_q<=0; safe_down_q<=0; safe_left_q<=0; safe_right_q<=0;
            out_wait_x_q<=0; out_up_x_q<=0; out_down_x_q<=0; out_left_x_q<=0; out_right_x_q<=0;
            cost_wait_q<=0; cost_up_q<=0; cost_down_q<=0; adjust_left_cost_q<=0; adjust_right_cost_q<=0;
            detour_q<=0;
            use_detour_q<=0; prefer_left_q<=0; prefer_right_q<=0;
        end else begin
            safe_wait_q<=safe_wait;
            safe_up_q<=safe_up;
            safe_down_q<=safe_down;
            safe_left_q<=safe_left;
            safe_right_q<=safe_right;
            out_wait_x_q<=out_wait_x;
            out_up_x_q<=out_up_x;
            out_down_x_q<=out_down_x;
            out_left_x_q<=out_left_x;
            out_right_x_q<=out_right_x;
            cost_wait_q<=cost_wait;
            cost_up_q<=cost_up;
            cost_down_q<=cost_down;
            adjust_left_cost_q<=adjust_left_cost;
            adjust_right_cost_q<=adjust_right_cost;
            detour_q<=detour;
            use_detour_q<=(smart_mode || ai_target_y<ai_y) &&
                (forward_tree || (following_wall && ai_y>=wall_row));
            prefer_left_q<=smart_mode && kind[ai_y]==GRASS && ai_x>336;
            prefer_right_q<=smart_mode && kind[ai_y]==GRASS && ai_x<304;
        end
    end
    always @(*) begin
        cpu_next_x=out_wait_x_q; cpu_next_y=ai_y;
        cpu_choice=0; cpu_safe=safe_wait_q; cpu_cost=cost_wait_q;
        // 이동 주기가 되거나 제자리가 위험하면 회피 동작 허용.
        if (cpu_move_due || !safe_wait_q) begin
            if (safe_up_q && (!cpu_safe || cost_up_q<cpu_cost)) begin
                cpu_next_x=out_up_x_q; cpu_next_y=cand_up_y;
                cpu_choice=3'd1; cpu_safe=1; cpu_cost=cost_up_q;
            end
            if (safe_down_q && (!cpu_safe || cost_down_q<cpu_cost)) begin
                cpu_next_x=out_down_x_q; cpu_next_y=cand_down_y;
                cpu_choice=3'd2; cpu_safe=1; cpu_cost=cost_down_q;
            end
            if (safe_left_q && (!cpu_safe || (adjust_left_cost_q<cpu_cost || (prefer_left_q && adjust_left_cost_q==cpu_cost)))) begin
                cpu_next_x=out_left_x_q; cpu_next_y=cand_left_y;
                cpu_choice=3'd3; cpu_safe=1; cpu_cost=adjust_left_cost_q;
            end
            if (safe_right_q && (!cpu_safe || (adjust_right_cost_q<cpu_cost || (prefer_right_q && adjust_right_cost_q==cpu_cost)))) begin
                cpu_next_x=out_right_x_q; cpu_next_y=cand_right_y;
                cpu_choice=3'd4; cpu_safe=1; cpu_cost=adjust_right_cost_q;
            end
            if (use_detour_q) begin
                case (detour_q)
                    1: begin cpu_next_x=out_up_x_q; cpu_next_y=cand_up_y; end
                    2: begin cpu_next_x=out_down_x_q; cpu_next_y=cand_down_y; end
                    3: begin cpu_next_x=out_left_x_q; cpu_next_y=ai_y; end
                    4: begin cpu_next_x=out_right_x_q; cpu_next_y=ai_y; end
                    default: begin cpu_next_x=out_wait_x_q; cpu_next_y=ai_y; end
                endcase
                cpu_choice=detour_q;
                cpu_safe=(detour_q!=0 || safe_wait_q);
            end
        end
    end
    // 픽셀 클럭으로 결정 결과를 저장하여 조합회로의 피드백을 차단한다.
    // 프레임 끝에서 이 결과를 명령과 함께 보관한다.
    always @(posedge clk or posedge rst) begin
        if (rst) smart_choice<=0;
        else if (state!=PLAY || !smart_mode) smart_choice<=0;
        else smart_choice<=cpu_choice;
    end
    // 두 닭의 가로 영역이 겹치고 같은 행에 있으면 술래잡기 종료.
    assign cpu_caught = (tag_mode && cpu_active && started && cpu_safe &&
                         cpu_next_y==easy_target_y &&
                         cpu_next_x+11'd20>easy_target_x && easy_target_x+11'd20>cpu_next_x);
    // 장애물 충돌 또는 화면 이탈 시 CPU는 뒤쪽 안전 초원에서 재등장한다.
    // 플레이어보다 앞에 순간이동하지 않는다.
    wire spawn15,spawn14,spawn13;
    assign spawn15=(move_y<15 && scroll_px+scroll_step<16 && !shift_row && kind[15]==GRASS && !mask[15][10]);
    assign spawn14=(move_y<14 && !shift_row && kind[14]==GRASS && !mask[14][10]);
    assign spawn13=(move_y<13 && !shift_row && kind[13]==GRASS && !mask[13][10]);
    always @(posedge clk or posedge rst) begin
        if (rst) begin cpu_active<=0; cpu_x<=336; cpu_y<=15; cpu_timer<=0; cpu_last<=0; end
        else if (frame_commit) begin
            if (reset_map || state==HOME || state==MENU || state==MODE) begin
                cpu_active<=0; cpu_x<=336; cpu_y<=15; cpu_timer<=0; cpu_last<=0;
            end else if (state==PLAY && smart_mode && frame_command!=5'h1D && !player_crash) begin
                cpu_active<=0; // Smart에서는 두 번째 닭을 만들지 않는다.
                if (frame_smart_choice!=0 || cpu_move_due) cpu_timer<=0;
                else cpu_timer<=cpu_timer+1'b1;
                if (frame_smart_choice!=0) cpu_last<=frame_smart_choice;
            end else if (state==PLAY && tag_mode && frame_command!=5'h1D && !player_crash) begin
                if (started || begin_run) begin
                    if (!cpu_active) begin
                        if (spawn15 || spawn14 || spawn13) begin
                            cpu_active<=1; cpu_x<=336;
                            if (spawn15) cpu_y<=15;
                            else if (spawn14) cpu_y<=14;
                            else cpu_y<=13;
                            cpu_timer<=0; cpu_last<=0;
                        end
                    end else if (!chosen_cpu_safe || (shift_row && chosen_cpu_y==15)) begin
                        cpu_active<=0; cpu_timer<=0; cpu_last<=0;
                    end else begin
                        cpu_x<=chosen_cpu_x;
                        if (shift_row) cpu_y<=chosen_cpu_y+1'b1;
                        else cpu_y<=chosen_cpu_y;
                        if (chosen_cpu_move!=0 || cpu_move_due) cpu_timer<=0;
                        else cpu_timer<=cpu_timer+1'b1;
                        if (chosen_cpu_move!=0) cpu_last<=chosen_cpu_move;
                    end
                end
            end
        end
    end

    // 마지막 유효 픽셀에서 명령을 보관하고 블랭킹에서 네 클럭 뒤 반영한다.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            frame_move<=0; frame_cpu<=0; frame_collision<=0; frame_commit<=0;
            frame_command<=0; frame_smart_choice<=0;
            easy_target_x<=0; easy_target_y<=0; easy_scroll_step<=0;
            chosen_cpu_x<=0; chosen_cpu_y<=0; chosen_cpu_move<=0; chosen_cpu_safe<=0;
            frame_caught<=0; frame_crash<=0;
        end else begin
            frame_move<=frame_tick;
            frame_cpu<=frame_move;
            frame_collision<=frame_cpu;
            frame_commit<=frame_collision;
            if (frame_tick) begin
                frame_command<=command;
                frame_smart_choice<=smart_choice;
            end
            if (frame_move) begin
                easy_target_x<=final_x; easy_target_y<=move_y; easy_scroll_step<=scroll_step;
            end
            if (frame_collision) begin
                chosen_cpu_x<=cpu_next_x; chosen_cpu_y<=cpu_next_y;
                chosen_cpu_move<=cpu_choice; chosen_cpu_safe<=cpu_safe;
                frame_caught<=cpu_caught;
                frame_crash<=crash;
            end
        end
    end

endmodule
