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
    input [9:0] x,y;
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
    reg [19:0] mask [0:15];
    reg [19:0] blue_mask [0:15];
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
    reg [2:0] new_kind;
    reg [19:0] new_mask,new_blue;
    reg new_direction;
    reg [2:0] chance_level;
    wire [15:0] score_bcd;
    wire new_fast, new_dense, direction_key;
    wire [10:0] map_y;
    wire [3:0] render_row;
    wire [9:0] render_x,render_offset;
    wire [19:0] render_mask,render_blue;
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
    reg [19:0] test_mask,test_blue,tree_mask;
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

    // 화면 위의 32픽셀짜리 예비 행을 포함해서 좌표 변환.
    assign map_y = y + 11'd32 - scroll_px;
    // 4픽셀 높은 초원의 윗면은 역투영에서 두 축을 8씩 이동한다.
    wire [10:0] high_y;
    wire high_grass;
    wire [9:0] surface_x;
    assign high_y=map_y+8;
    assign high_grass=(x<632 && high_y<512 && kind[high_y[8:5]]==GRASS);
    // 차량과 통나무의 윗면을 4화면픽셀 높이에서 읽는다.
    wire [9:0] raised_x,raised_local,raised_offset;
    wire [3:0] raised_row;
    wire lane_top;
    assign raised_x=x+10'd8;
    assign raised_row=high_y[8:5];
    assign raised_offset=offset[raised_row];
    assign raised_local=(raised_x>=raised_offset) ? raised_x-raised_offset : raised_x+11'd640-raised_offset;
    assign lane_top=(x<632 && high_y<512 && high_y[4:0]>=4 && high_y[4:0]<26 &&
        ((kind[raised_row]==ROAD && (mask[raised_row][raised_local[9:5]] || blue_mask[raised_row][raised_local[9:5]])) ||
         (kind[raised_row]==RIVER && mask[raised_row][raised_local[9:5]])));
    wire [4:0] tile_left,tile_right;
    assign tile_left=(render_x[9:5]==0) ? 5'd19 : render_x[9:5]-1'b1;
    assign tile_right=(render_x[9:5]==19) ? 5'd0 : render_x[9:5]+1'b1;
    assign lane_style={lane_top,direction[render_row],small_car_on || !render_mask[tile_left],
                       small_car_on || !render_mask[tile_right]};
    assign surface_x=(high_grass || lane_top) ? x+8 : x;
    assign render_row=(high_grass || lane_top) ? high_y[8:5] : map_y[8:5];
    // 수관의 윗면(14px)과 측면(8px)을 독립적으로 역투영한다.
    wire [10:0] crown_x,crown_y,side_x,side_y;
    wire crown_on,side_on;
    assign crown_x=x+11'd28; assign crown_y=map_y+11'd28;
    assign side_x=x+11'd16; assign side_y=map_y+11'd16;
    assign crown_on=(crown_x<640 && crown_y<512 && kind[crown_y[8:5]]==GRASS &&
        mask[crown_y[8:5]][crown_x[9:5]] && crown_x[4:0]>=4 && crown_x[4:0]<28 &&
        crown_y[4:0]>=4 && crown_y[4:0]<28);
    assign side_on=(side_x<640 && side_y<512 && kind[side_y[8:5]]==GRASS &&
        mask[side_y[8:5]][side_x[9:5]] && side_x[4:0]>=4 && side_x[4:0]<28 &&
        side_y[4:0]>=4 && side_y[4:0]<28);
    assign row_pixel=crown_on ? crown_y[4:0] : side_on ? side_y[4:0] :
                     (high_grass || lane_top) ? high_y[4:0] : map_y[4:0];
    assign terrain=crown_on ? 3'd5 : side_on ? ((side_x[4:0]>side_y[4:0]) ? 3'd6 : 3'd7) : kind[render_row];
    assign render_offset = offset[render_row];
    assign render_mask = mask[render_row];
    assign render_blue = blue_mask[render_row];
    assign render_x = (surface_x >= render_offset) ? surface_x-render_offset : surface_x+11'd640-render_offset;
    assign object_pixel=crown_on ? crown_x[4:0] : side_on ? side_x[4:0] : render_x[4:0];
    assign player_top = ({1'b0,player_y,5'b0} - 10'd32) + scroll_px;
    assign train_active = (train_count>=180 && train_count<276);
    assign train_pos = (train_count-11'd180)<<3;
    assign next_train_count = (train_count==299) ? 0 : train_count+1'b1;
    assign next_train_active = (next_train_count>=180 && next_train_count<276);
    assign next_train_pos = (next_train_count-11'd180)<<3;
    // 빨간 신호는 경고 1초 + 기차 통과 동안 켜짐.
    assign warning_on = (terrain==GRASS && !high_grass) || (terrain==RAIL && train_count>=120 && train_count<276);
    assign object_on = (terrain==RAIL) ?
        (train_active && x+11'd128>=train_pos && x+11'd128<train_pos+11'd128) :
        render_mask[render_x[9:5]];
    assign small_car_on = (terrain==ROAD && render_blue[render_x[9:5]]);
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
    assign next_offset[0] = direction[0] ?
        ((offset[0]+11'd0+speed[0]>=640) ? offset[0]+11'd0+speed[0]-640 : offset[0]+speed[0]) :
        ((offset[0]<speed[0]) ? offset[0]+11'd640-speed[0] : offset[0]-speed[0]);
    assign speed[1] = (kind[1]==ROAD) ? (lane_fast[1] ? 3'd4 : 3'd2) :
                      (kind[1]==RIVER) ? (lane_fast[1] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[1] = direction[1] ?
        ((offset[1]+11'd0+speed[1]>=640) ? offset[1]+11'd0+speed[1]-640 : offset[1]+speed[1]) :
        ((offset[1]<speed[1]) ? offset[1]+11'd640-speed[1] : offset[1]-speed[1]);
    assign speed[2] = (kind[2]==ROAD) ? (lane_fast[2] ? 3'd4 : 3'd2) :
                      (kind[2]==RIVER) ? (lane_fast[2] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[2] = direction[2] ?
        ((offset[2]+11'd0+speed[2]>=640) ? offset[2]+11'd0+speed[2]-640 : offset[2]+speed[2]) :
        ((offset[2]<speed[2]) ? offset[2]+11'd640-speed[2] : offset[2]-speed[2]);
    assign speed[3] = (kind[3]==ROAD) ? (lane_fast[3] ? 3'd4 : 3'd2) :
                      (kind[3]==RIVER) ? (lane_fast[3] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[3] = direction[3] ?
        ((offset[3]+11'd0+speed[3]>=640) ? offset[3]+11'd0+speed[3]-640 : offset[3]+speed[3]) :
        ((offset[3]<speed[3]) ? offset[3]+11'd640-speed[3] : offset[3]-speed[3]);
    assign speed[4] = (kind[4]==ROAD) ? (lane_fast[4] ? 3'd4 : 3'd2) :
                      (kind[4]==RIVER) ? (lane_fast[4] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[4] = direction[4] ?
        ((offset[4]+11'd0+speed[4]>=640) ? offset[4]+11'd0+speed[4]-640 : offset[4]+speed[4]) :
        ((offset[4]<speed[4]) ? offset[4]+11'd640-speed[4] : offset[4]-speed[4]);
    assign speed[5] = (kind[5]==ROAD) ? (lane_fast[5] ? 3'd4 : 3'd2) :
                      (kind[5]==RIVER) ? (lane_fast[5] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[5] = direction[5] ?
        ((offset[5]+11'd0+speed[5]>=640) ? offset[5]+11'd0+speed[5]-640 : offset[5]+speed[5]) :
        ((offset[5]<speed[5]) ? offset[5]+11'd640-speed[5] : offset[5]-speed[5]);
    assign speed[6] = (kind[6]==ROAD) ? (lane_fast[6] ? 3'd4 : 3'd2) :
                      (kind[6]==RIVER) ? (lane_fast[6] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[6] = direction[6] ?
        ((offset[6]+11'd0+speed[6]>=640) ? offset[6]+11'd0+speed[6]-640 : offset[6]+speed[6]) :
        ((offset[6]<speed[6]) ? offset[6]+11'd640-speed[6] : offset[6]-speed[6]);
    assign speed[7] = (kind[7]==ROAD) ? (lane_fast[7] ? 3'd4 : 3'd2) :
                      (kind[7]==RIVER) ? (lane_fast[7] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[7] = direction[7] ?
        ((offset[7]+11'd0+speed[7]>=640) ? offset[7]+11'd0+speed[7]-640 : offset[7]+speed[7]) :
        ((offset[7]<speed[7]) ? offset[7]+11'd640-speed[7] : offset[7]-speed[7]);
    assign speed[8] = (kind[8]==ROAD) ? (lane_fast[8] ? 3'd4 : 3'd2) :
                      (kind[8]==RIVER) ? (lane_fast[8] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[8] = direction[8] ?
        ((offset[8]+11'd0+speed[8]>=640) ? offset[8]+11'd0+speed[8]-640 : offset[8]+speed[8]) :
        ((offset[8]<speed[8]) ? offset[8]+11'd640-speed[8] : offset[8]-speed[8]);
    assign speed[9] = (kind[9]==ROAD) ? (lane_fast[9] ? 3'd4 : 3'd2) :
                      (kind[9]==RIVER) ? (lane_fast[9] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[9] = direction[9] ?
        ((offset[9]+11'd0+speed[9]>=640) ? offset[9]+11'd0+speed[9]-640 : offset[9]+speed[9]) :
        ((offset[9]<speed[9]) ? offset[9]+11'd640-speed[9] : offset[9]-speed[9]);
    assign speed[10] = (kind[10]==ROAD) ? (lane_fast[10] ? 3'd4 : 3'd2) :
                      (kind[10]==RIVER) ? (lane_fast[10] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[10] = direction[10] ?
        ((offset[10]+11'd0+speed[10]>=640) ? offset[10]+11'd0+speed[10]-640 : offset[10]+speed[10]) :
        ((offset[10]<speed[10]) ? offset[10]+11'd640-speed[10] : offset[10]-speed[10]);
    assign speed[11] = (kind[11]==ROAD) ? (lane_fast[11] ? 3'd4 : 3'd2) :
                      (kind[11]==RIVER) ? (lane_fast[11] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[11] = direction[11] ?
        ((offset[11]+11'd0+speed[11]>=640) ? offset[11]+11'd0+speed[11]-640 : offset[11]+speed[11]) :
        ((offset[11]<speed[11]) ? offset[11]+11'd640-speed[11] : offset[11]-speed[11]);
    assign speed[12] = (kind[12]==ROAD) ? (lane_fast[12] ? 3'd4 : 3'd2) :
                      (kind[12]==RIVER) ? (lane_fast[12] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[12] = direction[12] ?
        ((offset[12]+11'd0+speed[12]>=640) ? offset[12]+11'd0+speed[12]-640 : offset[12]+speed[12]) :
        ((offset[12]<speed[12]) ? offset[12]+11'd640-speed[12] : offset[12]-speed[12]);
    assign speed[13] = (kind[13]==ROAD) ? (lane_fast[13] ? 3'd4 : 3'd2) :
                      (kind[13]==RIVER) ? (lane_fast[13] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[13] = direction[13] ?
        ((offset[13]+11'd0+speed[13]>=640) ? offset[13]+11'd0+speed[13]-640 : offset[13]+speed[13]) :
        ((offset[13]<speed[13]) ? offset[13]+11'd640-speed[13] : offset[13]-speed[13]);
    assign speed[14] = (kind[14]==ROAD) ? (lane_fast[14] ? 3'd4 : 3'd2) :
                      (kind[14]==RIVER) ? (lane_fast[14] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[14] = direction[14] ?
        ((offset[14]+11'd0+speed[14]>=640) ? offset[14]+11'd0+speed[14]-640 : offset[14]+speed[14]) :
        ((offset[14]<speed[14]) ? offset[14]+11'd640-speed[14] : offset[14]-speed[14]);
    assign speed[15] = (kind[15]==ROAD) ? (lane_fast[15] ? 3'd4 : 3'd2) :
                      (kind[15]==RIVER) ? (lane_fast[15] ? 3'd3 : 3'd1) : 3'd0;
    assign next_offset[15] = direction[15] ?
        ((offset[15]+11'd0+speed[15]>=640) ? offset[15]+11'd0+speed[15]-640 : offset[15]+speed[15]) :
        ((offset[15]<speed[15]) ? offset[15]+11'd640-speed[15] : offset[15]-speed[15]);

    // 도로와 통나무 강은 각각 최대 8행. 고정 잎은 초원 사이 한 행만.
    always @(*) begin
        new_kind=GRASS; new_mask=0; new_blue=0; new_direction=random_reg[3];
        if (kind[0]==GRASS) begin
            case (random_reg[2:0])
                0,1,2: new_kind=GRASS;
                3,4: new_kind=ROAD;
                5: new_kind=RIVER;
                6: new_kind=LEAF;
                7: new_kind=RAIL;
                default: new_kind=GRASS;
            endcase
        end else if (kind[0]==RIVER && run_length<8 && (random_reg[4] || random_reg[5])) begin
            new_kind=RIVER;
            new_direction=~direction[0];
        end else if (kind[0]==ROAD && run_length<8 && (random_reg[4] || random_reg[5])) begin
            new_kind=ROAD; new_direction=~direction[0];
        end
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
            ROAD: begin
                // 촘촘한 행도 자동차 사이에 최소 두 타일을 확보.
                if (new_dense) begin
                    case (random_reg[7:6])
                        0: begin new_mask=20'h00333; new_blue=20'h11000; end
                        1: begin new_mask=20'h00CCC; new_blue=20'h44000; end
                        2: begin new_mask=20'h03330; new_blue=20'h10001; end
                        3: begin new_mask=20'h0CCC0; new_blue=20'h40004; end
                        default: begin new_mask=20'h00333; new_blue=20'h11000; end
                    endcase
                end else begin
                    // 기본 행: 큰 차 두 대 + 작은 차 한 대, 최소 다섯 타일 간격.
                    case (random_reg[7:6])
                        0: begin new_mask=20'h00183; new_blue=20'h04000; end
                        1: begin new_mask=20'h0060C; new_blue=20'h10000; end
                        2: begin new_mask=20'h01830; new_blue=20'h40000; end
                        3: begin new_mask=20'h060C0; new_blue=20'h00001; end
                        default: begin new_mask=20'h00183; new_blue=20'h04000; end
                    endcase
                end
            end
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
        else check_l=test_l+11'd640-test_offset;
        if (test_r>=test_offset) check_r=test_r-test_offset;
        else check_r=test_r+11'd640-test_offset;
        crash=carry_out;
        if (kind[move_y]==ROAD) begin
            if (test_mask[check_l[9:5]] || test_mask[check_r[9:5]] ||
                test_blue[check_l[9:5]] || test_blue[check_r[9:5]]) crash=1;
        end else if (kind[move_y]==RIVER || kind[move_y]==LEAF) begin
            if (!test_mask[check_l[9:5]] || !test_mask[check_r[9:5]]) crash=1;
        end else if (kind[move_y]==RAIL) begin
            if (next_train_active && test_r+11'd128>=next_train_pos && test_l+11'd128<next_train_pos+11'd128) crash=1;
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
                    end else if (frame_command==5'h18 && rank_scroll>0) rank_scroll<=rank_scroll-1'b1;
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
                if (new_kind==kind[0] && (new_kind==ROAD || new_kind==RIVER))
                    run_length<=run_length+1'b1;
                else run_length<=1;
            end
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
                    kind[15]<=kind[14]; mask[15]<=mask[14]; blue_mask[15]<=blue_mask[14]; direction[15]<=direction[14]; offset[15]<=next_offset[14]; lane_fast[15]<=lane_fast[14];
                    kind[14]<=kind[13]; mask[14]<=mask[13]; blue_mask[14]<=blue_mask[13]; direction[14]<=direction[13]; offset[14]<=next_offset[13]; lane_fast[14]<=lane_fast[13];
                    kind[13]<=kind[12]; mask[13]<=mask[12]; blue_mask[13]<=blue_mask[12]; direction[13]<=direction[12]; offset[13]<=next_offset[12]; lane_fast[13]<=lane_fast[12];
                    kind[12]<=kind[11]; mask[12]<=mask[11]; blue_mask[12]<=blue_mask[11]; direction[12]<=direction[11]; offset[12]<=next_offset[11]; lane_fast[12]<=lane_fast[11];
                    kind[11]<=kind[10]; mask[11]<=mask[10]; blue_mask[11]<=blue_mask[10]; direction[11]<=direction[10]; offset[11]<=next_offset[10]; lane_fast[11]<=lane_fast[10];
                    kind[10]<=kind[9]; mask[10]<=mask[9]; blue_mask[10]<=blue_mask[9]; direction[10]<=direction[9]; offset[10]<=next_offset[9]; lane_fast[10]<=lane_fast[9];
                    kind[9]<=kind[8]; mask[9]<=mask[8]; blue_mask[9]<=blue_mask[8]; direction[9]<=direction[8]; offset[9]<=next_offset[8]; lane_fast[9]<=lane_fast[8];
                    kind[8]<=kind[7]; mask[8]<=mask[7]; blue_mask[8]<=blue_mask[7]; direction[8]<=direction[7]; offset[8]<=next_offset[7]; lane_fast[8]<=lane_fast[7];
                    kind[7]<=kind[6]; mask[7]<=mask[6]; blue_mask[7]<=blue_mask[6]; direction[7]<=direction[6]; offset[7]<=next_offset[6]; lane_fast[7]<=lane_fast[6];
                    kind[6]<=kind[5]; mask[6]<=mask[5]; blue_mask[6]<=blue_mask[5]; direction[6]<=direction[5]; offset[6]<=next_offset[5]; lane_fast[6]<=lane_fast[5];
                    kind[5]<=kind[4]; mask[5]<=mask[4]; blue_mask[5]<=blue_mask[4]; direction[5]<=direction[4]; offset[5]<=next_offset[4]; lane_fast[5]<=lane_fast[4];
                    kind[4]<=kind[3]; mask[4]<=mask[3]; blue_mask[4]<=blue_mask[3]; direction[4]<=direction[3]; offset[4]<=next_offset[3]; lane_fast[4]<=lane_fast[3];
                    kind[3]<=kind[2]; mask[3]<=mask[2]; blue_mask[3]<=blue_mask[2]; direction[3]<=direction[2]; offset[3]<=next_offset[2]; lane_fast[3]<=lane_fast[2];
                    kind[2]<=kind[1]; mask[2]<=mask[1]; blue_mask[2]<=blue_mask[1]; direction[2]<=direction[1]; offset[2]<=next_offset[1]; lane_fast[2]<=lane_fast[1];
                    kind[1]<=kind[0]; mask[1]<=mask[0]; blue_mask[1]<=blue_mask[0]; direction[1]<=direction[0]; offset[1]<=next_offset[0]; lane_fast[1]<=lane_fast[0];
                    kind[0]<=new_kind; mask[0]<=new_mask; blue_mask[0]<=new_blue; direction[0]<=new_direction; offset[0]<=0; lane_fast[0]<=new_fast;
                end else begin
                    offset[0]<=next_offset[0];
                    offset[1]<=next_offset[1];
                    offset[2]<=next_offset[2];
                    offset[3]<=next_offset[3];
                    offset[4]<=next_offset[4];
                    offset[5]<=next_offset[5];
                    offset[6]<=next_offset[6];
                    offset[7]<=next_offset[7];
                    offset[8]<=next_offset[8];
                    offset[9]<=next_offset[9];
                    offset[10]<=next_offset[10];
                    offset[11]<=next_offset[11];
                    offset[12]<=next_offset[12];
                    offset[13]<=next_offset[13];
                    offset[14]<=next_offset[14];
                    offset[15]<=next_offset[15];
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
        direction[cand_wait_y],speed[cand_wait_y],next_train_active,next_train_pos,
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
        direction[cand_up_y],speed[cand_up_y],next_train_active,next_train_pos,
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
        direction[cand_down_y],speed[cand_down_y],next_train_active,next_train_pos,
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
        direction[cand_left_y],speed[cand_left_y],next_train_active,next_train_pos,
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
        direction[cand_right_y],speed[cand_right_y],next_train_active,next_train_pos,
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
        direction[probe_y],speed[probe_y],next_train_active,next_train_pos,
        scroll_px,ai_scroll_step,ai_target_x,ai_target_y,12'd0,probe_left_x,probe_left_safe,probe_left_cost);
    cpu_candidate u_probe_right(out_right_x,probe_y,ai_y,probe_legal,
        kind[probe_y],mask[probe_y],blue_mask[probe_y],next_offset[probe_y],
        direction[probe_y],speed[probe_y],next_train_active,next_train_pos,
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
