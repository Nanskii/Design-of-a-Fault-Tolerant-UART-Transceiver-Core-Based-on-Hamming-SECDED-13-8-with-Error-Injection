`timescale 1ns / 1ps

module tb_uart;
    localparam CLKS_PER_BIT = 16; // Diperkecil agar simulasi cepat

    reg        clk;
    reg        rst_n;
    reg        tx_start;
    reg  [7:0] tx_data;
    wire       serial_line;
    wire       tx_busy;
    wire       tx_done;
    wire [7:0] rx_data;
    wire       rx_done;

    integer pass_count = 0;
    integer fail_count = 0;

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (
        .clk       (clk),
        .rst_n     (rst_n),
        .tx_start  (tx_start),
        .tx_data   (tx_data),
        .tx_serial (serial_line),
        .tx_busy   (tx_busy),
        .tx_done   (tx_done)
    );

    uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx (
        .clk       (clk),
        .rst_n     (rst_n),
        .rx_serial (serial_line),
        .rx_data   (rx_data),
        .rx_done   (rx_done)
    );

    always #5 clk = ~clk;

    task send_and_check;
        input [7:0] test_byte;
        begin
            @(posedge clk);
            tx_data  <= test_byte;
            tx_start <= 1'b1;
            @(posedge clk);
            tx_start <= 1'b0;

            @(posedge rx_done);
            #10;
            if (rx_data === test_byte) begin
                $display("[PASS] UART Loopback | Sent: 0x%h | Received: 0x%h", test_byte, rx_data);
                pass_count = pass_count + 1;
            end else begin
                $display("[FAIL] UART Loopback | Sent: 0x%h | Received: 0x%h", test_byte, rx_data);
                fail_count = fail_count + 1;
            end
            #(CLKS_PER_BIT * 20);
        end
    endtask

    initial begin
        $dumpfile("tb_uart.vcd");
        $dumpvars(0, tb_uart);

        clk      = 0;
        rst_n    = 0;
        tx_start = 0;
        tx_data  = 8'h00;

        #30 rst_n = 1;
        #20;

        $display("=== MULAI UNIT TEST UART RX/TX ===");
        send_and_check(8'h41); // 'A'
        send_and_check(8'h55); // 0101_0101
        send_and_check(8'hAA); // 1010_1010
        send_and_check(8'hFF); // 1111_1111
        $display("=== HASIL AKHIR UART: %0d PASS, %0d FAIL ===", pass_count, fail_count);
        $finish;
    end
endmodule
