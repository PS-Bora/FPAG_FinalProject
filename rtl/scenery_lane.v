// Sample one screen-facing sprite along the projected centre of a lane.
module scenery_lane(x,row_pixel,near_lane,terrain,mask,blue,offset,direction,train_count,pixel,foot);
    input [9:0] x,offset;
    input [4:0] row_pixel;
    input [8:0] train_count;
    input near_lane,direction;
    input [2:0] terrain;
    input [31:0] mask,blue;
    output [11:0] pixel;
    output [9:0] foot;
    wire [10:0] anchor;
    assign anchor={1'b0,x}+16+(near_lane ? 32 : 0)-row_pixel;
    wire [9:0] local_x;
    assign local_x=anchor-offset+((terrain==2 && anchor<offset) ? 640 : 0);
    wire [4:0] tile,previous,following;
    assign tile=local_x[9:5];
    assign previous=(terrain==2 && tile==0) ? 19 : tile-1'b1;
    assign following=(terrain==2 && tile==19) ? 0 : tile+1'b1;
    wire [2:0] kind;
    assign kind=(anchor>=640) ? 0 :
                (terrain==0 && mask[tile]) ? 1 :
                (terrain==1 && mask[tile]) ? 2 :
                (terrain==1 && blue[tile]) ? 3 :
                (terrain==2 && mask[tile]) ? 4 : 0;
    wire [5:0] along,u,line;
    assign along=((kind==2 || kind==4) && mask[previous]) ?
                 ((kind==4 && mask[following]) ? {2'b01,local_x[3:0]} : {1'b1,local_x[4:0]}) :
                 {1'b0,local_x[4:0]};
    assign u=(!direction && kind==2) ? 63-along :
             (!direction && kind==3) ? 31-along : along;
    assign line={!near_lane,row_pixel};
    wire [10:0] train_front,train_col;
    wire [11:0] train_rgb,scenery_rgb;
    assign train_front=(train_count-11'd180)<<3;
    assign train_col=anchor+11'd128-train_front;
    valley_train u_train(train_col[6:0],line,train_rgb);
    scenery_rom u_rom(kind,u,line,scenery_rgb);
    assign pixel=(terrain==3 && anchor<640 && train_count>=180 &&
                  train_count<276 && train_col<128) ? train_rgb : scenery_rgb;
    assign foot=10'd16+(near_lane ? 32 : 0)-row_pixel;
endmodule
