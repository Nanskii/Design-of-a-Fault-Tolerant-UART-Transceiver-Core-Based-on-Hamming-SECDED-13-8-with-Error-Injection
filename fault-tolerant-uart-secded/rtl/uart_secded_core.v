`timescale 1ns / 1ps

module uart_secded_core #(
    parameter CLK_FREQ  = 50_000_000,
    parameter BAUD_RATE = 115200
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       rx_serial,
    output wire       tx_serial,
    input  wire [1:0] err_mode,
    input  wire [3:0] err_bit_pos,
    output wire [7:0] data_out,
    output wire       sec_fixed,
    output wire       ded_error
);
    localparam integer CLKS_PER_BIT = CLK_FREQ / BAUD_RATE;

    wire [7:0]  rx_data;
    wire        rx_done;
    wire [12:0] encoded_cw;
    wire [12:0] corrupted_cw;
    wire        tx_busy;
    wire        tx_done;

    reg enc_done;
    reg dec_done;

    // Pipeline enable pulse: rx_done -> enc_done -> dec_done (tx_start)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            enc_done <= 1'b0;
            dec_done <= 1'b0;
        end else begin
            enc_done <= rx_done;
            dec_done <= enc_done;
        end
    end

    // 1. Penerima Serial UART
    uart_rx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) u_rx (
        .clk       (clk),
        .rst_n     (rst_n),
        .rx_serial (rx_serial),
        .rx_data   (rx_data),
        .rx_done   (rx_done)
    );

    // 2. Encoder Hamming SECDED (13,8)
    secded_encoder u_enc (
        .clk          (clk),
        .rst_n        (rst_n),
        .en           (rx_done),
        .data_in      (rx_data),
        .codeword_out (encoded_cw)
    );

    // 3. Error Injector (0 / 1 / 2 bit-flip)
    error_injector u_inj (
        .codeword_in  (encoded_cw),
        .err_mode     (err_mode),
        .err_bit_pos  (err_bit_pos),
        .codeword_out (corrupted_cw)
    );

    // 4. Decoder & Corrector Hamming SECDED (13,8)
    secded_decoder u_dec (
        .clk         (clk),
        .rst_n       (rst_n),
        .en          (enc_done),
        .codeword_in (corrupted_cw),
        .data_out    (data_out),
        .sec_fixed   (sec_fixed),
        .ded_error   (ded_error)
    );

    // 5. Pengirim Serial UART
    uart_tx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) u_tx (
        .clk       (clk),
        .rst_n     (rst_n),
        .tx_start  (dec_done),
        .tx_data   (data_out),
        .tx_serial (tx_serial),
        .tx_busy   (tx_busy),
        .tx_done   (tx_done)
    );
endmodule
