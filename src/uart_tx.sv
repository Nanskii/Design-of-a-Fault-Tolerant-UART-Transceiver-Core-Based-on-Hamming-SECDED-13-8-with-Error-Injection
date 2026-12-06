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
                tx_serial = 1'b0;
                tx_busy   = 1'b1;
                if (clk_cnt == FULL_BIT_CNT) begin
                    clk_cnt_next = {CNT_WIDTH{1'b0}};
                    next_state   = TX_DATA;
                end else begin
                    clk_cnt_next = clk_cnt + 1'b1;
                end
            end

            TX_DATA: begin
                tx_serial = tx_shift[bit_idx];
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
                tx_serial = 1'b1;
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
