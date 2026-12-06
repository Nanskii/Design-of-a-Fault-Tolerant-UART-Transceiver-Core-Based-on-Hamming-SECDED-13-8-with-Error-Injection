`timescale 1ns / 1ps

module tb_uart_bypass;

    // Scaled baud rate for fast simulation (10 clock cycles per bit)
    localparam integer CLK_FREQ   = 50_000_000;
    localparam integer BAUD_RATE  = 5_000_000;
    localparam real    CLK_PERIOD = 20.0; // 50 MHz = 20 ns
    localparam real    BIT_PERIOD = CLK_PERIOD * (CLK_FREQ / BAUD_RATE); // 200 ns

    logic       clk;
    logic       rst_n;
    logic       uart_rx;
    logic       uart_tx;
    logic [7:0] data_out;
    logic       rx_valid;
    logic       tx_busy;

    integer pass_count = 0;
    integer fail_count = 0;

    // Instantiate DUT (Design Under Test)
    uart_bypass_core #(
        .CLK_FREQ (CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) dut (
        .clk     (clk),
        .rst_n   (rst_n),
        .uart_rx (uart_rx),
        .uart_tx (uart_tx),
        .data_out(data_out),
        .rx_valid(rx_valid),
        .tx_busy (tx_busy)
    );

    // 50 MHz Clock Generator
    initial clk = 1'b0;
    always #(CLK_PERIOD / 2.0) clk = ~clk;

    // Task: Transmit one 8N1 serial frame onto uart_rx
    task automatic send_serial_byte(input logic [7:0] data);
        integer i;
        begin
            // 1. Start bit (LOW)
            uart_rx = 1'b0;
            #(BIT_PERIOD);

            // 2. 8 Data bits (LSB first)
            for (i = 0; i < 8; i = i + 1) begin
                uart_rx = data[i];
                #(BIT_PERIOD);
            end

            // 3. Stop bit (HIGH)
            uart_rx = 1'b1;
            #(BIT_PERIOD);
        end
    endtask

    // Task: Capture one serial frame from uart_tx and verify against golden reference
    task automatic check_serial_output(input logic [7:0] expected_data);
        logic [7:0] captured_byte;
        integer i;
        begin
            // Wait for falling edge of start bit on uart_tx
            @(negedge uart_tx);

            // Advance to center of start bit
            #(BIT_PERIOD / 2.0);
            if (uart_tx !== 1'b0) begin
                $display("[FAIL] Invalid start bit on uart_tx at time %0t", $time);
                fail_count = fail_count + 1;
            end

            // Sample all 8 data bits at their midpoints
            for (i = 0; i < 8; i = i + 1) begin
                #(BIT_PERIOD);
                captured_byte[i] = uart_tx;
            end

            // Verify stop bit
            #(BIT_PERIOD);
            if (uart_tx !== 1'b1) begin
                $display("[FAIL] Invalid stop bit on uart_tx at time %0t", $time);
                fail_count = fail_count + 1;
            end

            // Compare captured serial and parallel outputs against golden data
            if (captured_byte === expected_data && data_out === expected_data) begin
                $display("[PASS] Sent: 0x%02h | Received Serial: 0x%02h | Parallel Out: 0x%02h",
                         expected_data, captured_byte, data_out);
                pass_count = pass_count + 1;
            end else begin
                $display("[FAIL] Sent: 0x%02h | Received Serial: 0x%02h | Parallel Out: 0x%02h",
                         expected_data, captured_byte, data_out);
                fail_count = fail_count + 1;
            end
        end
    endtask

    // Task: Run stimulus and checker concurrently
    task automatic run_test_vector(input logic [7:0] test_byte);
        begin
            fork
                send_serial_byte(test_byte);
                check_serial_output(test_byte);
            join
            #(BIT_PERIOD * 2); // Inter-frame gap
        end
    endtask

    // Main Test Sequence
    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_uart_bypass);

        // Initialize and assert active-low reset
        rst_n   = 1'b0;
        uart_rx = 1'b1; // UART idle line state is HIGH
        #(CLK_PERIOD * 5);
        rst_n   = 1'b1;
        #(CLK_PERIOD * 5);

        $display("==========================================================");
        $display("STARTING SELF-CHECKING UART INTERFACE SIMULATION");
        $display("==========================================================");

        // Test 1: Short noise glitch on RX line (must be rejected in RX_START)
        uart_rx = 1'b0;
        #(BIT_PERIOD * 0.2);
        uart_rx = 1'b1;
        #(BIT_PERIOD * 2);

        // Test 2: Standard ASCII and corner-case bit patterns
        run_test_vector(8'h41); // ASCII 'A' (0100_0001)
        run_test_vector(8'h55); // Alternating 0101_0101
        run_test_vector(8'hAA); // Alternating 1010_1010
        run_test_vector(8'h00); // All zeros
        run_test_vector(8'hFF); // All ones
        run_test_vector(8'h3C); // ASCII '<' (0011_1100)

        $display("==========================================================");
        $display("FINAL SUMMARY: PASS = %0d | FAIL = %0d", pass_count, fail_count);
        if (fail_count == 0)
            $display("VERIFICATION STATUS: ALL TESTS PASSED!");
        else
            $display("VERIFICATION STATUS: SOME TESTS FAILED!");
        $display("==========================================================");

        $finish;
    end

endmodule