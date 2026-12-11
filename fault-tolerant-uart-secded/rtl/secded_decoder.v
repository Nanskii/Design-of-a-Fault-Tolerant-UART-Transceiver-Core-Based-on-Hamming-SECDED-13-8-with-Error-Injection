`timescale 1ns / 1ps

module secded_decoder (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        en,
    input  wire [12:0] codeword_in,
    output reg  [7:0]  data_out,
    output reg         sec_fixed,  // 1 = 1-bit error diperbaiki
    output reg         ded_error   // 1 = 2-bit error terdeteksi (tidak bisa diperbaiki)
);
    wire s1, s2, s4, s8, s_all;
    wire [3:0] syndrome;
    reg  [12:0] corrected_cw;

    // Hitung ulang syndrome
    assign s1    = codeword_in[1] ^ codeword_in[3] ^ codeword_in[5] ^ codeword_in[7] ^ codeword_in[9] ^ codeword_in[11];
    assign s2    = codeword_in[2] ^ codeword_in[3] ^ codeword_in[6] ^ codeword_in[7] ^ codeword_in[10] ^ codeword_in[11];
    assign s4    = codeword_in[4] ^ codeword_in[5] ^ codeword_in[6] ^ codeword_in[7] ^ codeword_in[12];
    assign s8    = codeword_in[8] ^ codeword_in[9] ^ codeword_in[10] ^ codeword_in[11] ^ codeword_in[12];
    assign s_all = ^codeword_in;

    assign syndrome = {s8, s4, s2, s1};

    // Logika koreksi kombinasi
    always @(*) begin
        corrected_cw = codeword_in;
        if (s_all == 1'b1 && syndrome >= 4'd1 && syndrome <= 4'd12) begin
            corrected_cw[syndrome] = ~codeword_in[syndrome];
        end
    end

    // Register output & status flag
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            data_out  <= 8'd0;
            sec_fixed <= 1'b0;
            ded_error <= 1'b0;
        end else if (en) begin
            data_out <= {corrected_cw[12], corrected_cw[11], corrected_cw[10], corrected_cw[9],
                         corrected_cw[7],  corrected_cw[6],  corrected_cw[5],  corrected_cw[3]};

            if (s_all == 1'b0 && syndrome == 4'd0) begin
                // Kondisi normal (0 error)
                sec_fixed <= 1'b0;
                ded_error <= 1'b0;
            end else if (s_all == 1'b1) begin
                // 1-bit error diperbaiki (baik bit 1..12 maupun bit parity 0)
                sec_fixed <= 1'b1;
                ded_error <= 1'b0;
            end else begin
                // s_all == 0 tetapi syndrome != 0 -> Terjadi 2-bit error!
                sec_fixed <= 1'b0;
                ded_error <= 1'b1;
            end
        end
    end
endmodule
