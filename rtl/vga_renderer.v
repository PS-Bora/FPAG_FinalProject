module vga_renderer(x,y,state,difficulty,player_x,player_top,terrain,object_on,small_car_on,warning_on,
    row_pixel,object_pixel,started,dig3,dig2,dig1,dig0,rank_index,rank_score,rank_valid,rgb,rank_game,cpu_visible,cpu_x,cpu_top,caught,land_visible,lift,world_x,lane_style,extended_land);
    input [9:0] x,y,player_x,player_top;
    input [2:0] state,terrain;
    input [2:0] difficulty;
    input [1:0] rank_game;
    input cpu_visible,caught;
    input [9:0] cpu_x,cpu_top;
    input object_on,small_car_on,warning_on,started,rank_valid;
    input [4:0] row_pixel,object_pixel;
    input [3:0] dig3,dig2,dig1,dig0,rank_index;
    input [15:0] rank_score;
    output reg [11:0] rgb;
    input [3:0] lane_style; // 윗면, 진행 방향, 왼쪽 끝, 오른쪽 끝
    input land_visible,extended_land;
    wire front_tile,back_tile;
    wire [4:0] nose;
    assign front_tile=lane_style[2] ? lane_style[0] : lane_style[1];
    assign back_tile=lane_style[2] ? lane_style[1] : lane_style[0];
    assign nose=lane_style[2] ? 5'd31-object_pixel : object_pixel;
    input [3:0] lift;
    input [9:0] world_x;
    wire tree_face;
    wire [11:0] tree_depth;
    assign tree_face=land_visible && terrain>=5;
    assign tree_depth=({2'b0,y}+(terrain==5 ? 12'd44 : 12'd32)-row_pixel)<<2;
    wire cpu_on;
    wire [9:0] cpu_py;
    assign cpu_py=y-cpu_top;
    assign cpu_on=cpu_visible && x>=cpu_x-10 && x<cpu_x+10 && y>=cpu_top+5 && y<cpu_top+27 &&
        (cpu_py>=10 || (x>=cpu_x-4 && x<cpu_x+7)) &&
        (cpu_py<23 || (x>=cpu_x-6 && x<cpu_x-2) || (x>=cpu_x+2 && x<cpu_x+6));
    wire player_on, panel_on, text_on,font_bit;
    wire [9:0] player_py;
    wire [6:0] char_addr;
    wire [7:0] font_word;
    assign player_py=y+lift-player_top;
    assign player_on=(x>=player_x-10 && x<player_x+10 && y+lift>=player_top+5 && y+lift<player_top+27) &&
        (player_py>=10 || (x>=player_x-4 && x<player_x+7)) &&
        (player_py<23 || (x>=player_x-6 && x<player_x-2) || (x>=player_x+2 && x<player_x+6));
    text_renderer u_text(x,y,state,difficulty,started,dig3,dig2,dig1,dig0,rank_index,rank_score,rank_valid,panel_on,text_on,char_addr,rank_game,caught);
    // Center each 5x7 glyph in its 16x32 cell using 2x3 screen pixels.
    reg [3:0] glyph_row;
    always @(*) begin
        case (y[4:0])
            5,6,7: glyph_row=0;
            8,9,10: glyph_row=2;
            11,12,13: glyph_row=4;
            14,15,16: glyph_row=6;
            17,18,19: glyph_row=8;
            20,21,22: glyph_row=10;
            23,24,25: glyph_row=12;
            default: glyph_row=14;
        endcase
    end
    wire [9:0] sx,csx,sy,csy;
    assign sx=x-player_x+12;
    assign csx=x-cpu_x+12;
    assign sy=y-player_top-21-(sx>>2);
    assign csy=y-cpu_top-21-(csx>>2);
    wire grid_line;
    assign grid_line=(world_x[4:0]==0 && !x[0]) || row_pixel==0;
    font_rom u_font({char_addr,glyph_row},font_word);
    assign font_bit=font_word[~x[3:1]];
    always @(*) begin
        case (terrain)
            0: begin
                rgb=warning_on ? 12'h574 : 12'h8B6;
                if (grid_line) rgb=12'h8A6;
                if (object_pixel==6 && row_pixel==10) rgb=12'hAD7;
                if (object_on && row_pixel>10 && row_pixel<29 && object_pixel>7 && object_pixel<28) rgb=12'h687;
                if (object_on && row_pixel>=12 && row_pixel<23 && object_pixel>=11 && object_pixel<21) rgb=12'h753;
            end
            1: begin
                rgb=grid_line ? 12'h455 : 12'h445;
                if (row_pixel==0) rgb=12'h556;
                if ((object_on || small_car_on) && row_pixel>=4 && row_pixel<29) begin
                    rgb=small_car_on ? 12'h258 : 12'h943;
                    if (lane_style[3]) begin
                        rgb=small_car_on ? 12'h39D : 12'hE94;
                        if (row_pixel>=8 && row_pixel<=19 && (!front_tile || nose>=14) &&
                            (!back_tile || nose<=22)) rgb=small_car_on ? 12'h5AE : 12'hFC7;
                        if (row_pixel<7) rgb=small_car_on ? 12'h8DF : 12'hFD8;
                        if (back_tile && nose>=17 && nose<=22 && row_pixel>=8 && row_pixel<=16) rgb=12'h467;
                        if (front_tile && nose>=7 && nose<=13 && row_pixel>=8 && row_pixel<=21) rgb=12'h9DE;
                        if (back_tile && nose>=23 && nose<=26 && row_pixel>=8 && row_pixel<=21) rgb=12'h467;
                        if (front_tile && nose<=2 && (row_pixel<10 || row_pixel>20)) rgb=12'hFFB;
                        if (row_pixel>=22 && ((front_tile && nose>=4 && nose<=10) ||
                            (back_tile && nose>=22 && nose<=28))) begin
                            rgb=12'h223;
                            if (row_pixel==23 && (nose==7 || nose==25)) rgb=12'hAAA;
                        end
                    end else if (row_pixel>=22 && row_pixel<28 && ((front_tile && nose>=4 && nose<=10) ||
                             (back_tile && nose>=22 && nose<=28))) rgb=12'h223;
                end
            end
            2: begin
                rgb=(row_pixel==2 || row_pixel==30) ? 12'h59B : 12'h368;
                if (grid_line) rgb=12'h478;
                if (object_on && row_pixel>=4 && row_pixel<=28 &&
                    !(((lane_style[1] && object_pixel<2) || (lane_style[0] && object_pixel>29)) &&
                      (row_pixel<9 || row_pixel>23))) begin
                    rgb=12'h754;
                    if (lane_style[3]) begin
                        rgb=(row_pixel<9) ? 12'hDB8 : 12'hB85;
                        if ((row_pixel==12 && object_pixel[4:2]!=0) ||
                            (row_pixel==20 && object_pixel[4:3]==2)) rgb=12'h975;
                    end
                    if ((lane_style[1] && object_pixel<4) || (lane_style[0] && object_pixel>27))
                        begin
                            rgb=(row_pixel>10 && row_pixel<21) ? 12'hA74 : 12'hEBA;
                            if (row_pixel>=14 && row_pixel<=17 && (object_pixel==2 || object_pixel==29)) rgb=12'hFC9;
                        end
                end
            end
            3: begin
                rgb=grid_line ? 12'h565 : 12'h555;
                if (world_x[3:0]<3) rgb=12'h864;
                if (row_pixel==5 || row_pixel==26) rgb=12'hBBB;
                // 중앙의 작은 철도 신호등. 배경 행은 붉게 변하지 않음.
                if (world_x>=314 && world_x<326 && row_pixel>=2 && row_pixel<29) begin
                    rgb=12'h222;
                    if (world_x>=317 && world_x<323 && row_pixel>=5 && row_pixel<12)
                        rgb=warning_on ? 12'hF22 : 12'h511;
                    if (world_x>=317 && world_x<323 && row_pixel>=16 && row_pixel<23)
                        rgb=warning_on ? 12'h151 : 12'h2F3;
                end
                if (object_on) begin
                    rgb=12'hEA2;
                    if (row_pixel>=9 && row_pixel<20) rgb=12'h357;
                end
            end
            4: begin
                rgb=12'h27C;
                if (row_pixel==2 || row_pixel==29) rgb=12'h49E;
                if (grid_line) rgb=12'h28C;
                if (object_on && (
                    (object_pixel>=4 && object_pixel<=16 && row_pixel>=6 && row_pixel<=15 &&
                    (object_pixel>=7 && object_pixel<=13 || row_pixel>=9 && row_pixel<=12)) ||
                    (object_pixel>=17 && object_pixel<=29 && row_pixel>=12 && row_pixel<=22 &&
                    (object_pixel>=20 && object_pixel<=26 || row_pixel>=15 && row_pixel<=19)) ||
                    (object_pixel>=6 && object_pixel<=15 && row_pixel>=20 && row_pixel<=27 &&
                    (object_pixel>=9 && object_pixel<=12 || row_pixel>=22 && row_pixel<=25)))) begin
                    rgb=12'h6E4;
                    if (row_pixel==12 || row_pixel==19 || row_pixel==25) rgb=12'h4A5;
                end
            end
            5: rgb=(object_pixel+{1'b0,row_pixel}<22) ? 12'hAD6 :
                   ((object_pixel[3:1]^row_pixel[3:1])==2 ? 12'h7B5 : 12'h693);
            6: rgb=12'h386;
            7: rgb=12'h264;
            default: rgb=0;
        endcase
        if (!land_visible && extended_land) rgb={1'b0,rgb[11:9],1'b0,rgb[7:5],1'b0,rgb[3:1]};
        else if (!land_visible) begin
            rgb=12'hADE;
        end
        // Distant clouds and a cutaway along the near edge of the playfield.
        if (y<80-(x>>3) || y>476-(x>>3) || world_x>=640) begin
            rgb=y<160 ? 12'h9DF : 12'hBEE;
            if ((x[7:0]>=42 && x[7:0]<=90 && y[6:0]>=8 && y[6:0]<=12) ||
                (x[7:0]>=55 && x[7:0]<=76 && y[6:0]>=4 && y[6:0]<=9)) rgb=12'hEFF;
            if (world_x<640 && y>476-(x>>3) && y<508-(x>>3)) begin
                rgb=y<480-(x>>3) ? 12'h694 : y<489-(x>>3) ? 12'hB85 : 12'h864;
                if (y>489-(x>>3) && (x[3:1]^y[3:1])==2) rgb=12'hA75;
            end
        end
        if (land_visible && ((sx<24 && sy<5 && (sx>=3 && sx<21 || sy==2)) ||
            (cpu_visible && csx<24 && csy<5 && (csx>=3 && csx<21 || csy==2))))
            rgb={1'b0,rgb[11:9],1'b0,rgb[7:5],1'b0,rgb[3:1]};
        if (cpu_on && (!tree_face || {cpu_top,2'b0}+96>=tree_depth)) begin
            rgb=12'h26F;
            if (cpu_py>=22) rgb=12'hF92;
            else if (cpu_py<=9 && x>=cpu_x && x<cpu_x+4) rgb=12'hF22;
            else if (cpu_py>=11 && cpu_py<=14 && x>=cpu_x+3 && x<cpu_x+7) rgb=12'h111;
        end
        if (player_on && (!cpu_on || player_top>=cpu_top) && (!tree_face || {player_top,2'b0}+96>=tree_depth)) begin
            rgb=(difficulty==2) ? 12'h26F : 12'hFFF;
            if (x<player_x-5) rgb=(difficulty==2) ? 12'h149 : 12'hBBD;
            if (player_py>=22) rgb=12'hF92;
            else if (player_py<=9 && x>=player_x && x<player_x+4) rgb=12'hF22;
            else if (player_py>=15 && player_py<=19 && x<player_x) rgb=(difficulty==2) ? 12'h49C : 12'hDDB;
            else if (player_py>=11 && player_py<=14 && x>=player_x+3 && x<player_x+7) rgb=12'h111;
        end
        if (panel_on) rgb={1'b0,rgb[11:9],1'b0,rgb[7:5],1'b0,rgb[3:1]};
        if (state==5 && rank_game==0 && rank_index==0 && rank_valid && y[8:5]==5 &&
            x>=171 && x<=187 && y[4:0]>=9 && y[4:0]<=22 &&
            (y[4:0]>=15 || x<174 || x>184 || (x>=177 && x<=181)))
            rgb=(y[4:0]>=20) ? 12'hB70 : 12'hFD4;
        if (text_on && font_bit) rgb=12'hFFF;
    end
endmodule
