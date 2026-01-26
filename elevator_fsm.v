module elevator_fsm(
    input wire clk, 
    input wire rst_n, 
    input wire request, 
    input wire request_remain, 
    input wire [4:0] request_pending,
    input wire open_close_state,
    input wire open_enable,
    input wire open_end,
    input wire close_end,
    output reg fsm_active, 
    output reg fsm_change, 
    output reg fsm_close, 
    output reg fsm_open, 
    output reg fsm_setup);

reg [2:0] current_state, next_state;

localparam READY = 3'b000;
localparam SETUP = 3'b001;
localparam CHANGE = 3'b010;
localparam OPEN = 3'b011;
localparam CLOSE = 3'b100;
localparam ACTIVE = 3'b101;

//=====================================================================
// 		                STATE REGISTER
//=====================================================================
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) current_state <= READY;
    else current_state <= next_state;
end

//=====================================================================
// 		                NEXT STATE LOGIC
//=====================================================================
always @(*) begin
    case(current_state)
        READY: begin
            if (request)
                next_state = SETUP;
            else
                next_state = READY;
        end
        SETUP: begin
            if (open_enable)
                next_state = OPEN;
            else
                next_state = ACTIVE; 
        end
        ACTIVE: begin
            if (open_enable)
                next_state = OPEN;
            else if (~request)
                next_state = READY;
            else if (request_pending == 0) 
                next_state = CHANGE;
            else
                next_state = ACTIVE;
        end
        OPEN: begin
            if (open_end)
                next_state = CLOSE;
            else
                next_state = OPEN;
        end
        CLOSE: begin
            if (open_close_state)
                next_state = OPEN;
            else if (close_end) begin
                if (request_remain)
                    next_state = ACTIVE;
                else
                    next_state = CHANGE;
            end else 
                next_state = CLOSE;     
        end
        CHANGE: begin
            if (|request_pending)
                next_state = SETUP;
            else if (!request)
                next_state = READY;  
            else
                next_state = SETUP;
        end
        default: next_state = READY;
    endcase
end

//=====================================================================
// 		                STATE OUTPUT
//=====================================================================
always @(*) begin
        fsm_setup  = 0;
        fsm_active = 0;
        fsm_open   = 0;
        fsm_close  = 0;
        fsm_change = 0;

        case (current_state)
            READY:  fsm_setup  = 0;
            SETUP:  fsm_setup  = 1;
            ACTIVE: fsm_active = 1;
            OPEN:   fsm_open   = 1;
            CLOSE:  fsm_close  = 1;
            CHANGE: fsm_change = 1;
        endcase
    end
endmodule
