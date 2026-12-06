module uart_bypass_core #(
    parameter CLK_FREQ  = 50_000_000,
    parameter BAUD_RATE = 115_200
)(
    input  logic       clk,
    input  logic       rst_n,
    input  logic       uart_rx,
    output logic       uart_tx,
    output logic [7:0] data_out,
    output logic       rx_valid,
    output logic       tx_busy
);
    logic [7:0] rx_byte;
    logic       rx_done;

    uart_rx #(
        .CLK_FREQ (CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) u_rx (
        .clk      (clk),
        .rst_n    (rst_n),
        .rx_serial(uart_rx),
        .rx_data  (rx_byte),
        .rx_valid (rx_done)
    );

    uart_tx #(
        .CLK_FREQ (CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) u_tx (
        .clk      (clk),
        .rst_n    (rst_n),
        .tx_data  (rx_byte),
        .tx_start (rx_done),
        .tx_serial(uart_tx),
        .tx_busy  (tx_busy)
    );

    assign data_out = rx_byte;
    assign rx_valid = rx_done;

endmodule
