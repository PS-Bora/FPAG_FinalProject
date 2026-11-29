// Advance a 32-tile road ring by one tile. Tile 26 is always off screen.
module traffic_step(mask, blue, rightward, random_bits, level, next_mask, next_blue);
    input [31:0] mask,blue;
    input rightward;
    input [6:0] random_bits;
    input [2:0] level;
    output reg [31:0] next_mask,next_blue;
    wire [31:0] shifted,shifted_blue;
    wire previous_big,second_big,previous_car,second_car;
    assign shifted=rightward ? {mask[30:0],mask[31]} : {mask[0],mask[31:1]};
    assign shifted_blue=rightward ? {blue[30:0],blue[31]} : {blue[0],blue[31:1]};
    assign previous_big=rightward ? shifted[27] : shifted[25];
    assign second_big=rightward ? shifted[28] : shifted[24];
    assign previous_car=previous_big || (rightward ? shifted_blue[27] : shifted_blue[25]);
    assign second_car=second_big || (rightward ? shifted_blue[28] : shifted_blue[24]);
    always @(*) begin
        next_mask=shifted; next_blue=shifted_blue;
        next_mask[26]=0; next_blue[26]=0;
        if (previous_big && !second_big) next_mask[26]=1;
        else if (!previous_car && !second_car && random_bits[3:0]<4'd3+level) begin
            if (random_bits[6:4]<4'd1+level) next_mask[26]=1;
            else next_blue[26]=1;
        end
    end
endmodule
