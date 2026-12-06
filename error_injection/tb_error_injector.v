// ============================================================================
// Testbench : tb_error_injector
// Tests normal, single-bit, double-bit, invalid-position and reserved modes.
//
// EDA Playground:
//   Design     : error_injector.v
//   Testbench  : tb_error_injector.v
//   Simulator  : Icarus Verilog
//   Enable     : Open EPWave after run
// ============================================================================

`timescale 1ns/1ps

module tb_error_injector;

    reg  [12:0] codeword_in;
    reg  [1:0]  err_mode;
    reg  [3:0]  err_bit_pos;
    wire [12:0] codeword_out;

    integer pass_count;
    integer fail_count;

    // Device Under Test (DUT)
    error_injector dut (
        .codeword_in (codeword_in),
        .err_mode    (err_mode),
        .err_bit_pos (err_bit_pos),
        .codeword_out(codeword_out)
    );

    // Check output against expected value after combinational settling.
    task check_result;
        input [12:0] expected;
        input [8*50-1:0] test_name;
        begin
            #1;
            if (codeword_out === expected) begin
                $display("PASS: %0s | input=%h mode=%b pos=%0d output=%h",
                         test_name, codeword_in, err_mode,
                         err_bit_pos, codeword_out);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL: %0s | expected=%h actual=%h",
                         test_name, expected, codeword_out);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        // Create waveform file for EPWave / GTKWave.
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_error_injector);

        pass_count = 0;
        fail_count = 0;

        // Base test vector: 13'b1011010010110 = 13'h1696
        codeword_in = 13'b1011010010110;

        // TEST 1: Normal mode, output must be unchanged.
        err_mode = 2'b00;
        err_bit_pos = 4'd3;
        check_result(codeword_in, "TEST 1 - NORMAL MODE");

        // TEST 2: Single-bit error at bit position 3.
        err_mode = 2'b01;
        err_bit_pos = 4'd3;
        check_result(codeword_in ^ (13'b1 << 3),
                     "TEST 2 - SINGLE BIT AT POSITION 3");

        // TEST 3: Double-bit error at positions 3 and 4.
        // Convention: second position = first position + 1.
        err_mode = 2'b10;
        err_bit_pos = 4'd3;
        check_result(codeword_in ^ (13'b1 << 3) ^ (13'b1 << 4),
                     "TEST 3 - DOUBLE BIT AT POSITIONS 3 AND 4");

        // TEST 4: Double-bit wrap-around at positions 12 and 0.
        err_mode = 2'b10;
        err_bit_pos = 4'd12;
        check_result(codeword_in ^ (13'b1 << 12) ^ (13'b1 << 0),
                     "TEST 4 - DOUBLE BIT WRAP 12 AND 0");

        // TEST 5: Invalid position 13 in single-bit mode.
        // No injection must occur.
        err_mode = 2'b01;
        err_bit_pos = 4'd13;
        check_result(codeword_in, "TEST 5 - INVALID POSITION 13");

        // TEST 6: Reserved mode 11 behaves as normal.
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
