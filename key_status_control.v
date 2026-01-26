module key_status_control (
    input wire clk,             
    input wire rst_n,
    input wire impedent,
    output wire impedent_reg,
    input wire open_ready,
    output wire count_stage_en,
    input wire [3:0] up_req, 
    input wire [3:0] up_req_clear, 
    output reg [3:0] up_req_reg,
    input wire [3:0] down_req, 
    input wire [3:0] down_req_clear, 
    output reg [3:0] down_req_reg,      
    input wire [4:0] inside_req,
    input wire [4:0] inside_req_clear,         
    output reg [4:0] inside_req_reg       
);
//=====================================================================
// 		                CONTROL REQUEST
//=====================================================================
    reg [3:0] sync_ff1, sync_ff1_d, sync_ff2, sync_ff2_d;
    reg [4:0] sync_ff3, sync_ff3_d;
    reg sync_ff4, sync_ff4_d, sync_ff5, sync_ff5_d;
    wire [4:0] inside_req_wire;
    wire [3:0] up_req_wire;
    wire [3:0] down_req_wire;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync_ff1 <= 4'd0;
            sync_ff2 <= 4'd0;
            sync_ff3 <= 5'd0;
            sync_ff4 <= 0;
            sync_ff5 <= 0;
        end else begin
            sync_ff1 <= up_req;
            sync_ff2 <= down_req;
            sync_ff3 <= inside_req;
            sync_ff4 <= impedent;
            sync_ff5 <= open_ready;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync_ff1_d <= 4'd0;
            sync_ff2_d <= 4'd0;
            sync_ff3_d <= 5'd0;
            sync_ff4_d <= 0;
            sync_ff5_d <= 0;
        end else begin
            sync_ff1_d <= sync_ff1;
            sync_ff2_d <= sync_ff2;
            sync_ff3_d <= sync_ff3;
            sync_ff4_d <= sync_ff4;
            sync_ff5_d <= sync_ff5;
        end
    end

    assign up_req_wire = sync_ff1 & ~sync_ff1_d;
    assign down_req_wire = sync_ff2 & ~sync_ff2_d;
    assign inside_req_wire = sync_ff3 & ~sync_ff3_d;
    assign impedent_reg = sync_ff4 & ~sync_ff4_d;
    assign count_stage_en = sync_ff5 & ~sync_ff5_d;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            up_req_reg <= 4'b0;
            down_req_reg <= 4'b0;
            inside_req_reg <= 5'd0;
        end else begin
            up_req_reg <= (up_req_reg | up_req_wire) & ~up_req_clear;
            down_req_reg <= (down_req_reg | down_req_wire) & ~down_req_clear;
            inside_req_reg <= (inside_req_reg | inside_req_wire) & ~inside_req_clear;
        end
    end
endmodule