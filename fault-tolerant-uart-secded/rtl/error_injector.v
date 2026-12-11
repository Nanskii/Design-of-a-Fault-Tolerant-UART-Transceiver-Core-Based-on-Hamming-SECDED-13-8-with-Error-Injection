`timescale 1ns / 1ps

module error_injector (
    input  wire [12:0] codeword_in,
    input  wire [1:0]  err_mode,     // 00: Normal, 01: 1-bit error, 10: 2-bit error
    input  wire [3:0]  err_bit_pos,  // Posisi bit utama yang dibalik (0..12)
    output reg  [12:0] codeword_out
);
    wire [3:0] pos1;
    wire [3:0] pos2;
    reg  [12:0] err_mask;

    // Pastikan indeks selalu berada dalam rentang 0..12
    assign pos1 = (err_bit_pos > 4'd12) ? 4'd12 : err_bit_pos;
    assign pos2 = (pos1 == 4'd12) ? 4'd0 : (pos1 + 4'd1);

    always @(*) begin
        err_mask = 13'd0;
        case (err_mode)
            2'b00: begin
                // Mode Normal: tanpa gangguan
                err_mask = 13'd0;
            end
            2'b01: begin
                // Mode Single-Bit Error: balik 1 bit pada pos1
                err_mask[pos1] = 1'b1;
            end
            2'b10: begin
                // Mode Double-Bit Error: balik 2 bit (pos1 dan pos2)
                err_mask[pos1] = 1'b1;
                err_mask[pos2] = 1'b1;
            end
            default: begin
                err_mask = 13'd0;
            end
        endcase
        codeword_out = codeword_in ^ err_mask;
    end
endmodule
