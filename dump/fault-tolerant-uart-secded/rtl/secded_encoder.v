`timescale 1ns / 1ps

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
