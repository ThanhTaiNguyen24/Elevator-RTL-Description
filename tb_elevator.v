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


module tb_elevator;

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

    // Instantiate the Unit Under Test (UUT)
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

    // Clock Generation (50MHz -> T = 20ns)
    initial begin
        clk = 0;
        forever #10 clk = ~clk;
    end

    //================================================================
    // HIỂN THỊ TRẠNG THÁI DẠNG CHỮ (ASCII DECODE) - VERILOG STANDARD
    //================================================================
    // Tạo một thanh ghi 48-bit để chứa chuỗi ký tự (6 ký tự x 8 bit)
    reg [47:0] state_name_ascii; 

    // Truy cập tín hiệu nội bộ qua đường dẫn phân cấp (Hierarchical path)
    // Lưu ý: u_top.u_fsm.current_state phải đúng tên instance và biến trong code gốc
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

    //================================================================
    // TASKS (Hàm giả lập bấm nút)
    //================================================================
    task press_inside;
        input [2:0] floor;
        begin
            $display("T=%0t [USER] Pressed Inside Button Floor %0d", $time, floor);
            inside_req[floor] = 1;
            #40; // Giữ nút trong 2 chu kỳ clock
            inside_req[floor] = 0;
        end
    endtask

    task press_up;
        input [2:0] floor;
        begin
            $display("T=%0t [USER] Pressed UP Button at Floor %0d", $time, floor);
            up_req[floor] = 1;
            #40;
            up_req[floor] = 0;
        end
    endtask
    
    reg [31:0] travel_timer; // Bộ đếm thời gian di chuyển
    parameter SIM_TRAVEL_TIME = 10; // Giả lập thời gian đi giữa các tầng (20 chu kỳ clock)

    // ============================================================
    // MÔ PHỎNG CẢM BIẾN TẦNG (VIRTUAL SENSOR MODEL)
    // ============================================================
    // Logic: Khi động cơ chạy (up/down), bộ đếm bắt đầu chạy.
    // Khi đếm đủ thời gian, bật open_ready lên một lúc rồi tắt.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            travel_timer <= 0;
            open_ready <= 0;
        end 
        else if (up || down) begin
            // Nếu thang đang di chuyển, tăng bộ đếm
            if (travel_timer < SIM_TRAVEL_TIME + 5) 
                travel_timer <= travel_timer + 1;
            else 
                travel_timer <= 0; // Reset để đếm cho tầng tiếp theo

            // Tạo xung open_ready
            // Khi đi được SIM_TRAVEL_TIME thì bật cảm biến
            if (travel_timer >= SIM_TRAVEL_TIME && travel_timer < SIM_TRAVEL_TIME + 5)
                open_ready <= 1; // Giữ mức 1 trong 5 chu kỳ clock để hệ thống kịp nhận
            else
                open_ready <= 0;
        end 
        else begin
            // Nếu thang dừng, reset mọi thứ
            travel_timer <= 0;
            open_ready <= 0;
        end
    end

    //================================================================
    // KỊCH BẢN MÔ PHỎNG (MAIN SCENARIO)
    //================================================================
    initial begin
        // 1. Khởi tạo Inputs
        rst_n = 0;
        up_req = 0;
        down_req = 0;
        inside_req = 0;
        impedent = 0;

        // 2. Reset hệ thống
        #100;
        rst_n = 1;
        $display("T=%0t [SYS] Reset released.", $time);

        // 3. Kịch bản 1: Đang ở tầng 0, người trong thang bấm lên tầng 3
        #100;
        press_inside(3);

        // Đợi thang bắt đầu chạy lên
        wait(up == 1);
        $display("T=%0t [ELEV] Motor UP started...", $time);

        // 4. Kịch bản 2: Khi thang đang chạy qua tầng 1, có người ở tầng 2 bấm NÚT LÊN
        wait(floor_num == 1); // Đợi bộ đếm tầng nhảy sang 1
        #500; 
        press_up(2); 

        // 5. Quan sát hành vi
        // Đợi cửa mở (thang đến nơi)
        wait(open == 1);
        $display("T=%0t [ELEV] Door OPEN at Floor %d", $time, floor_num);
        
        // Đợi cửa đóng
        wait(close == 1);
        $display("T=%0t [ELEV] Door CLOSE at Floor %d", $time, floor_num);

        // Chạy thêm một lúc để xem thang có về trạng thái chờ không
        #2000; 
        
        $stop; // Dừng mô phỏng
    end

    // Monitor changes
    // %s dùng để in chuỗi ký tự từ reg [47:0]
    initial begin
        $monitor("Time=%t | Floor=%d | State=%s | Up=%b Down=%b Open=%b Close=%b | Req_Pending=%b", 
                 $time, floor_num, state_name_ascii, 
                 up, down, open, close, u_top.request_pending);
    end

endmodule
