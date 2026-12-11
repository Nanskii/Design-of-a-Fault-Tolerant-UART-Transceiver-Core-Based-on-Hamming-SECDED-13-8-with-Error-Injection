`timescale 1ns / 1ps

module tb_uart_secded_core;
    localparam CLK_FREQ     = 1_600_000;
    localparam BAUD_RATE    = 100_000; // CLKS_PER_BIT = 16 agar simulasi cepat
    localparam CLKS_PER_BIT = CLK_FREQ / BAUD_RATE;

    reg        clk;
    reg        rst_n;
    reg  [1:0] err_mode;
    reg  [3:0] err_bit_pos;

    // Driver UART pengirim eksternal (simulasi PC)
    reg        pc_tx_start;
    reg  [7:0] pc_tx_data;
    wire       pc_to_core_serial;
    wire       pc_tx_busy;
    wire       pc_tx_done;

    // Output dari Core
    wire       core_to_pc_serial;
    wire [7:0] core_data_out;
    wire       sec_fixed;
    wire       ded_error;

    // Penerima UART eksternal (simulasi PC menerima balasan)
    wire [7:0] pc_rx_data;
    wire       pc_rx_done;

    integer pass_count = 0;
    integer fail_count = 0;

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_pc_tx (
        .clk       (clk),
        .rst_n     (rst_n),
        .tx_start  (pc_tx_start),
        .tx_data   (pc_tx_data),
        .tx_serial (pc_to_core_serial),
        .tx_busy   (pc_tx_busy),
        .tx_done   (pc_tx_done)
    );

    uart_secded_core #(
        .CLK_FREQ  (CLK_FREQ),
        .BAUD_RATE (BAUD_RATE)
    ) u_core (
        .clk         (clk),
        .rst_n       (rst_n),
        .rx_serial   (pc_to_core_serial),
        .tx_serial   (core_to_pc_serial),
        .err_mode    (err_mode),
        .err_bit_pos (err_bit_pos),
        .data_out    (core_data_out),
        .sec_fixed   (sec_fixed),
        .ded_error   (ded_error)
    );

    uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_pc_rx (
        .clk       (clk),
        .rst_n     (rst_n),
        .rx_serial (core_to_pc_serial),
        .rx_data   (pc_rx_data),
        .rx_done   (pc_rx_done)
    );

    always #5 clk = ~clk;

    task run_transaction;
        input [7:0] char_in;
        input [1:0] mode;
        input [3:0] bit_pos;
        begin
            err_mode    = mode;
            err_bit_pos = bit_pos;
            @(posedge clk);
            pc_tx_data  <= char_in;
            pc_tx_start <= 1'b1;
            @(posedge clk);
            pc_tx_start <= 1'b0;

            @(posedge pc_rx_done);
            #20;
            if (mode == 2'b00) begin
                if (pc_rx_data === char_in && sec_fixed === 1'b0 && ded_error === 1'b0) begin
                    $display("[PASS] Integrasi Normal | Sent: %h | Recv: %h | SEC:%b DED:%b", char_in, pc_rx_data, sec_fixed, ded_error);
                    pass_count = pass_count + 1;
                end else begin
                    $display("[FAIL] Integrasi Normal | Sent: %h | Recv: %h", char_in, pc_rx_data);
                    fail_count = fail_count + 1;
                end
            end else if (mode == 2'b01) begin
                if (pc_rx_data === char_in && sec_fixed === 1'b1 && ded_error === 1'b0) begin
                    $display("[PASS] Integrasi 1-Bit Error (Bit %0d) | Sent: %h | Recv: %h (Fixed!) | SEC:%b DED:%b", bit_pos, char_in, pc_rx_data, sec_fixed, ded_error);
                    pass_count = pass_count + 1;
                end else begin
                    $display("[FAIL] Integrasi 1-Bit Error | Sent: %h | Recv: %h | SEC:%b DED:%b", char_in, pc_rx_data, sec_fixed, ded_error);
                    fail_count = fail_count + 1;
                end
            end else if (mode == 2'b10) begin
                if (sec_fixed === 1'b0 && ded_error === 1'b1) begin
                    $display("[PASS] Integrasi 2-Bit Error | Terdeteksi DED:%b | SEC:%b", ded_error, sec_fixed);
                    pass_count = pass_count + 1;
                end else begin
                    $display("[FAIL] Integrasi 2-Bit Error | DED:%b", ded_error);
                    fail_count = fail_count + 1;
                end
            end
            #(CLKS_PER_BIT * 20);
        end
    endtask

    initial begin
        $dumpfile("tb_uart_secded_core.vcd");
        $dumpvars(0, tb_uart_secded_core);

        clk         = 0;
        rst_n       = 0;
        err_mode    = 2'b00;
        err_bit_pos = 4'd0;
        pc_tx_start = 0;
        pc_tx_data  = 8'h00;

        #30 rst_n = 1;
        #20;

        $display("=== MULAI SIMULASI INTEGRASI PENUH UART + SECDED + ERROR INJECTOR ===");
        run_transaction(8'h4B, 2'b00, 4'd0); // 'K' Normal
        run_transaction(8'h49, 2'b01, 4'd5); // 'I' 1-bit error pada bit ke-5 -> terkoreksi!
        run_transaction(8'h4E, 2'b10, 4'd2); // 'N' 2-bit error -> DED menyala!
        $display("=== HASIL AKHIR INTEGRASI: %0d PASS, %0d FAIL ===", pass_count, fail_count);
        $finish;
    end
endmodule
