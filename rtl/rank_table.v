// 상위 12개 점수. FPGA 리셋 또는 전원 차단 시 초기화.
module rank_table(clk,rst,record,score,read_index,read_score,valid);
    input clk,rst,record;
    input [15:0] score;
    input [3:0] read_index;
    output [15:0] read_score;
    output valid;
    reg [15:0] scores [0:11];
    reg [3:0] count;
    assign valid=(read_index<12 && read_index<count);
    assign read_score=valid ? scores[read_index] : 16'd0;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count<=0;
            scores[0]<=0;
            scores[1]<=0;
            scores[2]<=0;
            scores[3]<=0;
            scores[4]<=0;
            scores[5]<=0;
            scores[6]<=0;
            scores[7]<=0;
            scores[8]<=0;
            scores[9]<=0;
            scores[10]<=0;
            scores[11]<=0;
        end else if (record) begin
            if (count<12) count<=count+1'b1;
            if (count==0 || score>scores[0]) scores[0]<=score;
            if (count<=1 || score>scores[1]) begin
                if (count<=0 || score>scores[0]) scores[1]<=scores[0];
                else scores[1]<=score;
            end
            if (count<=2 || score>scores[2]) begin
                if (count<=1 || score>scores[1]) scores[2]<=scores[1];
                else scores[2]<=score;
            end
            if (count<=3 || score>scores[3]) begin
                if (count<=2 || score>scores[2]) scores[3]<=scores[2];
                else scores[3]<=score;
            end
            if (count<=4 || score>scores[4]) begin
                if (count<=3 || score>scores[3]) scores[4]<=scores[3];
                else scores[4]<=score;
            end
            if (count<=5 || score>scores[5]) begin
                if (count<=4 || score>scores[4]) scores[5]<=scores[4];
                else scores[5]<=score;
            end
            if (count<=6 || score>scores[6]) begin
                if (count<=5 || score>scores[5]) scores[6]<=scores[5];
                else scores[6]<=score;
            end
            if (count<=7 || score>scores[7]) begin
                if (count<=6 || score>scores[6]) scores[7]<=scores[6];
                else scores[7]<=score;
            end
            if (count<=8 || score>scores[8]) begin
                if (count<=7 || score>scores[7]) scores[8]<=scores[7];
                else scores[8]<=score;
            end
            if (count<=9 || score>scores[9]) begin
                if (count<=8 || score>scores[8]) scores[9]<=scores[8];
                else scores[9]<=score;
            end
            if (count<=10 || score>scores[10]) begin
                if (count<=9 || score>scores[9]) scores[10]<=scores[9];
                else scores[10]<=score;
            end
            if (count<=11 || score>scores[11]) begin
                if (count<=10 || score>scores[10]) scores[11]<=scores[10];
                else scores[11]<=score;
            end
        end
    end
endmodule
