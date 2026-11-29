// Sample one screen-facing sprite along the projected centre of a lane.
module scenery_lane(x,row_pixel,near_lane,terrain,mask,blue,offset,direction,train_count,pixel,foot,clk);
    parameter PIPE=0;
    input clk;
    input [9:0] x,offset;
    input [4:0] row_pixel;
    input [8:0] train_count;
    input near_lane,direction;
    input [2:0] terrain;
    input [31:0] mask,blue;
    output [11:0] pixel;
    output [9:0] foot;
    // Select the lane data before calculating a sprite address.
    wire [9:0] sample_x,sample_offset;
    wire [4:0] sample_row;
    wire [2:0] sample_terrain;
    wire [31:0] sample_mask,sample_blue;
    wire sample_direction;
    wire [8:0] sample_time;
    pixel_stage #(.WIDTH(102),.PIPE(PIPE)) u_lane_stage(clk,
        {x,offset,row_pixel,terrain,mask,blue,direction,train_count},
        {sample_x,sample_offset,sample_row,sample_terrain,sample_mask,sample_blue,sample_direction,sample_time});
    wire [10:0] anchor;
    assign anchor={1'b0,sample_x}+16+(near_lane ? 32 : 0)-sample_row;
    wire [9:0] local_x;
    assign local_x=anchor-sample_offset+((sample_terrain==2 && anchor<sample_offset) ? 640 : 0);
    wire [4:0] tile,previous,following;
    assign tile=local_x[9:5];
    assign previous=(sample_terrain==2 && tile==0) ? 19 : tile-1'b1;
    assign following=(sample_terrain==2 && tile==19) ? 0 : tile+1'b1;
    wire [2:0] kind;
    assign kind=(anchor>=640) ? 0 :
                (sample_terrain==0 && sample_mask[tile]) ? 1 :
                (sample_terrain==1 && sample_mask[tile]) ? 2 :
                (sample_terrain==1 && sample_blue[tile]) ? 3 :
                (sample_terrain==2 && sample_mask[tile]) ? 4 : 0;
    wire [5:0] along,u,line;
    assign along=((kind==2 || kind==4) && sample_mask[previous]) ?
                 ((kind==4 && sample_mask[following]) ? {2'b01,local_x[3:0]} : {1'b1,local_x[4:0]}) :
                 {1'b0,local_x[4:0]};
    assign u=along;
    assign line={!near_lane,sample_row};
    wire [10:0] train_front,train_col;
    wire [11:0] train_rgb,scenery_rgb;
    assign train_front=(sample_time-11'd180)<<3;
    assign train_col=anchor+11'd128-train_front;
    wire [2:0] art_kind,rom_kind;
    assign art_kind=(!sample_direction && kind==2) ? 5 :
                    (!sample_direction && kind==3) ? 6 : kind;
    wire [5:0] rom_u,rom_line;
    wire [6:0] rom_train_col;
    wire train_on,rom_train_on;
    assign train_on=(sample_terrain==3 && anchor<640 && sample_time>=180 &&
                     sample_time<276 && train_col<128);
    wire [9:0] depth;
    assign depth=10'd16+(near_lane ? 32 : 0)-sample_row;
    pixel_stage #(.WIDTH(33),.PIPE(PIPE)) u_address_stage(clk,
        {art_kind,u,line,train_col[6:0],train_on,depth},
        {rom_kind,rom_u,rom_line,rom_train_col,rom_train_on,foot});
    valley_train u_train(rom_train_col,rom_line,train_rgb);
    scenery_rom u_rom(rom_kind,rom_u,rom_line,scenery_rgb);
    assign pixel=rom_train_on ? train_rgb : scenery_rgb;
endmodule
