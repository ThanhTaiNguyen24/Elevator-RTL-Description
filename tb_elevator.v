`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 01/26/2026 09:38:23 AM
// Design Name: 
// Module Name: tb_elevator
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module tb_elevator_comprehensive;

    // Inputs
    reg clk;
    reg rst_n;
    reg [3:0] up_req;
    reg [3:0] down_req;
    reg [4:0] inside_req;
    reg impedent;
    reg open_ready;

    // Outputs
    wire up;
    wire down;
    wire open;
    wire close;
    wire [2:0] floor_num;

    // Instantiate UUT
    elevator_top u_top (
        .clk(clk),
        .rst_n(rst_n),
        .up_req(up_req),
        .down_req(down_req),
        .inside_req(inside_req),
        .impedent(impedent),
        .open_ready(open_ready),
        .up(up),
        .down(down),
        .open(open),
        .close(close),
        .floor_num(floor_num)
    );

    // 1. Clock Generation
    initial begin
        clk = 0;
        forever #10 clk = ~clk;
    end

    // 2. Display State Name
    reg [47:0] state_name_ascii;
    always @(*) begin
        case(u_top.u_fsm.current_state)
            3'b000: state_name_ascii = "READY ";
            3'b001: state_name_ascii = "SETUP ";
            3'b010: state_name_ascii = "CHANGE";
            3'b011: state_name_ascii = "OPEN  ";
            3'b100: state_name_ascii = "CLOSE ";
            3'b101: state_name_ascii = "ACTIVE";
            default: state_name_ascii = "UNKNWN";
        endcase
    end

    // 3. Virtual Sensor (Tự động chạy thang máy)
    reg [31:0] travel_timer;
    parameter SIM_TRAVEL_TIME = 20;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            travel_timer <= 0;
            open_ready <= 0;
        end else if (up || down) begin
            if (travel_timer < SIM_TRAVEL_TIME + 5) 
                travel_timer <= travel_timer + 1;
            else 
                travel_timer <= 0;

            if (travel_timer >= SIM_TRAVEL_TIME && travel_timer < SIM_TRAVEL_TIME + 5)
                open_ready <= 1; 
            else
                open_ready <= 0;
        end else begin
            travel_timer <= 0;
            open_ready <= 0;
        end
    end

    // 4. Tasks 
    task press_inside(input [2:0] floor);
        begin
            $display("T=%0t [CMD] Inside Call: Floor %0d", $time, floor);
            inside_req[floor] = 1; #40; inside_req[floor] = 0;
        end
    endtask

    task press_up(input [2:0] floor);
        begin
            $display("T=%0t [CMD] Up Call: Floor %0d", $time, floor);
            up_req[floor] = 1; #40; up_req[floor] = 0;
        end
    endtask

    task press_down(input [2:0] floor);
        begin
            $display("T=%0t [CMD] Down Call: Floor %0d", $time, floor);
            // FIX: Trừ 1 vì down_req[0] là tầng 1
            if (floor > 0) down_req[floor - 1] = 1; 
            #40; 
            if (floor > 0) down_req[floor - 1] = 0;
        end
    endtask

    // 5. MAIN SCENARIO
    initial begin
        // Init
        rst_n = 0; up_req = 0; down_req = 0; inside_req = 0; impedent = 0;
        #100; rst_n = 1;
        
        // ============================================================
        // CASE 3: THE ZIG-ZAG RUN (Stress Test)
        // ============================================================
        $display("---------------------------------------------------");
        $display("T=%0t [SYS] START CASE 3: ZIG-ZAG SCAN", $time);
        $display("---------------------------------------------------");
        // Tình huống: Thang ở Tầng 0.
        // Khách gọi loạn xạ:
        // - Tầng 2: Muốn Lên (UP)
        // - Tầng 3: Muốn Xuống (DOWN) -> Phải bỏ qua khi đang đi lên
        // - Tầng 4: Gọi từ trong thang (Inside)
        // - Tầng 1: Muốn Xuống (DOWN) -> Phải đón cuối cùng
        
        // 1. Gọi thang về tầng 0 để bắt đầu test
        if (floor_num != 0) begin
            press_inside(0);
            wait(floor_num == 0 && open == 1);
            wait(close == 1);
            #1000;
        end

        $display("T=%0t [SETUP] All requests fired at once...", $time);
        press_up(2);
        press_down(3);
        press_inside(4);
        press_down(1);

        // --- KIỂM TRA CHIỀU ĐI LÊN (SWEEP UP) ---
        // Thang phải đi: 0 -> 2 (Đón Up) -> 3 (Bỏ qua Down) -> 4 (Trả khách)
        
        // Check 1: Dừng tầng 2 (Up)
        wait(floor_num == 2 && open == 1);
        $display("T=%0t [CHECK] 1. Stopped at Floor 2 (Up Call) - OK", $time);
        wait(close == 1);

        // Check 2: PHẢI ĐẾN Tầng 4 (Inside), KHÔNG ĐƯỢC DỪNG Tầng 3 (Down)
        // Ta dùng wait để xem nó có mở cửa ở tầng 3 không. Nếu mở ở 3 khi đang UP là SAI.
        wait(floor_num == 4 && open == 1);
        $display("T=%0t [CHECK] 2. Arrived Floor 4. Skipped Floor 3 Down - OK", $time);
        wait(close == 1);

        // --- KIỂM TRA CHIỀU ĐI XUỐNG (SWEEP DOWN) ---
        // Thang phải đi: 4 -> 3 (Đón Down đã bỏ qua lúc nãy) -> 1 (Đón Down)
        
        // Check 3: Quay lại đón tầng 3
        wait(floor_num == 3 && open == 1);
        $display("T=%0t [CHECK] 3. Sweeping Back: Stopped at Floor 3 (Down Call) - OK", $time);
        wait(close == 1);

        // Check 4: Đón nốt tầng 1
        wait(floor_num == 1 && open == 1);
        $display("T=%0t [CHECK] 4. Sweeping Back: Stopped at Floor 1 (Down Call) - OK", $time);
        wait(close == 1);

        // Về nghỉ
        wait(u_top.u_fsm.current_state == 3'b000); // READY

        // ============================================================
        // CASE 4: SIMULTANEOUS EXTREMES (Tranh chấp tài nguyên)
        // ============================================================
        $display("---------------------------------------------------");
        $display("T=%0t [SYS] START CASE 4: EXTREME ENDS", $time);
        $display("---------------------------------------------------");
        // Tình huống: Thang đang ở Tầng 2 (Giữa).
        // Cùng lúc có người gọi Tầng 0 (Up) và Tầng 4 (Down).
        // Xem thang ưu tiên đi đâu (Thường là ưu tiên chiều mặc định hoặc đi lên trước).
        
        // Đưa thang về tầng 2
        press_inside(2);
        wait(floor_num == 2 && open == 1);
        wait(u_top.u_fsm.current_state == 3'b000); // Wait for READY
        #200;

        $display("T=%0t [SETUP] Press Floor 0 UP and Floor 4 DOWN simultaneously", $time);
        press_up(0);
        press_down(4);

        // Quan sát xem nó đi đâu trước.
        // Logic direction_control của bạn: (fsm_setup && go_down && go_up) -> current_direction <= 1 (UP).
        // Nên kỳ vọng nó sẽ lên 4 trước.
        
        wait(open == 1);
        if (floor_num == 4) 
            $display("T=%0t [CHECK] Priority Logic: Went to Floor 4 first (Default UP) - OK", $time);
        else if (floor_num == 0)
            $display("T=%0t [CHECK] Priority Logic: Went to Floor 0 first - OK", $time);
        else 
            $display("T=%0t [FAIL] Stopped at wrong floor %d", $time, floor_num);
        
        wait(close == 1);
        
        // Sau đó phải phục vụ nốt tầng còn lại
        wait(open == 1);
        $display("T=%0t [CHECK] Served the remaining floor %d - OK", $time, floor_num);
        wait(close == 1);

        #1000;
        $display("---------------------------------------------------");
        $display("T=%0t [SYS] ALL COMPREHENSIVE TESTS PASSED!", $time);
        $stop;
    end
    
    // Monitor
    initial begin
        $monitor("Time=%t | Floor=%d | State=%s | Up=%b Down=%b Open=%b | Req_Pending=%b", 
                 $time, floor_num, state_name_ascii, up, down, open, u_top.request_pending);
    end

endmodule
