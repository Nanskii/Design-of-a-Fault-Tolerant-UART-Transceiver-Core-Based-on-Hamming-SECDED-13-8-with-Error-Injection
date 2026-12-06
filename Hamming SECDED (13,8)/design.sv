`timescale 1ns / 1ps

// =========================================================
// MODUL 1: HAMMING SECDED (13,8) ENCODER
// =========================================================
module secded_encoder (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        en,
    input  wire [7:0]  data_in,
    output reg  [12:0] codeword_out
);
    wire p1, p2, p4, p8, p_all;
    wire [12:1] hamming_word;

    // Hitung bit parity Hamming (Even Parity)
    assign p1 = data_in[0] ^ data_in[1] ^ data_in[3] ^ data_in[4] ^ data_in[6];
    assign p2 = data_in[0] ^ data_in[2] ^ data_in[3] ^ data_in[5] ^ data_in[6];
    assign p4 = data_in[1] ^ data_in[2] ^ data_in[3] ^ data_in[7];
    assign p8 = data_in[4] ^ data_in[5] ^ data_in[6] ^ data_in[7];

    // Susun posisi bit 1 sampai 12
    assign hamming_word[1]  = p1;
    assign hamming_word[2]  = p2;
    assign hamming_word[3]  = data_in[0];
    assign hamming_word[4]  = p4;
    assign hamming_word[5]  = data_in[1];
    assign hamming_word[6]  = data_in[2];
    assign hamming_word[7]  = data_in[3];
    assign hamming_word[8]  = p8;
    assign hamming_word[9]  = data_in[4];
    assign hamming_word[10] = data_in[5];
    assign hamming_word[11] = data_in[6];
    assign hamming_word[12] = data_in[7];

    // Overall parity (XOR seluruh bit 1..12)
    assign p_all = ^hamming_word;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            codeword_out <= 13'd0;
        else if (en)
            codeword_out <= {hamming_word, p_all};
    end
endmodule

// =========================================================
// MODUL 2: HAMMING SECDED (13,8) DECODER & CORRECTOR
// =========================================================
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