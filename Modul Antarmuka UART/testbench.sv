// ============================================================================
// Module 1: UART Receiver (8N1) - Converts serial input into 8-bit parallel data
// ============================================================================
module uart_rx #(
    parameter CLK_FREQ  = 50_000_000,
    parameter BAUD_RATE = 115_200
)(
    input  logic       clk,
    input  logic       rst_n,
    input  logic       rx_serial,
    output logic [7:0] rx_data,
    output logic       rx_valid
);
    localparam integer CLKS_PER_BIT = CLK_FREQ / BAUD_RATE;
    localparam integer CNT_WIDTH    = $clog2(CLKS_PER_BIT + 1);
    localparam [CNT_WIDTH-1:0] HALF_BIT_CNT = (CLKS_PER_BIT - 1) / 2;
    localparam [CNT_WIDTH-1:0] FULL_BIT_CNT = CLKS_PER_BIT - 1;

    // 4-state enum FSM per project rubric requirements
    typedef enum logic [1:0] {
        RX_IDLE  = 2'b00,
        RX_START = 2'b01,
        RX_DATA  = 2'b10,
        RX_STOP  = 2'b11
    } rx_state_t;

    rx_state_t state, next_state;

    // 2-FF synchronizer to prevent metastability on asynchronous serial input
    logic rx_sync1, rx_sync2;

    logic [CNT_WIDTH-1:0] clk_cnt, clk_cnt_next;
    logic [2:0]           bit_idx, bit_idx_next;
    logic [7:0]           rx_shift, rx_shift_next;
    logic                 rx_valid_next;

    // Sequential state and register updates
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_sync1 <= 1'b1;
            rx_sync2 <= 1'b1;
            state    <= RX_IDLE;
            clk_cnt  <= {CNT_WIDTH{1'b0}};
            bit_idx  <= 3'd0;
            rx_shift <= 8'h00;
            rx_valid <= 1'b0;
        end else begin
            rx_sync1 <= rx_serial;
            rx_sync2 <= rx_sync1;
            state    <= next_state;
            clk_cnt  <= clk_cnt_next;
            bit_idx  <= bit_idx_next;
            rx_shift <= rx_shift_next;
            rx_valid <= rx_valid_next;
        end
    end

    // Combinational FSM and datapath logic
    always_comb begin
        next_state    = state;
        clk_cnt_next  = clk_cnt;
        bit_idx_next  = bit_idx;
        rx_shift_next = rx_shift;
        rx_valid_next = 1'b0;

        case (state)
            RX_IDLE: begin
                clk_cnt_next = {CNT_WIDTH{1'b0}};
                bit_idx_next = 3'd0;
                if (rx_sync2 == 1'b0) begin
                    next_state = RX_START;
                end
            end

            RX_START: begin
                // Sample at the midpoint of the start bit to filter out glitches
                if (clk_cnt == HALF_BIT_CNT) begin
                    if (rx_sync2 == 1'b0) begin
                        clk_cnt_next = {CNT_WIDTH{1'b0}};
                        next_state   = RX_DATA;
                    end else begin
                        next_state   = RX_IDLE; // False start bit detected
                    end
                end else begin
                    clk_cnt_next = clk_cnt + 1'b1;
                end
            end

            RX_DATA: begin
                if (clk_cnt == FULL_BIT_CNT) begin
                    clk_cnt_next           = {CNT_WIDTH{1'b0}};
                    rx_shift_next[bit_idx] = rx_sync2; // Sample LSB-first
                    if (bit_idx == 3'd7) begin
                        bit_idx_next = 3'd0;
                        next_state   = RX_STOP;
                    end else begin
                        bit_idx_next = bit_idx + 1'b1;
                    end
                end else begin
                    clk_cnt_next = clk_cnt + 1'b1;
                end
            end

            RX_STOP: begin
                if (clk_cnt == FULL_BIT_CNT) begin
                    clk_cnt_next = {CNT_WIDTH{1'b0}};
                    next_state   = RX_IDLE;
                    if (rx_sync2 == 1'b1) begin
                        rx_valid_next = 1'b1; // Pulse valid for 1 clock cycle
                    end
                end else begin
                    clk_cnt_next = clk_cnt + 1'b1;
                end
            end

            default: next_state = RX_IDLE;
        endcase
    end

    assign rx_data = rx_shift;

endmodule


// ============================================================================
// Module 2: UART Transmitter (8N1) - Converts 8-bit parallel data to serial
// ============================================================================
module uart_tx #(
    parameter CLK_FREQ  = 50_000_000,
    parameter BAUD_RATE = 115_200
)(
    input  logic       clk,
    input  logic       rst_n,
    input  logic [7:0] tx_data,
    input  logic       tx_start,
    output logic       tx_serial,
    output logic       tx_busy
);
    localparam integer CLKS_PER_BIT = CLK_FREQ / BAUD_RATE;
    localparam integer CNT_WIDTH    = $clog2(CLKS_PER_BIT + 1);
    localparam [CNT_WIDTH-1:0] FULL_BIT_CNT = CLKS_PER_BIT - 1;

    typedef enum logic [1:0] {
        TX_IDLE  = 2'b00,
        TX_START = 2'b01,
        TX_DATA  = 2'b10,
        TX_STOP  = 2'b11
    } tx_state_t;

    tx_state_t state, next_state;

    logic [CNT_WIDTH-1:0] clk_cnt, clk_cnt_next;
    logic [2:0]           bit_idx, bit_idx_next;
    logic [7:0]           tx_shift, tx_shift_next;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state    <= TX_IDLE;
            clk_cnt  <= {CNT_WIDTH{1'b0}};
            bit_idx  <= 3'd0;
            tx_shift <= 8'h00;
        end else begin
            state    <= next_state;
            clk_cnt  <= clk_cnt_next;
            bit_idx  <= bit_idx_next;
            tx_shift <= tx_shift_next;
        end
    end

    always_comb begin
        next_state    = state;
        clk_cnt_next  = clk_cnt;
        bit_idx_next  = bit_idx;
        tx_shift_next = tx_shift;
        tx_serial     = 1'b1;
        tx_busy       = 1'b0;

        case (state)
            TX_IDLE: begin
                tx_serial    = 1'b1;
                tx_busy      = 1'b0;
                clk_cnt_next = {CNT_WIDTH{1'b0}};
                bit_idx_next = 3'd0;
                if (tx_start) begin
                    tx_shift_next = tx_data;
                    next_state    = TX_START;
                end
            end

            TX_START: begin
                tx_serial = 1'b0; // Drive start bit (LOW)
                tx_busy   = 1'b1;
                if (clk_cnt == FULL_BIT_CNT) begin
                    clk_cnt_next = {CNT_WIDTH{1'b0}};
                    next_state   = TX_DATA;
                end else begin
                    clk_cnt_next = clk_cnt + 1'b1;
                end
            end

            TX_DATA: begin
                tx_serial = tx_shift[bit_idx]; // Transmit LSB-first
                tx_busy   = 1'b1;
                if (clk_cnt == FULL_BIT_CNT) begin
                    clk_cnt_next = {CNT_WIDTH{1'b0}};
                    if (bit_idx == 3'd7) begin
                        bit_idx_next = 3'd0;
                        next_state   = TX_STOP;
                    end else begin
                        bit_idx_next = bit_idx + 1'b1;
                    end
                end else begin
                    clk_cnt_next = clk_cnt + 1'b1;
                end
            end

            TX_STOP: begin
                tx_serial = 1'b1; // Drive stop bit (HIGH)
                tx_busy   = 1'b1;
                if (clk_cnt == FULL_BIT_CNT) begin
                    clk_cnt_next = {CNT_WIDTH{1'b0}};
                    next_state   = TX_IDLE;
                end else begin
                    clk_cnt_next = clk_cnt + 1'b1;
                end
            end

            default: next_state = TX_IDLE;
        endcase
    end

endmodule


// ============================================================================
// Module 3: Non-ECC Baseline Core (uart_bypass_core)
// Reference design used to compare area and timing against Hamming SECDED
// ============================================================================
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

    // Direct loopback from RX to TX without ECC encoding/decoding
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