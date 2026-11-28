module top(clk_board, reset_poweron, key_io, red, green, blue,
           vsync, hsync, ssd, ssdcat, led);
    parameter SCROLL_FRAMES = 384;
    input clk_board, reset_poweron;
    inout [7:0] key_io;
    output [3:0] red, green, blue;
    output vsync, hsync;
    output [6:0] ssd;
    output ssdcat;
    output [3:0] led;
    wire clk, rst, locked, video_on;
    wire [9:0] x, y;
    wire [4:0] key_tmp, key, key_pulse;
    wire [11:0] rgb;
    // IP Catalog: clk_wiz_0, 125 MHz input, 25.17397 MHz output, reset + locked.
    clk_wiz_0 u_clk(.clk_out1(clk), .reset(reset_poweron),
                    .locked(locked), .clk_in1(clk_board));
    assign rst = reset_poweron | (~locked);
    sync_mod u_sync_mod(rst, clk, x, y, video_on, vsync, hsync);
    keypad #(.SCAN_DIV(25175)) u_keypad(clk, rst, key_io[7:4], key_io[3:0], key_tmp);
    debounce #(.SIZE(17), .BTN_WIDTH(5)) u_debounce(clk, rst, key_tmp, key, key_pulse);
    graph_mod #(.SCROLL_FRAMES(SCROLL_FRAMES)) u_graph(clk, rst, x, y, key, key_pulse, rgb, ssd, ssdcat, led);
    assign red = video_on ? rgb[11:8] : 0;
    assign green = video_on ? rgb[7:4] : 0;
    assign blue = video_on ? rgb[3:0] : 0;
endmodule
