module vga_renderer(x,y,state,difficulty,player_x,player_top,terrain,object_on,small_car_on,warning_on,
    row_pixel,object_pixel,started,dig3,dig2,dig1,dig0,rank_index,rank_score,rank_valid,rgb,rank_game,cpu_visible,cpu_x,cpu_top,caught,land_visible,lift,world_x,lane_style,extended_land,sprite,sprite_foot);
    input [11:0] sprite;
    input [9:0] sprite_foot;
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
    input [3:0] lift;
    input [11:0] world_x;
    wire tree_face;
    wire [11:0] tree_depth;
    assign tree_face=(sprite!=0);
    assign tree_depth=({y,2'b0}+{ {2{sprite_foot[9]}},sprite_foot}*3) & 12'hFFF;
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
    assign grid_line=(world_x[4:0]==0 || row_pixel==0) && x%3==0;
    wire [11:0] above_bank,sky_pixel,train_rgb;
    wire [5:0] skyline_row;
    assign above_bank=0-world_x;
    assign skyline_row=above_bank>=189 ? 0 : 63-above_bank/3;
    valley_sky u_sky(x[7:1],skyline_row,sky_pixel);
    valley_train u_train({lane_style[1:0],object_pixel},row_pixel,train_rgb);
    wire [4:0] seam;
    assign seam=world_x[4:0]+{2'b0,x[4:2]}+{3'b0,x[6:5]};
    font_rom u_font({char_addr,glyph_row},font_word);
    assign font_bit=font_word[~x[3:1]];
    always @(*) begin
        case (terrain)
            0: begin
                rgb=(world_x[5]^lane_style[3]) ? 12'h9C6 : 12'h8B6;
                if (grid_line) rgb=12'h8A6;
                if (object_pixel==6 && row_pixel==10) rgb=12'hAD7;
            end
            1: begin
                rgb=grid_line ? 12'h455 : 12'h445;
                if (row_pixel==2 || row_pixel==30) rgb=12'h888;
                if (row_pixel==16 && world_x[5:3]==2) rgb=12'hBB9;
            end
            2: begin
                rgb=grid_line ? 12'h59B : 12'h49A;
                if ((row_pixel==8 && world_x[4:2]==2) ||
                    (row_pixel==22 && world_x[5:2]==7)) rgb=12'h8CD;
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
                if (object_on && train_rgb!=0) rgb=train_rgb;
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
            default: rgb=0;
        endcase
        if (sprite!=0) rgb=sprite;
        if (!land_visible && extended_land && sprite==0 && terrain==0)
            rgb=(world_x[5]^lane_style[3]) ? 12'h8B6 : 12'h7A5;
        else if (!land_visible && !extended_land) begin
            rgb=12'hADE;
        end
        // Both banks are world-space lines parallel to the direction of travel.
        if (world_x[11]) begin
            rgb=sky_pixel;
        end else if (world_x>=640) begin
            rgb=12'h223;
            if (world_x<696) begin
                rgb=world_x<645 ? 12'h573 : world_x<662 ? 12'h975 :
                    world_x<682 ? 12'h754 : 12'h543;
                if (world_x>645 && seam<3) rgb=12'h654;
                if (world_x>650 && seam>17 && seam<21 && x[5:2]==7) rgb=12'hBA9;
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
