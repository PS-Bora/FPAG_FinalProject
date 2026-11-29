`timescale 1ns / 1ps
// Compare slow and crowded spawn probabilities over the same random sequence.
module tb_traffic;
    reg clk;
    reg [15:0] rng;
    reg [31:0] low_big,low_small,high_big,high_small,last_lap;
    wire [31:0] low_next,low_blue_next,high_next,high_blue_next;
    integer steps,low_cars,high_cars,low_trucks,high_trucks,changed_laps;
    traffic_step u_low(low_big,low_small,1'b1,rng[6:0],3'd0,low_next,low_blue_next);
    traffic_step u_high(high_big,high_small,1'b0,rng[6:0],3'd6,high_next,high_blue_next);
    always #5 clk=~clk;
    initial begin
        clk=0; rng=16'h9B71; steps=0;
        low_big=0; low_small=0; high_big=0; high_small=0; last_lap=0;
        low_cars=0; high_cars=0; low_trucks=0; high_trucks=0; changed_laps=0;
        #81925;
        if (high_cars<=low_cars || high_trucks*low_cars<=low_trucks*high_cars ||
            changed_laps<200) $display("FAIL traffic statistics or fixed loop");
        $display("traffic: low cars %0d, trucks %0d; high cars %0d, trucks %0d; changed laps %0d",
            low_cars,low_trucks,high_cars,high_trucks,changed_laps);
        $finish;
    end
    always @(posedge clk) begin
        rng<={rng[14:0],rng[15]^rng[13]^rng[12]^rng[10]};
        low_big<=low_next; low_small<=low_blue_next;
        high_big<=high_next; high_small<=high_blue_next;
        steps<=steps+1;
        if (low_blue_next[26] || (low_next[26] && !low_next[27])) low_cars<=low_cars+1;
        if (high_blue_next[26] || (high_next[26] && !high_next[25])) high_cars<=high_cars+1;
        if (low_next[26] && !low_next[27]) low_trucks<=low_trucks+1;
        if (high_next[26] && !high_next[25]) high_trucks<=high_trucks+1;
        if (steps[4:0]==31) begin
            if (last_lap!=(high_next | high_blue_next)) changed_laps<=changed_laps+1;
            last_lap<=high_next | high_blue_next;
        end
        if ((low_next[27] && !low_next[28] && !low_next[26]) ||
            (high_next[25] && !high_next[24] && !high_next[26]) ||
            (&low_next[28:26]) || (&high_next[26:24]) ||
            (low_next[26] && low_blue_next[26]) || (high_next[26] && high_blue_next[26]))
            $display("FAIL traffic length or overlap at step %0d", steps);
    end
endmodule
