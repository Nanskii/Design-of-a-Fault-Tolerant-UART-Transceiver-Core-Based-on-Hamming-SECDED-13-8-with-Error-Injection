`timescale 1ns / 1ps

module tb_error_injector;
    reg  [12:0] codeword_in;
    reg  [1:0]  err_mode;
    reg  [3:0]  err_bit_pos;
    wire [12:0] codeword_out;

    wire [12:0] diff;
    integer i;
    integer bit_flips;
    integer pass_count = 0;
    integer fail_count = 0;

    error_injector u_dut (
        .codeword_in  (codeword_in),
        .err_mode     (err_mode),
        .err_bit_pos  (err_bit_pos),
        .codeword_out (codeword_out)
    );

    assign diff = codeword_in ^ codeword_out;

    initial begin
        $dumpfile("tb_error_injector.vcd");
        $dumpvars(0, tb_error_injector);

        codeword_in = 13'b1_0110_1001_0101;
        err_mode    = 2'b00;
        err_bit_pos = 4'd0;
        #10;

        $display("=== MULAI UNIT TEST ERROR INJECTOR ===");

        // Test Mode 00: Normal
        if (diff === 13'd0) begin
            $display("[PASS] Mode 00 (Normal) | Bit flips: 0");
            pass_count = pass_count + 1;
        end else begin
            $display("[FAIL] Mode 00 (Normal) | Diff: %b", diff);
            fail_count = fail_count + 1;
        end

        // Test Mode 01: 1-Bit Error semua posisi (0..12)
        err_mode = 2'b01;
        for (i = 0; i < 13; i = i + 1) begin
            err_bit_pos = i[3:0];
            #10;
            if (diff === (13'd1 << i)) begin
                $display("[PASS] Mode 01 (1-Bit Error) | Pos: %2d | Diff: %b", i, diff);
                pass_count = pass_count + 1;
            end else begin
                $display("[FAIL] Mode 01 (1-Bit Error) | Pos: %2d | Diff: %b", i, diff);
                fail_count = fail_count + 1;
            end
        end

        // Test Mode 10: 2-Bit Error
        err_mode    = 2'b10;
        err_bit_pos = 4'd4;
        #10;
        bit_flips = diff[0]+diff[1]+diff[2]+diff[3]+diff[4]+diff[5]+diff[6]+
                    diff[7]+diff[8]+diff[9]+diff[10]+diff[11]+diff[12];
        if (bit_flips == 2) begin
            $display("[PASS] Mode 10 (2-Bit Error) | Pos: 4 & 5 | Diff: %b", diff);
            pass_count = pass_count + 1;
        end else begin
            $display("[FAIL] Mode 10 (2-Bit Error) | Flips: %0d | Diff: %b", bit_flips, diff);
            fail_count = fail_count + 1;
        end

        $display("=== HASIL AKHIR ERROR INJECTOR: %0d PASS, %0d FAIL ===", pass_count, fail_count);
        $finish;
    end
endmodule
