// ============================================================================
// Project : UART Transceiver Tahan Galat Berbasis Hamming SECDED (13,8)
// Module  : Error Injection
// File    : design.sv
// Owner   : Eman
// Language: SystemVerilog
//
// err_mode:
//   2'b00 : Normal       -> no bit is flipped
//   2'b01 : Single error -> flip bit err_bit_pos
//   2'b10 : Double error -> flip err_bit_pos and the next bit
//   2'b11 : Reserved     -> no bit is flipped
//
// Bit index is 0..12. In double-error mode, the second bit is the next
// position cyclically: (err_bit_pos + 1) modulo 13.
// Example: position 12 flips bits 12 and 0.
//
// DESIGN ASSUMPTION:
// The project proposal specifies only err_bit_pos[3:0], not a second
// independent position. This implementation therefore uses the next-bit
// convention for double-bit injection. Confirm this convention with the
// integration lead before connecting the complete top-level design.
// ============================================================================

`timescale 1ns/1ps

module error_injector (
    input  logic [12:0] codeword_in,
    input  logic [1:0]  err_mode,
    input  logic [3:0]  err_bit_pos,
    output logic [12:0] codeword_out
);

    logic [12:0] error_mask;
    logic [3:0]  second_bit_pos;

    // Combinational error-mask generation.
    always_comb begin
        error_mask     = 13'b0;
        second_bit_pos = 4'd0;

        case (err_mode)
            2'b00: begin
                // Normal mode: no error.
                error_mask = 13'b0;
            end

            2'b01: begin
                // Single-bit error: flip one valid bit (0..12).
                if (err_bit_pos <= 4'd12)
                    error_mask = (13'b1 << err_bit_pos);
            end

            2'b10: begin
                // Double-bit error: selected bit and next bit.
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
                // Reserved mode: safely do not inject an error.
                error_mask = 13'b0;
            end

            default: begin
                error_mask = 13'b0;
            end
        endcase
    end

    // XOR flips only the bit(s) selected by error_mask.
    always_comb begin
        codeword_out = codeword_in ^ error_mask;
    end

endmodule
