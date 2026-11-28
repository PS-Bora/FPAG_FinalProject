// CPU 후보 하나의 안전 여부와 추격 비용. 기본 비교/가감산/if만 사용.
module cpu_candidate(x,y,old_y,legal,kind,mask,blue,offset,dir,speed,
    train_active,train_pos,scroll_px,scroll_step,target_x,target_y,penalty,
    result_x,safe,cost);
    input [9:0] x,target_x,offset;
    input [3:0] y,old_y,target_y;
    input legal,dir,train_active;
    input [2:0] kind,speed;
    input [19:0] mask,blue;
    input [10:0] train_pos;
    input [4:0] scroll_px,scroll_step;
    input [11:0] penalty;
    output reg [9:0] result_x;
    output reg safe;
    output reg [11:0] cost;
    reg [9:0] l,r,cl,cr,cm,edge_l,edge_r;
    reg [10:0] center_y;
    reg [9:0] dx;
    reg [3:0] dy;
    reg [9:0] horizon;
    reg danger;
    wire [19:0] cars;
    assign cars=mask|blue;
    always @(*) begin
        result_x=x; safe=legal; danger=0;
        if (kind==4 && y!=old_y && mask[x[9:5]]) result_x={x[9:5],5'b10000};
        if (kind==2 && y==old_y) begin
            if (dir) begin
                if (x+11'd0+speed>630) safe=0;
                else result_x=x+speed;
            end else begin
                if (x<10+speed) safe=0;
                else result_x=x-speed;
            end
        end
        l=result_x-10; r=result_x+9;
        if (l>=offset) cl=l-offset;
        else cl=l+11'd640-offset;
        if (r>=offset) cr=r-offset;
        else cr=r+11'd640-offset;
        center_y={2'b0,y,5'b0}-11'd32+scroll_px+scroll_step+11'd16;
        if (y==0 || center_y>=480 || result_x<10 || result_x>630) safe=0;
        case (kind)
            0: if (mask[l[9:5]] || mask[r[9:5]]) safe=0;
            1: if (cars[cl[9:5]] || cars[cr[9:5]]) safe=0;
            2,4: if (!mask[cl[9:5]] || !mask[cr[9:5]]) safe=0;
            3: if (train_active && r+11'd128>=train_pos && l+11'd128<train_pos+11'd128) safe=0;
            default: safe=0;
        endcase
        // 8프레임 동안 자동차가 이동할 범위도 미리 검사한다.
        // 최대 이동량 32px: 20px 캐릭터 폭과 합쳐도 52px 이하.
        horizon={4'b0,speed,3'b0};
        edge_l=cl; edge_r=cr;
        if (dir) begin
            if (cl>=horizon) edge_l=cl-horizon;
            else edge_l=cl+11'd640-horizon;
        end else begin
            if (cr+11'd0+horizon>=640) edge_r=cr+11'd0+horizon-640;
            else edge_r=cr+horizon;
        end
        if (edge_l+11'd32>=640) cm=edge_l+11'd32-640;
        else cm=edge_l+32;
        if (kind==1) begin
            if (cars[edge_l[9:5]] || cars[edge_r[9:5]]) danger=1;
            if (horizon+10'd19>=32 && cars[cm[9:5]]) danger=1;
        end
        if (kind==2) begin
            if (dir && result_x+11'd0+horizon>630) danger=1;
            else if (!dir && result_x<10+horizon) danger=1;
        end
        if (kind==3 && train_active && r+11'd128>=train_pos && l+11'd128<train_pos+11'd192) danger=1;
        if (result_x>=target_x) dx=result_x-target_x;
        else dx=target_x-result_x;
        if (y>=target_y) dy=y-target_y;
        else dy=target_y-y;
        cost={2'b0,dx}+{3'b0,dy,5'b0}+penalty;
        if (danger) cost=cost+12'd96;
        if (safe && dy==0 && dx<20) cost=0;
    end
endmodule
