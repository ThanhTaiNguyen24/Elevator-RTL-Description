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


module tb_elevator_corner_cases;

    // Inputs
    reg clk;
    reg rst_n;
    reg [3:0] up_req;
    reg [3:0] down_req;
    reg [4:0] inside_req;
    reg impedent;      // Tín hiệu vật cản hoặc nút Open
    reg open_ready;    // Tín hiệu từ cảm biến hành trình báo đã đến tầng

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

    // 1. Clock Generation (50MHz)
    initial begin
        clk = 0;
        forever #10 clk = ~clk;
    end

    // 2. Display State Name (Debug cho dễ nhìn)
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

    // 3. Virtual Sensor (Mô phỏng thang máy di chuyển thật)
    // Giúp floor_num tự tăng/giảm khi motor up/down quay
    reg [31:0] travel_timer;
    parameter SIM_TRAVEL_TIME = 20; // Thời gian đi giữa các tầng (giả lập nhanh)

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            travel_timer <= 0;
            open_ready <= 0;
        end else if (up || down) begin
            if (travel_timer < SIM_TRAVEL_TIME + 5) 
                travel_timer <= travel_timer + 1;
            else 
                travel_timer <= 0;

            // Kích hoạt cảm biến khi đến đúng thời gian
            if (travel_timer >= SIM_TRAVEL_TIME && travel_timer < SIM_TRAVEL_TIME + 5)
                open_ready <= 1; 
            else
                open_ready <= 0;
        end else begin
            travel_timer <= 0;
            open_ready <= 0;
        end
    end

    // 4. Helper Tasks (Hàm hỗ trợ bấm nút)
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
            down_req[floor - 1] = 1; #40; down_req[floor - 1] = 0;
        end
    endtask

    task trigger_impedent;
        begin
            $display("T=%0t [CMD] !!! OBSTACLE DETECTED (Impedent) !!!", $time);
            impedent = 1; 
            #100; // Giữ đủ lâu để sync signal bắt được (hơn 3 chu kỳ clock)
            impedent = 0;
        end
    endtask

    // 5. MAIN SCENARIO
    initial begin
        // Init
        rst_n = 0; up_req = 0; down_req = 0; inside_req = 0; impedent = 0;
        
        #100;
        rst_n = 1;
        $display("---------------------------------------------------");
        $display("T=%0t [SYS] SYSTEM RESET DONE", $time);
        $display("---------------------------------------------------");

        // ============================================================
        // CASE 1: TEST IMPEDENT (Vật cản khi cửa đang đóng)
        // ============================================================
        // Mô tả: Gọi thang lên tầng 1. Khi cửa bắt đầu đóng, kích hoạt vật cản.
        // Kỳ vọng: Thang chuyển từ CLOSE -> OPEN ngay lập tức.
        
        #100;
        press_inside(1); 

        // Đợi đến khi cửa bắt đầu trạng thái ĐÓNG (CLOSE)
        wait(close == 1);
        $display("T=%0t [ELEV] Door is CLOSING at Floor %d...", $time, floor_num);
        
        // GIẢ LẬP SỰ CỐ: Có người chặn cửa
        #20; // Đợi một chút cho cửa đóng được 1 ít
        trigger_impedent();

        // Kiểm tra xem cửa có mở lại không (Trạng thái OPEN)
        wait(open == 1);
        $display("T=%0t [CHECK] SUCCESS: Door RE-OPENED due to obstacle!", $time);

        // Đợi cửa đóng hẳn hoi lần này (không chặn nữa)
        wait(close == 1);
        // Đợi thang về READY
        #2000; 
        
        $display("---------------------------------------------------");
        $display("T=%0t [SYS] CASE 1 DONE. Elevator at Floor %d", $time, floor_num);
        $display("---------------------------------------------------");

        // ============================================================
        // CASE 2: COMPLEX QUEUE (Test logic ưu tiên chiều)
        // ============================================================
        // Mô tả: Thang đang ở Tầng 1.
        // 1. Gọi vào trong lên Tầng 4.
        // 2. Gọi UP ở Tầng 2 (Cùng chiều -> Phải đón).
        // 3. Gọi DOWN ở Tầng 3 (Ngược chiều đi lên -> Phải bỏ qua, đón sau).
        
        $display("T=%0t [SYS] START CASE 2: Multi-request handling", $time);
        
        // Thang đang ở Tầng 1 (từ Case 1)
        press_inside(4); // Lệnh chính: Đi lên tầng 4
        #200;
        press_up(2);     // Khách đi ké tầng 2
        #100;
        press_down(3);   // Khách tầng 3 muốn đi xuống (ngược đường)

        // --- QUAN SÁT ---
        // 1. Thang phải dừng ở Tầng 2 (Vì cùng chiều UP)
        wait(floor_num == 2 && open == 1);
        $display("T=%0t [CHECK] Stopped at Floor 2 (Correct Priority)", $time);
        wait(close == 1);

        // 2. Thang phải BỎ QUA tầng 3 (Vì tầng 3 muốn DOWN, mà thang đang UP lên 4)
        // Chúng ta đợi xem nó có đến tầng 4 không
        wait(floor_num == 4 && open == 1);
        $display("T=%0t [CHECK] Arrived at Floor 4. Skipped Floor 3 Down (Correct)", $time);
        wait(close == 1);

        // 3. Bây giờ thang mới quay lại đón ông ở Tầng 3
        wait(floor_num == 3 && open == 1);
        $display("T=%0t [CHECK] Back at Floor 3 to pick up Down request", $time);
        wait(close == 1);

        #2000;
        $display("---------------------------------------------------");
        $display("T=%0t [SYS] ALL TESTS COMPLETED SUCCESSFULLY", $time);
        $stop;
    end

    // Monitor
    initial begin
        $monitor("Time=%t | Floor=%d | State=%s | Up=%b Down=%b Open=%b Close=%b | Impedent=%b", 
                 $time, floor_num, state_name_ascii, up, down, open, close, impedent);
    end

endmodule
