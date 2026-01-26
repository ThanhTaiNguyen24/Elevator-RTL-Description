module counter_4s (
    input wire clk,             
    input wire rst_n, 
    input wire fsm_open,
    input wire fsm_close,
                    
    output wire count_4s,
    output reg close_end,
    output reg open_end
);

    reg [21:0] counter;

    //assign count_4s = (counter == 22'h3d0900) ? 1 : 0;
    assign count_4s = (counter == 22'd100) ? 1 : 0;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            counter <= 22'd0;
            open_end <= 0;
            close_end <= 0;
        end else begin
            close_end <= 0;
            open_end <= 0;
            if (fsm_close) begin
                if (counter == 22'd0) begin
                    close_end <= 1;
                end else begin 
                    counter <= counter - 22'd1;
                    close_end <= 0;
                end
            end else if (fsm_open) begin
                if (count_4s) begin
                    counter <= 22'd0;
                    open_end <= 1;
                end else begin
                    counter <= counter + 22'd1;
                    open_end <= 0;
                end
            end else counter <= counter;
        end
    end
endmodule


