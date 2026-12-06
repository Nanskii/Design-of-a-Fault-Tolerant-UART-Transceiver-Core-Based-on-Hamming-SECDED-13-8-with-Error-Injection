// ============================================================================
// Project : UART Transceiver with Hamming SECDED (13,8)
// Module  : error_injector
// File    : error_injector.v
// Author  : Eman - Error Injection Module
// HDL     : Verilog-2001
//
// Function:
//   Injects controlled errors into a 13-bit SECDED codeword.
//
// err_mode:
//   2'b00 : normal mode       -> 0 bit flipped
//   2'b01 : single-bit error  -> bit err_bit_pos is flipped
//   2'b10 : double-bit error  -> err_bit_pos and the NEXT bit are flipped
//   2'b11 : reserved          -> behaves as normal mode
//
// Bit indexing:
//   err_bit_pos = 0 refers to codeword_in[0]
//   err_bit_pos = 12 refers to codeword_in[12]
//
// Double-bit position convention:
//   The second bit is (err_bit_pos + 1) modulo 13.
//   Therefore, if err_bit_pos=12, the second bit is bit 0.
//
// IMPORTANT INTEGRATION NOTE:
//   The project proposal lists only err_bit_pos[3:0] as the position input.
//   Therefore this implementation uses ONE position input and defines the
//   second position deterministically as the next bit (cyclically).
//   Confirm this convention with the group before integrating the top-level.
// ============================================================================

`timescale 1ns/1ps

module error_injector (
    input  wire [12:0] codeword_in,
    input  wire [1:0]  err_mode,
    input  wire [3:0]  err_bit_pos,
    output wire [12:0] codeword_out
);

    reg [12:0] error_mask;
    reg [3:0]  second_bit_pos;

    // Combinational generation of the error mask.
    always @(*) begin
        error_mask    = 13'b0;
        second_bit_pos = 4'd0;

        case (err_mode)
            2'b00: begin
                // Normal: no bit is flipped.
                error_mask = 13'b0;
            end

            2'b01: begin
                // Single-bit injection. Valid positions: 0..12.
                if (err_bit_pos <= 4'd12)
                    error_mask = (13'b1 << err_bit_pos);
            end

            2'b10: begin
                // Double-bit injection: selected bit and its next bit.
                if (err_bit_pos <= 4'd12) begin
                    if (err_bit_pos == 4'd12)
                        second_bit_pos = 4'd0;
                    else
                        second_bit_pos = err_bit_pos + 4'd1;

                    error_mask = (13'b1 << err_bit_pos) |
                                 (13'b1 << second_bit_pos);
                end
            end

            2'b11: begin
                // Reserved mode: safe default, no injection.
                error_mask = 13'b0;
            end

            default: begin
                error_mask = 13'b0;
            end
        endcase
    end

    // XOR flips exactly the bit positions whose mask bits are 1.
    assign codeword_out = codeword_in ^ error_mask;

endmodule
