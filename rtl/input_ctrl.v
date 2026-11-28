module input_ctrl(clk,rst,frame_tick,key,key_pulse,command);
    input clk,rst,frame_tick;
    input [4:0] key,key_pulse;
    output [4:0] command;
    reg [4:0] pending,previous_key;
    wire new_key;
    assign new_key=key[4] && (key_pulse[4] || key!=previous_key);
    assign command=new_key ? key : pending;
    always @(posedge clk or posedge rst) begin
        if (rst) begin pending<=0; previous_key<=0; end
        else begin
            previous_key<=key;
            if (frame_tick) pending<=0;
            else if (new_key) pending<=key;
        end
    end
endmodule
