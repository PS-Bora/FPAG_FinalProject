module vga_renderer(x,y,state,difficulty,player_x,player_top,terrain,object_on,small_car_on,warning_on,
    row_pixel,object_pixel,started,dig3,dig2,dig1,dig0,rank_index,rank_score,rank_valid,rgb,rank_game,cpu_visible,cpu_x,cpu_top,caught);
    input [9:0] x,y,player_x,player_top;
    input [2:0] state,terrain;
    input [1:0] difficulty,rank_game;
    input cpu_visible,caught;
    input [9:0] cpu_x,cpu_top;
    input object_on,small_car_on,warning_on,started,rank_valid;
    input [4:0] row_pixel,object_pixel;
    input [3:0] dig3,dig2,dig1,dig0,rank_index;
    input [15:0] rank_score;
    output reg [11:0] rgb;
    wire cpu_on;
    wire [9:0] cpu_py;
    assign cpu_py=y-cpu_top;
    assign cpu_on=cpu_visible && x>=cpu_x-10 && x<cpu_x+10 && y>=cpu_top+5 && y<cpu_top+27;
    wire player_on, panel_on, text_on,font_bit;
    wire [9:0] player_py;
    wire [6:0] char_addr;
    wire [7:0] font_word;
    assign player_py=y-player_top;
    assign player_on=(x>=player_x-10 && x<player_x+10 && y>=player_top+5 && y<player_top+27);
    text_renderer u_text(x,y,state,difficulty,started,dig3,dig2,dig1,dig0,rank_index,rank_score,rank_valid,panel_on,text_on,char_addr,rank_game,caught);
    font_rom u_font({char_addr,y[4:1]},font_word);
    assign font_bit=font_word[~x[3:1]];
    always @(*) begin
        case (terrain)
            0: begin
                rgb=12'h5A3;
                if (x[4:0]==2 && row_pixel==2) rgb=12'h6B4;
                if (object_on) begin
                    if (row_pixel<23 && object_pixel>1 && object_pixel<30) begin
                        rgb=12'h174;
                        if (row_pixel<12 && object_pixel>5 && object_pixel<26) rgb=12'h285;
                    end else if (row_pixel>=23 && object_pixel>=11 && object_pixel<21) rgb=12'h853;
                end
            end
            1: begin
                rgb=12'h444;
                if (row_pixel==0 || row_pixel==31) rgb=12'h999;
                if (object_on && row_pixel>=5 && row_pixel<27) begin
                    rgb=12'hE82;
                    if (row_pixel>=10 && row_pixel<16) rgb=12'hADF;
                    if (row_pixel==5 || row_pixel==26) rgb=12'hB52;
                end
                if (small_car_on && row_pixel>=5 && row_pixel<27) begin
                    rgb=12'h26E;
                    if (row_pixel>=10 && row_pixel<16) rgb=12'hBEF;
                    if (row_pixel==5 || row_pixel==26) rgb=12'h14A;
                end
            end
            2: begin
                rgb=12'h27C;
                if (row_pixel==2 || row_pixel==29) rgb=12'h49E;
                if (object_on) begin
                    rgb=12'h963;
                    if (row_pixel==8 || row_pixel==23) rgb=12'hC95;
                end
            end
            3: begin
                rgb=12'h555;
                if (x[3:0]<3) rgb=12'h864;
                if (row_pixel==5 || row_pixel==26) rgb=12'hBBB;
                // 중앙의 작은 철도 신호등. 배경 행은 붉게 변하지 않음.
                if (x>=314 && x<326 && row_pixel>=2 && row_pixel<29) begin
                    rgb=12'h222;
                    if (x>=317 && x<323 && row_pixel>=5 && row_pixel<12)
                        rgb=warning_on ? 12'hF22 : 12'h511;
                    if (x>=317 && x<323 && row_pixel>=16 && row_pixel<23)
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
                // 잎 플랫폼: 32픽셀 길이, 가장자리 모양만 장식.
                if (object_on) begin
                    if (row_pixel>=4 && row_pixel<28) rgb=12'h4C3;
                    if (row_pixel>=8 && row_pixel<24 && object_pixel>=3 && object_pixel<29) rgb=12'h6E4;
                    if (row_pixel==15 && object_pixel>=3 && object_pixel<29) rgb=12'h273;
                end
            end
            default: rgb=0;
        endcase
        if (cpu_on) begin
            rgb=12'h26F;
            if (cpu_py>=22) rgb=12'hF92;
            else if (cpu_py<=9 && x>=cpu_x && x<cpu_x+4) rgb=12'hF22;
            else if (cpu_py>=11 && cpu_py<=14 && x>=cpu_x+3 && x<cpu_x+7) rgb=12'h111;
        end
        if (player_on) begin
            rgb=(difficulty==2) ? 12'h26F : 12'hFFF;
            if (player_py>=22) rgb=12'hF92;
            else if (player_py<=9 && x>=player_x && x<player_x+4) rgb=12'hF22;
            else if (player_py>=11 && player_py<=14 && x>=player_x+3 && x<player_x+7) rgb=12'h111;
        end
        if (panel_on) rgb=12'h123;
        if (text_on && font_bit) rgb=12'hFFF;
    end
endmodule
