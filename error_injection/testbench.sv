// ============================================================================
// Testbench : testbench.sv
// Module    : tb_error_injector
// Simulator : Icarus Verilog (SystemVerilog 2012)
//
// Tests:
//   1. Normal mode
//   2. Single-bit error at position 3
//   3. Double-bit error at positions 3 and 4
//   4. Double-bit wrap-around at positions 12 and 0
//   5. Invalid bit position 13
//   6. Reserved mode 11
// ============================================================================

`timescale 1ns/1ps

module tb_error_injector;

    logic [12:0] codeword_in;
    logic [1:0]  err_mode;
    logic [3:0]  err_bit_pos;
    logic [12:0] codeword_out;

    int pass_count;
    int fail_count;

    error_injector dut (
        .codeword_in  (codeword_in),
        .err_mode     (err_mode),
        .err_bit_pos  (err_bit_pos),
        .codeword_out (codeword_out)
    );

    task automatic check_result(
        input logic [12:0] expected,
        input string       test_name
    );
        begin
            #1;
            if (codeword_out === expected) begin
                $display("PASS: %s | mode=%b pos=%0d input=%h output=%h",
                         test_name, err_mode, err_bit_pos,
                         codeword_in, codeword_out);
                pass_count++;
            end
            else begin
                $display("FAIL: %s | expected=%h actual=%h",
                         test_name, expected, codeword_out);
                fail_count++;
            end
        end
    endtask

    initial begin
        // Generate waveform for EPWave.
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_error_injector);

        pass_count = 0;
        fail_count = 0;

        // Test vector: 13'b1011010010110 = 13'h1696
        codeword_in = 13'b1011010010110;

        // TEST 1: Normal mode -> output unchanged.
        err_mode = 2'b00;
        err_bit_pos = 4'd3;
        check_result(codeword_in, "TEST 1 - NORMAL MODE");

        // TEST 2: Single-bit error at bit 3.
        err_mode = 2'b01;
        err_bit_pos = 4'd3;
        check_result(codeword_in ^ (13'b1 << 3),
                     "TEST 2 - SINGLE BIT AT POSITION 3");

        // TEST 3: Double-bit error at bit 3 and next bit 4.
        err_mode = 2'b10;
        err_bit_pos = 4'd3;
        check_result(codeword_in ^ (13'b1 << 3) ^ (13'b1 << 4),
                     "TEST 3 - DOUBLE BIT AT POSITIONS 3 AND 4");

        // TEST 4: Wrap-around double error at bit 12 and bit 0.
        err_mode = 2'b10;
        err_bit_pos = 4'd12;
        check_result(codeword_in ^ (13'b1 << 12) ^ (13'b1 << 0),
                     "TEST 4 - DOUBLE BIT AT POSITIONS 12 AND 0");

        // TEST 5: Invalid position 13 -> no injection.
        err_mode = 2'b01;
        err_bit_pos = 4'd13;
        check_result(codeword_in, "TEST 5 - INVALID POSITION 13");

        // TEST 6: Reserved mode 11 -> no injection.
        err_mode = 2'b11;
        err_bit_pos = 4'd5;
        check_result(codeword_in, "TEST 6 - RESERVED MODE");

        $display("--------------------------------------------------");
        $display("TEST SUMMARY: %0d PASS, %0d FAIL",
                 pass_count, fail_count);

        if (fail_count == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
