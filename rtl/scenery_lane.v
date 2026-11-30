// Sample one screen-facing sprite along the projected centre of a lane.
module scenery_lane(x,row_pixel,near_lane,terrain,mask,blue,offset,direction,train_count,pixel,foot,clk,is_log);
    output is_log;
    parameter SIGNAL_COL=10;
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
    assign u=(sample_terrain==3) ? {1'b0,anchor[4:0]} : along;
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
    wire signal_tile,signal_sample,warning_sample;
    assign signal_tile=(sample_terrain==3 && anchor<640 && anchor[9:5]==SIGNAL_COL);
    pixel_stage #(.WIDTH(2),.PIPE(PIPE)) u_signal_stage(clk,
        {signal_tile,(sample_time>=120 && sample_time<276)},{signal_sample,warning_sample});
    pixel_stage #(.WIDTH(33),.PIPE(PIPE)) u_address_stage(clk,
        {art_kind,u,line,train_col[6:0],train_on,depth},
        {rom_kind,rom_u,rom_line,rom_train_col,rom_train_on,foot});
    valley_train u_train(rom_train_col,rom_line,train_rgb);
    scenery_rom u_rom(rom_kind,rom_u,rom_line,scenery_rgb);
    reg [11:0] signal_rgb;
    always @(*) begin
        signal_rgb=0;
        if (signal_sample) begin
            if (rom_u>=10 && rom_u<=22 && rom_line>=45 && rom_line<=49) signal_rgb=12'h343;
            if (rom_u>=15 && rom_u<=17 && rom_line>=21 && rom_line<=46) signal_rgb=12'h888;
            if (rom_u>=11 && rom_u<=21 && rom_line>=5 && rom_line<=23) signal_rgb=12'h223;
            if (rom_u>=14 && rom_u<=18 && rom_line>=8 && rom_line<=12)
                signal_rgb=warning_sample ? 12'hF32 : 12'h511;
            if (rom_u>=14 && rom_u<=18 && rom_line>=16 && rom_line<=20)
                signal_rgb=warning_sample ? 12'h142 : 12'h3E5;
        end
    end
    assign pixel=(rom_train_on && train_rgb!=0) ? train_rgb :
                 (signal_sample ? signal_rgb : scenery_rgb);
    assign is_log=(rom_kind==4);
endmodule
