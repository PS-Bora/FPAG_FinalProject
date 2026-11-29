module text_renderer(x,y,state,difficulty,started,dig3,dig2,dig1,dig0,rank_index,rank_score,rank_valid,panel_on,text_on,char_addr,rank_game,caught);
    input [9:0] x,y;
    input [2:0] state;
    input [2:0] difficulty;
    input [1:0] rank_game;
    input caught;
    input started,rank_valid;
    input [3:0] dig3,dig2,dig1,dig0,rank_index;
    input [15:0] rank_score;
    output reg panel_on,text_on;
    output reg [6:0] char_addr;
    wire [5:0] col;
    wire [3:0] row;
    reg [319:0] line_text;
    reg [3:0] rank_num;
    assign col=x[9:4];
    assign row=y[8:5];
    always @(*) begin
        panel_on=0; text_on=0; line_text=0;
        rank_num=rank_index+1'b1;
        case (state)
            0: begin // home: 움직이는 배경 위 안내문
                if (row>=2 && row<=6 && col>=6 && col<34) panel_on=1;
                case (row)
                    2: line_text="              CROSSY ROAD               ";
                    3: line_text="       MOVE TO START GENERAL MODE       ";
                    4: line_text="                8       ^               ";
                    5: line_text="               0FE  =  <v>              ";
                    6: line_text="                A: MENU                 ";
                    default: line_text=0;
                endcase
            end
            4: begin // game select
                panel_on=1;
                case (row)
                    2: line_text="              SELECT GAME               ";
                    4: line_text="             1: CROSSY ROAD             ";
                    6: line_text="                 2: TBD                 ";
                    8: line_text="                 3: TBD                 ";
                    10: line_text="               7: RANKING               ";
                    12: line_text="           A: HOME   B: BACK            ";
                    default: line_text=0;
                endcase
            end
            6: begin // mode select
                panel_on=1;
                case (row)
                    2: line_text="       CROSSY ROAD - SELECT MODE        ";
                    4: line_text="               1: GENERAL               ";
                    6: line_text="           2: EASY - CPU TAG            ";
                    7: line_text="          3: NORMAL - CPU TAG           ";
                    8: line_text="           4: HARD - CPU TAG            ";
                    10: line_text="             5: SMART MODE              ";
                    12: line_text="           A: HOME   B: BACK            ";
                    default: line_text=0;
                endcase
            end
            1: begin
                if (row==1) begin
                    panel_on=1;
                    if (difficulty==2) line_text="SCORE: 0000    MODE: SMART    D: PAUSE  ";
                    else if (difficulty==3) line_text="SCORE: 0000    MODE: NORMAL   D: PAUSE  ";
                    else if (difficulty==4) line_text="SCORE: 0000    MODE: HARD     D: PAUSE  ";
                    else if (difficulty==1) line_text="SCORE: 0000    MODE: EASY     D: PAUSE  ";
                    else line_text="SCORE: 0000    MODE: GENERAL  D: PAUSE  ";
                end else if (!started && row==2 && col>=5 && col<35) begin
                    panel_on=1;
                    if (difficulty==2) line_text="         AUTO PLAY - CPU MOVING         ";
                    else if (difficulty!=0) line_text="       SAFE ZONE: MOVE UP FOR TAG       ";
                    else line_text="           SAFE ZONE: MOVE UP           ";
                end
            end
            2: begin
                panel_on=1;
                case (row)
                    1: if (difficulty==2) line_text="MODE: SMART - AUTO PLAY                 ";
                       else if (difficulty==3) line_text="MODE: NORMAL - CPU TAG                  ";
                       else if (difficulty==4) line_text="MODE: HARD - CPU TAG                    ";
                       else if (difficulty==1) line_text="MODE: EASY - CPU TAG                    ";
                       else line_text="MODE: GENERAL                           ";
                    4: line_text="                 PAUSE                  ";
                    6: line_text="               B: RESUME                ";
                    7: line_text="               C: RESTART               ";
                    9: line_text="                A: HOME                 ";
                    default: line_text=0;
                endcase
            end
            3: begin
                panel_on=1;
                case (row)
                    1: if (difficulty==2) line_text="MODE: SMART - AUTO PLAY                 ";
                       else if (difficulty==3) line_text="MODE: NORMAL - CPU TAG                  ";
                       else if (difficulty==4) line_text="MODE: HARD - CPU TAG                    ";
                       else if (difficulty==1) line_text="MODE: EASY - CPU TAG                    ";
                       else line_text="MODE: GENERAL                           ";
                    4: if (difficulty==2) line_text="             SMART RUN OVER             ";
                       else if (caught) line_text="         CAUGHT BY BLUE CHICKEN         ";
                       else line_text="               GAME OVER                ";
                    6: line_text="           FINAL SCORE: 0000            ";
                    7: if (difficulty==2) line_text="            SMART BEST: 0000            ";
                    8: line_text="                C: RETRY                ";
                    9: line_text="           A: HOME   B: MODE            ";
                    default: line_text=0;
                endcase
            end
            5: begin
                panel_on=1;
                case (row)
                    1: begin
                        case (rank_game)
                            0: line_text="      GAME 1: CROSSY ROAD RANKING       ";
                            1: line_text="          GAME 2: TBD RANKING           ";
                            2: line_text="          GAME 3: TBD RANKING           ";
                            default: line_text=0;
                        endcase
                    end
                    3: if (rank_game!=0) line_text="           NOT AVAILABLE YET            ";
                       else begin
                           case (difficulty)
                               0: line_text="               1 GENERAL                ";
                               1: line_text="                 2 EASY                 ";
                               3: line_text="                3 NORMAL                ";
                               4: line_text="                 4 HARD                 ";
                               2: line_text="                5 SMART                 ";
                               default: line_text=0;
                           endcase
                       end
                    10: if (rank_game==0) line_text="         1-5: SELECT MODE               ";
                    4: line_text="           RANK        SCORE            ";
                    5,6,7,8,9: if (rank_game==0) line_text="            00          ----            ";
                    11: line_text="   8: UP  F: DOWN  0: LEFT  E: RIGHT    ";
                    12: line_text="           A: HOME   B: BACK            ";
                    default: line_text=0;
                endcase
            end
            default: line_text=0;
        endcase
        char_addr=7'h20;
        case (col)
            0: char_addr=line_text[318:312];
            1: char_addr=line_text[310:304];
            2: char_addr=line_text[302:296];
            3: char_addr=line_text[294:288];
            4: char_addr=line_text[286:280];
            5: char_addr=line_text[278:272];
            6: char_addr=line_text[270:264];
            7: char_addr=line_text[262:256];
            8: char_addr=line_text[254:248];
            9: char_addr=line_text[246:240];
            10: char_addr=line_text[238:232];
            11: char_addr=line_text[230:224];
            12: char_addr=line_text[222:216];
            13: char_addr=line_text[214:208];
            14: char_addr=line_text[206:200];
            15: char_addr=line_text[198:192];
            16: char_addr=line_text[190:184];
            17: char_addr=line_text[182:176];
            18: char_addr=line_text[174:168];
            19: char_addr=line_text[166:160];
            20: char_addr=line_text[158:152];
            21: char_addr=line_text[150:144];
            22: char_addr=line_text[142:136];
            23: char_addr=line_text[134:128];
            24: char_addr=line_text[126:120];
            25: char_addr=line_text[118:112];
            26: char_addr=line_text[110:104];
            27: char_addr=line_text[102:96];
            28: char_addr=line_text[94:88];
            29: char_addr=line_text[86:80];
            30: char_addr=line_text[78:72];
            31: char_addr=line_text[70:64];
            32: char_addr=line_text[62:56];
            33: char_addr=line_text[54:48];
            34: char_addr=line_text[46:40];
            35: char_addr=line_text[38:32];
            36: char_addr=line_text[30:24];
            37: char_addr=line_text[22:16];
            38: char_addr=line_text[14:8];
            39: char_addr=line_text[6:0];
            default: char_addr=7'h20;
        endcase
        if (state==1 && row==1) begin
            case (col)
                7: char_addr={3'b011,dig3};
                8: char_addr={3'b011,dig2};
                9: char_addr={3'b011,dig1};
                10: char_addr={3'b011,dig0};
                default: begin end
            endcase
        end
        if (state==3 && row==6) begin
            case (col)
                24: char_addr={3'b011,dig3};
                25: char_addr={3'b011,dig2};
                26: char_addr={3'b011,dig1};
                27: char_addr={3'b011,dig0};
                default: begin end
            endcase
        end
        if (state==3 && difficulty==2 && row==7) begin
            case (col)
                24: char_addr={3'b011,rank_score[15:12]};
                25: char_addr={3'b011,rank_score[11:8]};
                26: char_addr={3'b011,rank_score[7:4]};
                27: char_addr={3'b011,rank_score[3:0]};
                default: begin end
            endcase
        end
        if (state==5 && rank_game==0 && row>=5 && row<=9) begin
            case (col)
                12: char_addr=(rank_num>=10) ? 7'h31 : 7'h30;
                13: char_addr=(rank_num>=10) ? (7'h30+rank_num-10) : (7'h30+rank_num);
                24: if (rank_valid) char_addr={3'b011,rank_score[15:12]};
                25: if (rank_valid) char_addr={3'b011,rank_score[11:8]};
                26: if (rank_valid) char_addr={3'b011,rank_score[7:4]};
                27: if (rank_valid) char_addr={3'b011,rank_score[3:0]};
                default: begin end
            endcase
        end
        text_on=panel_on;
        // Include spaces within the line, but keep empty rows transparent.
        panel_on=text_on && line_text!=0 && y[4:0]>=2 && y[4:0]<=29;
        case (state)
            0: panel_on=panel_on && col>=7 && col<33;
            1: panel_on=panel_on && (row!=2 || (col>=6 && col<34));
            2,3: panel_on=panel_on && (row==1 ? col<24 :
                row==6 || row==7 ? col>=10 && col<29 : col>=8 && col<32);
            4,6: panel_on=panel_on && col>=6 && col<34;
            5: panel_on=panel_on && (row>=4 && row<=9 ? col>=9 && col<29 : col>=2 && col<38);
            default: panel_on=0;
        endcase
    end
endmodule
