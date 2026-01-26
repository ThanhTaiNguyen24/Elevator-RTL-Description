module direction_control(
    input clk,
    input rst_n, 
    input count_stage_en,
    input [3:0] up_req_reg, 
    input [3:0] down_req_reg, 
    input [4:0] inside_req_reg, 
    input impedent_req,
    input fsm_active, 
    input fsm_change, 
    input fsm_setup,
    input fsm_close,
    input fsm_open,
    input open_end,
    output wire [4:0] request_pending,
    output wire request_remain,
    output wire open_enable,
    output wire open_close_state,
    output reg [3:0] up_req_clear,
    output reg [3:0] down_req_clear,
    output reg [4:0] inside_req_clear,
    output wire [2:0] floor_num,
    output wire up,
    output wire down,
    output wire close,
    output wire open,
    output wire request);


//=====================================================================
// 		                MIN AND MAX STAGE CONTROL
//=====================================================================
reg [3:0] min_stage;
reg [3:0] max_stage;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        min_stage <= 4'b0;
        max_stage <= 4'b0;
    end else begin
        if (up_req_reg[0]) min_stage <= 4'b0001;
        else if (up_req_reg[1]) min_stage <= 4'b0010;
        else if (up_req_reg[2]) min_stage <= 4'b0100;
        else if (up_req_reg[3]) min_stage <= 4'b1000;
        if (down_req_reg[3]) max_stage <= 4'b1000;
        else if (down_req_reg[2]) max_stage <= 4'b0100;
        else if (down_req_reg[1]) max_stage <= 4'b0010;
        else if (down_req_reg[0]) max_stage <= 4'b0001;
    end
end
//=====================================================================
// 		                CURRENT STAGE COUNT
//=====================================================================
reg [2:0] current_stage;
reg current_direction; //down = 0; up = 1
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        current_stage <= 3'b0;

    end else begin
        if (fsm_active & count_stage_en) begin
            if (current_direction) current_stage <= current_stage + 3'b001;
            else current_stage <= current_stage - 3'b001;
        end else current_stage <= current_stage;
    end
end
//=====================================================================
// 		                CURRENT DIRECTION CONTROL
//=====================================================================
wire go_up, go_down, go_up_inside, go_down_inside;
reg [4:0] current_stage_one_hot;


always @(*) begin
    case (current_stage)
        3'd0: current_stage_one_hot = 5'b00001;
        3'd1: current_stage_one_hot = 5'b00010;
        3'd2: current_stage_one_hot = 5'b00100;
        3'd3: current_stage_one_hot = 5'b01000;
        3'd4: current_stage_one_hot = 5'b10000;
        default: current_stage_one_hot = 5'b00000;
    endcase
end

