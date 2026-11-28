`timescale 1ns / 1ps
// Set as Simulation Top. No clocking IP required for this test.
// 1 frame pulse every 10 pixel clocks; AI logic still has time to settle.
module tb_smart;
    reg clk,rst;
    reg [9:0] x,y;
    reg [4:0] key,key_pulse;
    wire [11:0] rgb;
    wire [6:0] ssd;
    wire ssdcat;
    wire [3:0] led;
    reg [9:0] paused_x;
    reg [3:0] paused_y;
    reg [15:0] final_score;
    graph_mod u_graph(clk,rst,x,y,key,key_pulse,rgb,ssd,ssdcat,led);
    always #20 clk=~clk;
    always begin
        #360 x=639; y=479;
        #40 x=640; y=479;
    end
    initial begin
        clk=0; rst=1; x=0; y=0; key=0; key_pulse=0;
        #80 rst=0;
        // 프레임 경계의 새 키가 이전에 보관된 A보다 우선한다.
        key=5'h1A;
        #280 key=5'h18;
        #40 key=5'h1D;
        if (u_graph.state!=0) $display("FAIL state changed before blanking commit");
        #139;
        if (u_graph.state!=0) $display("FAIL commit before fourth pixel clock");
        #21;
        if (u_graph.state!=1) $display("FAIL frame-boundary key priority");
        key=0;
        #400;
        if (u_graph.state!=2) $display("FAIL key during processing lost or applied early");

        // 반영 대기 중 리셋이 들어오면 남은 프레임 갱신이 취소된다.
        #200 key=5'h1B;
        #40 rst=1; key=0;
        #80 rst=0;
        #140;
        if (u_graph.state!=0 || u_graph.u_game.frame_commit)
            $display("FAIL pending commit after reset");
        #180;

        // HOME -> MENU -> MODE -> SMART
        key=5'h1A;
        #400 key=0;
        #400 key=5'h11;
        #400 key=0;
        #400 key=5'h15;
        #400 key=0;
        #160;
        if (u_graph.state!=1 || u_graph.difficulty!=2 || u_graph.cpu_visible)
            $display("FAIL smart selection");
        // Clear the first several rows to test automatic forward moves and scoring.
        u_graph.u_game.kind[10]=0; u_graph.u_game.mask[10]=0;
        u_graph.u_game.kind[9]=0; u_graph.u_game.mask[9]=0;
        u_graph.u_game.kind[8]=0; u_graph.u_game.mask[8]=0;
        #19200;
        if (u_graph.state!=1 || !u_graph.started || u_graph.player_y>=11 || u_graph.current_score==0)
            $display("FAIL automatic progress or score");
        // Pause, verify position freezes, and resume.
        key=5'h1D;
        #400 key=0;
        #160;
        paused_x=u_graph.player_x; paused_y=u_graph.player_y;
        #4000;
        if (u_graph.state!=2 || u_graph.player_x!=paused_x || u_graph.player_y!=paused_y)
            $display("FAIL smart pause freeze");
        key=5'h1B;
        #400 key=0;
        #160;
        if (u_graph.state!=1 || u_graph.difficulty!=2) $display("FAIL smart resume");
        // A fully unsafe set of rows must end the run. No respawn.
        u_graph.u_game.kind[u_graph.player_y]=2;
        u_graph.u_game.mask[u_graph.player_y]=0;
        u_graph.u_game.kind[u_graph.player_y-1]=2;
        u_graph.u_game.mask[u_graph.player_y-1]=0;
        u_graph.u_game.kind[u_graph.player_y+1]=2;
        u_graph.u_game.mask[u_graph.player_y+1]=0;
        final_score=u_graph.current_score;
        #560;
        if (u_graph.state!=3 || u_graph.caught || u_graph.smart_best!=final_score || u_graph.u_rank.count!=0)
            $display("FAIL smart end, best, or rank separation");
        #4000;
        if (u_graph.state!=3 || u_graph.current_score!=final_score) $display("FAIL smart no respawn");
        // C restarts the same mode but preserves the completed-run best.
        key=5'h1C;
        #400 key=0;
        #160;
        if (u_graph.state!=1 || u_graph.difficulty!=2 || u_graph.current_score!=0 ||
            u_graph.player_y!=15 || u_graph.smart_best!=final_score) $display("FAIL smart restart");
        $display("tb_smart complete: check FAIL messages");
        $finish;
    end
endmodule
