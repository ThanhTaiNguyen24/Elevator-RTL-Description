module elevator_top (
    input wire clk,
    input wire rst_n,

    input wire [3:0] up_req,
    input wire [3:0] down_req,
    input wire [4:0] inside_req,
    input wire impedent,
    input wire open_ready,

    output wire up,
    output wire down,
    output wire open,
    output wire close,
    output wire [2:0] floor_num
);

    wire [3:0] up_req_reg;
    wire [3:0] down_req_reg;
    wire [4:0] inside_req_reg;

    wire impedent_reg;
    wire count_stage_en;

    wire request;
    
    wire fsm_active;
    wire fsm_change;
    wire fsm_close;
    wire fsm_open;
    wire fsm_setup;

    wire count_4s;
    wire close_end;
    wire open_end;
    wire open_enable;
    wire open_close_state;

    
    wire [3:0] up_req_clear;
    wire [3:0] down_req_clear;
    wire [4:0] inside_req_clear;
    wire [4:0] request_pending;
    wire request_remain;

//=====================================================================
// 		                KEY STATUS CONTROL
//=====================================================================
    key_status_control u_key (
        .clk(clk),
        .rst_n(rst_n),
        .impedent(impedent),
        .impedent_reg(impedent_reg),
        .open_ready(open_ready),
        .count_stage_en(count_stage_en),
        .up_req(up_req),
        .up_req_clear(up_req_clear),
        .up_req_reg(up_req_reg),
        .down_req(down_req),
        .down_req_clear(down_req_clear),
        .down_req_reg(down_req_reg),
        .inside_req(inside_req),
        .inside_req_clear(inside_req_clear),
        .inside_req_reg(inside_req_reg)
    );
//=====================================================================
// 		                ELEVATOR FSM
//=====================================================================
    elevator_fsm u_fsm (
        .clk(clk),
        .rst_n(rst_n),
        .request(request),
        .request_remain(request_remain),
        .request_pending(request_pending),
        .open_close_state(open_close_state),
        .open_enable(open_enable),
        .open_end(open_end),
        .close_end(close_end),
        .fsm_active(fsm_active),
        .fsm_change(fsm_change),
        .fsm_close(fsm_close),
        .fsm_open(fsm_open),
        .fsm_setup(fsm_setup)
    );

//=====================================================================
// 		                COUNTER 4S
//=====================================================================
    counter_4s u_counter (
        .clk(clk),
        .rst_n(rst_n),
        .fsm_open(fsm_open),
        .fsm_close(fsm_close),
        .count_4s(count_4s),
        .close_end(close_end),
        .open_end(open_end)
    );
//=====================================================================
// 		                DIRECTION CONTROL
//=====================================================================
    direction_control u_direction_control (
        .clk(clk),
        .rst_n(rst_n),
        .count_stage_en(count_stage_en),
        .up_req_reg(up_req_reg),
        .down_req_reg(down_req_reg),
        .inside_req_reg(inside_req_reg),
        .impedent_req(impedent_reg),
        .fsm_active(fsm_active),
        .fsm_change(fsm_change),
        .fsm_close(fsm_close),
        .fsm_open(fsm_open),
        .fsm_setup(fsm_setup),
        .open_end(open_end),
        .request_pending(request_pending),
        .request_remain(request_remain),
        .open_enable(open_enable),
        .open_close_state(open_close_state),
        .up_req_clear(up_req_clear),
        .down_req_clear(down_req_clear),
        .inside_req_clear(inside_req_clear),
        .floor_num(floor_num),
        .up(up),
        .down(down),
        .close(close),
        .open(open),
        .request(request)
    );

endmodule
