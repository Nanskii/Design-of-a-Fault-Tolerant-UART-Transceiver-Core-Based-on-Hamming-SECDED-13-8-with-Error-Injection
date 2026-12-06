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

    typedef enum logic [1:0] {
        RX_IDLE  = 2'b00,
        RX_START = 2'b01,
        RX_DATA  = 2'b10,
        RX_STOP  = 2'b11
    } rx_state_t;

    rx_state_t state, next_state;

    logic rx_sync1, rx_sync2;
    logic [CNT_WIDTH-1:0] clk_cnt, clk_cnt_next;
    logic [2:0]           bit_idx, bit_idx_next;
    logic [7:0]           rx_shift, rx_shift_next;
    logic                 rx_valid_next;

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
                if (clk_cnt == HALF_BIT_CNT) begin
                    if (rx_sync2 == 1'b0) begin
                        clk_cnt_next = {CNT_WIDTH{1'b0}};
                        next_state   = RX_DATA;
                    end else begin
                        next_state   = RX_IDLE;
                    end
                end else begin
                    clk_cnt_next = clk_cnt + 1'b1;
                end
            end

            RX_DATA: begin
                if (clk_cnt == FULL_BIT_CNT) begin
                    clk_cnt_next           = {CNT_WIDTH{1'b0}};
                    rx_shift_next[bit_idx] = rx_sync2;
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
                        rx_valid_next = 1'b1;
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
