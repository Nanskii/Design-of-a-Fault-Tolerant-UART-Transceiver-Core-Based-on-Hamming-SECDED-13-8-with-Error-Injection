`timescale 1ns / 1ps

module uart_bypass_core #(
    parameter CLK_FREQ  = 50_000_000,
    parameter BAUD_RATE = 115200
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       rx_serial,
    output wire       tx_serial,
    output wire [7:0] data_out
);
    localparam integer CLKS_PER_BIT = CLK_FREQ / BAUD_RATE;

    wire [7:0] rx_data;
    wire       rx_done;
    wire       tx_busy;
    wire       tx_done;

    assign data_out = rx_data;

    uart_rx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) u_rx (
        .clk       (clk),
        .rst_n     (rst_n),
        .rx_serial (rx_serial),
        .rx_data   (rx_data),
        .rx_done   (rx_done)
    );

    uart_tx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) u_tx (
        .clk       (clk),
        .rst_n     (rst_n),
        .tx_start  (rx_done),
        .tx_data   (rx_data),
        .tx_serial (tx_serial),
        .tx_busy   (tx_busy),
        .tx_done   (tx_done)
    );
endmodule
