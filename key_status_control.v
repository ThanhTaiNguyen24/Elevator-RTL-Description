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
// 		                CONTROL UP REQUEST
//=====================================================================
    reg [3:0] sync_ff1, sync_ff2, sync_ff2_d;
    wire [3:0] up_req_wire;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync_ff1 <= 4'd0;
            sync_ff2 <= 4'd0;
        end else begin
            sync_ff1 <= up_req;
            sync_ff2 <= sync_ff1;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            sync_ff2_d <= 4'd0;
        else
            sync_ff2_d <= sync_ff2;
    end

    assign up_req_wire = sync_ff2 & ~sync_ff2_d;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) up_req_reg <= 4'b0;
        else up_req_reg <= (up_req_reg | up_req_wire) & ~up_req_clear;
    end
//=====================================================================
// 		                CONTROL DOWN REQUEST
//=====================================================================
    reg [3:0] sync_ff3, sync_ff4, sync_ff4_d;
    wire [3:0] down_req_wire;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync_ff3 <= 4'd0;
            sync_ff4 <= 4'd0;
        end else begin
            sync_ff3 <= down_req;
            sync_ff4 <= sync_ff3;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            sync_ff4_d <= 4'd0;
        else
            sync_ff4_d <= sync_ff4;
    end

    assign down_req_wire = sync_ff4 & ~sync_ff4_d;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) down_req_reg <= 4'd0;
        else down_req_reg <= (down_req_reg | down_req_wire) & ~down_req_clear;
    end
//=====================================================================
// 		                CONTROL INSIDE REQUEST
//=====================================================================
    reg [4:0] sync_ff5, sync_ff6, sync_ff6_d;
    wire [4:0] inside_req_wire;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync_ff5 <= 5'd0;
            sync_ff6 <= 5'd0;
        end else begin
            sync_ff5 <= inside_req;
            sync_ff6 <= sync_ff5;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            sync_ff6_d <= 5'd0;
        else
            sync_ff6_d <= sync_ff6;
    end

    assign inside_req_wire = sync_ff6 & ~sync_ff6_d;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) inside_req_reg <= 5'd0;
        else inside_req_reg <= (inside_req_reg | inside_req_wire) & ~inside_req_clear;
    end

//=====================================================================
// 		                CONTROL IMPEDENT REQUEST
//=====================================================================
    reg sync_ff7, sync_ff8, sync_ff8_d;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync_ff7 <= 0;
            sync_ff8 <= 0;
        end else begin
            sync_ff7 <= impedent;
            sync_ff8 <= sync_ff7;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            sync_ff8_d <= 0;
        else
            sync_ff8_d <= sync_ff8;
    end

    assign impedent_reg = sync_ff8 & ~sync_ff8_d;

//=====================================================================
// 		                CONTROL OPEN READY SIGNAL
//=====================================================================
    reg sync_ff9, sync_ff10, sync_ff10_d;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync_ff9 <= 0;
            sync_ff10 <= 0;
        end else begin
            sync_ff9 <= open_ready;
            sync_ff10 <= sync_ff9;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            sync_ff10_d <= 0;
        else
            sync_ff10_d <= sync_ff10;
    end

    assign count_stage_en = sync_ff10 & ~sync_ff10_d;

endmodule