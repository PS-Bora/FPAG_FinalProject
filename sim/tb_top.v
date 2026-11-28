`timescale 1ns / 1ps
module tb_top;
    reg clk_board,reset_poweron;
    reg [4:0] pressed_key;
    reg [3:0] row;
    wire [7:0] key_io;
    wire [3:0] red,green,blue,led;
    wire vsync,hsync,ssdcat;
    wire [6:0] ssd;
    top u_top(clk_board,reset_poweron,key_io,red,green,blue,vsync,hsync,ssd,ssdcat,led);
    assign key_io[7:4]=row;
    always #4 clk_board=~clk_board;
    always @(*) begin
        row=4'b1111;
        if (pressed_key==5'h1A && key_io[3:0]==4'b1110) row=4'b0111;
        else if (pressed_key==5'h11 && key_io[3:0]==4'b0111) row=4'b0111;
        else if (pressed_key==5'h12 && key_io[3:0]==4'b1011) row=4'b0111;
        else if (pressed_key==5'h18 && key_io[3:0]==4'b1011) row=4'b1101;
        else if (pressed_key==5'h1D && key_io[3:0]==4'b1110) row=4'b1110;
        else if (pressed_key==5'h1C && key_io[3:0]==4'b1110) row=4'b1101;
        else if (pressed_key==5'h10 && key_io[3:0]==4'b0111) row=4'b1110;
        else if (pressed_key==5'h1F && key_io[3:0]==4'b1011) row=4'b1110;
        else if (pressed_key==5'h1E && key_io[3:0]==4'b1101) row=4'b1110;
    end
    initial begin
        clk_board=0; reset_poweron=1; pressed_key=0;
        #1000 reset_poweron=0;
        #30000000 pressed_key=5'h1A;
        #30000000 pressed_key=0;
        #30000000 pressed_key=5'h11;
        #30000000 pressed_key=0;
        #30000000 pressed_key=5'h12;
        #30000000 pressed_key=0;
        #30000000 pressed_key=5'h18;
        #30000000 pressed_key=0;
        #30000000 pressed_key=5'h1D;
        #30000000 pressed_key=0;
        #30000000 pressed_key=5'h1C;
        #30000000 pressed_key=0;
        #30000000 $finish;
    end
endmodule
