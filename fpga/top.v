`timescale 1ns / 1ps

// Top-Level Wrapper untuk Papan Virtual DESim maupun Papan FPGA Fisik
module top (
    input  wire        CLOCK_50,
    input  wire [3:0]  KEY,        // KEY[0] = Reset (Active Low), KEY[1] = Kirim byte uji internal
    input  wire [9:0]  SW,         // SW[1:0] = err_mode, SW[5:2] = err_bit_pos, SW[9] = Mode demo internal
    input  wire        UART_RXD,   // Jalur serial RX eksternal
    output wire        UART_TXD,   // Jalur serial TX eksternal
    output wire [9:0]  LEDR        // LEDR[7:0] = data_out, LEDR[8] = sec_fixed, LEDR[9] = ded_error
);
    wire       rst_n;
    wire [1:0] err_mode;
    wire [3:0] err_bit_pos;
    wire [7:0] decoded_data;
    wire       sec_fixed;
    wire       ded_error;

    // Pembangkit paket uji internal saat tombol KEY[1] ditekan (memudahkan demo di DESim tanpa kabel serial luar)
    reg        key1_d1, key1_d2;
    wire       send_pulse;
    wire       demo_tx_serial;
    wire       selected_rx;

    assign rst_n       = KEY[0];
    assign err_mode    = SW[1:0];
    assign err_bit_pos = SW[5:2];

    always @(posedge CLOCK_50 or negedge rst_n) begin
        if (!rst_n) begin
            key1_d1 <= 1'b1;
            key1_d2 <= 1'b1;
        end else begin
            key1_d1 <= KEY[1];
            key1_d2 <= key1_d1;
        end
    end

    // Deteksi tepi turun KEY[1] (tombol ditekan)
    assign send_pulse = (key1_d2 == 1'b1 && key1_d1 == 1'b0);

    uart_tx #(
        .CLKS_PER_BIT(434) // 50 MHz / 115200 baud
    ) u_demo_sender (
        .clk       (CLOCK_50),
        .rst_n     (rst_n),
        .tx_start  (send_pulse),
        .tx_data   (8'h41), // Mengirim karakter 'A' (0100_0001)
        .tx_serial (demo_tx_serial),
        .tx_busy   (),
        .tx_done   ()
    );

    // Jika SW[9] = 1, gunakan pengirim demo internal (KEY[1]); jika 0, gunakan pin UART_RXD fisik
    assign selected_rx = SW[9] ? demo_tx_serial : UART_RXD;

    uart_secded_core #(
        .CLK_FREQ  (50_000_000),
        .BAUD_RATE (115200)
    ) u_core (
        .clk         (CLOCK_50),
        .rst_n       (rst_n),
        .rx_serial   (selected_rx),
        .tx_serial   (UART_TXD),
        .err_mode    (err_mode),
        .err_bit_pos (err_bit_pos),
        .data_out    (decoded_data),
        .sec_fixed   (sec_fixed),
        .ded_error   (ded_error)
    );

    assign LEDR[7:0] = decoded_data;
    assign LEDR[8]   = sec_fixed;
    assign LEDR[9]   = ded_error;
endmodule