assign go_down = (current_stage_one_hot > {1'b0, min_stage}) && (|up_req_reg);
assign go_up = (current_stage_one_hot < {max_stage, 1'b0}) && (|down_req_reg);
assign go_up_inside = (current_stage_one_hot < inside_req_reg) && (|inside_req_reg);
assign go_down_inside = (current_stage_one_hot > inside_req_reg) && (|inside_req_reg);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        current_direction <= 1;
    end else begin
        if (fsm_change) current_direction <= !current_direction;
        else if (fsm_setup && go_down && go_up) current_direction <= 1;
        else if (fsm_setup && go_down) current_direction <= 0;
        else if (fsm_setup && go_up) current_direction <= 1;
        else if (fsm_setup) begin
            if (go_down_inside == 1)
                current_direction <= 0;
            else if (go_up_inside)
                current_direction <= 1;
            else current_direction <= current_direction;
        end

    end
end


//=====================================================================
// 		                MASK FOR NONACTIVE REQUEST
//=====================================================================
reg [4:0] mask;

always @(*)begin
    mask = 5'b00000;
    if (current_direction) begin
        case(current_stage)
            3'd0: mask = 5'b11110;
            3'd1: mask = 5'b11100;
            3'd2: mask = 5'b11000;
            3'd3: mask = 5'b10000;
            3'd4: mask = 5'b00000;
            default: mask = 5'b00000;
        endcase
    end else if (!current_direction) begin
        case(current_stage)
            3'd0: mask = 5'b00000;
            3'd1: mask = 5'b00001;
            3'd2: mask = 5'b00011;
            3'd3: mask = 5'b00111;
            3'd4: mask = 5'b01111;
            default: mask = 5'b00000;
        endcase
    end
end

//=====================================================================
// 		                CONTROL PENDING REQUEST
//=====================================================================

reg [4:0] request_reg; 
wire [4:0] request_service;

always @(*) begin
    if (current_direction)
        request_reg = {1'b0, up_req_reg[3:0]} | {max_stage[3:0], 1'b0};
    else
        request_reg = {down_req_reg[3:0], 1'b0} | {1'b0, min_stage[3:0]};
end

assign request_service = inside_req_reg | request_reg;
assign request_pending = request_service & mask;
assign request_remain = |request_pending;

//=====================================================================
// 		   CONTROL IMPEDENT AND OPEN REQUEST AT CURRENT STAGE
//=====================================================================

reg [4:0] open_mask, open_request, open_dump;
wire open_status;
reg [2:0] stage_to_check;
always @(*) begin
    if (count_stage_en) begin
        if (current_direction == 1) 
            stage_to_check = current_stage + 3'd1;
        else 
            stage_to_check = current_stage - 3'd1; 
    end else begin
        stage_to_check = current_stage;
    end
end
always @(*) begin
    case(stage_to_check)
        3'b000: open_mask = 5'b00001;
        3'b001: open_mask = 5'b00010;
        3'b010: open_mask = 5'b00100;
        3'b011: open_mask = 5'b01000;
        3'b100: open_mask = 5'b10000;
        default: open_mask = 5'b00000;
    endcase
    open_dump = (current_direction == 1) ? {1'b0, up_req_reg} : {down_req_reg, 1'b0};
    open_request = (fsm_close == 1) ? open_dump : open_dump | inside_req_reg;

end

assign open_status = |(open_request & open_mask);
assign open_close_state = impedent_req | open_status;
assign open_enable = open_status & (count_stage_en | fsm_setup);

//=====================================================================
// 		                CONTROL CLEAR REQUEST
//=====================================================================

wire clear_req, up_clear_dump, down_clear_dump;

assign request = |({1'b0, up_req_reg} | {down_req_reg, 1'b0} | inside_req_reg);
assign clear_req = open_end | (open_enable & fsm_close);
//assign up_clear_dump = (clear_req & current_direction) | (!current_direction & fsm_change);
//assign down_clear_dump = (clear_req & !current_direction) | (current_direction & fsm_change);
assign up_clear_dump = (clear_req & current_direction); 
assign down_clear_dump = (clear_req & !current_direction);
always @(*) begin
    up_req_clear[0] = (current_stage == 3'd0) ? up_clear_dump : 1'b0;
    up_req_clear[1] = (current_stage == 3'd1) ? up_clear_dump : 1'b0;
    up_req_clear[2] = (current_stage == 3'd2) ? up_clear_dump : 1'b0;
    up_req_clear[3] = (current_stage == 3'd3) ? up_clear_dump : 1'b0;

    down_req_clear[0] = (current_stage == 3'd1) ? down_clear_dump : 1'b0;
    down_req_clear[1] = (current_stage == 3'd2) ? down_clear_dump : 1'b0;
    down_req_clear[2] = (current_stage == 3'd3) ? down_clear_dump : 1'b0;
    down_req_clear[3] = (current_stage == 3'd4) ? down_clear_dump : 1'b0;

//    inside_req_clear[0] = (current_stage == 3'd0) ? clear_req | (fsm_change & !request) : fsm_change & !request;
//    inside_req_clear[1] = (current_stage == 3'd1) ? clear_req | (fsm_change & !request) : fsm_change & !request;
//    inside_req_clear[2] = (current_stage == 3'd2) ? clear_req | (fsm_change & !request) : fsm_change & !request;
//    inside_req_clear[3] = (current_stage == 3'd3) ? clear_req | (fsm_change & !request) : fsm_change & !request;
//    inside_req_clear[4] = (current_stage == 3'd4) ? clear_req | (fsm_change & !request) : fsm_change & !request;
    if (fsm_change) begin       
        inside_req_clear = 5'b11111; 
    end else begin           
        inside_req_clear = 5'b00000; // Mặc định không xóa
        case(current_stage)
            3'd0: inside_req_clear[0] = clear_req;
            3'd1: inside_req_clear[1] = clear_req;
            3'd2: inside_req_clear[2] = clear_req;
            3'd3: inside_req_clear[3] = clear_req;
            3'd4: inside_req_clear[4] = clear_req;
            default: inside_req_clear = 5'b00000;
        endcase
    end
end

//=====================================================================
// 		                CONTROL OUTPUT
//=====================================================================
assign open = fsm_open;
assign close = fsm_close;
assign up = fsm_active & current_direction;
assign down = fsm_active & !current_direction;
assign floor_num = current_stage;
endmodule
