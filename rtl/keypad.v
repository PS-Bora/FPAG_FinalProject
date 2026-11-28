module keypad #(parameter SCAN_DIV=60000)(
    input clk, 
    input rst, 
    input [3:0] row,
    output reg [3:0] col, 
    output reg [4:0] key
);

     reg [31:0] cnt;
     reg [1:0] idx;
     reg [4:0] seen;
     reg [4:0] decoded;
     always @(*) begin
        case(idx)
            0: col=4'b1110;
            1: col=4'b1101;
            2: col=4'b1011;
            3: col=4'b0111;
        endcase
        decoded=0;
        case ({row,idx})
            {4'b1110,2'd0}:decoded=5'h1D;
            {4'b1110,2'd1}:decoded=5'h1E;
            {4'b1110,2'd2}:decoded=5'h1F;
            {4'b1110,2'd3}:decoded=5'h10;
            {4'b1101,2'd0}:decoded=5'h1C;
            {4'b1101,2'd1}:decoded=5'h19;
            {4'b1101,2'd2}:decoded=5'h18;
            {4'b1101,2'd3}:decoded=5'h17;
            {4'b1011,2'd0}:decoded=5'h1B;
            {4'b1011,2'd1}:decoded=5'h16;
            {4'b1011,2'd2}:decoded=5'h15;
            {4'b1011,2'd3}:decoded=5'h14;
            {4'b0111,2'd0}:decoded=5'h1A;
            {4'b0111,2'd1}:decoded=5'h13;
            {4'b0111,2'd2}:decoded=5'h12;
            {4'b0111,2'd3}:decoded=5'h11;
            default:decoded=0;
        endcase
     end
     always @(posedge clk or posedge rst) begin
        if(rst) begin cnt<=0;idx<=0;seen<=0;key<=0;end
        else if(cnt==SCAN_DIV-1) begin
            cnt<=0;
            if(idx==3) begin
                idx<=0;
                key <= (seen!=0) ? seen : decoded;
                seen<=0;
            end 
            else begin
                idx<=idx+1'b1;
                if(decoded[4]) seen<=decoded;
            end
         end 
         else cnt<=cnt+1'b1;
     end
endmodule
